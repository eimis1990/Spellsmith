"""
WP_StarStaff geometry, shared by 02_blockout.py and 03_forms.py.

Every outline is traced on ref/concept_front.png (1024 x 1536) in pixels and converted with
the brief's scale: k = 1.50 m / 1445 px, x = (col - 512.5) * k, z = (1468 - row) * k.
Depth (Y) is not in the reference: every depth constant is marked # inferred.
The staff stands on its spike tip at the origin, Z up, front facing -Y.
"""
import bpy, bmesh, math
from mathutils import Vector, Matrix
from mathutils.geometry import tessellate_polygon

K = 1.50 / 1445.0          # metres per reference pixel (brief: SCALE)
AXIS_COL = 512.5           # reference column of the centre line
GROUND_ROW = 1468.0        # reference row of the spike tip (z = 0)


def X(col):
    return (col - AXIS_COL) * K


def Z(row):
    return (GROUND_ROW - row) * K


def P(col, row):
    return (X(col), Z(row))


def mirror_px(pts):
    """Mirror a list of (col, row) across the centre line."""
    return [(2 * AXIS_COL - c, r) for c, r in pts]


# OUTLINES

def area2(loop):
    return sum(loop[i][0] * loop[(i + 1) % len(loop)][1] - loop[(i + 1) % len(loop)][0] * loop[i][1]
               for i in range(len(loop)))


def ccw(loop):
    return loop if area2(loop) > 0 else list(reversed(loop))


def catmull(pts, widths, sub=6):
    """Catmull-Rom through pts (2D) with widths interpolated linearly per segment."""
    out, ow = [], []
    n = len(pts)
    for i in range(n - 1):
        p0 = pts[max(0, i - 1)]; p1 = pts[i]; p2 = pts[i + 1]; p3 = pts[min(n - 1, i + 2)]
        for s in range(sub):
            t = s / sub
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                                    + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in range(2)))
            ow.append(widths[i] + (widths[i + 1] - widths[i]) * t)
    out.append(tuple(pts[-1])); ow.append(widths[-1])
    return out, ow


def band(px_pts, px_widths, sub=4):
    """Closed outline (metres, XZ) of a band of varying width along a centreline traced in pixels.
    A width of 0 at an end gives a sharp point there."""
    pts = [P(c, r) for c, r in px_pts]
    ws = [w * K for w in px_widths]
    c, w = catmull(pts, ws, sub)
    left, right = [], []
    for i in range(len(c)):
        a = c[max(0, i - 1)]; b = c[min(len(c) - 1, i + 1)]
        tx, tz = b[0] - a[0], b[1] - a[1]
        L = math.hypot(tx, tz) or 1.0
        nx, nz = -tz / L, tx / L
        h = w[i] / 2
        if h < 1e-6:
            left.append(c[i]); right.append(None)
        else:
            left.append((c[i][0] + nx * h, c[i][1] + nz * h))
            right.append((c[i][0] - nx * h, c[i][1] - nz * h))
    loop = list(left) + [p for p in reversed(right) if p is not None]
    # drop consecutive duplicates
    clean = []
    for p in loop:
        if not clean or math.hypot(p[0] - clean[-1][0], p[1] - clean[-1][1]) > 1e-7:
            clean.append(p)
    return ccw(clean)


def poly(px_pts):
    return ccw([P(c, r) for c, r in px_pts])


def star_outline(cx_px, cy_px, tips, valleys, scale=1.0):
    """tips/valleys: list of (angle_deg_from_up_clockwise, radius_px). Returns metres loop."""
    pts = sorted(tips + valleys)
    loop = []
    for a, r in pts:
        t = math.radians(a)
        loop.append(P(cx_px + math.sin(t) * r * scale, cy_px - math.cos(t) * r * scale))
    return ccw(loop)


# BMESH BUILDERS (one bmesh per delivery object; parts are appended)

def add_plate(bm, loop, depth, yc=0.0):
    """Extrude a closed XZ outline symmetrically in Y. Caps are tessellated (concave outlines are fine)."""
    n = len(loop)
    f = [bm.verts.new((x, yc - depth / 2, z)) for x, z in loop]
    b = [bm.verts.new((x, yc + depth / 2, z)) for x, z in loop]
    tris = tessellate_polygon([[Vector((x, z, 0)) for x, z in loop]])
    for i, j, k in tris:
        bm.faces.new((f[i], f[j], f[k]))
        bm.faces.new((b[k], b[j], b[i]))
    for i in range(n):
        bm.faces.new((f[i], f[(i + 1) % n], b[(i + 1) % n], b[i]))


def rows_outline(rows):
    """Closed XZ outline from (row, left col, right col) samples: left edges down, right edges up."""
    left = [P(l, r) for r, l, rr in rows]
    right = [P(rr, r) for r, l, rr in reversed(rows)]
    loop = left + right
    clean = []
    for p in loop:
        if not clean or math.hypot(p[0] - clean[-1][0], p[1] - clean[-1][1]) > 1e-7:
            clean.append(p)
    return ccw(clean)


def add_ridged_rows(bm, rows, edge_half, ridge_half, mirror=False):
    """Band built row by row from (row, left col, right col): its edges at +-edge_half in Y and a
    ridge along the middle at +-ridge_half, so the front reads as two lit faces like the reference's
    gold. A row with left == right is a point (the tip)."""
    sx = -1.0 if mirror else 1.0
    secs = []
    for r, l, rr in rows:
        xl, xr, z = X(l) * sx, X(rr) * sx, Z(r)
        xm = (xl + xr) / 2
        if abs(xr - xl) < 1e-7:
            v = bm.verts.new((xl, 0, z))
            secs.append([v] * 6)
        else:
            secs.append([bm.verts.new((xl, -edge_half, z)), bm.verts.new((xm, -ridge_half, z)),
                         bm.verts.new((xr, -edge_half, z)), bm.verts.new((xr, edge_half, z)),
                         bm.verts.new((xm, ridge_half, z)), bm.verts.new((xl, edge_half, z))])
    for a, b in zip(secs, secs[1:]):
        for k in range(6):
            q = [a[k], a[(k + 1) % 6], b[(k + 1) % 6], b[k]]
            uq = []
            for v in q:
                if v not in uq:
                    uq.append(v)
            if len(uq) >= 3:
                bm.faces.new(uq)
    last = secs[-1]
    if len(set(last)) == 6:
        bm.faces.new(list(reversed(last)))


def add_faceted(bm, loop, edge_half, apex_half, centre, yc=0.0):
    """Gem or star plate: the outline at +-edge_half in Y, each face fanned to an apex at +-apex_half,
    which gives a ridge along every point (the reference's faceted gold and crystal look)."""
    n = len(loop)
    f = [bm.verts.new((x, yc - edge_half, z)) for x, z in loop]
    b = [bm.verts.new((x, yc + edge_half, z)) for x, z in loop]
    af = bm.verts.new((centre[0], yc - apex_half, centre[1]))
    ab = bm.verts.new((centre[0], yc + apex_half, centre[1]))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((f[i], f[j], af))
        bm.faces.new((b[j], b[i], ab))
        bm.faces.new((f[i], b[i], b[j], f[j]))


def add_lathe(bm, prof, steps, rot_deg=0.0, xc=0.0, yc=0.0, ysc=1.0):
    """Lathe (r, z) metres around a vertical axis at (xc, yc). r = 0 points close the ends.
    With steps 4/6/8 and the rotation chosen, a vertex faces the viewer (-Y), as the reference's
    crystals and collars show a centre ridge."""
    rings = []
    for r, z in prof:
        if r < 1e-9:
            rings.append([bm.verts.new((xc, yc, z))])
        else:
            ring = []
            for k in range(steps):
                t = math.radians(rot_deg) + 2 * math.pi * k / steps
                ring.append(bm.verts.new((xc + r * math.cos(t), yc + r * math.sin(t) * ysc, z)))
            rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        if len(a) == 1 and len(b) == 1:
            continue
        if len(a) == 1:
            for k in range(steps):
                bm.faces.new((a[0], b[k], b[(k + 1) % steps]))
        elif len(b) == 1:
            for k in range(steps):
                bm.faces.new((a[k], b[0], a[(k + 1) % steps]))
        else:
            for k in range(steps):
                bm.faces.new((a[k], a[(k + 1) % steps], b[(k + 1) % steps], b[k]))
    if len(rings[0]) > 1:
        bm.faces.new(list(reversed(rings[0])))
    if len(rings[-1]) > 1:
        bm.faces.new(rings[-1])


def add_octa(bm, c, hx, hy, hz_up, hz_dn):
    """Bipyramid gem with vertices at +-X, +-Y and a top and bottom point. c = (x, y, z) metres."""
    x, y, z = c
    v = [bm.verts.new((x + hx, y, z)), bm.verts.new((x, y + hy, z)), bm.verts.new((x - hx, y, z)),
         bm.verts.new((x, y - hy, z))]
    top = bm.verts.new((x, y, z + hz_up))
    bot = bm.verts.new((x, y, z - hz_dn))
    for k in range(4):
        bm.faces.new((v[k], v[(k + 1) % 4], top))
        bm.faces.new((v[(k + 1) % 4], v[k], bot))


def add_ring_band(bm, centre, R, a0, a1, wfn, thick, tilt_deg, steps=64):
    """Ribbon along a circle of radius R in the XY plane, from phi a0 to a1 (degrees; phi = -90
    faces the viewer, 180 is the left side), tilted about X so the front dips, then moved to
    centre (x, z). wfn(phi, u) gives its height; thick is its radial width, a number or a
    function (phi, u) like wfn, so a flat washer can taper to points."""
    rot = Matrix.Rotation(math.radians(tilt_deg), 3, "X")
    secs = []
    for i in range(steps + 1):
        u = i / steps
        ph = math.radians(a0 + (a1 - a0) * u)
        w = max(wfn(a0 + (a1 - a0) * u, u), 0.0006)
        t = thick(a0 + (a1 - a0) * u, u) if callable(thick) else thick
        thick_i = max(t, 0.0006)
        d = Vector((math.cos(ph), math.sin(ph), 0))
        pts = [d * (R - thick_i / 2) + Vector((0, 0, -w / 2)), d * (R + thick_i / 2) + Vector((0, 0, -w / 2)),
               d * (R + thick_i / 2) + Vector((0, 0, w / 2)), d * (R - thick_i / 2) + Vector((0, 0, w / 2))]
        secs.append([bm.verts.new(rot @ p + Vector((centre[0], 0, centre[1]))) for p in pts])
    for a, b in zip(secs, secs[1:]):
        for k in range(4):
            bm.faces.new((a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]))
    bm.faces.new(list(reversed(secs[0])))
    bm.faces.new(secs[-1])


def ring_point(centre, R, phi_deg, tilt_deg):
    rot = Matrix.Rotation(math.radians(tilt_deg), 3, "X")
    ph = math.radians(phi_deg)
    p = rot @ Vector((R * math.cos(ph), R * math.sin(ph), 0))
    return (p.x + centre[0], p.y, p.z + centre[1])


# REFERENCE MEASUREMENTS (pixels on ref/concept_front.png)

STAR_C = (512.5, 190)                                    # star centre (brightest core pixel row 188)
# radius by angle from up, clockwise; measured on the matte every 5 degrees, made left-right symmetric
# (2 px inside the 0.5-threshold edge, where the gate matte puts it)
STAR_TIPS = [(0, 123), (47, 117), (90, 137), (135, 98), (180, 121), (225, 98), (270, 137), (313, 117)]
STAR_VALLEYS = [(23, 75), (68, 73), (112, 68), (157, 65), (203, 65), (248, 68), (292, 73), (337, 75)]

TOP_GEM = dict(col=512.5, top=24, mid=42, bot=61, half=11)

# The star has two rings: a thin glow line through the two side gems, and inside it a flat
# C-shaped washer on each side whose upper arm runs behind the star and lower arm in front.
STAR_HALO = dict(centre=(512.5, 222), R=160, tilt=23.6,     # line at rows 191 / 252 at col 372: minor 65 px
                 front_gap=40, h=2.5, t=2.5)
STAR_RING_GEM = dict(half_x=15, half_z=10)                  # 30 x 20 px at cols 337-368 and 657-689
STAR_RING = dict(centre=(512.5, 260), R=138.5, tilt=10.8,   # leftmost col 370 at row 260; arms at col 415: rows 241.5 / 278.5
                 back_tip=126.6, front_tip=250.8,           # upper arm ends at col 430, lower arm at col 467
                 W=13, h=7)                                 # bright core 6-8 px; the matte's glow halo adds ~4 px a side

CRYSTAL = [(0, 322), (55, 385), (54, 396), (37.5, 456), (25, 476), (0, 486)]   # (r px, row); 6 sides, silhouette = r cos30
CRYSTAL_RING = dict(centre=(512.5, 414), R=92.5, tilt=11.5,  # leftmost col 418; arms at col 454: rows 400 / 428
                    back_tip=126.5, front_tip=247.8,         # upper arm ends at col 457, lower arm at col 477
                    W=16, h=9)

# left horn (the right one is mirrored): one crescent, traced row by row on the matte as
# (row, left col, right col); the 3 px dark slot between its outer and inner band is filled
HORN_ROWS = [(313, 433, 433), (316, 431, 434), (322, 417, 431), (328, 407, 427), (334, 398, 424), (340, 390, 420),
             (346, 384, 417), (352, 378, 414), (358, 372, 411), (364, 367, 408), (370, 363, 406), (376, 359, 405),
             (382, 355, 403), (388, 351, 402), (394, 348, 401), (400, 345, 401), (406, 343, 401), (412, 341, 401),
             (418, 339, 402), (424, 337, 404), (430, 335, 406), (436, 334, 408), (442, 341, 411), (448, 350, 415),
             (454, 357, 419), (460, 364, 425), (466, 370, 431), (472, 373, 439), (480, 380, 452)]
HORN_FOOT = [(380, 478), (452, 478), (470, 481), (492, 484), (492, 505), (472, 512), (445, 509), (430, 499), (415, 489)]   # horn root into the crown (matte rows 478-512)
HORN_GEM = dict(col=387.5, top=449, mid=478, bot=510, half=16.5)
HORN_BAR = [(398, 478), (450, 495), (472, 505), (472, 521), (445, 514), (400, 500)]   # purple strip behind
CROWN_LEAF = [(470, 514), (440, 513), (417, 514), (413, 518), (410, 522), (408, 526), (406, 530), (404, 534),
              (402, 538), (401, 542), (400, 546), (400, 550), (403, 553), (420, 550), (440, 548), (452, 544),
              (462, 532), (472, 522)]
CROWN_RIB = ([(453, 548), (458, 556), (463, 562), (470, 570), (475, 578), (477, 588)], [14, 14, 14, 13, 12, 10])
CRYSTAL_CUP = [(30, 462), (40, 470), (42, 478), (36, 486)]          # gold cup the crystal stands in (rows 466-486)
CROWN_FRAME = [(512.5, 452), (472, 504), (512.5, 566), (553, 504)]
CROWN_GEM = [(512.5, 469), (489, 506), (512.5, 546), (536, 506)]
CROWN_CUP = [(34, 582), (46, 560), (58, 535), (62, 515), (52, 500)]

COLLARS_TOP = [[(36, 579), (44, 583), (44, 598), (38, 603)],
               [(36, 602), (29, 612), (28, 628)],
               [(27, 627), (33, 634), (33, 652), (28, 660)]]
SHAFT = dict(r=21, top=655, bot=1108)
MID_FRAME = [(512.5, 795), (479, 832), (512.5, 872), (546, 832)]
MID_GEM = [(512.5, 809), (497.5, 831), (512.5, 858), (527.5, 831)]
COLLARS_LOW = [[(24, 1104), (30, 1108), (30, 1128), (26, 1131)],
               [(25, 1130), (25, 1143)],
               [(30, 1141), (36, 1146), (36, 1166), (31, 1171)]]
LOW_CUP = [(28, 1170), (29.5, 1182), (31.5, 1192), (34.5, 1200), (38.5, 1208), (44.5, 1216), (51.5, 1224), (48, 1240),
           (44, 1252), (38, 1260)]
LOW_RIB = ([(489, 1172), (487, 1188), (483, 1200), (479, 1208), (473, 1216), (466, 1224)], [10, 10, 10, 10, 10, 9])
LOW_FRAME = [(512.5, 1200), (472, 1257), (512.5, 1317), (553, 1257)]
LOW_GEM = [(512.5, 1228), (491, 1260), (512.5, 1296), (534, 1260)]
# hook: a C open to the right; the solid arm between its two holes spans rows 1256-1284 (matte)
HOOK = ([(446, 1228), (436, 1233), (427, 1240), (419, 1250), (416, 1265), (418, 1280), (425, 1290), (427, 1298),
         (430, 1304), (434, 1309), (440, 1313)],
        [0, 10, 14, 16, 14, 16, 20, 16, 14, 8, 0])
HOOK_ARM_UP = ([(414, 1270), (445, 1270), (478, 1268)], [28, 28, 28])
HOOK_LINK = ([(464, 1284), (468, 1292), (473, 1300), (478, 1308), (486, 1316)], [16, 15, 14, 13, 12])
HOLDER_LEAF = [(490, 1316), (471, 1312), (467, 1324), (462, 1330), (453, 1336), (447, 1339), (449, 1345),
               (453, 1351), (458, 1357), (466, 1360), (474, 1354), (477, 1348), (483, 1342), (487, 1336), (492, 1325)]
HOLDER_V = [(482, 1290), (512.5, 1312), (543, 1290), (543, 1340), (512.5, 1372), (482, 1340)]   # chevron under the frame
SPIKE = [(0, 1322), (54, 1362), (0, 1468)]                       # 6 sides, silhouette 0.866 r = 47 px


def lathe_px(prof):
    return [(r * K, Z(row)) for r, row in prof]


# DEPTHS (Y), all # inferred: the reference is a front view only
HORN_EDGE = 0.008; HORN_RIDGE = 0.015; D_HORN_FOOT = 0.020; D_LEAF = 0.016; D_RIB = 0.014
D_CROWN_FRAME = 0.064; D_MID_FRAME = 0.050; D_LOW_FRAME = 0.054
D_HOOK = 0.022; D_ARM = 0.018; D_HOLDER = 0.044; D_BAR = 0.020
CRYSTAL_YSC = 0.70          # crystals 0.7 as deep as wide
CUP_YSC = 0.45              # the purple cups behind the crown and foot frames, flattened to sit behind them
STAR_EDGE = 0.008; STAR_APEX = 0.028
