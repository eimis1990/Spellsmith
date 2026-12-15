"""The endless tower's textures (wiki/entities/tower-map.md, since 2026-12-15), drawn here:

    cd assets/vfx                                          (git-ignored working folder)
    python ../../tools/vfx/tower_textures.py               -> out/tower/tower_checks.png, tower_field.png
    python ../../tools/vfx/tower_textures.py <studio id>   ... and upload them, printing the ids for build_tower.luau

- tower_checks: the walls' grid, after the owner's reference of 2026-12-15 (a cliff of brown blocks in two shades,
  grass blocks on top): a 2 x 2 tile whose dark checks are black and the light ones clear. build_tower.luau lays it
  over the wall faces and the grass rims at 8 studs a tile (4-stud checks) with the Texture's Transparency setting how
  much darker a dark check is, so the parts' own colour and their studs show through both.
- tower_field: the gates' force field, white on nothing, which the client tints green or red and scrolls up: soft
  diagonal bands, fine scan lines and a brighter band near the foot, so a gate reads as a wall of light, not glass.

Ids are kept in out/tower/ids.json; a file already listed there is not uploaded again.
"""
import functools
import http.server
import json
import sys
import threading
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "ui_art"))

OUT = Path("out/tower")
PORT = 34883


def checks(size=64):
    """Two checks of each kind: the top-left and bottom-right black, the others clear (build_tower.luau's parity
    assumes the top-left check is a dark one)."""
    img = np.zeros((size, size, 4), np.uint8)
    half = size // 2
    img[:half, :half] = (0, 0, 0, 255)
    img[half:, half:] = (0, 0, 0, 255)
    return Image.fromarray(img, "RGBA")


def field(size=256):
    """Seamless both ways: diagonal bands (two across a tile), scan lines, a soft glow at the bottom of the tile."""
    y, x = np.mgrid[0:size, 0:size].astype(np.float64) / size
    bands = 0.5 + 0.5 * np.cos((x + y) * 2 * np.pi * 2)  # two diagonal bands a tile, seamless
    bands = bands ** 3
    lines = (np.sin(y * 2 * np.pi * 32) > 0.85).astype(np.float64)  # 32 thin scan lines a tile
    alpha = 0.16 + 0.42 * bands + 0.22 * lines
    alpha = np.clip(alpha, 0, 1)
    img = np.zeros((size, size, 4), np.uint8)
    img[..., :3] = 255
    img[..., 3] = (alpha * 255).astype(np.uint8)
    return Image.fromarray(img, "RGBA")


def upload(studio, names):
    from studio_mcp import call  # noqa: E402
    ids_path = OUT / "ids.json"
    ids = json.loads(ids_path.read_text()) if ids_path.exists() else {}
    todo = [n for n in names if n not in ids]
    if todo:
        handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(OUT.resolve()))
        server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), handler)
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            urls = {f"http://127.0.0.1:{PORT}/{n}.png": n for n in todo}
            reply = call("upload_image", {"studio_id": studio, "imagePaths": list(urls)}, timeout=900)
            text = "".join(p.get("text", "") for p in reply.get("result", {}).get("content", []) if p.get("type") == "text")
            res = json.loads(text[text.find("{"):])
            for url, value in res.items():
                if str(value).startswith("rbxassetid://"):
                    ids[urls[url]] = value
                else:
                    print("no id for", urls.get(url), value)
        finally:
            server.shutdown()
        ids_path.write_text(json.dumps(ids, indent=1))
    for n in names:
        print(n, ids.get(n))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    made = {"tower_checks": checks(), "tower_field": field()}
    for name, image in made.items():
        image.save(OUT / f"{name}.png", optimize=True)
        print("drew", name, image.size)
    if len(sys.argv) > 1:
        upload(sys.argv[1], list(made))
