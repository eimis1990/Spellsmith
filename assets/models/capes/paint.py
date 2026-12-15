"""Paint the three capes' textures (wiki/entities/wizard-capes.md). System Python with Pillow and numpy:

    python assets/models/capes/paint.py [Astral Ember Frost]

Writes assets/models/capes/build/<Cape>/ (not committed): color.png (goes into the GLB; Roblox's importer makes it the
mesh's texture), emissive.png (the glow mask), normal.png, metalness.png, roughness.png (the SurfaceAppearance maps,
uploaded by upload.py), all 1024 x 1024 in the layout of specs.py.

The outside of the sheet is painted on a canvas in studs (X across, d down the back), so stars stay round however the
cape widens, then warped into the layout's OUTER band, where u runs across and d down. Each design draws its colour,
its glow, its metal (gold or silver thread) and its height (raised thread, for the normal map).
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import specs  # noqa: E402
from specs import CAPES, TEX, TOP  # noqa: E402

PPU = 300  # canvas pixels per stud
SS = 2  # supersampling of the shapes drawn with PIL


def rgb(c):
    return np.array(c, np.float32) / 255.0


class Canvas:
    """Stud-space layers of one cape's outside: color (RGB), glow, metal, height (0..1)."""

    def __init__(self, c):
        self.c = c
        self.W = c["BW"] + 0.4
        self.H = c["L"] + TOP
        self.w, self.h = int(self.W * PPU), int(self.H * PPU)
        ys, xs = np.mgrid[0:self.h, 0:self.w].astype(np.float32)
        self.X = (xs + 0.5) / PPU - self.W / 2
        self.D = (ys + 0.5) / PPU - TOP
        wid = np.vectorize(lambda d: specs.width(c, d))(self.D[:, 0])[:, None]
        self.width = np.broadcast_to(wid, self.X.shape)
        self.U = self.X / self.width + 0.5
        uc = np.clip(self.U, 0, 1)
        hem = np.vectorize(lambda u: specs.hem_d(c, u))
        run = np.vectorize(lambda u: specs.run_length(c, u))
        self.hem = hem(uc)
        self.run = run(uc)
        self.side = (0.5 - np.abs(self.U - 0.5)) * self.width  # studs to the nearer side edge
        self.to_hem = self.hem - self.D
        self.to_top = self.D + self.run
        self.inside = (self.U >= 0) & (self.U <= 1) & (self.D <= self.hem)
        self.edge = np.minimum(self.side, self.to_hem)
        self.color = np.zeros((self.h, self.w, 3), np.float32)
        self.glow = np.zeros((self.h, self.w), np.float32)
        self.metal = np.zeros((self.h, self.w), np.float32)
        self.height = np.zeros((self.h, self.w), np.float32)

    def px(self, x, d):
        return ((x + self.W / 2) * PPU, (d + TOP) * PPU)

    def where(self, rng, margin=0.15, dmin=0.1, dmax=None, tries=500):
        """A random point (x, d) on the cloth at least margin from its edges."""
        dmax = self.c["L"] if dmax is None else dmax
        for _ in range(tries):
            x = rng.uniform(-self.W / 2, self.W / 2)
            d = rng.uniform(dmin, dmax)
            i, j = int((d + TOP) * PPU), int((x + self.W / 2) * PPU)
            if 0 <= i < self.h and 0 <= j < self.w and self.inside[i, j] and self.edge[i, j] > margin:
                return x, d
        return None

    def blend(self, mask, color, alpha=1.0):
        a = np.clip(mask * alpha, 0, 1)[..., None]
        self.color = self.color * (1 - a) + rgb(color) * a

    def shapes(self):
        """A supersampled L-mode layer to draw on; finish it with layer_mask()."""
        img = Image.new("L", (self.w * SS, self.h * SS), 0)
        return img, ImageDraw.Draw(img)

    def layer_mask(self, img, blur=0):
        img = img.resize((self.w, self.h), Image.LANCZOS)
        if blur:
            img = img.filter(ImageFilter.GaussianBlur(blur))
        return np.asarray(img, np.float32) / 255.0

    def sp(self, x, d):
        a, b = self.px(x, d)
        return (a * SS, b * SS)


def star_points(cx, cy, r_out, r_in, n, rot=0.0):
    pts = []
    for i in range(2 * n):
        a = rot + math.pi * i / n - math.pi / 2
        r = r_out if i % 2 == 0 else r_in
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return pts


def soft(x, a, b):
    """1 below a, 0 above b, smooth between."""
    return 1 - np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))


def noise(shape, rng, scale):
    """Smooth value noise in -1..1, features about `scale` pixels across."""
    gh, gw = max(2, shape[0] // scale + 2), max(2, shape[1] // scale + 2)
    grid = rng.uniform(-1, 1, (gh, gw)).astype(np.float32)
    img = Image.fromarray(((grid + 1) * 127.5).astype(np.uint8), "L").resize((shape[1], shape[0]), Image.BICUBIC)
    return np.asarray(img, np.float32) / 127.5 - 1


def trims(cv, color, dark, width=0.11, glow=0.0, metal=1.0):
    """A thread border along the sides, the hem and the top edge, with a thin line just inside it."""
    c = cv.c
    band = (cv.edge < width) | (cv.to_top < 0.07)
    line = (np.abs(cv.edge - (width + 0.05)) < 0.014) & (cv.D > 0)
    edge_dark = (cv.edge < 0.012)
    m = band.astype(np.float32)
    cv.blend(m, color)
    cv.blend(edge_dark.astype(np.float32), dark, 0.8)
    cv.blend(line.astype(np.float32), color)
    cv.metal = np.maximum(cv.metal, np.maximum(m, line) * metal)
    cv.height = np.maximum(cv.height, m * 0.9 + line * 0.6)
    cv.glow = np.maximum(cv.glow, (m + line) * glow)


def gradient(cv, stops):
    """stops: [(fraction of L, colour)], fraction from the top edge (0) to the hem (1)."""
    f = np.clip(cv.D / cv.c["L"], 0, 1)
    out = np.zeros_like(cv.color)
    for (f0, c0), (f1, c1) in zip(stops, stops[1:]):
        t = np.clip((f - f0) / max(1e-6, f1 - f0), 0, 1)[..., None]
        sel = ((f >= f0) & (f <= f1))[..., None]
        out = np.where(sel, rgb(c0) * (1 - t) + rgb(c1) * t, out)
    cv.color = out


# ---------------------------------------------------------------- the three designs

def paint_astral(cv, rng):
    col = cv.c["colors"]
    gradient(cv, [(0, col["top"]), (1, col["bottom"])])
    nrng = np.random.default_rng(7)
    # nebulae: soft violet and blue clouds drifting across the night
    for _ in range(9):
        p = cv.where(rng, 0.2)
        if not p:
            continue
        x, d = p
        r = rng.uniform(0.35, 0.8)
        dist = np.sqrt((cv.X - x) ** 2 + ((cv.D - d) * 0.8) ** 2)
        tone = (96, 52, 168) if rng.random() < 0.6 else (40, 70, 150)
        cv.blend(np.exp(-(dist / r) ** 2) * (0.5 + 0.5 * np.clip(noise(cv.X.shape, nrng, 60), 0, 1)), tone, 0.35)
    cv.color *= 1 + 0.05 * noise(cv.X.shape, nrng, 24)[..., None]

    # the starfield: tiny dots, and four-point sparkles among them, a few cool white (one layer per kind)
    layers = {}
    for _ in range(190):
        p = cv.where(rng, 0.14, dmin=0.08)
        if not p:
            continue
        cx, cy = cv.sp(*p)
        big = rng.random() < 0.22
        cool = rng.random() < 0.3
        if (big, cool) not in layers:
            layers[(big, cool)] = cv.shapes()
        draw = layers[(big, cool)][1]
        r = (rng.uniform(0.035, 0.06) if big else rng.uniform(0.008, 0.02)) * PPU * SS
        if big:
            draw.polygon(star_points(cx, cy, r, r * 0.28, 4, rng.uniform(0, 0.3)), fill=255)
        else:
            draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    for (big, cool), (img, _) in layers.items():
        m = cv.layer_mask(img)
        cv.blend(m, col["star_cool"] if cool else col["star"])
        cv.glow = np.maximum(cv.glow, m * (1.0 if big else 0.8))
        cv.height = np.maximum(cv.height, m * 0.35)
    # three constellations: a few brighter stars joined by fine gold lines
    for k in range(3):
        p = cv.where(rng, 0.45, dmin=1.6, dmax=cv.c["L"] - 0.6)
        if not p:
            continue
        x0, d0 = p
        pts = [(x0, d0)]
        for _ in range(rng.randint(3, 5)):
            x, d = pts[-1]
            a = rng.uniform(0, 2 * math.pi)
            pts.append((x + math.cos(a) * rng.uniform(0.18, 0.3), d + math.sin(a) * rng.uniform(0.15, 0.28)))
        img, draw = cv.shapes()
        draw.line([cv.sp(x, d) for x, d in pts], fill=150, width=int(0.012 * PPU * SS))
        for x, d in pts:
            cx, cy = cv.sp(x, d)
            r = 0.05 * PPU * SS
            draw.polygon(star_points(cx, cy, r, r * 0.3, 4), fill=255)
        m = cv.layer_mask(img) * cv.inside
        cv.blend(m, col["star"])
        cv.glow = np.maximum(cv.glow, m * 0.9)
        cv.height = np.maximum(cv.height, m * 0.4)
    # the emblem: an eight-point gold star in two rings, high on the back
    ex, ed = 0.0, 0.95
    cx, cy = cv.sp(ex, ed)
    s = PPU * SS
    img, draw = cv.shapes()
    for r, w in ((0.6, 0.022), (0.53, 0.012)):
        draw.ellipse((cx - r * s, cy - r * s, cx + r * s, cy + r * s), outline=255, width=int(w * s))
    for i in range(16):
        a = 2 * math.pi * i / 16
        r = 0.565 * s
        q = 0.022 * s
        draw.ellipse((cx + math.cos(a) * r - q, cy + math.sin(a) * r - q, cx + math.cos(a) * r + q, cy + math.sin(a) * r + q), fill=255)
    draw.polygon(star_points(cx, cy, 0.46 * s, 0.17 * s, 8, math.pi / 8), fill=255)
    gold = cv.layer_mask(img)
    cv.blend(gold, col["trim"])
    img2, draw2 = cv.shapes()
    draw2.polygon(star_points(cx, cy, 0.3 * s, 0.1 * s, 8, math.pi / 8), fill=255)
    draw2.ellipse((cx - 0.06 * s, cy - 0.06 * s, cx + 0.06 * s, cy + 0.06 * s), fill=255)
    inner = cv.layer_mask(img2)
    cv.blend(inner, (255, 236, 170))
    cv.metal = np.maximum(cv.metal, gold * 0.9)
    cv.glow = np.maximum(cv.glow, np.maximum(gold * 0.55, inner))
    cv.height = np.maximum(cv.height, gold * 0.8 + inner * 0.2)
    # a row of small gold stars along the hem, above its border
    img, draw = cv.shapes()
    n = 15
    for i in range(n):
        u = (i + 0.5) / n
        d = specs.hem_d(cv.c, u) - 0.27
        x = (u - 0.5) * specs.width(cv.c, d)
        cx, cy = cv.sp(x, d)
        r = (0.07 if i % 2 == 0 else 0.045) * s
        draw.polygon(star_points(cx, cy, r, r * 0.4, 4 if i % 2 else 5), fill=255)
    m = cv.layer_mask(img)
    cv.blend(m, col["trim"])
    cv.metal = np.maximum(cv.metal, m * 0.8)
    cv.glow = np.maximum(cv.glow, m * 0.7)
    cv.height = np.maximum(cv.height, m * 0.6)
    trims(cv, col["trim"], col["trim_dark"])


def flame(draw, cv, x, base_d, w, h, sway, scale=1.0):
    """A flame tongue rising from (x, base_d), w wide and h tall, its tip swaying by `sway` studs."""
    left, right = [], []
    n = 24
    for i in range(n + 1):
        t = i / n
        hw = w / 2 * scale * (1 - t) ** 0.85 * (0.75 + 0.35 * math.sin(math.pi * min(1, t * 1.4)))
        cx = x + sway * math.sin(math.pi * t * 1.2) * t
        d = base_d - t * h * scale
        left.append(cv.sp(cx - hw, d))
        right.append(cv.sp(cx + hw, d))
    draw.polygon(left + right[::-1], fill=255)


def paint_ember(cv, rng):
    col = cv.c["colors"]
    L = cv.c["L"]
    gradient(cv, [(0, col["top"]), (0.55, col["bottom"]), (1, (178, 30, 24))])
    nrng = np.random.default_rng(11)
    cv.color *= 1 + 0.06 * noise(cv.X.shape, nrng, 30)[..., None]
    # flames rising from the hem: an orange-red body, an orange heart and a yellow core in each tongue, behind them
    # a band of heat that brightens the cloth towards the hem
    heat = np.clip((cv.D - L * 0.55) / (L * 0.45), 0, 1) ** 1.6
    cv.blend(heat * cv.inside, (214, 58, 24), 0.45)
    tongues = []
    for i in range(11):
        u = (i + 0.5) / 11 + rng.uniform(-0.02, 0.02)
        base = specs.hem_d(cv.c, min(1, max(0, u))) + 0.05
        x = (u - 0.5) * specs.width(cv.c, base)
        tongues.append((x, base, rng.uniform(0.42, 0.6), rng.uniform(0.9, 1.55) * (1.15 if 3 <= i <= 7 else 1.0),
                        rng.uniform(-0.18, 0.18)))
    layers = (("flame_outer", 1.0, 0.25), ("flame_mid", 0.72, 0.6), ("flame_core", 0.42, 1.0))
    for key, k, g in layers:
        img, draw = cv.shapes()
        for x, base, w, h, sway in tongues:
            flame(draw, cv, x, base, w, h, sway, k)
        m = cv.layer_mask(img, blur=1) * cv.inside
        cv.blend(m, col[key])
        cv.glow = np.maximum(cv.glow, m * g)
        cv.height = np.maximum(cv.height, m * 0.25)
    # embers drifting up from the fire
    img, draw = cv.shapes()
    for _ in range(70):
        p = cv.where(rng, 0.12, dmin=L * 0.35, dmax=L * 0.8)
        if not p:
            continue
        cx, cy = cv.sp(*p)
        r = rng.uniform(0.008, 0.024) * PPU * SS
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    m = cv.layer_mask(img)
    cv.blend(m, (255, 190, 80))
    cv.glow = np.maximum(cv.glow, m)
    # a gold sun clasp-mark under the hood's point
    s = PPU * SS
    cx, cy = cv.sp(0, 1.55)
    img, draw = cv.shapes()
    draw.polygon(star_points(cx, cy, 0.17 * s, 0.09 * s, 12), fill=255)
    m = cv.layer_mask(img)
    cv.blend(m, col["trim"])
    cv.metal = np.maximum(cv.metal, m)
    cv.glow = np.maximum(cv.glow, m * 0.5)
    cv.height = np.maximum(cv.height, m * 0.7)
    trims(cv, col["trim"], col["trim_dark"], width=0.09)


def snowflake(draw, cx, cy, r, w, rot=0.0, fancy=True):
    """Six arms with side branches."""
    for i in range(6):
        a = rot + math.pi * i / 3
        ex, ey = cx + math.cos(a) * r, cy + math.sin(a) * r
        draw.line((cx, cy, ex, ey), fill=255, width=max(1, int(w)))
        for f, length in ((0.45, 0.32), (0.72, 0.22)) if fancy else ((0.55, 0.28),):
            bx, by = cx + math.cos(a) * r * f, cy + math.sin(a) * r * f
            for side in (-1, 1):
                b = a + side * math.pi / 3
                draw.line((bx, by, bx + math.cos(b) * r * length, by + math.sin(b) * r * length), fill=255, width=max(1, int(w * 0.8)))
    q = w * 1.4
    draw.ellipse((cx - q, cy - q, cx + q, cy + q), fill=255)


def frost_fern(draw, x, y, length, angle, w, depth, rng):
    """A branching line of frost growing up from (x, y), in canvas pixels."""
    ex, ey = x + math.cos(angle) * length, y + math.sin(angle) * length
    draw.line((x, y, ex, ey), fill=255, width=max(1, int(w)))
    if depth > 0:
        for f in (0.35, 0.6, 0.85):
            bx, by = x + (ex - x) * f, y + (ey - y) * f
            for side in (-1, 1):
                frost_fern(draw, bx, by, length * 0.38 * rng.uniform(0.8, 1.1), angle + side * rng.uniform(0.6, 0.9), w * 0.7,
                           depth - 1, rng)


def paint_frost(cv, rng):
    col = cv.c["colors"]
    L = cv.c["L"]
    gradient(cv, [(0, col["top"]), (0.42, col["mid"]), (1, col["bottom"])])
    nrng = np.random.default_rng(5)
    cv.color *= 1 + 0.04 * noise(cv.X.shape, nrng, 20)[..., None]
    s = PPU * SS
    # frost ferns climbing from the hem
    img, draw = cv.shapes()
    for i in range(22):
        u = (i + 0.5) / 22
        base = specs.hem_d(cv.c, u) - 0.12
        x = (u - 0.5) * specs.width(cv.c, base)
        px, py = cv.sp(x, base)
        frost_fern(draw, px, py, rng.uniform(0.35, 0.7) * s, -math.pi / 2 + rng.uniform(-0.3, 0.3), 0.014 * s, 2, rng)
    m = cv.layer_mask(img) * cv.inside * (cv.edge > 0.11)
    cv.blend(m, col["rune"], 0.85)
    cv.glow = np.maximum(cv.glow, m * 0.7)
    cv.height = np.maximum(cv.height, m * 0.3)
    # snowflakes, more and bigger towards the hem
    img, draw = cv.shapes()
    for _ in range(30):
        p = cv.where(rng, 0.25, dmin=L * 0.32, dmax=L * 0.85)
        if not p:
            continue
        x, d = p
        if abs(x) < 0.5 and abs(d - 1.15) < 0.6:
            continue  # leave room round the emblem
        cx, cy = cv.sp(x, d)
        r = rng.uniform(0.06, 0.15) * (0.7 + 0.6 * d / L) * s
        snowflake(draw, cx, cy, r, 0.012 * s, rng.uniform(0, math.pi), r > 0.09 * s)
    m = cv.layer_mask(img)
    cv.blend(m, col["flake"])
    cv.glow = np.maximum(cv.glow, m * 0.9)
    cv.height = np.maximum(cv.height, m * 0.4)
    # the emblem: a great rune snowflake in a silver ring
    cx, cy = cv.sp(0, 1.15)
    img, draw = cv.shapes()
    draw.ellipse((cx - 0.52 * s, cy - 0.52 * s, cx + 0.52 * s, cy + 0.52 * s), outline=255, width=int(0.02 * s))
    for i in range(12):
        a = 2 * math.pi * i / 12
        q, r = 0.03 * s, 0.52 * s
        draw.polygon([(cx + math.cos(a) * (r + q * 2), cy + math.sin(a) * (r + q * 2)),
                      (cx + math.cos(a + 0.06) * r, cy + math.sin(a + 0.06) * r),
                      (cx + math.cos(a) * (r - q * 2), cy + math.sin(a) * (r - q * 2)),
                      (cx + math.cos(a - 0.06) * r, cy + math.sin(a - 0.06) * r)], fill=255)
    ring = cv.layer_mask(img)
    cv.blend(ring, col["trim"])
    img2, draw2 = cv.shapes()
    snowflake(draw2, cx, cy, 0.42 * s, 0.026 * s, math.pi / 6, True)
    flake = cv.layer_mask(img2)
    cv.blend(flake, col["flake"])
    cv.metal = np.maximum(cv.metal, ring)
    cv.glow = np.maximum(cv.glow, np.maximum(ring * 0.5, flake))
    cv.height = np.maximum(cv.height, ring * 0.8 + flake * 0.5)
    trims(cv, col["trim"], col["trim_dark"], width=0.1)


def lines(cv, pts_list, width, color, glow=0.0, height=0.3, blur=0, alpha=1.0):
    """Polylines (lists of (x, d) in studs) drawn in one colour on the cloth."""
    img, draw = cv.shapes()
    for pts in pts_list:
        draw.line([cv.sp(x, d) for x, d in pts], fill=255, width=max(1, int(width * PPU * SS)), joint="curve")
    m = cv.layer_mask(img, blur=blur) * cv.inside
    cv.blend(m, color, alpha)
    cv.glow = np.maximum(cv.glow, m * glow)
    cv.height = np.maximum(cv.height, m * height)
    return m


def blobs(cv, rng, count, rmin, rmax, color, alpha, dmin=0.0, dmax=None, squash=1.0):
    """Soft round clouds of colour."""
    for _ in range(count):
        p = cv.where(rng, -0.3, dmin=dmin, dmax=dmax)
        if not p:
            continue
        x, d = p
        r = rng.uniform(rmin, rmax)
        dist = np.sqrt((cv.X - x) ** 2 + ((cv.D - d) / squash) ** 2)
        cv.blend(np.exp(-(dist / r) ** 2), color, alpha)


def paint_wanderer(cv, rng):
    """Plain wool: an earthy brown, a little lighter low down, flecked, with a stitched line inside a leather edge."""
    col = cv.c["colors"]
    gradient(cv, [(0, col["top"]), (1, col["bottom"])])
    nrng = np.random.default_rng(21)
    cv.color *= (1 + 0.07 * noise(cv.X.shape, nrng, 5) + 0.05 * noise(cv.X.shape, nrng, 40))[..., None]
    blobs(cv, rng, 6, 0.3, 0.7, (96, 70, 50), 0.25)
    cv.height = np.maximum(cv.height, 0.15 + 0.1 * noise(cv.X.shape, nrng, 4))
    # a dashed stitch 0.16 inside the edges and along a band over the hem
    stitch = ((np.abs(cv.edge - 0.16) < 0.012) | (np.abs(cv.to_hem - 0.42) < 0.012)) & (cv.D > 0.05)
    dash = (np.sin((cv.X + cv.D) * 2 * math.pi / 0.12) > -0.2)
    m = (stitch & dash).astype(np.float32)
    cv.blend(m, col["stitch"], 0.9)
    cv.height = np.maximum(cv.height, m * 0.5)
    band = ((cv.to_hem < 0.38) & (cv.to_hem > 0)).astype(np.float32)
    cv.blend(band, (88, 64, 44), 0.35)
    trims(cv, col["trim"], col["trim_dark"], width=0.06, metal=0.0)


def leaf_shape(draw, cx, cy, length, width, angle):
    pts = []
    for i in range(16):
        t = i / 16 * 2 * math.pi
        lx, ly = math.cos(t), math.sin(t) * (1 - 0.35 * math.cos(t))
        x, y = lx * length / 2, ly * width / 2
        pts.append((cx + x * math.cos(angle) - y * math.sin(angle), cy + x * math.sin(angle) + y * math.cos(angle)))
    draw.polygon(pts, fill=255)


def paint_wildwood(cv, rng):
    """Bark-brown shading into moss green, vines winding down with leaves on them, flowers and fireflies that glow."""
    col = cv.c["colors"]
    L = cv.c["L"]
    gradient(cv, [(0, col["top"]), (0.5, (72, 70, 34)), (1, col["bottom"])])
    nrng = np.random.default_rng(33)
    streak = noise((cv.h, max(2, cv.w // 6)), nrng, 3)
    streak = np.asarray(Image.fromarray(((streak + 1) * 127.5).astype(np.uint8)).resize((cv.w, cv.h), Image.BICUBIC),
                        np.float32) / 127.5 - 1
    cv.color *= (1 + 0.1 * streak + 0.05 * noise(cv.X.shape, nrng, 30))[..., None]
    blobs(cv, rng, 10, 0.25, 0.6, (60, 104, 40), 0.35, dmin=L * 0.3)
    s = PPU * SS
    vines = []
    for i in range(5):
        x0 = -cv.c["BW"] / 2 + (i + 0.5) / 5 * cv.c["BW"] + rng.uniform(-0.15, 0.15)
        pts = []
        for k in range(40):
            d = 0.05 + k / 39 * (L - 0.2)
            pts.append((x0 * (0.7 + 0.3 * d / L) + 0.18 * math.sin(d * 2.6 + i), d))
        vines.append(pts)
    lines(cv, vines, 0.035, col["vine"], height=0.6)
    # leaves along the vines and loose ones, in three greens and an autumn orange
    for key, share in (("leaf", 0.45), ("leaf_light", 0.3), ("autumn", 0.25)):
        img, draw = cv.shapes()
        for pts in vines:
            for x, d in pts[2::3]:
                if rng.random() < share:
                    cx, cy = cv.sp(x + rng.uniform(-0.06, 0.06), d)
                    leaf_shape(draw, cx, cy, rng.uniform(0.18, 0.28) * s, rng.uniform(0.08, 0.12) * s, rng.uniform(0, math.pi))
        m = cv.layer_mask(img) * cv.inside
        cv.blend(m, col[key])
        cv.height = np.maximum(cv.height, m * 0.5)
    # five-petal flowers and the fireflies' glow
    img, draw = cv.shapes()
    img2, draw2 = cv.shapes()
    for _ in range(16):
        p = cv.where(rng, 0.2, dmin=0.4)
        if not p:
            continue
        cx, cy = cv.sp(*p)
        r = rng.uniform(0.05, 0.08) * s
        for k in range(5):
            a = k * 2 * math.pi / 5
            px, py = cx + math.cos(a) * r, cy + math.sin(a) * r
            draw.ellipse((px - r * 0.6, py - r * 0.6, px + r * 0.6, py + r * 0.6), fill=255)
        draw2.ellipse((cx - r * 0.45, cy - r * 0.45, cx + r * 0.45, cy + r * 0.45), fill=255)
    m = cv.layer_mask(img)
    cv.blend(m, col["flower"])
    cv.glow = np.maximum(cv.glow, m * 0.55)
    m2 = cv.layer_mask(img2)
    cv.blend(m2, col["bloom"])
    cv.glow = np.maximum(cv.glow, m2)
    img, draw = cv.shapes()
    for _ in range(36):
        p = cv.where(rng, 0.12)
        if p:
            cx, cy = cv.sp(*p)
            r = rng.uniform(0.012, 0.026) * s
            draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    m = cv.layer_mask(img, blur=1)
    cv.blend(m, (255, 244, 150))
    cv.glow = np.maximum(cv.glow, m)
    trims(cv, col["trim"], col["trim_dark"], width=0.08, metal=0.0)


def bolt(rng, x0, d0, length, spread, steps=10):
    """A jagged lightning path down from (x0, d0), with a branch or two."""
    main, branches = [(x0, d0)], []
    x, d = x0, d0
    for i in range(steps):
        x += rng.uniform(-spread, spread)
        d += length / steps * rng.uniform(0.7, 1.3)
        main.append((x, d))
        if rng.random() < 0.25 and i < steps - 2:
            bx, bd = x, d
            br = [(bx, bd)]
            for _ in range(rng.randint(2, 4)):
                bx += rng.uniform(-spread, spread) * 1.4
                bd += length / steps * rng.uniform(0.6, 1.0)
                br.append((bx, bd))
            branches.append(br)
    return main, branches


def paint_storm(cv, rng):
    """A storm sky: slate shading lighter towards the hem, billows of cloud, forks of lightning that glow, and a bolt
    in a silver ring under the hood."""
    col = cv.c["colors"]
    L = cv.c["L"]
    gradient(cv, [(0, col["top"]), (1, col["bottom"])])
    nrng = np.random.default_rng(44)
    cloud = np.clip(noise(cv.X.shape, nrng, 40) * 0.6 + noise(cv.X.shape, nrng, 16) * 0.4, -1, 1)
    cv.blend(np.clip(cloud * 1.4, 0, 1) * 0.6, col["cloud"], 1.0)
    blobs(cv, rng, 16, 0.25, 0.55, (176, 182, 196), 0.35, squash=0.7)
    blobs(cv, rng, 10, 0.3, 0.6, (34, 36, 48), 0.35, squash=0.7)
    for _ in range(6):
        x0 = rng.uniform(-0.9, 0.9)
        main, branches = bolt(rng, x0, rng.uniform(0.3, 1.4), rng.uniform(1.4, 2.2), 0.14)
        lines(cv, [main] + branches, 0.05, col["bolt"], glow=0.6, blur=3, alpha=0.6)
        lines(cv, [main] + branches, 0.018, col["bolt_core"], glow=1.0)
    s = PPU * SS
    cx, cy = cv.sp(0, 1.75)
    img, draw = cv.shapes()
    draw.ellipse((cx - 0.34 * s, cy - 0.34 * s, cx + 0.34 * s, cy + 0.34 * s), outline=255, width=int(0.025 * s))
    ring = cv.layer_mask(img)
    cv.blend(ring, col["trim"])
    cv.metal = np.maximum(cv.metal, ring)
    img, draw = cv.shapes()
    pts = [(-0.04, -0.26), (0.12, -0.26), (0.03, -0.04), (0.14, -0.04), (-0.08, 0.28), (0.0, 0.04), (-0.12, 0.04)]
    draw.polygon([(cx + x * s, cy + y * s) for x, y in pts], fill=255)
    m = cv.layer_mask(img)
    cv.blend(m, col["bolt_core"])
    cv.glow = np.maximum(cv.glow, np.maximum(m, ring * 0.4))
    trims(cv, col["trim"], col["trim_dark"], width=0.08, metal=0.8)


def paint_tide(cv, rng):
    """The sea from the deep to the shallows: wave bands with foam on their crests, rising bubbles, light netting the
    water, and a shell spiral of foam and pearls."""
    col = cv.c["colors"]
    L = cv.c["L"]
    gradient(cv, [(0, col["top"]), (1, col["bottom"])])
    nrng = np.random.default_rng(55)
    n1 = np.abs(noise(cv.X.shape, nrng, 22))
    net = np.clip(1 - n1 * 6, 0, 1) * np.clip(cv.D / L, 0.2, 1)
    cv.blend(net, (120, 220, 230), 0.25)
    cv.glow = np.maximum(cv.glow, net * 0.25)
    s = PPU * SS
    for i, d0 in enumerate((1.2, 1.75, 2.3, 2.85)):
        crest = []
        for k in range(60):
            x = -cv.W / 2 + k / 59 * cv.W
            crest.append((x, d0 + 0.09 * math.sin(x * 4.2 + i * 1.7)))
        band = [(x, d + 0.12) for x, d in crest]
        lines(cv, [band], 0.2, col["wave"], blur=2, alpha=0.55)
        lines(cv, [crest], 0.04, col["foam"], glow=0.45, height=0.4)
        img, draw = cv.shapes()  # curls of foam along the crest
        for k in range(0, 60, 6):
            x, d = crest[k]
            cx, cy = cv.sp(x, d)
            r = 0.06 * s
            draw.arc((cx - r, cy - r, cx + r, cy + r), 160, 380, fill=255, width=int(0.02 * s))
        m = cv.layer_mask(img) * cv.inside
        cv.blend(m, col["foam"])
        cv.glow = np.maximum(cv.glow, m * 0.45)
    img, draw = cv.shapes()
    for _ in range(40):
        p = cv.where(rng, 0.12, dmin=0.3)
        if p:
            cx, cy = cv.sp(*p)
            r = rng.uniform(0.02, 0.05) * s
            draw.ellipse((cx - r, cy - r, cx + r, cy + r), outline=255, width=max(2, int(0.008 * s)))
    m = cv.layer_mask(img)
    cv.blend(m, col["foam"], 0.8)
    cv.glow = np.maximum(cv.glow, m * 0.8)
    # the shell spiral, under the collar
    cx, cy = cv.sp(0, 0.75)
    img, draw = cv.shapes()
    pts = []
    for k in range(120):
        t = k / 119 * 3.2 * math.pi
        r = 0.04 + 0.32 * t / (3.2 * math.pi)
        pts.append((cx + math.cos(t) * r * s, cy + math.sin(t) * r * s))
    draw.line(pts, fill=255, width=int(0.03 * s), joint="curve")
    for k in range(10):
        a = k / 10 * 2 * math.pi
        px, py = cx + math.cos(a) * 0.42 * s, cy + math.sin(a) * 0.42 * s
        q = 0.035 * s
        draw.ellipse((px - q, py - q, px + q, py + q), fill=255)
    m = cv.layer_mask(img)
    cv.blend(m, col["pearl"])
    cv.glow = np.maximum(cv.glow, m)
    cv.metal = np.maximum(cv.metal, m * 0.4)
    cv.height = np.maximum(cv.height, m * 0.7)
    trims(cv, col["trim"], col["trim_dark"], width=0.08, metal=0.6, glow=0.15)


def hue(h, s=0.35, v=1.0):
    """An RGB colour (0..255) for a hue in 0..1, pastel by default."""
    i = int(h * 6) % 6
    f = h * 6 - int(h * 6)
    p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
    r, g, b = [(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)][i]
    return (int(r * 255), int(g * 255), int(b * 255))


def facets(draw_fill, draw_line, cv_sp, x0, x1, d0, d1, step, rng, color_at):
    """A jittered triangle mesh over a box: each triangle filled by color_at(x, d), every edge drawn."""
    cols = int((x1 - x0) / step) + 2
    rows = int((d1 - d0) / step) + 2
    pts = [[(x0 + i * step + rng.uniform(-0.3, 0.3) * step, d0 + j * step + rng.uniform(-0.3, 0.3) * step)
            for j in range(rows)] for i in range(cols)]
    for i in range(cols - 1):
        for j in range(rows - 1):
            a, b, c, d = pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1]
            for tri in ((a, b, c), (a, c, d)) if (i + j) % 2 == 0 else ((a, b, d), (b, c, d)):
                cx = sum(p[0] for p in tri) / 3
                cd = sum(p[1] for p in tri) / 3
                draw_fill(tri, color_at(cx, cd))
                draw_line(tri)


def paint_holo(cv, rng):
    """A hologram: pastel light that shifts hue across the cloth, cut into glassy triangles by bright lines."""
    col = cv.c["colors"]
    L = cv.c["L"]
    s = PPU * SS
    fill = Image.new("RGB", (cv.w * SS, cv.h * SS), (0, 0, 0))
    fdraw = ImageDraw.Draw(fill)
    img, draw = cv.shapes()

    def color_at(x, d):
        h = (0.55 + 0.35 * d / L + 0.15 * x + 0.08 * rng.random()) % 1.0
        return hue(h, 0.28 + 0.12 * rng.random(), 0.92 + 0.08 * rng.random())

    facets(lambda tri, c_: fdraw.polygon([cv.sp(x, d) for x, d in tri], fill=c_),
           lambda tri: draw.line([cv.sp(x, d) for x, d in tri + (tri[0],)], fill=255, width=int(0.012 * s)),
           None, -cv.W / 2, cv.W / 2, -0.8, L + 0.1, 0.36, rng, color_at)
    base = np.asarray(fill.resize((cv.w, cv.h), Image.LANCZOS), np.float32) / 255
    cv.color = base
    m = cv.layer_mask(img) * cv.inside
    cv.blend(m, col["line"])
    cv.glow = np.maximum(0.3 * cv.inside, np.maximum(cv.glow, m))
    cv.height = np.maximum(cv.height, m * 0.4)
    # a few bright prism stars where lines meet
    img, draw = cv.shapes()
    for _ in range(14):
        p = cv.where(rng, 0.2)
        if p:
            cx, cy = cv.sp(*p)
            r = rng.uniform(0.05, 0.09) * s
            draw.polygon(star_points(cx, cy, r, r * 0.22, 4), fill=255)
    m = cv.layer_mask(img)
    cv.blend(m, (255, 255, 255))
    cv.glow = np.maximum(cv.glow, m)
    trims(cv, col["trim"], col["trim_dark"], width=0.06, metal=0.3, glow=0.6)


def glyph(draw, cx, cy, size, rng, w):
    """A made-up rune: three to five strokes on a 3 x 3 grid."""
    grid = [(cx + (i - 1) * size / 2, cy + (j - 1) * size / 2) for i in range(3) for j in range(3)]
    for _ in range(rng.randint(3, 5)):
        a, b = rng.sample(grid, 2)
        draw.line((a, b), fill=255, width=w)


def paint_void(cv, rng):
    """Night with no stars: black-violet with a faint nebula, columns of runes down both sides, an eye on the back and
    cracks of violet light running from it, all glowing."""
    col = cv.c["colors"]
    L = cv.c["L"]
    s = PPU * SS
    gradient(cv, [(0, col["top"]), (1, col["bottom"])])
    blobs(cv, rng, 8, 0.4, 0.8, (58, 20, 96), 0.35)
    nrng = np.random.default_rng(66)
    cv.color *= (1 + 0.08 * noise(cv.X.shape, nrng, 30))[..., None]
    # runes in two columns
    img, draw = cv.shapes()
    for side in (-1, 1):
        d = 0.5
        while d < L - 0.4:
            x = side * 0.78 * specs.width(cv.c, d) / 2
            cx, cy = cv.sp(x, d)
            glyph(draw, cx, cy, 0.13 * s, rng, int(0.016 * s))
            d += 0.24
    runes = cv.layer_mask(img) * cv.inside
    glowing = cv.layer_mask(img, blur=4) * cv.inside
    cv.blend(glowing, col["rune"], 0.5)
    cv.blend(runes, col["rune_core"])
    cv.glow = np.maximum(cv.glow, np.maximum(runes, glowing * 0.6))
    # the eye
    ex, ed = 0.0, 1.62
    cx, cy = cv.sp(ex, ed)
    img, draw = cv.shapes()
    eye = []
    for k in range(48):
        t = k / 48 * 2 * math.pi
        eye.append((cx + math.cos(t) * 0.36 * s, cy + math.sin(t) * 0.17 * s * (1 - 0.15 * math.cos(t) ** 2)))
    draw.line(eye + [eye[0]], fill=255, width=int(0.03 * s))
    draw.ellipse((cx - 0.13 * s, cy - 0.13 * s, cx + 0.13 * s, cy + 0.13 * s), outline=255, width=int(0.025 * s))
    for k in range(12):
        a = k / 12 * 2 * math.pi
        draw.line((cx + math.cos(a) * 0.46 * s, cy + math.sin(a) * 0.28 * s,
                   cx + math.cos(a) * 0.56 * s, cy + math.sin(a) * 0.36 * s), fill=255, width=int(0.014 * s))
    m = cv.layer_mask(img)
    cv.blend(cv.layer_mask(img, blur=6), col["rune"], 0.6)
    cv.blend(m, col["eye"])
    img, draw = cv.shapes()
    draw.ellipse((cx - 0.035 * s, cy - 0.1 * s, cx + 0.035 * s, cy + 0.1 * s), fill=255)  # the slit pupil
    pupil = cv.layer_mask(img)
    cv.blend(pupil, (255, 255, 255))
    cv.glow = np.maximum(cv.glow, np.maximum(m, pupil))
    # cracks from the eye
    cracks = []
    for k in range(7):
        a = math.pi / 2 + rng.uniform(-1.2, 1.2)
        x, d = ex + math.cos(a) * 0.4, ed + math.sin(a) * 0.25
        pts = [(x, d)]
        for _ in range(8):
            a += rng.uniform(-0.5, 0.5)
            x += math.cos(a) * 0.16
            d += abs(math.sin(a)) * 0.2
            pts.append((x, d))
        cracks.append(pts)
    lines(cv, cracks, 0.05, col["rune"], glow=0.5, blur=3, alpha=0.5)
    lines(cv, cracks, 0.014, col["rune_core"], glow=1.0)
    trims(cv, col["trim"], col["trim_dark"], width=0.07, metal=0.4, glow=0.35)


CHRONO_GEARS = ((0.27, 1.55, 0.32), (0.72, 1.95, 0.4), (0.36, 2.5, 0.27), (0.64, 2.95, 0.3))  # (u, d, radius): Capes.luau's
CHRONO_DIAL = (0.5, 0.9, 0.4)  # gears and clock hands turn over these (CapeLooks.Chrono)


def gear_outline(draw, cx, cy, r, teeth, w):
    pts = []
    for k in range(teeth * 4):
        a = k / (teeth * 4) * 2 * math.pi
        rr = r * (1.0 if (k // 2) % 2 == 0 else 0.84)
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    draw.line(pts + [pts[0]], fill=255, width=w)
    draw.ellipse((cx - r * 0.55, cy - r * 0.55, cx + r * 0.55, cy + r * 0.55), outline=255, width=w)


def paint_chrono(cv, rng):
    """Gold leaf over bronze: engraved gear sockets joined by circuit lines with nodes, a clock dial high on the back,
    glowing blue gems where the gears' axles sit. The gears and hands themselves turn over it (Capes.luau)."""
    col = cv.c["colors"]
    L = cv.c["L"]
    s = PPU * SS
    gradient(cv, [(0, col["top"]), (0.5, col["bottom"]), (1, col["top"])])
    nrng = np.random.default_rng(77)
    cv.color *= (1 + 0.05 * noise(cv.X.shape, nrng, 12))[..., None]
    cv.metal[:] = cv.c.get("metal", 0.5)
    def at(u, d):
        return ((u - 0.5) * specs.width(cv.c, d), d)
    # circuit lines between the sockets, with nodes
    pts = [at(u, d) for u, d, _ in CHRONO_GEARS] + [at(*CHRONO_DIAL[:2])]
    paths = []
    for (x0, d0), (x1, d1) in zip(pts, pts[1:] + pts[:1]):
        paths.append([(x0, d0), (x0, (d0 + d1) / 2), (x1, (d0 + d1) / 2), (x1, d1)])
    for _ in range(8):
        x, d = rng.uniform(-1, 1), rng.uniform(1.2, 3.1)
        paths.append([(x, d), (x + rng.choice((-1, 1)) * rng.uniform(0.2, 0.5), d), (x + 0.0, d + rng.uniform(0.2, 0.5))])
    m = lines(cv, paths, 0.025, col["engrave"], height=0.0)
    cv.height = np.maximum(cv.height, 0.5 - m * 0.4)
    img, draw = cv.shapes()
    for u, d, r in CHRONO_GEARS:
        cx, cy = cv.sp(*at(u, d))
        gear_outline(draw, cx, cy, r * 1.12 * s, 12, int(0.02 * s))
    for path in paths:
        for x, d in path[1:-1]:
            cx, cy = cv.sp(x, d)
            q = 0.03 * s
            draw.ellipse((cx - q, cy - q, cx + q, cy + q), fill=255)
    m = cv.layer_mask(img) * cv.inside
    cv.blend(m, col["engrave"])
    cv.height = np.maximum(cv.height, 0.5 - m * 0.4)
    # the dial
    u, d, r = CHRONO_DIAL
    cx, cy = cv.sp(*at(u, d))
    img, draw = cv.shapes()
    draw.ellipse((cx - r * s, cy - r * s, cx + r * s, cy + r * s), fill=255)
    dial = cv.layer_mask(img)
    cv.blend(dial, col["dial"])
    cv.metal = np.where(dial > 0.5, 0.1, cv.metal)
    img, draw = cv.shapes()
    draw.ellipse((cx - r * s, cy - r * s, cx + r * s, cy + r * s), outline=255, width=int(0.04 * s))
    for k in range(12):
        a = k / 12 * 2 * math.pi
        r0 = r * (0.72 if k % 3 == 0 else 0.8)
        draw.line((cx + math.cos(a) * r0 * s, cy + math.sin(a) * r0 * s, cx + math.cos(a) * r * 0.9 * s,
                   cy + math.sin(a) * r * 0.9 * s), fill=255, width=int((0.03 if k % 3 == 0 else 0.015) * s))
    ring = cv.layer_mask(img)
    cv.blend(ring, col["trim_dark"])
    cv.metal = np.maximum(cv.metal, ring)
    cv.glow = np.maximum(cv.glow, dial * 0.35)
    # gems at the axles
    img, draw = cv.shapes()
    for u_, d_, r_ in CHRONO_GEARS + (CHRONO_DIAL,):
        gx, gy = cv.sp(*at(u_, d_))
        q = 0.06 * s
        draw.polygon([(gx, gy - q), (gx + q, gy), (gx, gy + q), (gx - q, gy)], fill=255)
    m = cv.layer_mask(img)
    cv.blend(m, col["gem"])
    cv.glow = np.maximum(cv.glow, m)
    cv.metal = np.where(m > 0.5, 0.2, cv.metal)
    trims(cv, col["trim"], col["trim_dark"], width=0.1, metal=1.0)


# ---------------------------------------------------------------- the ten capes of 2026-12-14 (tiers XI to XX)
# Their glow is the cloth's own: soft gradients that rise from the hem, emblems that shine from their middle, lights
# along the tentacles or between the scales; never stripes of neon (the owner, 2026-12-14).

def fade_mask(cv, d0, d1):
    """0 above d0 (studs down the back), 1 below d1, smooth between: a gradient towards the hem."""
    t = np.clip((cv.D - d0) / max(1e-6, d1 - d0), 0, 1)
    return t * t * (3 - 2 * t)


def radial(cv, x, d, r, squash=1.0):
    """exp falloff round (x, d): 1 at the centre, about 0.37 at r."""
    return np.exp(-(((cv.X - x) ** 2 + ((cv.D - d) * squash) ** 2) / (r * r)))


def blossom(draw, cx, cy, r, rot, fill=255):
    """A cherry blossom: five round petals round a small centre."""
    for i in range(5):
        a = rot + 2 * math.pi * i / 5
        px, py = cx + math.cos(a) * r * 0.55, cy + math.sin(a) * r * 0.55
        pr = r * 0.48
        draw.ellipse((px - pr, py - pr, px + pr, py + pr), fill=fill)
    return (cx, cy)


def paint_sakura(cv, rng):
    """Silk crepe from blossom white to deep plum at the hem; two cherry branches climbing from the lower corners,
    clusters of blossoms on them and petals drifting down; a round gold crest with a blossom high on the back. The
    lower blossoms and petals glow softly, more the nearer the hem."""
    col = cv.c["colors"]
    L = cv.c["L"]
    s = PPU * SS
    gradient(cv, [(0, col["top"]), (0.45, col["mid"]), (1, col["bottom"])])
    nrng = np.random.default_rng(111)
    cv.color *= (1 + 0.05 * noise(cv.X.shape, nrng, 40))[..., None]
    blobs(cv, rng, 10, 0.3, 0.7, (255, 214, 232), 0.25)
    branches = []
    for side in (-1, 1):
        pts = []
        x, d = side * 1.25, L - 0.45
        a = -math.pi / 2 - side * 0.75
        for _ in range(12):
            pts.append((x, d))
            a += rng.uniform(-0.25, 0.25)
            x += math.cos(a) * 0.17
            d += math.sin(a) * 0.17
        branches.append(pts)
        for k in range(2, 10, 2):
            bx, bd = pts[k]
            ta = a + side * rng.choice((-1, 1)) * rng.uniform(0.5, 1.1)
            twig = [(bx, bd)]
            for _ in range(3):
                bx += math.cos(ta) * 0.12
                bd += math.sin(ta) * 0.12
                twig.append((bx, bd))
            branches.append(twig)
    lines(cv, branches[:2], 0.05, col["branch"], height=0.5)
    lines(cv, branches[2:], 0.025, col["branch"], height=0.4)
    img, draw = cv.shapes()
    centres = []
    for pts in branches:
        for (x, d) in pts[1:]:
            if rng.random() < 0.75:
                bx, bd = x + rng.uniform(-0.08, 0.08), d + rng.uniform(-0.08, 0.08)
                r = rng.uniform(0.05, 0.1)
                cx, cy = cv.sp(bx, bd)
                blossom(draw, cx, cy, r * s, rng.uniform(0, 1.3))
                centres.append((bx, bd, r))
    flowers = cv.layer_mask(img) * cv.inside
    img, draw = cv.shapes()
    for _ in range(70):
        pt = cv.where(rng, 0.15, dmin=0.5)
        if not pt:
            continue
        cx, cy = cv.sp(*pt)
        r = rng.uniform(0.02, 0.035) * s
        a = rng.uniform(0, math.pi)
        draw.polygon([(cx + math.cos(a + t) * r * (1.6 if k % 2 == 0 else 0.7), cy + math.sin(a + t) * r * (1.6 if k % 2 == 0 else 0.7))
                      for k, t in enumerate(np.linspace(0, 2 * math.pi, 9)[:-1])], fill=255)
    petals = cv.layer_mask(img) * cv.inside
    cv.blend(flowers, col["petal"])
    cv.blend(petals, col["petal"], 0.9)
    img, draw = cv.shapes()
    for bx, bd, r in centres:
        cx, cy = cv.sp(bx, bd)
        q = r * 0.22 * s
        draw.ellipse((cx - q, cy - q, cx + q, cy + q), fill=255)
    hearts = cv.layer_mask(img) * cv.inside
    cv.blend(hearts, col["gold"])
    low = fade_mask(cv, 0.35 * L, L)
    cv.glow = np.maximum(cv.glow, np.maximum(flowers, petals * 0.8) * (0.25 + 0.75 * low))
    cv.glow = np.maximum(cv.glow, hearts * 0.8)
    cv.height = np.maximum(cv.height, flowers * 0.5 + petals * 0.3)
    cx, cy = cv.sp(0.0, 0.78)
    img, draw = cv.shapes()
    draw.ellipse((cx - 0.3 * s, cy - 0.3 * s, cx + 0.3 * s, cy + 0.3 * s), outline=255, width=int(0.035 * s))
    blossom(draw, cx, cy, 0.2 * s, -math.pi / 2)
    crest = cv.layer_mask(img)
    cv.blend(crest, col["gold"])
    cv.metal = np.maximum(cv.metal, crest * 0.9)
    cv.glow = np.maximum(cv.glow, crest * 0.45)
    cv.height = np.maximum(cv.height, crest * 0.8)
    trims(cv, col["trim"], col["trim_dark"], width=0.09)


def paint_phoenix(cv, rng):
    """A firebird's plumage: crimson at the shoulders burning down through flame orange to gold at the feather tips;
    rows of painted feathers under the 3D feather cards, and a gold phoenix with spread wings high on the back. The
    lower feathers glow, from nothing at mid-back to bright gold at the tips."""
    col = cv.c["colors"]
    L = cv.c["L"]
    s = PPU * SS
    gradient(cv, [(0, col["top"]), (0.35, col["mid"]), (0.75, col["low"]), (1, col["bottom"])])
    nrng = np.random.default_rng(122)
    cv.color *= (1 + 0.06 * noise(cv.X.shape, nrng, 20))[..., None]
    img, draw = cv.shapes()
    simg, sdraw = cv.shapes()
    d = 1.2
    row = 0
    while d < L - 0.1:
        n = 9 + row % 2
        for i in range(n):
            u = (i + 0.5 * (row % 2) + 0.25) / n
            w = specs.width(cv.c, d)
            x = (u - 0.5) * w
            fl, fw = 0.42, 0.13
            cx, cy = cv.sp(x, d)
            pts = []
            for k in range(20):
                t = k / 20 * 2 * math.pi
                lx, ly = math.cos(t), math.sin(t)
                pts.append((cx + ly * fw / 2 * (1 - 0.3 * lx) * s, cy + (lx * fl / 2 + fl / 2) * s))
            draw.polygon(pts, outline=255, fill=0, width=int(0.01 * s))
            sdraw.line((cx, cy, cx, cy + fl * 0.95 * s), fill=255, width=int(0.008 * s))
        d += 0.32
        row += 1
    outline = cv.layer_mask(img) * cv.inside
    shaft = cv.layer_mask(simg) * cv.inside
    cv.blend(outline, col["gold"], 0.55)
    cv.blend(shaft, col["gold"], 0.6)
    cv.height = np.maximum(cv.height, outline * 0.5 + shaft * 0.4)
    cx, cy = cv.sp(0.0, 0.85)
    img, draw = cv.shapes()
    draw.ellipse((cx - 0.06 * s, cy - 0.1 * s, cx + 0.06 * s, cy + 0.14 * s), fill=255)
    draw.ellipse((cx - 0.045 * s, cy - 0.2 * s, cx + 0.045 * s, cy - 0.1 * s), fill=255)
    for side in (-1, 1):
        for k in range(5):
            a = math.radians(-35 + k * 14)
            length = (0.5 - 0.05 * k) * s
            bx, by = cx + side * 0.04 * s, cy - 0.02 * s
            ex, ey = bx + side * math.cos(a) * length, by + math.sin(a) * length
            draw.polygon([(bx, by - 0.02 * s), (ex, ey), (bx, by + 0.04 * s)], fill=255)
    for k in range(3):
        a = math.radians(90 + (k - 1) * 18)
        ex, ey = cx + math.cos(a) * 0.45 * s, cy + 0.12 * s + math.sin(a) * 0.45 * s
        draw.polygon([(cx - 0.04 * s, cy + 0.1 * s), (ex, ey), (cx + 0.04 * s, cy + 0.1 * s)], fill=255)
    bird = cv.layer_mask(img)
    cv.blend(cv.layer_mask(img, blur=8), col["low"], 0.5)
    cv.blend(bird, col["gold"])
    cv.metal = np.maximum(cv.metal, bird * 0.85)
    cv.glow = np.maximum(cv.glow, bird * 0.75)
    cv.height = np.maximum(cv.height, bird * 0.8)
    low = fade_mask(cv, 0.45 * L, L)
    cv.glow = np.maximum(cv.glow, low * 0.6 * cv.inside)
    trims(cv, col["trim"], col["trim_dark"], width=0.09)


def paint_aurora(cv, rng):
    """Night-blue silk under the northern lights: three curtains of light made of fine vertical rays, teal and green
    fading to violet and pink, brightest along their lower edge; a sprinkle of stars. The curtains are the glow."""
    col = cv.c["colors"]
    L = cv.c["L"]
    gradient(cv, [(0, col["top"]), (1, col["bottom"])])
    nrng = np.random.default_rng(133)
    cv.color *= (1 + 0.04 * noise(cv.X.shape, nrng, 30))[..., None]
    rays = 0.65 + 0.35 * np.clip(noise(cv.X.shape, nrng, 4) * 0.5 + noise(cv.X.shape, nrng, 2) * 0.5, -1, 1)
    curtains = [(-0.55, 0.7, 2.1, 0.32, 0.9, "teal", "violet"), (0.45, 1.3, 2.9, 0.36, 1.4, "green", "pink"),
                (-0.1, 2.0, L - 0.1, 0.3, 2.2, "teal", "green")]
    glow = np.zeros_like(cv.glow)
    for x0, d0, d1, amp, phase, ca, cb in curtains:
        xc = x0 + amp * np.sin(cv.D * 2.2 + phase)
        width = 0.22 + 0.08 * np.sin(cv.D * 1.3 + phase * 2)
        across = np.exp(-((cv.X - xc) / width) ** 2)
        along = np.clip((cv.D - d0) / 0.25, 0, 1) * np.clip((d1 - cv.D) / 0.6, 0, 1)
        lower = 0.5 + 0.5 * np.clip((cv.D - (d0 + d1) / 2) / ((d1 - d0) / 2), -1, 1)
        inten = across * along * rays * (0.45 + 0.55 * lower)
        t = np.clip((cv.D - d0) / max(0.01, d1 - d0), 0, 1)[..., None]
        tint = rgb(col[ca]) * (1 - t) + rgb(col[cb]) * t
        a = np.clip(inten * 0.95, 0, 1)[..., None]
        cv.color = cv.color * (1 - a) + tint * a
        glow = np.maximum(glow, inten)
    cv.glow = np.maximum(cv.glow, np.clip(glow * 1.1, 0, 1) * cv.inside)
    img, draw = cv.shapes()
    for _ in range(140):
        pt = cv.where(rng, 0.12)
        if not pt:
            continue
        cx, cy = cv.sp(*pt)
        r = rng.uniform(0.006, 0.016) * PPU * SS
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    stars = cv.layer_mask(img) * cv.inside
    cv.blend(stars, col["star"])
    cv.glow = np.maximum(cv.glow, stars * 0.7)
    trims(cv, col["trim"], col["trim_dark"], width=0.08, metal=0.8)


def paint_abyss(cv, rng):
    """The deep sea: black-navy at the shoulders, deep blue, then teal at the tentacles' tips. A great glowing
    jellyfish high on the back trails its tendrils down the cape's seven tentacles, each lit by a line of
    bioluminescent spots that grow brighter and larger towards its tip."""
    col = cv.c["colors"]
    L = cv.c["L"]
    s = PPU * SS
    gradient(cv, [(0, col["top"]), (0.5, col["mid"]), (1, col["bottom"])])
    nrng = np.random.default_rng(144)
    cv.color *= (1 + 0.06 * noise(cv.X.shape, nrng, 26))[..., None]
    ex, ed = 0.0, 0.95
    cx, cy = cv.sp(ex, ed)
    img, draw = cv.shapes()
    draw.chord((cx - 0.45 * s, cy - 0.32 * s, cx + 0.45 * s, cy + 0.32 * s), 180, 360, outline=255, width=int(0.03 * s))
    draw.arc((cx - 0.3 * s, cy - 0.2 * s, cx + 0.3 * s, cy + 0.2 * s), 180, 360, fill=255, width=int(0.018 * s))
    for k in range(9):
        fx = cx + (k - 4) / 4 * 0.42 * s
        draw.arc((fx - 0.055 * s, cy - 0.04 * s, fx + 0.055 * s, cy + 0.07 * s), 0, 180, fill=255, width=int(0.016 * s))
    bell = cv.layer_mask(img)
    glowbell = cv.layer_mask(img, blur=10)
    inside_bell = radial(cv, ex, ed - 0.1, 0.32, 1.4) * (cv.D < ed)
    cv.blend(inside_bell, col["bell"], 0.35)
    cv.blend(glowbell, col["bio"], 0.5)
    cv.blend(bell, col["bell"])
    cv.glow = np.maximum(cv.glow, np.maximum(bell, np.maximum(glowbell * 0.8, inside_bell * 0.6)))
    n = 7
    paths = []
    spots = []
    for k in range(n):
        u = (k + 0.5) / n
        hem = specs.hem_d(cv.c, u)
        pts = []
        d = ed + 0.12
        while d < hem - 0.08:
            w = specs.width(cv.c, d)
            target = (u - 0.5) * w
            start = (k - 3) / 3 * 0.35
            f = min(1.0, (d - ed) / 1.2)
            x = start + (target - start) * f + 0.05 * math.sin(d * 5 + k)
            pts.append((x, d))
            d += 0.06
        paths.append(pts)
        for j, (x, d) in enumerate(pts[::4]):
            if d > 1.5:
                spots.append((x, d, 0.018 + 0.03 * (d - 1.5) / (L - 1.5), j % 3 == 2))
    lines(cv, paths, 0.03, col["bio"], glow=0.4, blur=3, alpha=0.45)
    lines(cv, paths, 0.009, col["bell"], glow=0.7)
    img, draw = cv.shapes()
    img2, draw2 = cv.shapes()
    for x, d, r, alt in spots:
        cx, cy = cv.sp(x, d)
        q = r * s
        (draw2 if alt else draw).ellipse((cx - q, cy - q, cx + q, cy + q), fill=255)
    a_spots = cv.layer_mask(img) * cv.inside
    b_spots = cv.layer_mask(img2) * cv.inside
    halo = cv.layer_mask(img, blur=6) * cv.inside
    low = fade_mask(cv, 1.2, L)
    cv.blend(halo, col["bio"], 0.4)
    cv.blend(a_spots, col["bio"])
    cv.blend(b_spots, col["bio2"])
    cv.glow = np.maximum(cv.glow, np.maximum(a_spots, b_spots) * (0.5 + 0.5 * low))
    cv.glow = np.maximum(cv.glow, halo * 0.5 * low)
    trims(cv, col["trim"], col["trim_dark"], width=0.07, metal=0.6, glow=0.2)


def paint_dragon(cv, rng):
    """Dragon hide: overlapping emerald scales over the whole cape, charring to obsidian towards the hem, where molten
    fire glows in the seams between the scales (from nothing at mid-back to bright at the wing's edge); veins in the
    wing's membranes; a gold dragon's eye with a burning slit pupil high on the back."""
    col = cv.c["colors"]
    L = cv.c["L"]
    s = PPU * SS
    gradient(cv, [(0, col["top"]), (0.55, col["mid"]), (1, col["bottom"])])
    seam = np.zeros_like(cv.glow)
    dome = np.zeros_like(cv.glow)
    d = -0.3
    row = 0
    while d < L + 0.2:
        size = 0.15 + 0.06 * max(0.0, d) / L
        n = int(cv.W / size) + 2
        for i in range(n):
            x = -cv.W / 2 + (i + 0.5 * (row % 2)) * size
            dist = np.sqrt((cv.X - x) ** 2 + (np.maximum(0, cv.D - d) * 1.15) ** 2)
            under = (cv.D >= d - size * 0.1) & (dist < size * 0.62)
            t = np.clip(1 - dist / (size * 0.62), 0, 1)
            dome = np.where(under, t, dome)
            seam = np.where(under, (t < 0.16).astype(np.float32), seam)
        d += size * 0.55
        row += 1
    shade = 0.75 + 0.35 * dome
    cv.color *= shade[..., None]
    cv.blend(seam * 0.6, col["scale_edge"], 0.5)
    low = fade_mask(cv, 0.5 * L, L)
    molten = seam * low
    cv.blend(molten, col["molten"])
    cv.blend(molten * fade_mask(cv, 0.8 * L, L), col["molten_core"], 0.6)
    cv.glow = np.maximum(cv.glow, molten * 0.95)
    cv.height = np.maximum(cv.height, dome * 0.6)
    veins = []
    for k in range(5):
        u = k / 4
        tip_d = specs.hem_d(cv.c, min(0.999, max(0.001, u)))
        tx = (u - 0.5) * specs.width(cv.c, tip_d)
        for a in (-0.55, -0.2, 0.2, 0.55):
            if (k == 0 and a < 0) or (k == 4 and a > 0):
                continue
            veins.append([(tx, tip_d - 0.02), (tx + a * 0.35, tip_d - 0.45), (tx + a * 0.55, tip_d - 0.85)])
    lines(cv, veins, 0.018, col["molten"], glow=0.6, height=0.5)
    ex, ed = 0.0, 0.92
    cx, cy = cv.sp(ex, ed)
    img, draw = cv.shapes()
    eye = []
    for k in range(48):
        t = k / 48 * 2 * math.pi
        eye.append((cx + math.cos(t) * 0.38 * s, cy + math.sin(t) * 0.16 * s * (1 - 0.2 * math.cos(t) ** 2)))
    draw.polygon(eye, fill=255)
    iris = cv.layer_mask(img)
    cv.blend(iris, col["gold"])
    img, draw = cv.shapes()
    draw.line(eye + [eye[0]], fill=255, width=int(0.028 * s))
    rim = cv.layer_mask(img)
    cv.blend(rim, col["trim_dark"])
    img, draw = cv.shapes()
    draw.ellipse((cx - 0.035 * s, cy - 0.14 * s, cx + 0.035 * s, cy + 0.14 * s), fill=255)
    pupil = cv.layer_mask(img)
    cv.blend(pupil, col["molten"])
    cv.metal = np.maximum(cv.metal, (iris - pupil).clip(0, 1) * 0.8)
    cv.glow = np.maximum(cv.glow, np.maximum(iris * 0.5, pupil))
    cv.height = np.maximum(cv.height, rim * 0.8)
    trims(cv, col["trim"], col["trim_dark"], width=0.09)


def paint_geode(cv, rng):
    """Cut stone split open: slate-grey rock, crazed with fine purple crystal veins, and in the middle of the back a
    great geode: a rough rim, bands of white quartz, lilac and amethyst, crystal teeth pointing in to a core that glows
    the brightest of all. Towards the hem the stone turns to amethyst crystal, its points faintly alight."""
    col = cv.c["colors"]
    L = cv.c["L"]
    gradient(cv, [(0, col["top"]), (1, col["bottom"])])
    nrng = np.random.default_rng(155)
    mott = noise(cv.X.shape, nrng, 18) * 0.6 + noise(cv.X.shape, nrng, 6) * 0.4
    cv.color *= (0.85 + 0.25 * mott)[..., None]
    cv.height = np.maximum(cv.height, 0.4 + 0.3 * mott)
    ex, ed = 0.0, 1.55
    ang = np.arctan2(cv.D - ed, cv.X - ex)
    wob = 1 + 0.08 * np.sin(ang * 5 + 1) + 0.05 * np.sin(ang * 11 + 2)
    rr = np.sqrt(((cv.X - ex) / 0.78) ** 2 + ((cv.D - ed) / 0.98) ** 2) / wob
    bands = [(1.0, 0.9, "stone_dark"), (0.9, 0.78, "quartz"), (0.78, 0.66, "lilac"), (0.66, 0.5, "amethyst")]
    for r0, r1, name in bands:
        m = ((rr <= r0) & (rr > r1)).astype(np.float32)
        cv.blend(m, col[name])
    inner = (rr <= 0.5).astype(np.float32)
    core_t = np.clip(1 - rr / 0.5, 0, 1)
    tint = rgb(col["amethyst"]) * (1 - core_t[..., None]) + rgb(col["core"]) * core_t[..., None]
    cv.color = cv.color * (1 - inner[..., None]) + tint * inner[..., None]
    img, draw = cv.shapes()
    for k in range(22):
        a = 2 * math.pi * k / 22 + rng.uniform(-0.05, 0.05)
        r_out = 0.5 * (1 + 0.08 * math.sin(a * 5 + 1))
        r_in = r_out * rng.uniform(0.45, 0.7)
        bx, bd = ex + math.cos(a) * 0.78 * r_out, ed + math.sin(a) * 0.98 * r_out
        tx, td = ex + math.cos(a) * 0.78 * r_in, ed + math.sin(a) * 0.98 * r_in
        w = 0.07
        px, pd = -math.sin(a) * w, math.cos(a) * w
        draw.polygon([cv.sp(bx + px, bd + pd), cv.sp(tx, td), cv.sp(bx - px, bd - pd)], fill=255)
    teeth = cv.layer_mask(img)
    cv.blend(teeth, col["lilac"], 0.7)
    geode_glow = np.clip(np.maximum(core_t * 1.0, ((rr <= 0.66) & (rr > 0.5)) * 0.55), 0, 1)
    cv.glow = np.maximum(cv.glow, np.maximum(geode_glow, teeth * 0.65))
    cv.height = np.maximum(cv.height, ((rr <= 1) & (rr > 0.9)) * 0.9 + teeth * 0.7)
    veins = []
    for k in range(9):
        a = 2 * math.pi * k / 9 + rng.uniform(-0.2, 0.2)
        x, d = ex + math.cos(a) * 0.8, ed + math.sin(a) * 1.0
        pts = [(x, d)]
        for _ in range(7):
            a += rng.uniform(-0.6, 0.6)
            x += math.cos(a) * 0.13
            d += math.sin(a) * 0.13
            pts.append((x, d))
        veins.append(pts)
    lines(cv, veins, 0.03, col["amethyst"], glow=0.3, blur=3, alpha=0.5)
    lines(cv, veins, 0.01, col["core"], glow=0.55)
    low = fade_mask(cv, L - 0.75, L)
    cv.blend(low * 0.85, col["crystal"])
    cv.glow = np.maximum(cv.glow, low * 0.55 * cv.inside)
    trims(cv, col["trim"], col["trim_dark"], width=0.08, metal=0.7)


def paint_phantom(cv, rng):
    """Ghost silk: dusky blue at the shoulders, paling to spectral cyan where it fades away to nothing at the hem;
    curls of glowing mist drifting down it, a soul flame high on the back, faint runes down the sides. The wisps and
    the flame glow, brighter as the cloth fades."""
    col = cv.c["colors"]
    L = cv.c["L"]
    s = PPU * SS
    gradient(cv, [(0, col["top"]), (0.55, col["mid"]), (1, col["bottom"])])
    nrng = np.random.default_rng(166)
    cv.color *= (1 + 0.06 * noise(cv.X.shape, nrng, 28))[..., None]
    curls = []
    for k in range(14):
        pt = cv.where(rng, 0.2, dmin=0.6)
        if not pt:
            continue
        x, d = pt
        a = rng.uniform(0, 2 * math.pi)
        pts = []
        r = rng.uniform(0.1, 0.22)
        for j in range(26):
            t = j / 25 * 1.7 * math.pi
            rr = r * (1 - j / 34)
            pts.append((x + math.cos(a + t) * rr, d + math.sin(a + t) * rr + j * 0.012))
        curls.append(pts)
    m = lines(cv, curls, 0.022, col["ghost"], glow=0.0, blur=2, alpha=0.65)
    low = fade_mask(cv, 0.8, L)
    cv.glow = np.maximum(cv.glow, m * (0.3 + 0.6 * low))
    fx, fd = 0.0, 1.1
    cx, cy = cv.sp(fx, fd)
    outer, inner = [], []
    for k in range(40):
        t = k / 40 * 2 * math.pi
        rx, ry = 0.24, 0.42
        y = math.sin(t)
        xx = math.cos(t) * (1 - 0.7 * max(0.0, -y)) ** 1.2
        outer.append((cx + xx * rx * s, cy + (y * ry + 0.08) * s))
        inner.append((cx + xx * rx * 0.5 * s, cy + (y * ry * 0.55 + 0.16) * s))
    img, draw = cv.shapes()
    draw.polygon(outer, fill=255)
    flame_m = cv.layer_mask(img)
    img, draw = cv.shapes()
    draw.polygon(inner, fill=255)
    core = cv.layer_mask(img)
    cv.blend(cv.layer_mask(img, blur=12), col["ghost"], 0.4)
    cv.blend(flame_m, col["ghost"], 0.8)
    cv.blend(core, (240, 255, 255))
    cv.glow = np.maximum(cv.glow, np.maximum(flame_m * 0.85, core))
    img, draw = cv.shapes()
    for side in (-1, 1):
        d = 0.5
        while d < L * 0.7:
            x = side * 0.8 * specs.width(cv.c, d) / 2
            glyph(draw, *cv.sp(x, d), 0.11 * s, rng, int(0.012 * s))
            d += 0.3
    runes = cv.layer_mask(img) * cv.inside
    cv.blend(runes, col["violet"], 0.8)
    cv.glow = np.maximum(cv.glow, runes * 0.6)
    trims(cv, col["trim"], col["trim_dark"], width=0.06, metal=0.4, glow=0.3)


def paint_eclipse(cv, rng):
    """Black velvet warming to deep ember red at the hem; high on the back a total eclipse: a black disc in a blazing
    gold corona with flares, and fine gold rays running from it down to every point of the sun-ray hem. The corona is
    the glow, brightest at the disc's edge and fading outwards."""
    col = cv.c["colors"]
    L = cv.c["L"]
    s = PPU * SS
    gradient(cv, [(0, col["top"]), (0.6, col["mid"]), (1, col["bottom"])])
    nrng = np.random.default_rng(177)
    cv.color *= (1 + 0.05 * noise(cv.X.shape, nrng, 22))[..., None]
    ex, ed, R = 0.0, 1.15, 0.4
    dist = np.sqrt((cv.X - ex) ** 2 + (cv.D - ed) ** 2)
    ang = np.arctan2(cv.D - ed, cv.X - ex)
    flare = 1 + 0.35 * np.clip(np.sin(ang * 7 + 0.4) * np.sin(ang * 3 + 1.1), 0, 1) + 0.2 * np.clip(noise(cv.X.shape, nrng, 8), 0, 1)
    corona = np.exp(-np.clip(dist - R, 0, None) / (0.13 * flare)) * (dist >= R)
    t = np.clip((dist - R) / 0.35, 0, 1)[..., None]
    tint = rgb(col["corona"]) * (1 - t) + rgb(col["flare"]) * t
    a = np.clip(corona, 0, 1)[..., None]
    cv.color = cv.color * (1 - a) + tint * a
    disc = (dist < R).astype(np.float32)
    cv.blend(disc, col["disc"])
    cv.glow = np.maximum(cv.glow, np.clip(corona * 1.2, 0, 1))
    rays = []
    n = 11
    for k in range(n):
        u = (k + 0.5) / n
        hd = specs.hem_d(cv.c, u) - 0.12
        hx = (u - 0.5) * specs.width(cv.c, hd)
        a0 = math.atan2(hd - ed, hx - ex)
        rays.append([(ex + math.cos(a0) * (R + 0.45), ed + math.sin(a0) * (R + 0.45)), (hx, hd)])
    for k in range(10):
        a0 = math.pi + (k + 0.5) / 10 * math.pi
        rays.append([(ex + math.cos(a0) * (R + 0.4), ed + math.sin(a0) * (R + 0.4)),
                     (ex + math.cos(a0) * (R + 0.85), ed + math.sin(a0) * (R + 0.75))])
    m = lines(cv, rays, 0.014, col["gold"], glow=0.35, height=0.5)
    cv.metal = np.maximum(cv.metal, m * 0.9)
    img, draw = cv.shapes()
    for _ in range(40):
        pt = cv.where(rng, 0.15)
        if not pt or (abs(pt[1] - ed) < 0.8 and abs(pt[0]) < 0.8):
            continue
        cx, cy = cv.sp(*pt)
        r = rng.uniform(0.02, 0.04) * s
        draw.polygon(star_points(cx, cy, r, r * 0.3, 4), fill=255)
    stars = cv.layer_mask(img) * cv.inside
    cv.blend(stars, col["star"])
    cv.glow = np.maximum(cv.glow, stars * 0.7)
    trims(cv, col["trim"], col["trim_dark"], width=0.1)


def paint_nebula(cv, rng):
    """Deep space: clouds of magenta, teal and violet nebula, a spiral galaxy in the middle of the back with a white-
    gold core and two arms, and countless stars. The galaxy glows from its core outwards; the nebulae glow softly."""
    col = cv.c["colors"]
    s = PPU * SS
    gradient(cv, [(0, col["top"]), (1, col["bottom"])])
    nrng = np.random.default_rng(188)
    neb = np.zeros_like(cv.glow)
    for k in range(12):
        p_ = cv.where(rng, 0.1)
        if not p_:
            continue
        x, d = p_
        r = rng.uniform(0.4, 0.9)
        m = radial(cv, x, d, r, 0.8) * (0.5 + 0.5 * np.clip(noise(cv.X.shape, nrng, 40) + 0.3, 0, 1))
        tone = col[("magenta", "teal", "violet")[k % 3]]
        cv.blend(m, tone, 0.45)
        neb = np.maximum(neb, m)
    cv.glow = np.maximum(cv.glow, neb * 0.3 * cv.inside)
    gx, gd = 0.0, 1.75
    dx, dd = cv.X - gx, (cv.D - gd) * 1.25
    r = np.sqrt(dx * dx + dd * dd)
    th = np.arctan2(dd, dx)
    arm = np.zeros_like(r)
    for k in range(2):
        phase = th - 2.6 * np.log(r + 0.05) + k * math.pi
        arm = np.maximum(arm, (0.5 + 0.5 * np.cos(phase)) ** 6)
    galaxy = np.clip(arm * np.exp(-r / 0.55) * 1.2 + np.exp(-(r / 0.12) ** 2), 0, 1)
    t = np.clip(r / 0.6, 0, 1)[..., None]
    tint = rgb(col["core"]) * (1 - t) + rgb(col["violet"]) * t
    a = galaxy[..., None]
    cv.color = cv.color * (1 - a) + tint * a
    cv.glow = np.maximum(cv.glow, galaxy)
    layers = {}
    for _ in range(220):
        pt = cv.where(rng, 0.1)
        if not pt:
            continue
        big = rng.random() < 0.15
        if big not in layers:
            layers[big] = cv.shapes()
        cx, cy = cv.sp(*pt)
        rr = (rng.uniform(0.03, 0.05) if big else rng.uniform(0.006, 0.016)) * s
        if big:
            layers[big][1].polygon(star_points(cx, cy, rr, rr * 0.25, 4), fill=255)
        else:
            layers[big][1].ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=255)
    for big, (img, _) in layers.items():
        m = cv.layer_mask(img) * cv.inside
        cv.blend(m, col["star"])
        cv.glow = np.maximum(cv.glow, m * (1.0 if big else 0.75))
    trims(cv, col["trim"], col["trim_dark"], width=0.08, metal=0.8, glow=0.25)


ELEMENT_COLOURS = [(255, 110, 40), (120, 210, 255), (255, 236, 90), (190, 140, 80), (170, 240, 220),
                   (60, 150, 255), (110, 220, 90), (255, 250, 210), (140, 80, 200), (220, 120, 255)]


def paint_archmage(cv, rng):
    """Royal purple velvet with a damask of darker diamonds, a gold filigree border of scrolls set with gems inside the
    trim, and in the middle of the back a great arcane circle: two gold rings with runes between them, a hexagram, a
    star at its heart, and the ten elements' sigils round it, each in its colour. The circle and the gems glow."""
    col = cv.c["colors"]
    L = cv.c["L"]
    s = PPU * SS
    gradient(cv, [(0, col["top"]), (1, col["bottom"])])
    nrng = np.random.default_rng(199)
    cv.color *= (1 + 0.06 * noise(cv.X.shape, nrng, 10))[..., None]
    lat = (np.abs(((cv.X * 4.2) % 1) - 0.5) + np.abs((((cv.D + 0.1) * 3.4) % 1) - 0.5)) < 0.18
    cv.blend(lat.astype(np.float32) * 0.5, (30, 8, 54), 0.5)
    cv.height = np.maximum(cv.height, lat * 0.35)
    scrolls = []
    for side in (-1, 1):
        d = 0.3
        while d < L - 0.4:
            x = side * (specs.width(cv.c, d) / 2 - 0.24)
            pts = []
            for j in range(18):
                t = j / 17 * 1.6 * math.pi
                rr = 0.07 * (1 - j / 24)
                pts.append((x + side * math.cos(t) * rr, d + math.sin(t) * rr))
            scrolls.append(pts)
            d += 0.22
    m = lines(cv, scrolls, 0.012, col["gold"], height=0.6)
    cv.metal = np.maximum(cv.metal, m)
    img, draw = cv.shapes()
    for side in (-1, 1):
        d = 0.41
        while d < L - 0.4:
            x = side * (specs.width(cv.c, d) / 2 - 0.24)
            cx, cy = cv.sp(x, d)
            q = 0.028 * s
            draw.polygon([(cx, cy - q), (cx + q * 0.7, cy), (cx, cy + q), (cx - q * 0.7, cy)], fill=255)
            d += 0.44
    gems = cv.layer_mask(img)
    cv.blend(gems, col["gem"])
    cv.glow = np.maximum(cv.glow, gems)
    ex, ed = 0.0, 1.75
    cx, cy = cv.sp(ex, ed)
    img, draw = cv.shapes()
    for rr, w in ((0.82, 0.03), (0.66, 0.02), (0.36, 0.016)):
        draw.ellipse((cx - rr * s, cy - rr * s, cx + rr * s, cy + rr * s), outline=255, width=int(w * s))
    for k in range(2):
        pts = [(cx + math.cos(math.pi / 2 + k * math.pi + i * 2 * math.pi / 3) * 0.66 * s,
                cy - math.sin(math.pi / 2 + k * math.pi + i * 2 * math.pi / 3) * 0.66 * s) for i in range(3)]
        draw.line(pts + [pts[0]], fill=255, width=int(0.016 * s))
    for k in range(24):
        a = 2 * math.pi * k / 24
        glyph(draw, cx + math.cos(a) * 0.74 * s, cy + math.sin(a) * 0.74 * s, 0.06 * s, rng, int(0.008 * s))
    draw.polygon(star_points(cx, cy, 0.2 * s, 0.07 * s, 8, math.pi / 8), fill=255)
    circle = cv.layer_mask(img)
    cv.blend(cv.layer_mask(img, blur=8), col["arcane"], 0.45)
    cv.blend(circle, col["rune"])
    cv.metal = np.maximum(cv.metal, circle * 0.6)
    cv.glow = np.maximum(cv.glow, circle)
    cv.height = np.maximum(cv.height, circle * 0.7)
    for k, tone in enumerate(ELEMENT_COLOURS):
        a = -math.pi / 2 + 2 * math.pi * k / 10
        sx, sd = ex + math.cos(a) * 1.0, ed + math.sin(a) * 1.0
        img, draw = cv.shapes()
        scx, scy = cv.sp(sx, sd)
        q = 0.085 * s
        draw.ellipse((scx - q, scy - q, scx + q, scy + q), outline=255, width=int(0.014 * s))
        draw.polygon(star_points(scx, scy, q * 0.6, q * 0.22, 3 + k % 4), fill=255)
        m = cv.layer_mask(img) * cv.inside
        cv.blend(m, tone)
        cv.glow = np.maximum(cv.glow, m * 0.9)
    trims(cv, col["trim"], col["trim_dark"], width=0.11)


PAINTERS = {"Astral": paint_astral, "Ember": paint_ember, "Frost": paint_frost, "Wanderer": paint_wanderer,
            "Wildwood": paint_wildwood, "Storm": paint_storm, "Tide": paint_tide, "Holo": paint_holo,
            "Void": paint_void, "Chrono": paint_chrono, "Sakura": paint_sakura, "Phoenix": paint_phoenix,
            "Aurora": paint_aurora, "Abyss": paint_abyss, "Dragon": paint_dragon, "Geode": paint_geode,
            "Phantom": paint_phantom, "Eclipse": paint_eclipse, "Nebula": paint_nebula, "Archmage": paint_archmage}


# ---------------------------------------------------------------- the bands below the outside

def band_rows(band):
    return int(round(band[0] * TEX)), int(round(band[1] * TEX))


def _mix(c0, c1, t):
    t = np.clip(t, 0, 1)[..., None]
    return rgb(c0) * (1 - t) + rgb(c1) * t


def extra_sakura(c, col, a, b, h, stamp, nrng, rng):
    """The plum silk collar: gold along its top and ends, a row of small blossoms along its middle."""
    base = np.broadcast_to(rgb(col["extra"]), (h, TEX, 3)).copy() * (1 + 0.05 * noise((h, TEX), nrng, 20))[..., None]
    rim = ((b > 0.86) | (a < 0.025) | (a > 0.975)).astype(np.float32)
    fl = stamp(lambda d: [blossom(d, (i + 0.5) / 13 * TEX * SS, 0.5 * h * SS, 0.2 * h * SS, i * 0.4) for i in range(13)])
    base = base * (1 - rim[..., None]) + rgb(col["trim"]) * rim[..., None]
    base = base * (1 - fl[..., None]) + rgb(col["petal"]) * fl[..., None]
    return base, fl * 0.7, rim, rim * 0.8 + fl * 0.4, np.maximum(rim, fl)


def extra_eclipse(c, col, a, b, h, stamp, nrng, rng):
    """The rayed collar: black velvet, gold rays fanning up it from its base, a gold rim."""
    base = np.broadcast_to(rgb(col["extra"]), (h, TEX, 3)).copy()
    rim = ((b > 0.88) | (a < 0.02) | (a > 0.98)).astype(np.float32)
    rays = stamp(lambda d: [d.polygon([((i + 0.5) / 22 * TEX * SS - 6 * SS, h * SS * 0.02), ((i + 0.5) / 22 * TEX * SS, h * SS * 0.95),
                                        ((i + 0.5) / 22 * TEX * SS + 6 * SS, h * SS * 0.02)], fill=255) for i in range(22)])
    base = base * (1 - rim[..., None]) + rgb(col["trim"]) * rim[..., None]
    base = base * (1 - rays[..., None]) + rgb(col["gold"]) * rays[..., None]
    return base, np.maximum(rays * 0.6, rim * 0.3), np.maximum(rim, rays), rim * 0.8 + rays * 0.5, np.maximum(rim, rays)


def extra_hood_glow(kind):
    def paint(c, col, a, b, h, stamp, nrng, rng):
        """A hood: Abyss's deep blue with glowing spots along its rim; Phantom's ghost silk with faint wisps."""
        base = _mix(col["extra"], col["mid"], b * 0.6) * (1 + 0.06 * noise((h, TEX), nrng, 16))[..., None]
        rim = ((b < 0.07) | (a < 0.035) | (a > 0.965)).astype(np.float32)
        if kind == "abyss":
            dots = stamp(lambda d: [d.ellipse(((i + 0.5) / 20 * TEX * SS - 7 * SS, 0.16 * h * SS - 7 * SS,
                                               (i + 0.5) / 20 * TEX * SS + 7 * SS, 0.16 * h * SS + 7 * SS), fill=255) for i in range(20)])
            base = base * (1 - dots[..., None]) + rgb(col["bio"]) * dots[..., None]
            g = dots
        else:
            wisp = np.clip(noise((h, TEX), nrng, 14) * 1.4, 0, 1) * (0.4 + 0.6 * b)
            base = base * (1 - 0.5 * wisp[..., None]) + rgb(col["ghost"]) * 0.5 * wisp[..., None]
            g = wisp * 0.5
        base = base * (1 - rim[..., None]) + rgb(col["trim"]) * rim[..., None]
        return base, np.maximum(g, rim * 0.3), rim * 0.6, rim * 0.8, np.maximum(rim, g)
    return paint


def extra_capelet(kind):
    def paint(c, col, a, b, h, stamp, nrng, rng):
        """The short capelet over the shoulders: Nebula's starry space silk with a silver rim; the Archmage's white
        ermine with black tails and a gold rim along its hem."""
        rim = ((b > 0.9) | (a < 0.02) | (a > 0.98)).astype(np.float32)
        if kind == "nebula":
            base = _mix(col["extra"], col["violet"], b * 0.35)
            stars = stamp(lambda d: [d.ellipse((x - r, y - r, x + r, y + r), fill=255) for x, y, r in
                                     [(rng.uniform(0, TEX * SS), rng.uniform(0, h * SS), rng.uniform(1.5, 4) * SS) for _ in range(160)]])
            base = base * (1 - stars[..., None]) + rgb(col["star"]) * stars[..., None]
            g = stars
            hh = 0.4 + stars * 0.3
        else:
            streak = noise((h, TEX), nrng, 3) * 0.5 + noise((h, TEX), nrng, 9) * 0.5
            base = np.broadcast_to(rgb(col["extra"]), (h, TEX, 3)).copy() * (0.92 + 0.08 * streak)[..., None]
            spots = stamp(lambda d: [d.ellipse((x - 5 * SS, y - 11 * SS, x + 5 * SS, y + 11 * SS), fill=255) for x, y in
                                     [((i + 0.5 * (j % 2)) / 16 * TEX * SS, (j + 0.5) / 5 * h * SS) for i in range(16) for j in range(5)]])
            base = base * (1 - spots[..., None]) + rgb(col["spot"]) * spots[..., None]
            g = np.zeros((h, TEX), np.float32)
            hh = 0.5 + 0.5 * streak
        base = base * (1 - rim[..., None]) + rgb(col["trim"]) * rim[..., None]
        return base, np.maximum(g, rim * 0.25), rim, np.maximum(hh, rim * 0.8), np.maximum(rim, g)
    return paint


def extra_spines(c, col, a, b, h, stamp, nrng, rng):
    """The dragon's horns: ivory bone darkening to a black tip along each (b: base to tip), fine growth rings."""
    base = _mix(col["horn"], col["horn_tip"], np.clip((b - 0.45) / 0.55, 0, 1) ** 1.3)
    rings = (np.abs(((b * 9) % 1) - 0.5) < 0.06).astype(np.float32) * (b < 0.7)
    base = base * (1 - 0.18 * rings[..., None])
    return base, np.zeros((h, TEX), np.float32), np.zeros((h, TEX), np.float32), 0.5 + 0.3 * rings, np.zeros((h, TEX), np.float32)


def extra_shards(c, col, a, b, h, stamp, nrng, rng):
    """Amethyst crystal: deep violet at the base to bright pink-white at the tip, facet lines; the tips glow."""
    base = _mix(col["amethyst"], col["core"], np.clip(b, 0, 1) ** 1.5)
    facets = (np.abs(((a * 6) % 1) - 0.5) < 0.03).astype(np.float32)
    base = base * (1 + 0.25 * facets[..., None])
    g = np.clip(b, 0, 1) ** 1.6 * 0.9 + facets * 0.2
    return base, np.clip(g, 0, 1), np.zeros((h, TEX), np.float32), 0.5 + 0.4 * facets, np.zeros((h, TEX), np.float32)


NEW_EXTRAS = {"Sakura": extra_sakura, "Eclipse": extra_eclipse, "Abyss": extra_hood_glow("abyss"),
              "Phantom": extra_hood_glow("phantom"), "Nebula": extra_capelet("nebula"),
              "Archmage": extra_capelet("archmage"), "Dragon": extra_spines, "Geode": extra_shards}


def paint_feathers(c, color, glow, metal, height):
    """The Phoenix Plume's feather cards, in the LEAVES band: four cells (deep crimson, crimson, flame, gold), each a
    feather lying along the cell's height from its quill (b = 0) to its tip (b = 1): barbs angled off a pale shaft,
    the colour burning to gold towards the tip, and the tip glowing."""
    col = c["colors"]
    l0, l1 = band_rows(specs.LEAVES)
    lh = l1 - l0
    bb, aa = np.mgrid[0:lh, 0:TEX].astype(np.float32)
    bb, aa = (bb + 0.5) / lh, (aa + 0.5) / TEX
    out = np.zeros((lh, TEX, 3), np.float32)
    g = np.zeros((lh, TEX), np.float32)
    hh = np.zeros((lh, TEX), np.float32)
    # the roots match the cloth they lie on (flame orange low on the back), so the cards grow out of it
    starts = [col["low"], col["feather_mid"], (250, 132, 34), (226, 86, 22)]
    for k in range(4):
        sel = (aa >= k / 4) & (aa < (k + 1) / 4)
        local = (aa - (k + 0.5) / 4) * 4  # -0.5..0.5 across the cell
        t = np.clip(bb, 0, 1)
        tone = _mix(starts[k], col["feather_tip"], np.clip((t - 0.35) / 0.65, 0, 1) ** 1.2)
        barbs = 0.88 + 0.12 * np.sin((bb * 46 + np.abs(local) * 14) * math.pi)
        shaft = np.exp(-(local / 0.035) ** 2)
        cell = tone * barbs[..., None] * (1 - 0.35 * shaft[..., None]) + rgb((255, 236, 190)) * 0.35 * shaft[..., None]
        out = np.where(sel[..., None], cell, out)
        g = np.where(sel, np.clip((t - 0.55) / 0.45, 0, 1) ** 1.4, g)
        hh = np.where(sel, 0.4 + 0.2 * barbs + 0.3 * shaft, hh)
    color[l0:l1] = out
    glow[l0:l1] = g
    height[l0:l1] = hh
    metal[l0:l1] = 0


def paint_extra(name, c, color, glow, metal, height, rng):
    """The collar, hood, mantle or pauldrons' outside, in the EXTRA band: a across, b from its base edge (0) to its far
    edge (1); and the Wildwood Mantle's leaf colours in the LEAVES band."""
    r0, r1 = band_rows(specs.EXTRA)
    h = r1 - r0
    b, a = np.mgrid[0:h, 0:TEX].astype(np.float32)
    b, a = (b + 0.5) / h, (a + 0.5) / TEX
    col = c["colors"]
    base = np.broadcast_to(rgb(col.get("extra", col["lining"])), (h, TEX, 3)).copy()
    g = np.zeros((h, TEX), np.float32)
    m = np.zeros((h, TEX), np.float32)
    hh = np.zeros((h, TEX), np.float32)
    nrng = np.random.default_rng(3)
    keep = np.zeros((h, TEX), np.float32)  # what stays drawn here over a generated material: rims, stars, runes

    def stamp(draw_fn):
        img = Image.new("L", (TEX * SS, h * SS), 0)
        draw_fn(ImageDraw.Draw(img))
        return np.asarray(img.resize((TEX, h), Image.LANCZOS), np.float32) / 255

    def over(mask, colour):
        nonlocal base
        base = base * (1 - mask[..., None]) + rgb(colour) * mask[..., None]

    if name in NEW_EXTRAS:
        base, g, m, hh, keep = NEW_EXTRAS[name](c, col, a, b, h, stamp, nrng, rng)
    elif c["extra"] == "collar" and name == "Tide":  # deep water rising to a crest of foam, bubbles in it
        base = base * (1 - 0.5 * b[..., None]) + rgb(col["wave"]) * 0.5 * b[..., None]
        foam = ((b > 0.8) | (a < 0.02) | (a > 0.98)).astype(np.float32)
        over(foam, col["foam"])
        g = np.maximum(g, foam * 0.5)
        m, hh = foam * 0.3, foam * 0.7
        keep = foam
    elif c["extra"] == "collar":  # gold along its top and ends, small stars along the middle
        rim = ((b > 0.86) | (a < 0.025) | (a > 0.975)).astype(np.float32)
        over(rim, col["trim"])
        m, hh = rim, rim * 0.8
        st = stamp(lambda d: [d.polygon(star_points((i + 0.5) / 13 * TEX * SS, 0.5 * h * SS,
                                                    (0.16 if i % 2 == 0 else 0.1) * h * SS,
                                                    (0.16 if i % 2 == 0 else 0.1) * h * SS * 0.35, 4), fill=255)
                              for i in range(13)])
        over(st, col["star"])
        g = np.maximum(g, st)
        keep = np.maximum(rim, st)
    elif c["extra"] == "hood":
        rim = ((b < 0.07) | (a < 0.035) | (a > 0.965)).astype(np.float32)
        if name == "Holo":  # the same glassy facets as the cloth, glowing edges
            fill = Image.new("RGB", (TEX, h), (0, 0, 0))
            fdraw = ImageDraw.Draw(fill)
            edge_img = Image.new("L", (TEX, h), 0)
            edraw = ImageDraw.Draw(edge_img)
            frng = random.Random(9)
            facets(lambda tri, c_: fdraw.polygon([(x * TEX, y * h) for x, y in tri], fill=c_),
                   lambda tri: edraw.line([(x * TEX, y * h) for x, y in tri + (tri[0],)], fill=255, width=2),
                   None, 0, 1, 0, 1, 0.09, frng,
                   lambda x, y: hue((0.55 + 0.4 * x + 0.1 * frng.random()) % 1.0, 0.3 + 0.1 * frng.random()))
            base = np.asarray(fill, np.float32) / 255
            edges = np.asarray(edge_img, np.float32) / 255
            over(edges, col["line"])
            g = np.maximum(g, np.maximum(0.3, np.maximum(edges, rim)))
        elif name == "Void":  # black, a violet rim, runes along the opening
            st = stamp(lambda d: [glyph(d, (i + 0.5) / 18 * TEX * SS, 0.3 * h * SS, 0.25 * h * SS, rng, 2 * SS)
                                  for i in range(18)])
            over(st, col["rune_core"])
            g = np.maximum(g, np.maximum(st, rim * 0.6))
        elif name == "Storm":  # cloud and a fork of lightning
            cloud = np.clip(noise((h, TEX), nrng, 10), 0, 1)
            over(cloud * 0.6, col["cloud"])
            st = stamp(lambda d: d.line([(x * TEX * SS, (0.2 + 0.5 * abs(math.sin(x * 37))) * h * SS)
                                         for x in np.linspace(0.1, 0.9, 14)], fill=255, width=2 * SS))
            over(st, col["bolt_core"])
            g = np.maximum(g, st)
        else:
            base *= (1 + 0.06 * noise((h, TEX), nrng, 14))[..., None]
        over(rim, col["trim"])
        m, hh = np.maximum(m, rim), rim * 0.8
        keep = np.maximum(rim, g if name in ("Void", "Storm") else 0 * g)
    elif c["extra"] == "pauldrons":  # gold plates with engraved rings and a row of rivets
        rings = ((np.abs(b - 0.35) < 0.03) | (np.abs(b - 0.75) < 0.03)).astype(np.float32)
        base = base * (1 + 0.1 * (1 - b))[..., None]
        over(rings, col["engrave"])
        riv = stamp(lambda d: [d.ellipse(((i + 0.5) / 24 * TEX * SS - 3 * SS, 0.9 * h * SS - 3 * SS,
                                          (i + 0.5) / 24 * TEX * SS + 3 * SS, 0.9 * h * SS + 3 * SS), fill=255)
                               for i in range(24)])
        over(riv, col["trim"])
        m = np.full((h, TEX), 1.0, np.float32)
        keep = np.maximum(rings, riv)
        hh = 0.6 - rings * 0.4 + riv * 0.4
    elif name == "Wildwood":  # moss: green clumps
        clumps = noise((h, TEX), nrng, 3) * 0.5 + noise((h, TEX), nrng, 10) * 0.5
        base = base * (0.85 + 0.25 * clumps)[..., None]
        hh = 0.5 + 0.5 * clumps
    else:  # fur: streaks along b, darker underneath
        streak = noise((h, TEX), nrng, 3) * 0.5 + noise((h, TEX), nrng, 9) * 0.5
        shade = 1 - 0.18 * np.sin(np.pi * b) ** 2
        base = base * ((0.9 + 0.1 * streak) * shade)[..., None]
        base = base * 0.88 + rgb((186, 214, 240)) * 0.12 * (streak < -0.2)[..., None]
        hh = 0.5 + 0.5 * streak
    color[r0:r1] = base
    glow[r0:r1] = g
    metal[r0:r1] = m
    height[r0:r1] = hh
    global EXTRA_KEEP
    EXTRA_KEEP = keep
    if c.get("feathers"):  # four cells of feather, crimson to gold, a shaft down each, the tips glowing
        paint_feathers(c, color, glow, metal, height)
    if c.get("leaves"):  # four cells of leaf: green, light green, olive, autumn; a pale vein down each
        l0, l1 = band_rows(specs.LEAVES)
        lh = l1 - l0
        bb, aa = np.mgrid[0:lh, 0:TEX].astype(np.float32)
        bb, aa = (bb + 0.5) / lh, (aa + 0.5) / TEX
        cells = [col["leaf"], col["leaf_light"], (110, 120, 40), col["autumn"]]
        leaf = np.zeros((lh, TEX, 3), np.float32)
        for k, cc in enumerate(cells):
            sel = (aa >= k / 4) & (aa < (k + 1) / 4)
            local = (aa - (k + 0.5) / 4) * 4  # -0.5..0.5 across the cell
            shade = 1 - 0.25 * np.abs(bb - 0.5) * 2 + 0.06 * noise((lh, TEX), nrng, 6)
            vein = np.exp(-((bb - 0.5) / 0.05) ** 2) * (np.abs(local) < 0.45)
            leaf = np.where(sel[..., None], rgb(cc) * shade[..., None] * (1 + 0.5 * vein[..., None]), leaf)
        color[l0:l1] = leaf
        height[l0:l1] = 0.4


def warp(cv, layer):
    """The canvas layer (H x W or H x W x 3) sampled into the OUTER band (u across, d down)."""
    r0, r1 = band_rows(specs.OUTER)
    h = r1 - r0
    c = cv.c
    rows = (np.arange(h, dtype=np.float32) + 0.5) / h
    d = rows * (c["L"] + TOP) - TOP
    wid = np.array([specs.width(c, v) for v in d], np.float32)
    u = (np.arange(TEX, dtype=np.float32) + 0.5) / TEX
    X = (u[None, :] - 0.5) * wid[:, None]
    px = (X + cv.W / 2) * PPU - 0.5
    py = np.broadcast_to(((d + TOP) * PPU - 0.5)[:, None], px.shape)
    x0 = np.clip(np.floor(px).astype(int), 0, cv.w - 2)
    y0 = np.clip(np.floor(py).astype(int), 0, cv.h - 2)
    fx = np.clip(px - x0, 0, 1)
    fy = np.clip(py - y0, 0, 1)
    if layer.ndim == 3:
        fx, fy = fx[..., None], fy[..., None]
    top = layer[y0, x0] * (1 - fx) + layer[y0, x0 + 1] * fx
    bot = layer[y0 + 1, x0] * (1 - fx) + layer[y0 + 1, x0 + 1] * fx
    return top * (1 - fy) + bot * fy


def normal_map(height, strength=2.2):
    h = Image.fromarray((np.clip(height, 0, 1) * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(1.2))
    h = np.asarray(h, np.float32) / 255
    dx = np.zeros_like(h)
    dy = np.zeros_like(h)
    dx[:, 1:-1] = (h[:, 2:] - h[:, :-2]) / 2
    dy[1:-1, :] = (h[2:, :] - h[:-2, :]) / 2
    # rows run down the image, against the UV's V: the green channel (+V, OpenGL) is +dh/drow
    n = np.dstack([-dx * strength * 10, dy * strength * 10, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def save(arr, path, mode):
    Image.fromarray(np.clip(arr * 255 if arr.dtype != np.uint8 else arr, 0, 255).astype(np.uint8), mode).save(path)


EXTRA_KEEP = None


def hsv_of(rgb_img):
    """Hue (degrees), saturation, value (0..1) of an H x W x 3 float image."""
    r, g, b = rgb_img[..., 0], rgb_img[..., 1], rgb_img[..., 2]
    mx = np.max(rgb_img, axis=2)
    mn = np.min(rgb_img, axis=2)
    d = mx - mn + 1e-6
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    s_ = np.where(mx > 1e-6, d / (mx + 1e-6), 0)
    return h, np.clip(s_, 0, 1), mx


def band(mask, lo, hi):
    return np.clip((mask - lo) / (hi - lo), 0, 1)


def hue_in(h, a, b):
    return ((h >= a) & (h <= b)) if a <= b else ((h >= a) | (h <= b))


def spread(mask, px):
    """A mask grown by px pixels and softened: room for a generated picture to have moved a feature a little."""
    img = Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8), "L")
    img = img.filter(ImageFilter.MaxFilter(px * 2 + 1)).filter(ImageFilter.GaussianBlur(px / 2))
    return np.asarray(img, np.float32) / 255


# Where a generated cloth glows by its own colours (hue in degrees, saturation, value), besides the painted design's
# glowing features, which keep glowing where the generated picture is bright on them.
GLOW_RULES = {
    "Ember": lambda h, s, v, d: hue_in(h, 15, 62) * band(s, 0.25, 0.5) * band(v, 0.82, 0.95),
    "Frost": lambda h, s, v, d: (s < 0.22) * band(v, 0.9, 0.98) * (d > 1.2),
    "Wildwood": lambda h, s, v, d: np.maximum(hue_in(h, 300, 350) * band(s, 0.3, 0.5) * band(v, 0.7, 0.85) * 0.6,
                                              hue_in(h, 40, 70) * band(s, 0.45, 0.7) * band(v, 0.85, 0.97)),
    "Astral": lambda h, s, v, d: np.maximum(hue_in(h, 30, 62) * band(s, 0.3, 0.5) * band(v, 0.75, 0.92) * 0.8,
                                            (s < 0.25) * band(v, 0.85, 0.97)),
    "Storm": lambda h, s, v, d: (s < 0.4) * band(v, 0.8, 0.95),
    "Tide": lambda h, s, v, d: (s < 0.22) * band(v, 0.86, 0.97) * 0.6,
    "Holo": lambda h, s, v, d: np.maximum(0.25, (s < 0.2) * band(v, 0.9, 0.98)),
    "Void": lambda h, s, v, d: hue_in(h, 255, 330) * band(s, 0.25, 0.5) * band(v, 0.5, 0.85),
    "Chrono": lambda h, s, v, d: np.maximum(hue_in(h, 165, 205) * band(s, 0.35, 0.6) * band(v, 0.55, 0.8),
                                            (s < 0.25) * band(v, 0.85, 0.95) * 0.3),
}
GLOW_RULES.update({
    # the lower blossoms and petals: bright pinks and whites, more towards the hem
    "Sakura": lambda h, s, v, d: hue_in(h, 300, 359) * band(s, 0.15, 0.45) * band(v, 0.8, 0.96) * np.clip((d - 1.0) / 2.2, 0, 1),
    # the feathers burn brighter towards their tips: warm bright colours, from mid-back down
    "Phoenix": lambda h, s, v, d: hue_in(h, 8, 58) * band(s, 0.35, 0.65) * band(v, 0.7, 0.95) * np.clip((d - 1.4) / 2.0, 0, 1),
    # the curtains of light: bright saturated teals, greens, violets and pinks
    "Aurora": lambda h, s, v, d: np.maximum(hue_in(h, 120, 200), hue_in(h, 260, 340)) * band(s, 0.35, 0.6) * band(v, 0.55, 0.85),
    # bioluminescence: bright cyans and violets, more towards the tentacles' tips
    "Abyss": lambda h, s, v, d: np.maximum(hue_in(h, 165, 200), hue_in(h, 245, 285)) * band(s, 0.35, 0.6) * band(v, 0.55, 0.85)
                                * (0.55 + 0.45 * np.clip((d - 1.0) / 2.4, 0, 1)),
    # molten seams: hot oranges and yellows, only in the lower half
    "Dragon": lambda h, s, v, d: hue_in(h, 12, 55) * band(s, 0.45, 0.75) * band(v, 0.7, 0.95) * np.clip((d - 1.6) / 1.4, 0, 1),
    # the geode's heart and the crystals: bright violets and pinks
    "Geode": lambda h, s, v, d: hue_in(h, 265, 330) * band(s, 0.25, 0.55) * band(v, 0.6, 0.9),
    # spectral light: pale cyans, brighter as the cloth fades towards the hem
    "Phantom": lambda h, s, v, d: hue_in(h, 160, 200) * band(s, 0.2, 0.45) * band(v, 0.65, 0.9) * (0.4 + 0.6 * np.clip((d - 1.2) / 2.0, 0, 1)),
    # the corona: bright golds and whites
    "Eclipse": lambda h, s, v, d: np.maximum(hue_in(h, 28, 60) * band(s, 0.25, 0.6) * band(v, 0.78, 0.95), (s < 0.25) * band(v, 0.88, 0.98)),
    # the galaxy's core and arms, and the brightest nebula
    "Nebula": lambda h, s, v, d: np.maximum((s < 0.3) * band(v, 0.8, 0.95), band(s, 0.4, 0.7) * band(v, 0.7, 0.92) * 0.6),
    # the arcane circle's gold light and the gems
    "Archmage": lambda h, s, v, d: np.maximum(hue_in(h, 38, 60) * band(s, 0.25, 0.55) * band(v, 0.85, 0.97) * 0.8,
                                              hue_in(h, 170, 200) * band(s, 0.35, 0.6) * band(v, 0.7, 0.9)),
})
GOLD_CAPES = {"Ember", "Astral", "Chrono", "Wanderer", "Sakura", "Phoenix", "Dragon", "Eclipse", "Archmage"}  # gold or bronze thread; the others' metal is silver or none


def compose(name, cv, gen_path):
    """The canvas's colour, glow, metal and relief from a generated picture (gen_art.py), the painted design's exact
    trims kept at the mesh's edges."""
    c = cv.c
    G = np.asarray(Image.open(gen_path).convert("RGB").resize((cv.w, cv.h), Image.LANCZOS), np.float32) / 255
    h, s_, v = hsv_of(G)
    edge_trim = ((cv.edge < 0.16) | (cv.to_top < 0.09)) & (cv.metal > 0.3)  # the painted border, where the mesh ends
    trim = spread(edge_trim.astype(np.float32), 1)
    color = G * (1 - trim[..., None]) + cv.color * trim[..., None]
    rule = GLOW_RULES.get(name)
    glow = spread(cv.glow, 6) * band(v, 0.35, 0.8) * (0 if name == "Wanderer" else 1)
    if rule:
        glow = np.maximum(glow, rule(h, s_, v, cv.D) * cv.inside)
    glow = np.maximum(glow * (1 - trim), cv.glow * trim)
    if name in GOLD_CAPES:
        gold = hue_in(h, 28, 58) * band(s_, 0.3, 0.55) * band(v, 0.5, 0.75)
    else:
        gold = (s_ < 0.2) * band(v, 0.7, 0.9) * spread(cv.metal, 6)
    metal = np.maximum(np.maximum(gold * 0.9, cv.metal * trim), c.get("metal", 0) * cv.inside)
    if name == "Wanderer":
        metal = cv.metal * trim
    lum = G @ np.array([0.3, 0.59, 0.11], np.float32)
    blur = np.asarray(Image.fromarray((lum * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5)), np.float32) / 255
    relief = np.clip(0.5 + 2.2 * (lum - blur), 0, 1)  # embroidery and weave from the picture's own detail
    height = np.maximum(relief * 0.8, cv.height * trim)
    cv.color, cv.glow, cv.metal, cv.height = color, np.clip(glow, 0, 1), np.clip(metal, 0, 1), height


def fit_patch(img, studs, out_w, out_h):
    """A crop of img in the proportions of a piece `studs` (across, along) big, resized to fill out_w x out_h: the band
    is stretched back to those proportions on the mesh, so the material keeps its look."""
    W, H = img.size
    want = studs[0] / studs[1]
    if W / H > want:
        cw, ch = int(H * want), H
    else:
        cw, ch = W, int(W / want)
    x0, y0 = (W - cw) // 2, (H - ch) // 2
    return np.asarray(img.crop((x0, y0, x0 + cw, y0 + ch)).resize((out_w, out_h), Image.LANCZOS), np.float32) / 255


def layout(name):
    """build/<Cape>/layout.png: the painted design flat in studs, the outside grey, for gen_art.py's reference."""
    c = CAPES[name]
    out = HERE / "build" / name
    out.mkdir(parents=True, exist_ok=True)
    cv = Canvas(c)
    PAINTERS[name](cv, random.Random(hash(name) % 1000 + 17))
    img = cv.color * (0.85 + 0.3 * cv.glow[..., None])
    img = np.where(cv.inside[..., None], img, 0.5)
    save(np.clip(img, 0, 1), out / "layout.png", "RGB")
    print(name, "layout", out / "layout.png")


def paint(name):
    c = CAPES[name]
    out = HERE / "build" / name
    out.mkdir(parents=True, exist_ok=True)
    rng = random.Random(hash(name) % 1000 + 17)
    cv = Canvas(c)
    PAINTERS[name](cv, rng)
    picks = HERE / "build" / "picks.json"
    take = __import__("json").loads(picks.read_text(encoding="utf-8")).get(name, 1) if picks.exists() else 1
    gen = out / f"gen_main_{take}.png"
    if gen.exists() and "--procedural" not in sys.argv:
        compose(name, cv, gen)

    color = np.zeros((TEX, TEX, 3), np.float32)
    glow = np.zeros((TEX, TEX), np.float32)
    metal = np.zeros((TEX, TEX), np.float32)
    height = np.zeros((TEX, TEX), np.float32)
    r0, r1 = band_rows(specs.OUTER)
    color[r0:r1] = warp(cv, cv.color)
    glow[r0:r1] = warp(cv, cv.glow)
    metal[r0:r1] = warp(cv, cv.metal)
    height[r0:r1] = warp(cv, cv.height)
    # fine weave over the cloth: a soft twill in the height only
    yy, xx = np.mgrid[0:TEX, 0:TEX].astype(np.float32)
    weave = 0.08 * (np.sin((xx + yy) * 2 * math.pi / 9) * 0.5 + 0.5)
    height = np.maximum(height, weave * (metal < 0.5))
    # the lining, with a faint sheen; the trim strip; the extra piece
    lr0, lr1 = band_rows(specs.LINING)
    lining = rgb(c["colors"]["lining"]) * (1 + 0.05 * noise((lr1 - lr0, TEX), np.random.default_rng(2), 40))[..., None]
    swatch = out / "gen_swatch.png"
    use_swatch = swatch.exists() and "--procedural" not in sys.argv
    if use_swatch:  # the generated sheet: its left half the lining, its right half the extra piece's material
        sw = Image.open(swatch).convert("RGB")
        W, H = sw.size
        lining = fit_patch(sw.crop((int(W * 0.04), int(H * 0.06), int(W * 0.46), int(H * 0.94))), (c["BW"], c["L"]), TEX, lr1 - lr0)
    color[lr0:lr1] = lining
    tr0, tr1 = band_rows(specs.TRIM)
    color[tr0:tr1] = rgb(c["colors"]["trim"])
    metal[tr0:tr1] = 1
    height[tr0:tr1] = 0.9
    paint_extra(name, c, color, glow, metal, height, rng)
    piece = c["extra"] or ("spines" if c.get("spines") else "shards" if c.get("shards") else None)
    if use_swatch and piece:
        er0, er1 = band_rows(specs.EXTRA)
        mat = fit_patch(sw.crop((int(W * 0.54), int(H * 0.06), int(W * 0.96), int(H * 0.94))),
                        specs.EXTRA_STUDS[piece], TEX, er1 - er0)
        keep = EXTRA_KEEP[..., None]
        color[er0:er1] = mat * (1 - keep) + color[er0:er1] * keep
        if piece == "pauldrons":
            metal[er0:er1] = 0.85
        elif piece in ("spines", "shards"):
            metal[er0:er1] = metal[er0:er1] * EXTRA_KEEP
        elif name != "Holo":
            metal[er0:er1] = metal[er0:er1] * EXTRA_KEEP
    # what lies outside every band (the gaps between them) repeats the lining, so filtering never bleeds a seam
    for gap in ((r1, lr0), (lr1, tr0), (tr1, band_rows(specs.EXTRA)[0]), (band_rows(specs.EXTRA)[1], band_rows(specs.LEAVES)[0])):
        color[gap[0]:gap[1]] = rgb(c["colors"]["lining"])

    roughness = np.clip(specs.ROUGH.get(name, 0.86) - 0.45 * metal, 0.08, 1)
    if c.get("fade"):  # the cloth fades out towards the hem: the colour map's alpha (its own upload, studio/build_capes)
        f0, f1 = c["fade"]
        alpha = np.ones((TEX, TEX), np.float32)
        r0, r1 = band_rows(specs.OUTER)
        rows = (np.arange(r1 - r0, dtype=np.float32) + 0.5) / (r1 - r0)
        dd = rows * (c["L"] + TOP) - TOP  # studs down the back at each row of the outside band
        t = np.clip((dd / c["L"] - f0) / max(1e-6, f1 - f0), 0, 1)
        alpha[r0:r1] = (1 - t * t * (3 - 2 * t) * 0.92)[:, None]
        lr0, lr1 = band_rows(specs.LINING)
        lrows = (np.arange(lr1 - lr0, dtype=np.float32) + 0.5) / (lr1 - lr0)
        t2 = np.clip((lrows - f0) / max(1e-6, f1 - f0), 0, 1)
        alpha[lr0:lr1] = (1 - t2 * t2 * (3 - 2 * t2) * 0.92)[:, None]
        rgba = np.dstack([np.clip(color, 0, 1), alpha])
        Image.fromarray((rgba * 255).astype(np.uint8), "RGBA").save(out / "color_alpha.png")
    save(color, out / "color.png", "RGB")
    save(np.clip(glow, 0, 1), out / "emissive.png", "L")
    save(metal, out / "metalness.png", "L")
    save(roughness, out / "roughness.png", "L")
    save(normal_map(height), out / "normal.png", "RGB")
    # a quick look: the colour with the glowing parts lit
    look = color * (0.55 + 0.45 * glow[..., None]) + glow[..., None] * 0.25
    save(np.clip(look, 0, 1), out / "glow_preview.png", "RGB")
    print(name, "painted", out)


if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(CAPES)
    for name in names:
        if "--layout" in sys.argv:
            layout(name)
        else:
            paint(name)
