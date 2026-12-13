"""The four Mission 2 enemies built from the owner's Tripo models (raw/2026-12-13-feedback-mission-2-enemies-and-map.md).

Coordinates are Blender units after build.py has turned, scaled and centred a model: 1 unit = 1 stud, the creature
faces -Y, stands on z = 0 and is centred on x = 0, y = 0. +X is the creature's left. Bones are (name, parent, head,
tail); the Root bone sits at the origin and deforms nothing (Roblox's rule for imported rigs). Joint positions were
read off gridded front and side renders of each model.

rigid: vertices a test(position, (hue, saturation, value) of the texture there) claims are weighted to one bone only (a staff, a hat, a mushroom cap), after Blender's
automatic weights have done the rest. glow: how the emissive mask is drawn, from the texture's colours (hue in
degrees, saturation and value 0..1) and from regions of the body. lights: point lights and their bones, for Studio.
studio: the SurfaceAppearance's EmissiveStrength and the particle emitters hung on bones (write_data.py, Studio).
"""


def mirror(bones):
    """Adds an R twin (x negated) for every bone whose name ends in L."""
    out = list(bones)
    for name, parent, head, tail in bones:
        if name.endswith("L"):
            twin_parent = parent[:-1] + "R" if parent and parent.endswith("L") else parent
            out.append((name[:-1] + "R", twin_parent, (-head[0], head[1], head[2]), (-tail[0], tail[1], tail[2])))
    return out


def near_segment(p, a, b, r):
    ax, ay, az = a
    bx, by, bz = b
    dx, dy, dz = bx - ax, by - ay, bz - az
    t = ((p[0] - ax) * dx + (p[1] - ay) * dy + (p[2] - az) * dz) / (dx * dx + dy * dy + dz * dz)
    t = max(0.0, min(1.0, t))
    cx, cy, cz = ax + dx * t, ay + dy * t, az + dz * t
    return (p[0] - cx) ** 2 + (p[1] - cy) ** 2 + (p[2] - cz) ** 2 <= r * r


def shaman_staff(p, c):
    """The staff: brown wood, or the pale orb inside the crook (the purple hat brim and hand share its space)."""
    x, y, z = p
    h, s, v = c
    wood = 10 <= h <= 70 or (155 <= h <= 225 and v > 0.6)
    if z >= 4.6:  # the crook and the orb
        return -2.55 <= x <= -0.95 and -2.6 <= y <= -0.6 and wood
    return near_segment(p, (-1.66, -1.38, 0.0), (-1.55, -1.42, 4.8), 0.34) and wood


SPECS = {
    "VenomSpitter": {
        "source": "venom-spitter.glb", "turn": 0, "height": 4.2, "triangles": 7000,
        "bones": mirror([
            ("Root", None, (0, 0, 0), (0, 0, 0.5)),
            ("Body", "Root", (0, 1.2, 1.3), (0, -0.7, 2.4)),
            ("Head", "Body", (0, -0.7, 2.4), (0, -2.5, 3.2)),
            ("Throat", "Body", (0, -1.0, 1.3), (0, -2.1, 1.5)),
            ("ArmL", "Body", (1.45, -1.0, 2.0), (1.7, -1.1, 0.5)),
            ("HandL", "ArmL", (1.7, -1.1, 0.5), (2.0, -2.0, 0.05)),
            ("ThighL", "Body", (1.2, 1.4, 1.5), (1.8, 0.3, 1.0)),
            ("ShinL", "ThighL", (1.8, 0.3, 1.0), (2.0, 2.2, 0.45)),
            ("FootL", "ShinL", (2.0, 2.3, 0.35), (2.3, -0.1, 0.06)),
        ]),
        "rigid": [],
        "glow": {
            # the bright green gems on its back and flanks
            "colors": [{"h": (70, 160), "s": (0.65, 1.0), "v": (0.78, 1.0), "value": 1.0}],
            # the pale belly and throat: the front of the body below the mouth
            "regions": [{"test": lambda p, n: p[1] < -0.55 and abs(p[0]) < 1.45 and 0.25 < p[2] < 2.95 and n[1] < -0.2,
                         "value": 0.45}],
        },
        "lights": [("Belly", "Throat", (0, -2.0, 1.3), (150, 255, 90), 9, 1.3)],
        "pose": {"Head": (25, 0, 0), "ThighL": (-35, 0, 0), "ShinL": (40, 0, 0), "ArmR": (30, 0, 0)},
        "studio": {"glow": 1.5, "particles": [("Body", (0, 0.5, 3.7), "motes", (150, 255, 90))]},
    },
    "SporeShaman": {
        "source": "spore-shaman.glb", "turn": 135, "height": 6.8, "triangles": 8000,
        "bones": mirror([
            ("Root", None, (0, 0, 0), (0, 0, 0.5)),
            ("Body", "Root", (0, 0.1, 0.5), (0, 0.0, 3.1)),
            ("Head", "Body", (0, -0.2, 3.3), (0, -0.2, 4.4)),
            ("Hat", "Head", (0, 0.0, 4.4), (0, 0.3, 5.8)),
            ("HatTip", "Hat", (0, 0.6, 5.8), (0.1, 2.0, 6.0)),
            ("StaffArm", "Body", (-0.85, -0.1, 3.0), (-1.3, -1.1, 2.6)),
            ("Staff", "StaffArm", (-1.35, -1.3, 2.6), (-1.62, -1.45, 6.4)),
            ("OffArm", "Body", (0.85, 0.0, 3.0), (1.7, 0.1, 1.5)),  # not "ArmL": no mirrored twin, the right arm holds the staff
            ("LegL", "Body", (0.45, 0.1, 1.0), (0.5, 0.1, 0.05)),
        ]),
        "rigid": [
            ("Staff", shaman_staff),
            ("HatTip", lambda p, c: p[2] > 4.5 and p[1] > 0.95 and not shaman_staff(p, c)),
            ("Hat", lambda p, c: p[2] > 4.5 and not shaman_staff(p, c)),
        ],
        "glow": {
            # the hat's pale spots, the eyes, the staff's orb and the gills under the brim
            "colors": [{"h": (165, 215), "s": (0.08, 0.75), "v": (0.72, 1.0), "value": 1.0}],
            "regions": [],
        },
        "lights": [("Orb", "Staff", (-1.9, -1.55, 5.75), (120, 240, 255), 11, 1.6),
                   ("Eyes", "Head", (0, -0.9, 4.0), (110, 220, 255), 5, 0.8)],
        "pose": {"StaffArm": (60, 0, 0), "Head": (0, 0, 20), "HatTip": (0, 0, 25), "OffArm": (40, 0, 0)},
        "studio": {"glow": 2.2, "particles": [("Hat", (0, 0.2, 5.0), "spores", (140, 230, 255)),
                                              ("Staff", (-1.9, -1.55, 5.75), "sparkle", (150, 240, 255))]},
    },
    "MireBrute": {
        "source": "mire-brute.glb", "turn": 0, "height": 11.0, "triangles": 10000,
        "bones": mirror([
            ("Root", None, (0, 0, 0), (0, 0, 0.5)),
            ("Hips", "Root", (0, 0.2, 4.4), (0, 0.2, 5.6)),
            ("Chest", "Hips", (0, 0.2, 5.6), (0, 0.0, 8.3)),
            ("Head", "Chest", (0, -0.5, 8.4), (0, -1.0, 10.4)),
            ("UpperArmL", "Chest", (3.0, 0.3, 8.0), (3.9, 0.2, 6.0)),
            ("ForearmL", "UpperArmL", (3.9, 0.2, 6.0), (4.0, -0.1, 3.7)),
            ("FistL", "ForearmL", (4.0, -0.1, 3.7), (4.0, -0.4, 1.7)),
            ("ShroomL", "UpperArmL", (2.9, 0.8, 9.7), (2.9, 0.8, 10.9)),
            ("ThighL", "Hips", (1.2, 0.2, 4.4), (1.3, 0.0, 2.3)),
            ("ShinL", "ThighL", (1.3, 0.0, 2.3), (1.4, -0.2, 0.4)),
        ]),
        "rigid": [
            ("ShroomL", lambda p, c: p[2] > 9.75 and p[0] > 2.05),
            ("ShroomR", lambda p, c: p[2] > 9.75 and p[0] < -2.05),
        ],
        "glow": {
            "colors": [
                {"h": (20, 55), "s": (0.45, 1.0), "v": (0.78, 1.0), "value": 1.0},  # the amber eyes
                {"h": (180, 215), "s": (0.2, 0.85), "v": (0.6, 1.0), "value": 1.0},  # the blue mushrooms
            ],
            "regions": [],
        },
        "lights": [("Eyes", "Head", (0, -1.4, 9.3), (255, 170, 60), 7, 1.0),
                   ("ShroomLightL", "ShroomL", (2.9, 0.8, 10.5), (110, 215, 255), 7, 0.9),
                   ("ShroomLightR", "ShroomR", (-2.8, 0.8, 10.5), (110, 215, 255), 7, 0.9)],
        "pose": {"UpperArmL": (-70, 0, 0), "ForearmL": (-40, 0, 0), "Head": (0, 0, 25), "ThighR": (40, 0, 0)},
        "studio": {"glow": 2.2, "particles": [("ShroomL", (2.9, 0.8, 10.6), "spores", (120, 215, 255)),
                                              ("ShroomR", (-2.8, 0.8, 10.6), "spores", (120, 215, 255))]},
    },
    "MyceliumOverlord": {
        "source": "mycelium-overlord.glb", "turn": 90, "height": 22.0, "triangles": 18000,
        "bones": mirror([
            ("Root", None, (0, 0, 0), (0, 0, 1.0)),
            ("Hips", "Root", (0, 0.3, 6.6), (0, 0.3, 8.2)),
            ("Spine", "Hips", (0, 0.3, 8.2), (0, 0.0, 12.8)),
            ("Head", "Spine", (0, -0.4, 13.2), (0, -1.5, 15.6)),
            ("Cap", "Head", (0, 0.0, 16.0), (0, 0.0, 21.0)),
            ("UpperArmL", "Spine", (4.3, 0.3, 12.2), (5.2, 0.3, 9.0)),
            ("ForearmL", "UpperArmL", (5.2, 0.3, 9.0), (5.8, 0.0, 5.8)),
            ("ClawL", "ForearmL", (5.8, 0.0, 5.8), (5.9, -0.3, 2.8)),
            ("ShroomL", "UpperArmL", (4.6, 0.2, 13.4), (4.6, 0.2, 15.2)),
            ("ThighL", "Hips", (1.8, 0.3, 6.8), (2.0, 0.2, 3.6)),
            ("ShinL", "ThighL", (2.0, 0.2, 3.6), (2.4, 0.0, 0.6)),
        ]),
        "rigid": [
            # the cap's rim dips to z 15.7 at its edge; the pauldrons' mushrooms reach 15.3
            ("Cap", lambda p, c: p[2] > 15.6),
            ("ShroomL", lambda p, c: p[0] > 3.3 and 13.3 < p[2] <= 15.6),
            ("ShroomR", lambda p, c: p[0] < -3.3 and 13.3 < p[2] <= 15.6),
            ("UpperArmL", lambda p, c: p[0] > 3.1 and 11.3 < p[2] <= 13.3),
            ("UpperArmR", lambda p, c: p[0] < -3.1 and 11.3 < p[2] <= 13.3),
        ],
        "glow": {
            "colors": [
                # the cap's and pauldrons' pale spots, the eyes, the gills, the claws and the gauntlets' crystals
                {"h": (170, 225), "s": (0.1, 0.8), "v": (0.7, 1.0), "value": 1.0},
            ],
            # the heart crystal in the chest
            "regions": [{"test": lambda p, n: abs(p[0]) < 1.05 and 9.1 < p[2] < 12.5 and p[1] < -1.4, "value": 1.0}],
        },
        "lights": [("Core", "Spine", (0, -2.6, 10.8), (225, 110, 255), 12, 1.1),
                   ("Eyes", "Head", (0, -2.6, 15.2), (110, 235, 255), 9, 1.2),
                   ("ClawLightL", "ClawL", (6.0, -0.6, 3.8), (130, 215, 255), 9, 1.0),
                   ("ClawLightR", "ClawR", (-6.0, -0.6, 3.8), (130, 215, 255), 9, 1.0)],
        "pose": {"UpperArmL": (-80, 0, 0), "ForearmL": (-30, 0, 0), "Cap": (15, 0, 0), "ThighR": (35, 0, 0)},
        "studio": {"glow": 2.4, "particles": [("Cap", (0, 0, 16.3), "capspores", (150, 225, 255)),
                                              ("Spine", (0, -2.5, 10.8), "sparkle", (230, 130, 255)),
                                              ("ShroomL", (4.6, 0.2, 14.6), "spores", (140, 220, 255)),
                                              ("ShroomR", (-4.6, 0.2, 14.6), "spores", (140, 220, 255))]},
    },
}
