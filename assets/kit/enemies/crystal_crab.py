"""Crystal Guardian. The jaw pivots and each leg segment can be posed independently."""

from math import cos, sin, tau

from mathutils import Vector


def shell(e, body):
    # The overhanging rim and darker underbody keep the eyes and heart readable from above.
    for name, sections, mats in [
        (
            "Thorax",
            [(1.03, 1.56, 1.18), (1.36, 2.38, 1.71), (2.28, 3.04, 2.07), (3.00, 2.60, 1.71)],
            ["indigo", "purple", "amethyst"],
        ),
        (
            "Amethyst carapace",
            [
                (2.53, 2.60, 1.78),
                (2.86, 3.42, 2.14),
                (3.36, 3.56, 2.24),
                (3.87, 2.69, 1.85),
                (4.13, 1.45, 0.99),
            ],
            ["amethyst", "violet", "purple"],
        ),
    ]:
        rings = []
        for j, (z, xr, yr) in enumerate(sections):
            ring = []
            for i in range(12):
                a = tau * (i + 0.5) / 12
                ring.append((xr * cos(a), 0.16 + yr * sin(a), z + 0.12 * cos(2 * a) + 0.11 * sin(a)))
            rings.append(ring)
        e.sweep(
            name, rings, mats, lambda j, i: 2 if j == 0 else 1 if j >= 2 and i % 3 == 0 else 0, parent=body
        )

    # All three blades grow through the shell. Their dark-blue heels give the ice a visible thickness.
    for i, (base, tip, width, depth) in enumerate(
        [
            ((-2.03, -0.10, 3.52), (-1.27, 0.91, 5.98), 0.69, 0.55),
            ((-0.48, 0.16, 3.64), (0.55, 1.31, 7.10), 0.88, 0.70),
            ((1.24, 0.17, 3.52), (2.14, 1.04, 5.91), 0.68, 0.54),
        ]
    ):
        a, b = Vector(base), Vector(tip)
        pivot = e.pivot(f"Dorsal spine {i + 1}", base, body)
        stations = [
            (0, 0.64, 0.65),
            (0.12, 0.98, 0.90),
            (0.30, 1, 1),
            (0.67, 0.81, 0.82),
            (0.86, 0.50, 0.55),
            (1, 0.022, 0.030),
        ]
        rows = [(*a.lerp(b, t), width * w, depth * d) for t, w, d in stations]
        e.tube(
            f"Blue carapace blade {i + 1}",
            rows,
            ["spine blue", "spine cyan", "spine light", "spine heel"],
            pivot,
            6,
            lambda j, k: 3 if j == 0 else (2 if k in (0, 5) else 0 if k in (2, 3) else 1),
        )
    for side, suffix in [(-1, "R"), (1, "L")]:
        guardian_eye(e, body, side, suffix)

    # A cut stone seen from the front: table, girdle and pavilion, with its point downward.
    outline = [(0, 2.71), (0.59, 2.18), (0.53, 1.91), (0, 1.36), (-0.53, 1.91), (-0.59, 2.18)]
    points = [(x, -1.87, z) for x, z in outline] + [
        (x * 0.60, -2.29, 2.07 + (z - 2.07) * 0.54) for x, z in outline
    ]
    faces = [tuple(range(6)), tuple(range(6, 12))]
    indices = [1, 0]
    for i in range(6):
        n = (i + 1) % 6
        faces.append((i, n, n + 6, i + 6))
        indices.append(1 if i in (0, 2, 3) else 0)
    e.mesh("Rose heart", points, faces, ["heart", "rose"], indices, parent=body)


def guardian_eye(e, body, side, suffix):
    center = Vector((side * 1.07, -2.16, 3.28))
    e.tube(
        "Eyestalk " + suffix,
        [
            (side * 0.78, -1.70, 2.40, 0.23, 0.22),
            (side * 0.91, -1.96, 2.95, 0.28, 0.24),
            (*center, 0.35, 0.27),
        ],
        ["indigo"],
        body,
    )
    eye = e.pivot("Gaze " + suffix, center, body)

    def point(u, v, depth):
        return center + Vector((side * u, -depth, v + 0.30 * u))

    # From the back of the socket to the convex pink lens. Local +u points out from the nose.
    outline = [
        (-0.61, 0.01),
        (-0.37, 0.22),
        (0.08, 0.30),
        (0.49, 0.26),
        (0.59, 0.10),
        (0.42, -0.14),
        (0.09, -0.26),
        (-0.29, -0.20),
    ]
    rings = []
    for depth, xscale, zscale in [
        (-0.20, 0.76, 0.76),
        (0.025, 1, 1),
        (0.18, 0.95, 0.96),
        (0.235, 0.80, 0.74),
        (0.31, 0.67, 0.62),
        (0.36, 0.37, 0.38),
    ]:
        rings.append([point(u * xscale, v * zscale, depth) for u, v in outline])
    e.sweep(
        "Cut rose eye in socket " + suffix,
        rings,
        ["rose iris", "indigo", "eye rim", "rose"],
        parent=eye,
        slot=lambda j, i: 1 if j < 2 else 2 if j == 2 else 3 if j == 3 else 0,
    )
    # A directional pupil stays dark against the pink gem at mission-camera distance.
    pupil = [
        (-0.028, 0.116),
        (0.059, 0.049),
        (0.048, -0.057),
        (-0.021, -0.120),
        (-0.10, -0.04),
        (-0.09, 0.049),
    ]
    iris = [[point(2.40 * u, 1.38 * v, depth) for u, v in pupil] for depth in (0.345, 0.373)]
    e.sweep("Garnet iris " + suffix, iris, ["eye rim"], parent=eye)
    rings = [[point(1.43 * u, 1.13 * v, depth) for u, v in pupil] for depth in (0.369, 0.389)]
    e.sweep("Amethyst pupil " + suffix, rings, ["pupil"], parent=eye)
    e.oval(
        "Eye reflection " + suffix,
        point(-0.087, 0.074, 0.394),
        (0.038, 0.017, 0.036),
        "glint",
        eye,
        sides=8,
        bands=4,
    )
    # The upper lid narrows to a sharp inner corner. Its top follows the shell, so the lens stays exposed.
    lid = [(-0.69, 0.10), (-0.44, 0.27), (0.40, 0.39), (0.63, 0.30), (0.44, 0.16), (-0.33, 0.105)]
    e.sweep(
        "Carved brow " + suffix,
        [[point(u, v, d) for u, v in lid] for d in (-0.11, 0.16, 0.245)],
        ["purple", "violet"],
        parent=body,
        slot=lambda j, i: 1 if i in (0, 1) else 0,
    )


def walking_leg(e, body, side, index, config):
    start, bend, ankle, toe = config

    def mirror(point):
        return Vector((side * point[0], point[1], point[2]))

    hip, knee, heel, foot = map(mirror, (start, bend, ankle, toe))
    suffix = ("L" if side == 1 else "R") + str(index + 1)
    upper = e.pivot("Hip " + suffix, hip, body)
    shin = e.pivot("Knee " + suffix, knee, upper)
    end = e.pivot("Ankle " + suffix, heel, shin)
    e.tube(
        "Coxa " + suffix,
        [(*hip, 0.40, 0.45), (*hip.lerp(knee, 0.34), 0.47, 0.53), (*hip.lerp(knee, 1.10), 0.39, 0.46)],
        ["purple"],
        upper,
    )
    e.tube(
        "Shin " + suffix,
        [
            (*knee.lerp(heel, -0.06), 0.43, 0.48),
            (*knee.lerp(heel, 0.32), 0.42, 0.45),
            (*knee.lerp(heel, 1.09), 0.26, 0.29),
        ],
        ["amethyst", "violet"],
        shin,
        7,
        lambda j, i: 1 if i == 1 else 0,
    )
    e.tube(
        "Foot " + suffix,
        [(*heel, 0.29, 0.31), (*heel.lerp(foot, 0.45), 0.23, 0.23), (*foot, 0.055, 0.06)],
        ["purple"],
        end,
        6,
    )


def claw(e, body, side):
    high = side == 1
    suffix = "L" if high else "R"
    shoulder = Vector((side * 2.35, -0.73, 2.67))
    elbow = Vector((side * (3.52 if high else 4.12), -1.10, 3.47 if high else 1.91))
    wrist = Vector((side * (4.05 if high else 5.22), -1.91 if high else -2.89, 4.90 if high else 1.55))
    upper = e.pivot("Claw shoulder " + suffix, shoulder, body)
    lower = e.pivot("Claw elbow " + suffix, elbow, upper)
    palm = e.pivot("Pincer wrist " + suffix, wrist, lower)
    e.tube(
        "Claw upper arm " + suffix,
        [(*shoulder, 0.59, 0.63), (*shoulder.lerp(elbow, 0.48), 0.70, 0.67), (*elbow, 0.51, 0.51)],
        ["purple"],
        upper,
    )
    e.tube(
        "Claw forearm " + suffix,
        [(*elbow, 0.59, 0.60), (*elbow.lerp(wrist, 0.46), 0.67, 0.66), (*wrist, 0.44, 0.53)],
        ["amethyst"],
        lower,
    )
    scale = 1.30 if high else 1.10
    # The lifted claw opens to the side. The low one points inward and toward the player.
    forward = Vector((0.93, -0.35, 0.04)) if high else Vector((0.83, -0.55, -0.03))
    up = Vector((-0.10, 0.01, 1)) if high else Vector((-0.58, 0.12, 0.80))
    up = (up - forward * up.dot(forward)).normalized()

    def jaw_point(x, z):
        return wrist + scale * (forward * x + up * z)

    def row(x, z, r, d):
        return (*jaw_point(x, z), r * scale, d * scale)

    colors = ["amethyst", "violet", "cyan", "cyan light"]
    e.tube(
        "Crusher and fixed finger " + suffix,
        [
            row(-0.32, -0.13, 0.53, 0.60),
            row(0.10, 0.30, 0.85, 0.82),
            row(0.25, 1.00, 0.79, 0.76),
            row(0.72, 1.62, 0.66, 0.63),
            row(1.43, 1.91, 0.54, 0.56),
            row(1.85, 1.85, 0.45, 0.48),
            row(2.34, 1.62, 0.30, 0.36),
            row(2.66, 1.30, 0.034, 0.045),
        ],
        colors,
        palm,
        8,
        lambda j, i: (3 if i == 1 else 2) if j >= 5 else (1 if i in (0, 1) else 0),
    )
    hinge = e.pivot("Moveable pincer " + suffix, jaw_point(0.22, 0.05), palm)
    e.tube(
        "Opposing finger " + suffix,
        [
            row(0.00, 0.09, 0.43, 0.57),
            row(0.59, -0.34, 0.49, 0.59),
            row(1.13, -0.45, 0.40, 0.48),
            row(1.62, -0.31, 0.31, 0.39),
            row(2.06, -0.07, 0.21, 0.27),
            row(2.40, 0.28, 0.028, 0.04),
        ],
        colors,
        hinge,
        8,
        lambda j, i: (3 if i == 1 else 2) if j >= 3 else 0,
    )


def guardian(e):
    body = e.pivot("Shell", (0, 0, 2.55))
    shell(e, body)
    legs = [
        ((2.34, -0.76, 2.42), (3.33, -1.86, 2.68), (3.88, -2.37, 1.40), (4.18, -2.79, 0.035)),
        ((2.46, 0.17, 2.44), (4.16, 0.37, 2.87), (5.15, 0.09, 1.57), (5.37, -0.18, 0.035)),
        ((2.15, 0.94, 2.47), (4.03, 1.99, 2.81), (5.39, 2.29, 1.49), (5.94, 2.66, 0.035)),
    ]
    for side in (-1, 1):
        for i, leg in enumerate(legs):
            walking_leg(e, body, side, i, leg)
        claw(e, body, side)
