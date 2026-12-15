"""The ten wizard capes (wiki/entities/wizard-capes.md): shapes, palettes and texture layout, shared by paint.py
(system Python, Pillow) and build.py (headless Blender). Pure Python: no bpy, no PIL.

Cape space, in studs: X to the wearer's right, Y up, Z out of their back. The origin is the top-back edge of the
upper torso, in the middle: the torso's top face is the plane y = 0 for z < 0 and its back face the plane z = 0 for
y < 0 (a 2-wide, 1.6-tall, 1-deep R15 torso). The cape lies on the shoulders, rolls over the back edge and hangs down
the back. Roblox's import turns Blender (x, y, z) into (-x, z, y), so build.py writes cape point (X, Y, Z) as Blender
(-X, Z, Y) and the imported model's space is cape space.

The sheet is a grid over (u, d): u from 0 (the wearer's left edge) to 1 across, d the distance down the back from the
edge, from -TOP (the run over the shoulders, measured along it) to the hem at L * hem(u). Bones: Root (at the origin,
deforms nothing: Roblox's rule), Collar (static: the shoulder run, collars, mantles and clasps), and three chains of
four bones, L, M and R, hanging down the back at u = CHAIN_U; the client turns them to swing and ripple the cape.
"""
import math

TOP = 0.75  # the texture's room above the back edge for the run over the shoulders (studs along the cloth)
CHAIN_U = (0.18, 0.5, 0.82)
BONES_PER_CHAIN = 4
THICK = 0.045  # the cloth's thickness

# texture layout, fractions of a 1024 x 1024 image from the top (PIL rows)
TEX = 1024
OUTER = (0.0, 0.66)    # the outside of the sheet: (u, d) warped to fill it
LINING = (0.67, 0.75)  # the inside of the sheet (and of the hood and collar)
TRIM = (0.76, 0.78)    # the rims, clasps: one flat trim colour
EXTRA = (0.79, 0.945)  # the design's extra piece's outside: (a, b) of the collar, hood, mantle or pauldrons
LEAVES = (0.955, 1.0)  # the Wildwood Mantle's leaf cards: four cells across (four leaf colours)
# (until the cloth was generated, 2026-12-13: OUTER 0-0.72, LINING 0.73-0.83, TRIM 0.84-0.87, EXTRA 0.88-0.95)

# how each cloth takes the light (paint.py's roughness map): velvet and wool soft, silk and film glossy
ROUGH = {"Wanderer": 0.88, "Ember": 0.72, "Frost": 0.5, "Wildwood": 0.9, "Astral": 0.7, "Storm": 0.8, "Tide": 0.38,
         "Holo": 0.18, "Void": 0.42, "Chrono": 0.45, "Sakura": 0.55, "Phoenix": 0.6, "Aurora": 0.32, "Abyss": 0.3,
         "Dragon": 0.5, "Geode": 0.62, "Phantom": 0.4, "Eclipse": 0.6, "Nebula": 0.5, "Archmage": 0.66}
# the extra piece's shape in studs (across, along), so its material keeps its proportions in the band
EXTRA_STUDS = {"hood": (1.5, 1.3), "collar": (1.9, 0.6), "mantle": (2.0, 1.0), "pauldrons": (3.6, 0.6),
               "capelet": (2.4, 1.2), "spines": (2.0, 0.6), "shards": (2.0, 0.6)}


def smoothstep(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- hems: fraction of L reached at each u (<= 1)

def hem_astral(u):
    """A shallow V: longest in the middle."""
    return 1.0 - 0.085 * abs(2 * u - 1) ** 1.35


def hem_ember(u):
    """Seven flame tongues, tips leaning to the wearer's right, the middle ones longest."""
    n = 7
    x = u * n
    k = min(n - 1, int(x))
    f = x - k  # 0..1 across one tongue: valleys at 0 and 1, tip at 0.5
    f = f + 0.12 * math.sin(2 * math.pi * f)  # lean
    profile = math.sin(math.pi * min(1.0, max(0.0, f))) ** 0.75
    tip = 1.0 - 0.035 * abs(k - 3)
    return tip - 0.15 * (1 - profile)


def hem_frost(u):
    """Eleven icicles, long and short in turn, sharp tips, slightly hollow sides."""
    n = 11
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    profile = (1 - abs(2 * f - 1)) ** 1.35
    tip = 1.0 if k % 2 == 0 else 0.94
    return tip - (0.13 if k % 2 == 0 else 0.07) * (1 - profile) - 0.01 * abs(k - 5) / 5


def _rand(k, salt=0.0):
    """A repeatable pseudo-random number in 0..1 for an integer k."""
    x = math.sin(k * 12.9898 + salt * 78.233) * 43758.5453
    return x - math.floor(x)


def hem_wanderer(u):
    """A plain, slightly worn straight hem, a little longer in the middle."""
    return 1.0 - 0.035 * abs(2 * u - 1) ** 1.6 - 0.012 * math.sin(u * 23.0) ** 2


def hem_wildwood(u):
    """Nine leaf tips of uneven length: rounded shoulders, pointed apexes, all meeting at the same valley."""
    n = 9
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    profile = (1 - abs(2 * f - 1)) ** 0.75
    tip = 1.0 - 0.05 * _rand(k, 1)
    return 0.87 + (tip - 0.87) * profile


def hem_storm(u):
    """A jagged lightning edge: eleven sharp points of uneven depth and lean, straight sides."""
    n = 11
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    skew = 0.3 + 0.4 * _rand(k, 2)  # where the point falls in its span
    profile = f / skew if f < skew else (1 - f) / (1 - skew)
    tip = 1.0 - 0.06 * _rand(k, 3)
    valley = lambda j: 0.84 - 0.05 * _rand(j, 4)  # noqa: E731  shared by the two points beside it
    base = valley(k) + (valley(k + 1) - valley(k)) * f
    return base + (tip - base) * profile


def hem_tide(u):
    """Six breaking waves: each rises slowly to its crest and falls away sharply."""
    n = 6
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    profile = (f / 0.78) ** 1.4 if f < 0.78 else (1 - (f - 0.78) / 0.22) ** 0.6
    return 0.88 + (0.995 - 0.02 * abs(k - 2.5) / 2.5 - 0.88) * profile


def hem_holo(u):
    """Two long tails: a deep V cut up the middle, the outer corners longest."""
    e = abs(2 * u - 1)
    notch = max(0.0, 1 - e / 0.3) ** 1.2
    return 1.0 - 0.05 * (1 - e) - 0.38 * notch


def hem_void(u):
    """Tattered into thirteen ragged strips of uneven length, with deep, narrow splits between them."""
    n = 13
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    de = 2 * min(f, 1 - f)  # 0 at a split, 1 down a strip's middle
    split = max(0.0, 1 - de / 0.3) ** 1.5
    tip = 1.0 - 0.12 * _rand(k, 5)
    j = k if f < 0.5 else k + 1  # the split this side of the strip
    bottom = 0.68 + 0.08 * _rand(j, 6)  # where the split ends, the same seen from both strips
    return tip + (bottom - tip) * split


def hem_chrono(u):
    """Five armoured panels, each ending in a point, the middle one longest."""
    n = 5
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    profile = 1 - abs(2 * f - 1)
    return 0.86 + (1.0 - 0.03 * abs(k - 2) - 0.86) * profile



# ---------------------------------------------------------------- the ten capes of 2026-12-14, tiers XI to XX

def hem_sakura(u):
    """Seven rounded cherry petals, each with the small notch at its tip a cherry petal has; the middle ones longest."""
    n = 7
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    e = abs(2 * f - 1)
    round_ = (1 - e * e) ** 0.5  # a half circle across the petal
    notch = max(0.0, 1 - e / 0.1) ** 1.4 * 0.035
    tip = 1.0 - 0.03 * abs(k - 3) / 3
    return 0.9 + (tip - 0.9) * round_ - notch


def hem_phoenix(u):
    """Nine long tail feathers fanning out, the middle one longest, each a slender point with gently curved sides."""
    n = 9
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    profile = (1 - abs(2 * f - 1)) ** 0.7
    tip = 1.0 - 0.1 * (abs(k - 4) / 4) ** 1.3
    return 0.8 + (tip - 0.8) * profile


def hem_aurora(u):
    """Long, flowing and soft: three broad, uneven swells, like silk lifted by a cold wind."""
    w = math.sin(2 * math.pi * (u * 2.6 + 0.15)) * 0.5 + 0.5
    return 1.0 - 0.045 * w - 0.03 * abs(2 * u - 1) ** 2


def hem_abyss(u):
    """Seven tentacles with rounded tips, parted by narrow splits that run deep; the middle ones longest."""
    n = 7
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    de = 2 * min(f, 1 - f)  # 0 at a split, 1 down a tentacle's middle
    tipround = (1 - (1 - de) ** 2) ** 0.35  # a rounded end
    tip = 1.0 - 0.07 * (abs(k - 3) / 3) ** 1.2 - 0.03 * _rand(k, 7)
    split = max(0.0, 1 - de / 0.3) ** 1.5
    j = k if f < 0.5 else k + 1
    bottom = 0.6 + 0.06 * _rand(j, 8)
    return min(tip * (0.92 + 0.08 * tipround), tip + (bottom - tip) * split)


def hem_dragon(u):
    """A dragon's wing: five bony points with four membranes curving up between them, the outer points shorter."""
    n = 4
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    tips = (0.93, 0.985, 1.0, 0.985, 0.93)
    a, b = tips[k], tips[k + 1]
    line = a + (b - a) * f
    return line - 0.15 * math.sin(math.pi * f) ** 0.85


def hem_geode(u):
    """Seven crystal points of uneven height, each with two flat facets that meet off-centre: cut stone."""
    n = 7
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    skew = 0.38 + 0.24 * _rand(k, 9)
    profile = f / skew if f < skew else (1 - f) / (1 - skew)
    tip = 1.0 - 0.08 * _rand(k, 10) - 0.025 * abs(k - 3) / 3
    valley = lambda j: 0.85 - 0.04 * _rand(j, 11)  # noqa: E731
    base = valley(k) + (valley(k + 1) - valley(k)) * f
    return base + (tip - base) * profile ** 1.1


def hem_phantom(u):
    """Eight long wisps that curl one way, like smoke drifting off a candle."""
    n = 8
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    skew = 0.68  # the point leans to the wearer's right
    profile = (f / skew) ** 1.6 if f < skew else ((1 - f) / (1 - skew)) ** 0.7
    tip = 1.0 - 0.08 * _rand(k, 12) - 0.03 * abs(k - 3.5) / 3.5
    return 0.78 + (tip - 0.78) * profile


def hem_eclipse(u):
    """Eleven sun rays with straight sides, long and short in turn, the middle ray longest."""
    n = 11
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    profile = 1 - abs(2 * f - 1)
    long_ = k % 2 == 0
    tip = (1.0 if long_ else 0.93) - 0.035 * abs(k - 5) / 5
    valley = 0.83
    return valley + (tip - valley) * profile ** (1.0 if long_ else 1.2)


def hem_nebula(u):
    """One long sweeping curve, longest in the middle, rising softly to the sides like a falling comet's tail."""
    e = abs(2 * u - 1)
    return 1.0 - 0.14 * e ** 1.7 - 0.012 * math.sin(e * 9) ** 2


def hem_archmage(u):
    """Regal: five broad rounded scallops, the middle one coming to a point, the whole hem longest in the middle."""
    n = 5
    x = u * n
    k = min(n - 1, int(x))
    f = x - k
    e = abs(2 * f - 1)
    scallop = (1 - e * e) ** 0.5
    point = (1 - e) ** 1.5 * 0.055 if k == 2 else 0.0
    tip = (0.945 if k == 2 else 0.97) - 0.045 * (abs(k - 2) / 2) ** 1.2
    return 0.9 + (tip - 0.9) * scallop + point


CAPES = {
    "Astral": {
        "name": "Astral Mantle",
        "L": 3.45, "TW": 1.9, "BW": 2.75,
        "wrap": 0.36,  # how far forward the top edge's ends lie on the shoulders
        "drape": 0.34,  # how far out from the legs the hem hangs
        "folds": 3, "fold_amp": 0.11,
        "hem": hem_astral, "cols": 64, "rows": 30,
        "extra": "collar",
        "glow": 1.8,  # the SurfaceAppearance's EmissiveStrength (studio/build_capes.luau)
        "clasps": True,
        "colors": {
            "top": (24, 20, 70), "bottom": (46, 30, 118), "lining": (104, 56, 168),
            "trim": (238, 182, 58), "trim_dark": (150, 98, 28), "star": (255, 222, 140), "star_cool": (214, 226, 255),
            "extra": (30, 22, 84),
        },
    },
    "Ember": {
        "name": "Ember Cloak",
        "L": 3.5, "TW": 1.9, "BW": 2.85,
        "wrap": 0.34, "drape": 0.38,
        "folds": 3, "fold_amp": 0.12,
        "hem": hem_ember, "cols": 84, "rows": 30,
        "extra": "hood",
        "glow": 2.2,
        "clasps": True,
        "colors": {
            "top": (84, 10, 18), "bottom": (156, 22, 26), "lining": (44, 16, 20),
            "trim": (214, 150, 52), "trim_dark": (120, 70, 20),
            "flame_outer": (232, 84, 22), "flame_mid": (252, 150, 36), "flame_core": (255, 226, 120),
            "extra": (132, 18, 24),
        },
    },
    "Frost": {
        "name": "Frostweave Cape",
        "L": 3.35, "TW": 1.9, "BW": 2.6,
        "wrap": 0.36, "drape": 0.3,
        "folds": 3, "fold_amp": 0.1,
        "hem": hem_frost, "cols": 88, "rows": 30,
        "extra": "mantle",
        "glow": 1.6,
        "clasps": False,  # the fur mantle covers the shoulders
        "colors": {
            "top": (232, 244, 255), "mid": (148, 204, 242), "bottom": (40, 104, 180), "lining": (22, 44, 92),
            "trim": (206, 222, 238), "trim_dark": (120, 150, 180), "flake": (236, 250, 255), "rune": (170, 236, 255),
            "extra": (244, 247, 252),
        },
    },
    "Wanderer": {
        "name": "Wanderer's Cloak",
        "L": 3.4, "TW": 1.9, "BW": 2.6,
        "wrap": 0.34, "drape": 0.3,
        "folds": 3, "fold_amp": 0.1,
        "hem": hem_wanderer, "cols": 48, "rows": 26,
        "extra": None,
        "glow": 0.0,
        "clasps": True,
        "colors": {
            "top": (112, 82, 58), "bottom": (138, 104, 72), "lining": (86, 70, 54),
            "trim": (150, 112, 62), "trim_dark": (72, 52, 34), "stitch": (214, 190, 150),
        },
    },
    "Wildwood": {
        "name": "Wildwood Mantle",
        "L": 3.45, "TW": 1.9, "BW": 2.8,
        "wrap": 0.36, "drape": 0.36,
        "folds": 3, "fold_amp": 0.12,
        "hem": hem_wildwood, "cols": 90, "rows": 30,
        "extra": "mantle", "leaves": 70,
        "glow": 1.4,
        "clasps": False,
        "colors": {
            "top": (70, 58, 34), "bottom": (58, 82, 36), "lining": (40, 52, 26),
            "trim": (124, 94, 52), "trim_dark": (60, 42, 22), "vine": (46, 96, 34), "leaf": (92, 156, 52),
            "leaf_light": (150, 196, 70), "autumn": (214, 128, 44), "flower": (246, 150, 206), "bloom": (255, 226, 110),
            "extra": (88, 120, 46),
        },
    },
    "Storm": {
        "name": "Stormcaller Cloak",
        "L": 3.5, "TW": 1.9, "BW": 2.85,
        "wrap": 0.34, "drape": 0.4,
        "folds": 3, "fold_amp": 0.12,
        "hem": hem_storm, "cols": 88, "rows": 30,
        "extra": "hood", "hood": 1.0,
        "glow": 2.4,
        "clasps": True,
        "colors": {
            "top": (46, 50, 62), "bottom": (88, 94, 108), "lining": (28, 30, 40), "cloud": (150, 156, 170),
            "trim": (176, 190, 214), "trim_dark": (70, 78, 96), "bolt": (200, 228, 255), "bolt_core": (255, 255, 255),
            "extra": (74, 78, 92),
        },
    },
    "Tide": {
        "name": "Tidecaller Cape",
        "L": 3.45, "TW": 1.9, "BW": 2.8,
        "wrap": 0.36, "drape": 0.36,
        "folds": 3, "fold_amp": 0.13,
        "hem": hem_tide, "cols": 84, "rows": 30,
        "extra": "collar",
        "glow": 1.8,
        "clasps": True,
        "colors": {
            "top": (18, 56, 104), "bottom": (24, 150, 170), "lining": (10, 34, 60), "wave": (54, 170, 196),
            "foam": (226, 248, 252), "trim": (196, 226, 236), "trim_dark": (60, 110, 140), "pearl": (250, 240, 230),
            "extra": (22, 84, 128),
        },
    },
    "Holo": {
        "name": "Holo Mantle",
        "L": 3.5, "TW": 1.9, "BW": 2.75,
        "wrap": 0.34, "drape": 0.36,
        "folds": 3, "fold_amp": 0.1,
        "hem": hem_holo, "cols": 80, "rows": 30,
        "extra": "hood", "hood": 0.9,
        "glow": 1.6,
        "transparency": 0.35,  # see-through (studio/build_capes.luau sets it on the mesh)
        "clasps": True,
        "colors": {
            "top": (190, 230, 255), "bottom": (236, 200, 255), "lining": (170, 200, 240),
            "trim": (236, 246, 255), "trim_dark": (150, 170, 220), "line": (255, 255, 255),
            "extra": (200, 220, 255),
        },
    },
    "Void": {
        "name": "Void Shroud",
        "L": 3.55, "TW": 1.9, "BW": 2.9,
        "wrap": 0.34, "drape": 0.42,
        "folds": 3, "fold_amp": 0.13,
        "hem": hem_void, "cols": 104, "rows": 32,
        "extra": "hood", "hood": 1.12,
        "glow": 2.6,
        "clasps": True,
        "colors": {
            "top": (14, 8, 24), "bottom": (30, 14, 52), "lining": (8, 4, 14), "rune": (196, 110, 255),
            "rune_core": (246, 214, 255), "trim": (120, 64, 190), "trim_dark": (30, 10, 50), "eye": (255, 200, 255),
            "extra": (18, 10, 30),
        },
    },
    "Chrono": {
        "name": "Chrono Mantle",
        "L": 3.5, "TW": 1.9, "BW": 2.85,
        "wrap": 0.36, "drape": 0.36,
        "folds": 3, "fold_amp": 0.08,
        "hem": hem_chrono, "cols": 80, "rows": 30,
        "extra": "pauldrons",
        "glow": 1.8,
        "metal": 0.55,  # the whole cloth shines like gold leaf, its thread fully
        "clasps": False,  # the pauldrons hold it
        "colors": {
            "top": (150, 104, 40), "bottom": (196, 146, 64), "lining": (70, 40, 20), "engrave": (104, 66, 24),
            "trim": (246, 204, 104), "trim_dark": (120, 80, 28), "dial": (250, 236, 200), "gem": (110, 230, 255),
            "extra": (214, 164, 70),
        },
    },

    # ---------------------------------------------------------------- tiers XI to XX (2026-12-14): glowing cloth
    "Sakura": {
        "name": "Sakura Mantle",
        "L": 3.5, "TW": 1.9, "BW": 2.8,
        "wrap": 0.36, "drape": 0.36,
        "folds": 3, "fold_amp": 0.11,
        "hem": hem_sakura, "cols": 84, "rows": 30,
        "extra": "collar",
        "glow": 1.7,
        "clasps": True,
        "colors": {
            "top": (252, 238, 244), "mid": (244, 168, 202), "bottom": (176, 52, 112), "lining": (112, 36, 76),
            "trim": (236, 190, 110), "trim_dark": (140, 92, 40), "branch": (86, 48, 46), "petal": (255, 188, 214),
            "bloom": (255, 230, 242), "gold": (246, 204, 116), "extra": (104, 30, 70), "star": (255, 224, 236),
        },
    },
    "Phoenix": {
        "name": "Phoenix Plume",
        "L": 3.6, "TW": 1.9, "BW": 3.0,
        "wrap": 0.34, "drape": 0.4,
        "folds": 3, "fold_amp": 0.12,
        "hem": hem_phoenix, "cols": 90, "rows": 32,
        "extra": None, "feathers": True,
        "glow": 2.3,
        "clasps": True,
        "colors": {
            "top": (60, 6, 14), "mid": (178, 26, 22), "low": (240, 104, 24), "bottom": (255, 206, 84),
            "lining": (40, 10, 12), "trim": (240, 180, 70), "trim_dark": (130, 70, 20), "gold": (255, 214, 110),
            "feather_base": (150, 18, 20), "feather_mid": (236, 92, 24), "feather_tip": (255, 220, 110),
        },
    },
    "Aurora": {
        "name": "Aurora Veil",
        "L": 3.55, "TW": 1.9, "BW": 2.9,
        "wrap": 0.36, "drape": 0.38,
        "folds": 3, "fold_amp": 0.12,
        "hem": hem_aurora, "cols": 80, "rows": 30,
        "extra": "mantle",
        "glow": 2.0,
        "clasps": False,  # the fur mantle covers the shoulders
        "colors": {
            "top": (10, 16, 44), "bottom": (24, 34, 86), "lining": (14, 20, 52),
            "teal": (40, 232, 196), "green": (120, 255, 150), "violet": (168, 92, 255), "pink": (255, 122, 204),
            "trim": (212, 230, 250), "trim_dark": (110, 130, 170), "star": (236, 244, 255), "extra": (242, 246, 252),
        },
    },
    "Abyss": {
        "name": "Abyssal Leviathan",
        "L": 3.6, "TW": 1.9, "BW": 2.9,
        "wrap": 0.34, "drape": 0.4,
        "folds": 3, "fold_amp": 0.13,
        "hem": hem_abyss, "cols": 98, "rows": 32,
        "extra": None,  # no hood: it would cover the emblem high on the back
        "glow": 2.4,
        "clasps": True,
        "colors": {
            "top": (4, 10, 24), "mid": (6, 38, 70), "bottom": (10, 104, 136), "lining": (4, 12, 26),
            "bio": (70, 255, 232), "bio2": (150, 120, 255), "bell": (120, 240, 255),
            "trim": (92, 200, 220), "trim_dark": (20, 60, 80), "extra": (6, 22, 44),
        },
    },
    "Dragon": {
        "name": "Dragonscale Mantle",
        "L": 3.55, "TW": 1.9, "BW": 3.0,
        "wrap": 0.34, "drape": 0.4,
        "folds": 3, "fold_amp": 0.1,
        "hem": hem_dragon, "cols": 88, "rows": 32,
        "extra": None, "spines": True,
        "glow": 2.2,
        "clasps": False,  # the horns stand where the clasps would
        "colors": {
            "top": (18, 40, 28), "mid": (22, 92, 54), "bottom": (36, 20, 16), "lining": (44, 12, 10),
            "scale": (30, 120, 70), "scale_edge": (120, 200, 120), "molten": (255, 120, 30), "molten_core": (255, 220, 120),
            "trim": (204, 152, 62), "trim_dark": (100, 66, 24), "gold": (240, 190, 80), "horn": (232, 222, 192),
            "horn_tip": (70, 56, 46),
        },
    },
    "Geode": {
        "name": "Amethyst Geode",
        "L": 3.5, "TW": 1.9, "BW": 2.9,
        "wrap": 0.36, "drape": 0.36,
        "folds": 3, "fold_amp": 0.08,
        "hem": hem_geode, "cols": 84, "rows": 30,
        "extra": None, "shards": True,
        "glow": 2.4,
        "clasps": False,  # the crystal clusters sit on the shoulders
        "colors": {
            "top": (70, 62, 78), "bottom": (44, 36, 60), "lining": (40, 26, 60), "stone_dark": (34, 28, 44),
            "quartz": (226, 214, 240), "lilac": (190, 150, 236), "amethyst": (148, 60, 228), "core": (255, 186, 255),
            "trim": (192, 172, 212), "trim_dark": (90, 70, 110), "crystal": (176, 96, 244),
        },
    },
    "Phantom": {
        "name": "Phantom Veil",
        "L": 3.6, "TW": 1.9, "BW": 2.9,
        "wrap": 0.34, "drape": 0.42,
        "folds": 3, "fold_amp": 0.13,
        "hem": hem_phantom, "cols": 96, "rows": 32,
        "extra": None,  # no hood: it would cover the emblem high on the back
        "glow": 2.3,
        "fade": (0.6, 1.0),  # the cloth fades out from 60% of the way down to nothing at the hem (the colour map's alpha)
        "clasps": False,
        "colors": {
            "top": (28, 34, 58), "mid": (56, 88, 118), "bottom": (130, 232, 230), "lining": (20, 24, 44),
            "ghost": (150, 255, 240), "violet": (180, 140, 255), "trim": (150, 200, 222), "trim_dark": (50, 70, 90),
            "extra": (30, 38, 64),
        },
    },
    "Eclipse": {
        "name": "Solar Eclipse",
        "L": 3.55, "TW": 1.9, "BW": 2.95,
        "wrap": 0.36, "drape": 0.38,
        "folds": 3, "fold_amp": 0.1,
        "hem": hem_eclipse, "cols": 88, "rows": 30,
        "extra": "collar", "collar_rays": True,
        "glow": 2.5,
        "clasps": True,
        "colors": {
            "top": (10, 8, 12), "mid": (22, 12, 14), "bottom": (66, 18, 10), "lining": (42, 10, 8),
            "gold": (255, 200, 80), "corona": (255, 238, 176), "flare": (255, 140, 40), "disc": (6, 4, 8),
            "trim": (250, 196, 72), "trim_dark": (120, 76, 20), "extra": (14, 10, 14), "star": (255, 214, 120),
        },
    },
    "Nebula": {
        "name": "Nebula Sovereign",
        "L": 3.6, "TW": 1.9, "BW": 3.0,
        "wrap": 0.34, "drape": 0.4,
        "folds": 3, "fold_amp": 0.12,
        "hem": hem_nebula, "cols": 80, "rows": 30,
        "extra": "capelet",
        "glow": 2.5,
        "clasps": True,
        "colors": {
            "top": (6, 4, 20), "bottom": (16, 8, 40), "lining": (22, 10, 44), "magenta": (232, 64, 200),
            "teal": (44, 200, 232), "violet": (124, 64, 232), "core": (255, 242, 222), "star": (240, 236, 255),
            "trim": (204, 192, 255), "trim_dark": (80, 60, 140), "extra": (12, 8, 32),
        },
    },
    "Archmage": {
        "name": "Archmage Regalia",
        "L": 3.65, "TW": 1.9, "BW": 3.05,
        "wrap": 0.36, "drape": 0.4,
        "folds": 3, "fold_amp": 0.11,
        "hem": hem_archmage, "cols": 84, "rows": 32,
        "extra": "capelet", "ermine": True,
        "glow": 2.4,
        "metal": 0.12,
        "clasps": True,
        "colors": {
            "top": (50, 14, 86), "bottom": (96, 28, 146), "lining": (148, 20, 40), "gold": (250, 202, 92),
            "rune": (255, 224, 150), "arcane": (204, 146, 255), "gem": (120, 240, 255),
            "trim": (250, 204, 92), "trim_dark": (130, 84, 24), "extra": (244, 242, 236), "spot": (24, 20, 22),
        },
    },
}

# the ladder, tier I to XX: the hall's order and Config.Capes'
ORDER = ("Wanderer", "Ember", "Frost", "Wildwood", "Astral", "Storm", "Tide", "Holo", "Void", "Chrono",
         "Sakura", "Phoenix", "Aurora", "Abyss", "Dragon", "Geode", "Phantom", "Eclipse", "Nebula", "Archmage")


# ---------------------------------------------------------------- shape

def width(c, d):
    """The sheet's width at distance d down the back (TW over the shoulders)."""
    sd = max(0.0, d) / c["L"]
    return c["TW"] + (c["BW"] - c["TW"]) * sd ** 0.7


def top_z(c, u):
    """Where the top edge lies on the shoulders: just behind the neck in the middle, forward at the ends."""
    e = (2 * u - 1) ** 2
    if c["extra"] == "collar":  # the stand-up collar starts behind the head
        return 0.1 - (0.1 + c["wrap"]) * e ** 0.9
    return -0.08 - c["wrap"] * e


def top_run(c, u):
    """The run over the shoulders as a quadratic Bezier in (z, y), from the top edge to the start of the drop,
    clear of the torso's top-back corner. Returns (P0, P1, P2) and the run's length."""
    p0 = (top_z(c, u), 0.07)
    p1 = (0.06, 0.07)
    p2 = (0.05, -0.12)
    n, length, prev = 12, 0.0, p0
    for i in range(1, n + 1):
        q = bezier(p0, p1, p2, i / n)
        length += math.dist(prev, q)
        prev = q
    return (p0, p1, p2), length


def bezier(p0, p1, p2, t):
    a, b, c = (1 - t) ** 2, 2 * t * (1 - t), t * t
    return (a * p0[0] + b * p1[0] + c * p2[0], a * p0[1] + b * p1[1] + c * p2[1])


def drop(c, u, d):
    """A point of the hanging sheet at distance d >= 0 below the start of the drop (y = -0.12)."""
    sd = d / c["L"]
    x = (u - 0.5) * width(c, d)
    y = -0.12 - d
    fold = c["fold_amp"] * sd ** 0.8 * math.cos(2 * math.pi * c["folds"] * (u - 0.5)) * (width(c, d) / 2.4)
    z = 0.05 + c["drape"] * sd ** 2 + fold  # never forward of the back (z > 0): the arms hang beside it
    return (x, y, z)


def sheet_point(c, u, d):
    """The sheet at (u, d): d < 0 is on the run over the shoulders (measured back from its start along the run)."""
    if d >= 0:
        return drop(c, u, d)
    (p0, p1, p2), length = top_run(c, u)
    t = max(0.0, 1.0 + d / length)  # d = -length at the top edge
    z, y = bezier(p0, p1, p2, t)
    return ((u - 0.5) * c["TW"], y, z)


def run_length(c, u):
    return top_run(c, u)[1]


def hem_d(c, u):
    return c["L"] * c["hem"](u)


# ---------------------------------------------------------------- bones and weights

def chain_name(ci):
    return "LMR"[ci]


def bones(c):
    """(name, parent, head, tail) in cape space."""
    out = [("Root", None, (0.0, 0.0, 0.0), (0.0, 0.3, 0.0)), ("Collar", "Root", (0.0, 0.0, 0.0), (0.0, 0.25, -0.1))]
    seg = c["L"] / BONES_PER_CHAIN
    for ci, u in enumerate(CHAIN_U):
        parent = "Collar"
        for i in range(BONES_PER_CHAIN):
            name = f"{chain_name(ci)}{i + 1}"
            out.append((name, parent, drop(c, u, i * seg), drop(c, u, (i + 1) * seg)))
            parent = name
    return out


def weights(c, u, d):
    """{bone: weight} for a sheet point (or a point riding on the sheet) at (u, d); at most 4 bones."""
    if d <= 0:
        return {"Collar": 1.0}
    seg = c["L"] / BONES_PER_CHAIN
    collar = max(0.0, 1.0 - d / 0.3)
    cols = []
    for ci, cu in enumerate(CHAIN_U):
        w = max(0.0, 1.0 - abs(u - cu) / (CHAIN_U[1] - CHAIN_U[0]))
        if (ci == 0 and u < cu) or (ci == 2 and u > cu):
            w = 1.0
        if w > 0:
            cols.append((ci, w))
    total = sum(w for _, w in cols)
    t = d / seg
    rows = []
    for k in range(BONES_PER_CHAIN):
        w = max(0.0, 1.0 - abs(t - (k + 0.5)))
        if (k == 0 and t < 0.5) or (k == BONES_PER_CHAIN - 1 and t > k + 0.5):
            w = 1.0
        if w > 0:
            rows.append((k, w))
    rtotal = sum(w for _, w in rows)
    out = {}
    for ci, wc in cols:
        for k, wr in rows:
            out[f"{chain_name(ci)}{k + 1}"] = (1 - collar) * wc / total * wr / rtotal
    if collar > 0:
        out["Collar"] = collar
    # at most 4: keep the largest, normalised
    best = sorted(out.items(), key=lambda kv: -kv[1])[:4]
    s = sum(w for _, w in best)
    return {k: w / s for k, w in best}


# ---------------------------------------------------------------- texture coordinates

def outer_uv(c, u, d):
    """(U, V) in Blender's UV space (V up) for the sheet's outside at (u, d)."""
    frac = (d + TOP) / (c["L"] + TOP)
    row = OUTER[0] + (OUTER[1] - OUTER[0]) * frac
    return (u, 1.0 - row)


def band_uv(band, a, b):
    """(U, V) for a point (a across, b down, both 0..1) in one of the layout's bands."""
    row = band[0] + (band[1] - band[0]) * b
    return (a, 1.0 - row)
