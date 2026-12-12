"""Textures for heavy spell impacts (wiki/concepts/spell-tiers.md): the cracked ground a tier 5 spell leaves, its glow,
the blast mark under tier 3-5 impacts, a ground shock ring, and the screen overlays (a dark vignette and anime speed
lines) that the camera effects pulse. Original designs, drawn here; nothing is traced.

    cd assets/vfx                                     (git-ignored working folder)
    python -I ../../tools/vfx/impact_textures.py      -> out/impact/*.png (white or dark on transparent) + preview.jpg

Then the rock meshes and the crater preview render (tools/vfx/impact_rocks.py, in headless Blender), and the upload
(tools/vfx/upload_impact.py). Seeds are fixed: the same files every run.

crack_dark and crack_glow share one crack pattern: the client lays the dark fissures on the ground and the glow over
them, tinted with the spell's element, so the cracks look burnt into the ground and lit from inside. Each crack
starts near the centre and wanders outward, thinning and branching; short arcs join neighbours into plates, and the
centre is shattered.
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path("out/impact")
SIZE = 1024
SS = 2  # drawn at twice the size, then reduced
N = SIZE * SS
C = N / 2


def px(r):
    return r * C * 0.98


def polar(r, a):
    return (C + px(r) * math.cos(a), C + px(r) * math.sin(a))


def grid():
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    x = (x + 0.5) / SIZE * 2 - 1
    y = (y + 0.5) / SIZE * 2 - 1
    return x, y, np.sqrt(x * x + y * y), np.arctan2(y, x)


def noise(seed, cells, size=SIZE, octaves=4):
    """Smooth fractal noise in 0..1: octaves of a random grid enlarged with bicubic filtering, each twice as fine and
    half as strong as the last."""
    rng = np.random.default_rng(seed)
    total, weight, out = 0.0, 1.0, np.zeros((size, size), np.float32)
    for o in range(octaves):
        n = cells * 2 ** o
        small = Image.fromarray((rng.random((n, n)) * 255).astype(np.uint8), "L")
        out += weight * np.asarray(small.resize((size, size), Image.BICUBIC), dtype=np.float32) / 255
        total += weight
        weight *= 0.5
    out /= total
    return np.clip((out - out.mean()) * 1.8 + 0.5, 0, 1)  # octaves average towards grey: stretch back out


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def save(name, rgb, alpha):
    a = np.clip(alpha, 0, 1)
    img = np.dstack([np.broadcast_to(np.asarray(rgb, np.float32), (SIZE, SIZE, 3)), a]) * 255
    Image.fromarray(img.astype(np.uint8), "RGBA").save(OUT / f"{name}.png")


# ------------------------------------------------------------------ the crack pattern

class Cracks:
    def __init__(self, seed):
        self.rng = random.Random(seed)
        self.full = Image.new("L", (N, N), 0)   # the fissures at full width
        self.core = Image.new("L", (N, N), 0)   # their hot core, under half as wide
        self.df = ImageDraw.Draw(self.full)
        self.dc = ImageDraw.Draw(self.core)
        self.mains = []  # each main crack's points (r, a), for the joining arcs

    def seg(self, p, q, w):
        for d, k in ((self.df, 1.0), (self.dc, 0.42)):
            width = max(2, int(w * k))
            d.line([p, q], fill=255, width=width)
            r = width / 2
            d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill=255)

    def crack(self, r, a, length, w0, branchy, depth=0):
        """A crack from polar (r, a) wandering outward over `length` of the radius."""
        rng = self.rng
        pts = [(r, a)]
        heading = a + rng.uniform(-0.15, 0.15)
        travelled = 0.0
        x, y = r * math.cos(a), r * math.sin(a)
        while travelled < length:
            radial = math.atan2(y, x)
            turn = (radial - heading + math.pi) % (2 * math.pi) - math.pi
            heading += turn * 0.3 + rng.gauss(0, 0.2)  # a jagged turn at each joint, pulled back outward
            step = rng.uniform(0.022, 0.045)  # straight runs between joints read as fractured, not grown
            nx, ny = x + step * math.cos(heading), y + step * math.sin(heading)
            t = travelled / length
            w = w0 * (1 - 0.72 * t) * rng.uniform(0.85, 1.15)
            self.seg((C + px(1) * x, C + px(1) * y), (C + px(1) * nx, C + px(1) * ny), w)
            x, y = nx, ny
            travelled += step
            pts.append((math.hypot(x, y), math.atan2(y, x)))
            if math.hypot(x, y) > 0.97:
                break
            if depth < 2 and travelled > 0.08 and rng.random() < branchy:
                side = rng.choice((-1, 1))
                self.crack(math.hypot(x, y), math.atan2(y, x) + side * rng.uniform(0.04, 0.1), length * rng.uniform(0.22, 0.42),
                           w * 0.6, branchy * 0.5, depth + 1)
        return pts

    def arc(self, a0, a1, r, w):
        steps = max(3, int(abs(a1 - a0) * r * 60))
        prev = None
        for i in range(steps + 1):
            a = a0 + (a1 - a0) * i / steps
            rr = r + self.rng.gauss(0, 0.008)
            p = polar(rr, a)
            if prev:
                self.seg(prev, p, w)
            prev = p

    def build(self):
        rng = self.rng
        count = 13
        w0 = px(0.034)
        for i in range(count):
            a = (i + rng.uniform(-0.3, 0.3)) / count * 2 * math.pi
            pts = self.crack(rng.uniform(0.05, 0.09), a, rng.uniform(0.62, 0.95), w0 * rng.uniform(0.8, 1.15), 0.12)
            self.mains.append(pts)
        # joining arcs: pieces of rings between neighbouring cracks, so the ground reads as broken plates
        for ring in (0.16, 0.27, 0.39, 0.52, 0.66):
            for i in range(count):
                if rng.random() < (0.7 if ring < 0.45 else 0.45):
                    a0 = self.angle_at(self.mains[i], ring)
                    a1 = self.angle_at(self.mains[(i + 1) % count], ring)
                    if a0 is None or a1 is None:
                        continue
                    if a1 < a0:
                        a1 += 2 * math.pi
                    if a1 - a0 < 1.2:
                        self.arc(a0, a1, ring + rng.uniform(-0.03, 0.03), w0 * 0.38 * (1 - ring * 0.6))
        # the shattered centre: a dark hole and short splinters round it
        hole = [polar(0.055 + rng.uniform(-0.012, 0.012), i / 14 * 2 * math.pi) for i in range(14)]
        self.df.polygon(hole, fill=255)
        self.dc.polygon(hole, fill=255)
        for _ in range(34):
            r0, a = rng.uniform(0.02, 0.12), rng.uniform(0, 2 * math.pi)
            r1 = r0 + rng.uniform(0.03, 0.08)
            self.seg(polar(r0, a), polar(r1, a + rng.uniform(-0.25, 0.25)), w0 * rng.uniform(0.25, 0.5))
        return self

    @staticmethod
    def angle_at(pts, r):
        for (ra, aa), (rb, ab) in zip(pts, pts[1:]):
            if ra <= r <= rb:
                return aa
        return None

    def masks(self):
        def down(im):
            return np.asarray(im.resize((SIZE, SIZE), Image.LANCZOS), dtype=np.float32) / 255
        return down(self.full), down(self.core)


def blur(mask, radius):
    im = Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(radius))
    return np.asarray(im, dtype=np.float32) / 255


def cracks():
    full, core = Cracks(7).build().masks()
    x, y, r, a = grid()
    edge = 1 - smoothstep(0.82, 1.0, r + (noise(11, 9) - 0.5) * 0.16)  # the pattern fades out unevenly at the rim
    soot = (1 - smoothstep(0.0, 0.42, r)) * (0.5 + 0.5 * noise(12, 14)) * 0.42  # the centre is blackened
    dark = np.maximum(full, blur(full, 5) * 0.5) * edge
    dark = np.maximum(dark, soot)
    save("crack_dark", (0.09, 0.07, 0.055), dark)
    glow = np.maximum(core, blur(core, 3) * 0.85)
    glow = np.maximum(glow, blur(full, 9) * 0.55) + blur(full, 24) * 0.25
    glow *= edge * (1 - 0.55 * smoothstep(0.2, 0.95, r))  # hottest near the centre
    save("crack_glow", (1, 1, 1), glow)
    return dark, glow


# ------------------------------------------------------------------ the blast mark, the shock ring, the overlays

def scorch():
    x, y, r, a = grid()
    rim = 0.7 + (noise(21, 7) - 0.5) * 0.35
    body = 1 - smoothstep(rim * 0.45, rim, r)
    rays = np.zeros_like(r)
    rng = np.random.default_rng(22)
    for _ in range(46):  # streaks thrown out from the centre
        ang = rng.uniform(-math.pi, math.pi)
        width = rng.uniform(0.02, 0.07)
        reach = rng.uniform(0.55, 0.98)
        d = np.abs(np.angle(np.exp(1j * (a - ang))))
        rays = np.maximum(rays, (1 - smoothstep(0, width, d)) * (1 - smoothstep(reach * 0.6, reach, r)) * rng.uniform(0.35, 0.8))
    grain = 0.55 + 0.45 * noise(23, 10)
    alpha = np.clip(np.maximum(body * 0.85, rays * smoothstep(0.08, 0.3, r)) * grain, 0, 0.92)
    save("scorch", (0.08, 0.065, 0.06), alpha)
    return alpha


def shock_ring():
    x, y, r, a = grid()
    turb = (noise(31, 12) - 0.5) * 0.08
    rr = r + turb
    ring = np.exp(-((rr - 0.86) / 0.055) ** 2)  # the front
    wake = smoothstep(0.35, 0.86, rr) * (1 - smoothstep(0.86, 0.9, rr)) * 0.35  # what it drags behind it
    alpha = np.clip((ring + wake) * (0.65 + 0.35 * noise(32, 8)), 0, 1)
    save("shock_ring", (1, 1, 1), alpha)
    return alpha


def vignette():
    x, y, r, a = grid()
    d = np.sqrt((x * 0.92) ** 2 + (y * 1.05) ** 2)
    alpha = smoothstep(0.38, 1.25, d) ** 1.15
    save("vignette", (0, 0, 0), alpha)
    return alpha


def speed_lines():
    """Anime focus lines: thin wedges from the screen's edge towards its centre, the middle left clear."""
    img = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(img)
    rng = random.Random(41)
    for _ in range(170):
        ang = rng.uniform(0, 2 * math.pi)
        inner = rng.uniform(0.5, 0.82)
        half = rng.uniform(0.0025, 0.009)
        d.polygon([polar(inner, ang), polar(1.5, ang - half), polar(1.5, ang + half)], fill=rng.randint(150, 255))
    m = np.asarray(img.resize((SIZE, SIZE), Image.LANCZOS), dtype=np.float32) / 255
    save("speed_lines", (1, 1, 1), m)
    return m


def preview(sheets):
    tile = 360
    sheet = Image.new("RGB", (tile * len(sheets), tile + 30), (70, 92, 58))
    draw = ImageDraw.Draw(sheet)
    for i, name in enumerate(sheets):
        bg = Image.new("RGBA", (SIZE, SIZE), (96, 120, 70, 255) if name not in ("vignette", "speed_lines") else (150, 150, 150, 255))
        im = Image.open(OUT / f"{name}.png")
        if name == "crack_glow":
            tint = Image.new("RGBA", im.size, (255, 120, 40, 0))
            tint.putalpha(im.getchannel("A"))
            im = tint
        bg.alpha_composite(im)
        sheet.paste(bg.convert("RGB").resize((tile, tile), Image.LANCZOS), (i * tile, 30))
        draw.text((i * tile + 8, 8), name, fill=(255, 255, 255))
    sheet.save(OUT / "preview.jpg", quality=90)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    cracks()
    scorch()
    shock_ring()
    vignette()
    speed_lines()
    preview(["crack_dark", "crack_glow", "scorch", "shock_ring", "vignette", "speed_lines"])
    print("wrote", sorted(p.name for p in OUT.glob("*.png")))


if __name__ == "__main__":
    main()
