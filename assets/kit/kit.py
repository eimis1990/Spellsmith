"""Spellsmith stud-style asset kit, version 1.

Run from the repo root with headless Blender:

    /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python assets/kit/kit.py
    add  -- --no-render   to skip the preview renders (fast; still writes the .blend and the Roblox data)

Every asset is a list of boxes in Roblox units and axes: 1 unit = 1 stud, Y is up, -Z is forward, and the
origin is the ground point under the asset (for tiles: the centre of the top face). The script writes:

    assets/kit/spellsmith_kit.blend                 every asset in its own collection, one scene per category
    assets/kit/previews/<category>.jpg              labelled review sheets
    src/ServerStorage/Spellsmith/Kit/KitData.luau   the same boxes for Roblox, built by Kit.build

This file is the source of truth. Hand edits made in the .blend are not read back: change the asset here,
re-run, then load KitData into Studio (see AGENTS.md). Studs: Roblox draws one stud per stud on the top face
of Plastic parts; the renders model them as small cylinders.
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RENDER = "--no-render" not in ARGS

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
    "label": (70, 44, 104), "sheet": (226, 222, 236),
}

CATEGORIES = [  # category id, sheet title, yaw applied to each asset in the sheet (shows a side face)
    ("tiles", "Ground tiles  (8 x 8 studs, top at y = 0)", 0),
    ("trees", "Modular trees  (trunks, branches, leaf blocks, composed trees)", -25),
    ("fences", "Modular wooden border  (posts every 8 studs)", -20),
    ("props", "Props", -25),
    ("structures", "Structures", -20),
]

ASSETS = {}  # name -> {"category", "parts", "preview_only"}


# ---------------------------------------------------------------- authoring helpers

def rot(rx=0, ry=0, rz=0):
    return (Matrix.Rotation(math.radians(rx), 3, "X") @ Matrix.Rotation(math.radians(ry), 3, "Y")
            @ Matrix.Rotation(math.radians(rz), 3, "Z"))


FOLIAGE = {"leaf", "leaf_light", "leaf_dark", "pine", "pine_dark", "blossom", "blossom_light", "blossom_dark"}


def B(size, pos=(0, 0, 0), color="stone", r=(0, 0, 0), studs=True, shape="B", glow=False, light=None,
      collide=True, query=True, alpha=0.0, name=None):
    """One box (or shape="C" cylinder along local X, "S" ball). light = (range, brightness) adds a PointLight.
    Foliage never collides and is ignored by raycasts: players walk through leaves, and canopies never catch
    spells, aim or the camera."""
    if color in FOLIAGE:
        collide, query = False, False
    return {"s": Vector(size), "p": Vector(pos), "R": rot(*r), "c": color,
            "st": studs and shape == "B" and not glow, "sh": shape, "g": glow, "l": light,
            "nc": not collide, "nq": not query, "a": alpha, "n": name}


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
    asset("crystal_cluster", "props", [B((3, 1, 3), (0, 0.5, 0), "rock"), B((2, 0.8, 1.6), (0.7, 0.4, 1.3), "rock_dark"),
                                       D((1.0, 4.2, 1.0), (0, 3, 0), "crystal", (0, 45, 0), glow=True, alpha=0.1),
                                       D((0.8, 3, 0.8), (-0.9, 2.2, 0.3), "crystal", (10, 20, 22), glow=True, alpha=0.1),
                                       D((0.7, 2.6, 0.7), (0.8, 2, -0.5), "crystal", (-15, 10, -20), glow=True, alpha=0.1),
                                       D((0.6, 1.8, 0.6), (0.3, 1.6, 0.9), "crystal", (25, 0, -8), glow=True, alpha=0.1)])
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
    return json.dumps(d, separators=(",", ":"))


def export_luau(path):
    lines = ["{", '"version":1,', '"palette":' + json.dumps({k: list(v) for k, v in PALETTE.items() if k not in ("label", "sheet")},
                                                            separators=(",", ":")) + ",", '"assets":{']
    names = [n for n in ASSETS if not ASSETS[n]["preview_only"]]
    for i, name in enumerate(names):
        a = ASSETS[name]
        lo, hi = bounds(a["parts"])
        lines.append('"%s":{"category":"%s","size":%s,"parts":[' % (name, a["category"], json.dumps([fmt(v, 2) for v in hi - lo])))
        lines.append(",\n".join(export_part(q) for q in a["parts"]))
        lines.append("]}" + ("," if i < len(names) - 1 else ""))
    lines.append("}}")
    body = "\n".join(lines)
    json.loads(body)  # fails loudly if the generated JSON is broken
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write("-- GENERATED by assets/kit/kit.py. Do not edit: change the asset there and re-run it.\n")
        f.write("-- %d assets. Each part: s = size, p = position, r = rotation matrix (row-major), c = palette colour,\n" % len(names))
        f.write("-- st = studs on top, g = glow (Neon), nc = no collision, nq = ignored by raycasts, sh = shape, a = transparency,\n")
        f.write("-- l = PointLight {range, brightness}, n = part name.\n")
        f.write('return game:GetService("HttpService"):JSONDecode([==[\n' + body + "\n]==])\n")
    return len(names), sum(len(ASSETS[n]["parts"]) for n in names)


# ---------------------------------------------------------------- Blender scene and previews

TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox (x, y, z) -> Blender (x, -z, y)


def srgb_to_linear(c):
    c = c / 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


MATERIALS = {}


def material(color, glow=False, alpha=0.0):
    key = (color, glow, alpha)
    if key in MATERIALS:
        return MATERIALS[key]
    mat = bpy.data.materials.new("%s%s" % (color, "_glow" if glow else ""))
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    rgb = [srgb_to_linear(v) for v in PALETTE[color]] + [1]
    bsdf.inputs["Base Color"].default_value = rgb
    bsdf.inputs["Roughness"].default_value = 0.45
    if glow:
        bsdf.inputs["Emission Color"].default_value = rgb
        bsdf.inputs["Emission Strength"].default_value = 1.1
    if alpha:
        bsdf.inputs["Alpha"].default_value = 1 - alpha
    MATERIALS[key] = mat
    return mat


def box_mesh(name, s):
    x, y, z = s.x / 2, s.y / 2, s.z / 2
    verts = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z), (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    return mesh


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
    mesh = {"B": box_mesh, "C": cylinder_mesh, "S": ball_mesh}[q["sh"]]("part", s)
    mesh.materials.append(material(q["c"], q["g"], q["a"]))
    obj = bpy.data.objects.new(q["n"] or q["c"], mesh)
    local = Matrix.Translation(q["p"]) @ q["R"].to_4x4()
    obj.matrix_world = TO_BLENDER @ base @ local
    if q["sh"] == "B" and min(s) > 0.3:
        bevel = obj.modifiers.new("bevel", "BEVEL")
        bevel.width = min(0.07, min(s) * 0.15)
        bevel.segments = 2
    collection.objects.link(obj)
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


def main():
    count, parts = export_luau(os.path.join(ROOT, "src", "ServerStorage", "Spellsmith", "Kit", "KitData.luau"))
    print("KitData: %d assets, %d parts" % (count, parts))
    first = bpy.context.scene
    scenes = [build_sheet(*c) for c in CATEGORIES]
    bpy.context.window.scene = scenes[0] if bpy.context.window else None
    bpy.data.scenes.remove(first)
    blend = os.path.join(HERE, "spellsmith_kit.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
    print("saved", blend)
    if RENDER:
        os.makedirs(os.path.join(HERE, "previews"), exist_ok=True)
        for scene in scenes:
            scene.render.filepath = os.path.join(HERE, "previews", scene.name + ".jpg")
            bpy.ops.render.render(write_still=True, scene=scene.name)
            print("rendered", scene.render.filepath, "with", scene.render.engine)


main()
