"""Draws the glowing twins of the meta windows' square tile and row plate from the plain ones
(wiki/concepts/gui-art.md): the velvet turned royal violet with a golden radiance and faint rays rising from its lower
middle, the gold frame brightened. fal.ai's balance ran out on 2026-12-14 before these pieces' takes were made; a
generated take can replace either.

    cd assets/ui
    python ../../tools/ui_art/tile_hot.py     gen/meta/final/tile.png -> tileHot.png, row.png -> rowHot.png
"""
import math

from PIL import Image, ImageChops, ImageFilter


def hot(source, target, reach_x, reach_y, strength):
    tile = Image.open(source).convert("RGBA")
    w, h = tile.size
    px = tile.load()
    # the frame is the gold (red well above blue); the velvet is the rest of the solid part
    frame = Image.new("L", (w, h), 0)
    fp = frame.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and r > b + 34 and r > 90:
                fp[x, y] = 255
    frame = frame.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    alpha = tile.getchannel("A")
    velvet = ImageChops.multiply(alpha, ImageChops.invert(frame))
    r, g, b, _ = tile.split()
    lift = Image.merge("RGB", (r.point(lambda v: min(255, int(v * 1.42 + 10))), g.point(lambda v: min(255, int(v * 1.08 + 2))),
                               b.point(lambda v: min(255, int(v * 1.62 + 18)))))
    glow = Image.new("L", (w, h), 0)
    gp = glow.load()
    cx, cy = w / 2, h * 0.95
    for y in range(h):
        for x in range(w):
            dx, dy = (x - cx) / (w * reach_x), (y - cy) / (h * reach_y)
            d = math.hypot(dx, dy)
            if d < 1:
                rays = 0.84 + 0.16 * math.cos(math.atan2(-dy * h * reach_y, dx * w * reach_x) * 14)
                gp[x, y] = int(strength * (1 - d) ** 1.6 * rays)
    glow = glow.filter(ImageFilter.GaussianBlur(5))
    lit = Image.composite(Image.new("RGB", (w, h), (255, 190, 84)), lift, glow)
    inside = Image.composite(lit, tile.convert("RGB"), velvet)
    bright = Image.merge("RGB", tuple(c.point(lambda v: min(255, int(v * 1.16 + 8))) for c in tile.convert("RGB").split()))
    out = Image.composite(bright, inside, frame).convert("RGBA")
    out.putalpha(alpha)
    out.save(target)
    print(target, out.size)


hot("gen/meta/final/tile.png", "gen/meta/final/tileHot.png", 0.52, 0.60, 190)
hot("gen/meta/final/row.png", "gen/meta/final/rowHot.png", 0.42, 1.25, 150)
