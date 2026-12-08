"""Build the editable Forest Path model library and its optional review renders."""

from pathlib import Path

import bpy
import numpy as np
from crystal_crab import guardian
from enemy_shapes import Enemy, finishes, golem, slime
from materials import finish, png
from studio_export import studio_export, write_manifest
from mathutils import Vector


def export_model(enemy, path):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in enemy.collection.objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(path),
        use_selection=True,
        export_format="GLB",
        export_animations=False,
        export_lights=False,
        export_cameras=False,
    )


def studio(scene):
    stage = bpy.data.collections.new("Studio • camera, floor and softboxes")
    scene.collection.children.link(stage)

    def place(name, data):
        obj = bpy.data.objects.new(name, data)
        stage.objects.link(obj)
        return obj

    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Khronos PBR Neutral"
    scene.world = bpy.data.worlds.new("Soft warm studio")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.82, 0.85, 0.94, 1)
    bg.inputs["Strength"].default_value = 0.30
    data = bpy.data.meshes.new("Floor")
    data.from_pydata(
        [(-500, -500, -0.025), (500, -500, -0.025), (500, 500, -0.025), (-500, 500, -0.025)],
        [],
        [(0, 1, 2, 3)],
    )
    floor = place("Backdrop", data)
    floor.hide_select = True
    floor.data.materials.append(finish("Parchment backdrop", "e5dacf", 0.85))
    camera = place("Portrait camera", bpy.data.cameras.new("Orthographic camera"))
    camera.data.type = "ORTHO"
    scene.camera = camera
    lights = []
    for name, color in [("Key", (1, 0.94, 0.87)), ("Fill", (0.82, 0.92, 1)), ("Rim", (1, 0.92, 0.98))]:
        lamp = bpy.data.lights.new(name, "AREA")
        lamp.color = color
        lamp.shape = "DISK"
        lights.append(place(name, lamp))
    return camera, lights


def frame(scene, models, camera, lights, direction, width, height):
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    points = []
    for model in models:
        for obj in model.collection.objects:
            if obj.type == "MESH":
                ev = obj.evaluated_get(deps)
                points.extend(ev.matrix_world @ v.co for v in ev.data.vertices)
    toward = Vector(direction).normalized()
    orient = (-toward).to_track_quat("-Z", "Y")
    local = [orient.inverted() @ p for p in points]
    lo = Vector(tuple(min(v[i] for v in local) for i in range(3)))
    hi = Vector(tuple(max(v[i] for v in local) for i in range(3)))
    target = orient @ ((lo + hi) * 0.5)
    span = max(hi.x - lo.x, (hi.y - lo.y) * width / height) * 1.17
    camera.location = target + toward * (span * 2.7)
    camera.rotation_euler = orient.to_euler()
    camera.data.ortho_scale = span
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    # Softboxes scale with the model, keeping the small slimes and large Guardian evenly lit.
    for light, (pos, power, size) in zip(
        lights,
        [((-0.70, -0.83, 1.04), 22, 0.84), ((0.78, -0.60, 0.53), 8, 0.62), ((0.34, 0.66, 0.97), 20, 0.66)],
    ):
        light.location = target + Vector(pos) * span
        light.rotation_euler = (target - light.location).to_track_quat("-Z", "Y").to_euler()
        light.data.energy = power * span * span
        light.data.size = size * span


def render_file(scene, path):
    scene.render.filepath = str(path)
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    bpy.ops.render.render(write_still=True)


def sheet(portraits, destination):
    """Assemble four already colour-managed renders using the kit's portable PNG writer."""
    rows = []
    for pair in (portraits[:2], portraits[2:]):
        images = []
        for path in pair:
            image = bpy.data.images.load(str(path), check_existing=False)
            image.colorspace_settings.name = "Non-Color"
            w, h = image.size
            rgba = np.empty(w * h * 4, dtype=np.float32)
            image.pixels.foreach_get(rgba)
            images.append(np.uint8(np.rint(rgba.reshape(h, w, 4)[::-1, :, :3] * 255).clip(0, 255)))
            bpy.data.images.remove(image)
        rows.append(np.concatenate(images, axis=1))
    png(destination, np.concatenate(rows, axis=0))


def build_enemies(here, render=True):
    here = Path(here)
    dest = here / "enemies" / "build"
    dest.mkdir(exist_ok=True, parents=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.name = "Forest Path • Enemy library"
    mats = finishes()
    models = []
    manifest = []
    for name, code, build, x in [
        ("Green Slime", "Green", lambda e: slime(e, False), -8.5),
        ("Frost Slime", "Frost", lambda e: slime(e, True), -5.8),
        ("Armored Golem", "Golem", golem, -1.7),
        ("Crystal Guardian", "Guardian", guardian, 5.1),
    ]:
        e = Enemy(name, code, mats)
        build(e)
        export_model(e, dest / (name.replace(" ", "-") + ".glb"))
        manifest.extend(studio_export(e, dest / (code + "-Studio.glb")))
        e.root.location.x = x
        models.append(e)
    write_manifest(here, manifest)
    camera, lights = studio(scene)
    bpy.ops.object.select_all(action="DESELECT")
    frame(scene, models, camera, lights, (0.10, -1, 0.21), 1900, 650)
    scene.render.filepath = "//enemies/build/Lineup.png"
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.region_3d.view_perspective = "CAMERA"
                space.region_3d.view_camera_zoom = 10
                space.region_3d.view_distance = camera.data.ortho_scale
                space.region_3d.view_rotation = camera.rotation_euler.to_quaternion()
                space.region_3d.view_location = (0, 0, 1.5)
                space.overlay.show_overlays = False
                space.shading.type = "SOLID"
                space.shading.color_type = "MATERIAL"
                space.shading.show_shadows = True
                space.shading.show_cavity = True
    bpy.ops.wm.save_as_mainfile(filepath=str(here / "spellsmith_enemies.blend"), compress=True)
    if not render:
        return
    render_file(scene, dest / "Lineup.png")
    for label, direction in [("Front", (0.24, -1, 0.25)), ("Back", (-0.42, 1, 0.34))]:
        portraits = []
        for model in models:
            for other in models:
                other.collection.hide_render = other != model
            view = (
                (-0.29, -1, 0.14) if label == "Front" and model.prefix in {"Green", "Frost"} else direction
            )
            frame(scene, [model], camera, lights, view, 900, 650)
            path = dest / (model.collection.name.replace(" ", "-") + "-" + label + ".png")
            render_file(scene, path)
            portraits.append(path)
        sheet(portraits, dest / ("Forest-Path-" + label + ".png"))
