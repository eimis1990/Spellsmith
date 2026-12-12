"""The broken ground of a tier 5 spell's impact, in headless Blender (wiki/concepts/spell-tiers.md): fractured slabs of
ground that rise round the crater's rim and chunks of rock thrown into the air, exported for Roblox, and a rendered
preview of the whole crater with the cracks drawn by tools/vfx/impact_textures.py.

    cd assets/vfx                                    (git-ignored working folder; run impact_textures.py first)
    "<blender.exe>" -b --factory-startup --python ../../tools/vfx/impact_rocks.py
        -> out/impact/impact_rocks.fbx   six slabs (Slab1-6) and four chunks (Chunk1-4), each about 1 unit at its longest
           out/impact/rocks_preview.png  the ten pieces side by side
           out/impact/crater_preview.png a crater as the client lays it out: cracks, glow, rim slabs, flying chunks

Each piece is the convex hull of a few seeded points, so it is angular like broken stone and costs 20-60 triangles. A
slab has a flat top (the ground's own surface, which the client paints with the material and colour of what it hit)
over a tapered, wedge-like underside (the broken edge that shows when it tilts up). Seeds are fixed: the same pieces
every run. The pieces are uploaded as one model (tools/vfx/upload_impact.py) and the client scales them per impact,
so their size here does not matter, only their shape.
"""
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

OUT = Path("out/impact").resolve()


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def hull(name, points):
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    res = bmesh.ops.convex_hull(bm, input=bm.verts[:])
    unused = list({g for g in res["geom_unused"] + res["geom_interior"] if isinstance(g, bmesh.types.BMVert)})
    if unused:
        bmesh.ops.delete(bm, geom=unused, context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = False  # flat facets: broken stone, not pebbles
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    # centre on its bounds and make its longest side 1
    lo = Vector(map(min, *(v.co for v in mesh.vertices)))
    hi = Vector(map(max, *(v.co for v in mesh.vertices)))
    mid, size = (lo + hi) / 2, max(hi - lo)
    for v in mesh.vertices:
        v.co = (v.co - mid) / size
    return obj


def slab(name, seed):
    """A plate of ground: a flat, irregular top and a tapered underside."""
    rng = random.Random(seed)
    rx, ry = rng.uniform(0.45, 0.55), rng.uniform(0.3, 0.42)
    top, thick = 0.14, rng.uniform(0.22, 0.36)
    pts = []
    n = rng.randint(7, 9)
    for i in range(n):
        a = (i + rng.uniform(-0.3, 0.3)) / n * 2 * math.pi
        k = rng.uniform(0.72, 1.0)
        pts.append((rx * k * math.cos(a), ry * k * math.sin(a), top + rng.uniform(-0.012, 0.012)))
    for i in range(rng.randint(5, 7)):
        a = rng.uniform(0, 2 * math.pi)
        k = rng.uniform(0.35, 0.85)
        pts.append((rx * k * math.cos(a), ry * k * math.sin(a), top - thick * rng.uniform(0.75, 1.0)))
    return hull(name, pts)


def chunk(name, seed):
    """A lump of rock thrown into the air."""
    rng = random.Random(seed)
    sx, sy, sz = rng.uniform(0.42, 0.55), rng.uniform(0.34, 0.48), rng.uniform(0.28, 0.42)
    pts = []
    for _ in range(rng.randint(12, 16)):
        v = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized() * rng.uniform(0.7, 1.0)
        pts.append((v.x * sx, v.y * sy, v.z * sz))
    return hull(name, pts)


def unwrap(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.03)
    bpy.ops.object.mode_set(mode="OBJECT")


def pieces():
    made = [slab(f"Slab{i}", 100 + i) for i in range(1, 7)] + [chunk(f"Chunk{i}", 200 + i) for i in range(1, 5)]
    for obj in made:
        unwrap(obj)
    return made


def export(objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=str(OUT / "impact_rocks.fbx"), use_selection=True, object_types={"MESH"},
                             axis_forward="-Z", axis_up="Y", mesh_smooth_type="FACE", add_leaf_bones=False,
                             bake_anim=False)
    tris = sum(len(o.data.polygons) for o in objs)
    print(f"impact_rocks.fbx: {len(objs)} pieces, {tris} triangles")


# ------------------------------------------------------------------ preview renders

def material(name, color, rough=0.9):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = rough
    return m


def decal(name, image, size, z, emission=None):
    """A flat plane showing an image with its alpha: dark (diffuse) or glowing (emission)."""
    bpy.ops.mesh.primitive_plane_add(size=size, location=(0, 0, z))
    plane = bpy.context.active_object
    plane.name = name
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(OUT / image))
    mix = nt.nodes.new("ShaderNodeMixShader")
    clear_ = nt.nodes.new("ShaderNodeBsdfTransparent")
    if emission:
        surf = nt.nodes.new("ShaderNodeEmission")
        surf.inputs["Color"].default_value = (*emission, 1)
        surf.inputs["Strength"].default_value = 6
    else:
        surf = nt.nodes.new("ShaderNodeBsdfDiffuse")
        nt.links.new(tex.outputs["Color"], surf.inputs["Color"])
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(tex.outputs["Alpha"], mix.inputs["Fac"])
    nt.links.new(clear_.outputs["BSDF"], mix.inputs[1])
    nt.links.new(surf.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])
    plane.data.materials.append(m)
    return plane


def render_setup(path, size=(1280, 720)):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = str(path)
    scene.view_settings.view_transform = "AgX"
    world = bpy.data.worlds.new("Sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.65, 0.8, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.6
    scene.world = world
    bpy.ops.object.light_add(type="SUN", location=(10, -10, 20))
    sun = bpy.context.active_object
    sun.data.energy = 4
    sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(35))


def camera(loc, target, lens=40):
    bpy.ops.object.camera_add(location=loc)
    cam = bpy.context.active_object
    direction = Vector(target) - Vector(loc)
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    bpy.context.scene.camera = cam


def rocks_preview(objs):
    stone = material("Stone", (0.32, 0.3, 0.27))
    for i, o in enumerate(objs):
        o.data.materials.append(stone)
        o.location = ((i % 5) * 1.5 - 3, (i // 5) * -1.6, 0.5)
        o.rotation_euler = (0.35, 0.2, 0.6 + i)
    bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, 0))
    bpy.context.active_object.data.materials.append(material("Floor", (0.4, 0.42, 0.38)))
    render_setup(OUT / "rocks_preview.png", (1280, 600))
    camera((0, -7.5, 5.5), (0, -0.8, 0.3), 45)
    bpy.ops.render.render(write_still=True)


def crater_preview():
    """One crater of radius 7, as GroundBreak.luau lays it out at the moment the slabs have risen."""
    clear()
    slabs = [slab(f"Slab{i}", 100 + i) for i in range(1, 7)]
    chunks = [chunk(f"Chunk{i}", 200 + i) for i in range(1, 5)]
    grass = material("Grass", (0.18, 0.36, 0.12))
    dirt = material("Dirt", (0.3, 0.22, 0.13))
    bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0))
    bpy.context.active_object.data.materials.append(grass)
    R = 7.0
    decal("Scorch", "scorch.png", R * 2.6, 0.01)
    decal("Cracks", "crack_dark.png", R * 2.3, 0.02)
    decal("Glow", "crack_glow.png", R * 2.3, 0.03, emission=(1.0, 0.35, 0.08))
    rng = random.Random(5)
    count = 16
    for i in range(count):
        a = (i + rng.uniform(-0.25, 0.25)) / count * 2 * math.pi
        src = slabs[i % len(slabs)]
        o = src.copy()
        o.data = src.data.copy()
        bpy.context.scene.collection.objects.link(o)
        size = rng.uniform(2.2, 3.4)
        o.scale = (size, size * rng.uniform(0.8, 1.1), size)
        r = R * rng.uniform(0.78, 0.98)
        o.location = (r * math.cos(a), r * math.sin(a), size * 0.05)
        # tilted outward like ground pushed up from below, its broken edge towards the centre
        o.rotation_mode = "ZYX"
        o.rotation_euler = (0, math.radians(-rng.uniform(28, 52)), a)
        o.data.materials.append(grass if rng.random() < 0.6 else dirt)
    for i in range(8):
        src = chunks[i % len(chunks)]
        o = src.copy()
        o.data = src.data.copy()
        bpy.context.scene.collection.objects.link(o)
        s = rng.uniform(0.5, 1.1)
        o.scale = (s, s, s)
        a = rng.uniform(0, 2 * math.pi)
        o.location = (math.cos(a) * rng.uniform(2, 6), math.sin(a) * rng.uniform(2, 6), rng.uniform(2, 6))
        o.rotation_euler = (rng.uniform(0, 3), rng.uniform(0, 3), rng.uniform(0, 3))
        o.data.materials.append(dirt)
    for o in slabs + chunks:
        bpy.data.objects.remove(o)
    render_setup(OUT / "crater_preview.png")
    camera((14, -17, 11), (0, 0, 0.8), 38)
    bpy.ops.render.render(write_still=True)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    clear()
    objs = pieces()
    export(objs)
    if "--no-render" not in sys.argv:
        rocks_preview(objs)
        crater_preview()
    print("done", OUT)


main()
