"""The aurora's curtain texture (wiki/entities/mission-4-map.md): one tall white image a Beam stretches along each ribbon
of the aurora MissionLook draws over Mission 4. Its left and right edges fade out softly, so the overlapping ribbons
read as one sheet of light instead of hard-edged slabs; faint vertical rays run through it, and its top (which a Beam
draws at Attachment0, the curtain's foot) is a little brighter, as an aurora's lower edge is.

    python tools/vfx/aurora_texture.py        writes assets/vfx/aurora/aurora_curtain.png (git-ignored)

Upload it through the Studio MCP's upload_image and put its id in MissionLook.luau's AURORA_TEXTURE.
"""
from pathlib import Path

import numpy as np
from PIL import Image

W, H = 256, 512
OUT = Path("assets/vfx/aurora")


def main():
    rng = np.random.default_rng(17)
    x = np.linspace(0, 1, W)
    y = np.linspace(0, 1, H)[:, None]
    # soft sides: a smooth bump across the width
    across = np.sin(np.pi * x) ** 1.6
    # rays: a few sines of random phase, and a little noise smoothed along the rays
    rays = np.zeros(W)
    for k, amp in ((3, 0.22), (7, 0.16), (13, 0.1), (23, 0.06)):
        rays += amp * np.sin(2 * np.pi * (k * x + rng.random()))
    rays += np.convolve(rng.normal(0, 0.12, W), np.ones(9) / 9, mode="same")
    rays = np.clip(0.78 + rays, 0.35, 1.0)
    # along the curtain: a brighter foot at the top, fading gently to the far end
    along = 0.75 + 0.35 * np.exp(-y / 0.08) - 0.25 * y
    alpha = np.clip(across[None, :] * rays[None, :] * along, 0, 1)
    rgba = np.zeros((H, W, 4), np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = (alpha * 255).astype(np.uint8)
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(rgba, "RGBA").save(OUT / "aurora_curtain.png")
    print("wrote", OUT / "aurora_curtain.png")


if __name__ == "__main__":
    main()
