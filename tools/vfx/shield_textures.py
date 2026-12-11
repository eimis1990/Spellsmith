"""The shield ability's textures (wiki/concepts/combat-and-controls.md), after the owner's reference of 2026-12-11
(raw/2026-12-11-art-shield-reference.webp): a bubble of glowing hexagons with shield plates round it.

    cd assets/vfx                                    (git-ignored working folder)
    python -I ../../tools/vfx/shield_textures.py     -> out/shield/hex_shell.png, shield_emblem.png, hex_floor.png,
                                                        preview.jpg

hex_shell: a grid of hexagon outlines, white on transparent, wrapped round the bubble by a sphere SpecialMesh and
drawn by the ForceField material (which animates a mesh's texture as a glowing pattern). shield_emblem: a heater
shield, white with a darker inner panel, tinted blue in the game. hex_floor: a disc of hexagons fading to its rim, for
the ground under the bubble. The shield's HUD button is drawn by tools/vfx/ability_buttons.py.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path("out/shield")


def hex_points(cx, cy, r, rot=0.0):
    return [(cx + r * math.cos(rot + math.pi / 3 * k), cy + r * math.sin(rot + math.pi / 3 * k)) for k in range(6)]


def hex_shell(size=512, across=8):
    """Hexagon outlines tiling the square (flat-topped, so the left and right edges meet), with a soft halo."""
    ss = 2
    n = size * ss
    im = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(im)
    r = n / across / 1.5  # flat-topped hexagons: columns 1.5 r apart
    h = math.sqrt(3) * r
    w = max(2, int(n * 0.006))
    for col in range(-1, int(n / (1.5 * r)) + 2):
        for row in range(-1, int(n / h) + 2):
            cx = col * 1.5 * r
            cy = row * h + (h / 2 if col % 2 else 0)
            d.polygon(hex_points(cx, cy, r * 0.94), outline=255, width=w)
    line = np.asarray(im.resize((size, size), Image.LANCZOS)).astype(np.float32) / 255
    halo = np.asarray(Image.fromarray((line * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4))).astype(np.float32) / 255
    a = np.clip(np.maximum(line, halo * 1.4 * 0.5) + 0.06, 0, 1)  # a faint fill, so the cells read as glass
    save_white(a, "hex_shell.png")


def shield_shape(d, cx, top, w, hgt, fill, width=0, outline=None):
    """A heater shield: a flat top with rounded shoulders, sides curving to a point at the bottom."""
    pts = []
    for t in np.linspace(0, 1, 40):  # the right side, from the shoulder down to the point
        x = cx + w / 2 * (1 - t ** 2.2)
        y = top + hgt * 0.18 + (hgt * 0.82) * t
        pts.append((x, y))
    pts = [(cx - w / 2 + w * 0.08, top), (cx + w / 2 - w * 0.08, top), (cx + w / 2, top + hgt * 0.1)] + pts
    left = [(2 * cx - x, y) for x, y in reversed(pts)]
    poly = pts + left[1:]
    d.polygon(poly, fill=fill, outline=outline, width=width)


def shield_emblem(size=256):
    ss = 4
    n = size * ss
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    shield_shape(d, n / 2, n * 0.06, n * 0.78, n * 0.88, (255, 255, 255, 255))
    shield_shape(d, n / 2, n * 0.14, n * 0.6, n * 0.7, (190, 214, 255, 255))   # inner panel, a shade darker
    out = im.resize((size, size), Image.LANCZOS)
    glow = out.getchannel("A").filter(ImageFilter.GaussianBlur(8)).point(lambda v: int(v * 0.6))
    base = Image.new("RGBA", out.size, (255, 255, 255, 0))
    base.putalpha(glow)
    base.alpha_composite(out)
    OUT.mkdir(parents=True, exist_ok=True)
    base.save(OUT / "shield_emblem.png")
    print("wrote", OUT / "shield_emblem.png")


def hex_floor(size=512):
    ss = 2
    n = size * ss
    im = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(im)
    r = n / 9
    h = math.sqrt(3) * r
    for col in range(-6, 7):
        for row in range(-6, 7):
            cx = n / 2 + col * 1.5 * r
            cy = n / 2 + row * h + (h / 2 if col % 2 else 0)
            d.polygon(hex_points(cx, cy, r * 0.9), fill=110, outline=255, width=max(2, int(n * 0.007)))
    a = np.asarray(im.resize((size, size), Image.LANCZOS)).astype(np.float32) / 255
    yy, xx = np.mgrid[0:size, 0:size]
    rr = np.hypot(xx - size / 2, yy - size / 2) / (size / 2)
    a *= np.clip((1 - rr) / 0.35, 0, 1) ** 1.3  # fades out towards the rim
    ring = np.exp(-((rr - 0.94) / 0.02) ** 2)  # a bright rim where the bubble meets the ground
    save_white(np.clip(a + ring, 0, 1), "hex_floor.png")


def save_white(alpha, name, size=None):
    a = (np.clip(alpha, 0, 1) * 255).astype(np.uint8)
    img = Image.fromarray(a, "L")
    out = Image.merge("RGBA", (Image.new("L", img.size, 255),) * 3 + (img,))
    OUT.mkdir(parents=True, exist_ok=True)
    out.save(OUT / name)
    print("wrote", OUT / name)


def preview():
    bg = Image.new("RGBA", (1024, 300), (30, 34, 54, 255))
    for i, (name, col) in enumerate([("hex_shell.png", (90, 180, 255)), ("hex_floor.png", (90, 180, 255)),
                                     ("shield_emblem.png", (80, 170, 255))]):
        im = Image.open(OUT / name).convert("RGBA").resize((240, 240))
        if col:
            tile = Image.new("RGBA", im.size, col + (255,))
            tile = Image.composite(tile, Image.new("RGBA", im.size, (0, 0, 0, 0)), im.getchannel("A"))
            if name == "shield_emblem.png":
                tile = Image.fromarray((np.asarray(im).astype(np.float32) * np.array([col[0], col[1], col[2], 255]) / 255).astype(np.uint8))
            im = tile
        bg.alpha_composite(im, (16 + i * 252, 30))
    bg.convert("RGB").save(OUT / "preview.jpg", quality=90)
    print("wrote", OUT / "preview.jpg")


if __name__ == "__main__":
    hex_shell()
    shield_emblem()
    hex_floor()
    preview()
