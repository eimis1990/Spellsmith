r"""Spellsmith stud-style asset kit, version 7 (version 5, with the training ground, plus the lobby wall and the
reworked market stall in version 6, and the high wall behind the dais in version 7).

Run from the repo root with headless Blender:

    /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python assets/kit/kit.py
    Windows (PowerShell): & "C:\Program Files\Blender Foundation\Blender <version>\blender.exe" -b --factory-startup --python assets/kit/kit.py
      (Blender from Steam: "C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe")
    add  -- --no-render   to skip the preview renders (fast; still writes the .blend and the Roblox data)
    add  -- --only gate   to render only the named sheets (comma-separated: tiles,trees,fences,props,structures,gate,lobby,
                          training). Use -- --only wands, staffs or enemies for the separate mesh libraries.

Every asset is a list of boxes in Roblox units and axes: 1 unit = 1 stud, Y is up, -Z is forward, and the
origin is the ground point under the asset (for tiles: the centre of the top face). The script writes:

    assets/kit/spellsmith_kit.blend                 every asset in its own collection, one scene per category
    assets/kit/previews/<category>.jpg              labelled review sheets
    src/ServerStorage/Spellsmith/Kit/KitData/       the same boxes for Roblox, built by Kit.build: init.luau (the
                                                    palette) and one module per category (training_2.luau too:
                                                    a category too big for one script is split)

This file is the source of truth. Hand edits made in the .blend are not read back: change the asset here,
re-run, then load KitData into Studio (see AGENTS.md). Studs: a part marked st gets the "Studs" MaterialVariant in
Roblox (one stud per stud on every face, see wiki/concepts/art-style.md); the renders model them as small cylinders
on the top face.

Part shapes match Roblox Part.Shape: B block, C cylinder (along local X), S ball, W wedge (rises towards +Z,
its slope faces -Z and up), K corner wedge (apex above the +X -Z corner). Both wedge shapes were measured in
Studio by raycasting on 2026-12-07.
"""
import json
import math
import os
import random
import sys
import tempfile

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RENDER = "--no-render" not in ARGS
ONLY = set(ARGS[ARGS.index("--only") + 1].split(",")) if "--only" in ARGS else None

# Sampled from the art references (raw/2026-12-07-art-*.webp), then evened out.
PALETTE = {
    "grass": (132, 199, 52), "grass_light": (176, 224, 60), "grass_dark": (92, 156, 34),
    "dirt": (204, 140, 92), "dirt_dark": (164, 104, 64),
    "stone": (200, 182, 206), "stone_dark": (160, 142, 172), "stone_crack": (126, 110, 140),
    "snow": (232, 242, 252),
    "rock": (166, 160, 182), "rock_dark": (128, 122, 146),
    "wood": (196, 138, 80), "wood_dark": (146, 96, 56), "wood_light": (224, 170, 112),
    "trunk": (160, 104, 58), "trunk_dark": (120, 76, 42),
    "leaf": (138, 204, 44), "leaf_light": (186, 226, 40), "leaf_dark": (100, 168, 28),
    "pine": (84, 152, 56), "pine_dark": (62, 122, 44),
    "blossom": (250, 112, 202), "blossom_light": (255, 160, 222), "blossom_dark": (212, 76, 168),
    "moss": (122, 188, 40),
    "cliff": (150, 132, 176), "cliff_dark": (116, 100, 146),
    "metal": (110, 108, 124),
    "banner": (126, 58, 172), "gold": (244, 190, 52),
    "lantern_glow": (255, 206, 96),
    "crystal": (146, 70, 238), "ice": (120, 196, 255),
    "portal": (160, 76, 244), "portal_dark": (96, 34, 184),
    "mushroom_red": (226, 62, 58), "white": (246, 242, 236), "flower_yellow": (255, 214, 60),
    # mission gate, sampled from raw/2026-12-07-art-mission-gate.webp
    # the gate's stone was sampled from the sheet (162,140,194 / 184,164,214 / 138,116,170); since 2026-12-11 it is the
    # lobby wall's warm concrete (the owner), so the gate, its pedestals and the wall read as one stonework
    "gate_stone": (184, 162, 130), "gate_stone_light": (204, 184, 154), "gate_stone_dark": (154, 134, 106),
    # the lobby wall since 2026-12-11: warm concrete (the owner), in place of the gate's lilac stone
    "wall_concrete": (184, 162, 130), "wall_concrete_light": (204, 184, 154), "wall_concrete_dark": (154, 134, 106),
    "gate_gold": (246, 178, 44), "gate_purple": (118, 38, 166), "gate_purple_light": (152, 70, 200),
    "sign_text": (255, 247, 234), "sign_stroke": (62, 22, 92), "gear_dark": (86, 60, 92),
    "lantern_dark": (74, 44, 50), "crystal_pink": (214, 84, 240),
    "crystal_shell": (240, 140, 255), "crystal_shell_dark": (205, 96, 236),  # the glass round a crystal's glowing core
    "trim_glow": (255, 172, 52),
    "portal_violet": (140, 44, 214), "swirl_outer": (178, 56, 236), "swirl_mid": (218, 78, 248), "swirl": (240, 124, 252), "swirl_light": (255, 214, 255),
    # training ground, sampled from raw/2026-12-07-art-training-ground.webp (tg = training ground)
    "tg_grass_light": (128, 168, 36), "tg_grass_dark": (100, 145, 30),
    "tg_wood": (198, 112, 58), "tg_wood_dark": (160, 90, 42), "tg_wood_deep": (118, 64, 28), "tg_base": (170, 104, 70),
    "tg_star": (246, 230, 200), "tg_lilac": (222, 168, 238), "tg_peach": (247, 200, 148),
    "tg_stem": (108, 150, 36), "tg_leaf": (122, 164, 42), "tg_tuft": (156, 196, 60), "tg_tuft_dark": (120, 162, 44),
    "label": (70, 44, 104), "sheet": (226, 222, 236),
}

CATEGORIES = [  # category id, sheet title, yaw applied to each asset in the sheet (shows a side face)
    ("tiles", "Ground tiles  (8 x 8 studs, top at y = 0)", 0),
    ("trees", "Modular trees  (trunks, branches, leaf blocks, composed trees)", -25),
    ("fences", "Modular wooden border  (posts every 8 studs)", -20),
    ("props", "Props", -25),
    ("structures", "Structures", -20),
    ("gate", "Mission gate", 0),  # drawn by build_gate_sheet: four views of the gate and its pieces
    ("lobby", "Lobby pieces  (market stall and its goods, spawn sigil, curb, low and high wall)", -25),
    ("training", "Training ground", 0),  # drawn by build_training_sheet, like the gate's
]

ASSETS = {}  # name -> {"category", "parts", "preview_only"}


# ---------------------------------------------------------------- authoring helpers

def rot(rx=0, ry=0, rz=0):
    return (Matrix.Rotation(math.radians(rx), 3, "X") @ Matrix.Rotation(math.radians(ry), 3, "Y")
            @ Matrix.Rotation(math.radians(rz), 3, "Z"))


FOLIAGE = {"leaf", "leaf_light", "leaf_dark", "pine", "pine_dark", "blossom", "blossom_light", "blossom_dark"}


def B(size, pos=(0, 0, 0), color="stone", r=(0, 0, 0), studs=True, shape="B", glow=False, light=None,
      collide=True, query=True, alpha=0.0, name=None, text=None, mat=None):
    """One box (or shape="C" cylinder along local X, "S" ball, "W" wedge, "K" corner wedge).
    r is (rx, ry, rz) in degrees or a rotation Matrix. light = (range, brightness) adds a PointLight.
    mat names a Roblox material other than SmoothPlastic (only "Glass" so far); glow makes it Neon.
    text = {"v": text, "c": colour, "s": outline colour, "w": width, "h": height (fractions of the front face)}
    puts a label on the part's front (-Z) face; Kit.build can replace the text per placement.
    Foliage never collides and is ignored by raycasts: players walk through leaves, and canopies never catch
    spells, aim or the camera."""
    if color in FOLIAGE:
        collide, query = False, False
    return {"s": Vector(size), "p": Vector(pos), "R": r.copy() if isinstance(r, Matrix) else rot(*r), "c": color,
            "st": studs and shape == "B" and not glow and not mat, "sh": shape, "g": glow, "l": light,
            "nc": not collide, "nq": not query, "a": alpha, "n": name, "t": text, "m": mat}


def D(size, pos=(0, 0, 0), color="leaf", r=(0, 0, 0), **kw):
    """Decoration: no studs, no collision, ignored by raycasts (does not block spells or aim)."""
    return B(size, pos, color, r, studs=False, collide=False, query=False, **kw)


def asset(name, category, parts, preview_only=False):
    assert name not in ASSETS, name
    ASSETS[name] = {"category": category, "parts": parts, "preview_only": preview_only}


def use(name, pos=(0, 0, 0), yaw=0, scale=1.0, r=None, colors=None):
    """Copies another asset's parts, moved/rotated/scaled, optionally recoloured {old: new}."""
    R = rot(*r) if r else rot(0, yaw, 0)
    out = []
    for part in ASSETS[name]["parts"]:
        q = dict(part)
        q["p"] = R @ (part["p"] * scale) + Vector(pos)
        q["R"] = R @ part["R"]
        q["s"] = part["s"] * scale
        if colors and part["c"] in colors:
            q["c"] = colors[part["c"]]
        out.append(q)
    return out


def scaled(parts, k):
    """The same parts made k times bigger about the asset origin."""
    return [dict(q, p=q["p"] * k, s=q["s"] * k) for q in parts]


def move(parts, pos=(0, 0, 0), r=(0, 0, 0)):
    """The same parts turned by r (degrees or a Matrix) about the origin, then moved by pos."""
    R = r.copy() if isinstance(r, Matrix) else rot(*r)
    return [dict(q, p=R @ q["p"] + Vector(pos), R=R @ q["R"]) for q in parts]


def tuft(x=0, z=0, h=1.0):
    """Grass tuft about 1 stud tall (a player is 5.5)."""
    return [D((0.28, 0.8 * h, 0.28), (x - 0.25, 0.38 * h, z), "grass_dark", (0, 0, 14)),
            D((0.28, 1.1 * h, 0.28), (x, 0.52 * h, z + 0.15), "grass_light"),
            D((0.28, 0.7 * h, 0.28), (x + 0.28, 0.32 * h, z - 0.12), "grass", (10, 0, -14))]


def banner(x, y, z, face=-1, w=1.6, h=3.0):
    """Purple banner with gold trim and a four-point star, hanging flat on the face at z (face = -1 or 1)."""
    d = face * 0.1
    return [D((w, h, 0.16), (x, y, z), "banner"),
            D((w + 0.3, 0.3, 0.26), (x, y + h / 2, z), "gold"),
            D((0.14, h, 0.22), (x - w / 2, y, z + d * 0.2), "gold"),
            D((0.14, h, 0.22), (x + w / 2, y, z + d * 0.2), "gold"),
            D((w * 0.7, w * 0.7, 0.16), (x, y - h / 2, z), "banner", (0, 0, 45)),
            D((0.16, w * 0.85, 0.12), (x, y + 0.15, z + d), "gold"),
            D((w * 0.85, 0.16, 0.12), (x, y + 0.15, z + d), "gold"),
            D((w * 0.36, w * 0.36, 0.12), (x, y + 0.15, z + d), "gold", (0, 0, 45))]


def lantern(x, y, z, light=(16, 1.6), k=1.0):
    """Hanging lantern centred at (x, y, z), k times the standard size."""
    return [B((1.4 * k, 0.35 * k, 1.4 * k), (x, y + 0.75 * k, z), "wood_dark"),
            B((1.0 * k, 1.2 * k, 1.0 * k), (x, y, z), "lantern_glow", glow=True, light=light, collide=False),
            B((1.4 * k, 0.3 * k, 1.4 * k), (x, y - 0.72 * k, z), "wood_dark", studs=False)] + [
            D((0.16 * k, 1.2 * k, 0.16 * k), (x + sx * 0.6 * k, y, z + sz * 0.6 * k), "wood_dark") for sx in (-1, 1) for sz in (-1, 1)]


# ---------------------------------------------------------------- ground tiles

DEPTH = 2


def plain(color, extra=()):
    return [B((8, DEPTH, 8), (0, -DEPTH / 2, 0), color)] + list(extra)


def mask_tile(rows, colors, extra=()):
    """4 rows of 4 cells (each cell 2 x 2 studs); row 0 is the -Z edge, column 0 the -X edge.
    Cells of one letter are merged greedily into as few boxes as possible. All tops are flush at y = 0."""
    used = [[False] * 4 for _ in range(4)]
    parts = []
    for zr in range(4):
        for xc in range(4):
            if used[zr][xc]:
                continue
            ch = rows[zr][xc]
            w = 1
            while xc + w < 4 and not used[zr][xc + w] and rows[zr][xc + w] == ch:
                w += 1
            h = 1
            while zr + h < 4 and all(not used[zr + h][xc + i] and rows[zr + h][xc + i] == ch for i in range(w)):
                h += 1
            for dz in range(h):
                for dx in range(w):
                    used[zr + dz][xc + dx] = True
            parts.append(B((w * 2, DEPTH, h * 2), (-4 + (xc + w / 2) * 2, -DEPTH / 2, -4 + (zr + h / 2) * 2),
                           colors[ch]))
    return parts + list(extra)


EDGE = ["AABB", "AAAB", "AABB", "ABBB"]     # A on -X, B on +X; the jag lines up with the next edge tile
CORNER = ["AAAA", "AAAB", "AABB", "ABBB"]   # B is a stepped quarter towards +X +Z
MIXED = ["AABA", "ABBA", "BBAA", "BAAB"]


def pebble(x, z, color="rock", s=1.0, yaw=25):
    return D((1.2 * s, 0.6 * s, 1.0 * s), (x, 0.3 * s, z), color, (0, yaw, 0))


def crack(x, z, length, yaw):
    return D((length, 0.06, 0.3), (x, 0.03, z), "stone_crack", (0, yaw, 0))


def define_tiles():
    for kind in ("grass", "dirt", "stone", "snow"):
        asset("tile_" + kind, "tiles", plain(kind))
    asset("tile_grass_tufts", "tiles", plain("grass", tuft(-2, 1.5) + tuft(2.2, -2)))
    asset("tile_grass_pebbles", "tiles", plain("grass", tuft(1.8, 2) + [pebble(-2, -1.5), pebble(-0.8, -2.4, "rock_dark", 0.7)]))
    asset("tile_stone_cracked", "tiles", plain("stone", [crack(-1.2, -0.8, 3.2, 30), crack(1.1, 0.4, 2.6, -40), crack(2.4, 1.9, 1.6, 20)]))
    asset("tile_stone_pebbles", "tiles", plain("stone", [pebble(-1.6, 1.8, "stone_dark"), pebble(1.9, -1.2, "stone_dark", 0.8, -15),
                                                         pebble(2.6, -2.4, "rock", 0.6)]))
    asset("tile_stone_rune", "tiles", plain("stone", [
        D((6, 0.06, 0.4), (0, 0.03, -2.8), "crystal", glow=True), D((6, 0.06, 0.4), (0, 0.03, 2.8), "crystal", glow=True),
        D((0.4, 0.06, 6), (-2.8, 0.03, 0), "crystal", glow=True), D((0.4, 0.06, 6), (2.8, 0.03, 0), "crystal", glow=True),
        D((2, 0.07, 2), (0, 0.035, 0), "gold", (0, 45, 0), glow=True)]))
    asset("tile_dirt_pebbles", "tiles", plain("dirt", [pebble(-1.5, 1, "rock"), pebble(1.8, -1.6, "rock_dark", 0.8), pebble(2.4, 2.2, "rock", 0.6)]))
    asset("tile_dirt_worn", "tiles", plain("dirt", [D((2.6, 0.05, 1.8), (-1.4, 0.025, 1.2), "dirt_dark", (0, 20, 0)),
                                                    D((1.6, 0.05, 2.4), (2, 0.025, -1.8), "dirt_dark", (0, -15, 0))]))
    pairs = [("grass", "stone"), ("grass", "dirt"), ("dirt", "stone"), ("grass", "snow"), ("snow", "stone"), ("snow", "dirt")]
    for a, b in pairs:
        asset("tile_edge_%s_%s" % (a, b), "tiles", mask_tile(EDGE, {"A": a, "B": b}))
    for a, b in pairs[:3]:
        asset("tile_corner_%s_%s" % (a, b), "tiles", mask_tile(CORNER, {"A": a, "B": b}))
    asset("tile_mixed_grass_dirt", "tiles", mask_tile(MIXED, {"A": "grass", "B": "dirt"}, [pebble(2.6, -2.6, "rock", 0.8)]))
    asset("tile_mixed_grass_stone", "tiles", mask_tile(MIXED, {"A": "grass", "B": "stone"}, tuft(-3, -3, 0.8)))

    # preview only: a short path showing how edges and corners join
    layout = [("tile_grass", 0), ("tile_corner_grass_stone", 0), ("tile_edge_grass_stone", 0), ("tile_grass_tufts", 0)]
    ex = []
    grid = [["tile_grass_tufts", "tile_edge_grass_stone", "tile_stone", "tile_edge_grass_stone"],
            ["tile_grass", "tile_edge_grass_stone", "tile_stone_cracked", "tile_edge_grass_stone"],
            ["tile_grass_pebbles", "tile_edge_grass_dirt", "tile_dirt_worn", "tile_edge_grass_dirt"],
            ["tile_grass", "tile_edge_grass_dirt", "tile_dirt_pebbles", "tile_edge_grass_dirt"]]
    for zi, row in enumerate(grid):
        for xi, name in enumerate(row):
            yaw = 180 if xi == 3 else 0
            ex += use(name, (-12 + xi * 8, 0, -12 + zi * 8), yaw)
    del layout
    asset("example_path", "tiles", ex, preview_only=True)


# ---------------------------------------------------------------- trees

def trunk(h, w=2.0):
    return [B((w, h, w), (0, h / 2, 0), "trunk"),
            B((1, 1, 1), (w / 2 + 0.35, 0.5, -0.2), "trunk_dark"),
            B((1, 1.2, 1), (-(w / 2 + 0.35), 0.6, 0.4), "trunk_dark"),
            B((1, 0.8, 1), (0.3, 0.4, w / 2 + 0.35), "trunk_dark")]


def branch(side, length=4.0):
    """Diagonal branch rising to the side (-1 left, 1 right) from the attach point at the trunk centre."""
    a = 38
    return [B((1, length, 1), (side * (length / 2) * math.sin(math.radians(a)) * 0.9,
                               (length / 2) * math.cos(math.radians(a)), 0), "trunk", (0, 0, -side * a))]


def define_trees():
    asset("trunk_short", "trees", trunk(6))
    asset("trunk_tall", "trees", trunk(10))
    asset("trunk_thick", "trees", trunk(8, 3))
    asset("base_stone", "trees", [B((4.4, 1, 4.4), (0, 0.5, 0), "rock"), B((1.6, 0.8, 1.4), (1.8, 0.4, 2.0), "rock_dark")])
    asset("base_grass", "trees", [B((4.8, 0.6, 4.8), (0, 0.3, 0), "rock"), B((4.4, 0.6, 4.4), (0, 0.9, 0), "grass")] + tuft(1.6, 1.6, 0.7))
    asset("base_moss", "trees", [B((4.4, 1, 4.4), (0, 0.5, 0), "rock"), B((2.6, 0.4, 2.2), (-0.8, 1.2, 0.6), "moss"),
                                 B((1.4, 0.4, 1.4), (1.4, 1.2, -1.2), "moss")])
    asset("branch_left", "trees", branch(-1))
    asset("branch_right", "trees", branch(1))
    asset("branch_fork", "trees", branch(-1) + branch(1))
    asset("leaf_small", "trees", [B((3, 3, 3), (0, 1.5, 0), "leaf")])
    asset("leaf_medium", "trees", [B((4, 4, 4), (0, 2, 0), "leaf")])
    asset("leaf_large", "trees", [B((5, 4, 5), (0, 2, 0), "leaf")])
    asset("leaf_slab", "trees", [B((6, 2, 6), (0, 1, 0), "leaf")])
    asset("leaf_cluster_a", "trees", [B((4, 3, 4), (0, 1.5, 0), "leaf"), B((3, 2, 3), (1.2, 3.5, 0.6), "leaf_light"),
                                      B((2, 2, 2), (-1.6, 3, -1), "leaf")])
    asset("leaf_cluster_b", "trees", [B((5, 2, 3), (0, 1, 0), "leaf"), B((3, 2, 3), (-1, 3, 0), "leaf_light"),
                                      B((2, 2, 2), (2, 2.5, 0.8), "leaf_dark")])

    light = {"leaf": "leaf_light"}
    dark = {"leaf": "leaf_dark"}
    oak = (use("trunk_short") + use("branch_fork", (0, 4.2, 0)) + use("leaf_large", (0, 6, 0))
           + use("leaf_medium", (-2.8, 5.0, 0.5), colors=dark) + use("leaf_medium", (2.7, 5.4, -0.6))
           + use("leaf_small", (0.4, 9.8, 0.3), colors=light) + use("leaf_small", (-1, 7, 2.4), colors=light)
           + use("leaf_small", (1.2, 7.4, -2.5), colors=dark))
    asset("tree_oak", "trees", oak)
    asset("tree_tall", "trees", use("trunk_tall") + use("branch_left", (0, 7, 0)) + use("leaf_medium", (0, 9.5, 0))
          + use("leaf_small", (0, 13.4, 0), colors=light) + use("leaf_small", (-2.4, 9.2, 0.8), colors=dark)
          + use("leaf_small", (2.1, 11, -0.9)) + use("leaf_small", (-2.8, 7.8, -0.5)))
    asset("tree_wide", "trees", trunk(5, 2.4) + use("branch_left", (0, 3.4, 0), scale=1.3) + use("branch_right", (0, 3.6, 0), scale=1.3)
          + use("leaf_slab", (0, 5.4, 0)) + use("leaf_medium", (-4.2, 5.0, 0.2), colors=dark) + use("leaf_medium", (4.2, 5.4, 0.5))
          + use("leaf_large", (0, 7.4, 0), colors=light) + use("leaf_small", (-3.6, 8.4, 1)) + use("leaf_small", (3, 9, -1), colors=dark))
    pine = trunk(4, 1.6)
    for i, (w, c) in enumerate([(8, "pine_dark"), (6.6, "pine"), (5.2, "pine_dark"), (3.8, "pine"), (2.2, "pine_dark")]):
        pine.append(B((w, 2, w), (0, 4 + i * 2.2, 0), c, (0, 45 * (i % 2), 0)))
    asset("tree_pine", "trees", pine)
    asset("tree_twin", "trees", use("trunk_short", scale=0.85) + use("branch_fork", (0, 3.2, 0), scale=1.5)
          + use("leaf_medium", (-3.8, 6.4, 0)) + use("leaf_small", (-3.6, 10.2, 0.3), colors=light)
          + use("leaf_medium", (3.9, 7.0, 0.2), colors=dark) + use("leaf_small", (3.7, 10.8, -0.3)))
    vines = []
    for i, (x, z, h) in enumerate([(-3.6, 1.2, 3.2), (-2.2, 2.6, 2.4), (0.6, 2.7, 3.6), (2.9, 1.6, 2.6),
                                   (3.6, -1.4, 3.4), (1.2, -2.7, 2.2), (-1.8, -2.6, 3.0), (-4.0, -0.8, 2.6)]):
        vines.append(D((0.45, h, 0.45), (x, 6.2 - h / 2, z), "leaf_dark" if i % 2 else "leaf"))
    asset("tree_willow", "trees", oak + vines)
    asset("tree_bushy", "trees", trunk(3, 2) + use("leaf_large", (0, 3, 0)) + use("leaf_medium", (-3, 2.4, 1), colors=dark)
          + use("leaf_medium", (3, 2.7, -0.8)) + use("leaf_medium", (0.4, 2.6, 3), colors=light) + use("leaf_small", (0, 6.6, 0), colors=light))
    petals = [D((0.5, 0.05, 0.5), (x, 0.03, z), "blossom", (0, a, 0)) for x, z, a in
              [(2.4, 1.5, 10), (-2.6, -1.2, 40), (1.2, -2.8, 70), (-1.6, 2.6, 20), (3.4, -0.6, 50)]]
    asset("tree_blossom", "trees", [dict(q, c={"leaf": "blossom", "leaf_light": "blossom_light", "leaf_dark": "blossom_dark"}.get(q["c"], q["c"]))
                                    for q in oak] + petals)
    asset("example_sizes", "trees", use("tree_oak", (-9, 0, 0), scale=0.6) + use("tree_oak", (0, 0, 0)) + use("tree_oak", (12, 0, 0), scale=1.4),
          preview_only=True)
    define_giant_trees()


def roots(n, reach, h, seed=0):
    """Root flares running out from the trunk and dipping into the ground. Decoration: they never snag players."""
    out = []
    for i in range(n):
        a = 360 / n * i + seed
        rad = math.radians(a)
        out.append(B((reach, h, h * 0.8), (math.cos(rad) * reach * 0.45, h * 0.3, -math.sin(rad) * reach * 0.45),
                     "trunk_dark", (0, a, -16), collide=False, query=False))
    return out


def limb(yaw, y, length, width, tilt, start):
    """A thick branch leaving the trunk at height y, `start` studs from its centre, rising outward at `tilt` degrees."""
    rad, t = math.radians(yaw), math.radians(tilt)
    out = length / 2 * math.sin(t) + start
    return B((width, length, width), (math.cos(rad) * out, y + length / 2 * math.cos(t), -math.sin(rad) * out),
             "trunk", (0, yaw, -tilt))


def crown(blocks):
    return [B(size, pos, color) for size, pos, color in blocks]


def define_giant_trees():
    """Forest giants: tall clear trunks and canopies high enough to walk under (a player is 5.5 studs)."""
    oak = [B((5, 26, 5), (0, 13, 0), "trunk"), B((6.4, 3, 6.4), (0, 1.5, 0), "trunk_dark")] + roots(5, 7, 2.2, 20)
    oak += [limb(30, 15, 11, 2.2, 48, 2), limb(165, 17, 10, 2.2, 48, 2), limb(250, 19, 9, 2, 46, 2)]
    oak += crown([((15, 8, 15), (0, 29, 0), "leaf"), ((11, 7, 11), (-9, 26, 3), "leaf_dark"),
                  ((12, 7, 10), (8, 27, -5), "leaf"), ((10, 6, 10), (3, 34.5, 2), "leaf_light"),
                  ((9, 6, 9), (-5, 33, -6), "leaf"), ((9, 6, 8), (6, 24.5, 7), "leaf_dark"),
                  ((7, 5, 7), (-2, 38, -1), "leaf_light")])
    asset("tree_giant_oak", "trees", oak)

    pine = [B((3.6, 34, 3.6), (0, 17, 0), "trunk")] + roots(4, 5, 1.6, 45)
    for i, w in enumerate([22, 19, 16, 13, 10, 7, 4]):
        pine.append(B((w, 3, w), (0, 12.5 + i * 4.4, 0), "pine_dark" if i % 2 == 0 else "pine", (0, 45 * (i % 2), 0)))
    asset("tree_giant_pine", "trees", pine)

    ancient = [B((8, 18, 8), (0, 9, 0), "trunk"), B((10, 3, 10), (0, 1.5, 0), "trunk_dark"),
               D((3, 5, 0.6), (0.5, 8, -4.2), "moss"), D((0.6, 6, 3), (4.2, 11, 1), "moss")] + roots(7, 10, 3, 10)
    ancient += [limb(a, 14, 14, 3, 62, 3.5) for a in (20, 110, 200, 290)]
    ancient += crown([((18, 8, 18), (0, 24, 0), "leaf"), ((12, 7, 12), (11, 22, 3), "leaf_dark"),
                      ((12, 7, 12), (-11, 22, -2), "leaf"), ((12, 7, 11), (2, 22, 11), "leaf_dark"),
                      ((11, 7, 12), (-3, 23, -11), "leaf"), ((10, 6, 10), (0, 30.5, 0), "leaf_light"),
                      ((8, 5, 8), (6, 29, -6), "leaf"), ((8, 5, 8), (-7, 28.5, 5), "leaf_light")])
    asset("tree_ancient", "trees", ancient)

    asset("tree_backdrop", "trees", [B((4, 26, 4), (0, 13, 0), "trunk")] + crown([
        ((16, 10, 16), (0, 27, 0), "leaf"), ((12, 8, 12), (4, 33, -2), "leaf_light"), ((10, 7, 10), (-5, 23, 4), "leaf_dark")]))
    asset("sapling", "trees", [B((0.8, 4.2, 0.8), (0, 2.1, 0), "trunk")] + crown([
        ((2.8, 2.2, 2.8), (0, 4.8, 0), "leaf"), ((1.8, 1.6, 1.8), (0.4, 6.5, 0.2), "leaf_light"), ((1.6, 1.4, 1.6), (-1.1, 4.2, -0.6), "leaf_dark")]))


# ---------------------------------------------------------------- fences

def post():
    """About 5.5 studs tall, like the player; rails sit at waist and chest height."""
    return [B((1.8, 0.6, 1.8), (0, 0.3, 0), "rock"),
            B((1.2, 3.9, 1.2), (0, 2.55, 0), "wood"),
            B((1.35, 0.35, 1.35), (0, 3.7, 0), "metal", studs=False),
            B((1.6, 0.6, 1.6), (0, 4.8, 0), "wood_light"),
            B((0.9, 0.35, 0.9), (0, 5.27, 0), "wood")]


def define_fences():
    asset("fence_post", "fences", post())
    asset("fence_post_lantern", "fences", post() + [D((0.3, 0.3, 1.2), (0, 4.05, -1.05), "metal")] + lantern(0, 3.4, -1.7, (12, 1.3), 0.7))
    asset("fence_post_banner", "fences", post() + banner(0, 2.75, -0.68, -1, 1.0, 1.8))
    segment = [B((6.8, 0.7, 0.6), (0, 3.6, 0), "wood"),
               B((6.8, 0.7, 0.6), (0, 1.4, 0), "wood"),
               B((0.6, 1.5, 0.45), (0, 2.5, 0), "wood_dark"),
               B((0.45, 3.3, 0.4), (-1.85, 2.5, 0), "wood_dark", (0, 0, -62)),
               B((0.45, 3.3, 0.4), (1.85, 2.5, 0), "wood_dark", (0, 0, 62)),
               D((0.7, 0.5, 0.15), (0, 1.4, -0.36), "metal"),
               D((0.7, 0.5, 0.15), (0, 1.4, 0.36), "metal"),
               B((1.1, 0.45, 0.8), (-1.8, 4.17, 0), "leaf"),
               B((0.8, 0.4, 0.7), (2.1, 4.15, 0.05), "leaf_light"),
               D((0.3, 0.8, 0.25), (-1.5, 3.55, -0.4), "leaf_dark"),
               D((0.3, 0.6, 0.25), (2.4, 3.6, -0.4), "leaf")] + tuft(-2.6, 0.2, 0.7) + tuft(2.6, -0.3, 0.6)
    asset("fence_segment", "fences", segment)   # spans x = -4..4 between two posts
    run = []
    for i in range(4):
        run += use("fence_post_lantern" if i == 0 else ("fence_post_banner" if i == 2 else "fence_post"), (-16 + i * 8, 0, 0))
        run += use("fence_segment", (-12 + i * 8, 0, 0))
    run += use("fence_post_lantern", (16, 0, 0))
    asset("example_run", "fences", run, preview_only=True)
    asset("example_corner", "fences", use("fence_post_banner") + use("fence_segment", (4, 0, 0)) + use("fence_post", (8, 0, 0))
          + use("fence_segment", (0, 0, 4), 90) + use("fence_post", (0, 0, 8)), preview_only=True)


# ---------------------------------------------------------------- props

def define_props():
    asset("lantern_post", "props", [B((2.6, 1, 2.6), (0, 0.5, 0), "rock"), B((1.4, 10, 1.4), (0, 6, 0), "wood"),
                                    B((1.8, 0.6, 1.8), (0, 11.3, 0), "wood_light"), B((3.8, 0.7, 0.8), (1.7, 10.2, 0), "wood"),
                                    B((0.5, 2, 0.5), (1.0, 9.2, 0), "wood_dark", (0, 0, 45)), D((0.15, 0.8, 0.15), (3.1, 9.5, 0), "metal")]
          + lantern(3.1, 8.4, 0) + banner(0, 6.6, -0.8, -1, 1.6, 3.0))
    # four glass crystals round glowing cores on a rock; the tallest carries a light (crystal(), owner 2026-12-08)
    asset("crystal_cluster", "props", [B((3, 1, 3), (0, 0.5, 0), "rock"), B((2, 0.8, 1.6), (0.7, 0.4, 1.3), "rock_dark")]
          + move(crystal(1.05, 3.1, 1.2, light=(8, 1), **DECO), (0, 0.65, 0))
          + move(crystal(0.78, 2.0, 0.9, **DECO), (-0.85, 0.6, 0.3), (0, 0, 24))
          + move(crystal(0.72, 1.65, 0.8, **DECO), (0.8, 0.6, -0.4), (-16, 0, -22))
          + move(crystal(0.56, 1.05, 0.6, **DECO), (0.35, 0.6, 0.9), (30, 0, -8)))
    asset("crystal_cluster_large", "props", use("crystal_cluster", scale=1.8))
    asset("rock_small", "props", [B((2, 1.4, 1.8), (0, 0.7, 0), "rock", (0, 15, 0)), B((1.2, 0.9, 1.2), (1.3, 0.45, 0.7), "rock_dark")])
    asset("rock_large", "props", [B((4, 3, 3.4), (0, 1.5, 0), "rock"), B((2.6, 2, 2.4), (2, 1, 1), "rock_dark", (0, 20, 0)),
                                  B((2, 1.6, 2.2), (-0.8, 3.8, 0.2), "rock", (0, 30, 8)), B((2.2, 0.4, 1.8), (0.6, 3.2, -0.6), "moss")])
    mushroom = [D((0.4, 0.6, 0.4), (0, 0.3, 0), "white"), D((1.2, 0.45, 1.2), (0, 0.78, 0), "mushroom_red"),
                D((0.8, 0.25, 0.8), (0, 1.12, 0), "mushroom_red"), D((0.22, 0.05, 0.22), (0.2, 1.26, -0.15), "white"),
                D((0.18, 0.05, 0.18), (-0.22, 1.26, 0.18), "white"), D((0.2, 0.2, 0.05), (0.3, 0.8, -0.63), "white"),
                D((0.05, 0.2, 0.2), (-0.63, 0.78, 0.15), "white")]
    asset("mushroom", "props", mushroom)  # about 1.25 studs: ankle-to-shin height on a player
    asset("mushroom_cluster", "props", use("mushroom", scale=1.1) + use("mushroom", (0.9, 0, 0.45), 30, 0.7) + use("mushroom", (-0.7, 0, -0.4), 60, 0.55))
    crate = [B((3, 3, 3), (0, 1.5, 0), "wood")]
    for sx in (-1, 1):
        for sz in (-1, 1):
            crate.append(D((0.45, 3.1, 0.45), (sx * 1.4, 1.5, sz * 1.4), "wood_dark"))
        crate.append(D((3.1, 0.45, 0.45), (0, 2.85, sx * 1.4), "wood_dark"))
        crate.append(D((3.1, 0.45, 0.45), (0, 0.2, sx * 1.4), "wood_dark"))
    crate.append(D((0.4, 3.6, 0.15), (0, 1.5, -1.56), "wood_dark", (0, 0, 45)))
    asset("crate", "props", scaled(crate, 0.8))  # 2.4 studs: waist height
    asset("crate_stack", "props", use("crate") + use("crate", (2.65, 0, 0.4), 12) + use("crate", (1.2, 2.4, 0.15), -15, 0.85))
    asset("grass_tuft", "props", tuft())
    flower = [D((0.15, 1.1, 0.15), (0, 0.55, 0), "leaf_dark"), D((0.6, 0.1, 0.25), (0.3, 0.45, 0), "leaf", (0, 0, -30)),
              D((0.3, 0.15, 0.3), (0, 1.2, 0), "flower_yellow")]
    flower += [D((0.42, 0.12, 0.42), (math.cos(a) * 0.36, 1.15, math.sin(a) * 0.36), "white", (0, 45, 0)) for a in (0, 1.571, 3.142, 4.712)]
    asset("flower", "props", scaled(flower, 0.7))
    asset("flower_patch", "props", use("flower") + use("flower", (0.8, 0, 0.45), 40, 0.8) + use("flower", (-0.65, 0, 0.65), 80, 0.9) + tuft(0.25, -0.65, 0.7))
    asset("bush", "props", [B((3, 2, 3), (0, 1, 0), "leaf_dark", collide=False, query=False),
                            B((2.4, 1.8, 2.2), (1.4, 0.9, 0.8), "leaf", collide=False, query=False),
                            B((1.8, 1.4, 1.8), (-0.6, 2.4, -0.2), "leaf_light", collide=False, query=False)])
    asset("log", "props", [B((7, 1.8, 1.8), (0, 0.9, 0), "trunk"), D((0.2, 1.4, 1.4), (3.55, 0.9, 0), "wood_light"),
                           D((0.2, 1.4, 1.4), (-3.55, 0.9, 0), "wood_light"), B((2.4, 0.4, 1.4), (-1, 2.0, 0), "moss")]
          + use("mushroom", (2.0, 1.8, 0.1), 0, 0.8))
    fern = [D((0.4, 0.8, 0.4), (0, 0.4, 0), "leaf_dark")]
    for i in range(6):
        a = 60 * i + 15
        fern.append(D((2.4, 0.12, 0.6), (math.cos(math.radians(a)) * 1.05, 0.7, -math.sin(math.radians(a)) * 1.05),
                      "leaf" if i % 2 else "leaf_dark", (0, a, 30)))
    asset("fern", "props", fern)
    asset("stump", "props", [B((3.6, 2.2, 3.6), (0, 1.1, 0), "trunk"), D((3.0, 0.1, 3.0), (0, 2.25, 0), "wood_light"),
                             D((1.6, 0.12, 1.6), (0, 2.31, 0), "wood"), B((1.2, 0.9, 1.2), (2.1, 0.45, 0.3), "trunk_dark"),
                             B((1.1, 0.8, 1.1), (-1.6, 0.4, 1.5), "trunk_dark"), D((1.6, 0.3, 1.2), (1.0, 1.7, -1.85), "moss")]
          + use("mushroom", (1.9, 0, -1.4), 20, 0.8))
    asset("log_large", "props", [B((16, 3.2, 3.2), (0, 1.6, 0), "trunk"), D((0.2, 2.6, 2.6), (8.05, 1.6, 0), "wood_light"),
                                 D((0.2, 2.6, 2.6), (-8.05, 1.6, 0), "wood_light"), D((0.25, 1.3, 1.3), (8.12, 1.6, 0), "wood"),
                                 B((6, 0.5, 2.4), (-3, 3.45, 0), "moss"), B((3, 0.4, 2), (4.5, 3.4, 0.2), "moss"),
                                 B((0.9, 2.4, 0.9), (2, 4.0, 0.6), "trunk", (20, 0, -25))]
          + use("mushroom_cluster", (-6, 3.2, 0.4), 40) + use("fern", (5.5, 0, 2.4), 10, 0.8))
    asset("boulder", "props", [B((8, 5, 7), (0, 2.5, 0), "rock"), B((5, 3.5, 5), (3.6, 1.75, 2.6), "rock_dark", (0, 20, 0)),
                               B((4, 3, 4.4), (-1.8, 6.4, 0.4), "rock", (0, 35, 6)), B((6, 0.6, 5), (0.4, 5.3, -0.6), "moss"),
                               D((0.6, 2.6, 0.4), (-2, 3.6, -3.6), "moss"), D((0.6, 1.8, 0.4), (1.6, 4.0, -3.6), "moss")])
    asset("forest_floor_patch", "props", [D((3, 0.06, 2), (0, 0.03, 0), "leaf_dark", (0, 15, 0)),
                                          D((2, 0.07, 2.4), (1.6, 0.035, 1.0), "moss", (0, -20, 0)),
                                          D((1.6, 0.05, 1.2), (-1.6, 0.025, -1.2), "dirt_dark", (0, 40, 0)),
                                          D((2.2, 0.12, 0.12), (0.4, 0.1, -0.8), "trunk_dark", (0, 60, 0)),
                                          D((0.5, 0.06, 0.5), (-0.6, 0.06, 1.3), "leaf_light", (0, 30, 0))])


# ---------------------------------------------------------------- structures

def cliff(h, seed):
    rng = random.Random(seed)
    parts = [B((15, h, 8), (0, h / 2, 0.6), "cliff_dark")]   # core, mostly hidden by the courses
    y = 0.0
    while y < h - 0.5:
        ch = min(rng.choice([4, 5, 6]), h - y)
        x = -8.0
        while x < 7.9:
            w = min(rng.choice([4, 5, 6, 7]), 8 - x)
            out = rng.uniform(-0.5, 0.6)
            parts.append(B((w, ch, 2.2), (x + w / 2, y + ch / 2, -4.0 - out), rng.choice(["cliff", "cliff", "cliff_dark"])))
            x += w
        y += ch
    parts.append(B((16.4, 1.2, 10.4), (0, h + 0.6, 0), "moss"))
    for _ in range(5):
        length = rng.uniform(2, 7)
        parts.append(D((rng.uniform(0.8, 1.8), length, 0.6), (rng.uniform(-7, 7), h - length / 2, -5.3), "moss"))
    for _ in range(2):
        parts.append(B((rng.uniform(2, 4), 1.2, rng.uniform(2, 3)), (rng.uniform(-6, 6), h + 1.8, rng.uniform(-3, 3)), "grass"))
    return parts


def define_structures():
    gate = []
    for s in (-1, 1):
        x = s * 10
        gate += [B((4.4, 2, 4.4), (x, 1, 0), "stone_dark"), B((3.2, 13, 3.2), (x, 8.5, 0), "stone"),
                 B((3.6, 1.2, 3.6), (x, 6, 0), "stone_dark"), B((3.8, 0.7, 3.8), (x, 15.35, 0), "gold")]
        gate += banner(x, 10, -1.7, -1, 1.8, 4) + banner(x, 10, 1.7, 1, 1.8, 4)
    gate += [B((26, 3, 4.2), (0, 17.2, 0), "stone"), B((28, 0.8, 4.6), (0, 19.1, 0), "stone_dark"),
             B((5, 4.4, 4.8), (0, 19.6, 0), "stone"), D((2, 2, 0.3), (0, 18.6, -2.45), "gold", (0, 0, 45), glow=True),
             D((2, 2, 0.3), (0, 18.6, 2.45), "gold", (0, 0, 45), glow=True),
             B((0.6, 14, 14), (0, 8.2, 0), "portal", (0, 90, 0), shape="C", glow=True, alpha=0.3, collide=False, query=False,
               light=(24, 2), name="Portal"),
             B((0.7, 8, 8), (0, 8.2, 0), "portal_dark", (0, 90, 0), shape="C", glow=True, alpha=0.35, collide=False, query=False)]
    asset("gate_arch", "structures", gate)
    forge = [B((7, 1.2, 5), (0, 0.6, 0), "stone_dark"), B((5, 1, 3.4), (0, 1.7, 0), "metal", name="Anvil"),
             B((1.6, 0.6, 1.2), (3.2, 1.9, 0), "metal", studs=False),
             B((1.6, 3, 1.6), (0, 5, 0), "crystal", (35, 45, 0), glow=True, light=(22, 2.5), collide=False, name="Gem")]
    for i in range(4):
        a = math.radians(45 + i * 90)
        x, z = math.cos(a) * 7.5, math.sin(a) * 7.5
        forge += [B((1.3, 3.6, 1.3), (x, 1.8, z), "stone"), B((1.5, 0.35, 1.5), (x, 3.78, z), "gold", glow=True, collide=False)]
    asset("forge_altar", "structures", forge)
    for name, h, seed in (("cliff_low", 18, 1), ("cliff_mid", 26, 2), ("cliff_high", 34, 3)):
        asset(name, "structures", cliff(h, seed))
    asset("ruin_pillar", "structures", [B((4, 1, 4), (0, 0.5, 0), "stone_dark"), B((2.8, 6, 2.8), (0, 4, 0), "stone"),
                                        B((2.8, 1.6, 2.8), (0.3, 7.6, 0.2), "stone", (8, 20, -12)),
                                        B((1.6, 1, 1.4), (2.4, 0.5, 1.3), "stone_dark", (0, 30, 0)), B((1.4, 0.4, 1.2), (-0.4, 7.1, 0.9), "moss")])
    asset("ruin_wall", "structures", [B((8, 2, 1.6), (0, 1, 0), "stone"), B((5, 2, 1.6), (-1.5, 3, 0), "stone_dark"),
                                      B((2, 1.6, 1.6), (-3, 4.8, 0), "stone"), B((2, 1.4, 1.6), (2.6, 0.7, -2.2), "stone", (0, 25, 10)),
                                      B((3, 0.4, 1.4), (-2, 4.1, 0.1), "moss")])


# ---------------------------------------------------------------- mission gate
# Built from the owner's asset sheet (raw/2026-12-07-art-mission-gate.webp). Gate frame: origin on the ground under
# the centre of the portal, x across (the viewer's left is +X), y up, -Z towards the stairs. Footprint 32 x 16.

RISE, TREAD = 1.3, 1.5            # stair riser and tread
LAND = 5 * RISE                   # 6.5: walking height of the landing and the portal floor
FRONT = -9.5                      # foot of the stairs
TOP_RISER = FRONT + 4 * TREAD     # -3.5: front edge of the landing
ARCH_Z0, ARCH_Z1 = -0.5, 4.5      # front and back faces of the arch
BACK = 6.5                        # back edge of the platform
SPRING = 8.5                      # spring line of the arch above the landing (15 above the ground)
OPENING = 6.0                     # half-width of the opening; its arch is a half circle of this radius
STONES = ("gate_stone", "gate_stone_light", "gate_stone", "gate_stone_dark")
DECO = dict(studs=False, collide=False, query=False)


def tri(a, b, c, t, color, **kw):
    """A wedge whose cross-section is the right triangle a (the right angle), b, c, extruded t along its normal."""
    a, b, c = Vector(a), Vector(b), Vector(c)
    up, back = c - a, a - b                      # Roblox wedge: local +Y runs from a to c, local +Z from b to a
    assert abs(up.dot(back)) < 1e-6 * up.length * back.length, "the legs must be perpendicular"
    Y, Z = up.normalized(), back.normalized()
    return B((t, up.length, back.length), (b + c) / 2, color, Matrix((Y.cross(Z), Y, Z)).transposed(), shape="W", **kw)


def bar(p, q, w, t, color, z=0.0, extra=0.0, **kw):
    """A box from p to q in the XY plane (lengthened by `extra` at both ends), w wide, t thick, centred at depth z."""
    d = Vector((q[0] - p[0], q[1] - p[1], 0))
    mid = Vector(((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, z))
    return B((d.length + 2 * extra, w, t), mid, color, (0, 0, math.degrees(math.atan2(d.y, d.x))), **kw)


def star(r, waist, t, color, ry=None, **kw):
    """Four-point star in the XY plane, tips r from the centre (the upper and lower tips ry, if given), t thick:
    eight wedges meeting at the centre."""
    out = []
    for ang in (0, 90, 180, 270):
        d = Vector((round(math.cos(math.radians(ang))), round(math.sin(math.radians(ang))), 0))
        side = Vector((-d.y, d.x, 0))
        tip = d * (r if d.y == 0 else (ry or r))
        out += [tri((0, 0, 0), tip, side * s * waist, t, color, **kw) for s in (-1, 1)]
    return out


def pyramid(half, h, color, color2=None, **kw):
    """Square pyramid on the origin, base 2 * half across, apex h up: four corner wedges, apexes at the centre.
    With color2, neighbouring wedges alternate colours, so each face shows as two facets."""
    out = []
    for qx in (-1, 1):
        for qz in (-1, 1):
            inward = Vector((-qx, 0, -qz))  # a corner wedge's apex is over its local +X -Z corner
            yaw = max((0, 90, 180, 270), key=lambda y: (rot(0, y, 0) @ Vector((1, 0, -1))).dot(inward))
            c = color2 if color2 and qx != qz else color
            out.append(B((half, h, half), (qx * half / 2, h / 2, qz * half / 2), c, (0, yaw, 0), shape="K", **kw))
    return out


def crystal(w, h, tip, core="crystal_pink", light=None, **kw):
    """Crystal standing on the origin, turned 45 degrees: a glass prism w across and h tall with a pyramid tip in two
    shades, round a Neon core that glows through the glass, so it reads as a crystal and still glows (owner,
    2026-12-08). light = (range, brightness) puts a PointLight in the core. kw: flags for every part (DECO)."""
    glass = {**kw, "studs": False, "mat": "Glass", "alpha": 0.15}
    ch = h + tip * 0.45  # the core reaches into the tip, where the glass is still wider than it
    return move([B((w, h, w), (0, h / 2, 0), "crystal_shell", **glass),
                 B((w * 0.45, ch, w * 0.45), (0, ch / 2, 0), core, **{**kw, "studs": False}, glow=True, light=light)]
                + move(pyramid(w / 2, tip, "crystal_shell", "crystal_shell_dark", **glass), (0, h, 0)), r=(0, 45, 0))


def blade(length, width, color):
    """Leaf blade standing on the origin in the XY plane: a flat base `width` across, tip `length` up."""
    return [tri((0, 0, 0), (0, length, 0), (s * width / 2, 0, 0), 0.12, color) for s in (-1, 1)]


def splits(a, b, size, offset=0.0):
    """Cuts [a, b] into pieces about `size` long, the first cut `offset` in, without slivers under a third of size."""
    cuts = sorted({a, b} | {round(a + offset + k * size, 6) for k in range(int((b - a) / size) + 2)
                            if a + 1e-6 < a + offset + k * size < b - 1e-6})
    if len(cuts) > 2 and cuts[1] - cuts[0] < size / 3:
        del cuts[1]
    if len(cuts) > 2 and cuts[-1] - cuts[-2] < size / 3:
        del cuts[-2]
    return list(zip(cuts[:-1], cuts[1:]))


def bricks(x0, x1, y0, y1, z0, z1, bx, by, bz, seed=0, colors=STONES):
    """Fills a box with staggered blocks about bx x by x bz, each a stone shade picked by a seeded draw."""
    rng = random.Random(seed)
    out = []
    for i, (ya, yb) in enumerate(splits(y0, y1, by)):
        for j, (za, zb) in enumerate(splits(z0, z1, bz, bz / 2 if i % 2 else 0)):
            for xa, xb in splits(x0, x1, bx, bx / 2 if (i + j) % 2 else 0):
                out.append(B((xb - xa, yb - ya, zb - za), ((xa + xb) / 2, (ya + yb) / 2, (za + zb) / 2), rng.choice(colors)))
    return out


def ring(cy, r_in, r_out, z0, z1, colors, fronts, **kw):
    """An arch of voussoirs round (0, cy) from 0 to 180 degrees, one block per entry of r_out (its outer radius).
    Neighbouring outer corners meet. Each block's front stands fronts[i % n] ahead of z0, so neighbours never
    share a front plane (overlapping coplanar faces flicker in Roblox)."""
    step = 180 / len(r_out)
    out = []
    for i, ro in enumerate(r_out):
        th = math.radians(step * (i + 0.5))
        zf = z0 - fronts[i % len(fronts)]
        rm = (r_in + ro) / 2
        out.append(B((2 * ro * math.tan(math.radians(step / 2)), ro - r_in, z1 - zf),
                     (math.cos(th) * rm, cy + math.sin(th) * rm, (zf + z1) / 2), colors[i % len(colors)],
                     (0, 0, math.degrees(th) - 90), **kw))
    return out


def gate_stairs():
    """Stair segment: four steps, 12 wide, rising 5.2 over 6 towards +Z. Origin under the middle of the run."""
    rng = random.Random(4)
    out = []
    for k in range(4):
        z0 = -3 + k * TREAD
        for xa, xb in splits(-6, 6, 3, 1.5 if k % 2 else 0):
            out.append(B((xb - xa, (k + 1) * RISE, TREAD), ((xa + xb) / 2, (k + 1) * RISE / 2, z0 + TREAD / 2), rng.choice(STONES)))
    return out


def gate_stringer():
    """Sloped side wall of the stairs: 2.4 wide, 5.4 long, 2.3 tall at the front rising to 7 at the back, in three
    blocks with wedge tops."""
    seg, slope = 1.8, 4.7 / 5.4
    out = []
    for s in range(3):
        z = -2.7 + s * seg + seg / 2
        base = 2.3 + slope * seg * s
        out.append(B((2.4, base, seg), (0, base / 2, z), ("gate_stone", "gate_stone_dark", "gate_stone")[s]))
        out.append(B((2.4, slope * seg, seg), (0, base + slope * seg / 2, z), ("gate_stone_light", "gate_stone", "gate_stone_light")[s], shape="W"))
    return out


def gate_lantern(y):
    """Lantern standing at height y: glowing box with a cross mullion on every face, stepped roof and knob, 4.1 tall."""
    dark = "lantern_dark"
    mid = y + 0.3 + 1.1
    out = [B((2.5, 0.3, 2.5), (0, y + 0.15, 0), dark, studs=False),
           B((2.0, 2.2, 2.0), (0, mid, 0), "lantern_glow", glow=True, light=(14, 1.4), collide=False),
           D((2.06, 0.16, 2.06), (0, mid, 0), dark), D((0.16, 2.2, 2.06), (0, mid, 0), dark), D((2.06, 2.2, 0.16), (0, mid, 0), dark),
           B((2.9, 0.45, 2.9), (0, y + 2.725, 0), dark, studs=False), B((2.1, 0.35, 2.1), (0, y + 3.125, 0), dark, studs=False),
           D((0.6, 0.35, 0.6), (0, y + 3.475, 0), dark), D((1.0, 0.45, 1.0), (0, y + 3.875, 0), dark)]
    out += [D((0.28, 2.2, 0.28), (sx * 0.95, mid, sz * 0.95), dark) for sx in (-1, 1) for sz in (-1, 1)]
    return out


def gate_pillar():
    """Side pillar: a 3.6-stud stone pedestal 1.8 tall with a lantern on top. Origin under its centre."""
    return [B((3.6, 1.5, 3.6), (0, 0.75, 0), "gate_stone"), B((3.7, 0.3, 3.7), (0, 1.65, 0), "gate_stone_light")] + gate_lantern(1.8)


def gate_portal():
    """Portal opening: two jambs, a nine-block arch, a glowing gold trim and the swirling portal. Opening 12 wide and
    14.5 tall (a half circle on 8.5 of straight jamb), 20 wide over the jambs, 5 deep. Origin on its floor under the
    centre of the portal surface, which is 0.5 behind the front face. Parts named Portal and Swirl are the effect."""
    out = []
    for s in (-1, 1):
        lo, hi = sorted((OPENING * s, 10 * s))
        out += bricks(lo, hi, 0, SPRING, ARCH_Z0, ARCH_Z1, 2, 1.7, 5, seed=8 + s)
        out.append(B((1.2, 1.9, 1.1), (6.4 * s, 0.95, -0.95), "gate_stone_light"))  # plinth at the foot of the opening
        out.append(B((0.45, SPRING - 1.9, 0.35), (6.225 * s, (SPRING + 1.9) / 2, -0.675), "trim_glow", glow=True, **DECO))
    out += ring(SPRING, OPENING, [8.3] * 9, ARCH_Z0, ARCH_Z1, ("gate_stone", "gate_stone_light"), (0.04, 0.12))
    out += ring(SPRING, OPENING, [6.45] * 9, -0.85, -0.5, ("trim_glow",), (0,), glow=True, **DECO)
    # the portal surface fills the opening; the swirl is drawn on it in front, centred 6.5 up
    out.append(B((12, SPRING, 0.2), (0, SPRING / 2, 0), "portal_violet", glow=True, name="Portal", **DECO))
    out.append(B((0.2, 12.16, 12.16), (0, SPRING, 0), "portal_violet", (0, 90, 0), shape="C", glow=True, light=(22, 2),
                 name="Portal", **DECO))
    cy = 6.5
    for d, color, z in ((11.4, "swirl_outer", -0.12), (8.4, "swirl_mid", -0.14), (4.8, "swirl", -0.16), (1.8, "swirl_light", -0.19)):
        out.append(D((0.03, d, d), (0, cy, z), color, (0, 90, 0), shape="C", glow=True, name="Swirl"))
    for k in range(6):  # three bright arms winding out from the centre, three faint ones between them
        bright = k % 2 == 0
        n, turn, reach = (20, 400, 5.3) if bright else (12, 300, 4.6)
        pts = []
        for j in range(n + 1):
            t = j / n
            a = math.radians(90 + k * 60 - t * turn)
            pts.append((math.cos(a) * (0.4 + reach * t), cy + math.sin(a) * (0.4 + reach * t)))
        for j in range(n):
            w = 0.1 + (0.3 if bright else 0.16) * math.sin(math.pi * (j + 0.5) / n) ** 0.7
            color = ("swirl_light" if j < 0.7 * n else "swirl") if bright else "swirl"
            out.append(bar(pts[j], pts[j + 1], w, 0.05, color, z=-0.22 if bright else -0.205,
                           extra=0.06, glow=True, name="Swirl", **DECO))
    rng = random.Random(45)
    for _ in range(16):  # sparkles
        r, a = rng.uniform(1.4, 5.7), rng.uniform(0, 2 * math.pi)
        x, y = math.cos(a) * r, cy + math.sin(a) * r
        if abs(x) < 5.6 and 0.5 < y < 12:
            k = rng.uniform(0.14, 0.26)
            out.append(D((k, k, 0.05), (x, y, -0.25), "swirl_light", (0, 0, 45), glow=True, name="Swirl"))
    out.append(D((11.6, 0.06, 0.7), (0, 0.03, -0.6), "swirl", glow=True))  # glow on the floor at the foot of the portal
    return out


def gate_sign_arch():
    """Arch and top sign (removable): a seven-block outer arch that rests on the portal's jambs, the name plate and
    the gear crest. Origin on the spring line under the centre. The plate's text is set per placement."""
    out = ring(0, 8.3, [9.75, 11, 11, 11, 11, 11, 9.75], ARCH_Z0, ARCH_Z1,
               ("gate_stone_light", "gate_stone", "gate_stone_dark", "gate_stone_light", "gate_stone_dark", "gate_stone", "gate_stone_light"),
               (0.08, 0.16))
    # name plate: a long hexagon 17.2 x 4.6 with a raised gold frame round a purple panel
    zf, zb, zp = -1.9, -0.5, -1.7         # frame front, back, panel front
    top, bot, mid, xe, xt = 8.3, 3.7, 6.0, 7.2, 8.6
    depth, zc = zb - zf, (zf + zb) / 2
    # the plate is smooth: no stud texture on its frame or panel (owner, 2026-12-08)
    out += [B((2 * xe, 0.55, depth), (0, top - 0.275, zc), "gate_gold", studs=False),
            B((2 * xe, 0.55, depth), (0, bot + 0.275, zc), "gate_gold", studs=False)]
    for sx in (-1, 1):
        for (x0, y0), (x1, y1) in (((xe, top), (xt, mid)), ((xt, mid), (xe, bot))):
            p, q = Vector((sx * x0, y0)), Vector((sx * x1, y1))
            n = Vector((-(q - p).y, (q - p).x)).normalized()
            n = n if n.dot(Vector((0, mid)) - p) > 0 else -n
            out.append(bar(p + n * 0.275, q + n * 0.275, 0.55, depth, "gate_gold", z=zc, extra=0.2, studs=False))
    out.append(B((2 * xe, top - bot - 0.8, zb - zp), (0, mid, (zp + zb) / 2), "gate_purple", name="Sign", studs=False,
                 text={"v": "Mission 1", "c": "sign_text", "s": "sign_stroke", "w": 0.66, "h": 0.74}))
    out += [tri((0, bot, -0.7), (sx * 0.75, bot, -0.7), (0, bot - 0.9, -0.7), 0.4, "trim_glow", glow=True, **DECO) for sx in (-1, 1)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            out.append(tri((sx * xe, mid, (zp + zb) / 2), (sx * 8.0, mid, (zp + zb) / 2), (sx * xe, mid + sy * 1.9, (zp + zb) / 2),
                           zb - zp, "gate_purple"))
        out += move(star(0.95, 0.28, 0.12, "gate_gold", **DECO), (sx * 6.25, mid, zp - 0.06))
    # gear crest: gold rim with five teeth over a dark face, a gold hub ring and a star
    gy = 10.6
    out.append(B((0.9, 6.8, 6.8), (0, gy, -0.95), "gate_gold", (0, 90, 0), shape="C"))
    for a in (0, 45, 90, 135, 180):
        out.append(B((1.4, 1.1, 0.9), (math.cos(math.radians(a)) * 3.75, gy + math.sin(math.radians(a)) * 3.75, -0.95), "gate_gold", (0, 0, a - 90)))
    out += [D((0.06, 5.4, 5.4), (0, gy, -1.43), "gear_dark", (0, 90, 0), shape="C"),
            D((0.12, 4.3, 4.3), (0, gy, -1.52), "gate_gold", (0, 90, 0), shape="C"),
            D((0.06, 2.9, 2.9), (0, gy, -1.61), "gear_dark", (0, 90, 0), shape="C")]
    out += move(star(1.15, 0.32, 0.08, "gate_gold", **DECO), (0, gy, -1.68))
    out += [bar((sx * 4.9, 8.35), (sx * 2.0, 9.4), 0.5, 0.9, "gate_gold", z=-1.05) for sx in (-1, 1)]  # gear braces
    return out


def gate_banner():
    """Hanging banner: a 6.7-stud gold rod with collars and end caps, purple cloth 3.7 wide with a pointed foot, gold edges
    and a star; 8.1 long below the rod. Origin at the middle of the rod. Faces -Z; decoration only."""
    out = [D((6.0, 0.5, 0.5), (0, 0, 0), "gate_gold", shape="C"),
           D((3.7, 5.6, 0.2), (0, -3.2, 0), "gate_purple"), D((2.9, 0.8, 0.34), (0, -0.55, 0), "gate_purple_light")]
    for sx in (-1, 1):
        out += [D((0.55, 0.85, 0.85), (sx * 2.05, 0, 0), "gate_gold", shape="C"), D((0.7, 1.05, 1.05), (sx * 2.85, 0, 0), "gate_gold", shape="C"),
                D((0.2, 1.3, 1.3), (sx * 3.25, 0, 0), "gate_gold", shape="C"),
                tri((0, -6, 0), (sx * 1.85, -6, 0), (0, -8.1, 0), 0.2, "gate_purple", **DECO),
                D((0.32, 5.6, 0.3), (sx * 1.85, -3.2, 0), "gate_gold"),
                bar((sx * 1.85, -6), (0, -8.1), 0.32, 0.3, "gate_gold", extra=0.14, **DECO)]
    return out + move(star(1.1, 0.3, 0.1, "gate_gold", **DECO), (0, -3.0, -0.15))


def gate_crystals(m=1):
    """Crystal planter for a front corner: a low stone box with four glowing crystals and leaves at its ends.
    Origin under its centre; m = -1 gives the mirror image for the other side."""
    out = [B((4.4, 1.1, 3.0), (0, 0.55, 0), "gate_stone_light")]
    for i, (x, z, w, h, tip, tx, tz, yaw) in enumerate(((0.1, 0.1, 1.3, 2.9, 1.1, 0, 4, 10), (-1.2, 0.25, 0.95, 1.9, 0.85, 0, 24, 30),
                                                      (1.25, -0.1, 0.9, 1.6, 0.75, -6, -26, 15), (-0.4, -0.9, 0.65, 0.9, 0.55, -28, 6, 40))):
        out += move(crystal(w, h, tip, light=(8, 1) if i == 0 else None, **DECO), (m * x, 1.1, z), rot(tx, 0, m * tz) @ rot(0, m * yaw, 0))
    for x, z, yaw, tilt, length, color in ((2.3, 0.5, 90, 40, 2.8, "leaf"), (2.4, -0.7, 65, 50, 2.3, "leaf_light"),
                                           (2.0, 1.3, 125, 36, 2.4, "leaf_dark"), (2.6, 0.0, 100, 62, 1.8, "leaf_light"),
                                           (-2.3, 0.5, -90, 42, 2.2, "leaf"), (-2.3, -0.7, -112, 52, 1.8, "leaf_light"),
                                           (0.9, 1.6, 10, 34, 2.0, "leaf_dark"), (-0.8, 1.6, -15, 40, 1.7, "leaf")):
        out += move(blade(length, 1.0, color), (m * x, 0, z), rot(0, m * yaw, 0) @ rot(tilt, 0, 0))
    return out


def gate_platform():
    """Base platform in the gate frame (before centring): the landing at 6.5, a slab round the sides, a terrace on
    each side at landing height, a higher step behind each lantern, and fill under the pillars."""
    rng = random.Random(3)
    out = []
    for row, (za, zb) in enumerate(((TOP_RISER, -2.0), (-2.0, ARCH_Z0))):
        for xa, xb in splits(-OPENING, OPENING, 3, 1.5 if row else 0):
            out.append(B((xb - xa, LAND, zb - za), ((xa + xb) / 2, LAND / 2, (za + zb) / 2), rng.choice(STONES)))
    out.append(B((12, LAND, BACK - ARCH_Z0), (0, LAND / 2, (ARCH_Z0 + BACK) / 2), "gate_stone"))
    for s in (-1, 1):
        def span(a, b):
            return sorted((a * s, b * s))
        x0, x1 = span(6, 8.4)
        out.append(B((x1 - x0, LAND, BACK + 4.1), ((x0 + x1) / 2, LAND / 2, (BACK - 4.1) / 2), "gate_stone"))
        out += bricks(*span(8.4, 16), 0, RISE, FRONT, BACK, 2.6, RISE, 4, seed=10 + s)               # slab
        out += bricks(*span(8.4, 14.6), RISE, LAND, -5.6, BACK, 3.1, 5.2 / 3, 6, seed=20 + s)        # terrace
        out += bricks(*span(10, 12.8), LAND, LAND + 2 * RISE, ARCH_Z0, BACK, 2.8, RISE, 3.5, seed=30 + s)  # step
    return out


PLATFORM_AT = (0, 0, -1.5)  # the platform's footprint centre in the gate frame


def define_gate():
    asset("gate_stairs", "gate", gate_stairs())
    asset("gate_stringer", "gate", gate_stringer())
    asset("gate_pillar", "gate", gate_pillar())
    asset("gate_portal", "gate", gate_portal())
    asset("gate_sign_arch", "gate", gate_sign_arch())
    asset("gate_banner", "gate", gate_banner())
    asset("gate_crystals", "gate", gate_crystals())
    asset("gate_platform", "gate", move(gate_platform(), -Vector(PLATFORM_AT)))
    gate = (use("gate_platform", PLATFORM_AT) + use("gate_stairs", (0, 0, -6.5)) + use("gate_portal", (0, LAND, 0))
            + use("gate_sign_arch", (0, LAND + SPRING, 0)) + use("gate_crystals", (11.6, RISE, -7.5))
            + move(gate_crystals(-1), (-11.6, RISE, -7.5)))
    for s in (-1, 1):
        gate += use("gate_stringer", (7.2 * s, 0, -6.8)) + use("gate_pillar", (8.8 * s, LAND, -2.3)) + use("gate_banner", (12 * s, 18.5, 1.0))
    asset("mission_gate", "gate", gate)


# ---------------------------------------------------------------- lobby pieces
# After the owner's lobby reference (raw/2026-12-07-art-lobby.webp). Stall frame: origin on the ground under the
# centre of the stall, the counter at the front (-Z). The stall's goods share its frame, so both are placed at the
# same CFrame.

STALL_SLOPE = 2 / 7.2  # the awning rises 2 studs from the front posts to the back posts


def market_stall(wands=False):
    """A wooden market stall 16 wide and 8 deep: a counter at the front with a kickboard, a gold band and three framed
    panels (plank panels with gold rivets, and in the middle the sign's motif: a gold diamond with a star),
    shelves at the back, four posts, a purple and white striped awning that slopes down to the front and ends in a
    pointed valance, two hanging lanterns, and a gold-framed purple sign board hung on the front posts above the
    awning. Wands & Staffs (the wands stall) has taller posts and a striped back wall. The sign text is set per placement."""
    rise = 3.0 if wands else 0.0
    out = [B((14.1, 3.2, 1.8), (0, 1.6, -2.7), "wood"),                 # counter
           B((14.1, 0.4, 2.4), (0, 3.4, -2.8), "wood_light")]           # counter top, 3.6 up
    fz = -3.6  # the counter's front face
    out += [B((14.3, 0.5, 0.36), (0, 0.25, fz - 0.06), "wood_dark", studs=False),     # kickboard
            D((14.3, 0.22, 0.16), (0, 3.08, fz - 0.08), "gate_gold")]                   # gold band under the top
    h, y = 2.15, 1.72
    for x, w in ((-4.75, 4.2), (0, 4.0), (4.75, 4.2)):
        out += [D((w, 0.26, 0.2), (x, y + h / 2 - 0.13, fz - 0.1), "wood_light"),      # frame
                D((w, 0.26, 0.2), (x, y - h / 2 + 0.13, fz - 0.1), "wood_light"),
                D((0.26, h, 0.2), (x - w / 2 + 0.13, y, fz - 0.1), "wood_light"),
                D((0.26, h, 0.2), (x + w / 2 - 0.13, y, fz - 0.1), "wood_light")]
        if x == 0:  # the middle panel repeats the sign's motif
            out += [D((w - 0.52, h - 0.52, 0.08), (x, y, fz - 0.04), "gate_purple"),
                    D((1.75, 1.75, 0.16), (x, y, fz - 0.12), "gate_gold", (0, 0, 45)),
                    D((1.3, 1.3, 0.12), (x, y, fz - 0.2), "gate_purple_light", (0, 0, 45))]
            out += move(star(0.62, 0.19, 0.08, "gate_gold", **DECO), (x, y, fz - 0.28))
        else:       # plank panels with a gold rivet in each corner of the frame
            out += [D((w - 0.52, h - 0.52, 0.06), (x, y, fz - 0.03), "wood_dark")]
            out += [D((0.1, h - 0.52, 0.04), (x + dx, y, fz - 0.07), "trunk_dark") for dx in (-0.75, 0, 0.75)]
            out += [D((0.22, 0.22, 0.1), (x + sx * (w / 2 - 0.13), y + sy * (h / 2 - 0.13), fz - 0.24), "gate_gold")
                    for sx in (-1, 1) for sy in (-1, 1)]
    out += [B((14, 6.4, 0.8), (0, 3.2, 3.2), "wood_dark"),               # back board and two shelves
            B((13, 0.3, 1.6), (0, 2.6, 2.4), "wood_light", studs=False),
            B((13, 0.3, 1.6), (0, 5.0, 2.4), "wood_light", studs=False)]
    tilt = -math.degrees(math.atan(STALL_SLOPE))  # turns a part's +Z end up the awning's slope
    for sx in (-1, 1):
        out += [B((0.6, 6.4, 1.8), (sx * 6.8, 3.2, 2.4), "wood"),        # shelf ends
                B((0.9, 12.6 + rise, 0.9), (sx * 7.5, 6.3 + rise / 2, -3.6), "wood"),      # front post, up through the awning to the sign
                B((1.2, 0.4, 1.2), (sx * 7.5, 12.8 + rise, -3.6), "wood_light"),  # its cap
                B((0.9, 10.4 + rise, 0.9), (sx * 7.5, 5.2 + rise / 2, 3.6), "wood"),       # back post
                B((0.6, 0.6, 7.5), (sx * 7.5, 9.4 + rise, 0), "wood_dark", (tilt, 0, 0)),  # beam under the awning
                D((1.4, 0.3, 0.3), (sx * 8.05, 7.9 + rise, -3.6), "metal"),     # lantern bracket and chain
                D((0.12, 0.5, 0.12), (sx * 8.6, 7.55 + rise, -3.6), "metal")]
        out += lantern(sx * 8.6, 6.75 + rise, -3.6, (12, 1.2), 0.75)
    # awning: eight stripes, 2 wide, from z -4.8 to 4.0 on a line 0.3 above the beams
    z0, z1 = -4.8, 4.0
    zc = (z0 + z1) / 2
    yc = 8.7 + rise + (zc + 3.6) * STALL_SLOPE
    length = (z1 - z0) * math.sqrt(1 + STALL_SLOPE ** 2)
    y_front = 8.7 + rise + (z0 + 3.6) * STALL_SLOPE
    for i in range(8):
        x, color = -7 + 2 * i, ("gate_purple", "white")[i % 2]
        out += [B((2, 0.3, length), (x, yc, zc), color, (tilt, 0, 0), studs=False),
                D((2, 0.7, 0.2), (x, y_front - 0.45, z0 - 0.05), color)]             # valance
        if wands:
            # Continue each awning stripe down the inside of the stall, clipping the end strips to the board.
            left, right = max(-7, x - 1), min(7, x + 1)
            wall_z = 2.765
            wall_top = yc + (wall_z - zc) * STALL_SLOPE - 0.15 / math.cos(math.radians(tilt))
            out.append(D((right - left, wall_top, 0.06), ((left + right) / 2, wall_top / 2, wall_z),
                         color, name=f"Back stripe {i + 1}"))
        tip = y_front - 0.8  # each stripe's valance ends in a point, 0.7 deep
        out += [tri((x, tip, z0 - 0.05), (x + s, tip, z0 - 0.05), (x, tip - 0.7, z0 - 0.05), 0.2, color, **DECO) for s in (-1, 1)]
    out.append(D((16.4, 0.25, 0.3), (0, y_front - 0.05, z0 - 0.1), "gate_gold"))
    # sign board hung on the front of the front posts (their front face is at z -4.05), above the awning: a purple
    # panel in a gold frame with pointed ends and two stars
    sy, sz = 11.2 + rise, -4.25
    out += [B((12.4, 2.6, 0.4), (0, sy, sz), "gate_purple", studs=False, name="Sign",
              text={"v": "Wands & Staffs" if wands else "Spells Market", "c": "sign_text", "s": "sign_stroke", "w": 0.76, "h": 0.72}),
            B((13.0, 0.35, 0.6), (0, sy + 1.45, sz + 0.05), "gate_gold", studs=False),
            B((13.0, 0.35, 0.6), (0, sy - 1.45, sz + 0.05), "gate_gold", studs=False)]
    for sx in (-1, 1):
        out += [B((2.05, 2.05, 0.6), (sx * 6.25, sy, sz + 0.05), "gate_gold", (0, 0, 45), studs=False),
                B((1.5, 1.5, 0.5), (sx * 6.25, sy, sz - 0.02), "gate_purple", (0, 0, 45), studs=False)]
        out += move(star(0.6, 0.18, 0.1, "gate_gold", **DECO), (sx * 6.25, sy, sz - 0.28))  # centred in the diamond
    return out


def book(x, y, z, w, h, d, color, yaw=0, lying=False):
    """A book standing on its foot at (x, y, z) (lying flat with lying=True), with a gold band on its spine."""
    if lying:
        return [B((w, d, h), (x, y + d / 2, z), color, (0, yaw, 0), studs=False),
                D((w + 0.04, d * 0.4, 0.2), (x, y + d / 2, z), "gate_gold", (0, yaw, 0))]
    return [B((w, h, d), (x, y + h / 2, z), color, (0, yaw, 0), studs=False),
            D((w + 0.04, 0.2, d + 0.04), (x, y + h * 0.75, z), "gate_gold", (0, yaw, 0))]


def potion(x, y, z, color, k=1.0):
    """A round potion bottle with a neck and a cork, standing at (x, y, z)."""
    return [B((0.9 * k, 0.9 * k, 0.9 * k), (x, y + 0.45 * k, z), color, shape="S", studs=False, collide=False),
            D((0.36 * k, 0.5 * k, 0.36 * k), (x, y + 1.05 * k, z), "white", alpha=0.3),
            D((0.42 * k, 0.25 * k, 0.42 * k), (x, y + 1.38 * k, z), "wood_light")]


SHELVES = (2.75, 5.15)  # tops of the stall's two shelves
COUNTER = 3.6           # top of the counter
BOOKS = ("banner", "gate_purple_light", "portal_dark", "mushroom_red", "ice", "grass_dark")


def shelf_books(seed):
    rng = random.Random(seed)
    out = []
    for y in SHELVES:
        x = -6.0
        while x < 6.0:
            w = rng.uniform(0.35, 0.6)
            if rng.random() < 0.15:
                x += 0.6  # a gap
            elif x + w < 6.0:
                out += book(x + w / 2, y, 2.4, w, rng.uniform(1.1, 1.7), 1.1, rng.choice(BOOKS), rng.uniform(-6, 6))
            x += w + 0.05
    return out


def stall_goods_spells():
    """The Spells Market's goods: spellbooks on the shelves, a stack of books, an open book and three potions on the
    counter. Same frame as market_stall."""
    out = shelf_books(5)
    out += book(-5.0, COUNTER, -2.8, 1.8, 1.3, 0.45, "gate_purple", 8, lying=True)
    out += book(-5.1, COUNTER + 0.45, -2.75, 1.6, 1.2, 0.4, "portal_dark", -14, lying=True)
    out += [D((2.6, 0.12, 1.7), (-1.6, COUNTER + 0.06, -2.8), "gate_purple", (0, -6, 0)),        # open book: cover
            D((1.2, 0.12, 1.5), (-2.2, COUNTER + 0.2, -2.8), "white", (0, -6, 7)),               # and pages
            D((1.2, 0.12, 1.5), (-1.0, COUNTER + 0.2, -2.86), "white", (0, -6, -7))]
    for x, color, k in ((2.4, "crystal_pink", 1.0), (3.6, "ice", 0.85), (4.9, "flower_yellow", 1.1)):
        out += potion(x, COUNTER, -2.7, color, k)
    return out


def stall_goods_wands():
    """The goods of Wands & Staffs: a rack of six wands with coloured tips and two wand boxes on the counter, and wand
    boxes on the shelves. Same frame as market_stall."""
    out = [B((7, 0.5, 1.2), (1.8, COUNTER + 0.25, -2.7), "wood_dark", studs=False)]
    for i, tip in enumerate(("crystal_pink", "ice", "gold", "flower_yellow", "crystal", "mushroom_red")):
        x = -1.0 + i * 1.12
        out += [D((0.22, 2.8, 0.22), (x, COUNTER + 1.9, -2.7), "trunk_dark", (-8, 0, 0)),
                D((0.3, 0.3, 0.3), (x, COUNTER + 0.75, -2.7), "gold"),
                D((0.5, 0.5, 0.5), (x, COUNTER + 3.35, -2.5), tip, shape="S")]
    for x, color in ((-5.0, "gate_purple"), (-4.8, "portal_dark")):
        out += [B((2.6, 0.5, 1.0), (x, COUNTER + 0.25 + (0.5 if color == "portal_dark" else 0), -2.8), color, (0, 6, 0), studs=False),
                D((0.3, 0.52, 1.04), (x, COUNTER + 0.25 + (0.5 if color == "portal_dark" else 0), -2.8), "gate_gold", (0, 6, 0))]
    rng = random.Random(9)
    for y in SHELVES:
        for x in (-4.6, -1.6, 1.4, 4.4):
            color = rng.choice(("gate_purple", "portal_dark", "banner", "wood_dark"))
            out += [B((2.4, 0.4, 0.8), (x, y + 0.2, 2.4), color, (0, rng.uniform(-5, 5), 0), studs=False),
                    D((0.3, 0.42, 0.84), (x, y + 0.2, 2.4), "gate_gold")]
    return out


def spawn_sigil():
    """The spawn sigil, flat on the paving: a gold ring 12 across, a thin inner ring and a four-point star, 0.08 thick.
    Decoration only."""
    out = []
    for r, w, n in ((5.65, 0.7, 32), (4.3, 0.25, 28)):
        for i in range(n):
            a = 2 * math.pi * i / n
            seg = 2 * (r + w / 2) * math.tan(math.pi / n) + 0.04
            out.append(D((seg, 0.08, w), (math.cos(a) * r, 0.04, math.sin(a) * r), "gate_gold", (0, -math.degrees(a) - 90, 0)))
    out += move(star(3.9, 0.95, 0.08, "gate_gold", **DECO), (0, 0.05, 0), (-90, 0, 0))
    out += [D((0.7, 0.08, 0.7), (math.cos(a) * 3.0, 0.04, math.sin(a) * 3.0), "gate_gold", (0, 45, 0))
            for a in (math.pi / 4, 3 * math.pi / 4, 5 * math.pi / 4, 7 * math.pi / 4)]
    return out


def curb(length, seed):
    """A low stone curb along x, centred on the origin: blocks 1.2 high and 1.6 deep."""
    rng = random.Random(seed)
    n = max(1, round(length / 4))
    w = length / n
    return [B((w - 0.12, 1.2, 1.6), (-length / 2 + w * (i + 0.5), 0.6, 0), rng.choice(("gate_stone", "gate_stone_light", "gate_stone_dark")))
            for i in range(n)]


WALL_TOP = 9.8  # the lobby wall's coping: well above a jump from the ground (Roblox's default jump is 7.2)
WALL_TOP_HIGH = 19.8  # the high wall behind the dais: above the eyes of a player on the dais (top at 8)


CONCRETE = ("wall_concrete", "wall_concrete_light", "wall_concrete", "wall_concrete_dark")


def lobby_wall(length, seed, top=WALL_TOP):
    """A section of the lobby's boundary wall along x, centred on the origin, its inner face towards -Z: a dark plinth
    2.8 deep, a body 1.8 deep of staggered blocks in warm concrete shades, and a light coping, `top` high (9.8;
    19.8 for the high wall). Its ends stop at the centres of the piers that stand at both ends."""
    return ([B((length, 1.2, 2.8), (0, 0.6, 0), "wall_concrete_dark")]
            + bricks(-length / 2, length / 2, 1.2, top - 0.8, -0.9, 0.9, 4.0, 1.95, 1.8, seed, CONCRETE)
            + [B((length, 0.8, 2.6), (0, top - 0.4, 0), "wall_concrete_light")])


def lobby_wall_pier(top=WALL_TOP):
    """A pier of the lobby wall: a dark base, concrete courses, a gold band under a light cap and a stone pyramid with a
    gold ball on top, 3.1 above the wall's coping (12.9 high; 22.9 for the high wall, which also has a gold band at
    8.9, level with the low wall's)."""
    dy = top - WALL_TOP
    out = [B((3.8, 1.4, 3.8), (0, 0.7, 0), "wall_concrete_dark")]
    shades = CONCRETE
    for i, (ya, yb) in enumerate(splits(1.4, 10.2 + dy, 2.2)):
        w = 3.2 if i % 2 == 0 else 3.3  # courses alternate a little in size, like laid stones
        out.append(B((w, yb - ya, w), (0, (ya + yb) / 2, 0), shades[i % len(shades)]))
    if dy > 0:
        out.append(D((3.5, 0.35, 3.5), (0, 8.9, 0), "gate_gold"))
    out += [D((3.5, 0.35, 3.5), (0, 8.9 + dy, 0), "gate_gold"),
            B((4.0, 0.7, 4.0), (0, 10.55 + dy, 0), "wall_concrete_light")]
    out += move(pyramid(1.5, 1.3, "wall_concrete", studs=False), (0, 10.9 + dy, 0))
    out.append(B((0.9, 0.9, 0.9), (0, 12.45 + dy, 0), "gate_gold", shape="S", studs=False))
    return out


CAPE_STANDS = (  # (cape id, name plate), tier I to X: I-V along the front row, VI-X along the raised back row
    ("Wanderer", "Wanderer's Cloak"), ("Ember", "Ember Cloak"), ("Frost", "Frostweave Cape"), ("Wildwood", "Wildwood Mantle"),
    ("Astral", "Astral Mantle"), ("Storm", "Stormcaller Cloak"), ("Tide", "Tidecaller Cape"), ("Holo", "Holo Mantle"),
    ("Void", "Void Shroud"), ("Chrono", "Chrono Mantle"))
CAPE_SPACING = 4.6     # between neighbouring stands along a row
CAPE_FRONT = (0.9, -3.6)   # (the level's top, the row's z)
CAPE_BACK = (2.3, 3.8)


def cape_pedestal(cape, label, x, base, z):
    """One stand: a plinth, a shaft with a gold band and a name plate on its front, a cap and a purple top plate named
    Stand_<cape id> with a gold star; its top 2.13 over `base`."""
    y = base
    out = [B((2.2, 0.4, 2.2), (x, y + 0.2, z), "wall_concrete_dark"),
           B((1.5, 1.3, 1.5), (x, y + 0.4 + 0.65, z), "wall_concrete"),
           D((1.62, 0.14, 1.62), (x, y + 1.62, z), "gate_gold"),
           B((2.0, 0.35, 2.0), (x, y + 1.875, z), "wall_concrete_light"),
           B((1.8, 0.08, 1.8), (x, y + 2.09, z), "gate_purple", studs=False, name=f"Stand_{cape}")]
    out += move(star(0.6, 0.18, 0.04, "gate_gold", **DECO), (x, y + 2.15, z), (-90, 0, 0))
    pz = z - 0.75
    out += [B((1.34, 0.56, 0.08), (x, y + 1.05, pz - 0.05), "gate_purple", studs=False, collide=False,
              text={"v": label, "c": "sign_text", "s": "sign_stroke", "w": 0.9, "h": 0.62}),
            D((1.46, 0.07, 0.1), (x, y + 1.36, pz - 0.06), "gate_gold"),
            D((1.46, 0.07, 0.1), (x, y + 0.74, pz - 0.06), "gate_gold")]
    return out


def cape_podium():
    """The wizard capes' podium (wiki/entities/wizard-capes.md), for the ten tiers: a platform of warm concrete 23.6 wide
    and 15 deep in two levels, a low front row (0.9 up) for tiers I to V and a raised back terrace (2.3 up) for VI to X,
    gold bands along their front edges and a purple strip inlaid along each row; five stands on each row, tier I on a
    visitor's left; a sign "Wizard Capes" in a gold frame high on two piers behind. The game floats each cape over its
    stand's top plate (Stand_<cape id>) and puts the prompt there. Origin on the ground under the front edge's middle
    plus 7.5 back (the platform's middle); it faces -Z."""
    half = 2 * CAPE_SPACING + 2.6   # 11.8
    front_top, front_z = CAPE_FRONT
    back_top, back_z = CAPE_BACK
    out = []
    # the front level, the whole platform, and the terrace on its back half, each with a gold band at its front edge
    out += [B((half * 2, front_top, 15), (0, front_top / 2, 0), "wall_concrete_dark"),
            B((half * 2 - 0.4, 0.12, 0.2), (0, front_top - 0.18, -7.55), "gate_gold", studs=False),
            B((half * 2 - 1.2, back_top - front_top, 8.0), (0, (front_top + back_top) / 2, 3.5), "wall_concrete_light"),
            B((half * 2 - 1.6, 0.12, 0.2), (0, back_top - 0.18, -0.55), "gate_gold", studs=False)]
    # steps up to the terrace at both ends
    for sx in (-1, 1):
        out.append(B((1.6, (front_top + back_top) / 2 - 0.15, 2.4), (sx * (half - 1.6), ((front_top + back_top) / 2 - 0.15) / 2 + front_top / 2, -1.7), "wall_concrete"))
    # purple strips inlaid along both rows
    out += [D((half * 2 - 2.0, 0.04, 2.8), (0, front_top + 0.02, front_z), "gate_purple"),
            D((half * 2 - 2.8, 0.04, 2.8), (0, back_top + 0.02, back_z), "gate_purple")]
    for i, (cape, label) in enumerate(CAPE_STANDS):
        col = i % 5
        x = (2 - col) * CAPE_SPACING  # +x is a visitor's left
        top, z = (CAPE_FRONT if i < 5 else CAPE_BACK)
        out += cape_pedestal(cape, label, x, top, z)
    # the sign on two piers behind the terrace, above the back row's capes
    for sx in (-1, 1):
        px = sx * (half - 0.6)
        out += [B((1.2, 0.4, 1.2), (px, back_top + 0.2, 6.6), "wall_concrete_dark"),
                B((0.8, 10.6, 0.8), (px, back_top + 0.4 + 5.3, 6.6), "wall_concrete"),
                D((0.95, 0.14, 0.95), (px, back_top + 9.4, 6.6), "gate_gold"),
                B((1.1, 0.4, 1.1), (px, back_top + 11.2, 6.6), "wall_concrete_light"),
                B((0.6, 0.6, 0.6), (px, back_top + 11.7, 6.6), "gate_gold", shape="S", studs=False)]
    sy, sz = back_top + 10.1, 6.25
    out += [B((half * 2 - 2.4, 1.9, 0.3), (0, sy, sz), "gate_purple", studs=False, name="Sign",
              text={"v": "Wizard Capes", "c": "sign_text", "s": "sign_stroke", "w": 0.55, "h": 0.72}),
            B((half * 2 - 1.8, 0.25, 0.45), (0, sy + 1.05, sz + 0.05), "gate_gold", studs=False),
            B((half * 2 - 1.8, 0.25, 0.45), (0, sy - 1.05, sz + 0.05), "gate_gold", studs=False)]
    for sx in (-1, 1):
        out += move(star(0.5, 0.15, 0.08, "gate_gold", **DECO), (sx * (half - 3.3), sy, sz - 0.2))
    return out


# ---------------------------------------------------------------- the Cape Hall (2026-12-14, wiki/entities/lobby.md)
# The lobby's east wing: twenty capes in two rows of ten facing each other across a carpeted aisle, an arch at the
# entrance, the Rebirth Altar at the far end, the leaderboards and the shop's displays. Warm concrete and gold like the
# lobby wall and the old podium; only the crystals glow (the lobby's rule).

def hall_stand(fancy=False):
    """One cape's stand in the hall: a stepped plinth of warm concrete, a shaft with a gold band and a name plate on its
    front (-Z), a cap and a purple top plate named Stand with a gold star (the game floats the cape 4.4 over it and puts
    its prompt there); behind it (+Z) a tall purple banner between two gold posts, the cape's backdrop. Fancy (tiers XI
    to XX): two glowing crystals at the front corners and gold caps on the posts. Top plate at 2.8."""
    out = [B((4.4, 0.4, 4.4), (0, 0.2, 0), "wall_concrete_dark"),
           B((3.8, 0.4, 3.8), (0, 0.6, 0), "wall_concrete"),
           D((3.92, 0.12, 3.92), (0, 0.84, 0), "gate_gold"),
           B((2.6, 1.5, 2.6), (0, 1.55, 0), "wall_concrete_light"),
           D((2.72, 0.14, 2.72), (0, 2.12, 0), "gate_gold"),
           B((3.4, 0.4, 3.4), (0, 2.5, 0), "wall_concrete"),
           B((3.0, 0.1, 3.0), (0, 2.75, 0), "gate_purple", studs=False, name="Stand")]
    out += move(star(0.9, 0.26, 0.05, "gate_gold", **DECO), (0, 2.83, 0), (-90, 0, 0))
    pz = -1.31
    out += [B((2.3, 0.6, 0.08), (0, 1.5, pz - 0.05), "gate_purple", studs=False, collide=False, name="Plate",
              text={"v": "Cape", "c": "sign_text", "s": "sign_stroke", "w": 0.94, "h": 0.66}),
            D((2.44, 0.08, 0.1), (0, 1.84, pz - 0.06), "gate_gold"),
            D((2.44, 0.08, 0.1), (0, 1.16, pz - 0.06), "gate_gold")]
    bz = 2.05
    out += [B((0.3, 10.0, 0.3), (-1.6, 5.0, bz), "gate_gold", studs=False),
            B((0.3, 10.0, 0.3), (1.6, 5.0, bz), "gate_gold", studs=False),
            B((3.5, 0.26, 0.32), (0, 9.9, bz), "gate_gold", studs=False),
            D((2.9, 6.6, 0.12), (0, 6.5, bz), "banner"),
            D((0.12, 6.6, 0.18), (-1.45, 6.5, bz), "gold"),
            D((0.12, 6.6, 0.18), (1.45, 6.5, bz), "gold"),
            D((2.05, 2.05, 0.12), (0, 3.2, bz), "banner", (0, 0, 45))]
    out += move(star(0.55, 0.16, 0.06, "gate_gold", **DECO), (0, 8.9, bz - 0.12))
    if fancy:
        for sx in (-1, 1):
            out += move(crystal(0.42, 0.85, 0.4, **DECO), (sx * 1.85, 0.8, -1.85))
            out += move(crystal(0.28, 0.55, 0.28, **DECO), (sx * 2.0, 0.8, -1.25))
            out.append(B((0.55, 0.55, 0.55), (sx * 1.6, 10.3, bz), "gate_gold", shape="S", studs=False))
    return out


def hall_arch():
    """The hall's entrance: two tall piers 32 apart (centre to centre) in the lobby wall's courses, banners on their
    fronts, a beam between them and a purple sign "Hall of Capes" in gold under it. Origin on the ground in the middle;
    it faces -Z (the lobby)."""
    half = 16
    out = []
    for sx in (-1, 1):
        x = sx * half
        out.append(B((4.6, 1.4, 4.6), (x, 0.7, 0), "wall_concrete_dark"))
        for i, (ya, yb) in enumerate(splits(1.4, 15.2, 2.2)):
            w = 3.8 if i % 2 == 0 else 3.95
            out.append(B((w, yb - ya, w), (x, (ya + yb) / 2, 0), CONCRETE[i % len(CONCRETE)]))
        out += [D((4.2, 0.36, 4.2), (x, 13.9, 0), "gate_gold"),
                B((4.8, 0.8, 4.8), (x, 15.6, 0), "wall_concrete_light")]
        out += move(pyramid(1.9, 1.7, "wall_concrete", studs=False), (x, 16.0, 0))
        out.append(B((1.1, 1.1, 1.1), (x, 18.25, 0), "gate_gold", shape="S", studs=False))
        out += banner(x, 7.6, -2.06, face=-1, w=2.6, h=5.4)
    out += [B((2 * half - 3.8, 1.6, 2.4), (0, 14.4, 0), "wall_concrete_light"),
            D((2 * half - 3.8, 0.26, 2.5), (0, 13.48, 0), "gate_gold"),
            B((19.0, 3.0, 0.4), (0, 11.4, -0.95), "gate_purple", studs=False, name="Sign",
              text={"v": "Hall of Capes", "c": "sign_text", "s": "sign_stroke", "w": 0.82, "h": 0.72}),
            B((19.6, 0.3, 0.5), (0, 12.95, -1.0), "gate_gold", studs=False),
            B((19.6, 0.3, 0.5), (0, 9.85, -1.0), "gate_gold", studs=False)]
    for sx in (-1, 1):
        out += move(star(0.7, 0.2, 0.08, "gate_gold", **DECO), (sx * 10.9, 11.4, -1.25))
        out.append(D((0.12, 1.3, 0.12), (sx * 8.5, 13.6, -0.95), "gate_gold"))  # the sign's hangers
    return out


def rebirth_altar():
    """The Rebirth Altar, the hall's far end: a round dais of three steps with gold rims, four crystal clusters round it,
    a pedestal with a gold bowl (AltarCore: its prompt, and the phoenix sigil floats over it, drawn by the client), and
    behind it two tall piers with a purple sign "Rebirth Altar". Origin on the ground in the middle; it faces -Z."""
    out = []
    steps = ((7.2, "wall_concrete_dark"), (5.8, "wall_concrete"), (4.4, "wall_concrete_light"))
    for i, (r, color) in enumerate(steps):
        y = i * 0.6
        out.append(B((0.6, 2 * r, 2 * r), (0, y + 0.3, 0), color, (0, 0, 90), shape="C", studs=False))
        out.append(D((0.1, 2 * r + 0.12, 2 * r + 0.12), (0, y + 0.56, 0), "gate_gold", (0, 0, 90), shape="C"))
    out += [B((2.6, 2.8, 2.6), (0, 1.8 + 1.4, 0), "wall_concrete", (0, 45, 0)),
            D((2.75, 0.16, 2.75), (0, 3.9, 0), "gate_gold", (0, 45, 0)),
            B((0.5, 3.4, 3.4), (0, 4.85, 0), "gate_gold", (0, 0, 90), shape="C", studs=False, name="AltarCore"),
            B((0.12, 2.8, 2.8), (0, 5.12, 0), "gate_purple", (0, 0, 90), shape="C", studs=False)]
    for k in range(4):
        a = math.radians(45 + 90 * k)
        cx, cz = math.cos(a) * 5.4, math.sin(a) * 5.4
        out += move(crystal(0.9, 2.6, 1.0, light=(10, 1.2) if k == 0 else None, **DECO), (cx, 0.6, cz))
        out += move(crystal(0.55, 1.5, 0.6, **DECO), (cx + 0.9, 0.6, cz - 0.5))
        out += move(crystal(0.45, 1.1, 0.45, **DECO), (cx - 0.8, 0.6, cz + 0.6))
    bz = 8.5
    for sx in (-1, 1):
        x = sx * 6.5
        out.append(B((3.0, 1.0, 3.0), (x, 0.5, bz), "wall_concrete_dark"))
        for i, (ya, yb) in enumerate(splits(1.0, 13.0, 2.0)):
            out.append(B((2.4, yb - ya, 2.4), (x, (ya + yb) / 2, bz), CONCRETE[i % len(CONCRETE)]))
        out += [D((2.7, 0.3, 2.7), (x, 12.0, bz), "gate_gold"), B((3.0, 0.6, 3.0), (x, 13.3, bz), "wall_concrete_light")]
        out += move(crystal(0.8, 1.6, 0.8, **DECO), (x, 13.6, bz))
    out += [B((10.6, 2.6, 0.4), (0, 10.4, bz - 0.3), "gate_purple", studs=False, name="Sign",
              text={"v": "Rebirth Altar", "c": "sign_text", "s": "sign_stroke", "w": 0.84, "h": 0.7}),
            B((11.2, 0.28, 0.5), (0, 11.8, bz - 0.35), "gate_gold", studs=False),
            B((11.2, 0.28, 0.5), (0, 9.0, bz - 0.35), "gate_gold", studs=False)]
    out += banner(-6.5, 6.4, bz - 1.26, face=-1, w=2.0, h=4.2) + banner(6.5, 6.4, bz - 1.26, face=-1, w=2.0, h=4.2)
    return out


def leaderboard():
    """A leaderboard: a dark screen 12 wide and 15.6 tall (the part Screen, its front -Z, where LeaderboardService draws
    the board) inset in a frame of warm concrete and gold on a plinth, a gold star on top. Origin on the ground under
    its middle; it faces -Z."""
    out = [B((15.0, 1.2, 3.2), (0, 0.6, 0), "wall_concrete_dark"),
           B((1.5, 17.6, 1.8), (-6.85, 1.2 + 8.8, 0), "wall_concrete"),
           B((1.5, 17.6, 1.8), (6.85, 1.2 + 8.8, 0), "wall_concrete"),
           B((15.6, 1.4, 2.0), (0, 19.5, 0), "wall_concrete_light"),
           B((12.2, 1.2, 1.6), (0, 1.8, 0), "wall_concrete_light"),
           B((12.2, 15.8, 0.4), (0, 10.3, 0.45), "gear_dark", studs=False, name="Screen"),
           D((12.4, 0.2, 0.3), (0, 18.3, -0.25), "gate_gold"),
           D((12.4, 0.2, 0.3), (0, 2.42, -0.25), "gate_gold"),
           D((0.2, 15.9, 0.3), (-6.1, 10.35, -0.25), "gate_gold"),
           D((0.2, 15.9, 0.3), (6.1, 10.35, -0.25), "gate_gold")]
    out += move(star(1.2, 0.35, 0.1, "gate_gold", **DECO), (0, 21.6, 0))
    out += [D((1.0, 1.0, 1.0), (sx * 6.85, 20.7, 0), "gate_gold", shape="S") for sx in (-1, 1)]
    return out


def shop_plinth():
    """A plinth for one of the shop's floating displays: a stepped octagon of warm concrete with a gold band, a cap
    and a purple top plate named Display (the client floats the item's picture over it), and a small glowing crystal
    at its front. Top at 2.5; it faces -Z."""
    out = [B((3.6, 0.5, 3.6), (0, 0.25, 0), "wall_concrete_dark"),
           B((3.0, 0.5, 3.0), (0, 0.25, 0), "wall_concrete_dark", (0, 45, 0)),
           B((2.4, 1.5, 2.4), (0, 1.25, 0), "wall_concrete"),
           B((2.0, 1.5, 2.0), (0, 1.25, 0), "wall_concrete", (0, 45, 0)),
           D((2.55, 0.14, 2.55), (0, 1.62, 0), "gate_gold"),
           B((3.0, 0.35, 3.0), (0, 2.18, 0), "wall_concrete_light"),
           B((2.6, 0.08, 2.6), (0, 2.4, 0), "gate_purple", studs=False, name="Display")]
    out += move(crystal(0.34, 0.7, 0.32, **DECO), (0, 0.5, -1.55))
    return out


def hall_carpet(length=16):
    """A stretch of the hall's carpet runner along x, `length` long and 7 wide: purple with a gold border, lying on the
    floor (0.06 thick); it lets spells and walking through like any floor."""
    w = 7.0
    return [B((length, 0.06, w), (0, 0.03, 0), "gate_purple", studs=False),
            D((length, 0.07, 0.35), (0, 0.035, -w / 2 + 0.3), "gate_gold"),
            D((length, 0.07, 0.35), (0, 0.035, w / 2 - 0.3), "gate_gold"),
            D((length, 0.068, 0.12), (0, 0.034, -w / 2 + 0.75), "gate_gold"),
            D((length, 0.068, 0.12), (0, 0.034, w / 2 - 0.75), "gate_gold")]


def define_lobby():
    asset("market_stall", "lobby", market_stall())
    asset("wand_market_stall", "lobby", market_stall(wands=True))
    asset("stall_goods_spells", "lobby", stall_goods_spells())
    asset("stall_goods_wands", "lobby", stall_goods_wands())
    asset("spawn_sigil", "lobby", spawn_sigil())
    asset("curb", "lobby", curb(8, 1))                       # 8 long: an edge of the 8-stud grid
    asset("curb_diagonal", "lobby", curb(8 * math.sqrt(2), 2))  # 11.3 long: across one tile corner to corner
    asset("lobby_wall", "lobby", lobby_wall(16, 3))           # 16 long: pier centre to pier centre
    asset("lobby_wall_pier", "lobby", lobby_wall_pier())
    asset("lobby_wall_high", "lobby", lobby_wall(16, 5, WALL_TOP_HIGH))  # behind the dais, hiding Mission 1
    asset("lobby_wall_pier_high", "lobby", lobby_wall_pier(WALL_TOP_HIGH))
    asset("cape_podium", "lobby", cape_podium())  # the wizard capes, east of the spawn (2026-12-13)
    # the Cape Hall, the lobby's east wing (2026-12-14)
    asset("hall_stand", "lobby", hall_stand())
    asset("hall_stand_fancy", "lobby", hall_stand(fancy=True))
    asset("hall_arch", "lobby", hall_arch())
    asset("rebirth_altar", "lobby", rebirth_altar())
    asset("leaderboard", "lobby", leaderboard())
    asset("shop_plinth", "lobby", shop_plinth())
    asset("hall_carpet", "lobby", hall_carpet())


# ---------------------------------------------------------------- training ground
# After the owner's training ground reference (raw/2026-12-07-art-training-ground.webp): a round checkered lawn in a
# two-rail wooden fence with a gap at the front, and a wooden training dummy in the middle. Measured on the image in
# checker cells, then one cell = 3 studs, which makes the dummy about a player's height. Frame: origin on the ground
# under the centre of the lawn, the gap in the fence at the front (-Z).

CELL = 3.0           # checker cells, 3 x 3 studs; a cell corner is at the centre
FLOOR = 0.3          # the lawn is 0.3 thick, lying on the ground
LAWN_R = 17.3        # the lawn's radius
FENCE_R = 17.0       # the posts' centres
POST_W, POST_H = 1.2, 3.5
FENCE_STEP = 17.5    # degrees between neighbouring posts; the gap at the front is 360 - 19 * 17.5 = 27.5
RAILS = ((2.54, 0.73), (1.37, 0.63))  # (centre height, height) of the upper and lower rail, both 0.45 deep


def merge_rects(rects):
    """Merges (x0, x1, z0, z1) rectangles that share a whole edge until none do."""
    rects = list(rects)
    merged = True
    while merged:
        merged = False
        for i in range(len(rects)):
            for j in range(i + 1, len(rects)):
                a, b = rects[i], rects[j]
                if abs(a[2] - b[2]) < 1e-6 and abs(a[3] - b[3]) < 1e-6 and (abs(a[1] - b[0]) < 1e-6 or abs(b[1] - a[0]) < 1e-6):
                    rects[i] = (min(a[0], b[0]), max(a[1], b[1]), a[2], a[3])
                elif abs(a[0] - b[0]) < 1e-6 and abs(a[1] - b[1]) < 1e-6 and (abs(a[3] - b[2]) < 1e-6 or abs(b[3] - a[2]) < 1e-6):
                    rects[i] = (a[0], a[1], min(a[2], b[2]), max(a[3], b[3]))
                else:
                    continue
                del rects[j]
                merged = True
                break
            if merged:
                break
    return rects


def disc_cell(x0, x1, z0, z1, r):
    """The part of the square [x0, x1] x [z0, z1] inside the circle of radius r round the origin, with the arc
    replaced by its chord (a cell is so small next to the circle that the two are within 0.07 studs). Returns
    rectangles (x0, x1, z0, z1) and, if the chord is slanted, the right triangle (corner, end, end) next to it."""
    corners = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
    if all(math.hypot(x, z) <= r for x, z in corners):
        return [(x0, x1, z0, z1)], None
    pts = []
    for (ax, az), (bx, bz) in zip(corners, corners[1:] + corners[:1]):
        dx, dz = bx - ax, bz - az
        a, b, c = dx * dx + dz * dz, 2 * (ax * dx + az * dz), ax * ax + az * az - r * r
        disc = b * b - 4 * a * c
        if disc < 0:
            continue
        for t in ((-b - math.sqrt(disc)) / (2 * a), (-b + math.sqrt(disc)) / (2 * a)):
            p = (ax + t * dx, az + t * dz)
            if -1e-9 <= t <= 1 + 1e-9 and all(math.dist(p, q) > 1e-6 for q in pts):
                pts.append(p)
    if len(pts) < 2:
        return [], None
    (px, pz), (qx, qz) = max(((p, q) for p in pts for q in pts), key=lambda pq: math.dist(*pq))

    def inside(x, z):  # on the circle's centre side of the chord
        side = lambda u, v: (qx - px) * (v - pz) - (qz - pz) * (u - px)
        return side(x, z) * side(0, 0) > 0

    bx0, bx1, bz0, bz1 = min(px, qx), max(px, qx), min(pz, qz), max(pz, qz)
    xs, zs = sorted({x0, x1, bx0, bx1}), sorted({z0, z1, bz0, bz1})
    rects = []
    for xa, xb in zip(xs, xs[1:]):
        for za, zb in zip(zs, zs[1:]):
            if (xa, xb, za, zb) != (bx0, bx1, bz0, bz1) and inside((xa + xb) / 2, (za + zb) / 2):
                rects.append((xa, xb, za, zb))
    triangle = None
    if bx1 - bx0 > 0.04 and bz1 - bz0 > 0.04:
        corner = next(c for c in ((px, qz), (qx, pz)) if inside(*c))
        triangle = (corner, (px, pz), (qx, qz))
    return [q for q in merge_rects(rects) if q[1] - q[0] > 0.04 and q[3] - q[2] > 0.04], triangle


def training_floor():
    """The checkered lawn: 3-stud cells in two greens, cut to a circle of radius 17.3; 0.3 thick, lying on the ground.
    Cells at the edge are cut along the circle with flat wedges."""
    out = []
    n = math.ceil(LAWN_R / CELL)
    for i in range(-n, n):
        for j in range(-n, n):
            color = "tg_grass_light" if (i + j) % 2 == 0 else "tg_grass_dark"
            rects, triangle = disc_cell(i * CELL, (i + 1) * CELL, j * CELL, (j + 1) * CELL, LAWN_R)
            out += [B((xb - xa, FLOOR, zb - za), ((xa + xb) / 2, FLOOR / 2, (za + zb) / 2), color) for xa, xb, za, zb in rects]
            if triangle:
                a, b, c = ((x, FLOOR / 2, z) for x, z in triangle)
                out.append(tri(a, b, c, FLOOR, color))
    return out


def training_post():
    """Fence post 1.2 square and 3.5 tall with a small square cap on top and a board seam on its outer and inner faces.
    Origin under its centre; its front (-Z) faces out of the ring."""
    out = [B((POST_W, POST_H, POST_W), (0, POST_H / 2, 0), "tg_wood"),
           B((0.7, 0.22, 0.7), (0, POST_H + 0.11, 0), "tg_wood")]
    out += [D((0.06, POST_H - 0.3, 0.02), (-0.18 * s, POST_H / 2, s * (POST_W / 2 + 0.01)), "tg_wood_deep") for s in (-1, 1)]
    return out


def fence_chord():
    return 2 * FENCE_R * math.sin(math.radians(FENCE_STEP / 2))


def training_rails():
    """The two rails between neighbouring posts (5.2 apart on the ring), along local X, centred on the origin; their
    ends go 0.15 into the posts."""
    length = fence_chord() - POST_W + 0.3
    return [B((length, h, 0.45), (0, y, 0), "tg_wood") for y, h in RAILS]


def octagon_prism(w, h, y, color):
    """A prism h tall standing at height y whose cross-section is a regular octagon w across the flats: a middle
    band, two end bands and four flat wedges for the cut corners."""
    c = w * (2 - math.sqrt(2)) / 2    # the cut on each corner
    m = w / 2 - c                     # half the length of a side
    yc = y + h / 2
    out = [B((w, h, 2 * m), (0, yc, 0), color), B((2 * m, h, c), (0, yc, -(m + c / 2)), color), B((2 * m, h, c), (0, yc, m + c / 2), color)]
    for sx in (-1, 1):
        for sz in (-1, 1):
            out.append(tri((sx * m, yc, sz * m), (sx * w / 2, yc, sz * m), (sx * m, yc, sz * w / 2), h, color))
    return out


def training_dummy():
    """The training dummy, 5.3 tall: a round base 2.6 across, a square post, a body block with a cream four-point star
    on its front, arms 4 across, a short round neck and an octagonal head with a board seam. Origin under its centre;
    it faces -Z."""
    out = [B((0.42, 2.6, 2.6), (0, 0.21, 0), "tg_base", (0, 0, 90), shape="C"),
           B((0.85, 1.55, 0.85), (0, 0.42 + 0.775, 0), "tg_wood_dark"),
           D((0.05, 1.3, 0.02), (0.12, 0.42 + 0.775, -0.435), "tg_wood_deep"),
           B((1.55, 1.95, 1.2), (0, 1.97 + 0.975, 0), "tg_wood"),         # body, 1.97 to 3.92
           B((4.0, 0.75, 0.75), (0, 3.92 - 0.15 - 0.375, 0), "tg_wood"),  # arms, through the body, 0.15 under its top
           B((0.25, 0.75, 0.75), (0, 3.92 + 0.125, 0), "tg_wood_deep", (0, 0, 90), shape="C")]  # neck
    out += octagon_prism(1.04, 1.17, 4.17, "tg_wood")                     # head, 4.17 to 5.34
    out.append(D((0.05, 1.0, 0.02), (0.08, 4.17 + 0.585, -0.53), "tg_wood_deep"))
    out += move(star(0.5, 0.15, 0.06, "tg_star", ry=0.64, **DECO), (0, 2.9, -0.63))
    return out


def training_flower():
    """A daisy about 1.1 tall: a stem with two leaves and a head of five round white petals round a yellow middle,
    tilted 35 degrees towards its front (-Z). Recolour the petals ({white = "tg_lilac", flower_yellow = "tg_peach"})
    for the lilac one. Decoration only."""
    out = [D((0.12, 0.85, 0.12), (0, 0.425, 0), "tg_stem")]
    out += [D((0.42, 0.07, 0.2), (s * 0.2, 0.28, 0), "tg_leaf", (0, 0, s * 32)) for s in (-1, 1)]
    head = [D((0.12, 0.28, 0.28), (0, 0.06, 0), "flower_yellow", (0, 0, 90), shape="C")]
    for k in range(5):
        a = math.radians(90 + 72 * k)
        head.append(D((0.08, 0.38, 0.38), (math.cos(a) * 0.23, 0, math.sin(a) * 0.23), "white", (0, 0, 90), shape="C"))
    return out + move(head, (0, 0.9, 0), (-35, 0, 0))


def training_tuft():
    """A grass tuft about 1.4 tall: a fan of three pointed blades facing the front and two more across it."""
    out = []
    for yaw, rz, length, width, color in ((0, 0, 1.4, 0.46, "tg_tuft"), (0, 34, 1.1, 0.42, "tg_tuft"), (0, -34, 1.05, 0.42, "tg_tuft"),
                                          (90, 22, 0.95, 0.38, "tg_tuft_dark"), (90, -26, 0.9, 0.38, "tg_tuft_dark")):
        out += move(blade(length, width, color), (0, 0, 0.05 if yaw else 0), rot(0, yaw, 0) @ rot(0, 0, rz))
    return [dict(q, nc=True, nq=True) for q in out]  # walk-through, like all grass


def ring_point(deg, r):
    """The point r from the centre at `deg` degrees round the ring: 0 is the front (-Z), 90 is +X."""
    a = math.radians(deg)
    return (r * math.sin(a), 0, -r * math.cos(a))


# flowers and tufts as on the reference: (asset, x, z, yaw, recolour)
TRAINING_DRESSING = (
    ("training_flower", 12.7, 9.6, -8, None), ("training_flower", 11.4, 10.6, 6, {"white": "tg_lilac", "flower_yellow": "tg_peach"}),
    ("training_tuft", 9.0, 13.0, 10, None), ("training_tuft", -9.8, 12.5, -12, None), ("training_tuft", 12.8, -7.8, 15, None),
    ("training_flower", -11.3, -8.7, -10, None), ("training_tuft", -10.2, -10.1, 5, None),
)


def training_ring():
    """The training ground without its dummy: the lawn, 20 posts with 19 rail spans and the dressing."""
    out = use("training_floor")
    angles = sorted(s * ((360 - 19 * FENCE_STEP) / 2 + FENCE_STEP * j) for s in (-1, 1) for j in range(10))
    for deg in angles:
        out += use("training_post", ring_point(deg, FENCE_R), -deg)
    spans = [(a, b) for a, b in zip(angles, angles[1:]) if b - a < FENCE_STEP + 1e-6] + [(angles[-1], angles[0] + 360)]
    for a, b in spans:
        mid = (a + b) / 2
        out += use("training_rails", ring_point(mid, FENCE_R * math.cos(math.radians(FENCE_STEP / 2))), -mid)
    for name, x, z, yaw, colors in TRAINING_DRESSING:
        out += use(name, (x, FLOOR, z), yaw, colors=colors)
    return out


# The square yard (the owner, 2026-12-11): the lobby's training ground since then, beside the spawn ground. The same
# checkered lawn, posts and rails as the round one, on a square 15 cells (45 studs) a side, a post every 5.55 studs of
# its fence, and a gap two spans wide in the middle of its front (-Z) side. Built at full size: build_map does not
# scale it.
SQ_CELLS = 15                   # cells a side
SQ_HALF = SQ_CELLS * CELL / 2   # 22.5: half the lawn's side
SQ_FENCE = SQ_HALF - 0.3        # the posts' centres, just inside the lawn's edge
SQ_SPANS = 8                    # rail spans a side
SQ_STEP = 2 * SQ_FENCE / SQ_SPANS


def checker_floor(cells_x, cells_z):
    """A checkered lawn cells_x by cells_z cells: 3-stud cells in two greens, 0.3 thick, lying on the ground. With odd
    counts the centre is a cell's centre, so the dummy stands on one cell."""
    out = []
    half_x, half_z = cells_x * CELL / 2, cells_z * CELL / 2
    for i in range(cells_x):
        for j in range(cells_z):
            color = "tg_grass_light" if (i + j) % 2 == 0 else "tg_grass_dark"
            x, z = -half_x + (i + 0.5) * CELL, -half_z + (j + 0.5) * CELL
            out.append(B((CELL, FLOOR, CELL), (x, FLOOR / 2, z), color))
    return out


def training_floor_square():
    """The square checkered lawn: 15 x 15 cells."""
    return checker_floor(SQ_CELLS, SQ_CELLS)


def yard_rails(step):
    """The two rails between neighbouring posts `step` apart on a straight fence, along local X, centred on the
    origin; their ends go 0.15 into the posts."""
    length = step - POST_W + 0.3
    return [B((length, h, 0.45), (0, y, 0), "tg_wood") for y, h in RAILS]


def training_rails_square():
    """The two rails between neighbouring posts of the square yard."""
    return yard_rails(SQ_STEP)


def yard_fence(fence_x, fence_z, spans_x, spans_z, rails_x, rails_z):
    """Posts and rails round a rectangle with its posts' centres at x = +-fence_x and z = +-fence_z: spans_x spans
    (rail asset rails_x) along the front (-Z) and back, spans_z (rails_z) along the sides, and a gap of two spans in
    the middle of the front side (spans_x is even)."""
    out = []
    sides = (((1, 0), (0, -1), 0), ((0, 1), (1, 0), 90), ((-1, 0), (0, 1), 180), ((0, -1), (-1, 0), 270))  # (along, out, yaw)
    for (ax, az), (ox, oz), yaw in sides:
        along, off = (fence_x, fence_z) if yaw in (0, 180) else (fence_z, fence_x)
        spans, rails = (spans_x, rails_x) if yaw in (0, 180) else (spans_z, rails_z)
        step = 2 * along / spans
        for k in range(spans + 1):
            t = -along + k * step
            front_gap = yaw == 0 and abs(t) < step - 1e-6
            if not front_gap and k < spans:  # each side owns its first corner post, the next side the last
                out += use("training_post", (ax * t + ox * off, 0, az * t + oz * off), -yaw)
            if k < spans and not (yaw == 0 and abs(t + step / 2) < step):
                m = t + step / 2
                out += use(rails, (ax * m + ox * off, 0, az * m + oz * off), -yaw)
    return out


def training_square():
    """The square training ground without its dummy: the lawn, the posts round it with their rails, a gap of two spans
    in the middle of the front (-Z) side, and the dressing."""
    out = use("training_floor_square")
    out += yard_fence(SQ_FENCE, SQ_FENCE, SQ_SPANS, SQ_SPANS, "training_rails_square", "training_rails_square")
    for name, x, z, yaw, colors in TRAINING_DRESSING:
        out += use(name, (x * 1.2, FLOOR, z * 1.2), yaw, colors=colors)
    return out


# The long yard (the owner, 2026-12-12): the lobby's four training grounds since then. The square yard made longer
# along the side with its gap: 23 cells (69 studs) along the front, 15 cells (45) deep as before. The short sides keep
# the square's 8 spans of 5.55; the long sides have 12 spans of 5.7, the gap the middle two of the front. The dressing
# stands where it does on the square yard, spread 23/15 times wider along the front.
LONG_CELLS = 23                       # cells along the front (x); 15 deep (z), as the square
LONG_HALF = LONG_CELLS * CELL / 2     # 34.5: half the lawn's length
LONG_FENCE = LONG_HALF - 0.3          # the front and back posts' ends, just inside the lawn's edge
LONG_SPANS = 12                       # rail spans along the front and the back
LONG_STEP = 2 * LONG_FENCE / LONG_SPANS


def training_long():
    """The long training ground without its dummy: the lawn, the posts round it with their rails, a gap of two spans
    in the middle of the long front (-Z) side, and the dressing."""
    out = use("training_floor_long")
    out += yard_fence(LONG_FENCE, SQ_FENCE, LONG_SPANS, SQ_SPANS, "training_rails_long", "training_rails_square")
    for name, x, z, yaw, colors in TRAINING_DRESSING:
        out += use(name, (x * 1.2 * LONG_CELLS / SQ_CELLS, FLOOR, z * 1.2), yaw, colors=colors)
    return out


def define_training():
    asset("training_floor", "training", training_floor())
    asset("training_post", "training", training_post())
    asset("training_rails", "training", training_rails())
    asset("training_dummy", "training", training_dummy())
    asset("training_flower", "training", training_flower())
    asset("training_tuft", "training", training_tuft())
    asset("training_ring", "training", training_ring())
    asset("training_floor_square", "training", training_floor_square())
    asset("training_rails_square", "training", training_rails_square())
    asset("training_square", "training", training_square())
    asset("training_floor_long", "training", checker_floor(LONG_CELLS, SQ_CELLS))
    asset("training_rails_long", "training", yard_rails(LONG_STEP))
    asset("training_long", "training", training_long())
    asset("training_ground", "training", use("training_ring") + use("training_dummy", (0, FLOOR, 0)))


def player_figure():
    """Preview only: a 5.5-stud blocky player, so every sheet shows scale."""
    return [B((0.9, 2.3, 0.9), (-0.5, 1.15, 0), "metal", studs=False), B((0.9, 2.3, 0.9), (0.5, 1.15, 0), "metal", studs=False),
            B((2, 2, 1), (0, 3.3, 0), "banner", studs=False), B((0.8, 2, 0.8), (-1.45, 3.3, 0), "white", studs=False),
            B((0.8, 2, 0.8), (1.45, 3.3, 0), "white", studs=False), B((1.2, 1.2, 1.2), (0, 4.9, 0), "white", studs=False)]


define_tiles()
define_trees()
define_fences()
define_props()
define_structures()
define_gate()
define_lobby()
define_training()
for _category, _title, _yaw in CATEGORIES:
    asset("player_for_scale_" + _category, _category, player_figure(), preview_only=True)


# ---------------------------------------------------------------- Roblox export

def fmt(v, nd=3):
    v = round(float(v), nd)
    return 0 if v == 0 else (int(v) if v == int(v) else v)


def bounds(parts):
    lo, hi = Vector((1e9, 1e9, 1e9)), Vector((-1e9, -1e9, -1e9))
    for q in parts:
        for sx in (-0.5, 0.5):
            for sy in (-0.5, 0.5):
                for sz in (-0.5, 0.5):
                    c = q["R"] @ Vector((q["s"].x * sx, q["s"].y * sy, q["s"].z * sz)) + q["p"]
                    lo = Vector(map(min, lo, c))
                    hi = Vector(map(max, hi, c))
    return lo, hi


def export_part(q):
    d = {"s": [fmt(v) for v in q["s"]], "p": [fmt(v) for v in q["p"]]}
    if any(abs(q["R"][i][j] - (1 if i == j else 0)) > 1e-6 for i in range(3) for j in range(3)):
        d["r"] = [fmt(q["R"][i][j], 5) for i in range(3) for j in range(3)]  # row-major, as CFrame.new takes it
    d["c"] = q["c"]
    for key in ("st", "g", "nc", "nq"):
        if q[key]:
            d[key] = 1
    if q["sh"] != "B":
        d["sh"] = q["sh"]
    if q["a"]:
        d["a"] = fmt(q["a"])
    if q["l"]:
        d["l"] = list(q["l"])
    if q["n"]:
        d["n"] = q["n"]
    if q["t"]:
        d["t"] = q["t"]
    if q.get("m"):
        d["m"] = q["m"]
    return json.dumps(d, separators=(",", ":"))


MAX_SOURCE = 200000  # Studio refuses to set a script's Source of this many characters or more


def export_luau(folder):
    """Writes the Roblox data as a ModuleScript folder: init.luau holds the palette and merges the assets from one
    child module per category, because the whole kit no longer fits in one script (MAX_SOURCE)."""
    names = [n for n in ASSETS if not ASSETS[n]["preview_only"]]
    os.makedirs(folder, exist_ok=True)
    written = {}
    for category, _title, _yaw in CATEGORIES:
        mine = [n for n in names if ASSETS[n]["category"] == category]
        if not mine:
            continue
        # one module per category, or more (category_2.luau, ...) when its assets would not fit in one script
        chunks, size = [[]], 0
        for name in mine:
            a = ASSETS[name]
            lo, hi = bounds(a["parts"])
            entry = ('"%s":{"category":"%s","size":%s,"parts":[\n' % (name, category, json.dumps([fmt(v, 2) for v in hi - lo]))
                     + ",\n".join(export_part(q) for q in a["parts"]) + "\n]}")
            if chunks[-1] and size + len(entry) > MAX_SOURCE - 2000:
                chunks.append([])
                size = 0
            chunks[-1].append(entry)
            size += len(entry) + 2
        for k, entries in enumerate(chunks):
            body = "{\n" + ",\n".join(entries) + "\n}"
            json.loads(body)  # fails loudly if the generated JSON is broken
            what = "%s assets (%d)" % (category, len(mine)) if len(chunks) == 1 else \
                "%s assets (%d of %d, part %d of %d)" % (category, len(entries), len(mine), k + 1, len(chunks))
            written[category + (".luau" if k == 0 else "_%d.luau" % (k + 1))] = (
                "-- GENERATED by assets/kit/kit.py. Do not edit: change the asset there and re-run it.\n"
                "-- The box kit's %s; KitData (init.luau) merges every category.\n" % what
                + 'return game:GetService("HttpService"):JSONDecode([==[\n' + body + "\n]==])\n")
    palette = json.dumps({"version": 1, "palette": {k: list(v) for k, v in PALETTE.items() if k not in ("label", "sheet")}},
                         separators=(",", ":"))
    written["init.luau"] = "\n".join([
        "-- GENERATED by assets/kit/kit.py. Do not edit: change the asset there and re-run it.",
        "-- The box kit's data: the palette here, the assets (%d) in one child module per category. Split because Studio" % len(names),
        "-- refuses a script source of %d characters or more." % MAX_SOURCE,
        "-- Each part: s = size, p = position, r = rotation matrix (row-major), c = palette colour,",
        "-- st = studs on top, g = glow (Neon), nc = no collision, nq = ignored by raycasts,",
        "-- sh = shape (B block, C cylinder, S ball, W wedge, K corner wedge), a = transparency,",
        "-- l = PointLight {range, brightness}, n = part name, t = text on the front face {v text, c colour, s outline, w, h},",
        "-- m = a material other than SmoothPlastic (Glass).",
        'local data = game:GetService("HttpService"):JSONDecode([==[' + palette + "]==])",
        "data.assets = {}",
        "for _, module in script:GetChildren() do",
        '\tif module:IsA("ModuleScript") then',
        "\t\tfor name, asset in require(module) do",
        "\t\t\tdata.assets[name] = asset",
        "\t\tend",
        "\tend",
        "end",
        "return data",
        ""])
    for file, text in written.items():
        assert len(text) < MAX_SOURCE, "%s is %d characters: Studio cannot load it; split it further" % (file, len(text))
        with open(os.path.join(folder, file), "w", encoding="utf-8", newline="\n") as f:  # LF, as Studio holds it, on Windows too
            f.write(text)
    for file in os.listdir(folder):  # categories that no longer have assets
        if file.endswith(".luau") and file not in written:
            os.remove(os.path.join(folder, file))
    if os.path.exists(folder + ".luau"):  # the single-file KitData.luau written before 2026-12-07
        os.remove(folder + ".luau")
    return len(names), sum(len(ASSETS[n]["parts"]) for n in names)


# ---------------------------------------------------------------- Blender scene and previews

TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox (x, y, z) -> Blender (x, -z, y)


def srgb_to_linear(c):
    c = c / 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


MATERIALS = {}
GLOW = {"swirl_light": 1.4, "swirl": 1.35, "swirl_mid": 1.3, "swirl_outer": 1.25, "portal_violet": 1.2, "trim_glow": 1.15,
        "lantern_glow": 1.8}


def material(color, glow=False, alpha=0.0, flat=False):
    """flat: unlit, exactly the palette colour (labels drawn in front of a camera)."""
    key = (color, glow, alpha, flat)
    if key in MATERIALS:
        return MATERIALS[key]
    mat = bpy.data.materials.new("%s%s" % (color, "_glow" if glow else ""))
    if hasattr(mat, "use_nodes") and not mat.use_nodes:
        mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    rgb = [srgb_to_linear(v) for v in PALETTE[color]] + [1]
    bsdf.inputs["Base Color"].default_value = rgb
    bsdf.inputs["Roughness"].default_value = 0.45
    if glow or flat:
        bsdf.inputs["Emission Color"].default_value = rgb
        bsdf.inputs["Emission Strength"].default_value = GLOW.get(color, 1.1) if glow else 1.0
    if flat:
        bsdf.inputs["Base Color"].default_value = (0, 0, 0, 1)
        bsdf.inputs["Specular IOR Level"].default_value = 0
    if alpha:
        bsdf.inputs["Alpha"].default_value = 1 - alpha
    MATERIALS[key] = mat
    return mat


def finish(mesh):
    """Turns every face outward (the wedge meshes are written without caring about winding)."""
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    return mesh


def box_mesh(name, s):
    x, y, z = s.x / 2, s.y / 2, s.z / 2
    verts = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z), (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    return mesh


def wedge_mesh(name, s):
    """Roblox wedge: full bottom and back (+Z) faces; the slope runs from the bottom front edge to the top back edge."""
    x, y, z = s.x / 2, s.y / 2, s.z / 2
    verts = [(-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z), (-x, y, z), (x, y, z)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], [(0, 1, 2, 3), (3, 2, 5, 4), (0, 4, 5, 1), (0, 3, 4), (1, 5, 2)])
    return finish(mesh)


def corner_wedge_mesh(name, s):
    """Roblox corner wedge: a square base and an apex above its +X -Z corner."""
    x, y, z = s.x / 2, s.y / 2, s.z / 2
    verts = [(-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z), (x, y, -z)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], [(0, 1, 2, 3), (0, 4, 1), (1, 4, 2), (0, 3, 4), (3, 2, 4)])
    return finish(mesh)


def cylinder_mesh(name, s, axis="X", n=24):
    """Cylinder in Roblox-local coordinates: along X like a Roblox Cylinder part, or along Y for studs."""
    verts, faces = [], []
    for i in range(n):
        a = 2 * math.pi * i / n
        if axis == "X":
            r = (s.y / 2, s.z / 2)
            verts += [(-s.x / 2, math.cos(a) * r[0], math.sin(a) * r[1]), (s.x / 2, math.cos(a) * r[0], math.sin(a) * r[1])]
        else:
            r = (s.x / 2, s.z / 2)
            verts += [(math.cos(a) * r[0], -s.y / 2, math.sin(a) * r[1]), (math.cos(a) * r[0], s.y / 2, math.sin(a) * r[1])]
    for i in range(n):
        j = (i + 1) % n
        faces.append((2 * i, 2 * j, 2 * j + 1, 2 * i + 1))
    faces.append(tuple(2 * i for i in range(n))[::-1])
    faces.append(tuple(2 * i + 1 for i in range(n)))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    return mesh


def ball_mesh(name, s, n=16):
    mesh = bpy.data.meshes.new(name)
    verts, faces = [], []
    for i in range(n + 1):
        t = math.pi * i / n
        for j in range(n):
            p = 2 * math.pi * j / n
            verts.append((math.sin(t) * math.cos(p) * s.x / 2, math.cos(t) * s.y / 2, math.sin(t) * math.sin(p) * s.z / 2))
    for i in range(n):
        for j in range(n):
            a, b = i * n + j, i * n + (j + 1) % n
            faces.append((a, b, b + n, a + n))
    mesh.from_pydata(verts, [], faces)
    return mesh


STUD_MESH = None


def stud_mesh():
    global STUD_MESH
    if STUD_MESH is None:
        STUD_MESH = cylinder_mesh("stud", Vector((0.6, 0.2, 0.6)), "Y", 16)
        STUD_MESH.materials.append(material("white"))  # replaced per object via material slot link below
    return STUD_MESH


def build_object(q, collection, base):
    """Creates one part. `base` is the Roblox-space placement of its asset in the sheet."""
    s = q["s"]
    mesh = {"B": box_mesh, "C": cylinder_mesh, "S": ball_mesh, "W": wedge_mesh, "K": corner_wedge_mesh}[q["sh"]]("part", s)
    mesh.materials.append(material(q["c"], q["g"], 0.55 if q.get("m") == "Glass" else q["a"]))  # Roblox glass shows more through
    obj = bpy.data.objects.new(q["n"] or q["c"], mesh)
    local = Matrix.Translation(q["p"]) @ q["R"].to_4x4()
    obj.matrix_world = TO_BLENDER @ base @ local
    if q["sh"] in "BWK" and min(s) > 0.3:
        bevel = obj.modifiers.new("bevel", "BEVEL")
        bevel.width = min(0.07, min(s) * 0.15)
        bevel.segments = 2
    collection.objects.link(obj)
    if q.get("t"):
        part_text(q, collection, TO_BLENDER @ base @ local)
    if q["st"]:
        nx, nz = int(s.x + 1e-3), int(s.z + 1e-3)
        if nx * nz <= 400:
            mat = material(q["c"])
            for i in range(nx):
                for k in range(nz):
                    stud = bpy.data.objects.new("stud", stud_mesh())
                    stud.material_slots[0].link = "OBJECT"
                    stud.material_slots[0].material = mat
                    stud.parent = obj
                    stud.matrix_parent_inverse = Matrix.Identity(4)
                    stud.matrix_basis = Matrix.Translation(((i - (nx - 1) / 2), s.y / 2 + 0.1, (k - (nz - 1) / 2)))
                    collection.objects.link(stud)


FONT_FILES = ["C:/Windows/Fonts/georgiab.ttf", "/System/Library/Fonts/Supplemental/Georgia Bold.ttf",
              "/Library/Fonts/Georgia Bold.ttf"]  # a bold serif, close to Merriweather Bold used in Roblox
FONTS = {}


def sign_font():
    if "sign" not in FONTS:
        path = next((p for p in FONT_FILES if os.path.exists(p)), None)
        FONTS["sign"] = bpy.data.fonts.load(path) if path else None
    return FONTS["sign"]


def part_text(q, collection, world):
    """Preview of a part's SurfaceGui label: the text centred on its front (-Z) face, fitted into w x h of the face,
    with a dark outline behind it."""
    t, s = q["t"], q["s"]
    w, h = t["w"] * s.x, t["h"] * s.y
    size = min(h / 1.0, w / (0.56 * len(t["v"])))  # rough fit: about 0.56 em per character in a bold serif
    # text lies in its local XY plane facing +Z; turned 180 degrees about Y it faces the part's -Z face and reads
    # left to right for someone standing in front
    for color, offset, dz in ((t["s"], size * 0.07, 0.015), (t["c"], 0.0, 0.03)):
        curve = bpy.data.curves.new("text", "FONT")
        curve.body = t["v"]
        curve.align_x, curve.align_y = "CENTER", "CENTER"
        curve.size = size
        curve.offset = offset
        curve.extrude = 0.01
        if sign_font():
            curve.font = sign_font()
        curve.materials.append(material(color))
        obj = bpy.data.objects.new("text " + t["v"], curve)
        obj.matrix_world = world @ Matrix.Translation((0, 0, -s.z / 2 - dz)) @ rot(0, 180, 0).to_4x4()
        collection.objects.link(obj)


def label(text, collection, x, z, size, ground=0.0):
    curve = bpy.data.curves.new("label", "FONT")
    curve.body = text
    curve.align_x = "CENTER"
    curve.align_y = "TOP"
    curve.size = size
    obj = bpy.data.objects.new("label " + text, curve)
    obj.data.materials.append(material("label"))
    obj.location = (x, -z, ground + 0.03)
    half = len(text) * size * 0.3
    obj["frame"] = [(x - half, -z, ground), (x + half, -z - size * 1.3, ground)]  # text bounds are not known before drawing
    collection.objects.link(obj)


def layout(names, yaw, text):
    """Places assets left to right in rows (Roblox X), rows going back (Roblox -Z). Returns {name: (x, z)} and extents."""
    boxes = {}
    for n in names:
        lo, hi = bounds(use(n, yaw=yaw))
        boxes[n] = (lo, hi)
    names = sorted(names, key=lambda n: (0 if n.startswith("player_for_scale") else 2 if ASSETS[n]["preview_only"] else 1, boxes[n][1].y))
    total = sum((hi.x - lo.x + 4) * (hi.z - lo.z + 6) for lo, hi in boxes.values())
    row_width = max(max(hi.x - lo.x for lo, hi in boxes.values()) + 4, math.sqrt(total * 1.9))
    def slot(n):  # wide enough for the asset and its label
        lo, hi = boxes[n]
        return max(hi.x - lo.x + 4, len(n) * text * 0.62 + 2)

    rows, row, width = [], [], 0
    for n in names:
        w = slot(n)
        if row and width + w > row_width:
            rows.append(row)
            row, width = [], 0
        row.append(n)
        width += w
    rows.append(row)
    placed, z = {}, 0.0
    for row in rows:
        depth = max(boxes[n][1].z - boxes[n][0].z for n in row)
        widths = [slot(n) for n in row]
        x = -sum(widths) / 2
        for n, w in zip(row, widths):
            lo, hi = boxes[n]
            placed[n] = (x + w / 2 - (lo.x + hi.x) / 2, z - hi.z, (lo, hi))
            x += w
        z -= depth + 8 + 0.8 * max(boxes[n][1].y for n in row)
    return placed


def set_engine(scene):
    for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", "CYCLES"):
        try:
            scene.render.engine = engine
            return engine
        except TypeError:
            continue
    return scene.render.engine


def build_sheet(category, title, yaw):
    scene = bpy.data.scenes.new(category)
    set_engine(scene)
    scene.render.resolution_x, scene.render.resolution_y = 1920, 1080
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 88
    scene.view_settings.view_transform = "Standard"
    try:
        scene.eevee.taa_render_samples = 48
    except AttributeError:
        pass
    world = bpy.data.worlds.new(category)
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = [srgb_to_linear(v) for v in PALETTE["sheet"]] + [1]
    bg.inputs["Strength"].default_value = 0.55
    scene.world = world

    root = bpy.data.collections.new(category)
    scene.collection.children.link(root)
    names = [n for n in ASSETS if ASSETS[n]["category"] == category]
    tile_sheet = category == "tiles"
    yaw = yaw if tile_sheet else 180 + yaw
    text = 1.1 if tile_sheet else 1.3
    placed = layout(names, yaw, text)
    lo_all, hi_all = Vector((1e9, 0, 1e9)), Vector((-1e9, 0, -1e9))
    for n in names:
        x, z, (lo, hi) = placed[n]
        col = bpy.data.collections.new(n)
        root.children.link(col)
        base = Matrix.Translation((x, 0, z)) @ rot(0, yaw, 0).to_4x4()
        for q in ASSETS[n]["parts"]:
            build_object(q, col, base)
        cx = x + (lo.x + hi.x) / 2
        name = "player, 5.5 studs" if n.startswith("player_for_scale") else n + ("  (example)" if ASSETS[n]["preview_only"] else "")
        label(name, col, cx, z + hi.z + 1.0, text, -DEPTH if tile_sheet else 0)
        lo_all = Vector((min(lo_all.x, x + lo.x), 0, min(lo_all.z, z + lo.z)))
        hi_all = Vector((max(hi_all.x, x + hi.x), 0, max(hi_all.z, z + hi.z + 3)))
    label(title, root, (lo_all.x + hi_all.x) / 2, hi_all.z + 3, text * 2.2, -DEPTH if tile_sheet else 0)

    ground_z = -DEPTH if tile_sheet else 0
    size = max(hi_all.x - lo_all.x, hi_all.z - lo_all.z) * 3 + 200
    plane = bpy.data.meshes.new("sheet")
    plane.from_pydata([(-size, -size, 0), (size, -size, 0), (size, size, 0), (-size, size, 0)], [], [(0, 1, 2, 3)])
    plane.materials.append(material("sheet"))
    ground = bpy.data.objects.new("sheet", plane)
    ground.location = ((lo_all.x + hi_all.x) / 2, -(lo_all.z + hi_all.z) / 2, ground_z - 0.01)
    root.objects.link(ground)

    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 2.4
    sun.data.angle = math.radians(12)
    sun.rotation_euler = (math.radians(42), 0, math.radians(-32))
    root.objects.link(sun)

    cam_data = bpy.data.cameras.new("camera")
    cam_data.type = "ORTHO"
    cam = bpy.data.objects.new("camera", cam_data)
    pitch = math.radians(35)
    cam.rotation_euler = (math.pi / 2 - pitch, 0, 0)
    root.objects.link(cam)
    scene.camera = cam
    # frame every object: project bounding corners onto the camera's right/up axes
    view = cam.rotation_euler.to_matrix()
    right, up, fwd = view.col[0], view.col[1], -view.col[2]
    pts = []
    for obj in root.all_objects:
        if "frame" in obj:
            pts += [Vector(c) for c in obj["frame"]]
        elif obj.type == "MESH" and obj is not ground and obj.parent is None:
            for corner in obj.bound_box:
                pts.append(obj.matrix_world @ Vector(corner))
    xs, ys = [p.dot(right) for p in pts], [p.dot(up) for p in pts]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    cam_data.ortho_scale = max(max(xs) - min(xs), (max(ys) - min(ys)) * 16 / 9) * 1.06
    centre = sum(pts, Vector()) / len(pts)
    depth = centre.dot(fwd)
    cam.location = right * cx + up * cy + fwd * (depth - 300)
    cam_data.clip_end = 2000
    return scene


# ---------------------------------------------------------------- the mission gate sheet

def gate_scene(name):
    """A scene for gate renders: transparent film (composited onto the sheet later), sky light, a sun from the
    front left (the viewer's left is +X) and a ground plane for shadows."""
    scene = bpy.data.scenes.new(name)
    set_engine(scene)
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    try:
        scene.eevee.taa_render_samples = 64
    except AttributeError:
        pass
    world = bpy.data.worlds.new(name)
    if hasattr(world, "use_nodes") and not world.use_nodes:
        world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = [srgb_to_linear(v) for v in (236, 228, 240)] + [1]
    bg.inputs["Strength"].default_value = 0.5
    scene.world = world
    root = bpy.data.collections.new(name)
    scene.collection.children.link(root)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.3
    sun.data.angle = math.radians(10)
    sun.rotation_euler = (math.radians(-42), 0, math.radians(-34))
    root.objects.link(sun)
    plane = bpy.data.meshes.new("ground")
    plane.from_pydata([(-5000, -5000, 0), (5000, -5000, 0), (5000, 5000, 0), (-5000, 5000, 0)], [], [(0, 1, 2, 3)])
    matte = material("sheet").copy()
    bsdf = matte.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 1.0
    bsdf.inputs["Specular IOR Level"].default_value = 0.0
    plane.materials.append(matte)
    ground = bpy.data.objects.new("ground", plane)
    ground.location = (0, 0, -0.01)
    root.objects.link(ground)
    return scene, root


def place(name, root, pos=(0, 0, 0)):
    col = bpy.data.collections.new(name)
    root.children.link(col)
    for q in ASSETS[name]["parts"]:
        build_object(q, col, Matrix.Translation(pos))
    return col


def view_camera(root, eye, target, up=(0, 1, 0), lens=None):
    """Camera at eye looking at target, both in Roblox coordinates; ortho unless a lens (mm) is given."""
    data = bpy.data.cameras.new("camera")
    data.type = "PERSP" if lens else "ORTHO"
    if lens:
        data.lens = lens
    data.clip_start, data.clip_end = 0.5, 3000
    cam = bpy.data.objects.new("camera", data)
    e = TO_BLENDER @ Vector(eye)
    back = (e - TO_BLENDER @ Vector(target)).normalized()
    right = (TO_BLENDER.to_3x3() @ Vector(up)).cross(back).normalized()
    upv = back.cross(right)
    cam.matrix_world = Matrix.Translation(e) @ Matrix((right, upv, back)).transposed().to_4x4()
    root.objects.link(cam)
    return cam


def corners(collections):
    pts = []
    for col in collections:
        for obj in col.all_objects:
            if obj.type == "MESH" and obj.parent is None:
                pts += [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    return pts


def frame(cam, pts, size, band=0.12, margin=1.08):
    """Fits the points into the frame above a caption band at the bottom. Returns the frame in the camera's own
    plane, where captions go: (centre x, centre y, width, height), in scene units for an ortho camera and at unit
    distance for a perspective one."""
    w, h = size
    aspect = w / h
    M = cam.matrix_world.to_3x3()
    right, up, back = M.col[0], M.col[1], M.col[2]
    data = cam.data
    centre = sum(pts, Vector()) / len(pts)
    if data.type == "ORTHO":
        xs, ys = [p.dot(right) for p in pts], [p.dot(up) for p in pts]
        fh = max((max(ys) - min(ys)) * margin / (1 - band), (max(xs) - min(xs)) * margin / aspect)
        data.ortho_scale = max(fh * aspect, fh)
        cy = (max(ys) + min(ys)) / 2 - band * fh / 2
        cam.location = right * (max(xs) + min(xs)) / 2 + up * cy + back * (centre.dot(back) + 600)
        return 0.0, 0.0, fh * aspect, fh
    # perspective: keep the view direction, back away until everything fits, then centre with the lens shift
    half = (data.sensor_width / 2) / data.lens  # tangent of half the frame's larger side
    tw, th = (half, half / aspect) if aspect >= 1 else (half * aspect, half)
    dist = 10.0
    for _ in range(80):
        cam.location = centre + back * dist
        px, py = [], []
        for p in pts:
            v = p - cam.location
            z = -v.dot(back)
            px.append(v.dot(right) / z)
            py.append(v.dot(up) / z)
        if (max(px) - min(px)) * margin <= 2 * tw and (max(py) - min(py)) * margin <= 2 * th * (1 - band):
            break
        dist *= 1.06
    data.shift_x = (max(px) + min(px)) / 2 / (2 * half)
    data.shift_y = ((max(py) + min(py)) / 2 - band * th) / (2 * half)
    return data.shift_x * 2 * half, data.shift_y * 2 * half, 2 * tw, 2 * th


def camera_label(cam, text, x, y, height):
    """Caption fixed in front of the camera at (x, y) of its frame (units as returned by frame), `height` tall."""
    curve = bpy.data.curves.new("label", "FONT")
    curve.body = text
    curve.align_x, curve.align_y = "CENTER", "CENTER"
    if sign_font():
        curve.font = sign_font()
    dist = 1.0 if cam.data.type == "PERSP" else 5.0
    curve.size = height * (dist if cam.data.type == "PERSP" else 1)
    curve.materials.append(material("label", flat=True))
    obj = bpy.data.objects.new("label " + text, curve)
    obj.parent = cam
    k = dist if cam.data.type == "PERSP" else 1.0
    obj.location = (x * k, y * k, -dist)
    for col in cam.users_collection:
        col.objects.link(obj)
    return obj


def render_view(scene, cam, size, path, labels, hidden=()):
    """hidden: collections and object names left out of this render."""
    gone = set()
    for h in hidden:
        gone |= {o.name for o in h.all_objects} if isinstance(h, bpy.types.Collection) else {h}
    for obj in scene.objects:
        if obj.name.startswith("label"):
            obj.hide_render = obj not in labels
        elif obj.type in ("MESH", "FONT"):
            obj.hide_render = obj.name in gone
    scene.camera = cam
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True, scene=scene.name)


GROUND_TEXT = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0))).transposed()  # lying face up, read from the front (-Z)


def build_gate_sheet():
    """The mission gate's review sheet, laid out like the owner's asset sheet: hero, front, side and top views of
    the assembled gate, then every piece in a row. Returns the two scenes and a function that renders the sheet."""
    gate_s, gate_root = gate_scene("gate")
    cols = [place("mission_gate", gate_root)]
    players = [place("player_for_scale_gate", gate_root, (-4.0, 0, -12.0))]
    target = (0, 13, -1.5)
    views = {  # name: camera, slot (left, top), size, caption
        "hero": (view_camera(gate_root, (40, 40, -88), target, lens=70), (0, 0), (1320, 1160), "Hero view (three-quarter)"),
        "front": (view_camera(gate_root, (0, 22, -200), target), (1320, 0), (600, 600), "Front view"),
        "side": (view_camera(gate_root, (-200, 16, -1.5), target), (1920, 0), (480, 600), "Side view"),
        "top": (view_camera(gate_root, (0, 200, -1.5), (0, 0, -1.5), up=(0, 0, 1)), (1320, 600), (1080, 560), "Top view"),
    }
    labels = {}
    for key, (cam, _slot, size, caption) in views.items():
        hero = key == "hero"
        cx, cy, fw, fh = frame(cam, corners(cols + (players if key in ("hero", "front") else [])), size, band=0.17 if hero else 0.12)
        labels[key] = [camera_label(cam, caption, cx, cy - fh * (0.395 if hero else 0.44), fh * 0.045)]
        if hero:
            labels[key].append(camera_label(cam, "Mission gate: footprint 32 x 16, 29.9 tall; landing 6.5 up; opening 12 x 14.5",
                                            cx, cy - fh * 0.455, fh * 0.026))

    pieces_s, pieces_root = gate_scene("gate_pieces")
    order = ["gate_stairs", "gate_stringer", "gate_pillar", "gate_sign_arch", "gate_banner", "gate_portal", "gate_crystals",
             "gate_platform", "player_for_scale_gate"]
    pcam, plabels = pieces_row(pieces_root, order, 1.9, 3.5, (22, 60, -120), 4)

    def render(path):
        tmp = tempfile.mkdtemp(prefix="gate_sheet_")
        shots = []
        for key, (cam, slot, size, _caption) in views.items():
            file = os.path.join(tmp, key + ".png")
            hidden = (players if key in ("side", "top") else []) + (["ground"] if key in ("front", "side", "top") else [])
            render_view(gate_s, cam, size, file, labels[key], hidden)
            shots.append((file, slot, size))
        file = os.path.join(tmp, "pieces.png")
        render_view(pieces_s, pcam, (2400, 600), file, plabels)
        shots.append((file, (0, 1160), (2400, 600)))
        compose(shots, (2400, 1760), path, bg=ground_colour(shots[0][0]))

    return [gate_s, pieces_s], render


def pieces_row(root, order, size, gap, eye, look_y, shape=(2400, 600), offset=1.0):
    """Places the named assets in a row, left to right as seen from the front (which is along -X), each with its
    name on the ground in front of it (`size` tall), and frames them with a camera `eye` away from the row's middle.
    Returns the camera and the labels."""
    cursor, cols, extents = 0.0, [], []
    for name in order:
        lo, hi = bounds(ASSETS[name]["parts"])
        body = "player, 5.5 studs" if name.startswith("player") else name
        text_w = 0.56 * size * len(body)  # Georgia Bold runs about 0.56 em a character
        slot = max(hi.x - lo.x, text_w)
        x = cursor - slot / 2 - (lo.x + hi.x) / 2
        cols.append(place(name, root, (x, max(0.0, -lo.y), 0)))
        curve = bpy.data.curves.new("label", "FONT")
        curve.body = body
        curve.align_x, curve.align_y = "CENTER", "TOP"
        curve.size = size
        if sign_font():
            curve.font = sign_font()
        curve.materials.append(material("label", flat=True))
        obj = bpy.data.objects.new("label " + name, curve)
        obj.matrix_world = TO_BLENDER @ Matrix.Translation((x + (lo.x + hi.x) / 2, 0.02, lo.z - offset)) @ GROUND_TEXT.to_4x4()
        root.objects.link(obj)
        extents += [obj.matrix_world @ Vector((u * text_w / 2, v * size * 1.1, 0)) for u in (-1, 1) for v in (0, -1)]
        cursor -= slot + gap
    cam = view_camera(root, (cursor / 2 + eye[0], eye[1], eye[2]), (cursor / 2, look_y, 0))
    frame(cam, corners(cols) + extents, shape, band=0.0, margin=1.04)
    return cam, [o for o in root.all_objects if o.name.startswith("label")]


def build_training_sheet():
    """The training ground's review sheet, laid out like the gate's: a hero view from the front as on the owner's
    image, top and front views, then every piece in a row."""
    scene, root = gate_scene("training")
    ground = next(o.name for o in root.objects if o.name.startswith("ground"))  # "ground.002": the gate's scenes came first
    cols = [place("training_ground", root)]
    players = [place("player_for_scale_training", root, (3.2, FLOOR, -6.0))]
    views = {  # name: camera, slot (left, top), size, caption
        "hero": (view_camera(root, (0, 57, -76), (0, 1.5, 0), lens=55), (0, 0), (1500, 1160), "Hero view (as on the reference)"),
        "top": (view_camera(root, (0, 200, 0), (0, 0, 0), up=(0, 0, 1)), (1500, 0), (900, 780), "Top view"),
        "front": (view_camera(root, (0, 3, -200), (0, 3, 0)), (1500, 780), (900, 380), "Front view"),
    }
    labels = {}
    for key, (cam, _slot, size, caption) in views.items():
        hero = key == "hero"
        cx, cy, fw, fh = frame(cam, corners(cols + (players if key != "top" else [])), size, band=0.15 if hero else 0.14)
        labels[key] = [camera_label(cam, caption, cx, cy - fh * (0.405 if hero else 0.43), fh * (0.04 if hero else 36 / size[1]))]
        if hero:
            labels[key].append(camera_label(cam, "Training ground: lawn 34.6 across in 3-stud cells; fence 3.7 tall, 20 posts, "
                                            "gap 6.9 wide at the front; dummy 5.3 tall", cx, cy - fh * 0.46, fh * 0.024))
    pieces_s, pieces_root = gate_scene("training_pieces")
    order = ["training_post", "training_rails", "training_dummy", "training_flower", "training_tuft", "player_for_scale_training"]
    pcam, plabels = pieces_row(pieces_root, order, 0.62, 1.6, (6, 14, -30), 2, offset=0.45)

    def render(path):
        tmp = tempfile.mkdtemp(prefix="training_sheet_")
        shots = []
        for key, (cam, slot, size, _caption) in views.items():
            file = os.path.join(tmp, key + ".png")
            hidden = (players if key == "top" else []) + ([ground] if key in ("front", "top") else [])
            render_view(scene, cam, size, file, labels[key], hidden)
            shots.append((file, slot, size))
        file = os.path.join(tmp, "pieces.png")
        render_view(pieces_s, pcam, (2400, 600), file, plabels)
        shots.append((file, (0, 1160), (2400, 600)))
        compose(shots, (2400, 1760), path, bg=ground_colour(shots[0][0]))

    return [scene, pieces_s], render


def ground_colour(file):
    """The lit ground's colour, read from the bottom-left corner of a render, so every slot shares one background."""
    img = bpy.data.images.load(file)
    c = [v * 255 for v in img.pixels[0:3]]
    bpy.data.images.remove(img)
    return c


def compose(shots, size, path, bg=(236, 230, 240)):
    """Pastes renders (straight alpha) onto one sheet; slots are (left, top) in pixels."""
    import numpy as np
    W, H = size
    canvas = np.empty((H, W, 4), np.float32)
    canvas[:] = [c / 255 for c in bg] + [1]
    for file, (left, top), (w, h) in shots:
        img = bpy.data.images.load(file)
        px = np.empty(w * h * 4, np.float32)
        img.pixels.foreach_get(px)
        px = px.reshape(h, w, 4)
        y0 = H - top - h  # Blender images start at the bottom row
        region = canvas[y0:y0 + h, left:left + w]
        a = px[:, :, 3:4]
        region[:, :, :3] = px[:, :, :3] * a + region[:, :, :3] * (1 - a)
        bpy.data.images.remove(img)
    out = bpy.data.images.new("gate_sheet", W, H, alpha=False)
    out.pixels.foreach_set(canvas.ravel())
    out.filepath_raw = path
    out.file_format = "JPEG"
    out.save()
    bpy.data.images.remove(out)


def build_box_kit():
    count, parts = export_luau(os.path.join(ROOT, "src", "ServerStorage", "Spellsmith", "Kit", "KitData"))
    print("KitData: %d assets, %d parts" % (count, parts))
    for name in ("mission_gate", "training_floor", "training_dummy", "training_ring", "training_ground", "training_long"):
        lo, hi = bounds(ASSETS[name]["parts"])
        print("%s: %d parts, %.1f x %.1f x %.1f (x %.1f..%.1f, y %.1f..%.1f, z %.1f..%.1f)" % (
            name, len(ASSETS[name]["parts"]), *(hi - lo), lo.x, hi.x, lo.y, hi.y, lo.z, hi.z))
    first = bpy.context.scene
    scenes = [build_sheet(*c) for c in CATEGORIES if c[0] not in ("gate", "training")]
    gate_scenes, render_gate = build_gate_sheet()
    training_scenes, render_training = build_training_sheet()
    bpy.context.window.scene = scenes[0] if bpy.context.window else None
    bpy.data.scenes.remove(first)
    blend = os.path.join(HERE, "spellsmith_kit.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
    print("saved", blend)
    if RENDER:
        os.makedirs(os.path.join(HERE, "previews"), exist_ok=True)
        for scene in scenes:
            if ONLY and scene.name not in ONLY:
                continue
            scene.render.filepath = os.path.join(HERE, "previews", scene.name + ".jpg")
            bpy.ops.render.render(write_still=True, scene=scene.name)
            print("rendered", scene.render.filepath, "with", scene.render.engine)
        if not ONLY or "gate" in ONLY:
            path = os.path.join(HERE, "previews", "gate.jpg")
            render_gate(path)
            print("rendered", path)
        if not ONLY or "training" in ONLY:
            path = os.path.join(HERE, "previews", "training.jpg")
            render_training(path)
            print("rendered", path)


def main():
    if not ONLY or ONLY - {"wands", "staffs", "enemies"}:
        build_box_kit()
    if not ONLY or "wands" in ONLY:
        sys.path.insert(0, os.path.join(HERE, "wands"))
        from wand_library import build_wands
        build_wands(HERE, RENDER)
    if not ONLY or "staffs" in ONLY:
        sys.path.insert(0, os.path.join(HERE, "wands"))
        sys.path.insert(0, os.path.join(HERE, "staffs"))
        from wizard_staffs import build_staffs
        build_staffs(HERE, RENDER)
    if not ONLY or "enemies" in ONLY:
        sys.path.insert(0, os.path.join(HERE, "wands"))
        sys.path.insert(0, os.path.join(HERE, "enemies"))
        from enemy_library import build_enemies
        build_enemies(HERE, RENDER)


main()
