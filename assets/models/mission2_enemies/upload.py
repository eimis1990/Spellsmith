"""Upload a built Mission 2 enemy (build.py) to Roblox through the Studio MCP, and keep the ids.

    python assets/models/mission2_enemies/upload.py <studio id> <creator user id> <Kind> [<Kind> ...]

The rigged GLB goes up through the Open Cloud Assets API as a Model (studio/build_mission2_enemies.luau loads it with
InsertService); the glow mask, and the normal, roughness and metalness maps where the build made them, go up through
the MCP's upload_image tool, served from build/<Kind> on localhost while it runs. Ids are kept in build/ids.json, which src/ServerStorage/Spellsmith/Mission2EnemyData.luau copies; an
entry already there is not uploaded again (delete it to upload a new version). Uploads are permanent assets on the
creator's account: Open Cloud cannot delete them.
"""
import functools
import http.server
import json
import sys
import threading
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "ui_art"))
from studio_mcp import call  # noqa: E402

HERE = Path(__file__).resolve().parent
BUILD = HERE / "build"
PORT = 34882
LABEL = "Mission 2"  # Mission 3's upload.py loads this module and sets BUILD and LABEL to its own


def text_of(reply):
    parts = reply.get("result", {}).get("content", [])
    return "".join(p.get("text", "") for p in parts if p.get("type") == "text")


def body_json(text):
    start = text.find("{")
    if start < 0:
        raise RuntimeError(text[:800])
    return json.loads(text[start:])


def upload_model(studio, creator, kind):
    path = BUILD / kind / f"{kind}.glb"
    request = {"assetType": "Model", "displayName": f"Spellsmith {kind}",
               "description": f"Spellsmith {LABEL} enemy {kind}: skinned mesh and bones (assets/models/{BUILD.parent.name})",
               "creationContext": {"creator": {"userId": str(creator)}}}
    op = body_json(text_of(call("open_cloud_invoke", {
        "studio_id": studio, "method": "POST", "endpoint": "/assets/v1/assets",
        "body": json.dumps({"request": json.dumps(request)}),
        "files": [{"name": "fileContent", "path": str(path), "contentType": "model/gltf-binary"}],
        "scopes": ["asset:read", "asset:write"]})))
    name = op.get("path") or op.get("operationId")
    if not name:
        raise RuntimeError(json.dumps(op)[:800])
    op_id = name.split("/")[-1]
    for _ in range(80):
        if op.get("done"):
            break
        time.sleep(4)
        op = body_json(text_of(call("open_cloud_invoke", {"studio_id": studio, "method": "GET",
                                                          "endpoint": f"/assets/v1/operations/{op_id}",
                                                          "scopes": ["asset:read"]})))
    response = op.get("response") or {}
    asset = response.get("assetId")
    if not asset:
        raise RuntimeError(json.dumps(op)[:800])
    print(kind, "model", asset, (response.get("moderationResult") or {}).get("moderationState"))
    return asset


def upload_images(studio, files):
    """files: {key: path relative to BUILD}. Returns {key: rbxassetid}."""
    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(BUILD))
    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        urls = {f"http://127.0.0.1:{PORT}/{rel}": key for key, rel in files.items()}
        res = body_json(text_of(call("upload_image", {"studio_id": studio, "imagePaths": list(urls)}, timeout=900)))
        return {urls[u]: v for u, v in res.items() if str(v).startswith("rbxassetid://")}
    finally:
        server.shutdown()


def main(studio, creator, kinds):
    book = BUILD / "ids.json"
    ids = json.loads(book.read_text(encoding="utf-8")) if book.exists() else {}
    for kind in kinds:
        entry = ids.setdefault(kind, {})
        if "model" not in entry:
            entry["model"] = upload_model(studio, creator, kind)
            book.write_text(json.dumps(ids, indent=1), encoding="utf-8")
        # the glow mask, and the surface maps where the build made them (the tower's enemies, since 2026-12-16)
        todo = {key: f"{kind}/{key}.png" for key in ("emissive", "normal", "roughness", "metalness")
                if key not in entry and (BUILD / kind / f"{key}.png").exists()}
        if todo:
            entry.update(upload_images(studio, todo))
            book.write_text(json.dumps(ids, indent=1), encoding="utf-8")
        print(kind, entry)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], sys.argv[3:])
