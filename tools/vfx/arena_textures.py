"""The Battle Arena's textures (wiki/entities/battle-arena-map.md), drawn here:

    cd assets/vfx                                          (git-ignored working folder)
    python ../../tools/vfx/arena_textures.py               -> out/arena/arena_checker.png, arena_runes.png, arena_flow.png
    python ../../tools/vfx/arena_textures.py <studio id>   ... and upload them, printing the ids for build_arena.luau

- arena_checker: the ground's checks, as on the lobby's training lawn (kit.py's tg_grass_light and tg_grass_dark): a
  2 x 2 tile whose dark checks are a see-through dark green, so laid over the lawn-green stud ground the checks come
  out at (100, 145, 30) and the studs still show. The arena tiles it at 16 studs: 8-stud checks.
- arena_runes: a strip of eight glowing glyphs, white on nothing, for the rune band at the ring wall's foot and the
  runes drifting up the wall; the game tints it.
- arena_flow: soft upward streaks and faint scan lines, white on nothing, which the client scrolls up the ring wall.

Ids are kept in out/arena/ids.json; a file already listed there is not uploaded again.
"""
import functools
import http.server
import json
import math
import sys
import threading
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "ui_art"))

OUT = Path("out/arena")
PORT = 34882


def checker(size=128):
    """Two checks of each kind; the light ones clear, the dark ones dark green at 40 %."""
    img = np.zeros((size, size, 4), np.uint8)
    half = size // 2
    dark = (60, 110, 20, 102)  # over (128, 168, 36): (101, 145, 30)
    img[:half, half:] = dark
    img[half:, :half] = dark
    return Image.fromarray(img, "RGBA")


def glyph(draw, cx, cy, s, kind, w):
    """One rune made of strokes, centred on (cx, cy) in a cell of size s."""
    h = s * 0.36
    line = lambda pts: draw.line(pts, fill=255, width=w, joint="curve")
    if kind == 0:  # a staff with two branches
        line([(cx, cy - h), (cx, cy + h)])
        line([(cx, cy - h * 0.4), (cx + h * 0.6, cy - h)])
        line([(cx, cy), (cx + h * 0.6, cy - h * 0.6)])
    elif kind == 1:  # a triangle over a bar
        line([(cx - h * 0.7, cy + h * 0.4), (cx, cy - h), (cx + h * 0.7, cy + h * 0.4), (cx - h * 0.7, cy + h * 0.4)])
        line([(cx - h * 0.8, cy + h), (cx + h * 0.8, cy + h)])
    elif kind == 2:  # an eye: a circle in a lens
        draw.arc([cx - h, cy - h * 0.9, cx + h, cy + h * 1.1], 200, 340, fill=255, width=w)
        draw.arc([cx - h, cy - h * 1.1, cx + h, cy + h * 0.9], 20, 160, fill=255, width=w)
        draw.ellipse([cx - h * 0.25, cy - h * 0.25, cx + h * 0.25, cy + h * 0.25], outline=255, width=w)
    elif kind == 3:  # a crescent with a star point
        draw.arc([cx - h, cy - h, cx + h, cy + h], 60, 300, fill=255, width=w)
        line([(cx + h * 0.3, cy - h * 0.25), (cx + h * 0.3, cy + h * 0.25)])
        line([(cx + h * 0.05, cy), (cx + h * 0.55, cy)])
    elif kind == 4:  # a diamond crossed
        line([(cx, cy - h), (cx + h * 0.7, cy), (cx, cy + h), (cx - h * 0.7, cy), (cx, cy - h)])
        line([(cx, cy - h), (cx, cy + h)])
    elif kind == 5:  # omega
        draw.arc([cx - h * 0.8, cy - h, cx + h * 0.8, cy + h * 0.6], 135, 405, fill=255, width=w)
        line([(cx - h * 0.9, cy + h * 0.85), (cx - h * 0.35, cy + h * 0.85)])
        line([(cx + h * 0.35, cy + h * 0.85), (cx + h * 0.9, cy + h * 0.85)])
    elif kind == 6:  # a three-pronged fork
        line([(cx, cy - h * 0.1), (cx, cy + h)])
        line([(cx - h * 0.7, cy - h), (cx - h * 0.7, cy - h * 0.3), (cx + h * 0.7, cy - h * 0.3), (cx + h * 0.7, cy - h)])
        line([(cx, cy - h), (cx, cy - h * 0.3)])
    else:  # a circle with a dot and rays
        draw.ellipse([cx - h * 0.55, cy - h * 0.55, cx + h * 0.55, cy + h * 0.55], outline=255, width=w)
        draw.ellipse([cx - h * 0.12, cy - h * 0.12, cx + h * 0.12, cy + h * 0.12], fill=255)
        for a in range(4):
            t = a * math.pi / 2 + math.pi / 4
            line([(cx + math.cos(t) * h * 0.7, cy + math.sin(t) * h * 0.7), (cx + math.cos(t) * h, cy + math.sin(t) * h)])


def runes(cells=8, cell=128, ss=4):
    n = cell * ss
    mask = Image.new("L", (cells * n, n), 0)
    draw = ImageDraw.Draw(mask)
    for i in range(cells):
        glyph(draw, i * n + n / 2, n / 2, n, i, int(n * 0.07))
    mask = mask.resize((cells * cell, cell), Image.LANCZOS)
    halo = mask.filter(ImageFilter.GaussianBlur(cell * 0.06)).point(lambda v: min(255, int(v * 1.6)))
    alpha = np.maximum(np.asarray(mask, np.float32), np.asarray(halo, np.float32) * 0.75)
    out = np.zeros((cell, cells * cell, 4), np.uint8)
    out[..., :3] = 255
    out[..., 3] = np.clip(alpha, 0, 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def flow(width=256, height=512, seed=7):
    """Vertical streaks of light of different widths and strengths, brighter at the foot, with faint scan lines.
    Tiles both ways (the streaks are whole columns; the scan lines repeat)."""
    rng = np.random.default_rng(seed)
    x = np.arange(width, dtype=np.float32)
    y = np.arange(height, dtype=np.float32)[:, None]
    alpha = np.zeros((height, width), np.float32)
    for _ in range(12):
        c, w, a = rng.uniform(0, width), rng.uniform(2.5, 9), rng.uniform(0.35, 1)
        d = np.minimum(np.abs(x - c), width - np.abs(x - c))  # wraps round, so the tile repeats sideways
        # each streak brightens and fades along its length, once or twice a tile, so a scrolled wall shows light rising
        k, phase = rng.integers(1, 3), rng.uniform(0, 1)
        pulse = 0.5 + 0.5 * np.sin((y / height * k + phase) * 2 * math.pi)
        alpha += a * np.exp(-(d / w) ** 2)[None, :] * pulse ** 1.5
    scan = 0.88 + 0.12 * np.sin(y / height * 2 * math.pi * 32)
    alpha = np.clip(alpha, 0, 1) * scan * 0.9
    out = np.zeros((height, width, 4), np.uint8)
    out[..., :3] = 255
    out[..., 3] = np.clip(alpha * 255, 0, 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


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
    made = {"arena_checker": checker(), "arena_runes": runes(), "arena_flow": flow()}
    for name, image in made.items():
        image.save(OUT / f"{name}.png", optimize=True)
        print("drew", name, image.size)
    if len(sys.argv) > 1:
        upload(sys.argv[1], list(made))
