"""Generate 10 distinct element magic-circle ground ornaments + 1 subtle counter-rotating orbital ring.

Inspired by classic ornate RPG/anime summoning & alchemical magic circles: each of Spellsmith's
10 elements gets a unique, instantly recognizable geometric + runic silhouette (not just a recolor!).
Outputs crisp 1024x1024 white-on-transparent RGBA PNGs (2x supersampled with subtle glowing edge)
to assets/vfx/out/circle_<Element>.png plus a tinted 2x5 review contact sheet.
"""
import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "assets" / "vfx" / "out"
OUT.mkdir(parents=True, exist_ok=True)

N = 2048  # 2x supersample canvas -> downsampled to 1024x1024
FINAL = 1024
C = N / 2.0
R = N * 0.465  # outer radius with clean breathing margin so nothing clips


def pt(r, deg):
    a = math.radians(deg)
    return (C + r * math.cos(a), C + r * math.sin(a))


def circle(d, r, w, fill=255, cx=C, cy=C):
    d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=fill, width=int(round(w)))


def filled_circle(d, r, fill=255, cx=C, cy=C):
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=fill)


def poly(d, pts, w, fill=255, closed=True):
    pts = list(pts)
    if closed and len(pts) >= 2:
        pts = pts + [pts[0]]
    w_i = int(round(w))
    for i in range(len(pts) - 1):
        d.line((pts[i], pts[i + 1]), fill=fill, width=w_i)
        # crisp miter cap dot at vertices
        r_cap = w * 0.46
        x, y = pts[i]
        d.ellipse((x - r_cap, y - r_cap, x + r_cap, y + r_cap), fill=fill)


def star_poly(d, n_pts, step, r, rot_deg, w, fill=255):
    # Draws {n_pts / step} regular star polygon (handles multi-component stars like {6/2}, {8/2}, {12/4})
    g = math.gcd(n_pts, step)
    for start in range(g):
        pts = []
        idx = start
        for _ in range(n_pts // g):
            pts.append(pt(r, rot_deg + idx * 360.0 / n_pts))
            idx = (idx + step) % n_pts
        poly(d, pts, w, fill=fill, closed=True)


def dashed_ring(d, r, count, arc_frac, w, rot_deg=0.0, fill=255):
    step = 360.0 / count
    span = step * arc_frac
    bbox = (C - r, C - r, C + r, C + r)
    for i in range(count):
        a0 = rot_deg + i * step
        d.arc(bbox, a0, a0 + span, fill=fill, width=int(round(w)))


def draw_rune_glyph(d, cx, cy, size, deg, seed, w):
    """Draw a sharp angular mystical rune glyph oriented tangentially at angle `deg`."""
    a = math.radians(deg + 90)
    ca, sa = math.cos(a), math.sin(a)

    def xform(lx, ly):
        return (cx + lx * ca - ly * sa, cy + lx * sa + ly * ca)

    # 12 distinct crisp geometric rune strokes in normalized [-1, 1] space
    GLYPHS = [
        [((0, -1), (0, 1)), ((0, -0.8), (0.65, -0.2)), ((0, 0), (0.65, 0.55))],
        [((0, -1), (0, 1)), ((-0.65, -0.35), (0.65, 0.35)), ((-0.5, 0.8), (0.5, 0.8))],
        [((-0.55, -1), (-0.55, 1)), ((0.55, -1), (0.55, 1)), ((-0.55, -0.3), (0.55, 0.45))],
        [((0, -1), (0.65, 0)), ((0.65, 0), (0, 1)), ((0, 1), (-0.65, 0)), ((-0.65, 0), (0, -1)), ((0, -0.45), (0, 0.45))],
        [((-0.6, -0.9), (0, 0.9)), ((0.6, -0.9), (0, 0.9)), ((-0.6, 0.1), (0.6, 0.1))],
        [((0, -1), (0, 1)), ((-0.6, -0.9), (0, -0.25)), ((0.6, -0.9), (0, -0.25)), ((-0.5, 0.45), (0.5, 0.45))],
        [((-0.65, -0.8), (0.65, -0.8)), ((0, -0.8), (0, 1)), ((-0.55, 0.2), (0.55, -0.35))],
        [((-0.6, 0.9), (0, -0.95)), ((0, -0.95), (0.6, 0.9)), ((-0.38, 0.25), (0.6, -0.15))],
        [((-0.6, -0.9), (0.6, 0.9)), ((0.6, -0.9), (-0.6, 0.9)), ((0, -1), (0, 1))],
        [((-0.55, -1), (-0.55, 1)), ((-0.55, -0.9), (0.55, -0.2)), ((0.55, -0.2), (-0.55, 0.45)), ((0, 0.15), (0.6, 0.95))],
        [((0, -1), (0, 1)), ((-0.6, -0.5), (0, -1)), ((0.6, -0.5), (0, -1)), ((-0.5, 0.35), (0, 1)), ((0.5, 0.35), (0, 1))],
        [((-0.65, -0.6), (0.65, -0.6)), ((0.65, -0.6), (-0.65, 0.6)), ((-0.65, 0.6), (0.65, 0.6))],
    ]
    strokes = GLYPHS[seed % len(GLYPHS)]
    for p0, p1 in strokes:
        q0 = xform(p0[0] * size, p0[1] * size)
        q1 = xform(p1[0] * size, p1[1] * size)
        d.line((q0, q1), fill=255, width=int(round(w)))


def rune_band(d, r_mid, count, glyph_size, w, rot_deg=0.0, offset_seed=0):
    for i in range(count):
        deg = rot_deg + i * 360.0 / count
        x, y = pt(r_mid, deg)
        draw_rune_glyph(d, x, y, glyph_size, deg, i + offset_seed, w)


def finalize(mask_img, name):
    """Turn high-res grayscale line art into crisp white RGBA with subtle radiant glow."""
    # Slight 2px bolding at 2048px so fine runes & stars stay razor-legible even over bright sunlit grass
    bold = mask_img.filter(ImageFilter.MaxFilter(5))
    glow = bold.filter(ImageFilter.GaussianBlur(16))
    a_core = np.asarray(bold, dtype=np.float32) / 255.0
    a_glow = np.asarray(glow, dtype=np.float32) / 255.0
    alpha = np.clip(a_core * 1.0 + a_glow * 0.55, 0.0, 1.0)
    # Clip cleanly outside circular disc
    yy, xx = np.mgrid[0:N, 0:N]
    alpha[np.hypot(xx - C, yy - C) > N * 0.495] = 0.0

    rgba = np.zeros((N, N, 4), dtype=np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = (alpha * 255).astype(np.uint8)
    img = Image.fromarray(rgba, "RGBA").resize((FINAL, FINAL), Image.LANCZOS)
    path = OUT / f"{name}.png"
    img.save(path)
    return img


# ------------------------------------------------------------------ 1. FIRE: Solar Flame Crown & Blazing Sun Seal
def build_fire():
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    # Outer solar flame spikes (16 sharp triangular flame tips)
    r_base = R * 0.84
    r_tip = R * 0.99
    for i in range(16):
        a0 = i * 22.5 - 9.0
        a1 = i * 22.5
        a2 = i * 22.5 + 9.0
        poly(d, [pt(r_base, a0), pt(r_tip, a1), pt(r_base, a2)], 13)
        # small inner flame pip inside each major spike
        x, y = pt(R * 0.895, a1)
        filled_circle(d, 10, 255, x, y)
    circle(d, R * 0.84, 16)
    circle(d, R * 0.78, 10)
    # 8-pointed interlocking solar star (two rotated squares)
    star_poly(d, 8, 3, R * 0.78, 22.5, 13)
    star_poly(d, 8, 2, R * 0.62, 0.0, 12)
    circle(d, R * 0.44, 14)
    # Wavy blazing sun rays inside the inner sanctuary (12 curved S-flames)
    for i in range(12):
        base_deg = i * 30.0
        pts = []
        for s in range(9):
            t = s / 8.0
            rr = R * (0.16 + 0.25 * t)
            wiggle = math.sin(t * math.pi * 1.6) * 8.5
            pts.append(pt(rr, base_deg + wiggle))
        poly(d, pts, 14 - 4 * 0.0, closed=False)
    # Blazing sun core
    circle(d, R * 0.16, 14)
    filled_circle(d, R * 0.095, 255)
    return finalize(im, "circle_Fire")


# ------------------------------------------------------------------ 2. FROST: Hexagonal Crystalline Snowflake Astrolabe
def build_frost():
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    circle(d, R * 0.96, 15)
    circle(d, R * 0.86, 10)
    rune_band(d, R * 0.91, 24, 24, 8, offset_seed=2)
    # Outer crisp hexagon + rotated hexagon
    star_poly(d, 6, 1, R * 0.86, 0, 14)
    star_poly(d, 6, 1, R * 0.86, 30, 10)
    # Star of six interlocking frost facets (hexagram)
    star_poly(d, 6, 2, R * 0.76, 0, 15)
    # 6 major crystalline snowflake branches with double chevron barbs
    for i in range(6):
        deg = i * 60.0
        d.line((pt(R * 0.14, deg), pt(R * 0.85, deg)), fill=255, width=16)
        # Diamond crystal tip at end of branch
        poly(d, [pt(R * 0.86, deg), pt(R * 0.77, deg - 5), pt(R * 0.70, deg), pt(R * 0.77, deg + 5)], 11)
        # Two chevron frost barbs along each arm
        for frac, span in ((0.42, 0.16), (0.60, 0.18)):
            p_hub = pt(R * frac, deg)
            for sgn in (-1, 1):
                a_barb = math.radians(deg + sgn * 48)
                p_end = (p_hub[0] + R * span * math.cos(a_barb), p_hub[1] + R * span * math.sin(a_barb))
                d.line((p_hub, p_end), fill=255, width=12)
        # 6 minor icy diamond spokes between arms
        mdeg = deg + 30.0
        d.line((pt(R * 0.24, mdeg), pt(R * 0.56, mdeg)), fill=255, width=10)
        x, y = pt(R * 0.62, mdeg)
        circle(d, 22, 10, 255, x, y)
    # Center faceted hexagonal gem
    star_poly(d, 6, 1, R * 0.22, 30, 14)
    star_poly(d, 6, 1, R * 0.11, 0, 11)
    return finalize(im, "circle_Frost")


# ------------------------------------------------------------------ 3. LIGHTNING: Tempest Hex-Arc Circuit & Bolts
def build_lightning():
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    circle(d, R * 0.96, 16)
    circle(d, R * 0.82, 12)
    # 12 circular arc-node sockets joined by jagged crackling zigzag lightning arcs around the rim!
    nodes = [pt(R * 0.89, i * 30.0) for i in range(12)]
    for i in range(12):
        nx, ny = nodes[i]
        circle(d, 26, 11, 255, nx, ny)
        filled_circle(d, 10, 255, nx, ny)
        # Jagged lightning bolt between node i and node i+1
        a0 = i * 30.0 + 4.5
        a1 = (i + 1) * 30.0 - 4.5
        zpts = [
            pt(R * 0.89, a0),
            pt(R * 0.94, a0 + (a1 - a0) * 0.28),
            pt(R * 0.84, a0 + (a1 - a0) * 0.52),
            pt(R * 0.93, a0 + (a1 - a0) * 0.76),
            pt(R * 0.89, a1),
        ]
        poly(d, zpts, 9, closed=False)
    # Inner sharp triple-triangle storm prism (9-point star)
    star_poly(d, 9, 4, R * 0.80, -90, 14)
    # 3 radial jagged lightning bolts striking inward toward center
    for i in range(6):
        deg = i * 60.0 + 30.0
        bpts = [
            pt(R * 0.76, deg),
            pt(R * 0.58, deg + 4.5),
            pt(R * 0.45, deg - 5.5),
            pt(R * 0.30, deg + 3.0),
        ]
        poly(d, bpts, 11, closed=False)
    circle(d, R * 0.30, 14)
    # Bold central thunderbolt sigil
    bolt = [
        (C + 28, C - 175),
        (C - 75, C + 12),
        (C + 8, C + 12),
        (C - 34, C + 178),
        (C + 80, C - 18),
        (C - 6, C - 18),
    ]
    poly(d, bolt, 14, closed=True)
    return finalize(im, "circle_Lightning")


# ------------------------------------------------------------------ 4. EARTH: Octagonal Stone Monolith Mandala
def build_earth():
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    # Heavy architectural outer octagonal wall + inner circle
    star_poly(d, 8, 1, R * 0.97, 22.5, 22)
    star_poly(d, 8, 1, R * 0.86, 22.5, 14)
    circle(d, R * 0.78, 14)
    # 8 carved triangular keystone buttresses on the octagonal flats
    for i in range(8):
        deg = i * 45.0
        p0 = pt(R * 0.86, deg - 8)
        p1 = pt(R * 0.97, deg)
        p2 = pt(R * 0.86, deg + 8)
        poly(d, [p0, p1, p2], 12)
        # Carved square stone pillar marker at each corner
        cdeg = deg + 22.5
        cx, cy = pt(R * 0.78, cdeg)
        sq = [
            (cx + 28 * math.cos(math.radians(cdeg + k * 90 + 45)), cy + 28 * math.sin(math.radians(cdeg + k * 90 + 45)))
            for k in range(4)
        ]
        poly(d, sq, 11)
    # Nested stone vault squares (architectural diamond + upright square)
    star_poly(d, 4, 1, R * 0.75, 0, 18)
    star_poly(d, 4, 1, R * 0.75, 45, 18)
    star_poly(d, 4, 1, R * 0.50, 0, 14)
    star_poly(d, 4, 1, R * 0.50, 45, 14)
    # Concentric tectonic center stone
    circle(d, R * 0.28, 16)
    circle(d, R * 0.16, 12)
    star_poly(d, 4, 1, R * 0.26, 45, 13)
    filled_circle(d, R * 0.07, 255)
    return finalize(im, "circle_Earth")


# ------------------------------------------------------------------ 5. WIND: Cyclone Compass & Sweeping Gale Spiral
def build_wind():
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    # Outer ring broken into 4 sweeping aerodynamic wind arcs with trailing chevrons
    dashed_ring(d, R * 0.95, 4, 0.74, 16, rot_deg=12)
    dashed_ring(d, R * 0.86, 4, 0.62, 10, rot_deg=35)
    # 4 sweeping logarithmic cyclone spiral arms curving inward!
    for arm in range(4):
        base = arm * 90.0
        pts = []
        for s in range(42):
            t = s / 41.0
            rr = R * (0.93 - 0.76 * t)
            ang = base + t * 155.0
            pts.append(pt(rr, ang))
        poly(d, pts, 15, closed=False)
        # Parallel delicate breeze streak
        pts2 = []
        for s in range(30):
            t = s / 29.0
            rr = R * (0.85 - 0.52 * t)
            ang = base + 24.0 + t * 115.0
            pts2.append(pt(rr, ang))
        poly(d, pts2, 9, closed=False)
    # Sharp 4-point compass rose wind vanes
    for i in range(4):
        deg = i * 90.0
        poly(d, [pt(R * 0.16, deg - 18), pt(R * 0.78, deg), pt(R * 0.16, deg + 18)], 12)
        # Wind-feather chevron on cardinal tip
        d.line((pt(R * 0.80, deg), pt(R * 0.92, deg)), fill=255, width=12)
    circle(d, R * 0.48, 10)
    circle(d, R * 0.22, 14)
    # Inner 3-arm cyclone vortex eye
    for i in range(3):
        base = i * 120.0
        pts = [pt(R * (0.04 + 0.16 * (s / 18.0)), base + s * 8.5) for s in range(19)]
        poly(d, pts, 11, closed=False)
    return finalize(im, "circle_Wind")


# ------------------------------------------------------------------ 6. WATER: Scalloped Wave Crest & Tidal Crescent Seal
def build_water():
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    circle(d, R * 0.96, 14)
    circle(d, R * 0.78, 14)
    # Outer scalloped tidal wave ring: 16 interlocking wave arches + pearl droplets!
    for i in range(16):
        deg = i * 22.5
        wx, wy = pt(R * 0.86, deg)
        # Wave crest arc
        r_arc = R * 0.115
        d.arc((wx - r_arc, wy - r_arc, wx + r_arc, wy + r_arc), deg - 115, deg + 115, fill=255, width=12)
        # Water pearl dot in trough
        px, py = pt(R * 0.88, deg + 11.25)
        filled_circle(d, 11, 255, px, py)
    # Interlocking 6-circle sacred Venn tide lattice inside!
    for i in range(6):
        deg = i * 60.0
        ox, oy = pt(R * 0.39, deg)
        circle(d, R * 0.37, 12, 255, ox, oy)
        # Teardrop / wave curl in each lobe
        tx, ty = pt(R * 0.62, deg)
        poly(d, [pt(R * 0.71, deg), pt(R * 0.60, deg - 7), pt(R * 0.54, deg), pt(R * 0.60, deg + 7)], 10)
    # Center tidal whirlpool + three water droplets
    circle(d, R * 0.26, 15)
    for i in range(3):
        deg = i * 120.0 - 90.0
        poly(d, [pt(R * 0.21, deg), pt(R * 0.11, deg - 24), pt(R * 0.05, deg), pt(R * 0.11, deg + 24)], 11)
    filled_circle(d, R * 0.055, 255)
    return finalize(im, "circle_Water")


# ------------------------------------------------------------------ 7. NATURE: Botanical Trefoil & Sacred Lotus Wreath
def build_nature():
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    circle(d, R * 0.96, 14)
    circle(d, R * 0.80, 13)
    # 12 botanical leaf-medallions alternating with sprouting vine curls around the wreath!
    for i in range(12):
        deg = i * 30.0
        # Leaf petal pointing tangentially around ring
        p_a = pt(R * 0.88, deg - 11)
        p_b = pt(R * 0.945, deg)
        p_c = pt(R * 0.88, deg + 11)
        p_d = pt(R * 0.815, deg)
        poly(d, [p_a, p_b, p_c, p_d], 10)
        d.line((p_a, p_c), fill=255, width=7)
        # Small seed node between leaves
        sx, sy = pt(R * 0.88, deg + 15)
        circle(d, 16, 8, 255, sx, sy)
    # 6-petal sacred botanical lotus rosette (pointed curved petals)
    for i in range(6):
        deg = i * 60.0
        left_arc = [pt(R * (0.20 + 0.56 * math.sin(t * math.pi / 2)), deg - 22 * math.sin(t * math.pi)) for t in np.linspace(0, 1, 18)]
        right_arc = [pt(R * (0.20 + 0.56 * math.sin(t * math.pi / 2)), deg + 22 * math.sin(t * math.pi)) for t in np.linspace(0, 1, 18)]
        poly(d, left_arc, 14, closed=False)
        poly(d, right_arc, 14, closed=False)
        # Central leaf vein inside each lotus petal
        d.line((pt(R * 0.24, deg), pt(R * 0.68, deg)), fill=255, width=8)
    # Gentle interlaced 6-pointed star behind the lotus
    star_poly(d, 6, 2, R * 0.78, 30, 11)
    # Central trefoil sprout
    circle(d, R * 0.22, 13)
    for i in range(3):
        deg = i * 120.0 - 90.0
        lx, ly = pt(R * 0.11, deg)
        circle(d, R * 0.085, 10, 255, lx, ly)
    return finalize(im, "circle_Nature")


# ------------------------------------------------------------------ 8. LIGHT: Celestial Sunburst & Astral Clockwork
def build_light():
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    circle(d, R * 0.96, 16)
    circle(d, R * 0.84, 11)
    # 12 celestial clock-dial hour ticks & tiny diamond stars around outer band
    for i in range(12):
        deg = i * 30.0
        d.line((pt(R * 0.84, deg), pt(R * 0.96, deg)), fill=255, width=13)
        # Small 4-point star at each half-hour
        hdeg = deg + 15.0
        poly(d, [pt(R * 0.94, hdeg), pt(R * 0.90, hdeg + 2.2), pt(R * 0.86, hdeg), pt(R * 0.90, hdeg - 2.2)], 8)
    # Grand 12-pointed celestial starburst
    star_poly(d, 12, 5, R * 0.83, 0, 12)
    # Radiant 4-point North Star needle cross extending prominently
    for i in range(4):
        deg = i * 90.0
        poly(d, [pt(R * 0.83, deg), pt(R * 0.22, deg + 15), pt(R * 0.14, deg), pt(R * 0.22, deg - 15)], 14)
    # Inner golden halo + crescent moon & sun emblem
    circle(d, R * 0.36, 15)
    circle(d, R * 0.28, 9)
    # Crescent moon inside central sun disc
    filled_circle(d, R * 0.15, 255, C - R * 0.02, C)
    filled_circle(d, R * 0.125, 0, C + R * 0.055, C - R * 0.025)
    # Tiny bright star nestled inside the crescent!
    sx, sy = C + R * 0.08, C - R * 0.01
    poly(d, [(sx, sy - 38), (sx + 13, sy - 13), (sx + 38, sy), (sx + 13, sy + 13), (sx, sy + 38), (sx - 13, sy + 13), (sx - 38, sy), (sx - 13, sy - 13)], 9)
    return finalize(im, "circle_Light")


# ------------------------------------------------------------------ 9. SHADOW: Abyssal Eclipse & All-Seeing Eye Seal
def build_shadow():
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    circle(d, R * 0.96, 17)
    circle(d, R * 0.86, 10)
    # 6 sharp dark inward-pointing fangs + 6 outer void-triangle sigils (echoing Ref Image 3 middle-left & top-right!)
    for i in range(6):
        deg = i * 60.0
        # Outer void-fang pointing outward
        poly(d, [pt(R * 0.86, deg - 10), pt(R * 0.99, deg), pt(R * 0.86, deg + 10)], 12)
        # Inner spearhead piercing toward the eye
        mdeg = deg + 30.0
        poly(d, [pt(R * 0.85, mdeg - 7), pt(R * 0.60, mdeg), pt(R * 0.85, mdeg + 7)], 12)
        px, py = pt(R * 0.77, mdeg)
        filled_circle(d, 11, 255, px, py)
    # Nested rotated diamond/square prism enclosing the Eye
    star_poly(d, 4, 1, R * 0.85, 0, 14)
    star_poly(d, 4, 1, R * 0.85, 45, 14)
    star_poly(d, 8, 1, R * 0.62, 22.5, 12)
    circle(d, R * 0.48, 14)
    # Dramatic Abyssal All-Seeing Eye right in the center!
    upper_lid = [(C + x, C - math.cos(x / (R * 0.36) * math.pi / 2) * R * 0.21) for x in np.linspace(-R * 0.36, R * 0.36, 36)]
    lower_lid = [(C + x, C + math.cos(x / (R * 0.36) * math.pi / 2) * R * 0.21) for x in np.linspace(-R * 0.36, R * 0.36, 36)]
    poly(d, upper_lid, 17, closed=False)
    poly(d, lower_lid, 17, closed=False)
    # Iris ring + vertical cat-slit pupil
    circle(d, R * 0.165, 13)
    slit = [(C, C - R * 0.145), (C + R * 0.042, C), (C, C + R * 0.145), (C - R * 0.042, C)]
    d.polygon(slit, fill=255)
    # Void lashes radiating above & below the eye
    for deg in (-115, -90, -65, 65, 90, 115):
        d.line((pt(R * 0.26, deg), pt(R * 0.43, deg)), fill=255, width=10)
    return finalize(im, "circle_Shadow")


# ------------------------------------------------------------------ 10. ARCANE: Grand Alchemical Orbital & Rune Sigil
def build_arcane():
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    circle(d, R * 0.96, 16)
    circle(d, R * 0.82, 13)
    # Full mystical rune band around the outer perimeter
    rune_band(d, R * 0.89, 28, 25, 8, offset_seed=5)
    # Grand interlocking pentagram + counter-pentagram (10-point mystic star)
    star_poly(d, 5, 2, R * 0.81, -90, 14)
    star_poly(d, 5, 2, R * 0.81, 90, 9)
    circle(d, R * 0.56, 11)
    # 3 orbiting alchemical planetary sub-circles connected by tangent chords (like Ref Image 3 top-left right!)
    orb_pts = []
    for i in range(3):
        deg = i * 120.0 - 90.0
        ox, oy = pt(R * 0.54, deg)
        orb_pts.append((ox, oy))
        circle(d, R * 0.14, 13, 255, ox, oy)
        circle(d, R * 0.09, 8, 255, ox, oy)
        filled_circle(d, R * 0.032, 255, ox, oy)
    poly(d, orb_pts, 11, closed=True)
    # Delicate central mystical diamond + arcane gear ticks
    circle(d, R * 0.24, 13)
    dashed_ring(d, R * 0.29, 12, 0.45, 11)
    star_poly(d, 4, 1, R * 0.18, 0, 12)
    filled_circle(d, R * 0.055, 255)
    return finalize(im, "circle_Arcane")


# ------------------------------------------------------------------ SHARED COUNTER-ROTATING ORBITAL HALO
def build_orbit():
    """Delicate counter-rotating outer halo ring that frames any element circle cleanly without cluttering its core."""
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    dashed_ring(d, R * 0.985, 8, 0.58, 9, rot_deg=10)
    for i in range(8):
        deg = i * 45.0
        px, py = pt(R * 0.985, deg)
        filled_circle(d, 13, 255, px, py)
        # Small inward pointer tick
        d.line((pt(R * 0.93, deg), pt(R * 0.985, deg)), fill=255, width=9)
    return finalize(im, "circle_Orbit")


ELEMENT_COLORS = {
    "Fire": (255, 130, 40),
    "Frost": (110, 200, 255),
    "Lightning": (175, 100, 255),
    "Earth": (200, 140, 60),
    "Wind": (235, 255, 245),
    "Water": (60, 155, 240),
    "Nature": (80, 210, 80),
    "Light": (255, 215, 80),
    "Shadow": (135, 70, 210),
    "Arcane": (255, 100, 200),
}

BUILDERS = [
    ("Fire", build_fire),
    ("Frost", build_frost),
    ("Lightning", build_lightning),
    ("Earth", build_earth),
    ("Wind", build_wind),
    ("Water", build_water),
    ("Nature", build_nature),
    ("Light", build_light),
    ("Shadow", build_shadow),
    ("Arcane", build_arcane),
]


def main():
    imgs = {}
    for name, fn in BUILDERS:
        imgs[name] = fn()
        print(f"built {OUT / f'circle_{name}.png'}")
    build_orbit()
    print(f"built {OUT / 'circle_Orbit.png'}")

    # Render a 2x5 review contact sheet on dark slate background tinted in each element's live Spellsmith color
    cell = 360
    sheet = Image.new("RGB", (cell * 5, cell * 2 + 40), (14, 16, 22))
    draw = ImageDraw.Draw(sheet)
    for idx, (name, _) in enumerate(BUILDERS):
        col = idx % 5
        row = idx // 5
        tile = imgs[name].resize((cell - 28, cell - 28), Image.LANCZOS)
        rgb = ELEMENT_COLORS[name]
        tinted = Image.new("RGBA", tile.size, rgb + (255,))
        tinted.putalpha(tile.getchannel("A"))
        x0 = col * cell + 14
        y0 = row * cell + 28
        sheet.paste(tinted, (x0, y0), tinted)
        draw.text((col * cell + 16, row * cell + 6), name.upper(), fill=rgb)
    review_path = OUT / "element_circles_review.png"
    sheet.save(review_path)
    print(f"wrote review sheet: {review_path}")


if __name__ == "__main__":
    main()
