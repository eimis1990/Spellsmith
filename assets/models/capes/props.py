"""The capes' moving parts (wiki/entities/wizard-capes.md): small meshes the client turns and orbits round the higher
tiers' capes (Capes.luau, CapeLooks.luau). Headless Blender:

    blender -b --factory-startup --python assets/models/capes/props.py

Writes assets/models/capes/build/Props/Props.glb (not committed) and a render, props.png. Six meshes, each centred on
the point it turns about, lying in Roblox's XY plane and facing +Z (as Roblox's import turns Blender (x, y, z) into
(-x, z, y), they are written as Blender (-X, Z, Y)):
  Star       a five-point star, 1 across, 0.18 thick, bevelled faces (the Astral Mantle's orbiting stars)
  Gear       a gear of 12 teeth, 1 across, 0.14 thick, with an axle hole and four spokes (the Chrono Mantle)
  Shard      a crystal, 1 long along Y, six-sided, pointed both ends (the Holo Mantle's floating prisms)
  Dial       a ring 1 across with 12 raised hour blocks (the Chrono Mantle's halo)
  HandLong, HandShort   clock hands, pivot at the origin, pointing up +Y, 0.5 and 0.34 long
No textures: Studio colours them (studio/build_cape_fx.luau).
"""
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
OUT = HERE / "build" / "Props"


def B(x, y, z):
    return Vector((-x, z, y))


def prism(name, outline, thick, bevel=0.0):
    """An extruded polygon in the XY plane (Roblox), centred on z = 0; bevel lifts the front and back faces' middles."""
    bm = bmesh.new()
    n = len(outline)
    front = [bm.verts.new(B(x, y, thick / 2)) for x, y in outline]
    back = [bm.verts.new(B(x, y, -thick / 2)) for x, y in outline]
    mx = sum(x for x, _ in outline) / n
    my = sum(y for _, y in outline) / n
    cf = bm.verts.new(B(mx, my, thick / 2 + bevel))  # each face fans from the polygon's own middle
    cb = bm.verts.new(B(mx, my, -thick / 2 - bevel))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((front[i], front[j], back[j], back[i]))
        bm.faces.new((cf, front[i], front[j]))
        bm.faces.new((cb, back[j], back[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def ring_solid(name, outer_pts, inner_pts, thick):
    """A flat ring between two closed outlines of the same count, extruded along Z."""
    bm = bmesh.new()
    n = len(outer_pts)
    of = [bm.verts.new(B(x, y, thick / 2)) for x, y in outer_pts]
    ob = [bm.verts.new(B(x, y, -thick / 2)) for x, y in outer_pts]
    inf = [bm.verts.new(B(x, y, thick / 2)) for x, y in inner_pts]
    inb = [bm.verts.new(B(x, y, -thick / 2)) for x, y in inner_pts]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((of[i], of[j], inf[j], inf[i]))
        bm.faces.new((ob[j], ob[i], inb[i], inb[j]))
        bm.faces.new((of[j], of[i], ob[i], ob[j]))
        bm.faces.new((inf[i], inf[j], inb[j], inb[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def star():
    pts = []
    for i in range(10):
        a = math.pi / 2 + i * math.pi / 5
        r = 0.5 if i % 2 == 0 else 0.21
        pts.append((math.cos(a) * r, math.sin(a) * r))
    return prism("Star", pts, 0.1, bevel=0.06)


def gear():
    outer, inner = [], []
    teeth, steps = 12, 96
    for k in range(steps):
        a = k / steps * 2 * math.pi
        phase = (a / (2 * math.pi) * teeth) % 1.0
        tooth = 1.0 if 0.15 < phase < 0.55 else 0.0
        outer.append((math.cos(a) * (0.41 + 0.09 * tooth), math.sin(a) * (0.41 + 0.09 * tooth)))
        inner.append((math.cos(a) * 0.08, math.sin(a) * 0.08))
    g = ring_solid("Gear", outer, inner, 0.14)
    # a raised rim and hub as a second, thinner ring each
    rim_o = [(math.cos(k / 64 * 2 * math.pi) * 0.38, math.sin(k / 64 * 2 * math.pi) * 0.38) for k in range(64)]
    rim_i = [(math.cos(k / 64 * 2 * math.pi) * 0.3, math.sin(k / 64 * 2 * math.pi) * 0.3) for k in range(64)]
    rim = ring_solid("GearRim", rim_o, rim_i, 0.2)
    hub_o = [(math.cos(k / 32 * 2 * math.pi) * 0.15, math.sin(k / 32 * 2 * math.pi) * 0.15) for k in range(32)]
    hub_i = [(math.cos(k / 32 * 2 * math.pi) * 0.08, math.sin(k / 32 * 2 * math.pi) * 0.08) for k in range(32)]
    hub = ring_solid("GearHub", hub_o, hub_i, 0.22)
    spokes = []
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        w = 0.035
        pts = [(c * 0.14 - s * w, s * 0.14 + c * w), (c * 0.32 - s * w, s * 0.32 + c * w),
               (c * 0.32 + s * w, s * 0.32 - c * w), (c * 0.14 + s * w, s * 0.14 - c * w)]
        spokes.append(prism(f"Spoke{k}", pts, 0.12))
    # the plate between rim and hub is cut away: only rim, spokes and hub stay over the gear ring's inner part
    return join([g, rim, hub] + spokes, "Gear")


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    obj.data.name = name
    return obj


def shard():
    bm = bmesh.new()
    ring = [bm.verts.new(B(math.cos(k / 6 * 2 * math.pi) * 0.17, (0.08 if k % 2 else -0.06),
                           math.sin(k / 6 * 2 * math.pi) * 0.17)) for k in range(6)]
    top = bm.verts.new(B(0, 0.5, 0))
    bottom = bm.verts.new(B(0, -0.5, 0))
    for k in range(6):
        j = (k + 1) % 6
        bm.faces.new((top, ring[k], ring[j]))
        bm.faces.new((bottom, ring[j], ring[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("Shard")
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new("Shard", me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def dial():
    n = 96
    outer = [(math.cos(k / n * 2 * math.pi) * 0.5, math.sin(k / n * 2 * math.pi) * 0.5) for k in range(n)]
    inner = [(math.cos(k / n * 2 * math.pi) * 0.44, math.sin(k / n * 2 * math.pi) * 0.44) for k in range(n)]
    parts = [ring_solid("DialRing", outer, inner, 0.05)]
    for k in range(12):
        a = k / 12 * 2 * math.pi
        c, s = math.cos(a), math.sin(a)
        long_ = 0.07 if k % 3 == 0 else 0.045
        w = 0.022 if k % 3 == 0 else 0.014
        r0, r1 = 0.43 - long_, 0.47
        pts = [(c * r0 - s * w, s * r0 + c * w), (c * r1 - s * w, s * r1 + c * w),
               (c * r1 + s * w, s * r1 - c * w), (c * r0 + s * w, s * r0 - c * w)]
        parts.append(prism(f"Hour{k}", pts, 0.08))
    return join(parts, "Dial")


def hand(name, length, width):
    pts = [(0, length), (width * 0.9, length * 0.72), (width * 0.5, 0.0), (0, -length * 0.18),
           (-width * 0.5, 0.0), (-width * 0.9, length * 0.72)]
    return prism(name, pts, 0.03, bevel=0.01)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    OUT.mkdir(parents=True, exist_ok=True)
    objs = [star(), gear(), shard(), dial(), hand("HandLong", 0.5, 0.06), hand("HandShort", 0.34, 0.075)]
    for o in objs:
        for p in o.data.polygons:
            p.use_smooth = False
    # a look at them, side by side
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x, scene.render.resolution_y = 1200, 300
    scene.world = bpy.data.worlds.new("World")
    shown = []
    for i, o in enumerate(objs):
        c = o.copy()
        c.data = o.data.copy()
        c.location = Vector((-(i - 2.5) * 1.3, 0, 0))
        scene.collection.objects.link(c)
        shown.append(c)
    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 8.2
    cam.location = Vector((0, 6, 0.6))
    cam.rotation_euler = (Vector((0, 0, 0)) - cam.location).to_track_quat("-Z", "Z").to_euler()
    scene.render.filepath = str(OUT / "props.png")
    bpy.ops.render.render(write_still=True)
    for c in shown:
        bpy.data.objects.remove(c)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT / "Props.glb"), export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=True, export_animations=False)
    for o in objs:
        print("[props]", o.name, len(o.data.polygons), "faces")


main()
