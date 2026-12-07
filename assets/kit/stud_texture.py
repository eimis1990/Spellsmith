"""Draws the stud texture: the images of the "Studs" MaterialVariant that gives every solid part in the world one stud
per stud of surface on every face (wiki/concepts/art-style.md).

    python assets/kit/stud_texture.py            writes assets/kit/studs/ (git-ignored)

Writes studs_color.png (near-white, so Roblox tints it with each part's own colour), studs_normal.png (OpenGL, Y+:
round studs with steep sides) and studs_rough.png. One image covers 2 x 2 studs, so the variant's StudsPerTile is 2.
The images live on Roblox; uploaded 2026-12-07 through the Studio MCP upload_image tool as
    studs_color.png  rbxassetid://124381467372321
    studs_normal.png rbxassetid://87888372857697
    studs_rough.png  rbxassetid://130252195971063
Not in use since 2026-12-07: the owner preferred small classic studs, and studio/build_map.luau now gives the
variant the classic Studs maps of the Resurface plugin. Kept to draw our own stud images again; after changing the
drawing, upload again and put the new ids and StudsPerTile 2 in studio/build_map.luau.
"""
import math
import sys
from pathlib import Path

from PIL import Image

OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent / "studs"
N = 256  # pixels per image
STUDS = 2  # studs across the image
CELL = N / STUDS
R_TOP = 0.255  # flat top of the stud, in studs
R_OUT = 0.30  # outer edge of the stud's side
HEIGHT = 0.55  # relative height used for the normal strength


def stud_height(u, v):
    """Height (0..1) at a point; u, v in studs inside one cell, the stud centred at (0.5, 0.5)."""
    r = math.hypot(u - 0.5, v - 0.5)
    if r <= R_TOP:
        return 1.0
    if r >= R_OUT:
        return 0.0
    t = (r - R_TOP) / (R_OUT - R_TOP)
    return 1.0 - t * t * (3 - 2 * t)  # smooth side


def height(px, py):
    u = (px % CELL) / CELL
    v = (py % CELL) / CELL
    return stud_height(u, v)


SS = 4  # supersampling for the colour map
color = Image.new("RGB", (N, N))
normal = Image.new("RGB", (N, N))
rough = Image.new("L", (N, N), 150)
cp, np_ = color.load(), normal.load()
for y in range(N):
    for x in range(N):
        # colour: white, a soft contact shadow round the stud's foot, a faint rim on its top edge
        acc = 0.0
        for sy in range(SS):
            for sx in range(SS):
                u = ((x + (sx + 0.5) / SS) % CELL) / CELL
                v = ((y + (sy + 0.5) / SS) % CELL) / CELL
                r = math.hypot(u - 0.5, v - 0.5)
                c = 1.0
                if R_OUT <= r < R_OUT + 0.07:
                    c -= 0.16 * (1 - (r - R_OUT) / 0.07)  # contact shadow on the surface
                elif R_TOP < r < R_OUT:
                    c -= 0.07  # the stud's side reads a touch darker
                elif r <= R_TOP:
                    c = 1.0
                acc += c
        g = int(round(255 * acc / (SS * SS)))
        cp[x, y] = (g, g, g)
        # normal from the height field (image y runs down; OpenGL normal maps have green = up = -image y)
        hx = (height(x + 1, y) - height(x - 1, y)) / 2
        hy = (height(x, y + 1) - height(x, y - 1)) / 2
        k = HEIGHT * CELL * 0.08
        nx, ny, nz = -hx * k, hy * k, 1.0
        ln = math.sqrt(nx * nx + ny * ny + nz * nz)
        nx, ny, nz = nx / ln, ny / ln, nz / ln
        np_[x, y] = (int(round((nx * 0.5 + 0.5) * 255)), int(round((ny * 0.5 + 0.5) * 255)), int(round((nz * 0.5 + 0.5) * 255)))

OUT.mkdir(parents=True, exist_ok=True)
color.save(OUT / "studs_color.png")
normal.save(OUT / "studs_normal.png")
rough.save(OUT / "studs_rough.png")
print("wrote", OUT)
