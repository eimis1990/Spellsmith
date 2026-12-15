"""The cape trail's textures (wiki/entities/wizard-capes.md), since 2026-12-13, at the owner's word: "improve our trail
affect, I want that trails would be not just simple line".

    cd assets/vfx                                    (git-ignored working folder)
    python -I ../../tools/vfx/cape_trail_textures.py -> out/cape_trail/ribbon.png, streak.png, star.png, preview.jpg

All white on transparent; the game tints them with the cape's colours. ribbon: the trail's main band, 512 x 128, its
x along the trail and repeating (a Trail in Wrap mode), soft at its edges, with wavy wisps, a brighter core and a few
sparks. streak: a soft thin line with bright beads along it, for the core and the twisting streamers. star: a
four-pointed glint with a halo, for the dust a cape sheds along its path.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path("out/cape_trail")
RNG = np.random.default_rng(13)


def save(alpha, name):
    a = np.clip(alpha, 0, 1)
    rgba = np.zeros(a.shape + (4,), dtype=np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = (a * 255).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(OUT / name)
    return a


def ribbon(w=512, h=128):
    u = np.linspace(0, 1, w, endpoint=False)[None, :]
    v = np.linspace(0, 1, h)[:, None]
    tau = 2 * math.pi
    alpha = 0.55 * np.exp(-(((v - 0.5) / 0.3) ** 4))  # the soft body of the band (0.32 until the trail read too faint)
    # wisps: thin curling streaks at different heights, each broken into strands along the trail (whole periods, so
    # the texture repeats seamlessly)
    for i in range(7):
        c = 0.5 + RNG.uniform(-0.3, 0.3)
        amp = RNG.uniform(0.03, 0.09)
        k, m = RNG.integers(1, 4), RNG.integers(2, 6)
        ph, ps = RNG.uniform(0, tau), RNG.uniform(0, tau)
        width = RNG.uniform(0.018, 0.04)
        centre = c + amp * np.sin(tau * (k * u) + ph)
        strand = np.clip(np.sin(tau * m * u + ps), 0, 1) ** 1.5
        fade = np.exp(-(((c - 0.5) / 0.38) ** 2))  # wisps near the edges are fainter
        alpha = alpha + 0.95 * fade * strand * np.exp(-(((v - centre) / width) ** 2))
    # the core: a bright line down the middle that pulses along the trail
    pulse = 0.65 + 0.35 * np.sin(tau * 4 * u) ** 2
    alpha = alpha + 0.7 * pulse * np.exp(-(((v - 0.5) / 0.055) ** 2))
    # sparks
    yy, xx = np.mgrid[0:h, 0:w]
    for _ in range(26):
        cx, cy = RNG.uniform(0, w), RNG.normal(h / 2, h * 0.16)
        r = RNG.uniform(1.2, 2.6)
        dx = np.minimum(np.abs(xx - cx), w - np.abs(xx - cx))  # wraps along the trail
        alpha = alpha + RNG.uniform(0.6, 1.0) * np.exp(-((dx ** 2 + (yy - cy) ** 2) / (2 * r * r)))
    edge = np.exp(-(((v - 0.5) / 0.47) ** 8))  # nothing reaches the band's very edge
    return save(alpha * edge, "ribbon.png")


def streak(w=256, h=64):
    u = np.linspace(0, 1, w, endpoint=False)[None, :]
    v = np.linspace(0, 1, h)[:, None]
    line = np.exp(-(((v - 0.5) / 0.16) ** 2))
    beads = 0.55 + 0.45 * np.clip(np.sin(2 * math.pi * 3 * u), 0, 1) ** 3
    core = np.exp(-(((v - 0.5) / 0.06) ** 2))
    return save(0.75 * line * beads + 0.5 * core, "streak.png")


def star(n=128):
    yy, xx = np.mgrid[0:n, 0:n]
    x, y = (xx - n / 2 + 0.5) / (n / 2), (yy - n / 2 + 0.5) / (n / 2)
    r = np.hypot(x, y)
    halo = 0.55 * np.exp(-(r / 0.22) ** 2) + 0.25 * np.exp(-(r / 0.5) ** 2)
    rays = np.exp(-np.abs(y) / 0.035) * np.exp(-np.abs(x) / 0.45) + np.exp(-np.abs(x) / 0.035) * np.exp(-np.abs(y) / 0.45)
    d1, d2 = (x + y) / math.sqrt(2), (x - y) / math.sqrt(2)
    diag = 0.35 * (np.exp(-np.abs(d1) / 0.03) * np.exp(-np.abs(d2) / 0.22) + np.exp(-np.abs(d2) / 0.03) * np.exp(-np.abs(d1) / 0.22))
    rim = np.clip(1 - r, 0, 1) ** 0.5  # nothing at the square's edge
    return save((halo + rays + diag) * rim, "star.png")


def preview(images):
    tiles = []
    for a, tint in zip(images, [(150, 120, 255), (120, 220, 255), (255, 210, 120)]):
        h, w = a.shape
        bg = np.zeros((h, w, 3), dtype=np.float32) + 20
        col = np.array(tint, dtype=np.float32)
        img = bg + a[..., None] * col  # additive, as the game draws them
        tiles.append(Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).resize((w * 384 // max(h, 1) if h < w else 384, 384 if h >= w else 384 * h // w * 1)))
    width = sum(t.width for t in tiles) + 20 * (len(tiles) + 1)
    sheet = Image.new("RGB", (width, 424), (10, 10, 14))
    x = 20
    for t in tiles:
        sheet.paste(t, (x, 20))
        x += t.width + 20
    sheet.save(OUT / "preview.jpg", quality=90)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    preview([ribbon(), streak(), star()])
    print("wrote", OUT)
