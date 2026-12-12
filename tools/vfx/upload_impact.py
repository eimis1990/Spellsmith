"""Upload the impact textures and rock pieces (tools/vfx/impact_textures.py, impact_rocks.py) to Roblox through the
Studio MCP, and print the ids to put in src/StarterPlayerScripts/Spellsmith/SpellsmithClient/ImpactAssets.luau.

    cd assets/vfx
    python ../../tools/vfx/upload_impact.py <studio id> <creator user id>

Images go through the MCP's upload_image tool (served from out/impact on localhost while it runs); the rocks' FBX
goes through the Open Cloud Assets API as a Model, which studio/build_impact.luau then loads into the place. Ids are
kept in out/impact/ids.json; a file already listed there is skipped (delete its entry to upload it again).
"""
import functools
import http.server
import json
import sys
import threading
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "ui_art"))
from studio_mcp import call  # noqa: E402

DIR = Path("out/impact").resolve()
IMAGES = ["crack_dark", "crack_glow", "scorch", "shock_ring", "vignette", "speed_lines"]
PORT = 34881


def text_of(reply):
    parts = reply.get("result", {}).get("content", [])
    return "".join(p.get("text", "") for p in parts if p.get("type") == "text")


def body_json(text):
    start = text.find("{")
    if start < 0:
        raise RuntimeError(text[:600])
    return json.loads(text[start:])


def upload_images(studio, todo):
    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(DIR))
    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        urls = {f"http://127.0.0.1:{PORT}/{n}.png": n for n in todo}
        res = body_json(text_of(call("upload_image", {"studio_id": studio, "imagePaths": list(urls)}, timeout=900)))
        return {urls[u]: v for u, v in res.items() if str(v).startswith("rbxassetid://")}
    finally:
        server.shutdown()


def upload_model(studio, creator, path):
    request = {"assetType": "Model", "displayName": "Spellsmith impact rocks",
               "description": "Broken ground slabs and rock chunks for heavy spell impacts (tools/vfx/impact_rocks.py)",
               "creationContext": {"creator": {"userId": str(creator)}}}
    op = body_json(text_of(call("open_cloud_invoke", {
        "studio_id": studio, "method": "POST", "endpoint": "/assets/v1/assets",
        "body": json.dumps({"request": json.dumps(request)}),
        "files": [{"name": "fileContent", "path": str(path), "contentType": "model/fbx"}],
        "scopes": ["asset:read", "asset:write"]})))
    name = op.get("path") or op.get("operationId")
    if not name:
        raise RuntimeError(json.dumps(op)[:800])
    op_id = name.split("/")[-1]
    for _ in range(60):
        if op.get("done"):
            break
        time.sleep(3)
        op = body_json(text_of(call("open_cloud_invoke", {"studio_id": studio, "method": "GET",
                                                          "endpoint": f"/assets/v1/operations/{op_id}",
                                                          "scopes": ["asset:read"]})))
    asset = (op.get("response") or {}).get("assetId")
    if not asset:
        raise RuntimeError(json.dumps(op)[:800])
    return f"rbxassetid://{asset}"


if __name__ == "__main__":
    studio, creator = sys.argv[1], sys.argv[2]
    book = DIR / "ids.json"
    ids = json.loads(book.read_text(encoding="utf-8")) if book.exists() else {}
    todo = [n for n in IMAGES if n not in ids]
    if todo:
        ids.update(upload_images(studio, todo))
        book.write_text(json.dumps(ids, indent=1), encoding="utf-8")
    if "rocks" not in ids:
        ids["rocks"] = upload_model(studio, creator, DIR / "impact_rocks.fbx")
        book.write_text(json.dumps(ids, indent=1), encoding="utf-8")
    print(json.dumps(ids, indent=1))
