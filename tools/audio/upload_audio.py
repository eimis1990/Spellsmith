"""Upload the sound sheet and the music loops to Roblox through the Studio MCP (Open Cloud Assets API).

    cd assets/audio
    python ../../tools/audio/upload_audio.py <studio id> <creator user id> sfx_sheet.wav music/lobby.ogg music/mission1.ogg

Writes the asset ids into uploaded.json (file name -> rbxassetid://...). A file already in uploaded.json is skipped:
delete its entry to upload a new version. The folder must be approved in Studio's Assistant Settings -> MCP
Permissions. Roblox limits how many audio files an account may upload a month, which is why the effects travel as
one sheet.
"""
import json
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "ui_art"))
from studio_mcp import call  # noqa: E402

NAMES = {"sfx_sheet.wav": "Spellsmith sound effects", "sfx_sheet3.wav": "Spellsmith SFX sheet 3",
         "sfx_sheet4.wav": "Spellsmith SFX sheet 4 (impacts and tiers)", "sfx_sheet5.wav": "Spellsmith SFX sheet 5",
         "sfx_sheet6.wav": "Spellsmith SFX sheet 6 (coins, gates, enchanting)",  # Roblox allows 50 characters
         "lobby.ogg": "Spellsmith lobby music", "mission1.ogg": "Spellsmith Mission 1 music",
         "mission2.ogg": "Spellsmith Mission 2 music", "mission3.ogg": "Spellsmith Mission 3 music",
         "mission4.ogg": "Spellsmith Mission 4 music"}


def text_of(reply):
    parts = reply.get("result", {}).get("content", [])
    return "".join(p.get("text", "") for p in parts if p.get("type") == "text")


def body_json(text):
    """The tool answers with a status line and the response body; return the body's JSON."""
    start = text.find("{")
    if start < 0:
        raise RuntimeError(text[:500])
    return json.loads(text[start:])


def upload(studio, creator, path):
    path = Path(path).resolve()
    request = {"assetType": "Audio", "displayName": NAMES.get(path.name, path.stem),
               "description": "Generated with fal.ai sonilo v1.1 for Spellsmith",
               "creationContext": {"creator": {"userId": str(creator)}}}
    reply = call("open_cloud_invoke", {"studio_id": studio, "method": "POST", "endpoint": "/assets/v1/assets",
                                       "body": json.dumps({"request": request}),
                                       "files": [{"name": "fileContent", "path": str(path)}],
                                       "scopes": ["asset:read", "asset:write"]})
    text = text_of(reply)
    op = body_json(text)
    name = op.get("path") or op.get("operationId")
    if not name:
        raise RuntimeError(text[:800])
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
        raise RuntimeError(f"{path.name}: {json.dumps(op)[:800]}")
    return f"rbxassetid://{asset}"


if __name__ == "__main__":
    studio, creator, files = sys.argv[1], sys.argv[2], sys.argv[3:]
    book = Path("uploaded.json")
    done = json.loads(book.read_text(encoding="utf-8")) if book.exists() else {}
    for f in files:
        key = Path(f).name
        if key in done:
            print(key, done[key], "(already uploaded)")
            continue
        done[key] = upload(studio, creator, f)
        book.write_text(json.dumps(done, indent=1), encoding="utf-8")
        print(key, done[key])
