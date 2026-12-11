"""The ten magic circles (wiki/entities/magic-circles.md): spell aim circles and ground sigils, after the owner's
reference sheet of 2026-12-11 (raw/2026-12-11-art-magic-circle-references.webp). Original designs, drawn here line by
line; nothing is traced from the sheet.

    cd assets/vfx                                  (git-ignored working folder)
    python -I ../../tools/vfx/magic_circles.py     -> out/circles/<name>_outer.png, <name>_inner.png (1024 px),
                                                      out/circles/rune_motes.png (2 x 2 glyph sheet), preview sheets

Each design is two layers that fill the same square, so the client lays them on one disc and turns them against each
other: the outer layer holds the rings and the rune band (radius 0.70 to 1), the inner one the sigil. Both are white on
transparent with a soft halo, so Roblox tints them (ImageLabel.ImageColor3) and one design serves any colour and size.
Seeds are fixed: the same files every run. Upload out/circles/ through the Studio MCP upload_image tool (serve it with
python -m http.server) and put the ids in src/StarterPlayerScripts/Spellsmith/SpellsmithClient/MagicCircles.luau.
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path("out/circles")
SIZE = 1024
SS = 2                      # drawn at twice the size, then reduced
N = SIZE * SS
C = N / 2
LINE = 0.0135               # the main line width, as a share of the radius: about 14 px at 1024


def px(r):
    return r * C * 0.985


class Canvas:
    def __init__(self):
        self.im = Image.new("L", (N, N), 0)
        self.d = ImageDraw.Draw(self.im)

    def w(self, k=1.0):
        return max(2, int(px(LINE) * k))

    def ring(self, r, k=1.0):
        R = px(r)
        self.d.ellipse((C - R, C - R, C + R, C + R), outline=255, width=self.w(k))

    def disc(self, x, y, r, fill=255):
        R = px(r)
        self.d.ellipse((C + px(x) - R, C + px(y) - R, C + px(x) + R, C + px(y) + R), fill=fill)

    def circle_at(self, x, y, r, k=1.0):
        R = px(r)
        self.d.ellipse((C + px(x) - R, C + px(y) - R, C + px(x) + R, C + px(y) + R), outline=255, width=self.w(k))

    def line(self, pts, k=1.0, closed=False):
        p = [(C + px(x), C + px(y)) for x, y in pts]
        if closed:
            p = p + [p[0]]
        self.d.line(p, fill=255, width=self.w(k), joint="curve")
        for q in (p[0], p[-1]):  # round caps
            h = self.w(k) / 2
            self.d.ellipse((q[0] - h, q[1] - h, q[0] + h, q[1] + h), fill=255)

    def polar(self, r, a):
        return (r * math.cos(a), r * math.sin(a))

    def polygon(self, n, r, rot=0.0, k=1.0):
        self.line([self.polar(r, rot + 2 * math.pi * i / n) for i in range(n)], k, closed=True)

    def star(self, n, step, r, rot=0.0, k=1.0):
        """The star polygon {n/step}: each vertex joined to the one `step` further round."""
        g = math.gcd(n, step)
        for s in range(g):
            idx, pts = s, []
            for _ in range(n // g):
                pts.append(self.polar(r, rot + 2 * math.pi * idx / n - math.pi / 2))
                idx = (idx + step) % n
            self.line(pts, k, closed=True)

    def arc(self, r, a0, a1, k=1.0):
        R = px(r)
        self.d.arc((C - R, C - R, C + R, C + R), math.degrees(a0), math.degrees(a1), fill=255, width=self.w(k))

    def ticks(self, n, r0, r1, k=0.7, rot=0.0, every=0, r1_major=None):
        for i in range(n):
            a = rot + 2 * math.pi * i / n
            r_end = r1_major if every and i % every == 0 and r1_major else r1
            self.line([self.polar(r0, a), self.polar(r_end, a)], k)

    def dots(self, n, r, size, rot=0.0):
        for i in range(n):
            x, y = self.polar(r, rot + 2 * math.pi * i / n)
            self.disc(x, y, size)

    def wavy(self, r, amp, waves, phase=0.0, k=1.0):
        pts = [self.polar(r + amp * math.sin(waves * t + phase), t) for t in np.linspace(0, 2 * math.pi, 720)]
        self.line(pts, k, closed=True)

    def lens(self, cx, cy, length, width, angle, k=0.8, fill=False):
        """A leaf or eye: two arcs meeting at points `length` apart, `width` across, turned to `angle`."""
        pts = []
        for t in np.linspace(-1, 1, 40):
            pts.append((t * length / 2, width / 2 * (1 - t * t)))
        for t in np.linspace(1, -1, 40):
            pts.append((t * length / 2, -width / 2 * (1 - t * t)))
        ca, sa = math.cos(angle), math.sin(angle)
        pts = [(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in pts]
        if fill:
            self.d.polygon([(C + px(x), C + px(y)) for x, y in pts], fill=255)
        else:
            self.line(pts, k, closed=True)

    def crescent(self, cx, cy, r, cut, angle):
        layer = Image.new("L", (N, N), 0)
        d = ImageDraw.Draw(layer)
        R = px(r)
        X, Y = C + px(cx), C + px(cy)
        d.ellipse((X - R, Y - R, X + R, Y + R), fill=255)
        ox, oy = math.cos(angle) * px(cut), math.sin(angle) * px(cut)
        R2 = R * 0.86
        d.ellipse((X + ox - R2, Y + oy - R2, X + ox + R2, Y + oy + R2), fill=0)
        self.im.paste(255, (0, 0), layer)

    def zigzag(self, a, r0, r1, kinks=4, amp=0.03, k=0.9):
        pts = []
        for i in range(kinks + 1):
            r = r0 + (r1 - r0) * i / kinks
            off = (amp if i % 2 else -amp) if 0 < i < kinks else 0
            x, y = self.polar(r, a)
            pts.append((x - math.sin(a) * off, y + math.cos(a) * off))
        self.line(pts, k)

    def spiral(self, a0, r0, r1, turns, k=1.0):
        pts = []
        for t in np.linspace(0, 1, 200):
            r = r0 * (r1 / r0) ** t
            pts.append(self.polar(r, a0 + turns * 2 * math.pi * t))
        self.line(pts, k)

    def gear(self, r_in, r_out, teeth, k=0.9):
        pts = []
        for i in range(teeth):
            a = 2 * math.pi * i / teeth
            step = 2 * math.pi / teeth
            for f, r in ((0.0, r_in), (0.18, r_out), (0.5, r_out), (0.68, r_in)):
                pts.append(self.polar(r, a + f * step))
        self.line(pts, k, closed=True)

    def glyph_band(self, r0, r1, count, seed, k=0.55, gap=0.0):
        """A band of made-up runes between r0 and r1, each glyph standing on the circle, reading round it."""
        rng = random.Random(seed)
        mid, h = (r0 + r1) / 2, (r1 - r0) * 0.78
        for i in range(count):
            a = 2 * math.pi * (i + 0.5) / count
            if gap and (i % 6 == 0):
                continue
            for stroke in glyph(rng):
                pts = []
                for u, v in stroke:  # u along the circle, v outward, both in -0.5..0.5
                    r = mid + v * h
                    t = a + u * h * 0.75 / mid
                    pts.append(self.polar(r, t))
                self.line(pts, k)

    def alpha(self):
        a = np.asarray(self.im.resize((SIZE, SIZE), Image.LANCZOS)).astype(np.float32) / 255
        return a


def glyph(rng):
    """3 or 4 strokes on a 3 x 3 grid of points: a rune of nobody's alphabet."""
    grid = [(-0.4 + 0.4 * i, -0.5 + 0.5 * j) for j in range(3) for i in range(3)]
    strokes = [[grid[1], grid[7]]] if rng.random() < 0.6 else [[grid[0], grid[6]]]
    for _ in range(rng.randint(2, 3)):
        a, b = rng.sample(range(9), 2)
        if rng.random() < 0.3:
            c = rng.randrange(9)
            strokes.append([grid[a], grid[b], grid[c]])
        else:
            strokes.append([grid[a], grid[b]])
    return strokes


def finish(alpha):
    """White lines with a soft halo, nothing outside the disc."""
    img = Image.fromarray((alpha * 255).astype(np.uint8))
    halo = np.asarray(img.filter(ImageFilter.GaussianBlur(9))).astype(np.float32) / 255
    a = np.maximum(alpha, np.clip(halo * 1.6, 0, 1) * 0.42)
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    a[np.hypot(xx - SIZE / 2 + 0.5, yy - SIZE / 2 + 0.5) > SIZE / 2 - 1] = 0
    out = np.zeros((SIZE, SIZE, 4), np.uint8)
    out[..., :3] = 255
    out[..., 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


# ---------------------------------------------------------------- the ten designs: (outer, inner) drawing functions

def solar(o, i):  # Fire: a sun in a hexagram
    o.ring(0.975, 0.8); o.ring(0.93, 0.6); o.glyph_band(0.835, 0.925, 28, 11); o.ring(0.83, 1.4)
    for k in range(12):  # flame points on the outer ring
        a = 2 * math.pi * k / 12
        o.line([o.polar(0.93, a - 0.05), o.polar(0.975, a), o.polar(0.93, a + 0.05)], 0.7)
    i.star(6, 2, 0.78, 0, 1.1); i.ring(0.47, 0.9); i.polygon(6, 0.47, math.pi / 6, 0.6)
    for k in range(16):  # sun rays, long and short in turn
        a = 2 * math.pi * k / 16
        r_end, side = (0.42, 0.07) if k % 2 == 0 else (0.31, 0.05)
        i.line([i.polar(0.2, a - side), i.polar(r_end, a), i.polar(0.2, a + side)], 0.75)
    i.ring(0.2, 1.2); i.ring(0.13, 0.6); i.disc(0, 0, 0.055)


def frost(o, i):  # Frost: a snowflake in hexagons
    o.ring(0.975, 1.0); o.ticks(48, 0.89, 0.95, 0.6, every=4, r1_major=0.965); o.ring(0.875, 0.7); o.polygon(6, 0.84, 0, 0.6)
    for k in range(6):
        x, y = o.polar(0.915, 2 * math.pi * k / 6 + math.pi / 6)
        o.lens(x, y, 0.06, 0.04, 2 * math.pi * k / 6 + math.pi / 6, 0.6, fill=True)
    i.polygon(6, 0.78, math.pi / 6, 1.0); i.polygon(6, 0.72, 0, 0.5)
    for k in range(6):
        a = 2 * math.pi * k / 6
        i.line([i.polar(0.1, a), i.polar(0.7, a)], 1.0)
        for r, l in ((0.33, 0.12), (0.52, 0.1)):
            base = i.polar(r, a)
            for s in (-1, 1):
                tip = (base[0] + l * math.cos(a + s * 0.7), base[1] + l * math.sin(a + s * 0.7))
                i.line([base, tip], 0.8)
    i.polygon(6, 0.12, 0, 1.0); i.ring(0.4, 0.5)


def storm(o, i):  # Lightning: a compass of bolts and a clock of ticks
    o.ring(0.975, 0.7); o.ring(0.945, 0.7); o.ticks(72, 0.86, 0.905, 0.55, every=6, r1_major=0.94); o.ring(0.85, 1.3)
    i.star(4, 1, 0.8, 0, 0.0)  # (kept for symmetry of the call list; a 4/1 star is the square drawn below)
    for k in range(4):
        a = 2 * math.pi * k / 4
        side = math.pi / 4
        i.line([i.polar(0.82, a), i.polar(0.16, a + side), i.polar(0.16, a - side)], 0.9, closed=True)
    for k in range(8):
        i.zigzag(2 * math.pi * k / 8 + math.pi / 8, 0.28, 0.72, 5, 0.035, 0.85)
    i.ring(0.26, 1.0); i.ring(0.6, 0.45); i.disc(0, 0, 0.06)


def terra(o, i):  # Earth: squares and stones
    o.ring(0.975, 1.6); o.ring(0.925, 0.6)
    for k in range(8):
        x, y = o.polar(0.875, 2 * math.pi * k / 8)
        h = 0.03
        o.line([(x - h, y - h), (x + h, y - h), (x + h, y + h), (x - h, y + h)], 0.7, closed=True)
    o.glyph_band(0.84, 0.91, 32, 4, gap=True); o.ring(0.825, 0.9)
    i.polygon(4, 0.8, math.pi / 4, 1.1); i.polygon(4, 0.8, 0, 1.1); i.ring(0.565, 0.8)
    i.polygon(3, 0.55, -math.pi / 2, 0.9); i.polygon(3, 0.55, math.pi / 2, 0.5)
    i.polygon(4, 0.2, math.pi / 4, 0.9); i.ring(0.08, 0.9)


def gale(o, i):  # Wind: a triskele of spirals
    for k in range(10):  # a dashed outer ring
        a0 = 2 * math.pi * k / 10
        o.arc(0.975, a0, a0 + 2 * math.pi / 10 * 0.7, 0.9)
    o.ring(0.92, 0.6); o.ticks(30, 0.86, 0.9, 0.5); o.ring(0.84, 0.9)
    for k in range(3):
        a = 2 * math.pi * k / 3
        o.arc(0.885, a + 0.2, a + 1.3, 1.6)
    for k in range(3):
        i.spiral(2 * math.pi * k / 3, 0.06, 0.78, 0.75, 1.15)
        i.spiral(2 * math.pi * k / 3 + 0.5, 0.18, 0.6, 0.45, 0.55)
    i.ring(0.78, 0.6); i.ring(0.15, 0.9)
    i.dots(12, 0.68, 0.014, 0.2)


def tide(o, i):  # Water: waves and a crescent moon
    o.ring(0.975, 0.8); o.wavy(0.905, 0.018, 28, 0, 0.8); o.ring(0.84, 1.1)
    o.dots(28, 0.94, 0.008, 0.11)
    i.wavy(0.68, 0.02, 14, 0, 0.8); i.wavy(0.42, 0.02, 9, 1.2, 0.7)
    for k in range(6):
        a = 2 * math.pi * k / 6 - math.pi / 2
        x, y = i.polar(0.55, a)
        i.lens(x, y, 0.12, 0.06, a, 0.7)
    i.crescent(0, 0, 0.24, 0.1, -0.7); i.ring(0.3, 0.5)


def grove(o, i):  # Nature: a heptagram with leaves and orbs
    o.ring(0.975, 0.9); o.ring(0.8, 0.9)
    for k in range(8):
        a = 2 * math.pi * k / 8
        x, y = o.polar(0.887, a)
        o.circle_at(x, y, 0.055, 0.7)
        o.disc(x, y, 0.016)
    o.glyph_band(0.84, 0.935, 40, 7, gap=False, k=0.45)
    i.star(7, 3, 0.77, 0, 0.95); i.ring(0.77, 0.6)
    for k in range(7):
        a = 2 * math.pi * k / 7 - math.pi / 2 + math.pi / 7
        x, y = i.polar(0.5, a)
        i.lens(x, y, 0.16, 0.07, a, 0.7)
        i.line([i.polar(0.42, a), i.polar(0.58, a)], 0.4)
    i.ring(0.17, 0.9); i.disc(0, 0, 0.05)


def dawn(o, i):  # Light: a clock gear and a radiant star
    o.gear(0.925, 0.975, 48, 0.75); o.ring(0.875, 1.1)
    for k in range(12):  # hour marks: one to three bars, repeating
        a = 2 * math.pi * k / 12 - math.pi / 2
        bars = k % 3 + 1
        for b in range(bars):
            t = a + (b - (bars - 1) / 2) * 0.03
            o.line([o.polar(0.79, t), o.polar(0.85, t)], 0.7)
    o.ring(0.76, 0.6)
    for k in range(24):
        a = 2 * math.pi * k / 24
        r_end = 0.72 if k % 2 == 0 else 0.5
        side = 0.05 if k % 2 == 0 else 0.035
        i.line([i.polar(0.2, a - side), i.polar(r_end, a), i.polar(0.2, a + side)], 0.6)
    i.ring(0.2, 1.1); i.ring(0.27, 0.5); i.disc(0, 0, 0.075)


def umbra(o, i):  # Shadow: an eye in a broken ring
    for k in range(6):
        a0 = 2 * math.pi * k / 6 + 0.12
        o.arc(0.975, a0, a0 + 2 * math.pi / 6 - 0.24, 1.2)
    o.ring(0.9, 0.7)
    for k in range(6):
        a = 2 * math.pi * k / 6
        o.line([o.polar(0.83, a - 0.07), o.polar(0.965, a), o.polar(0.83, a + 0.07)], 0.8, closed=True)
    o.ring(0.8, 0.9)
    i.star(6, 2, 0.76, math.pi / 6, 0.5)
    i.lens(0, 0, 0.82, 0.42, 0, 1.1)
    i.ring(0.17, 1.0); i.lens(0, 0, 0.26, 0.07, math.pi / 2, 0.8, fill=True)
    i.crescent(0, -0.56, 0.08, 0.035, math.pi / 2); i.crescent(0, 0.56, 0.08, 0.035, -math.pi / 2)


def astral(o, i):  # Arcane: an enneagram under a band of runes with orbiting stars
    o.ring(0.975, 0.7); o.ring(0.95, 0.5); o.glyph_band(0.865, 0.94, 44, 23, k=0.45); o.ring(0.855, 1.1)
    for k in range(8):
        x, y = o.polar(0.855, 2 * math.pi * k / 8 + math.pi / 8)
        o.disc(x, y, 0.028)
    i.star(9, 4, 0.82, 0, 0.8); i.ring(0.56, 0.7); i.star(6, 2, 0.5, 0, 0.8)
    i.ring(0.14, 1.0); i.disc(0, 0, 0.045)


DESIGNS = [  # (name, the element it was drawn for, function)
    ("solar", "Fire", solar), ("frost", "Frost", frost), ("storm", "Lightning", storm), ("terra", "Earth", terra),
    ("gale", "Wind", gale), ("tide", "Water", tide), ("grove", "Nature", grove), ("dawn", "Light", dawn),
    ("umbra", "Shadow", umbra), ("astral", "Arcane", astral),
]
TINTS = {"Fire": (255, 120, 40), "Frost": (120, 210, 255), "Lightning": (255, 236, 90), "Earth": (220, 160, 90),
         "Wind": (170, 255, 210), "Water": (60, 150, 255), "Nature": (110, 230, 80), "Light": (255, 240, 170),
         "Shadow": (190, 110, 255), "Arcane": (230, 90, 255)}


def rune_motes():
    """A 2 x 2 sheet of four single runes in rings, for the circles' rising motes (FlipbookStartRandom)."""
    rng = random.Random(99)
    sheet = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    for k in range(4):
        cv = Canvas()
        cv.ring(0.82, 4.0)
        for stroke in glyph(rng):
            cv.line([(u * 1.1, v * 1.1) for u, v in stroke], 5.0)
        tile = finish(cv.alpha()).resize((SIZE // 2, SIZE // 2), Image.LANCZOS)
        sheet.paste(tile, ((k % 2) * SIZE // 2, (k // 2) * SIZE // 2))
    sheet.save(OUT / "rune_motes.png")


def tinted(img, col, bg):
    tile = Image.new("RGBA", img.size, col + (255,))
    tile.putalpha(img.getchannel("A"))
    bg.alpha_composite(tile)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    cell = 360
    sheet = Image.new("RGBA", (cell * 5, cell * 2), (14, 10, 24, 255))
    grass = Image.new("RGBA", (cell * 5, cell * 2), (118, 170, 62, 255))
    for n, (name, element, draw) in enumerate(DESIGNS):
        o, i = Canvas(), Canvas()
        draw(o, i)
        outer, inner = finish(o.alpha()), finish(i.alpha())
        outer.save(OUT / f"{name}_outer.png")
        inner.save(OUT / f"{name}_inner.png")
        both = Image.alpha_composite(outer, inner).resize((cell - 20, cell - 20), Image.LANCZOS)
        for bg in (sheet, grass):
            tile = Image.new("RGBA", (cell - 20, cell - 20), (0, 0, 0, 0))
            tinted(both, TINTS[element], tile)
            bg.alpha_composite(tile, ((n % 5) * cell + 10, (n // 5) * cell + 10))
        print("wrote", name)
    sheet.convert("RGB").save(OUT / "preview_dark.jpg", quality=90)
    grass.convert("RGB").save(OUT / "preview_grass.jpg", quality=90)
    rune_motes()
    print("wrote previews and rune_motes.png")


if __name__ == "__main__":
    main()
