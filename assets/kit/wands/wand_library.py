"""The five assembled wands, built through kit.py -- --only wands."""
from math import cos, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

from geometry import Assembly, UNIT
from materials import crystal_cut, library
from showcase import setup_showcase

GOLD = ["gold", "goldhi", "antique"]
CROWN_HEIGHT = {2: 4.23, 3: 4.18, 4: 4.20, 5: 4.27}
CENTERS = (-5.85, -3.30, -.64, 2.37, 5.84)
FPS, PERIOD = 24, 144


def animate(obj, channel, index, stops, smooth=False):
    for frame, value in stops:
        getattr(obj, channel)[index] = value
        obj.keyframe_insert(data_path=channel, index=index, frame=frame, group="Wand idle")
    data = obj.animation_data
    action = data.action
    bag = action.layers[0].strips[0].channelbag(data.action_slot)
    for curve in bag.fcurves:
        for point in curve.keyframe_points:
            point.interpolation = "BEZIER" if smooth else "LINEAR"
            if smooth:
                point.handle_left_type = point.handle_right_type = "AUTO_CLAMPED"
        curve.modifiers.new("CYCLES")
    action.name = obj.name + " • idle"


def turn(obj, direction=1):
    animate(obj, "rotation_euler", 2, [(1, 0), (1 + PERIOD, direction * tau)])


def stem_and_grip(w, stones):
    tier = w.tier
    if tier == 1:
        w.wood("Crooked twig", [(0, 0, .04, .195), (0, 0, .14, .205), (0, 0, .77, .163),
                (.036, .01, 1.60, .161), (-.019, .042, 2.12, .164), (.145, 0, 2.72, .161),
                (.076, .023, 3.40, .158), (.221, .04, 3.88, .156), (.233, 0, 4.16, .145)], 8)
        w.wood("Pruned side shoot", [(.115, 0, 2.65, .115), (.235, -.014, 2.88, .135),
                                     (.435, .018, 3.08, .104), (.48, .016, 3.17, .071)], 7)
        w.leather(.39, .94, .202, 2.20)
        # One small brass fastener leaves the silhouette of the bark intact.
        w.diamond_plate("Wrap • brass pin", -.075, -.193, .62, .025, .04, .011, GOLD)
        w.jewel("Set seed diamond", (.233, 0, 4.245), .122, .33, stones)
        return
    crown = CROWN_HEIGHT[tier]
    shaft_r = {2: .19, 3: .196, 4: .205, 5: .219}[tier]
    lean = {2: .106, 3: .047, 4: .021, 5: .014}[tier]
    w.wood("Carved walnut shaft", [(0, 0, .17, shaft_r), (0, 0, .88, shaft_r * .92),
           (0, 0, 1.72, shaft_r), (-lean * .35, .013, 2.45, shaft_r * .94),
           (lean, -.012, 2.99, shaft_r * .94), (.015, .016, 3.55, shaft_r),
           (0, 0, crown - .24, shaft_r * 1.18), (0, 0, crown, shaft_r * 1.54)])
    low, high = (.28, 1.76) if tier == 2 else (.40, {3: 1.49, 4: 1.70, 5: 1.55}[tier])
    w.leather(low, high, shaft_r * 1.09, 4.4 if tier == 2 else 3.65)
    w.collar("Grip • upper ferrule", high - .065, shaft_r * 1.45, .186)
    if tier == 2:
        w.lathe("Pommel • hammered cap", [(.025, .126), (.084, .217), (.18, .279), (.35, .263), (.408, .213)],
                GOLD, 10, slot=lambda j, i: [2, 0, 0, 1][j])
    else:
        w.lathe("Pommel • gold knop", [(.015, .049), (.13, .178), (.34, .337), (.49, .274), (.55, .215)],
                GOLD, 8, slot=lambda j, i: [2, 0, 0, 1][j], angle=pi/8)
        w.diamond_plate("Pommel • gold lozenge", 0, -.233, .355, .237, .322, .094, GOLD)
        w.diamond_plate("Pommel • amethyst inlay", 0, -.309, .36, .138, .211, .078, stones[:3])
    if tier == 3:
        w.collar("Shaft • narrow gold band", 2.59, .264, .164)
    if tier >= 4:
        throat_z = 3.62 if tier == 4 else 3.42
        w.lathe("Throat • chased collar", [(throat_z-.19, .23), (throat_z-.06, .271),
                (throat_z+.05, .328), (throat_z+.13, .253)], GOLD, 8,
                slot=lambda j, i: [2, 0, 1][j])
        w.diamond_plate("Throat • descending point", 0, -.209, throat_z-.013, .277, .31, .092, GOLD)
    if tier == 5:
        w.collar("Grip • crown moulding", 1.43, .323, .291)
        w.diamond_plate("Grip • upper spearhead", 0, -.195, 1.86, .264, .206, .085, GOLD)


def pennant(w, sign):
    large = w.tier == 5
    side = "R" if sign > 0 else "L"
    # The outer edge blows forward. The broken V of the hem is modeled in each strip.
    length = 1.72 if large else 1.23
    spread = .91 if large else .51
    top = 3.88 if large else 3.70
    rows = [(0, .095), (.23, .12), (.57, .169), (.83, .208), (.93, .238), (1., .245)]
    verts, faces, slots = [], [], []
    for t, width in rows:
        center_x = .16 + spread * t ** 1.42
        for back in (False, True):
            for i, u in enumerate((-1, -.30, .30, 1)):
                x = sign * (center_x + u * width * (1.24 if large else 1))
                y = .095 - .15*t*t + .13 * sin(t * pi) + (.044 if back else 0)
                y += (.068 if i == 1 else -.032 if i == 2 else .01) * t
                z = top - t * length + .07*u*t
                z += [0, .19, .116, .03][i] * max(0, (t-.66)/.34)
                verts.append((x, y, z))
    for j in range(len(rows)-1):
        for i in range(3):
            a = 8*j+i
            faces += [(a, a+1, a+9, a+8), (a+4, a+12, a+13, a+5)]
            slots += [2 if j == len(rows)-2 else (1 if i == 0 else 0), 2 if j == len(rows)-2 else 1]
        a = 8*j
        faces += [(a, a+8, a+12, a+4), (a+3, a+7, a+15, a+11)]
        slots += [2, 2]
    for base in (0, 8*(len(rows)-1)):
        for i in range(3):
            faces.append(tuple(base+k for k in (i, i+4, i+5, i+1)))
            slots.append(2)
    w.mesh(side + " • folded swallowtail", verts, faces, ["fabric", "fold", "gold"], slots)
    t = .76
    w.star(side + " • pennant embroidery", sign * (.16 + spread*t**1.42), .029,
           top-length*t+.025, .107 if large else .081, .15 if large else .12, .012, ["goldhi"])


def setting(w, stones):
    tier = w.tier
    z = CROWN_HEIGHT[tier]
    r = {2: .318, 3: .37, 4: .456, 5: .49}[tier]
    w.lathe("Crown • socket", [(z-.37, r*.56), (z-.15, r*.84), (z-.105, r),
            (z+.065, r*1.03), (z+.12, r*.91)], GOLD, 10, slot=lambda j, i: [2, 0, 0, 1][j])
    if tier >= 3:
        w.lathe("Crown • enamel seat", [(z+.08, r*.83), (z+.126, r*.84), (z+.14, r*.69)], ["inlay"], 10)
    if tier == 5:
        w.star("Crown • four-point heraldry", 0, -r*.87, z-.012, .692, .611, .191, GOLD)
        w.star("Crown • radiant enamel", 0, -r*.87-.164, z-.012, .249, .284, .067,
               [stones[2], stones[4], stones[1]])
    else:
        h = {2: .284, 3: .325, 4: .381}[tier]
        w.diamond_plate("Crown • bezel", 0, -r*.89, z-.041, h*.76, h, .101, GOLD)
        w.diamond_plate("Crown • inset stone", 0, -r*.89-.084, z-.040, h*.421, h*.62, .070, stones[:3])
    if tier == 2:
        w.jewel("Set amethyst", (0, 0, z+.374), .236, .865, stones)
        return
    if tier == 3:
        w.diamond_plate("Throat • gilt point", 0, -.145, z-.48, .208, .295, .055, GOLD)
    for sign, side in [(-1, "L"), (1, "R")]:
        if tier == 3:
            path = [(.186, .008, .112, .120), (.274, .164, .104, .118), (.461, .373, .081, .098),
                    (.426, .539, .054, .069), (.345, .727, .005, .012)]
        elif tier == 4:
            path = [(.23, .01, .152, .168), (.35, .31, .134, .137), (.523, .535, .133, .127),
                    (.776, .73, .119, .12), (.734, .97, .09, .088), (.553, 1.36, .006, .013)]
        else:
            path = [(.269, .015, .176, .21), (.503, .279, .169, .195), (.811, .589, .168, .18),
                    (.966, .913, .171, .171), (.985, 1.202, .164, .16), (.926, 1.485, .157, .14),
                    (.783, 1.724, .134, .124), (.586, 1.91, .104, .095), (.314, 2.087, .006, .016)]
        stations = [(sign*x, .032, z+dz, width, depth) for x, dz, width, depth in path]
        w.blade(side + " • gold crown horn", stations, GOLD, lambda j, i: [1, 0, 0, 1, 2, 0, 0, 1][i])
        if tier == 5:
            channel = [(x, y-depth*.88, cz, width*.54, depth*.22) for x,y,cz,width,depth in stations[1:-1]]
            channel[0] = (*channel[0][:3], .008, .014)
            channel[-1] = (*channel[-1][:3], .018, .013)
            w.blade(side + " • cloisonné channel", channel, ["inlay"])
            for i in (2, 3, 4, 5, 6):
                x, y, cz, width, depth = stations[i]
                mark = w.diamond_plate(side + f" • enamel quill {i-1}", x, y-depth*1.12-.004, cz,
                                       .023 if i%2 else .03, .057, .008, ["rune"])
                mark.rotation_euler.y = sign * (.34 if i < 4 else -.22)
            w.blade(side+" • outer crown spur", [(sign*.87, .04, z+.69, .093, .114),
                    (sign*1.104, .041, z+.89, .125, .115), (sign*1.248, .03, z+.843, .091, .099),
                    (sign*1.22, .025, z+1.23, .006, .013)], GOLD)
            w.blade(side+" • swept crossguard", [(sign*.20, .002, z-.101, .137, .13),
                    (sign*.58, -.036, z-.172, .122, .13), (sign*.79, -.014, z-.204, .080, .086),
                    (sign*.99, .015, z+.005, .006, .014)], GOLD)
        if tier >= 4:
            pennant(w, sign)


def light_arc(w, name, center, radius, start, end, size, parent=None, tilt=0):
    rings = []
    for k in range(53):
        t = k/52
        a = start + (end - start)*t
        x, y = radius*cos(a), radius*sin(a)
        z = center + x*tilt
        width = size * (.055 + .945 * sin(pi*t)**.52)
        rings.append([(x + width*cos(b)*cos(a), y + width*cos(b)*sin(a), z + width*sin(b))
                      for b in (0, pi/2, pi, 3*pi/2)])
    return w.sweep(name, rings, ["trail"], parent=parent)


def floating_focus(w, stones, satellites):
    tier = w.tier
    z = CROWN_HEIGHT[tier]
    height, radius = (1.02, .285) if tier == 3 else (1.50, .405)
    center = z + .265 + height/2
    focus = w.jewel("Suspended focus", (0, 0, center), radius, height, stones)
    turn(focus)
    if tier == 4:
        orbit_z, radius = z+.67, 1.17
        plane = w.joint("Inclined orbit plane", (0, 0, orbit_z))
        plane.rotation_euler.x = .18
        rotor = w.attach(w.object("Satellite orbit", None), (0, 0, orbit_z), plane)
        rotor.empty_display_size = .035
        turn(rotor)
        for i, a in enumerate((0, pi)):
            moon = w.jewel(f"Satellite {i+1}", (radius*cos(a), 0, orbit_z), .139, .46, satellites, rotor)
            turn(moon, -2)
            light_arc(w, f"Satellite {i+1} • wake", orbit_z, radius, a-pi*.81, a-.095, .014, rotor)
    if tier == 5:
        for i, a in enumerate((.14, pi+.14)):
            light_arc(w, f"Aureole • arc {i+1}", z+.86, 1.38, a, a+pi-.16,
                      .019 if i == 0 else .024, tilt=.285)
        star_z = z+2.35
        star = w.star("Hovering north star", 0, 0, star_z, .432, .477, .144, GOLD)
        w.star("North star • luminous heart", 0, -.122, star_z, .198, .224, .055,
               [stones[2], stones[4], stones[1]], star)
        middle = star.location.z
        animate(star, "location", 2, [(1,middle), (37,middle+.18*UNIT), (73,middle),
                (109,middle+.18*UNIT), (145,middle)], smooth=True)


def export_wand(w, directory):
    scene = bpy.context.scene
    scene.frame_set(1)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in w.collection.objects:
        obj.select_set(True)
    pos = w.root.location.copy()
    w.root.location = (0, 0, 0)
    # Include the duplicate closing pose in the portable clip (exactly six seconds).
    scene.frame_end = PERIOD+1
    bpy.ops.export_scene.gltf(filepath=str(directory / f"Wand-{w.tier:02d}.glb"), use_selection=True,
                              export_format="GLB", export_animations=w.tier >= 3,
                              export_animation_mode="SCENE", export_anim_scene_split_object=False,
                              export_force_sampling=True, export_frame_range=True, export_anim_slide_to_zero=True,
                              export_cameras=False, export_lights=False)
    scene.frame_end = PERIOD
    w.root.location = pos


def build_wands(here, render=True):
    here = Path(here)
    directory = here / "wands" / "build"
    directory.mkdir(exist_ok=True, parents=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.name = "Spellsmith • Wand upgrades"
    scene.render.fps = FPS
    scene.frame_end = PERIOD
    finishes = library(directory)
    satellite_stones = crystal_cut(directory, "satellite", 1.55)
    for tier, (x, glow) in enumerate(zip(CENTERS, (4.8, .74, .36, 1.27, 1.27)), 1):
        w = Assembly(tier, x, finishes)
        stones = crystal_cut(directory, tier, glow, pale=tier == 1)
        stem_and_grip(w, stones)
        if tier > 1:
            setting(w, stones)
        if tier > 2:
            floating_focus(w, stones, satellite_stones)
        export_wand(w, directory)
    scene.frame_set(1)
    bpy.ops.object.select_all(action="DESELECT")
    setup_showcase(scene, CENTERS, here)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(here / "spellsmith_wands.blend"), compress=True)
    if render:
        bpy.ops.render.render(write_still=True)
