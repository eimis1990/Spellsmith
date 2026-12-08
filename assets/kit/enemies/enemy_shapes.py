"""Closed, editable meshes. Coordinates are in design studs, with the face toward -Y."""

from math import cos, pi, sin, tau

import bpy
from geometry import Assembly
from materials import finish
from mathutils import Euler, Vector
from mathutils.bvhtree import BVHTree


def finishes():
    # Flat colour variations on selected cut faces survive a GLB round trip.
    palette = {
        "green": ("9de339", 0.20),
        "lime": ("b8f454", 0.18),
        "green shade": ("88d632", 0.23),
        "green core": ("77ca26", 0.48),
        "blue": ("6bcfff", 0.19),
        "blue edge": ("94eaff", 0.16),
        "blue shade": ("49bcfa", 0.22),
        "blue core": ("34a7ed", 0.43),
        "fern": ("599323", 0.48),
        "fern light": ("9bc630", 0.45),
        "fern dark": ("3c771a", 0.52),
        "twig": ("835235", 0.6),
        "eye": ("141721", 0.26),
        "glint": ("f4ffff", 0.2),
        "ice": ("a6e4ff", 0.18),
        "ice light": ("d8f6ff", 0.19),
        "ice blue": ("64b4ed", 0.20),
        "ice seam": ("e0f6ff", 0.23),
        "slate": ("706a78", 0.68),
        "deep slate": ("56515f", 0.69),
        "stone": ("86808c", 0.64),
        "steel": ("c2c2d0", 0.33),
        "steel rim": ("9fa0b0", 0.36),
        "amber": ("ffae38", 0.28),
        "amethyst": ("742da6", 0.39),
        "violet": ("9851cc", 0.38),
        "purple": ("602984", 0.48),
        "indigo": ("482965", 0.52),
        "cyan": ("44dce8", 0.19),
        "cyan light": ("9cf5ff", 0.16),
        "cyan shade": ("29b7d2", 0.22),
        "spine blue": ("319fe5", 0.19),
        "spine cyan": ("45d5ff", 0.16),
        "spine light": ("a4efff", 0.18),
        "spine heel": ("2478bd", 0.25),
        "heart": ("ff60b9", 0.2),
        "rose": ("f833a2", 0.21),
        "rose iris": ("ff7dc8", 0.17),
        "eye rim": ("9f286e", 0.30),
        "pupil": ("341237", 0.26),
    }
    mats = {}
    emission = {"amber": 1.8, "heart": 1.35, "rose": 0.42, "rose iris": 0.62, "glint": 0.22}
    for name, (color, rough) in palette.items():
        metallic = 0.64 if name.startswith("steel") else 0.03
        mat = finish(name.title(), color, rough, metallic, color, emission.get(name, 0))
        bs = mat.node_tree.nodes.get("Principled BSDF")
        if name in {"green", "lime", "green shade", "blue", "blue edge", "blue shade"}:
            bs.inputs["Coat Weight"].default_value = 0.30
            bs.inputs["Transmission Weight"].default_value = 0.55
            bs.inputs["IOR"].default_value = 1.37
        elif name.startswith(("ice", "cyan", "spine")):
            bs.inputs["Coat Weight"].default_value = 0.35
            bs.inputs["Transmission Weight"].default_value = 0.40 if name.startswith("ice") else 0.18
            bs.inputs["IOR"].default_value = 1.43
        mats[name] = mat
    return mats


class Enemy(Assembly):
    def __init__(self, title, prefix, materials):
        self.prefix = prefix
        self.material = materials
        self.collection = bpy.data.collections.new(title)
        bpy.context.scene.collection.children.link(self.collection)
        self.root = self.object("Ground pivot", None)
        self.root.empty_display_size = 0.15
        self.origins = {self.root: Vector((0, 0, 0))}

    def pivot(self, name, origin, parent=None):
        obj = self.object(name, None)
        obj.empty_display_size = 0.10
        return self.attach(obj, origin, parent)

    def cut_block(self, name, center, size, material, parent, tilt=(0, 0, 0), taper=1, bevel=0.11):
        """One octagonal-section block with planar chamfers on its ends and long edges."""
        rotation = Euler(tilt).to_matrix()
        rings = []
        w, d, h = (v / 2 for v in size)
        for z, scale in [(-h, 0.88), (-h + bevel, 1), (h - bevel, taper), (h, taper * 0.88)]:
            x, y = w * scale, d * scale
            cut = min(x, y) * 0.22
            outline = [
                (-x + cut, -y),
                (x - cut, -y),
                (x, -y + cut),
                (x, y - cut),
                (x - cut, y),
                (-x + cut, y),
                (-x, y - cut),
                (-x, -y + cut),
            ]
            rings.append([Vector(center) + rotation @ Vector((a, b, z)) for a, b in outline])
        return self.sweep(name, rings, [material], parent=parent)

    def tube(self, name, rows, materials, parent, sides=7, slot=None):
        """Sections perpendicular to a curved centre line. Each row gives xyz and two radii."""
        centers = [Vector(r[:3]) for r in rows]
        rings = []
        for j, (_, _, _, width, depth) in enumerate(rows):
            tangent = (centers[min(j + 1, len(rows) - 1)] - centers[max(0, j - 1)]).normalized()
            across = tangent.cross(Vector((0, 1, 0))).normalized()
            normal = across.cross(tangent).normalized()
            rings.append(
                [
                    centers[j]
                    + across * (width * cos(tau * i / sides + pi / sides))
                    + normal * (depth * sin(tau * i / sides + pi / sides))
                    for i in range(sides)
                ]
            )
        return self.sweep(name, rings, materials, slot, parent=parent)

    def oval(self, name, center, radii, material, parent, smooth=True, sides=16, bands=10):
        # Capped latitude rings avoid coincident vertices at the poles.
        rings = []
        for j in range(bands):
            angle = -pi / 2 + 0.05 + (pi - 0.1) * j / (bands - 1)
            rings.append(
                [
                    (
                        center[0] + radii[0] * cos(angle) * cos(tau * i / sides),
                        center[1] + radii[1] * cos(angle) * sin(tau * i / sides),
                        center[2] + radii[2] * sin(angle),
                    )
                    for i in range(sides)
                ]
            )
        obj = self.sweep(name, rings, [material], parent=parent)
        for p in obj.data.polygons:
            p.use_smooth = smooth
        return obj


def fern(e, body):
    """Two arched, saw-toothed fronds and a separate clipped stem, as on the concept sheet."""
    base = (0.18, 0.07, 1.53)
    sprout = e.pivot("Sprout", base, body)
    e.tube(
        "Clipped stem",
        [
            (*base, 0.095, 0.082),
            (0.18, 0.07, 1.91, 0.094, 0.084),
            (0.26, 0.085, 2.14, 0.079, 0.070),
            (0.52, 0.12, 2.39, 0.068, 0.057),
        ],
        ["twig"],
        sprout,
        6,
    )
    for side in (-1, 1):
        reach = 1.84 if side == -1 else 1.74
        rise = 1.01 if side == -1 else 0.60

        def spine(t, side=side, reach=reach, rise=rise):
            return Vector(
                (
                    0.18 + side * reach * t,
                    0.09 + 0.17 * t + 0.12 * sin(pi * t),
                    1.71 + rise * t + 0.26 * sin(pi * t),
                )
            )

        # Thick overlapping leaflets fork out from a real midrib. The two sides have different folds.
        e.tube(
            "Fern midrib",
            [
                (*spine(t), 0.042 * (1 - t) + 0.008, 0.028 * (1 - t) + 0.008)
                for t in (0, 0.25, 0.5, 0.75, 1)
            ],
            ["fern"],
            sprout,
            6,
        )
        for index in range(8):
            terminal = index == 7
            t = 0.84 if terminal else index * 0.124
            axis = (spine(t + 0.01) - spine(t - 0.01)).normalized()
            cross = Vector((-axis.z, -0.29 * side, axis.x)).normalized()
            normal = axis.cross(cross).normalized()
            if normal.y > 0:
                normal = -normal
            spread = (0.09 + 0.35 * sin(pi * (t + 0.13))) * (1 - 0.36 * t)
            for edge in (0,) if terminal else (-1, 1):
                start = spine(t + (0.026 if edge == 1 else 0))
                end = (
                    spine(1.09)
                    if terminal
                    else start + axis * (0.32 + 0.16 * (1 - t)) + edge * cross * spread
                )
                wing = normal.cross((end - start).normalized()).normalized()
                breadth = 0.11 if terminal else (0.12 + 0.072 * sin(pi * t)) * (1 - 0.35 * t)
                rings = []
                for along, wide, fold in [
                    (0, 0.12, 0.08),
                    (0.20, 0.75, 0.19),
                    (0.46, 1, 0.28),
                    (0.78, 0.65, 0.14),
                    (1, 0.015, 0.02),
                ]:
                    middle = start.lerp(end, along) + normal * (0.017 * sin(pi * along))
                    w = wide * breadth
                    rings.append(
                        [
                            middle + normal * (fold * breadth),
                            middle + wing * w,
                            middle - normal * 0.010,
                            middle - wing * w * 0.91,
                        ]
                    )
                e.sweep(
                    "Terminal leaflet" if terminal else "Folded fern leaflet",
                    rings,
                    ["fern", "fern light", "fern dark"],
                    parent=sprout,
                    slot=lambda j, i: 2 if i in (1, 2) else (1 if i == 0 and j >= 1 else 0),
                )


def jelly(e, frost, width, height, pivot):
    """A softer dome over a scalloped skirt; deep transmission reveals a coloured interior."""
    exterior = ["blue", "blue edge", "blue shade"] if frost else ["green", "lime", "green shade"]
    profile = [
        (0, 0.86),
        (0.085, 0.995),
        (0.205, 1),
        (0.38, 0.93),
        (0.55, 0.925),
        (0.84, 0.875),
        (1.15, 0.77),
        (1.41, 0.63),
        (1.60, 0.43),
        (1.71, 0.22),
        (1.745, 0.080),
    ]
    rings = []
    sides = 17
    for j, (z, radius) in enumerate(profile):
        ring = []
        for i in range(sides):
            a = tau * (i + (0.42 if j % 2 else 0)) / sides
            foot = max(0, 1 - z / 0.68)
            lobe = 0.60 * cos(5 * a - 0.55) + 0.35 * sin(3 * a + 0.9) + 0.22 * cos(2 * a)
            wobble = 1 + (0.018 + 0.13 * foot) * lobe
            zwave = min(z, 0.13) * (0.53 * foot + 0.23) * sin(3 * a + 0.51 * j)
            # The crown leans over the face. The lower lobes pool around it.
            ring.append(
                (
                    width * (1.56 * radius * wobble * cos(a) + 0.21 * (z / 1.745) ** 1.85),
                    width * (1.35 * radius * wobble * sin(a) + 0.06 * z),
                    height * (z + zwave),
                )
            )
        rings.append(ring)
    verts = [p for ring in rings for p in ring]
    faces = [tuple(reversed(range(sides)))]
    slots = [1]
    for j in range(len(rings) - 1):
        for i in range(sides):
            a = j * sides + i
            b = j * sides + (i + 1) % sides
            c, d = b + sides, a + sides
            pair = [(a, b, d), (b, c, d)] if j % 2 == 0 else [(a, b, c), (a, c, d)]
            faces.extend(pair)
            for k in range(2):
                front_lip = j in (1, 2) and (i + 2 * k) % 5 != 0
                slots.append(1 if front_lip else 2 if j in (3, 4) and i % 7 == 1 else 0)
    faces.append(tuple(range(len(verts) - sides, len(verts))))
    slots.append(0)
    skin = e.mesh("Jelly mantle", verts, faces, exterior, slots, parent=pivot)
    # Partially smooth each face normal. The model still has the broad irregular facets in the drawing.
    mesh = skin.data
    normals = []
    for p in mesh.polygons:
        p.use_smooth = True
        mix = 0.42 if p.index > 1 + 6 * sides else 0.32
        for vertex in p.vertices:
            normals.append(p.normal.lerp(mesh.vertices[vertex].normal, mix).normalized())
    mesh.normals_split_custom_set(normals)
    center = Vector((0.09 * width, 0.02 * width, 0.79 * height))
    inside = [
        center + Vector(((x - center.x) * 0.84, (y - center.y) * 0.80, (z - center.z) * 0.74))
        for x, y, z in verts
    ]
    core = e.mesh(
        "Denser jelly centre", inside, faces, ["blue core" if frost else "green core"], parent=pivot
    )
    for p in core.data.polygons:
        p.use_smooth = True


def ice_blade(e, name, base, tip, width, depth, parent):
    """Broad at the foot, an off-centre ridge and broken triangular facets on the long faces."""
    a, b = Vector(base), Vector(tip)
    axis = (b - a).normalized()
    across = Vector((axis.z, 0, -axis.x)).normalized()
    normal = axis.cross(across).normalized()
    # Unequal front faces create the long white reflection and blue shadow edge of cut ice.
    section = [(-0.95, -0.23), (-0.39, -0.98), (0.68, -0.65), (1, 0.05), (0.26, 0.86), (-0.76, 0.66)]
    rows = []
    for t, w, shift in [
        (0, 0.66, 0),
        (0.22, 1, -0.11),
        (0.51, 0.91, -0.06),
        (0.76, 0.52, 0.06),
        (0.998, 0.015, 0.04),
    ]:
        c = a.lerp(b, t) + across * (width * shift)
        rows.append([c + across * (width * x * w) + normal * (depth * y * w) for x, y in section])
    verts = [p for row in rows for p in row]
    faces = [tuple(range(6))]
    slots = [2]
    facet_slots = [(1, 0), (0, 1), (2, 0), (0, 2), (0, 1), (2, 0)]
    for j in range(len(rows) - 1):
        for i in range(6):
            l = j * 6 + i
            r = j * 6 + (i + 1) % 6
            faces.extend([(l, r, r + 6), (l, r + 6, l + 6)])
            primary, secondary = facet_slots[i]
            slots.extend([primary, secondary if (j + i) % 3 != 0 else primary])
    faces.append(tuple(range(len(verts) - 6, len(verts))))
    slots.append(1)
    blade = e.mesh(name, verts, faces, ["ice", "ice light", "ice blue"], slots, parent=parent)
    surface = BVHTree.FromPolygons(verts, faces)
    # Seat two delicate cleavage lines on the cut front faces. The second branches from the first.
    for path in [
        [(0.16, -0.25), (0.30, -0.18), (0.43, -0.21), (0.57, -0.06), (0.77, -0.085), (0.87, -0.015)],
        [(0.43, -0.21), (0.50, 0.07), (0.56, 0.19)],
    ]:
        rows = []
        for step, (t, offset) in enumerate(path):
            q = a.lerp(b, t) + across * width * offset
            hit, *_ = surface.ray_cast(Vector((q.x, -5, q.z)), Vector((0, 1, 0)))
            if hit is None:
                continue
            r = width * (0.008 if step in (0, len(path) - 1) else 0.027)
            rows.append((hit.x, hit.y - 0.003, hit.z, r, r * 0.49))
        if len(rows) > 1:
            e.tube("Ice cleavage", rows, ["ice seam"], blade, sides=5)


def slime(e, frost):
    width = 1.25 if frost else 1
    height = 1.13 if frost else 1
    body = e.pivot("Squash and stretch", (0, 0, 0))
    jelly(e, frost, width, height, body)
    for side in (-1, 1):
        pos = (width * (0.08 + side * 0.405), -1.10 * width, 0.88 * height)
        e.oval("Obsidian bead eye", pos, (0.142 * width, 0.13 * width, 0.162 * width), "eye", body)
        e.oval(
            "Catchlight",
            (pos[0] - 0.040 * width, pos[1] - 0.111 * width, pos[2] + 0.057 * width),
            (0.031 * width, 0.016 * width, 0.034 * width),
            "glint",
            body,
            sides=8,
            bands=4,
        )
    if not frost:
        fern(e, body)
        return
    for i, (base, tip, w, d) in enumerate(
        [
            ((-0.92, 0.04, 1.47), (0.96, 0.24, 3.54), 0.62, 0.35),
            ((0.05, 0.20, 1.49), (1.51, 0.43, 2.91), 0.47, 0.31),
            ((0.79, 0.22, 1.30), (1.89, 0.41, 2.23), 0.37, 0.23),
        ]
    ):
        ice_blade(e, f"Ice crest {i + 1}", base, tip, w, d, body)


def golem(e):
    hip = e.pivot("Waist", (0, 0, 2.2))
    e.cut_block("Waist stone", (0, 0.05, 2.37), (2.65, 1.85, 1.05), "deep slate", hip)
    e.cut_block("Tapered torso", (0, 0, 4.24), (2.85, 2.15, 3.55), "slate", hip, taper=1.35, bevel=0.23)
    # A single breastplate, including its rim and slightly raised central ridge.
    outline = [
        (-1.73, 5.63),
        (0, 5.40),
        (1.73, 5.63),
        (1.50, 4.98),
        (0.95, 2.98),
        (0, 2.80),
        (-0.95, 2.98),
        (-1.50, 4.98),
    ]
    back = [(x, -1.23, z) for x, z in outline]
    front = [(x * 0.94, -1.54, z * 0.94 + 0.24) for x, z in outline]
    points = back + front + [(0, -1.72, 4.37)]
    faces = [tuple(range(8))]
    ids = [1]
    for i in range(8):
        n = (i + 1) % 8
        faces.extend([(i, n, n + 8, i + 8), (i + 8, n + 8, 16)])
        ids.extend([1, 0])
    e.mesh("Silver breastplate", points, faces, ["steel", "steel rim"], ids, parent=hip)
    head = e.pivot("Neck", (0, -0.15, 5.78), hip)
    e.cut_block(
        "Stone head", (0, -0.23, 6.32), (1.98, 1.68, 1.63), "stone", head, tilt=(-0.09, 0, 0), bevel=0.16
    )
    for side, suffix in [(-1, "R"), (1, "L")]:
        e.cut_block(
            "Amber eye " + suffix,
            (side * 0.43, -1.084, 6.32),
            (0.325, 0.14, 0.46),
            "amber",
            head,
            tilt=(-0.09, side * -0.07, 0),
            bevel=0.026,
        )
        leg = e.pivot("Hip " + suffix, (side * 0.88, 0.04, 2.54))
        e.cut_block(
            "Stone leg " + suffix,
            (side * 1.07, -0.04, 1.16),
            (1.67, 1.83, 2.32),
            "deep slate",
            leg,
            taper=0.82,
            bevel=0.17,
        )
        shoulder = (side * 2.00, 0.06, 5.55)
        arm = e.pivot("Shoulder " + suffix, shoulder, hip)
        e.cut_block(
            "Shoulder block " + suffix,
            (side * 2.17, 0, 5.57),
            (1.94, 1.94, 1.80),
            "stone",
            arm,
            tilt=(0.05, side * 0.40, 0),
            bevel=0.15,
        )
        elbow = (side * 2.96, -0.17, 3.60 + (0.44 if side == 1 else 0))
        e.tube(
            "Upper arm " + suffix, [(*shoulder, 0.77, 0.71), (*elbow, 0.67, 0.64)], ["deep slate"], arm, 6
        )
        fist = e.pivot("Elbow " + suffix, elbow, arm)
        e.cut_block(
            "Hammer fist " + suffix,
            (side * 3.22, -0.53, 2.40 + (0.69 if side == 1 else 0)),
            (2.03, 2.34, 2.94),
            "slate",
            fist,
            tilt=(0.19 + (0.14 if side == 1 else 0), side * -0.22, side * 0.08),
            bevel=0.25,
        )
