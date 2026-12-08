"""Neutral front elevation with broad reflections for gold and narrow glints for diamonds."""
import bpy
from mathutils import Vector


def showcase(scene):
    stage = bpy.data.collections.new("Studio • lighting and camera")
    scene.collection.children.link(stage)

    def place(name, data, position, target):
        obj = bpy.data.objects.new(name, data)
        stage.objects.link(obj)
        obj.location = position
        obj.rotation_euler = (Vector(target)-obj.location).to_track_quat("-Z","Y").to_euler()
        return obj

    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 14
    scene.cycles.transmission_bounces = 12
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for backend in ("METAL", "OPTIX", "HIP", "ONEAPI", "CUDA"):
        try:
            prefs.compute_device_type = backend
            prefs.refresh_devices()
        except (TypeError, RuntimeError):
            continue
        if any(device.type == backend for device in prefs.devices):
            for device in prefs.devices:
                device.use = device.type == backend
            scene.cycles.device = "GPU"
            break

    scene.world = bpy.data.worlds.new("Ivory sweep and neutral studio reflections")
    scene.world.use_nodes = True
    tree = scene.world.node_tree
    grey = tree.nodes["Background"]
    grey.inputs["Color"].default_value = (.49,.48,.53,1)
    grey.inputs["Strength"].default_value = .62
    ivory = tree.nodes.new("ShaderNodeBackground")
    ivory.inputs["Color"].default_value = (1,.94,.87,1)
    ivory.inputs["Strength"].default_value = 5.2
    mix = tree.nodes.new("ShaderNodeMixShader")
    path = tree.nodes.new("ShaderNodeLightPath")
    tree.links.new(path.outputs["Is Camera Ray"], mix.inputs[0])
    tree.links.new(grey.outputs[0], mix.inputs[1])
    tree.links.new(ivory.outputs[0], mix.inputs[2])
    tree.links.new(mix.outputs[0], tree.nodes["World Output"].inputs["Surface"])

    def softbox(name, xyz, target, color, watts, width, height):
        light = bpy.data.lights.new(name, "AREA")
        light.shape = "RECTANGLE"
        light.size, light.size_y = width, height
        light.color, light.energy = color, watts
        place(name, light, xyz, target)

    softbox("Key • high left",(-5,-6,10),(-1,0,3.8),(1,.89,.76),1190,9,5)
    softbox("Fill • vertical strip",(7,-5,6),(2,0,3),(.91,.91,1),490,3.8,8)
    softbox("Rim • overhead",(-.5,2.7,9),(0,0,3.4),(1,.94,.9),1150,12,3.3)
    softbox("Catchlight",(-2,-5.5,4.2),(1,0,4),(1,.98,1),65,2.0,2.8)
    softbox("Pavilion reflection",(4,3.5,2),(0,0,4),(.85,.89,1),520,6.4,3.4)
    camera = place("Front elevation", bpy.data.cameras.new("Front elevation"),
                   (0,-21,3.73),(0,0,3.27))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 14.54
    scene.camera = camera
    scene.render.resolution_x = 2080
    scene.render.resolution_y = 1032
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Khronos PBR Neutral"

    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 95
    scene.render.filepath = "//previews/staffs.jpg"
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.region_3d.view_perspective = "CAMERA"
                space.region_3d.view_location = (0,0,3.27)
                space.region_3d.view_distance = 13
                space.overlay.show_overlays = False
                space.shading.type = "MATERIAL"
                space.shading.color_type = "MATERIAL"
