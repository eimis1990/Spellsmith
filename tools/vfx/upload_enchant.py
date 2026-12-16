"""Upload the enchant auras' images (tools/vfx/enchant_textures.py) to Roblox through the Studio MCP, and write their ids
into the client's EnchantAssets.luau (wiki/concepts/gear-and-enchanting.md).

    cd assets/vfx
    python ../../tools/vfx/upload_enchant.py <studio id>

Images go through the MCP's upload_image tool, served from out/enchant on localhost while it runs. Ids are kept in
out/enchant/ids.json; a name already listed there is skipped (delete its entry to upload it again). Uploads cannot be
deleted. The module is written with LF line endings, as the place's copy has them (tools/push_src.py compares bytes).
"""
import functools
import http.server
import json
import sys
import threading
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(REPO / "tools" / "ui_art"))
from studio_mcp import call  # noqa: E402

DIR = Path("out/enchant").resolve()
MODULE = REPO / "src/StarterPlayerScripts/Spellsmith/SpellsmithClient/EnchantAssets.luau"
PORT = 34883
NOTES = {  # what each image is, written beside its id
    "soft": "a round glow with no hard middle: the sheath of light hugging an item",
    "flame": "a 4 x 4 flipbook of one calm flame tongue over its life (OneShot)",
    "ribbon": "a soft band with a bright thread down its length, for the Beams spiralling round an item",
    "streak": "a thin upright streak in a square (Squash stretches it), the light rising from an Ascended item",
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


def write_module(ids):
    lines = [
        "-- The enchant auras' images (wiki/concepts/gear-and-enchanting.md), drawn by tools/vfx/enchant_textures.py and",
        "-- uploaded by tools/vfx/upload_enchant.py, which writes this file: do not edit it by hand. All are white on",
        "-- transparent and tinted in the game by each item's own colour (EnchantAura.luau).",
        "return {",
    ]
    for name in NOTES:
        if name in ids:
            lines.append(f'\t{name} = "{ids[name]}", -- {NOTES[name]}')
    lines.append("}")
    MODULE.write_bytes(("\n".join(lines) + "\n").encode("utf-8"))


if __name__ == "__main__":
    studio = sys.argv[1]
    book = DIR / "ids.json"
    ids = json.loads(book.read_text(encoding="utf-8")) if book.exists() else {}
    todo = [n for n in NOTES if n not in ids]
    if todo:
        ids.update(upload_images(studio, todo))
        book.write_text(json.dumps(ids, indent=1), encoding="utf-8")
    write_module(ids)
    print(json.dumps(ids, indent=1))
    print("missing:", [n for n in NOTES if n not in ids] or "nothing")
