"""The mesh pieces of the mythic spells' big effects (wiki/entities/mythic-effects.md), in headless Blender.

    cd assets/vfx                                    (git-ignored working folder)
    "<blender.exe>" -b --factory-startup --python ../../tools/vfx/mythic_meshes.py
        -> out/mythic/mythic_meshes.fbx   the pieces, each standing along Blender's +Z (Roblox's +Y), about 1 unit tall
           out/mythic/meshes_preview.png  the pieces side by side (add --no-render to skip it)

  Spike     a hexagonal crystal tapering to a point: ice lances, a cage's bars, frost
  Lance     a long four-sided diamond: a lance's head, thrown shards
  Thorn     a curved, tapering spire with three barbs: briars
  Spire     a jagged spire of rock: a fissure's eruptions
  Star      a four-pointed star with a little depth: comets and sparkles
  Torus     a thin ring: a black hole's disc, halos
  Blade     a flat crescent with a ridge: arcs of wind
  Funnel    an open cone, narrow at the foot: a tornado's body (drawn from both sides)

The client (Spectacle.luau) sizes, colours and moves them; they carry no texture (a Decal or Texture on a MeshPart did
not draw in this place, 2026-12-14), only a material and a colour. Seeds are fixed. tools/vfx/upload_mythic.py uploads
the FBX as one Model, which studio/build_mythic.luau loads into ReplicatedStorage.SpellsmithMythic.Meshes.
"""
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

OUT = Path("out/mythic").resolve()


def link(name, bm, smooth=False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = smooth
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def hull(name, points):
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    res = bmesh.ops.convex_hull(bm, input=bm.verts[:])
    unused = list({g for g in res["geom_unused"] + res["geom_interior"] if isinstance(g, bmesh.types.BMVert)})
    if unused:
        bmesh.ops.delete(bm, geom=unused, context="VERTS")
    return link(name, bm)


def rings(name, levels, sides, smooth=False, cap_top=True, cap_bottom=True, twist=0.0):
    """A column of rings. levels: [(z, radius, (x, y) offset)]; a radius of 0 is a point."""
    bm = bmesh.new()
    rows = []
    for i, (z, radius, off) in enumerate(levels):
        if radius <= 1e-6:
            rows.append([bm.verts.new((off[0], off[1], z))])
        else:
            row = []
            for s in range(sides):
                a = s / sides * 2 * math.pi + twist * i
                row.append(bm.verts.new((off[0] + math.cos(a) * radius, off[1] + math.sin(a) * radius, z)))
            rows.append(row)
    for a, b in zip(rows, rows[1:]):
        if len(a) == 1 and len(b) == 1:
            continue
        for s in range(sides):
            n = (s + 1) % sides
            if len(a) == 1:
                bm.faces.new((a[0], b[s], b[n]))
            elif len(b) == 1:
                bm.faces.new((a[s], a[n], b[0]))
            else:
                bm.faces.new((a[s], a[n], b[n], b[s]))
    if cap_bottom and len(rows[0]) > 1:
        bm.faces.new(list(reversed(rows[0])))
    if cap_top and len(rows[-1]) > 1:
        bm.faces.new(rows[-1])
    return link(name, bm, smooth)


def spike():
    rng = random.Random(31)
    j = lambda: (rng.uniform(-0.012, 0.012), rng.uniform(-0.012, 0.012))
    return rings("Spike", [(0, 0.15, (0, 0)), (0.12, 0.19, j()), (0.58, 0.17, j()), (0.86, 0.085, j()), (1, 0, (0.01, 0.0))], 6)


def lance():
    return rings("Lance", [(0, 0, (0, 0)), (0.26, 0.105, (0, 0)), (1, 0, (0, 0))], 4, twist=0.0)


def thorn():
    rng = random.Random(32)
    levels = []
    for i in range(8):
        t = i / 7
        z = t
        bend = 0.26 * t * t
        radius = 0.15 * (1 - t) ** 0.85 + (0.035 if i == 0 else 0)
        levels.append((z, radius if i < 7 else 0, (bend, 0.0)))
    body = rings("Thorn", levels, 7)
    # three barbs, each a small four-sided spike leaning up and out from the stem
    bm = bmesh.new()
    bm.from_mesh(body.data)
    for h, angle in ((0.26, 1.9), (0.45, -1.7), (0.63, 0.5)):
        base = Vector((0.26 * h * h, 0, h))
        out = Vector((math.cos(angle), math.sin(angle), 0.55)).normalized()
        side = out.cross(Vector((0, 0, 1))).normalized()
        up = side.cross(out).normalized()
        r, length = 0.04 * (1 - h * 0.5), 0.2 * (1 - h * 0.4)
        start = base + out * 0.06 * (1 - h)
        ring = [bm.verts.new(start + side * r), bm.verts.new(start + up * r), bm.verts.new(start - side * r), bm.verts.new(start - up * r)]
        tip = bm.verts.new(start + out * length + Vector((0, 0, rng.uniform(0.0, 0.03))))
        for k in range(4):
            bm.faces.new((ring[k], ring[(k + 1) % 4], tip))
    bm.to_mesh(body.data)
    bm.free()
    for poly in body.data.polygons:
        poly.use_smooth = False
    return body


def spire():
    rng = random.Random(33)
    pts = []
    for z, radius, n in ((0, 0.3, 7), (0.3, 0.27, 7), (0.62, 0.17, 6), (0.86, 0.08, 5)):
        for i in range(n):
            a = (i + rng.uniform(-0.3, 0.3)) / n * 2 * math.pi
            k = rng.uniform(0.7, 1.0)
            pts.append((math.cos(a) * radius * k + 0.05 * z, math.sin(a) * radius * k, z + rng.uniform(-0.03, 0.03) * (z > 0)))
    pts.append((0.08, 0.02, 1.0))
    return hull("Spire", pts)


def star():
    bm = bmesh.new()
    tip, inner, depth = 0.5, 0.13, 0.075
    outline = []
    for i in range(8):
        a = i * math.pi / 4
        r = tip if i % 2 == 0 else inner * math.sqrt(2)
        outline.append(bm.verts.new((math.cos(a) * r, 0, math.sin(a) * r + 0.5)))
    front, back = bm.verts.new((0, -depth, 0.5)), bm.verts.new((0, depth, 0.5))
    for i in range(8):
        a, b = outline[i], outline[(i + 1) % 8]
        bm.faces.new((a, b, front))
        bm.faces.new((b, a, back))
    return link("Star", bm)


def torus():
    bpy.ops.mesh.primitive_torus_add(major_radius=0.5, minor_radius=0.035, major_segments=40, minor_segments=8, location=(0, 0, 0))
    obj = bpy.context.active_object
    obj.name = "Torus"
    obj.data.name = "Torus"
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return obj


def blade():
    """A crescent lying flat (in XY), 1 across, with a ridge along its middle: thick at the heart, sharp at the edges."""
    bm = bmesh.new()
    n, outer, span = 18, 0.5, math.radians(150)
    out_row, in_row, top, bottom = [], [], [], []
    for i in range(n + 1):
        t = i / n
        a = -span / 2 + span * t
        width = 0.16 * math.sin(math.pi * t) ** 0.8  # nothing at the tips
        ro, ri = outer, outer - width
        out_row.append(bm.verts.new((math.cos(a) * ro, math.sin(a) * ro, 0)))
        in_row.append(bm.verts.new((math.cos(a) * ri, math.sin(a) * ri, 0)) if 0 < i < n else out_row[-1])
        rm = (ro + ri) / 2
        thick = 0.022 * math.sin(math.pi * t)
        top.append(bm.verts.new((math.cos(a) * rm, math.sin(a) * rm, thick)) if 0 < i < n else out_row[-1])
        bottom.append(bm.verts.new((math.cos(a) * rm, math.sin(a) * rm, -thick)) if 0 < i < n else out_row[-1])
    for i in range(n):
        for a_row, b_row in ((out_row, top), (top, in_row), (in_row, bottom), (bottom, out_row)):
            quad = [a_row[i], a_row[i + 1], b_row[i + 1], b_row[i]]
            unique = []
            for v in quad:
                if v not in unique:
                    unique.append(v)
            if len(unique) >= 3:
                bm.faces.new(unique)
    return link("Blade", bm)


def funnel():
    levels = [(0, 0.1, (0, 0)), (0.25, 0.2, (0.015, 0)), (0.5, 0.31, (0.0, 0.02)), (0.75, 0.42, (-0.015, 0)), (1, 0.5, (0, 0))]
    return rings("Funnel", levels, 24, smooth=True, cap_top=False, cap_bottom=False, twist=0.18)


def export(objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=str(OUT / "mythic_meshes.fbx"), use_selection=True, object_types={"MESH"},
                             axis_forward="-Z", axis_up="Y", mesh_smooth_type="FACE", add_leaf_bones=False,
                             bake_anim=False)
    for o in objs:
        lo = Vector(map(min, *(v.co for v in o.data.vertices)))
        hi = Vector(map(max, *(v.co for v in o.data.vertices)))
        print(f"  {o.name:7s} {len(o.data.polygons):4d} triangles, size {tuple(round(c, 3) for c in hi - lo)}")
    print(f"mythic_meshes.fbx: {len(objs)} pieces, {sum(len(o.data.polygons) for o in objs)} triangles")


def preview(objs):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "SINGLE"
    scene.display.shading.single_color = (0.75, 0.85, 1.0)
    scene.display.shading.show_cavity = True
    scene.render.resolution_x, scene.render.resolution_y = 1600, 520
    scene.render.filepath = str(OUT / "meshes_preview.png")
    for i, o in enumerate(objs):
        o.location = (i * 1.25 - (len(objs) - 1) * 0.625, 0, 0)
        if o.name in ("Torus", "Blade"):
            o.rotation_euler = (math.radians(62), 0, 0)
            o.location.z = 0.5
    bpy.ops.object.camera_add(location=(0, -9.5, 1.6))
    cam = bpy.context.active_object
    cam.rotation_euler = (Vector((0, 0, 0.5)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 60
    scene.camera = cam
    world = bpy.data.worlds.new("Back")
    scene.world = world
    world.color = (0.05, 0.05, 0.09)
    bpy.ops.render.render(write_still=True)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = [spike(), lance(), thorn(), spire(), star(), torus(), blade(), funnel()]
    export(objs)
    if "--no-render" not in sys.argv:
        preview(objs)
    print("done", OUT)


main()
