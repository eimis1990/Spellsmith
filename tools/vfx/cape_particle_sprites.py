"""Draws two particle sprites for the capes of 2026-12-14 (wiki/entities/wizard-capes.md), white on transparent, so the
emitters can tint them (studio/build_cape_fx.luau):

    cd assets/vfx          (git-ignored working folder)
    python -I ../../tools/vfx/cape_particle_sprites.py     -> out/cape_sprites/cape_petal.png, cape_feather.png (256 px)

cape_petal    a cherry petal: a rounded teardrop with the notch at its tip, a soft fold down the middle (Sakura Mantle)
cape_feather  a small feather: a slender vane round a quill, faint barbs (Phoenix Plume)
Upload them through Studio's upload_image and put the ids in build_cape_fx.luau's PETAL and FEATHER.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path("out/cape_sprites")
SIZE, SS = 256, 4


def petal():
    s = SIZE * SS
    img = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(img)
    pts = []
    for k in range(200):
        t = k / 200 * 2 * math.pi
        x = math.sin(t)
        y = -math.cos(t)
        w = 0.55 * (1 - 0.35 * y)  # wider at the top, narrowing to the stem
        r = 0.42
        px = s / 2 + x * w * r * s
        py = s / 2 + y * r * s * 1.05
        if y < -0.92 and abs(x) < 0.28:  # the notch at the tip
            py += (0.28 - abs(x)) * 0.25 * s
        pts.append((px, py))
    d.polygon(pts, fill=255)
    a = np.asarray(img.resize((SIZE, SIZE), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.8)), np.float32) / 255
    yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / SIZE
    fold = 1 - 0.18 * np.exp(-((xx - 0.5) / 0.03) ** 2)  # a soft crease down the middle
    shade = (0.82 + 0.18 * (1 - yy)) * fold
    rgb = np.dstack([shade, shade, shade]) * 255
    return Image.fromarray(np.dstack([rgb, a * 255]).clip(0, 255).astype(np.uint8), "RGBA")


def feather():
    s = SIZE * SS
    img = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(img)
    pts_l, pts_r = [], []
    for k in range(101):
        t = k / 100
        y = s * (0.08 + 0.84 * t)
        w = s * 0.17 * math.sin(math.pi * min(1, 0.1 + 0.95 * t)) ** 0.7 * (1 - 0.6 * t ** 3)
        pts_l.append((s / 2 - w, y))
        pts_r.append((s / 2 + w * 0.9, y))
    d.polygon(pts_l + pts_r[::-1], fill=230)
    for k in range(18):  # barbs: thin darker lines angled off the quill
        y = s * (0.15 + 0.045 * k)
        d.line((s / 2, y, s / 2 - s * 0.15, y - s * 0.06), fill=170, width=SS * 2)
        d.line((s / 2, y, s / 2 + s * 0.14, y - s * 0.06), fill=170, width=SS * 2)
    d.line((s / 2, s * 0.06, s / 2, s * 0.95), fill=255, width=SS * 5)  # the quill
    a = np.asarray(img.resize((SIZE, SIZE), Image.LANCZOS), np.float32) / 255
    shade = np.clip(a * 1.15, 0, 1)
    alpha = (a > 0.02).astype(np.float32) * np.clip(a * 3, 0, 1)
    rgb = np.dstack([shade, shade, shade]) * 255
    return Image.fromarray(np.dstack([rgb, alpha * 255]).clip(0, 255).astype(np.uint8), "RGBA")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    petal().save(OUT / "cape_petal.png")
    feather().save(OUT / "cape_feather.png")
    print("wrote", OUT / "cape_petal.png", OUT / "cape_feather.png")
