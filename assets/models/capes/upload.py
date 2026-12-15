"""Upload the built capes (paint.py, build.py) to Roblox through the Studio MCP, and keep the ids.

    python assets/models/capes/upload.py <studio id> <creator user id> [Wanderer Ember ... Chrono Props]

The skinned GLB goes up through the Open Cloud Assets API as a Model (studio/build_capes.luau loads it with
InsertService); the SurfaceAppearance maps (emissive, normal, metalness, roughness) go up through the MCP's
upload_image tool, served from build/ on localhost while it runs. Ids are kept in build/ids.json, which write_data.py
copies into src/ServerStorage/Spellsmith/CapeData.luau; an entry already there is not uploaded again (delete it to
upload a new version). A cape that fades out (specs' "fade", the Phantom Veil) also uploads color_alpha.png, its colour
with the alpha that fades it, for the SurfaceAppearance's ColorMap. Uploads are permanent assets on the creator's account: Open Cloud cannot delete them.
"""
import json
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "mission2_enemies"))
import upload as enemies  # noqa: E402  the same Open Cloud and upload_image steps
sys.path.insert(0, str(HERE))
from specs import CAPES  # noqa: E402

BUILD = HERE / "build"
MAPS = ("emissive", "normal", "metalness", "roughness")


def upload_model(studio, creator, name):
    path = BUILD / name / f"{name}.glb"
    assert path.exists(), path
    request = {"assetType": "Model", "displayName": f"Spellsmith Cape {name}",
               "description": f"Spellsmith wizard cape {name}: skinned mesh and bones (assets/models/capes)",
               "creationContext": {"creator": {"userId": str(creator)}}}
    call, text, body = enemies.call, enemies.text_of, enemies.body_json
    op = body(text(call("open_cloud_invoke", {
        "studio_id": studio, "method": "POST", "endpoint": "/assets/v1/assets",
        "body": json.dumps({"request": json.dumps(request)}),
        "files": [{"name": "fileContent", "path": str(path), "contentType": "model/gltf-binary"}],
        "scopes": ["asset:read", "asset:write"]})))
    op_id = (op.get("path") or op.get("operationId") or "").split("/")[-1]
    if not op_id:
        raise RuntimeError(json.dumps(op)[:800])
    for _ in range(80):
        if op.get("done"):
            break
        time.sleep(4)
        op = body(text(call("open_cloud_invoke", {"studio_id": studio, "method": "GET",
                                                  "endpoint": f"/assets/v1/operations/{op_id}", "scopes": ["asset:read"]})))
    response = op.get("response") or {}
    asset = response.get("assetId")
    if not asset:
        raise RuntimeError(json.dumps(op)[:800])
    print(name, "model", asset, (response.get("moderationResult") or {}).get("moderationState"))
    return asset


if __name__ == "__main__":
    studio, creator, names = sys.argv[1], sys.argv[2], sys.argv[3:] or ["Astral", "Ember", "Frost"]
    # Props (props.py): the moving parts' meshes, one model with no maps
    enemies.BUILD = BUILD
    book = BUILD / "ids.json"
    ids = json.loads(book.read_text(encoding="utf-8")) if book.exists() else {}
    for name in names:
        entry = ids.setdefault(name, {})
        if "model" not in entry:
            entry["model"] = upload_model(studio, creator, name)
            book.write_text(json.dumps(ids, indent=1), encoding="utf-8")
        maps = MAPS + (("color_alpha",) if name in CAPES and CAPES[name].get("fade") else ())
        todo = {} if name == "Props" else {key: f"{name}/{key}.png" for key in maps if key not in entry}
        if todo:
            entry.update(enemies.upload_images(studio, todo))
            book.write_text(json.dumps(ids, indent=1), encoding="utf-8")
        print(name, entry)
