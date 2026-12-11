"""Phase 10: Studio presentation renders in Cycles (Front, Side, Back orthographic turnaround +
Three-Quarter hero perspective view) with warm daylight + glossy reflection studio lighting.

Run:
  blender -b --factory-startup --python build/10_present.py -- --master AR_WandsStaffsStall_master.blend --out review/present.png
"""
import os
import sys
import math
import argparse

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import _template as T


def look_at(ob, target):
    d = Vector(target) - ob.location
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = d.to_track_quat("-Z", "Y")


def setup_world(sc):
    w = bpy.data.worlds.new("present_world")
    sc.world = w
    if bpy.app.version < (5, 0, 0):
        w.use_nodes = True
    nt = w.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputWorld")
    lp = nt.nodes.new("ShaderNodeLightPath")
    mix_cam = nt.nodes.new("ShaderNodeMixShader")
    mix_gloss = nt.nodes.new("ShaderNodeMixShader")

    bg_cam = nt.nodes.new("ShaderNodeBackground")
    bg_cam.inputs[0].default_value = (0.92, 0.90, 0.88, 1.0)  # clean warm white turnaround backdrop
    bg_cam.inputs[1].default_value = 1.0

    bg_diff = nt.nodes.new("ShaderNodeBackground")
    bg_diff.inputs[0].default_value = (0.72, 0.68, 0.78, 1.0)  # soft ambient fill
    bg_diff.inputs[1].default_value = 0.85

    bg_gloss = nt.nodes.new("ShaderNodeBackground")
    bg_gloss.inputs[0].default_value = (1.0, 0.94, 0.80, 1.0)  # warm ivory-gold studio bounce for antique brass!
    bg_gloss.inputs[1].default_value = 1.25

    nt.links.new(lp.outputs["Is Glossy Ray"], mix_gloss.inputs["Fac"])
    nt.links.new(bg_diff.outputs["Background"], mix_gloss.inputs[1])
    nt.links.new(bg_gloss.outputs["Background"], mix_gloss.inputs[2])

    nt.links.new(lp.outputs["Is Camera Ray"], mix_cam.inputs["Fac"])
    nt.links.new(mix_gloss.outputs["Shader"], mix_cam.inputs[1])
    nt.links.new(bg_cam.outputs["Background"], mix_cam.inputs[2])
    nt.links.new(mix_cam.outputs["Shader"], out.inputs["Surface"])


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--master", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--samples", type=int, default=40)
    a = p.parse_args(T.argv_after_dashes())
    T.open_master(a.master)
    sc = bpy.context.scene

    for c in bpy.data.collections:
        c.hide_render = c.name not in ("LOW",)

    sc.render.engine = "CYCLES"
    sc.cycles.samples = a.samples
    sc.cycles.use_denoising = True
    sc.cycles.device = "CPU"
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.exposure = 0.05
    sc.render.film_transparent = False
    setup_world(sc)

    # Studio 3-point warm key + cool fill + rim + subtle lantern point lights
    lights = [
        ("key_front", (-4.5, -7.5, 6.5), 1400, (1.0, 0.94, 0.86), 4.0),
        ("fill_right", (6.0, -4.5, 3.8), 650, (0.86, 0.88, 1.0), 4.5),
        ("back_key", (4.0, 7.5, 6.2), 1100, (1.0, 0.94, 0.88), 4.0),
        ("rim_left", (-6.0, 4.0, 4.5), 550, (0.88, 0.84, 1.0), 3.5),
    ]
    for name, loc, energy, col, sz in lights:
        ld = bpy.data.lights.new("_pres_" + name, "AREA")
        ld.energy, ld.color, ld.size = energy, col, sz
        lo = bpy.data.objects.new("_pres_" + name, ld)
        lo.location = loc
        sc.collection.objects.link(lo)
        look_at(lo, (0.0, 0.0, 2.4))

    # Subtle warm candle point lights inside both lanterns
    for tag, sx in (("L", -1), ("R", 1)):
        pd = bpy.data.lights.new("_pres_lantern_" + tag, "POINT")
        pd.energy, pd.color, pd.shadow_soft_size = 55.0, (1.0, 0.72, 0.32), 0.14
        po = bpy.data.objects.new("_pres_lantern_" + tag, pd)
        po.location = (sx * 2.095, -1.436, 2.74)
        sc.collection.objects.link(po)

    # Subtle shadow catcher floor plane for the threequarter hero shot only
    bpy.ops.mesh.primitive_plane_add(size=24.0, location=(0.0, 0.0, 0.0))
    floor = bpy.context.active_object
    floor.name = "_pres_floor"
    floor.is_shadow_catcher = True

    cd = bpy.data.cameras.new("_pres_cam")
    cam = bpy.data.objects.new("_pres_cam", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam

    base, _ = os.path.splitext(os.path.abspath(a.out))
    os.makedirs(os.path.dirname(base), exist_ok=True)
    target = Vector((0.0, 0.0, 2.52))
    shots = []

    # 1. Orthographic turnaround shots matching the reference at identical 1:1 vertical scale (Front, Side, Back)
    floor.hide_render = True
    cd.type = "ORTHO"
    cd.sensor_fit = "VERTICAL"
    cd.ortho_scale = 5.55
    for tag, az, w, h, target_y in (
        ("front", 0, 620, 680, 0.0),
        ("side", 90, 480, 680, -0.22),
        ("back", 180, 620, 680, 0.0),
    ):
        sc.render.resolution_x, sc.render.resolution_y = w, h
        t = math.radians(az)
        tgt = Vector((0.0, target_y, 2.52))
        cam.location = Vector((math.sin(t), -math.cos(t), 0.0)) * 14.0 + tgt
        look_at(cam, tgt)
        out_p = f"{base}_{tag}.png"
        sc.render.filepath = out_p
        bpy.ops.render.render(write_still=True)
        shots.append(out_p)

    # 2. Hero Three-Quarter perspective render (game-camera feel)
    floor.hide_render = False
    cd.type = "PERSP"
    cd.sensor_fit = "AUTO"
    cd.lens = 50.0
    sc.render.resolution_x, sc.render.resolution_y = 860, 680
    az, el = math.radians(32), math.radians(18)
    cam.location = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * 11.2 + Vector((0.0, 0.0, 2.35))
    look_at(cam, Vector((0.0, -0.05, 2.38)))
    out_p = f"{base}_threequarter.png"
    sc.render.filepath = out_p
    bpy.ops.render.render(write_still=True)
    shots.append(out_p)

    print("PRESENT DONE:", shots)


if __name__ == "__main__":
    main()
