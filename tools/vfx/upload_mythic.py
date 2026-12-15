"""Upload the mythic spells' effect textures and mesh pieces (tools/vfx/mythic_textures.py, mythic_meshes.py) to Roblox
through the Studio MCP, and write their ids into the client's MythicAssets.luau.

    cd assets/vfx
    python ../../tools/vfx/upload_mythic.py <studio id> <creator user id>

Images go through the MCP's upload_image tool (served from out/mythic on localhost while it runs); the meshes' FBX goes
through the Open Cloud Assets API as a Model, which studio/build_mythic.luau then loads into the place. Ids are kept in
out/mythic/ids.json; a name already listed there is skipped (delete its entry to upload it again). Uploads cannot be
deleted. The module is written with LF line endings, as the place's copy has them (tools/push_src.py compares bytes).
"""
import functools
import http.server
import json
import sys
import threading
import time
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(REPO / "tools" / "ui_art"))
from studio_mcp import call  # noqa: E402

DIR = Path("out/mythic").resolve()
MODULE = REPO / "src/StarterPlayerScripts/Spellsmith/SpellsmithClient/MythicAssets.luau"
PORT = 34882
NOTES = {  # what each image is, written beside its id
    "flow_soft": "streaks of energy along a beam: any beam's or wall's body",
    "flow_fire": "flames along a beam, hot in the middle and ragged at the sides",
    "flow_water": "rushing water with foam streaks and flecks",
    "flow_light": "thin bright shafts of light in a glow",
    "flow_wind": "sparse speed lines",
    "flow_bolt": "a jagged bolt of lightning with two forks",
    "flow_dark": "churning smoke, for beams drawn unlit",
    "flow_briar": "two thorny vines winding round each other, drawn unlit",
    "fissure": "a jagged crack with side cracks, along a beam",
    "glow": "a soft round glow",
    "flare": "a four-pointed star of light",
    "rays": "uneven rays bursting from a point",
    "ring_sharp": "a thin crisp ring",
    "ring_soft": "a thick shock ring with a turbulent wake",
    "swirl": "spiral arms closing on a middle",
    "burst": "a flat spiky star of an explosion",
    "slash": "a crescent stroke",
    "spark": "a small mote",
}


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
        return {urls[u]: v for u, v in res.items() if u in urls and str(v).startswith("rbxassetid://")}
    finally:
        server.shutdown()


def upload_model(studio, creator, path):
    request = {"assetType": "Model", "displayName": "Spellsmith mythic effect meshes",
               "description": "Spike, lance, thorn, spire, star, torus, blade and funnel for the mythic spells' effects (tools/vfx/mythic_meshes.py)",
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


def write_module(ids):
    lines = [
        "-- The images of the mythic spells' big effects (wiki/entities/mythic-effects.md), drawn by",
        "-- tools/vfx/mythic_textures.py and uploaded by tools/vfx/upload_mythic.py, which writes this file: do not edit it by",
        "-- hand. All are white on transparent and tinted in the game. flow_* and fissure run along a Beam (their height",
        "-- along it, their width across it: tools/vfx/mythic_textures.py saves them that way) and tile along it; the",
        "-- rest are for the ground (a SurfaceGui) or the camera (a BillboardGui). meshes is the Model the mesh",
        "-- pieces were uploaded as (tools/vfx/mythic_meshes.py), which studio/build_mythic.luau loads into",
        "-- ReplicatedStorage.SpellsmithMythic.Meshes.",
        "return {",
    ]
    for name in NOTES:
        if name in ids:
            lines.append(f'\t{name} = "{ids[name]}", -- {NOTES[name]}')
    if "meshes" in ids:
        lines.append(f'\tmeshes = "{ids["meshes"]}",')
    lines.append("}")
    MODULE.write_bytes(("\n".join(lines) + "\n").encode("utf-8"))


if __name__ == "__main__":
    studio, creator = sys.argv[1], sys.argv[2]
    book = DIR / "ids.json"
    ids = json.loads(book.read_text(encoding="utf-8")) if book.exists() else {}
    todo = [n for n in NOTES if n not in ids]
    for i in range(0, len(todo), 9):  # a batch at a time
        ids.update(upload_images(studio, todo[i:i + 9]))
        book.write_text(json.dumps(ids, indent=1), encoding="utf-8")
    if "meshes" not in ids and "--no-meshes" not in sys.argv:
        ids["meshes"] = upload_model(studio, creator, DIR / "mythic_meshes.fbx")
        book.write_text(json.dumps(ids, indent=1), encoding="utf-8")
    write_module(ids)
    missing = [n for n in list(NOTES) + ["meshes"] if n not in ids]
    print(json.dumps(ids, indent=1))
    print("missing:", missing or "nothing")
