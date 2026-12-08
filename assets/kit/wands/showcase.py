"""A camera, softboxes and a labelled plate, all outside the five asset collections."""
import math
from pathlib import Path

import bpy
from mathutils import Vector

from geometry import UNIT
from materials import finish, linear


def setup_showcase(scene, centers, here):
    stage = bpy.data.collections.new("Studio • camera, lights and lettering")
    scene.collection.children.link(stage)

    def obj(name, data, xyz):
        item = bpy.data.objects.new(name, data)
        stage.objects.link(item)
        item.location = xyz
        return item

    def aim(item, target):
        item.rotation_euler = (Vector(target)-item.location).to_track_quat("-Z", "Y").to_euler()

    scene.render.engine = "CYCLES"
    scene.cycles.samples = 32
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 5
    prefs = bpy.context.preferences.addons["cycles"].preferences
    # Prefer the local GPU; the scene can still render on a machine without one.
    for backend in ("METAL", "OPTIX", "HIP", "ONEAPI", "CUDA"):
        try:
            prefs.compute_device_type = backend
            prefs.refresh_devices()
        except (TypeError, RuntimeError):
            continue
        if any(d.type == backend for d in prefs.devices):
            for d in prefs.devices:
                d.use = d.type == backend
            scene.cycles.device = "GPU"
            break

    scene.render.resolution_x = 2000
    scene.render.resolution_y = 1240
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.world = bpy.data.worlds.new("Soft silver reflections")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (.58, .62, .83, 1)
    bg.inputs[1].default_value = .38

    camera = obj("Plate camera", bpy.data.cameras.new("Orthographic plate"), (.045, -15.5, 3.89))
    aim(camera, (0, 0, 1.80))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 7.88
    scene.camera = camera

    def area(name, xyz, target, color, watts, width, height):
        data = bpy.data.lights.new(name, "AREA")
        data.energy, data.color = watts, color
        data.shape, data.size, data.size_y = "RECTANGLE", width, height
        light = obj(name, data, xyz)
        aim(light, target)

    area("Large silk • upper left", (-3.7,-4.2,6.6), (0,0,1.3), (1,.83,.68), 540, 5, 3.5)
    area("Pearl strip • right", (4.8,-2.5,4.0), (0,0,1.4), (.82,.84,1), 415, 1.9, 5)
    area("Honey strip • rim", (-.6,2.1,5.1), (0,0,1.6), (1,.72,.44), 680, 6, 1.6)
    area("Silver card • front", (-.1,-5.5,2.8), (0,0,1.7), (1,.90,.96), 125, 3.7, 1.0)

    # A seamless cyclorama gives the gold a dark background even at the horizon.
    profile = [(-60, -.008), (2.1, -.008)]
    for i in range(1, 25):
        a = i * math.pi/48
        profile.append((2.1 + 2.4*math.sin(a), -.008 + 2.4*(1-math.cos(a))))
    profile.append((4.5, 30))
    mesh = bpy.data.meshes.new("Cyclorama")
    mesh.from_pydata([(x,y,z) for y,z in profile for x in (-55,55)], [],
                     [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(len(profile)-1)])
    for p in mesh.polygons:
        p.use_smooth = True
    matte = finish("Studio • midnight mulberry", "30283C", .89)
    mesh.materials.append(matte)
    obj("Seamless backdrop", mesh, (0,0,0))

    def ink(name, color):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        t = m.node_tree
        e = t.nodes.new("ShaderNodeEmission")
        e.inputs[0].default_value = (*linear(color), 1)
        t.links.new(e.outputs[0], t.nodes["Material Output"].inputs["Surface"])
        return m

    cream, brass = ink("Lettering • ivory", "FBEAD4"), ink("Lettering • champagne", "E6BC87")
    fonts = [Path("/System/Library/Fonts/Supplemental/Georgia.ttf"), Path("C:/Windows/Fonts/georgia.ttf"),
             Path("/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf")]
    serif = next((bpy.data.fonts.load(str(f)) for f in fonts if f.exists()), None)

    def in_frame(item):
        item.parent = camera
        for prop in ("visible_shadow", "visible_diffuse", "visible_glossy", "visible_transmission"):
            setattr(item, prop, False)

    def type_line(body, x, y, size, material, *, centered=False, display=False, tracking=1):
        curve = bpy.data.curves.new("Type • " + body, "FONT")
        curve.body, curve.size, curve.space_character = body, size, tracking
        curve.align_x = "CENTER" if centered else "LEFT"
        if display and serif:
            curve.font = serif
        temp = obj(body, curve, (x, y, -1.0))
        in_frame(temp)
        curve.materials.append(material)
        # Keep a portable plate when opened on a machine with different fonts.
        deps = bpy.context.evaluated_depsgraph_get()
        data = bpy.data.meshes.new_from_object(temp.evaluated_get(deps))
        item = obj(body + " • type", data, temp.location)
        in_frame(item)
        bpy.data.objects.remove(temp, do_unlink=True)
        bpy.data.curves.remove(curve)

    type_line("S P E L L S M I T H", -3.49, 2.12, .088, brass)
    type_line("Wand upgrades", -3.51, 1.71, .45, cream, display=True)
    descriptors = ("Set spark", "Bound amethyst", "Suspended focus", "Twin satellites", "Crowned star")
    for x, numeral, sub in zip(centers, ("I", "II", "III", "IV", "V"), descriptors):
        type_line("Wand " + numeral, x * UNIT, -2.024, .158, cream, centered=True, display=True)
        type_line(sub.upper(), x * UNIT, -2.183, .074, brass, centered=True, tracking=1.12)
    if serif and not serif.users:
        bpy.data.fonts.remove(serif)

    tree = bpy.data.node_groups.new("Amethyst halation", "CompositorNodeTree")
    scene.compositing_node_group = tree
    tree.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    aov = scene.view_layers[0].aovs.add()
    aov.name = "Crystal light"
    coverage = scene.view_layers[0].aovs.add()
    coverage.name, coverage.type = "Crystal coverage", "VALUE"
    source = tree.nodes.new("CompositorNodeRLayers")
    glare = tree.nodes.new("CompositorNodeGlare")
    glare.inputs["Type"].default_value = "Fog Glow"
    glare.inputs["Threshold"].default_value = .30
    glare.inputs["Strength"].default_value = 1.05
    glare.inputs["Size"].default_value = .52
    target = tree.nodes.new("NodeGroupOutput")
    add = tree.nodes.new("ShaderNodeMix")
    add.data_type = "RGBA"
    add.blend_type = "ADD"
    add.inputs[0].default_value = .72
    # Keep halation around the stone and preserve the cut's contrast inside its silhouette.
    scatter = tree.nodes.new("ShaderNodeMath")
    scatter.operation = "MULTIPLY_ADD"
    scatter.inputs[1].default_value = -.79
    scatter.inputs[2].default_value = .86
    tree.links.new(source.outputs["Crystal coverage"], scatter.inputs[0])
    tree.links.new(scatter.outputs[0], add.inputs[0])
    tree.links.new(source.outputs["Crystal light"], glare.inputs["Image"])
    tree.links.new(source.outputs["Image"], add.inputs[6])
    tree.links.new(glare.outputs["Glare"], add.inputs[7])
    tree.links.new(add.outputs[2], target.inputs["Image"])
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 94
    scene.render.filepath = "//previews/wands.jpg"
    (here / "previews").mkdir(exist_ok=True)
    for screen in bpy.data.screens:
        for area_editor in screen.areas:
            if area_editor.type == "VIEW_3D":
                space = area_editor.spaces.active
                space.region_3d.view_perspective = "CAMERA"
                space.region_3d.view_distance = 6
                space.region_3d.view_location = (0,0,1.6)
                space.overlay.show_overlays = False
                space.shading.color_type = "MATERIAL"
                space.shading.type = "MATERIAL"
                space.shading.use_scene_lights = True
                space.shading.use_scene_world = True
