"""Round icons for the game passes on Roblox (wiki/concepts/shop.md).

Roblox trims a game pass's icon to a circle, which would cut the corners off the Shop's pictures (the VIP pillow's
tassels, Sky Walker's wings, the 2x Coins coins). This puts each pass picture on a disc like the HUD's round buttons:
a violet disc with a soft glow behind the picture and a gold rim, the picture scaled to sit inside the rim.

    python tools/ui_art/pass_icons.py

Reads assets/ui/gen/shop/final/<piece>.png (gen_ui.py's "shop" set) and writes assets/ui/gen/shop/pass_icons/<piece>.png,
512 x 512, clear outside the circle. tools/store_products.py uploads them with the passes; the developer products
(potions, bundles) use the Shop's pictures as they are, as the coin packs do.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/ui/gen/shop/final"
OUT = ROOT / "assets/ui/gen/shop/pass_icons"
SIZE = 512
SS = 2  # drawn at twice the size, then scaled down, for smooth edges

# each pass picture and the glow behind it
GLOW = {
    "vip": (255, 196, 86),
    "coins2x": (255, 200, 96),
    "xp2x": (170, 130, 255),
    "holster": (196, 140, 255),
    "skywalker": (140, 200, 255),
}
RIM_IN, RIM_OUT = 0.885, 0.995  # the gold rim, as fractions of the radius
FIT = 0.85  # the picture's solid part fits inside this fraction of the radius

DISC_MID = np.array([104, 60, 170], float)  # violet at the centre ...
DISC_EDGE = np.array([28, 12, 58], float)  # ... to deep indigo at the rim
GOLD_TOP = np.array([255, 238, 168], float)
GOLD_MID = np.array([232, 174, 62], float)
GOLD_LOW = np.array([132, 82, 18], float)
GOLD_LINE = np.array([66, 34, 6], float)


def lerp(a, b, t):
    return a + (b - a) * t[..., None]


def badge(piece, glow):
    s = SIZE * SS
    yy, xx = np.mgrid[0:s, 0:s].astype(float)
    c = (s - 1) / 2
    r = np.hypot(xx - c, yy - c) / (s / 2)  # 0 at the centre, 1 at the edge
    v = yy / (s - 1)  # 0 at the top, 1 at the bottom

    # the disc: a radial violet, a glow behind the picture, a faint gloss over the top half
    t = np.clip(r / RIM_IN, 0, 1) ** 1.3
    rgb = lerp(DISC_MID, DISC_EDGE, t)
    a = 0.55 * np.exp(-((r / 0.5) ** 2))
    rgb = lerp(rgb, np.array(glow, float), a)
    gloss = np.clip(1 - ((xx - c) / (0.72 * s / 2)) ** 2 - ((yy - (c - 0.42 * s / 2)) / (0.40 * s / 2)) ** 2, 0, 1)
    rgb = lerp(rgb, np.full(3, 255.0), 0.10 * gloss ** 0.8)
    base = Image.fromarray(np.uint8(np.clip(rgb, 0, 255)), "RGB").convert("RGBA")

    # the picture, its solid part (alpha over 96) centred and scaled to fit the circle FIT
    pic = Image.open(SRC / f"{piece}.png").convert("RGBA")
    al = np.asarray(pic.getchannel("A"))
    ys, xs = np.nonzero(al > 96)
    bx, by = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
    reach = np.hypot(xs - bx, ys - by).max()
    scale = min(FIT * (s / 2) / reach, 0.92 * s / pic.width)
    w = round(pic.width * scale)
    pic = pic.resize((w, w), Image.LANCZOS)
    at = (round(c - bx * scale), round(c - by * scale))

    # a soft shadow under the picture, then the picture, both kept inside the rim
    layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    layer.paste(pic, at, pic)
    shadow_a = layer.getchannel("A").filter(ImageFilter.GaussianBlur(10 * SS))
    shadow = Image.new("RGBA", (s, s), (10, 4, 24, 0))
    shadow.putalpha(shadow_a.point(lambda x: int(x * 0.5)))
    shadow = shadow.transform((s, s), Image.AFFINE, (1, 0, 0, 0, 1, -5 * SS))
    inside = Image.fromarray(np.uint8((r < RIM_IN) * 255), "L")
    for part in (shadow, layer):
        part.putalpha(Image.fromarray(np.uint8(np.asarray(part.getchannel("A")) * (np.asarray(inside) / 255)), "L"))
        base = Image.alpha_composite(base, part)

    # the gold rim: light at the top to dark at the bottom, a dark line at both edges
    g = np.where(v[..., None] < 0.5, lerp(GOLD_TOP, GOLD_MID, v * 2), lerp(GOLD_MID, GOLD_LOW, (v - 0.5) * 2))
    band = (r - RIM_IN) / (RIM_OUT - RIM_IN)  # 0 at the rim's inner edge, 1 at its outer edge
    shine = np.clip(1 - np.abs(band - 0.4) / 0.4, 0, 1) ** 1.5  # a lighter line along the rim
    g = lerp(g, np.full(3, 255.0), 0.35 * shine)
    edge = (band < 0.12) | (band > 0.86)
    g[edge] = GOLD_LINE
    rim = np.dstack([np.clip(g, 0, 255), ((r >= RIM_IN) & (r <= RIM_OUT)) * 255.0])
    base = Image.alpha_composite(base, Image.fromarray(np.uint8(rim), "RGBA"))

    # clear outside the circle
    base.putalpha(Image.fromarray(np.uint8((r <= RIM_OUT) * np.asarray(base.getchannel("A"))), "L"))
    return base.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for piece, glow in GLOW.items():
        badge(piece, glow).save(OUT / f"{piece}.png")
        print("wrote", OUT / f"{piece}.png")


if __name__ == "__main__":
    main()
