"""The four Mission 3 enemies built from the owner's Tripo models (raw/2026-12-13-feedback-mission-3-crystal-spore-grotto.md).

Same conventions as assets/models/mission2_enemies/specs.py, whose pipeline builds them: Blender units after the build
has turned, scaled and centred a model (1 unit = 1 stud, the creature faces -Y, stands on z = 0, centred on x = 0,
y = 0, +X is the creature's left). Bones are (name, parent, head, tail); the Root bone sits at the origin and deforms
nothing. Joint positions were read off gridded renders from five sides and slices of each model's vertices.

rigid: vertices a test(position, (hue, saturation, value) of the texture there) claims are weighted to one bone only.
glow: the emissive mask, from the texture's colours (hue in degrees, saturation and value 0..1) and regions of the body.
lights: point lights on bones, for Studio. studio: the SurfaceAppearance's EmissiveStrength and particle emitters.
"""


def mirror(bones):
    """Adds an R twin (x negated) for every bone whose name ends in L."""
    out = list(bones)
    for name, parent, head, tail in bones:
        if name.endswith("L"):
            twin_parent = parent[:-1] + "R" if parent and parent.endswith("L") else parent
            out.append((name[:-1] + "R", twin_parent, (-head[0], head[1], head[2]), (-tail[0], tail[1], tail[2])))
    return out


def bark(c):
    """The Spore Stalker's brown bark and green moss (not its mushrooms)."""
    h, s, v = c
    return (5 <= h <= 60 and s > 0.25) or (60 < h <= 140 and v < 0.62)


SPECS = {
    "CrystalCrawler": {
        # an armoured quadruped, a tortoise of granite plates and cyan quartz spines; faced +Y as delivered
        "source": "crystal-crawler.glb", "turn": 180, "height": 6.5, "triangles": 9000,
        "bones": mirror([
            ("Root", None, (0, 0, 0), (0, 0, 0.5)),
            ("Body", "Root", (0, 1.5, 2.9), (0, -1.3, 3.2)),
            ("Head", "Body", (0, -1.5, 3.1), (0, -2.9, 3.25)),
            ("Jaw", "Head", (0, -1.9, 2.6), (0, -2.9, 2.3)),
            ("Tail", "Body", (0, 2.6, 2.3), (0, 3.8, 1.2)),
            ("FrontLegL", "Body", (2.2, -1.5, 3.3), (2.5, -2.1, 1.7)),
            ("FrontFootL", "FrontLegL", (2.5, -2.1, 1.7), (2.5, -2.6, 0.2)),
            ("BackLegL", "Body", (1.9, 1.45, 3.2), (1.9, 1.25, 1.7)),
            ("BackFootL", "BackLegL", (1.9, 1.25, 1.7), (2.0, 2.0, 0.2)),
        ]),
        # the lower jaw and its teeth, under the mouth line, in front of the chest plates
        "rigid": [("Jaw", lambda p, c: p[1] < -2.15 and p[2] < 2.6 and abs(p[0]) < 1.0)],
        "glow": {
            "colors": [
                {"h": (178, 215), "s": (0.5, 1.0), "v": (0.62, 1.0), "value": 1.0},  # the eyes, the mouth, crystal edges
                {"h": (180, 225), "s": (0.2, 0.5), "v": (0.72, 1.0), "value": 0.55},  # the pale quartz spines
            ],
            "regions": [],
        },
        "lights": [("Maw", "Head", (0, -2.7, 2.9), (110, 225, 255), 8, 1.1),
                   ("Spines", "Body", (0, 0.2, 5.6), (120, 220, 255), 11, 0.8)],
        "pose": {"FrontLegL": (-45, 0, 0), "FrontFootL": (30, 0, 0), "BackLegR": (35, 0, 0), "Head": (0, 0, 25),
                 "Jaw": (25, 0, 0), "Tail": (0, 0, 30)},
        "studio": {"glow": 2.0, "particles": [("Body", (0, 0.4, 6.2), "glint", (150, 235, 255)),
                                              ("Head", (0, -2.8, 2.7), "motes", (120, 225, 255))]},
    },
    "SporeStalker": {
        # a hunched treant of bark and moss under a curled mushroom cap, a garden of mushrooms and spore pods on its back
        "source": "spore-stalker.glb", "turn": 0, "height": 9.0, "triangles": 9000,
        "bones": mirror([
            ("Root", None, (0, 0, 0), (0, 0, 0.5)),
            ("Hips", "Root", (0, 1.0, 3.9), (0, 0.4, 5.0)),
            ("Chest", "Hips", (0, 0.4, 5.0), (0, -0.4, 6.2)),
            ("Head", "Chest", (0, -0.8, 6.2), (0, -2.4, 6.3)),
            ("Cap", "Head", (0, -1.8, 7.0), (0, -1.6, 8.9)),
            ("Shrooms", "Chest", (0, 0.9, 6.6), (0, 1.3, 7.8)),
            ("UpperArmL", "Chest", (1.6, -0.2, 5.5), (2.6, -0.6, 3.8)),
            ("ForearmL", "UpperArmL", (2.6, -0.6, 3.8), (2.3, -1.4, 2.3)),
            ("ClawL", "ForearmL", (2.3, -1.4, 2.3), (2.5, -2.2, 0.9)),
        ]) + [
            # the legs stand apart, the left a step ahead of the right: each has its own joints
            ("ThighL", "Hips", (0.72, 1.2, 3.9), (1.27, -0.1, 2.2)),
            ("ShinL", "ThighL", (1.27, -0.1, 2.2), (1.26, 0.0, 0.6)),
            ("FootL", "ShinL", (1.26, 0.0, 0.6), (1.3, -1.1, 0.1)),
            ("ThighR", "Hips", (-0.72, 1.3, 3.9), (-1.35, 1.35, 2.2)),
            ("ShinR", "ThighR", (-1.35, 1.35, 2.2), (-1.3, 1.0, 0.6)),
            ("FootR", "ShinR", (-1.3, 1.0, 0.6), (-1.3, -0.6, 0.1)),
        ],
        "rigid": [
            # the cap over the head, ahead of the back's mushrooms
            ("Cap", lambda p, c: p[2] > 6.95 and p[1] < -0.5),
            # the mushrooms and pods on the back: not bark, behind the neck and above the shoulders
            ("Shrooms", lambda p, c: p[1] > -0.35 and p[2] > 6.2 and abs(p[0]) < 2.2 and not bark(c)),
        ],
        "glow": {
            "colors": [
                {"h": (182, 222), "s": (0.18, 0.85), "v": (0.74, 1.0), "value": 1.0},  # the caps' pale spots, blue gills
                {"h": (282, 330), "s": (0.45, 1.0), "v": (0.78, 1.0), "value": 1.0},  # the magenta eyes
                {"h": (70, 115), "s": (0.35, 1.0), "v": (0.66, 1.0), "value": 0.7},  # the pale green spore pods
                {"h": (250, 282), "s": (0.3, 0.9), "v": (0.62, 1.0), "value": 0.3},  # the violet caps, softly
            ],
            "regions": [],
        },
        "lights": [("Eyes", "Head", (0, -2.3, 6.6), (220, 110, 255), 6, 0.9),
                   ("Cap", "Cap", (0, -1.9, 7.2), (150, 200, 255), 10, 0.8),
                   ("Pods", "Shrooms", (0, 1.6, 6.4), (170, 255, 120), 8, 0.7)],
        "pose": {"UpperArmL": (-70, 0, 0), "ForearmL": (-30, 0, 0), "Head": (0, 0, 20), "ThighR": (35, 0, 0),
                 "Cap": (15, 0, 0)},
        "studio": {"glow": 2.0, "particles": [("Cap", (0, -1.8, 7.6), "spores", (200, 140, 255)),
                                              ("Shrooms", (0, 1.2, 7.0), "toxic", (170, 255, 120))]},
    },
    "CrystalWingBat": {
        # a dark-furred bat with wings of cyan and lilac crystal; faced +X as delivered, wings raised in a V
        "source": "crystal-wing-bat.glb", "turn": -90, "height": 5.0, "triangles": 7000,
        "bones": mirror([
            ("Root", None, (0, 0, 0), (0, 0, 0.5)),
            ("Body", "Root", (0, 0.15, 0.9), (0, -0.85, 2.1)),
            ("Head", "Body", (0, -0.95, 2.25), (0, -1.85, 2.6)),
            ("WingL", "Body", (0.55, -0.3, 2.3), (1.4, -0.45, 3.4)),
            ("ForeWingL", "WingL", (1.4, -0.45, 3.4), (2.7, -0.7, 4.6)),
            ("WingTipL", "ForeWingL", (2.7, -0.7, 4.6), (3.8, -0.9, 4.95)),
            ("LegL", "Body", (0.3, 0.2, 0.9), (0.35, 0.25, 0.1)),
        ]) + [
            ("Tail", "Body", (0.05, 0.75, 0.9), (0.1, 1.45, 0.65)),
            ("TailTip", "Tail", (0.1, 1.45, 0.65), (1.5, 1.8, 0.55)),
        ],
        "rigid": [],
        "glow": {
            "colors": [
                {"h": (178, 215), "s": (0.45, 1.0), "v": (0.7, 1.0), "value": 1.0},  # the cyan eyes, bright crystal
                {"h": (185, 300), "s": (0.15, 0.7), "v": (0.66, 1.0), "value": 0.6},  # the crystal wings, lilac to cyan
            ],
            "regions": [],
        },
        "lights": [("Eyes", "Head", (0, -1.7, 2.75), (110, 235, 255), 6, 0.9),
                   ("Wings", "Body", (0, -0.4, 2.6), (190, 150, 255), 10, 0.8)],
        "pose": {"WingL": (0, 0, -40), "ForeWingL": (0, 0, -20), "WingR": (0, 0, 40), "Head": (20, 0, 0),
                 "TailTip": (0, 40, 0)},
        "studio": {"glow": 2.2, "particles": [("WingTipL", (3.6, -0.85, 4.8), "dust", (170, 220, 255)),
                                              ("WingTipR", (-3.6, -0.85, 4.8), "dust", (210, 160, 255))]},
    },
    "SporeBehemoth": {
        # the boss: a colossus of stone plates, crystals, moss and spotted mushrooms with a glowing heart crystal
        "source": "crystalline-spore.glb", "turn": -90, "height": 26.0, "triangles": 19500,
        "bones": mirror([
            ("Root", None, (0, 0, 0), (0, 0, 1.0)),
            ("Hips", "Root", (0, 0.4, 10.5), (0, 0.4, 13.5)),
            ("Chest", "Hips", (0, 0.4, 13.5), (0, -1.0, 17.5)),
            ("Head", "Chest", (0, -2.0, 18.0), (0, -6.0, 19.5)),
            ("UpperArmL", "Chest", (5.4, 0.2, 18.0), (7.8, 0.2, 12.2)),
            ("ForearmL", "UpperArmL", (7.8, 0.2, 12.2), (7.6, -1.4, 8.4)),
            ("ClawL", "ForearmL", (7.6, -1.4, 8.4), (7.4, -3.3, 4.8)),
            ("ThighL", "Hips", (2.1, 0.7, 11.0), (3.0, 0.3, 5.5)),
            ("ShinL", "ThighL", (3.0, 0.3, 5.5), (3.3, 0.6, 1.0)),
        ]),
        "rigid": [
            # the crown of crystals over the face
            ("Head", lambda p, c: p[2] > 21.5 and p[1] < -1.6),
        ],
        "glow": {
            "colors": [
                {"h": (180, 290), "s": (0.22, 1.0), "v": (0.66, 1.0), "value": 0.62},  # every crystal, cyan to lilac
                {"h": (182, 215), "s": (0.55, 1.0), "v": (0.8, 1.0), "value": 1.0},  # the eyes and the brightest edges
            ],
            # the heart crystal in the chest
            "regions": [{"test": lambda p, n: abs(p[0]) < 2.3 and 11.8 < p[2] < 15.6 and p[1] < -2.3, "value": 1.0}],
        },
        "lights": [("Heart", "Chest", (0, -3.4, 13.6), (150, 200, 255), 14, 1.2),
                   ("Eyes", "Head", (0, -6.2, 19.6), (110, 220, 255), 10, 1.2),
                   ("Crown", "Head", (0, -4.0, 23.5), (190, 160, 255), 12, 0.9),
                   ("ClawLightL", "ClawL", (7.5, -3.0, 5.5), (130, 215, 255), 9, 1.0),
                   ("ClawLightR", "ClawR", (-7.5, -3.0, 5.5), (130, 215, 255), 9, 1.0)],
        "pose": {"UpperArmL": (-80, 0, 0), "ForearmL": (-30, 0, 0), "Head": (20, 0, 0), "ThighR": (35, 0, 0)},
        "studio": {"glow": 1.4, "particles": [("Head", (0, -3.6, 24.5), "glint", (170, 225, 255)),
                                              ("Chest", (0, -3.4, 13.6), "sparkle", (160, 210, 255)),
                                              ("Chest", (0, 3.0, 20.0), "capspores", (210, 150, 255)),
                                              ("ClawL", (7.4, -3.2, 5.2), "dust", (150, 220, 255)),
                                              ("ClawR", (-7.4, -3.2, 5.2), "dust", (150, 220, 255))]},
    },
}
