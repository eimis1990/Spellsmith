"""The Battle Arena's healing pads' sprite (wiki/entities/battle-arena-map.md), since 2026-12-13, at the owner's word:
"if player steps it starts healing player (with nice particle effect and + symbols rising up while it's active)".

    cd assets/vfx                                    (git-ignored working folder)
    python -I ../../tools/vfx/heal_textures.py       -> out/heal/plus.png, preview.jpg

plus: a rounded white cross with a soft halo, on transparent, 128 x 128; ArenaService's healing emitters tint it green.
"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path("out/heal")


def plus(n=128):
    yy, xx = np.mgrid[0:n, 0:n]
    x, y = (xx - n / 2 + 0.5) / (n / 2), (yy - n / 2 + 0.5) / (n / 2)
    arm, long_, round_ = 0.17, 0.62, 0.08

    def bar(a, b):  # a rounded rectangle |a| <= long_, |b| <= arm, as a signed distance
        dx, dy = np.abs(a) - (long_ - round_), np.abs(b) - (arm - round_)
        outside = np.hypot(np.maximum(dx, 0), np.maximum(dy, 0))
        inside = np.minimum(np.maximum(dx, dy), 0)
        return outside + inside - round_

    d = np.minimum(bar(x, y), bar(y, x))
    body = np.clip(0.5 - d * n / 2 / 1.5, 0, 1)  # antialiased edge
    halo = 0.45 * np.exp(-np.maximum(d, 0) / 0.09)
    rim = np.clip(1 - np.hypot(x, y) / 1.0, 0, 1) ** 0.4
    alpha = np.clip(np.maximum(body, halo * rim), 0, 1)
    rgba = np.zeros((n, n, 4), dtype=np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = (alpha * 255).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(OUT / "plus.png")
    bg = np.zeros((n, n, 3), dtype=np.float32) + 20
    Image.fromarray(np.clip(bg + alpha[..., None] * np.array([110, 255, 140]), 0, 255).astype(np.uint8)).resize((256, 256)).save(OUT / "preview.jpg")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    plus()
    print("wrote", OUT)
