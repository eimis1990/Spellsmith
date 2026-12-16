"""Turn one of the owner's Tripo models into a rigged Roblox enemy (wiki/entities/mission-2-enemies.md).

    blender -b --factory-startup --python assets/models/mission2_enemies/build.py -- <Kind> <source .glb>

Kinds and their numbers are in specs.py. Writes assets/models/mission2_enemies/build/<Kind>/ (not committed):
  <Kind>.glb         one skinned mesh and its armature, 1 Blender unit = 1 stud, facing -Y (Roblox: -Z after import)
  color.png          the base colour, 1024 x 1024 (the source's 4K map scaled down: Roblox's limit)
  emissive.png       the glow mask for SurfaceAppearance.EmissiveMaskContent, 1024 x 1024
  glow_preview.png   the colour map dimmed, with the glowing texels at full brightness, to check the mask
  roughness.png, metalness.png   with a spec's "surface" (since 2026-12-16): what each material is, from the colour map's
                     colours (matte lava rock, glossy ice, bone, cloth, metal), for the SurfaceAppearance's maps
  normal.png         with a spec's "bake": the full-detail model's surface baked onto the light one (tangent space,
                     OpenGL, as Roblox reads it), so the relief Tripo modelled survives the decimation
  rest.png, pose.png, glow.png  renders: the model at rest, in a test pose (checks the weights), with the mask shown
  rig.json           bones, lights, triangle count and size, read by the Studio step

Steps: import; turn, scale to the height and stand on z = 0; cut away a spec's "cut" vertices (a prop a game item
replaces); keep a full-detail copy when the spec bakes; decimate to the triangle budget (Roblox allows 20,000 per mesh);
shade smooth by angle; scale the colour map; draw the glow mask from the map's colours and from regions of the body;
the roughness and metalness maps; bake the normal map; build the armature, bind with automatic weights, pin rigid pieces
to one bone, keep at most 4 influences; export. The tower's enemies (assets/models/tower_enemies) use cut, surface and
bake; Mission 2's and 3's specs have none of them and build as before.
"""
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from specs import SPECS  # noqa: E402

TEX = 1024


def log(*args):
    print("[mission2]", *args, flush=True)


def load(path, turn, height, kind):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    obj = next(o for o in bpy.context.scene.objects if o.type == "MESH")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    me = obj.data
    co = np.empty(len(me.vertices) * 3, np.float64)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    x, y = co[:, 0].copy(), co[:, 1].copy()
    co[:, 0], co[:, 1] = c * x - s * y, s * x + c * y
    lo, hi = co.min(0), co.max(0)
    k = height / (hi[2] - lo[2])
    co[:, 0] = (co[:, 0] - (lo[0] + hi[0]) / 2) * k
    co[:, 1] = (co[:, 1] - (lo[1] + hi[1]) / 2) * k
    co[:, 2] = (co[:, 2] - lo[2]) * k
    me.vertices.foreach_set("co", co.ravel())
    me.update()
    # glTF splits vertices along every UV seam: weld them, or decimation and automatic weights treat each UV island as
    # a piece of its own and the skin tears at the seams when it bends
    before = len(me.vertices)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=height * 2e-5)
    bpy.ops.object.mode_set(mode="OBJECT")
    log("welded", before, "->", len(me.vertices), "vertices")
    obj.name = me.name = kind + "Mesh"  # never a bone's name: Roblox's importer drops a bone named like the mesh
    return obj


def triangles(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def cut(obj, tests):
    """Deletes the vertices any test claims (and the faces on them): a prop modelled into the mesh that a game item takes
    the place of. A test takes the vertices' x, y and z as numpy columns and returns a boolean column."""
    me = obj.data
    co = np.empty(len(me.vertices) * 3, np.float64)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    hit = np.zeros(len(co), bool)
    for test in tests:
        hit |= np.asarray(test(co[:, 0], co[:, 1], co[:, 2]), bool)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_mode(type="VERT")
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.object.mode_set(mode="OBJECT")
    me.vertices.foreach_set("select", hit)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.delete(type="VERT")
    bpy.ops.object.mode_set(mode="OBJECT")
    log("cut", int(hit.sum()), "vertices")


def high_copy(obj):
    """A full-detail copy of the mesh, for the normal bake."""
    hi = obj.copy()
    hi.data = obj.data.copy()
    hi.name = obj.name + "High"
    bpy.context.scene.collection.objects.link(hi)
    return hi


def decimate(obj, budget):
    for attempt in range(3):
        mod = obj.modifiers.new("Decimate", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.use_collapse_triangulate = True
        mod.ratio = budget * (0.97 - 0.04 * attempt) / triangles(obj)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        if triangles(obj) <= budget:
            break
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    log("triangles", triangles(obj))


def color_image(obj):
    mat = obj.active_material
    principled = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    link = principled.inputs["Base Color"].links[0]
    source = link.from_node.image
    small = source.copy()
    small.name = "Color"
    small.scale(TEX, TEX)
    return mat, principled, small


def save_png(img, path):
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()


def hsv(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    nz = d > 1e-6
    rm = nz & (mx == r)
    gm = nz & (mx == g) & ~rm
    bm = nz & ~rm & ~gm
    h[rm] = (60 * ((g - b)[rm] / d[rm])) % 360
    h[gm] = 60 * ((b - r)[gm] / d[gm]) + 120
    h[bm] = 60 * ((r - g)[bm] / d[bm]) + 240
    s = np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0)
    return h, s, mx


def raster(mask, tris, value):
    """Fills UV triangles (pixel coordinates, Blender's bottom-up rows) with value, keeping the larger."""
    H, W = mask.shape
    for t in tris:
        x0, y0 = np.floor(t.min(0)).astype(int) - 1
        x1, y1 = np.ceil(t.max(0)).astype(int) + 1
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, W - 1), min(y1, H - 1)
        if x1 < x0 or y1 < y0:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        (ax, ay), (bx, by), (cx, cy) = t
        den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(den) < 1e-9:
            continue
        l1 = ((by - cy) * (xs - cx) + (cx - bx) * (ys - cy)) / den
        l2 = ((cy - ay) * (xs - cx) + (ax - cx) * (ys - cy)) / den
        inside = (l1 >= -0.08) & (l2 >= -0.08) & (1 - l1 - l2 >= -0.08)
        block = mask[y0:y1 + 1, x0:x1 + 1]
        block[inside] = np.maximum(block[inside], value)


def grow(mask, steps):
    for _ in range(steps):
        m = mask.copy()
        m[1:, :] = np.maximum(m[1:, :], mask[:-1, :])
        m[:-1, :] = np.maximum(m[:-1, :], mask[1:, :])
        m[:, 1:] = np.maximum(m[:, 1:], mask[:, :-1])
        m[:, :-1] = np.maximum(m[:, :-1], mask[:, 1:])
        mask = m
    return mask


def blur(mask):
    m = mask.copy()
    m[1:-1, 1:-1] = (mask[1:-1, 1:-1] * 4 + mask[:-2, 1:-1] + mask[2:, 1:-1] + mask[1:-1, :-2] + mask[1:-1, 2:]) / 8
    return m


def glow_mask(obj, color, spec):
    px = np.empty(TEX * TEX * 4, np.float32)
    color.pixels.foreach_get(px)
    rgb = px.reshape(TEX, TEX, 4)[..., :3]
    h, s, v = hsv(rgb)
    mask = np.zeros((TEX, TEX), np.float32)
    for rule in spec["glow"]["colors"]:
        (h0, h1), (s0, s1), (v0, v1) = rule["h"], rule["s"], rule["v"]
        hit = (h >= h0) & (h <= h1) & (s >= s0) & (s <= s1) & (v >= v0) & (v <= v1)
        mask = np.maximum(mask, hit * rule["value"])
    me = obj.data
    uv = me.uv_layers.active.data
    for rule in spec["glow"]["regions"]:
        tris = []
        for poly in me.polygons:
            if rule["test"](tuple(poly.center), tuple(poly.normal)):
                tris.append([tuple(uv[i].uv) for i in poly.loop_indices][:3])
        if tris:
            raster(mask, np.array(tris) * TEX, rule["value"])
        log("glow region faces", len(tris))
    mask = blur(grow(mask, 2))
    log("glowing texels", round(float((mask > 0.25).mean()) * 100, 2), "%")
    glow_mask.rgb = rgb
    img = bpy.data.images.new("Emissive", TEX, TEX, alpha=False)
    out = np.ones((TEX, TEX, 4), np.float32)
    out[..., 0] = out[..., 1] = out[..., 2] = mask
    img.pixels.foreach_set(out.ravel())
    preview = bpy.data.images.new("GlowPreview", TEX, TEX, alpha=False)
    look = np.ones((TEX, TEX, 4), np.float32)
    look[..., :3] = rgb * (0.28 + 0.72 * mask[..., None])
    preview.pixels.foreach_set(look.ravel())
    return img, preview


def surface_maps(rgb, mask, rules):
    """The roughness and metalness maps (since 2026-12-16): each texel's material from its colour (hue in degrees,
    saturation and value 0..1), the first rule that takes it; glowing texels (the glow mask) get rules["glow"]. The
    colour's fine detail roughens or smooths it a little, so a surface is not one flat value."""
    h, s, v = hsv(rgb)
    rough = np.full(h.shape, rules["default"][0], np.float32)
    metal = np.full(h.shape, rules["default"][1], np.float32)
    taken = np.zeros(h.shape, bool)
    for rule in rules["rules"]:
        (h0, h1), (s0, s1), (v0, v1) = rule["h"], rule["s"], rule["v"]
        hit = ~taken & (h >= h0) & (h <= h1) & (s >= s0) & (s <= s1) & (v >= v0) & (v <= v1)
        rough[hit], metal[hit] = rule["rough"], rule["metal"]
        taken |= hit
    if "glow" in rules:
        lit = mask > 0.35
        rough[lit], metal[lit] = rules["glow"]
    lum = rgb.mean(-1)
    local = lum.copy()
    for _ in range(6):
        local = blur(local)
    rough = np.clip(rough + (local - lum) * rules.get("detail", 0.5), 0.04, 1.0)
    log("surface: rough", round(float(rough.mean()), 3), "metal", round(float(metal.mean()), 3),
        "texels by rule", round(float(taken.mean()) * 100, 1), "%")
    images = []
    for name, data in (("Roughness", rough), ("Metalness", metal)):
        img = bpy.data.images.new(name, TEX, TEX, alpha=False)
        out = np.ones((TEX, TEX, 4), np.float32)
        out[..., 0] = out[..., 1] = out[..., 2] = data
        img.pixels.foreach_set(out.ravel())
        images.append(img)
    return images


def gpu():
    """Cycles on the graphics card when there is one (OptiX, then CUDA), else the processor."""
    scene = bpy.context.scene
    try:
        prefs = bpy.context.preferences.addons["cycles"].preferences
        for kind in ("OPTIX", "CUDA", "HIP"):
            try:
                prefs.compute_device_type = kind
            except TypeError:
                continue
            prefs.get_devices()
            found = [d for d in prefs.devices if d.type == kind]
            if found:
                for d in prefs.devices:
                    d.use = d.type == kind
                scene.cycles.device = "GPU"
                return kind
    except Exception as err:  # noqa: BLE001
        log("no GPU for the bake:", err)
    scene.cycles.device = "CPU"
    return "CPU"


def bake_normals(lo, hi, spec, mat):
    """The full-detail copy's surface baked onto the light mesh's UVs as a tangent-space normal map (Blender bakes OpenGL,
    +Y up, which is what Roblox reads)."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    device = gpu()
    scene.cycles.samples = 1
    img = bpy.data.images.new("Normal", TEX, TEX, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    node = mat.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = img
    mat.node_tree.nodes.active = node
    bpy.ops.object.select_all(action="DESELECT")
    hi.select_set(True)
    lo.select_set(True)
    bpy.context.view_layer.objects.active = lo
    bake = scene.render.bake
    bake.use_selected_to_active = True
    bake.cage_extrusion = spec["height"] * 0.012
    bake.max_ray_distance = spec["height"] * 0.04
    bake.normal_space = "TANGENT"
    bake.margin = 8
    bpy.ops.object.bake(type="NORMAL")
    mat.node_tree.nodes.remove(node)
    tame_normals(img)
    log("normal baked on", device)
    return img


def tame_normals(img):
    """Softens a baked normal map's misses: where a ray hit a neighbouring spike instead of the surface under it, the
    normal tilts past 70 degrees and would show as a dark or bright blotch. Steep normals are pulled back towards the
    surface's own, every normal a little (0.9), and the map is renormalised."""
    px = np.empty(TEX * TEX * 4, np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(TEX, TEX, 4)
    n = px[..., :3] * 2 - 1
    keep = np.clip((n[..., 2] - 0.15) / 0.35, 0, 1)
    xy = n[..., :2] * (0.9 * (0.3 + 0.7 * keep))[..., None]
    length = np.sqrt((xy ** 2).sum(-1))
    over = length > 0.98
    xy[over] *= (0.98 / length[over])[:, None]
    z = np.sqrt(np.clip(1 - (xy ** 2).sum(-1), 0, 1))
    px[..., 0], px[..., 1], px[..., 2] = xy[..., 0] * 0.5 + 0.5, xy[..., 1] * 0.5 + 0.5, z * 0.5 + 0.5
    img.pixels.foreach_set(px.ravel())
    log("normals: steep texels tamed", round(float((keep < 1).mean()) * 100, 2), "%")


def build_armature(spec):
    data = bpy.data.armatures.new("Rig")
    arm = bpy.data.objects.new("Rig", data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for name, parent, head, tail in spec["bones"]:
        eb = data.edit_bones.new(name)
        eb.head, eb.tail, eb.roll = Vector(head), Vector(tail), 0
        eb.use_deform = name != "Root"
    for name, parent, _, _ in spec["bones"]:
        if parent:
            data.edit_bones[name].parent = data.edit_bones[parent]
            data.edit_bones[name].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def segment_distance(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.dot(ab)))
    return (p - (a + ab * t)).length


def islands(me):
    """Connected pieces of the mesh, as a list of vertex index lists."""
    parent = list(range(len(me.vertices)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for e in me.edges:
        a, b = find(e.vertices[0]), find(e.vertices[1])
        if a != b:
            parent[a] = b
    groups = {}
    for i in range(len(parent)):
        groups.setdefault(find(i), []).append(i)
    return list(groups.values())


def vertex_colors(me, rgb):
    """The colour map's (hue, saturation, value) under each vertex, from its first face corner's UV."""
    uv = np.empty(len(me.loops) * 2, np.float32)
    me.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    vert = np.empty(len(me.loops), np.int64)
    me.loops.foreach_get("vertex_index", vert)
    first = np.zeros((len(me.vertices), 2), np.float32)
    first[vert[::-1]] = uv[::-1]
    px = np.clip((first * TEX).astype(int), 0, TEX - 1)
    h, s, v = hsv(rgb[px[:, 1], px[:, 0]])
    return list(zip(h.tolist(), s.tolist(), v.tolist()))


def bind(obj, arm, spec, rgb):
    """Automatic weights; then small loose pieces (spikes, gems, eyes: Tripo models them as separate shells) copy the
    weights of the nearest point of the body, so they move with the skin under them; vertices left without weights get
    the nearest bone; the spec's rigid pieces are pinned to one bone; at most 4 influences, normalised."""
    from mathutils.kdtree import KDTree

    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    me = obj.data
    groups = {g.name: g for g in obj.vertex_groups}
    for name, _, _, _ in spec["bones"]:
        if name != "Root" and name not in groups:
            groups[name] = obj.vertex_groups.new(name=name)
    index = {g.index: g.name for g in obj.vertex_groups}
    segments = {name: (Vector(h), Vector(t)) for name, _, h, t in spec["bones"] if name != "Root"}

    def weights(v):
        return {index[g.group]: g.weight for g in v.groups if g.weight > 1e-4}

    def assign(i, w):
        v = me.vertices[i]
        for g in list(v.groups):
            groups[index[g.group]].remove([i])
        for name, value in w.items():
            groups[name].add([i], value, "REPLACE")

    pieces = sorted(islands(me), key=len, reverse=True)
    # the body: the largest pieces that together hold 80 % of the vertices (and any piece of 4 % or more)
    big, held = set(), 0
    for n, piece in enumerate(pieces):
        if held < 0.8 * len(me.vertices) or len(piece) >= 0.04 * len(me.vertices):
            big.add(n)
            held += len(piece)
    log("pieces", len(pieces), "largest", [len(x) for x in pieces[:8]], "body pieces", len(big))
    body = [i for n in big for i in pieces[n]]
    tree = KDTree(len(body))
    for i in body:
        tree.insert(me.vertices[i].co, i)
    tree.balance()
    loose = 0
    for n, piece in enumerate(pieces):
        if n in big:
            continue
        centre = sum((me.vertices[i].co for i in piece), Vector()) / len(piece)
        _, nearest, _ = tree.find(centre)
        w = weights(me.vertices[nearest])
        if w:
            for i in piece:
                assign(i, w)
            loose += 1
    orphans, pinned = 0, 0
    colors = vertex_colors(me, rgb)
    for v in me.vertices:
        p = v.co
        rigid = next((bone for bone, test in spec["rigid"] if test((p.x, p.y, p.z), colors[v.index])), None)
        if rigid:
            pinned += 1
            assign(v.index, {rigid: 1.0})
        elif sum(weights(v).values()) < 1e-4:
            orphans += 1
            assign(v.index, {min(segments, key=lambda n: segment_distance(p, *segments[n])): 1.0})
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.ops.object.vertex_group_clean(group_select_mode="ALL", limit=0.02)
    bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
    log("weights: pieces", len(pieces), "loose pieces moved with the body", loose, "pinned", pinned, "orphans", orphans)
    return orphans


def render_setup(spec):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.render.resolution_x = scene.render.resolution_y = 900
    scene.world = bpy.data.worlds.new("World")
    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    hgt = spec["height"]
    target = Vector((0, 0, hgt * 0.5))
    cam.location = target + Vector((0.75, -1.0, 0.35)).normalized() * hgt * 2.6
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 50


def render(path):
    bpy.context.scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def main(specs=SPECS, here=HERE):
    """Builds the kind named after "--" from its source GLB. Mission 3's build.py calls this with its own specs and folder."""
    argv = sys.argv[sys.argv.index("--") + 1:]
    kind, source = argv[0], Path(argv[1])
    spec = specs[kind]
    out = here / "build" / kind
    out.mkdir(parents=True, exist_ok=True)

    obj = load(source, spec["turn"], spec["height"], kind)
    if spec.get("cut"):
        cut(obj, spec["cut"])
    hi = high_copy(obj) if spec.get("bake") else None
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    decimate(obj, spec["triangles"])
    mat, principled, color = color_image(obj)
    save_png(color, out / "color.png")
    emissive, preview = glow_mask(obj, color, spec)
    save_png(emissive, out / "emissive.png")
    save_png(preview, out / "glow_preview.png")
    if spec.get("surface"):
        mask = np.empty(TEX * TEX * 4, np.float32)
        emissive.pixels.foreach_get(mask)
        rough, metal = surface_maps(glow_mask.rgb, mask.reshape(TEX, TEX, 4)[..., 0], spec["surface"])
        save_png(rough, out / "roughness.png")
        save_png(metal, out / "metalness.png")
    if hi:
        save_png(bake_normals(obj, hi, spec, mat), out / "normal.png")
        bpy.data.objects.remove(hi, do_unlink=True)
        bpy.context.view_layer.objects.active = obj

    # export only the scaled colour map: Studio gets the glow mask as its own image (SurfaceAppearance)
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = color
    for socket in list(principled.inputs):
        for link in list(socket.links):
            mat.node_tree.links.remove(link)
    mat.node_tree.links.new(tex.outputs["Color"], principled.inputs["Base Color"])
    principled.inputs["Metallic"].default_value = 0
    principled.inputs["Roughness"].default_value = 0.85

    arm = build_armature(spec)
    orphans = bind(obj, arm, spec, glow_mask.rgb)

    render_setup(spec)
    render(out / "rest.png")
    for name, (rx, ry, rz) in spec["pose"].items():
        pb = arm.pose.bones[name]
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (math.radians(rx), math.radians(ry), math.radians(rz))
    bpy.context.view_layer.update()
    render(out / "pose.png")
    for pb in arm.pose.bones:
        pb.rotation_euler = (0, 0, 0)
    mat.node_tree.nodes.active = tex
    tex.image = preview
    render(out / "glow.png")
    tex.image = color

    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(filepath=str(out / f"{kind}.glb"), export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=False, export_animations=False, export_skins=True,
                              export_morph=False, export_lights=False, export_cameras=False)
    co = np.empty(len(obj.data.vertices) * 3)
    obj.data.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    rig = {
        "kind": kind, "triangles": triangles(obj), "vertices": len(obj.data.vertices), "orphans": orphans,
        "size": [round(float(v), 3) for v in co.max(0) - co.min(0)],
        "bones": [{"name": n, "parent": p, "head": list(h), "tail": list(t)} for n, p, h, t in spec["bones"]],
        "lights": [{"name": n, "bone": b, "at": list(at), "color": list(c), "range": r, "brightness": br}
                   for n, b, at, c, r, br in spec["lights"]],
    }
    (out / "rig.json").write_text(json.dumps(rig, indent=1), encoding="utf-8")
    bpy.ops.wm.save_as_mainfile(filepath=str(out / f"{kind}.blend"))
    log("done", kind, rig["triangles"], "triangles", rig["size"])


if __name__ == "__main__":
    main()
