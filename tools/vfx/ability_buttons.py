"""The two ability buttons of the HUD (wiki/concepts/hud-and-spellbook.md): Teleport and Shield, as a matched pair.

    cd assets/vfx                                    (git-ignored working folder)
    python -I ../../tools/vfx/ability_buttons.py     -> out/buttons/teleport_button.png, shield_button.png, preview.jpg

Each is the HUD's round gold-framed button (the dash button's frame from the HUD atlas, assets/ui/hud/out/hud1.png,
with its four purple gems) with a new glossy face and a cream icon with a gold edge, set a little above the middle so
the label under it ("Teleport", "Shield") does not cover it. Teleport: a violet face, an arc arrow leaping from a
fading dotted trail to a four-point sparkle. Shield: a blue face, a heater shield with a blue star.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path("out/buttons")
ATLAS = Path("../ui/hud/out/hud1.png")
DASH = (586, 2, 200, 200)  # the dash button's rect in hud1.png (HUDArt.rects.dash)
SS = 4
CREAM, GOLD = (255, 250, 236, 255), (255, 206, 96, 255)


def face(btn, deep, mid, hi):
    """Paints a glossy face inside the gold ring: light at the top left, deep at the rim, a soft white gloss."""
    size = btn.size[0]
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    cx = cy = size / 2
    rr = np.hypot(xx - cx, yy - cy)
    face_r = size * 0.385
    t = np.clip(rr / face_r, 0, 1)
    light = np.clip(1 - np.hypot(xx - cx * 0.8, yy - cy * 0.72) / (face_r * 1.6), 0, 1)
    c = np.array(mid) * (1 - t[..., None]) + np.array(deep) * t[..., None]
    c = c * (1 - light[..., None] * 0.7) + np.array(hi) * light[..., None] * 0.7
    col = np.zeros((size, size, 4), np.float32)
    col[..., :3] = c
    col[..., 3] = np.clip(face_r + 0.5 - rr, 0, 1) * 255
    out = btn.copy()
    out.alpha_composite(Image.fromarray(col.astype(np.uint8), "RGBA"))
    gloss = Image.new("L", (size, size), 0)
    ImageDraw.Draw(gloss).ellipse((cx - face_r * 0.8, cy - face_r * 0.92, cx + face_r * 0.8, cy + face_r * 0.1), fill=70)
    gloss = np.asarray(gloss.filter(ImageFilter.GaussianBlur(6))).astype(np.float32) * np.clip(face_r - rr, 0, 1)
    out.alpha_composite(Image.merge("RGBA", (Image.new("L", out.size, 255),) * 3 + (Image.fromarray(gloss.astype(np.uint8)),)))
    return out


def stamp(out, icon, shadow_rgb):
    """Lays the supersampled icon on the button with a soft shadow under it."""
    icon = icon.resize(out.size, Image.LANCZOS)
    shadow = Image.new("RGBA", out.size, shadow_rgb + (0,))
    shadow.putalpha(icon.getchannel("A").filter(ImageFilter.GaussianBlur(3)).point(lambda v: int(v * 0.55)))
    out.alpha_composite(shadow, (2, 4))
    out.alpha_composite(icon)
    return out


def star4(d, x, y, s, fill, waist=0.3):
    d.polygon([(x, y - s), (x + s * waist, y - s * waist), (x + s, y), (x + s * waist, y + s * waist),
               (x, y + s), (x - s * waist, y + s * waist), (x - s, y), (x - s * waist, y - s * waist)], fill=fill)


def shield_shape(d, cx, top, w, hgt, fill):
    pts = []
    for t in np.linspace(0, 1, 40):
        pts.append((cx + w / 2 * (1 - t ** 2.2), top + hgt * 0.18 + hgt * 0.82 * t))
    pts = [(cx - w / 2 + w * 0.08, top), (cx + w / 2 - w * 0.08, top), (cx + w / 2, top + hgt * 0.1)] + pts
    d.polygon(pts + [(2 * cx - x, y) for x, y in reversed(pts)][1:], fill=fill)


def arc_points(n, cx, cy, r, a0, a1):
    return [(cx + r * math.cos(a), cy + r * math.sin(a)) for a in np.linspace(a0, a1, 60)]


def teleport_icon(size):
    n = size * SS
    icon = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(icon)
    # the arc: from low on the left, high over the middle, down towards the sparkle on the right
    cx, cy, r = n * 0.47, n * 0.6, n * 0.21
    a0, a1 = math.radians(195), math.radians(318)
    path = arc_points(n, cx, cy, r, a0, a1)
    for width, colour in ((int(n * 0.085), GOLD), (int(n * 0.05), CREAM)):
        d.line(path, fill=colour, width=width, joint="curve")
        for px, py in (path[0],):  # a round start
            h = width / 2
            d.ellipse((px - h, py - h, px + h, py + h), fill=colour)
    # the arrowhead, pointing along the arc where it ends (its tangent, down and to the right)
    ex, ey = path[-1]
    a = a1 + math.pi / 2
    length, spread = n * 0.11, 2.55
    tip = (ex + math.cos(a) * length * 0.75, ey + math.sin(a) * length * 0.75)
    back = lambda s: (ex + math.cos(a + s * spread) * length * 0.55, ey + math.sin(a + s * spread) * length * 0.55)
    d.polygon([tip, back(1), back(-1)], fill=GOLD)
    mid = lambda p, k: (ex + (p[0] - ex) * k, ey + (p[1] - ey) * k)
    d.polygon([mid(tip, 0.62), mid(back(1), 0.55), mid(back(-1), 0.55)], fill=CREAM)
    # a fading dotted trail before the arc's start
    sx, sy = path[0]
    for fx, rad, alpha in ((0.075, 0.03, 230), (0.15, 0.023, 170), (0.215, 0.017, 110)):
        x, y = sx - n * fx * 0.55, sy + n * fx * 0.4
        d.ellipse((x - n * rad, y - n * rad, x + n * rad, y + n * rad), fill=(255, 250, 236, alpha))
    # the sparkle where it lands, just past the arrowhead
    star4(d, tip[0] + n * 0.075, tip[1] - n * 0.07, n * 0.105, GOLD)
    star4(d, tip[0] + n * 0.075, tip[1] - n * 0.07, n * 0.072, CREAM)
    return icon


def shield_icon(size):
    n = size * SS
    icon = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(icon)
    top = n * 0.25
    shield_shape(d, n / 2, top, n * 0.4, n * 0.44, GOLD)
    shield_shape(d, n / 2, top + n * 0.025, n * 0.34, n * 0.385, CREAM)
    star4(d, n / 2, top + n * 0.18, n * 0.09, (70, 150, 245, 255))
    return icon


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    atlas = Image.open(ATLAS).convert("RGBA")
    x, y, w, h = DASH
    frame = atlas.crop((x, y, x + w, y + h))
    teleport = stamp(face(frame, (70, 24, 140), (140, 70, 226), (226, 180, 255)), teleport_icon(w), (40, 10, 70))
    shield = stamp(face(frame, (18, 64, 168), (46, 132, 236), (150, 214, 255)), shield_icon(w), (8, 20, 60))
    teleport.save(OUT / "teleport_button.png")
    shield.save(OUT / "shield_button.png")
    bg = Image.new("RGBA", (440, 220), (30, 34, 54, 255))
    bg.alpha_composite(shield, (10, 10))
    bg.alpha_composite(teleport, (230, 10))
    bg.convert("RGB").save(OUT / "preview.jpg", quality=92)
    print("wrote", OUT / "teleport_button.png", OUT / "shield_button.png", OUT / "preview.jpg")


if __name__ == "__main__":
    main()
