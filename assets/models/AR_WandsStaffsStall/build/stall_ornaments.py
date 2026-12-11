"""Procedural bmesh builders for stylized fantasy woodwork, gold ornaments, gems, cloth,
lanterns, and 3D sign lettering for AR_WandsStaffsStall.
"""
import os
import math
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler


def add_box(bm, cx, cy, cz, sx, sy, sz, rot=(0.0, 0.0, 0.0), bevel=0.0, segs=1, mat_idx=0):
    ret = bmesh.ops.create_cube(bm, size=1.0)
    verts = ret["verts"]
    mat = (
        Matrix.Translation((cx, cy, cz))
        @ Euler(rot, "XYZ").to_matrix().to_4x4()
        @ Matrix.Diagonal((sx, sy, sz, 1.0))
    )
    bmesh.ops.transform(bm, matrix=mat, verts=verts)
    faces = list({f for v in verts for f in v.link_faces})
    edges = list({e for f in faces for e in f.edges})
    if bevel > 0.0:
        max_b = min(sx, sy, sz) * 0.35
        b = min(bevel, max_b)
        res = bmesh.ops.bevel(
            bm,
            geom=edges,
            offset=b,
            offset_type="OFFSET",
            segments=segs,
            profile=0.5,
            affect="EDGES",
            clamp_overlap=True,
        )
        faces = list(set(faces) | set(res.get("faces", [])))
    for f in faces:
        if f.is_valid:
            f.material_index = mat_idx
            f.smooth = False
    return verts


def add_beam(bm, p0, p1, wx, wz, bevel=0.015, mat_idx=0):
    """Bevelled rectangular timber beam from p0 to p1."""
    v0, v1 = Vector(p0), Vector(p1)
    d = v1 - v0
    length = d.length
    if length < 1e-5:
        return []
    mid = (v0 + v1) * 0.5
    q = d.normalized().to_track_quat("Y", "Z")
    ret = bmesh.ops.create_cube(bm, size=1.0)
    verts = ret["verts"]
    mat = Matrix.Translation(mid) @ q.to_matrix().to_4x4() @ Matrix.Diagonal((wx, length, wz, 1.0))
    bmesh.ops.transform(bm, matrix=mat, verts=verts)
    faces = list({f for v in verts for f in v.link_faces})
    edges = list({e for f in faces for e in f.edges})
    if bevel > 0.0:
        b = min(bevel, min(wx, wz) * 0.3)
        res = bmesh.ops.bevel(
            bm, geom=edges, offset=b, offset_type="OFFSET", segments=1, profile=0.5,
            affect="EDGES", clamp_overlap=True
        )
        faces = list(set(faces) | set(res.get("faces", [])))
    for f in faces:
        if f.is_valid:
            f.material_index = mat_idx
            f.smooth = False
    return verts


def add_cylinder(bm, cx, cy, cz, r1, r2, depth, segs=12, rot=(0.0, 0.0, 0.0), smooth=True, mat_idx=0):
    ret = bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=True, segments=segs, radius1=r1, radius2=r2, depth=depth
    )
    verts = ret["verts"]
    mat = Matrix.Translation((cx, cy, cz)) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=mat, verts=verts)
    for f in {f for v in verts for f in v.link_faces}:
        f.material_index = mat_idx
        f.smooth = smooth
    return verts


def add_sphere(bm, cx, cy, cz, rx, ry=None, rz=None, u_segs=10, v_segs=6, mat_idx=0):
    ry = rx if ry is None else ry
    rz = rx if rz is None else rz
    ret = bmesh.ops.create_uvsphere(bm, u_segments=u_segs, v_segments=v_segs, radius=1.0)
    verts = ret["verts"]
    mat = Matrix.Translation((cx, cy, cz)) @ Matrix.Diagonal((rx, ry, rz, 1.0))
    bmesh.ops.transform(bm, matrix=mat, verts=verts)
    for f in {f for v in verts for f in v.link_faces}:
        f.material_index = mat_idx
        f.smooth = True
    return verts


def add_tube(bm, pts, radii, segs=8, closed=False, cap=True, smooth=True, mat_idx=0):
    """Sweep a circular cross-section along a 3D polyline pts with per-point radius (scalar or list)."""
    n = len(pts)
    if n < 2:
        return []
    vecs = [Vector(p) for p in pts]
    if isinstance(radii, (int, float)):
        rads = [float(radii)] * n
    else:
        rads = list(radii)

    rings = []
    prev_n = None
    for i, p in enumerate(vecs):
        if i == 0:
            t = (vecs[1] - vecs[0]).normalized()
        elif i == n - 1:
            t = (vecs[-1] - vecs[-2]).normalized()
        else:
            t = (vecs[i + 1] - vecs[i - 1]).normalized()
        if t.length < 1e-6:
            t = Vector((0, 0, 1))
        if prev_n is None:
            up = Vector((0, 0, 1)) if abs(t.z) < 0.92 else Vector((1, 0, 0))
            n1 = t.cross(up).normalized()
        else:
            n1 = (prev_n - t * prev_n.dot(t))
            if n1.length < 1e-6:
                up = Vector((0, 0, 1)) if abs(t.z) < 0.92 else Vector((1, 0, 0))
                n1 = t.cross(up).normalized()
            else:
                n1.normalize()
        n2 = t.cross(n1).normalized()
        prev_n = n1
        r = rads[i]
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            v = bm.verts.new(p + (n1 * math.cos(a) + n2 * math.sin(a)) * r)
            ring.append(v)
        rings.append(ring)

    faces = []
    limit = n if closed else n - 1
    for i in range(limit):
        r0 = rings[i]
        r1 = rings[(i + 1) % n]
        for s in range(segs):
            sn = (s + 1) % segs
            f = bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))
            f.material_index = mat_idx
            f.smooth = smooth
            faces.append(f)
    if cap and not closed:
        c0 = bm.verts.new(vecs[0])
        c1 = bm.verts.new(vecs[-1])
        for s in range(segs):
            sn = (s + 1) % segs
            f0 = bm.faces.new((rings[0][sn], rings[0][s], c0))
            f0.material_index = mat_idx
            f1 = bm.faces.new((rings[-1][s], rings[-1][sn], c1))
            f1.material_index = mat_idx
    return [v for r in rings for v in r]


def add_faceted_gem(bm, cx, cy, cz, rx, ry, rz, facing="-Y", mat_idx=0):
    """Cut octahedral/table diamond gemstone aligned to face front (-Y), side (+X/-X), or back (+Y)."""
    # Build a crisp table-cut diamond: 4 outer girdle points + 4 front table points + front center + back apex
    c = Vector((cx, cy, cz))
    if facing == "-Y":
        u, v, n = Vector((1, 0, 0)), Vector((0, 0, 1)), Vector((0, -1, 0))
        ru, rv, rn = rx, rz, ry
    elif facing == "+Y":
        u, v, n = Vector((-1, 0, 0)), Vector((0, 0, 1)), Vector((0, 1, 0))
        ru, rv, rn = rx, rz, ry
    elif facing == "+X":
        u, v, n = Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0))
        ru, rv, rn = ry, rz, rx
    else:
        u, v, n = Vector((0, -1, 0)), Vector((0, 0, 1)), Vector((-1, 0, 0))
        ru, rv, rn = ry, rz, rx

    girdle = [
        bm.verts.new(c + u * ru),
        bm.verts.new(c + v * rv),
        bm.verts.new(c - u * ru),
        bm.verts.new(c - v * rv),
    ]
    table = [
        bm.verts.new(c + u * (ru * 0.45) + n * (rn * 0.72)),
        bm.verts.new(c + v * (rv * 0.45) + n * (rn * 0.72)),
        bm.verts.new(c - u * (ru * 0.45) + n * (rn * 0.72)),
        bm.verts.new(c - v * (rv * 0.45) + n * (rn * 0.72)),
    ]
    front_apex = bm.verts.new(c + n * rn)
    back_apex = bm.verts.new(c - n * (rn * 0.55))

    faces = []
    for i in range(4):
        j = (i + 1) % 4
        faces.append(bm.faces.new((girdle[i], girdle[j], table[j], table[i])))
        faces.append(bm.faces.new((table[i], table[j], front_apex)))
        faces.append(bm.faces.new((girdle[j], girdle[i], back_apex)))
    for f in faces:
        f.material_index = mat_idx
        f.smooth = False
    return girdle + table + [front_apex, back_apex]


def add_four_point_star(bm, cx, cy, cz, rx, rz, thickness, facing="-Y", inner_ratio=0.28, mat_idx=0):
    """Crisp faceted 4-point celestial star protruding along facing normal."""
    c = Vector((cx, cy, cz))
    u = Vector((1, 0, 0)) if facing == "-Y" else Vector((-1, 0, 0))
    v = Vector((0, 0, 1))
    n = Vector((0, -1, 0)) if facing == "-Y" else Vector((0, 1, 0))

    ring = []
    for i in range(8):
        ang = i * math.pi / 4.0
        if i % 2 == 0:
            du, dv = math.cos(ang) * rx, math.sin(ang) * rz
        else:
            du, dv = math.cos(ang) * rx * inner_ratio, math.sin(ang) * rz * inner_ratio
        ring.append(bm.verts.new(c + u * du + v * dv))
    vf = bm.verts.new(c + n * thickness)
    vb = bm.verts.new(c - n * (thickness * 0.35))
    faces = []
    for i in range(8):
        j = (i + 1) % 8
        faces.append(bm.faces.new((ring[i], ring[j], vf)))
        faces.append(bm.faces.new((ring[j], ring[i], vb)))
    for f in faces:
        f.material_index = mat_idx
        f.smooth = False
    return ring + [vf, vb]


def add_diamond_frame(bm, cx, cy, cz, rx_out, rz_out, border, depth, facing="-Y", mat_idx=0):
    """Hollow bevelled diamond bezel frame (4 mitered bars forming a diamond ring)."""
    c = Vector((cx, cy, cz))
    u = Vector((1, 0, 0)) if facing == "-Y" else Vector((-1, 0, 0))
    v = Vector((0, 0, 1))
    n = Vector((0, -1, 0)) if facing == "-Y" else Vector((0, 1, 0))
    rx_in = max(0.01, rx_out - border)
    rz_in = max(0.01, rz_out - border)

    def ring_pts(rx, rz, off_n):
        return [
            bm.verts.new(c + u * rx + n * off_n),
            bm.verts.new(c + v * rz + n * off_n),
            bm.verts.new(c - u * rx + n * off_n),
            bm.verts.new(c - v * rz + n * off_n),
        ]

    # Front outer, front inner, back outer, back inner (slight bevel inset on front)
    fo = ring_pts(rx_out - border * 0.12, rz_out - border * 0.12, depth)
    fi = ring_pts(rx_in + border * 0.12, rz_in + border * 0.12, depth)
    bo = ring_pts(rx_out, rz_out, 0.0)
    bi = ring_pts(rx_in, rz_in, 0.0)
    faces = []
    for i in range(4):
        j = (i + 1) % 4
        faces.append(bm.faces.new((fo[i], fo[j], fi[j], fi[i])))  # front bevel face
        faces.append(bm.faces.new((bo[i], bo[j], fo[j], fo[i])))  # outer bevel wall
        faces.append(bm.faces.new((fi[i], fi[j], bi[j], bi[i])))  # inner bevel wall
        faces.append(bm.faces.new((bi[i], bi[j], bo[j], bo[i])))  # back face
    for f in faces:
        f.material_index = mat_idx
        f.smooth = False
    return fo + fi + bo + bi


def add_diamond_plate(bm, cx, cy, cz, rx, rz, depth, facing="-Y", mat_idx=0):
    """Solid diamond plate."""
    c = Vector((cx, cy, cz))
    u = Vector((1, 0, 0)) if facing == "-Y" else Vector((-1, 0, 0))
    v = Vector((0, 0, 1))
    n = Vector((0, -1, 0)) if facing == "-Y" else Vector((0, 1, 0))
    f_pts = [
        bm.verts.new(c + u * rx + n * depth),
        bm.verts.new(c + v * rz + n * depth),
        bm.verts.new(c - u * rx + n * depth),
        bm.verts.new(c - v * rz + n * depth),
    ]
    b_pts = [
        bm.verts.new(c + u * rx),
        bm.verts.new(c + v * rz),
        bm.verts.new(c - u * rx),
        bm.verts.new(c - v * rz),
    ]
    faces = [bm.faces.new(f_pts), bm.faces.new(list(reversed(b_pts)))]
    for i in range(4):
        j = (i + 1) % 4
        faces.append(bm.faces.new((b_pts[i], b_pts[j], f_pts[j], f_pts[i])))
    for f in faces:
        f.material_index = mat_idx
        f.smooth = False
    return f_pts + b_pts


def add_crescent_moon(bm, cx, cy, cz, radius, thickness=0.016, rot_z=0.0, mat_idx=0):
    """3D crescent moon charm hanging in the XZ plane."""
    segs = 14
    pts = []
    rads = []
    for i in range(segs + 1):
        t = i / segs
        # Arc from +130 deg down through 200 deg to +310 deg (C opening to right/up-right)
        ang = math.radians(105.0 + t * 230.0)
        x = math.cos(ang) * radius
        z = math.sin(ang) * radius
        # Taper cleanly to points at both horns
        w = math.sin(t * math.pi) ** 0.75
        r = max(0.004, thickness * (0.25 + 1.15 * w))
        p = Euler((0, 0, rot_z), "XYZ").to_matrix() @ Vector((x, 0.0, z))
        pts.append((cx + p.x, cy + p.y, cz + p.z))
        rads.append(r)
    return add_tube(bm, pts, rads, segs=8, closed=False, cap=True, smooth=True, mat_idx=mat_idx)


def add_baroque_scroll(bm, pts_xz, y_plane, r_start, r_end, segs=8, mat_idx=0):
    """Sweep a decorative tapered gold scroll in the XZ plane at y = y_plane."""
    n = len(pts_xz)
    pts = [(x, y_plane, z) for (x, z) in pts_xz]
    rads = [r_start + (r_end - r_start) * (i / max(1, n - 1)) for i in range(n)]
    return add_tube(bm, pts, rads, segs=segs, closed=False, cap=True, smooth=True, mat_idx=mat_idx)


def add_cloth_grid(bm, grid_pts, thickness=0.025, mat_idx=0, smooth=True):
    """Solidified clean quad cloth sheet from a 2D array [rows][cols] of 3D Vectors."""
    rows = len(grid_pts)
    cols = len(grid_pts[0])
    # Compute smooth vertex normals for thickness offset
    front_v = [[None] * cols for _ in range(rows)]
    back_v = [[None] * cols for _ in range(rows)]
    for r in range(rows):
        for c in range(cols):
            p = Vector(grid_pts[r][c])
            pu = Vector(grid_pts[r][min(cols - 1, c + 1)]) - Vector(grid_pts[r][max(0, c - 1)])
            pv = Vector(grid_pts[min(rows - 1, r + 1)][c]) - Vector(grid_pts[max(0, r - 1)][c])
            n = pu.cross(pv)
            if n.length < 1e-6:
                n = Vector((0, -1, 0))
            else:
                n.normalize()
            front_v[r][c] = bm.verts.new(p + n * (thickness * 0.5))
            back_v[r][c] = bm.verts.new(p - n * (thickness * 0.5))

    faces = []
    for r in range(rows - 1):
        for c in range(cols - 1):
            f1 = bm.faces.new((front_v[r][c], front_v[r][c + 1], front_v[r + 1][c + 1], front_v[r + 1][c]))
            f2 = bm.faces.new((back_v[r][c], back_v[r + 1][c], back_v[r + 1][c + 1], back_v[r][c + 1]))
            f1.material_index = mat_idx
            f2.material_index = mat_idx
            f1.smooth = smooth
            f2.smooth = smooth
            faces.extend([f1, f2])

    # Stitch boundary edges so the cloth is closed and manifold
    for c in range(cols - 1):
        for f in (
            bm.faces.new((front_v[0][c], back_v[0][c], back_v[0][c + 1], front_v[0][c + 1])),
            bm.faces.new((front_v[-1][c], front_v[-1][c + 1], back_v[-1][c + 1], back_v[-1][c])),
        ):
            f.material_index = mat_idx
            f.smooth = False
    for r in range(rows - 1):
        for f in (
            bm.faces.new((front_v[r][0], front_v[r + 1][0], back_v[r + 1][0], back_v[r][0])),
            bm.faces.new((front_v[r][-1], back_v[r][-1], back_v[r + 1][-1], front_v[r + 1][-1])),
        ):
            f.material_index = mat_idx
            f.smooth = False
    return faces


def build_sign_text_object(name, text, cx, y_front, cz, target_width, target_height, col):
    """Create crisp 3D extruded & bevelled serif lettering mesh centered at (cx, y_front, cz) facing -Y."""
    font_candidates = [
        r"C:\Windows\Fonts\palab.ttf",
        r"C:\Windows\Fonts\constanb.ttf",
        r"C:\Windows\Fonts\georgiab.ttf",
        r"C:\Windows\Fonts\timesbd.ttf",
        "/System/Library/Fonts/Supplemental/Georgia Bold.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf",
    ]
    font_data = None
    for fp in font_candidates:
        if os.path.exists(fp):
            try:
                font_data = bpy.data.fonts.load(fp, check_existing=True)
                break
            except Exception:
                pass

    cu = bpy.data.curves.new(name + "_curve", "FONT")
    cu.body = text
    if font_data is not None:
        cu.font = font_data
    cu.align_x = "CENTER"
    cu.align_y = "CENTER"
    cu.size = 0.42
    cu.space_character = 1.02
    cu.extrude = 0.022
    cu.bevel_depth = 0.0035
    cu.bevel_resolution = 0
    cu.resolution_u = 2   # crisp chamfered serif lettering, lean polycount for Roblox!

    tmp_ob = bpy.data.objects.new(name + "_tmp", cu)
    col.objects.link(tmp_ob)
    tmp_ob.rotation_euler = (math.pi / 2.0, 0.0, 0.0)
    bpy.context.view_layer.update()

    # Convert to mesh via evaluated depsgraph (safe in headless mode!)
    deps = bpy.context.evaluated_depsgraph_get()
    eval_ob = tmp_ob.evaluated_get(deps)
    me = bpy.data.meshes.new_from_object(eval_ob)
    me.name = name
    bpy.data.objects.remove(tmp_ob, do_unlink=True)
    bpy.data.curves.remove(cu)

    # Bake rotation and fit exactly inside (target_width, target_height) at (cx, y_front, cz)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.transform(bm, matrix=Matrix.Rotation(math.pi / 2.0, 4, "X"), verts=bm.verts)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)

    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    w = max(xs) - min(xs)
    h = max(zs) - min(zs)
    sx = target_width / max(w, 1e-4)
    sz = target_height / max(h, 1e-4)
    # Uniformly fit width, allow slight vertical stretch to match turnaround letter proportion
    s_uni = min(sx, sz * 1.15)
    cx0 = (min(xs) + max(xs)) * 0.5
    cy0 = max(ys)   # back face of text sits flush on y_front
    cz0 = (min(zs) + max(zs)) * 0.5

    for v in bm.verts:
        v.co.x = cx + (v.co.x - cx0) * sx
        v.co.y = y_front + (v.co.y - cy0)
        v.co.z = cz + (v.co.z - cz0) * min(sz, sx * 1.25)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()

    ob = bpy.data.objects.new(name, me)
    col.objects.link(ob)
    return ob
