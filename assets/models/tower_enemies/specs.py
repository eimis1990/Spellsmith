"""The endless tower's five new enemies, from the owner's Tripo models (raw/2026-12-16-feedback-tower-to-sixty.md): two
minions (the Cinder Scamp, the Frost Shardling) and three bosses (the Pyroclastic Djinn, the Glacial Titan, the
Soulreaver Lich), for stages 31 to 60 (wiki/entities/tower-enemies.md).

Same conventions as assets/models/mission2_enemies/specs.py, whose pipeline builds them: Blender units after the build
has turned, scaled and centred a model (1 unit = 1 stud, the creature faces -Y, stands on z = 0, centred on x = 0,
y = 0, +X is the creature's left). Bones are (name, parent, head, tail); the Root bone sits at the origin and deforms
nothing. Joint positions were read off gridded renders from four sides and slices of each model's vertices, taken in
this frame (studio's inspect scripts in the session, not kept).

surface: each texel's material from the colour map (rough, metal by hue, saturation and value; the glowing texels get
"glow"), so lava rock is matte, ice glossy, bone dry, chains iron: Tripo's own map called the ice metal and the lava rock
half-polished. bake: the full-detail model's relief is baked into a normal map before the decimation.
studio: the SurfaceAppearance's EmissiveStrength, particle emitters (bone, at, preset, colour[, size scale]), a boss's
staff (one of the game's staffs, enlarged, held in a hand: studio/build_mission2_enemies.luau) and variants (scaled
copies under other names, the tower's other minions).
"""


def mirror(bones):
    """Adds an R twin (x negated) for every bone whose name ends in L."""
    out = list(bones)
    for name, parent, head, tail in bones:
        if name.endswith("L"):
            twin_parent = parent[:-1] + "R" if parent and parent.endswith("L") else parent
            out.append((name[:-1] + "R", twin_parent, (-head[0], head[1], head[2]), (-tail[0], tail[1], tail[2])))
    return out


# Materials by colour (hue in degrees, saturation and value 0..1). The first rule that takes a texel wins.
LAVA_SURFACE = {
    "default": (0.9, 0.0),
    "rules": [
        {"h": (0, 360), "s": (0, 1), "v": (0, 0.3), "rough": 0.94, "metal": 0.0},  # charred basalt, porous and dull
        {"h": (0, 45), "s": (0.3, 1), "v": (0.3, 0.62), "rough": 0.86, "metal": 0.0},  # the cooling crust by the cracks
        {"h": (330, 360), "s": (0.3, 1), "v": (0.3, 0.62), "rough": 0.86, "metal": 0.0},
    ],
    "glow": (0.55, 0.0),  # molten lava: a soft sheen under its own light
    "detail": 0.4,
}
ICE_SURFACE = {
    "default": (0.5, 0.0),
    "rules": [
        {"h": (0, 360), "s": (0, 0.25), "v": (0.5, 1), "rough": 0.93, "metal": 0.0},  # fur and snow, bluish white
        {"h": (0, 360), "s": (0, 0.3), "v": (0, 0.5), "rough": 0.8, "metal": 0.0},  # leather straps, fur's shadows
        {"h": (175, 215), "s": (0.25, 1), "v": (0.78, 1), "rough": 0.12, "metal": 0.0},  # clear, bright ice facets
        {"h": (175, 240), "s": (0.25, 1), "v": (0.2, 0.78), "rough": 0.24, "metal": 0.0},  # the body's blue ice
    ],
    "glow": (0.1, 0.0),
    "detail": 0.35,
}
LICH_SURFACE = {
    "default": (0.88, 0.0),
    "rules": [
        {"h": (20, 75), "s": (0.08, 0.5), "v": (0.3, 1), "rough": 0.58, "metal": 0.0},  # bone and horn, dry, worn smooth
        {"h": (0, 360), "s": (0, 0.08), "v": (0.18, 0.7), "rough": 0.38, "metal": 0.85},  # chains, shackles, lantern iron
        {"h": (180, 320), "s": (0.12, 1), "v": (0, 0.6), "rough": 0.96, "metal": 0.0},  # the violet robe and hood
    ],
    "glow": (0.18, 0.0),  # lantern glass, gems, the ghostly hem
    "detail": 0.4,
}

LAVA_GLOW = {
    "colors": [
        {"h": (5, 62), "s": (0.45, 1.0), "v": (0.8, 1.0), "value": 1.0},  # molten cracks, flames, eyes
        {"h": (0, 32), "s": (0.6, 1.0), "v": (0.62, 0.8), "value": 0.5},  # the cracks' cooler rims
    ],
    "regions": [],
}
ICE_GLOW = {
    "colors": [
        {"h": (175, 205), "s": (0.2, 0.75), "v": (0.93, 1.0), "value": 0.7},  # the brightest ice, the eyes
        {"h": (175, 205), "s": (0.25, 1.0), "v": (0.82, 0.93), "value": 0.3},  # a cold inner light along the facets
    ],
    "regions": [],
}
SOUL_GLOW = {
    "colors": [
        {"h": (130, 190), "s": (0.35, 1.0), "v": (0.5, 1.0), "value": 1.0},  # soulfire: lanterns, eyes, gems, wisps
        {"h": (130, 190), "s": (0.35, 1.0), "v": (0.32, 0.5), "value": 0.45},
    ],
    "regions": [],
}


def bone_colour(c):
    """The Lich's khaki bone and horn."""
    h, s, v = c
    return 20 <= h <= 75 and 0.08 <= s <= 0.5 and v >= 0.3


EMBER = (255, 150, 60)
FLAME = (255, 140, 50)
FROST = (205, 235, 255)
SOUL = (120, 255, 175)

SPECS = {
    "CinderScamp": {
        # a small hunched imp of black lava rock split by glowing cracks, a flame crest and a flame-tipped tail; faced +Y
        "source": "cinder-scamp.glb", "turn": 180, "height": 5.5, "triangles": 9000,
        "surface": LAVA_SURFACE, "bake": True,
        "bones": mirror([
            ("Root", None, (0, 0, 0), (0, 0, 0.4)),
            ("Hips", "Root", (0, -0.3, 1.55), (0, -0.35, 2.2)),
            ("Chest", "Hips", (0, -0.35, 2.2), (0, -0.5, 3.0)),
            ("Head", "Chest", (0, -0.5, 3.1), (0, -1.9, 3.7)),
            ("UpperArmL", "Chest", (1.25, -0.3, 2.65), (1.65, -0.2, 1.95)),
            ("ForearmL", "UpperArmL", (1.65, -0.2, 1.95), (1.8, -0.7, 1.35)),
            ("ClawL", "ForearmL", (1.8, -0.7, 1.35), (1.85, -1.0, 0.85)),
            ("ThighL", "Hips", (0.6, -0.3, 1.5), (0.85, -0.5, 0.75)),
            ("ShinL", "ThighL", (0.85, -0.5, 0.75), (0.85, -0.5, 0.3)),
            ("FootL", "ShinL", (0.85, -0.5, 0.3), (0.95, -1.25, 0.08)),
        ]) + [
            ("Tail", "Hips", (0, 0.35, 1.3), (0, 1.3, 0.7)),
            ("TailTip", "Tail", (0, 1.3, 0.7), (0, 2.05, 1.6)),
        ],
        "rigid": [],
        "glow": LAVA_GLOW,
        "lights": [("Core", "Chest", (0, -0.9, 2.5), EMBER, 9, 1.1),
                   ("Crest", "Head", (0, -1.2, 5.0), FLAME, 7, 0.9),
                   ("TailFlame", "TailTip", (0, 2.1, 1.5), FLAME, 6, 0.9)],
        "pose": {"UpperArmL": (-70, 0, 0), "ForearmL": (-30, 0, 0), "Head": (0, 0, 20), "ThighR": (35, 0, 0),
                 "TailTip": (0, 0, 30)},
        "studio": {"glow": 2.2,
                   "particles": [("Head", (0, -1.2, 5.1), "flames", FLAME, 0.45),
                                 ("TailTip", (0, 2.1, 1.6), "flames", FLAME, 0.4),
                                 ("Chest", (0, -0.4, 2.8), "embers", EMBER)],
                   # the Cinder Brute: the same imp grown to a hulk, the Inferno's heavy (Config.Tower.themes)
                   "variants": [{"name": "CinderBrute", "scale": 1.65}]},
    },
    "FrostShardling": {
        # a stocky ice troll of blue crystal plates, white fur and curled horns; faced +Y
        "source": "frost-shardling.glb", "turn": 180, "height": 6.5, "triangles": 9000,
        "surface": ICE_SURFACE, "bake": True,
        "bones": mirror([
            ("Root", None, (0, 0, 0), (0, 0, 0.5)),
            ("Hips", "Root", (0, 0.0, 1.9), (0, 0.0, 2.7)),
            ("Chest", "Hips", (0, 0.0, 2.7), (0, -0.3, 4.2)),
            ("Head", "Chest", (0, -0.4, 4.5), (0, -1.7, 5.3)),
            ("UpperArmL", "Chest", (1.55, 0.2, 3.7), (1.95, 0.45, 2.75)),
            ("ForearmL", "UpperArmL", (1.95, 0.45, 2.75), (2.0, -0.05, 1.8)),
            ("ClawL", "ForearmL", (2.0, -0.05, 1.8), (2.0, -0.3, 1.15)),
            ("ThighL", "Hips", (0.75, 0.0, 1.85), (0.95, -0.2, 1.0)),
            ("ShinL", "ThighL", (0.95, -0.2, 1.0), (0.95, -0.1, 0.35)),
            ("FootL", "ShinL", (0.95, -0.1, 0.35), (1.1, -0.95, 0.1)),
        ]) + [
            ("Tail", "Hips", (0, 0.9, 2.0), (0, 1.85, 1.7)),
        ],
        "rigid": [],
        "glow": ICE_GLOW,
        "lights": [("Eyes", "Head", (0, -1.75, 5.25), (150, 220, 255), 6, 0.9),
                   ("Core", "Chest", (0, -1.2, 3.6), (130, 210, 255), 8, 0.6)],
        "pose": {"UpperArmL": (-70, 0, 0), "ForearmL": (-30, 0, 0), "Head": (0, 0, 20), "ThighR": (35, 0, 0)},
        "studio": {"glow": 1.2,
                   "particles": [("Chest", (0, 0.3, 4.4), "frost", FROST, 0.7),
                                 ("Head", (0, -0.6, 6.2), "snow", (230, 245, 255))]},
    },
    "PyroclasticDjinn": {
        # the Inferno's boss: a towering demon of black lava armour seamed with fire, a flaming crown and horns, wings of
        # flame; faced +X as delivered. Holds the Jeweled Crescent, enlarged (the owner, 2026-12-16).
        "source": "pyroclastic-djinn.glb", "turn": -90, "height": 24.0, "triangles": 19500,
        "surface": LAVA_SURFACE, "bake": True,
        "bones": mirror([
            ("Root", None, (0, 0, 0), (0, 0, 1.0)),
            ("Hips", "Root", (0, -0.8, 9.6), (0, -0.8, 11.8)),
            ("Chest", "Hips", (0, -0.8, 11.8), (0, -1.0, 15.8)),
            ("Head", "Chest", (0, -1.4, 16.4), (0, -3.4, 18.4)),
            ("WingL", "Chest", (1.9, 1.4, 17.2), (6.8, 3.0, 22.0)),
            ("UpperArmL", "Chest", (4.5, -0.5, 15.6), (5.8, 0.1, 12.2)),
            ("ForearmL", "UpperArmL", (5.8, 0.1, 12.2), (5.4, -1.2, 8.5)),
            ("HandL", "ForearmL", (5.4, -1.2, 8.5), (5.7, -1.7, 6.0)),
            ("ThighL", "Hips", (2.0, -0.6, 9.4), (2.6, -1.3, 4.9)),
            ("ShinL", "ThighL", (2.6, -1.3, 4.9), (2.8, -0.6, 1.6)),
            ("FootL", "ShinL", (2.8, -0.6, 1.6), (3.2, -3.0, 0.3)),
        ]),
        "rigid": [
            # the wings above the shoulder plates, all behind the back: one rigid wing each, flapped from its root
            ("WingL", lambda p, c: p[2] > 17.3 and p[1] > 0.9 and p[0] > 1.5),
            ("WingR", lambda p, c: p[2] > 17.3 and p[1] > 0.9 and p[0] < -1.5),
            # the horns and the flaming crown
            ("Head", lambda p, c: p[2] > 18.6 and p[1] < 0.6 and abs(p[0]) < 2.5),
        ],
        "glow": LAVA_GLOW,
        "lights": [("Heart", "Chest", (0, -3.3, 13.5), EMBER, 16, 1.2),
                   ("Eyes", "Head", (0, -3.4, 18.0), (255, 200, 90), 9, 1.0),
                   ("Crown", "Head", (0, -2.0, 20.2), FLAME, 10, 0.9),
                   ("WingGlowL", "WingL", (6.0, 2.8, 21.0), FLAME, 14, 0.8),
                   ("WingGlowR", "WingR", (-6.0, 2.8, 21.0), FLAME, 14, 0.8)],
        "pose": {"UpperArmL": (-80, 0, 0), "ForearmL": (-30, 0, 0), "Head": (20, 0, 0), "ThighR": (35, 0, 0),
                 "WingL": (0, 0, -25)},
        "studio": {"glow": 2.0,
                   "particles": [("Head", (0, -1.9, 20.2), "flames", FLAME, 2.0),
                                 ("WingL", (6.6, 3.0, 22.2), "flames", FLAME, 2.4),
                                 ("WingR", (-6.6, 3.0, 22.2), "flames", FLAME, 2.4),
                                 ("Chest", (0, 0.8, 14.0), "embers", EMBER, 3.0),
                                 ("HandL", (5.7, -1.7, 6.6), "embers", EMBER, 1.8)],
                   # the right hand's fist, the staff upright through it, its front to the creature's front
                   "staff": {"item": "Staff04", "bone": "HandR", "at": (-5.65, -1.6, 7.0), "scale": 2.6,
                             "up": (0, 0, 1), "ahead": (0, -1, 0), "grip": 0.0}},
    },
    "GlacialTitan": {
        # the Glacier's boss: a bearded giant in plates of blue ice over white fur, horned helm, ice-spiked fists; faced
        # +Y. Holds the Silver Horns, enlarged (the owner, 2026-12-16).
        "source": "glacial-titan.glb", "turn": 180, "height": 26.0, "triangles": 19500,
        "surface": ICE_SURFACE, "bake": True,
        "bones": mirror([
            ("Root", None, (0, 0, 0), (0, 0, 1.0)),
            ("Hips", "Root", (0, 0.0, 10.4), (0, 0.0, 12.8)),
            ("Chest", "Hips", (0, 0.0, 12.8), (0, -0.6, 18.2)),
            ("Head", "Chest", (0, -0.9, 18.6), (0, -3.6, 21.0)),
            ("UpperArmL", "Chest", (5.6, 0.4, 16.6), (6.8, 1.2, 12.6)),
            ("ForearmL", "UpperArmL", (6.8, 1.2, 12.6), (7.0, -0.1, 7.6)),
            ("HandL", "ForearmL", (7.0, -0.1, 7.6), (7.2, -0.6, 4.9)),
            ("ThighL", "Hips", (2.6, 0.1, 10.4), (3.1, -0.6, 5.8)),
            ("ShinL", "ThighL", (3.1, -0.6, 5.8), (3.6, 0.0, 1.6)),
            ("FootL", "ShinL", (3.6, 0.0, 1.6), (3.9, -3.0, 0.4)),
        ]),
        "rigid": [
            # the helm and its horns (not the shoulder spikes beside them)
            ("Head", lambda p, c: p[2] > 20.6 and abs(p[0]) < 5.0),
        ],
        "glow": ICE_GLOW,
        "lights": [("Eyes", "Head", (0, -3.9, 20.5), (150, 220, 255), 10, 1.0),
                   ("Buckle", "Hips", (0, -3.7, 10.8), (130, 210, 255), 12, 0.8),
                   ("HandLightL", "HandL", (7.2, -0.6, 5.6), (150, 220, 255), 9, 0.7)],
        "pose": {"UpperArmL": (-80, 0, 0), "ForearmL": (-30, 0, 0), "Head": (20, 0, 0), "ThighR": (35, 0, 0)},
        "studio": {"glow": 1.1,
                   "particles": [("Chest", (0, 0.6, 18.6), "frost", FROST, 3.2),
                                 ("Head", (0, -1.4, 24.0), "snow", (230, 245, 255), 3.0),
                                 ("HandL", (7.2, -0.6, 5.0), "frost", FROST, 1.8),
                                 ("HandR", (-7.2, -0.6, 5.0), "frost", FROST, 1.8)],
                   "staff": {"item": "Staff02", "bone": "HandR", "at": (-7.2, -0.45, 5.9), "scale": 3.2,
                             "up": (0, 0, 1), "ahead": (0, -1, 0), "grip": 0.0}},
    },
    "SoulreaverLich": {
        # the last boss: a horned skeleton lord in a tattered violet robe that ends in green ghost-flame, chains looped from
        # its shoulders to its wrists, two soul lanterns hanging from its pauldrons; faced +Y. It floats.
        "source": "soulreaver-lich.glb", "turn": 180, "height": 24.0, "triangles": 19500,
        "surface": LICH_SURFACE, "bake": True,
        "bones": mirror([
            ("Root", None, (0, 0, 0), (0, 0, 1.0)),
            ("Hips", "Root", (0, -0.9, 9.5), (0, -1.0, 12.5)),
            ("Robe", "Hips", (0, -0.8, 9.0), (0, 0.2, 2.2)),
            ("Chest", "Hips", (0, -1.0, 12.5), (0, -1.2, 17.0)),
            ("Head", "Chest", (0, -1.4, 17.8), (0, -3.0, 20.0)),
            ("UpperArmL", "Chest", (4.2, -0.8, 16.0), (4.3, -0.5, 12.6)),
            ("ForearmL", "UpperArmL", (4.3, -0.5, 12.6), (5.0, -1.8, 10.3)),
            ("HandL", "ForearmL", (5.0, -1.8, 10.3), (5.3, -2.6, 8.0)),
            ("LanternL", "Chest", (5.83, -0.8, 16.3), (5.83, -0.8, 13.3)),
        ]),
        "rigid": [
            # the horns and the hood's peak
            ("Head", lambda p, c: p[2] > 20.6),
            # each lantern below the pauldron, glass and iron (not the bone spikes): it swings from its top
            ("LanternL", lambda p, c: p[0] > 5.0 and 13.1 < p[2] < 16.2 and -1.9 < p[1] < 0.35 and not bone_colour(c)),
            ("LanternR", lambda p, c: p[0] < -5.0 and 13.1 < p[2] < 16.2 and -1.9 < p[1] < 0.35 and not bone_colour(c)),
        ],
        "glow": SOUL_GLOW,
        "lights": [("Eyes", "Head", (0, -3.6, 19.6), SOUL, 10, 1.2),
                   ("LanternGlowL", "LanternL", (5.83, -0.8, 14.6), SOUL, 14, 1.1),
                   ("LanternGlowR", "LanternR", (-5.83, -0.8, 14.6), SOUL, 14, 1.1),
                   ("Ribs", "Chest", (0, -3.2, 14.5), (110, 255, 170), 12, 0.7),
                   ("Hem", "Robe", (0, 0.0, 2.0), (90, 255, 180), 14, 0.8)],
        "pose": {"UpperArmL": (-80, 0, 0), "ForearmL": (-30, 0, 0), "Head": (20, 0, 0), "LanternR": (25, 0, 0),
                 "Robe": (15, 0, 0)},
        "studio": {"glow": 2.4,
                   "particles": [("LanternL", (5.83, -0.8, 14.6), "soulfire", SOUL, 0.9),
                                 ("LanternR", (-5.83, -0.8, 14.6), "soulfire", SOUL, 0.9),
                                 ("Robe", (0, 0.4, 1.4), "wisps", (110, 255, 185), 3.0),
                                 ("Head", (0, -2.4, 21.2), "wisps", (130, 255, 190), 1.4)],
                   # the Crypt Wraith: a lesser lich at a third of the size, the Crypt's caster (Config.Tower.themes)
                   "variants": [{"name": "CryptWraith", "scale": 0.34}]},
    },
}
