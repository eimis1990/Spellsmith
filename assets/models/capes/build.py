"""Build the three wizard capes as skinned meshes for Roblox (wiki/entities/wizard-capes.md).

    blender -b --factory-startup --python assets/models/capes/build.py -- [Astral Ember Frost]

Run paint.py first: its color.png goes into the GLB. Writes assets/models/capes/build/<Cape>/ (not committed):
  <Cape>.glb    one mesh with its armature, 1 Blender unit = 1 stud; Roblox's import turns Blender (x, y, z) into
                (-x, z, y), so the imported model's space is specs.py's cape space (origin: the torso's top-back edge)
  back.png, front.png, side.png, swing.png   renders on a box mannequin of an R15 avatar's proportions (the swing
                one with the chains turned as the client turns them when the wearer runs)
  rig.json      bones (cape space), triangles, size

The sheet is a grid over (u, d) (specs.py): rows over the shoulders, then down the back to the hem, given thickness
by a Solidify modifier whose inner shell takes the lining band of the texture and whose rim takes the trim band.
Weights come from specs.weights, written before the Solidify so its shell inherits them; the extras (collar, hood,
fur mantle, clasps) are built the same way and joined.
"""
import json
import math
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import specs  # noqa: E402
from specs import CAPES  # noqa: E402

TOP_ROWS = 4


def B(p):
    """Cape space (X right, Y up, Z back) to Blender (-X, Z, Y)."""
    return Vector((-p[0], p[2], p[1]))


def log(*args):
    print("[capes]", *args, flush=True)


def lining_uv(uv):
    """An outside UV (any band) moved into the lining band at the same place across."""
    u, v = uv
    row = 1.0 - v
    frac = (row % 1.0)
    return specs.band_uv(specs.LINING, u, min(1.0, max(0.0, frac)))


TRIM_UV = specs.band_uv(specs.TRIM, 0.5, 0.5)


def make_object(name, verts, faces, uvs, groups):
    """verts: cape-space points; faces: vertex index tuples; uvs: per face, per corner (U, V); groups: per vertex
    {bone: weight}."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([B(p) for p in verts], [], faces)
    me.update()
    layer = me.uv_layers.new(name="UVMap")
    for poly, fuv in zip(me.polygons, uvs):
        for li, uv in zip(poly.loop_indices, fuv):
            layer.data[li].uv = uv
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    for vi, ws in enumerate(groups):
        for bone, w in ws.items():
            g = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
            g.add([vi], w, "REPLACE")
    return obj


def solidify(obj, thickness, extra_band):
    """Gives the surface thickness: inner shell to the lining band, rim to the trim band."""
    for k in range(3):  # the offsets need slots to land in (Solidify clamps them to the object's materials)
        obj.data.materials.append(bpy.data.materials.get(f"Slot{k}") or bpy.data.materials.new(f"Slot{k}"))
    mod = obj.modifiers.new("Thick", "SOLIDIFY")
    mod.thickness = thickness
    mod.offset = -1.0
    mod.use_rim = True
    mod.use_even_offset = True
    mod.material_offset = 1
    mod.material_offset_rim = 2
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    me = obj.data
    layer = me.uv_layers.active
    for poly in me.polygons:
        if poly.material_index == 1:
            for li in poly.loop_indices:
                u, v = layer.data[li].uv
                band = extra_band if extra_band else specs.OUTER
                frac = ((1.0 - v) - band[0]) / (band[1] - band[0])
                layer.data[li].uv = specs.band_uv(specs.LINING, u, min(1.0, max(0.0, frac)))
        elif poly.material_index == 2:
            for li in poly.loop_indices:
                layer.data[li].uv = TRIM_UV
        poly.material_index = 0
    return obj


def grid_faces(cols, rows, index, flip=False):
    """Quads of a (cols + 1) x (rows + 1) grid, wound so their normal faces out of the wearer's back (+Z)."""
    faces = []
    for i in range(cols):
        for j in range(rows):
            a, b, c, d = index(i, j), index(i + 1, j), index(i + 1, j + 1), index(i, j + 1)
            faces.append((a, d, c, b) if not flip else (a, b, c, d))
    return faces


def build_sheet(c):
    cols, rows = c["cols"], c["rows"]
    verts, groups, uvp = [], [], []
    for i in range(cols + 1):
        u = i / cols
        run = specs.run_length(c, u)
        hem = specs.hem_d(c, u)
        ds = [-run + run * j / TOP_ROWS for j in range(TOP_ROWS)] + [hem * j / rows for j in range(rows + 1)]
        for d in ds:
            verts.append(specs.sheet_point(c, u, d))
            groups.append(specs.weights(c, u, d))
            uvp.append(specs.outer_uv(c, u, d))
    per = TOP_ROWS + rows + 1
    faces = grid_faces(cols, per - 1, lambda i, j: i * per + j)
    uvs = [[uvp[k] for k in f] for f in faces]
    obj = make_object("Sheet", verts, faces, uvs, groups)
    return solidify(obj, specs.THICK, None)


def uv_of(c, x, y):
    """(u, d) of the sheet under a cape-space point near the back."""
    d = -0.12 - y
    w = specs.width(c, max(d, 0.0))
    return min(1.0, max(0.0, x / w + 0.5)), d


def build_collar(c):
    """Astral: a stand-up collar along the top edge, rising behind the head, highest and flared at its ends."""
    n, m = 40, 6
    verts, groups, uvp = [], [], []
    lean = math.radians(20)
    for i in range(n + 1):
        u = 0.06 + 0.88 * i / n
        e = abs(2 * u - 1)
        base = specs.sheet_point(c, u, -specs.run_length(c, u) + 0.02)
        h = 0.36 + 0.28 * e ** 1.6
        side = (2 * u - 1)
        for j in range(m + 1):
            b = j / m
            up = h * b
            p = (base[0] + side * 0.12 * b ** 1.5, base[1] + up * math.cos(lean), base[2] + up * math.sin(lean) + 0.02)
            verts.append(p)
            groups.append({"Collar": 1.0})
            uvp.append(specs.band_uv(specs.EXTRA, (i / n), b))
    per = m + 1
    faces = grid_faces(n, m, lambda i, j: i * per + j, flip=True)
    uvs = [[uvp[k] for k in f] for f in faces]
    obj = make_object("Collar", verts, faces, uvs, groups)
    return solidify(obj, 0.04, specs.EXTRA)


def build_hood(c):
    """A hood lying on the upper back, open at the top, narrowing to a rounded point (Ember, Storm, Holo, Void); the
    cape's "hood" number sizes it."""
    n, m = 28, 22
    k = c.get("hood", 1.0)
    verts, groups, uvp = [], [], []
    for i in range(n + 1):
        a = i / n
        for j in range(m + 1):
            b = j / m
            hw = (0.74 * (1 - b ** 2.2) ** 0.5 * (1 - 0.25 * b) + 0.03) * min(k, 1.05)
            x = (2 * a - 1) * hw
            y = -0.08 - b * 1.28 * k
            u, d = uv_of(c, x, y)
            back = specs.sheet_point(c, u, max(d, 0.0))
            bulge = 0.3 * k * (1 - (2 * a - 1) ** 2) ** 0.7 * math.sin(math.pi * (0.14 + 0.86 * b)) ** 0.8 * (1 - 0.3 * b)
            lip = 0.05 * (1 - b) ** 6  # the opening's edge rolls back a little
            verts.append((x, y, back[2] + 0.04 + bulge + lip))
            groups.append(specs.weights(c, u, d))
            uvp.append(specs.band_uv(specs.EXTRA, a, b))
    per = m + 1
    faces = grid_faces(n, m, lambda i, j: i * per + j)
    uvs = [[uvp[k] for k in f] for f in faces]
    obj = make_object("Hood", verts, faces, uvs, groups)
    return solidify(obj, 0.04, specs.EXTRA)


def build_mantle(c):
    """Frost: a roll of white fur along the top edge, over the shoulders and behind the neck."""
    n, m = 64, 12
    verts, groups, uvp = [], [], []
    wrap = c["wrap"]
    for i in range(n + 1):
        u = -0.02 + 1.04 * i / n
        e = (2 * u - 1) ** 2
        cx = (u - 0.5) * c["TW"] * 1.02
        cz = 0.12 - (0.12 + wrap) * e
        cy = 0.1 - 0.05 * e
        r0 = (0.17 - 0.05 * e) * max(0.12, 1 - ((2 * u - 1) / 1.04) ** 12) ** 0.5  # tapering shut at the ends
        # the tube's direction along the curve, for its cross-section
        u2 = u + 0.001
        e2 = (2 * u2 - 1) ** 2
        t = Vector(((u2 - 0.5) * c["TW"] * 1.02 - cx, 0, (0.12 - (0.12 + wrap) * e2) - cz)).normalized()
        up = Vector((0, 1, 0))
        side = t.cross(up).normalized()
        for j in range(m + 1):
            b = j / m
            ang = 2 * math.pi * b
            r = r0 * (1 + 0.1 * math.sin(i * 1.9) * math.sin(ang * 3 + i))
            off = up * math.cos(ang) * r * 0.85 + side * math.sin(ang) * r
            verts.append((cx + off.x, cy + off.y, cz + off.z))
            groups.append({"Collar": 1.0})
            uvp.append(specs.band_uv(specs.EXTRA, i / n, b))
    per = m + 1
    faces = grid_faces(n, m, lambda i, j: i * per + j)
    uvs = [[uvp[k] for k in f] for f in faces]
    obj = make_object("Mantle", verts, faces, uvs, groups)
    # close the ends with a fan each
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    for start in (0, n * per):
        ring = [bm.verts[start + j] for j in range(m)]
        try:
            bm.faces.new(ring if start else ring[::-1])
        except ValueError:
            pass
    uvl = bm.loops.layers.uv.active
    for f in bm.faces:
        if len(f.verts) > 4:
            for loop in f.loops:
                loop[uvl].uv = specs.band_uv(specs.EXTRA, 0.5, 0.5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    return obj


def build_pauldrons(c):
    """Chrono: two gold shoulder plates, each a low dome of two overlapping plates over the top of the arm, holding the
    cape on."""
    objs = []
    n, m = 32, 10
    for side in (-1, 1):
        for layer, (rx, ry, rz, cy, dx) in enumerate(((0.6, 0.42, 0.62, -0.24, 0.0), (0.48, 0.36, 0.5, -0.1, 0.06))):
            verts, groups, uvp = [], [], []
            cx, cz = side * (1.05 + dx), -0.5
            for i in range(n + 1):
                phi = 2 * math.pi * i / n
                for j in range(m + 1):
                    th = (math.pi / 2) * j / m
                    x = cx + rx * math.sin(th) * math.cos(phi)
                    y = cy + ry * math.cos(th)
                    z = cz + rz * math.sin(th) * math.sin(phi)
                    verts.append((x, y, z))
                    groups.append({"Collar": 1.0})
                    uvp.append(specs.band_uv(specs.EXTRA, (i / n) * 0.5 + (0.5 if side > 0 else 0.0), j / m))
            per = m + 1
            # rings of quads from the top down; the top row collapses to a point (its quads become triangles)
            faces = []
            for i in range(n):
                for j in range(m):
                    a_, b_, c_, d_ = i * per + j, (i + 1) * per + j, (i + 1) * per + j + 1, i * per + j + 1
                    faces.append((a_, d_, c_, b_))
            uvs = [[uvp[q] for q in f] for f in faces]
            obj = make_object(f"Pauldron{side}{layer}", verts, faces, uvs, groups)
            bm = bmesh.new()
            bm.from_mesh(obj.data)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.to_mesh(obj.data)
            bm.free()
            objs.append(solidify(obj, 0.05, specs.EXTRA))
    return objs


def sheet_normal(c, u, d):
    """The outside's normal of the hanging sheet at (u, d), from neighbouring points (cape space)."""
    p = Vector(specs.drop(c, u, d))
    du = Vector(specs.drop(c, min(1.0, u + 0.01), d)) - Vector(specs.drop(c, max(0.0, u - 0.01), d))
    dd = Vector(specs.drop(c, u, d + 0.02)) - Vector(specs.drop(c, u, max(0.0, d - 0.02)))
    n = dd.cross(du)  # across x down: out of the back (+Z) for this layout
    if n.z < 0:
        n = -n
    return p, n.normalized(), du.normalized()


def build_leaves(c):
    """Wildwood: leaf cards over the cloth, each a pointed oval lifted a little off it, its tip hanging downwards, in
    one of four colours (the LEAVES band's cells). They ride on the sheet's weights."""
    rnd = __import__("random").Random(31)
    verts, faces, uvs, groups = [], [], [], []
    count = c.get("leaves", 60)
    placed = 0
    tries = 0
    while placed < count and tries < count * 20:
        tries += 1
        u = rnd.uniform(0.05, 0.95)
        hem = specs.hem_d(c, u)
        d = rnd.uniform(0.15, hem - 0.12)
        if d <= 0.15:
            continue
        p, nrm, across = sheet_normal(c, u, d)
        down = nrm.cross(across).normalized()
        if down.y > 0:
            down = -down
        ang = math.radians(rnd.uniform(-40, 40))
        axis = (down * math.cos(ang) + across * math.sin(ang)).normalized()  # the leaf's length, tip end
        side = nrm.cross(axis).normalized()
        length, width_ = rnd.uniform(0.3, 0.46), rnd.uniform(0.15, 0.21)
        cell = rnd.choice((0, 0, 1, 1, 2, 3))
        base = len(verts)
        centre = p + nrm * 0.035
        outline = []
        for i in range(12):
            t = i / 12 * 2 * math.pi
            # a pointed oval: x along the length from -1 (stem) to 1 (tip), y across
            lx = math.cos(t)
            ly = math.sin(t) * (1 - 0.35 * lx) * (1 - abs(lx) ** 6 * 0.6)
            lift = 0.06 * max(0.0, lx) ** 2  # the tip curls off the cloth
            q = centre + axis * (lx * length / 2) + side * (ly * width_ / 2) + nrm * lift
            outline.append((q, lx, ly))
        verts.append(tuple(centre))
        cu = (cell + 0.5) / 4
        for q, lx, ly in outline:
            verts.append(tuple(q))
        wts = specs.weights(c, u, d)
        groups += [wts] * 13
        cuv = specs.band_uv(specs.LEAVES, cu, 0.5)
        ouv = [specs.band_uv(specs.LEAVES, cu + lx * 0.11, 0.5 + ly * 0.42) for _, lx, ly in outline]
        for i in range(12):
            a_, b_ = base + 1 + i, base + 1 + (i + 1) % 12
            faces.append((base, a_, b_))
            uvs.append([cuv, ouv[i], ouv[(i + 1) % 12]])
        placed += 1
    obj = make_object("Leaves", verts, faces, uvs, groups)
    # face the leaves outwards (+Z in cape space is Blender +Y)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    for f in bm.faces:
        f.normal_update()
        if f.normal.y < 0:
            f.normal_flip()
    bm.to_mesh(obj.data)
    bm.free()
    return obj


def build_clasps(c):
    """Two gold discs where the cape's top corners lie on the shoulders, with a raised boss."""
    objs = []
    for k, u in enumerate((0.07, 0.93)):
        d = -specs.run_length(c, u) + 0.1
        p = Vector(specs.sheet_point(c, u, d))
        bm = bmesh.new()
        for r, h, y in ((0.12, 0.05, 0.035), (0.06, 0.05, 0.08)):
            res = bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=r, radius2=r * 0.85, depth=h)
            bmesh.ops.translate(bm, verts=res["verts"], vec=(0, 0, y))
        me = bpy.data.meshes.new(f"Clasp{k}")
        bm.to_mesh(me)
        bm.free()
        layer = me.uv_layers.new(name="UVMap")
        for loop in me.loops:
            layer.data[loop.index].uv = TRIM_UV
        obj = bpy.data.objects.new(f"Clasp{k}", me)
        bpy.context.scene.collection.objects.link(obj)
        # lying on the shoulder: its axis (Blender +Z) up, which is cape +Y
        obj.matrix_world = Matrix.Translation(B(p))
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        obj.select_set(False)
        g = obj.vertex_groups.new(name="Collar")
        g.add(list(range(len(me.vertices))), 1.0, "REPLACE")
        objs.append(obj)
    return objs


def build_armature(c):
    data = bpy.data.armatures.new("Rig")
    arm = bpy.data.objects.new("Rig", data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for name, parent, head, tail in specs.bones(c):
        eb = data.edit_bones.new(name)
        eb.head, eb.tail, eb.roll = B(head), B(tail), 0
        eb.use_deform = name != "Root"
    for name, parent, _, _ in specs.bones(c):
        if parent:
            data.edit_bones[name].parent = data.edit_bones[parent]
            data.edit_bones[name].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def material(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    principled = nodes.get("Principled BSDF")
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(HERE / "build" / name / "color.png"))
    tex.image.name = f"{name}Color"
    mat.node_tree.links.new(tex.outputs["Color"], principled.inputs["Base Color"])
    principled.inputs["Metallic"].default_value = 0
    principled.inputs["Roughness"].default_value = 0.85
    return mat


def mannequin():
    """A box avatar of R15's blocky proportions, in cape space: renders only, never exported."""
    boxes = [  # centre, size
        ((0, -0.8, -0.5), (2, 1.6, 1)), ((0, -1.8, -0.5), (2, 0.4, 1)),
        ((-0.5, -3.0, -0.5), (0.95, 2.0, 0.95)), ((0.5, -3.0, -0.5), (0.95, 2.0, 0.95)),
        ((-1.5, -1.15, -0.5), (0.95, 2.3, 0.95)), ((1.5, -1.15, -0.5), (0.95, 2.3, 0.95)),
        ((0, 0.6, -0.5), (1.2, 1.2, 1.2)),
    ]
    mat = bpy.data.materials.new("Mannequin")
    mat.diffuse_color = (0.75, 0.72, 0.68, 1)
    out = []
    for i, (c, s) in enumerate(boxes):
        bpy.ops.mesh.primitive_cube_add(size=1)
        obj = bpy.context.active_object
        obj.name = f"Body{i}"
        obj.location = B(c)
        obj.scale = (s[0], s[2], s[1])
        obj.data.materials.append(mat)
        out.append(obj)
    floor = bpy.ops.mesh.primitive_plane_add(size=12, location=B((0, -4.0, -0.5)))
    bpy.context.active_object.data.materials.append(mat)
    return out


def render_setup():
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.show_shadows = True
    scene.render.resolution_x, scene.render.resolution_y = 700, 900
    scene.world = bpy.data.worlds.new("World")
    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.lens = 50
    return cam


def shoot(cam, eye, target, path):
    cam.location = B(eye)
    cam.rotation_euler = (B(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def build(name):
    c = CAPES[name]
    out = HERE / "build" / name
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pieces = [build_sheet(c)]
    if c.get("leaves"):
        pieces.append(build_leaves(c))
    if c["extra"] == "pauldrons":
        pieces += build_pauldrons(c)
    elif c["extra"] == "collar":
        pieces.append(build_collar(c))
    elif c["extra"] == "hood":
        pieces.append(build_hood(c))
    elif c["extra"] == "mantle":
        pieces.append(build_mantle(c))
    if c["clasps"]:
        pieces += build_clasps(c)
    bpy.ops.object.select_all(action="DESELECT")
    for p in pieces:
        p.select_set(True)
    bpy.context.view_layer.objects.active = pieces[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    obj.data.name = name
    obj.data.materials.clear()
    obj.data.materials.append(material(name))
    for poly in obj.data.polygons:
        poly.material_index = 0
        poly.use_smooth = True
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))

    # keep at most 4 influences, normalised (the sheet's are already; joins and solidify keep them)
    bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)

    arm = build_armature(c)
    obj.parent = arm
    mod = obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm

    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    # which way the sheet's outside faces: should be out of the back (Blender +Y)
    me = obj.data
    log(name, "triangles", tris, "vertices", len(me.vertices))

    cam = render_setup()
    body = mannequin()
    shoot(cam, (4.2, 1.2, 6.5), (0, -1.6, 0), out / "back.png")
    shoot(cam, (-4.5, 1.8, -6.0), (0, -1.3, -0.4), out / "front.png")
    shoot(cam, (7.5, -0.8, -0.4), (0, -1.8, -0.2), out / "side.png")
    # the swing a running wearer's cape gets (CapeAnimation.luau's numbers, roughly): each chain's bones turned
    # back about the cape's X axis, a ripple between the chains
    for pb in arm.pose.bones:
        if pb.name[0] in "LMR" and pb.name[1:].isdigit():
            k = int(pb.name[1:])
            chain = "LMR".index(pb.name[0])
            angle = math.radians((24, 12, 9, 7)[k - 1] + 5 * math.sin(k * 1.3 + chain))
            # turn the hem back (down towards +Z): about Blender +X, expressed in the bone's own rest axes
            rest = pb.bone.matrix_local.to_3x3()
            axis = rest.inverted() @ Vector((1, 0, 0))
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = Matrix.Rotation(angle, 3, axis).to_quaternion()
    bpy.context.view_layer.update()
    shoot(cam, (7.5, 0.0, 2.5), (0, -1.8, 0.6), out / "swing.png")
    for pb in arm.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
    bpy.context.view_layer.update()

    for b in body:
        bpy.data.objects.remove(b)
    for o in list(bpy.context.scene.objects):
        if o.type == "MESH" and o.name.startswith("Plane"):
            bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(filepath=str(out / f"{name}.glb"), export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=False, export_animations=False, export_skins=True,
                              export_morph=False, export_lights=False, export_cameras=False)
    xs = [v.co for v in me.vertices]
    lo = Vector((min(v.x for v in xs), min(v.y for v in xs), min(v.z for v in xs)))
    hi = Vector((max(v.x for v in xs), max(v.y for v in xs), max(v.z for v in xs)))
    size = hi - lo
    rig = {
        "cape": name, "triangles": tris, "vertices": len(me.vertices),
        "size": [round(size.x, 3), round(size.z, 3), round(size.y, 3)],  # cape space: X, Y, Z
        "min": [round(-hi.x, 3), round(lo.z, 3), round(lo.y, 3)],
        "bones": [{"name": n, "parent": p, "head": list(h), "tail": list(t)} for n, p, h, t in specs.bones(c)],
    }
    (out / "rig.json").write_text(json.dumps(rig, indent=1), encoding="utf-8")
    bpy.ops.wm.save_as_mainfile(filepath=str(out / f"{name}.blend"))
    log("done", name, rig["size"])


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in argv or list(CAPES):
        build(name)
