"""
Presentation render (not a gate): the LOW meshes with their materials in Cycles, Standard view
transform (AgX washes out the concept's saturated violet), a dark violet backdrop like the
concept's, front and three-quarter views side by side with the reference.

  blender -b --python build/10_present.py -- --master WP_StarStaff_master.blend --out preview.png
"""
import os, sys, math, argparse
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import _template as T


def look_at(ob, target):
    d = Vector(target) - ob.location
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = d.to_track_quat("-Z", "Y")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--master", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--samples", type=int, default=48)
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
    sc.render.resolution_x, sc.render.resolution_y = 600, 1100
    sc.render.film_transparent = False
    w = bpy.data.worlds.new("present") if not sc.world else sc.world
    sc.world = w
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.03, 0.012, 0.09, 1)       # concept backdrop sRGB ~ (45, 20, 85)
    bg.inputs[1].default_value = 1.0
    # lights: warm key, cool rim, soft fill
    for name, loc, energy, col in (("key", (-1.2, -2.0, 2.2), 220, (1.0, 0.92, 0.8)),
                                   ("rim", (1.5, 1.5, 1.6), 160, (0.75, 0.6, 1.0)),
                                   ("fill", (1.8, -1.6, 0.6), 70, (1.0, 1.0, 1.0))):
        ld = bpy.data.lights.new("_present_" + name, "AREA")
        ld.energy, ld.color, ld.size = energy, col, 1.2
        lo = bpy.data.objects.new("_present_" + name, ld)
        lo.location = loc
        sc.collection.objects.link(lo)
        look_at(lo, (0, 0, 0.9))
    cd = bpy.data.cameras.new("_present_cam")
    cd.type = "ORTHO"
    cd.ortho_scale = 1.62
    cam = bpy.data.objects.new("_present_cam", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    shots = []
    base, ext = os.path.splitext(os.path.abspath(a.out))
    for tag, az, el in (("front", 0, 0), ("threequarter", 35, 12)):
        t, e = math.radians(az), math.radians(el)
        cam.location = Vector((math.sin(t) * math.cos(e), -math.cos(t) * math.cos(e), math.sin(e))) * 6 + Vector((0, 0, 0.75))
        look_at(cam, (0, 0, 0.75))
        sc.render.filepath = base + "_" + tag + ".png"
        bpy.ops.render.render(write_still=True)
        shots.append(sc.render.filepath)
    print("PRESENT", shots)


if __name__ == "__main__":
    main()
