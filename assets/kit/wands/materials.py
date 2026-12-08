"""Portable wand finishes. The two tileable sRGB maps are packed into the blend and GLBs."""
from pathlib import Path
import struct
import zlib

import bpy
import numpy as np


def linear(hexcolor):
    values = [int(hexcolor[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in values)


def png(path, rgb):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))

    height, width, _ = rgb.shape
    rows = b"".join(b"\0" + row.tobytes() for row in np.uint8(rgb.clip(0, 255)))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))


def noise(u, v, nx, ny, seed):
    """Smooth, periodic value noise, including across both UV seams."""
    field = np.random.default_rng(seed).uniform(-1, 1, (ny, nx))
    x, y = u * nx, v * ny
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    a, b = x - ix, y - iy
    a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    def row(j):
        return (1 - a) * field[j % ny, ix % nx] + a * field[j % ny, (ix + 1) % nx]
    return (1 - b) * row(iy) + b * row(iy + 1)


def make_maps(directory):
    v, u = np.mgrid[0:512, 0:512] / 512
    warp = u + .034 * noise(u, v, 4, 3, 83) + .008 * noise(u, v, 11, 6, 74)
    # Elongated knots turn the grain around the cut instead of running in parallel stripes.
    for cx, cy in ((.81, .21), (.23, .71)):
        dx = (u - cx + .5) % 1 - .5
        dy = (v - cy + .5) % 1 - .5
        warp += .046 * np.exp(-((dx/.105)**2 + (dy/.14)**2)) * np.sin(dx*18 + dy*20)
    long_grain = noise(warp, v, 37, 3, 44)
    pores = np.maximum(0, noise(warp, v, 104, 13, 16)) ** 3
    rings = (.5 + .5 * np.cos(2 * np.pi * (warp * 9 + .32 * noise(u, v, 7, 3, 55)))) ** 7
    value = 14 * long_grain + 13 * noise(warp, v, 12, 3, 9) - 25 * pores - 21 * rings
    rgb = np.array([126, 72, 49]) + value[:, :, None] * [1.12, .87, .60]
    wood = directory / "Walnut.png"
    png(wood, rgb)

    hide = noise(u, v, 143, 125, 12) + .50 * noise(u, v, 224, 240, 14)
    wrinkles = 1 - np.abs(noise(u, v, 68, 43, 76))
    pigment = 9 * hide - 13 * wrinkles ** 7 + 4 * noise(u, v, 13, 7, 18)
    rgb = np.array([125, 49, 146]) + pigment[:, :, None] * [.85, .7, .97]
    leather = directory / "Orchid-leather.png"
    png(leather, rgb)
    return wood, leather


def finish(name, color, rough=.42, metal=0, glow=None, strength=0, image=None, bump=0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*linear(color), 1)
    mat.use_nodes = True
    tree = mat.node_tree
    bs = tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = mat.diffuse_color
    bs.inputs["Metallic"].default_value = metal
    bs.inputs["Roughness"].default_value = rough
    if glow:
        bs.inputs["Emission Color"].default_value = (*linear(glow), 1)
        bs.inputs["Emission Strength"].default_value = strength
    if image:
        tex = tree.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(image), check_existing=True)
        if not tex.image.packed_file:
            tex.image.pack()
        tex.location = (-600, 280)
        tree.links.new(tex.outputs["Color"], bs.inputs["Base Color"])
    if image and bump:
        relief = tree.nodes.new("ShaderNodeBump")
        relief.location = (-230, -30)
        relief.inputs["Strength"].default_value = .18
        relief.inputs["Distance"].default_value = bump
        tree.links.new(tex.outputs["Color"], relief.inputs["Height"])
        tree.links.new(relief.outputs["Normal"], bs.inputs["Normal"])
    return mat


def library(directory: Path):
    wood, leather = make_maps(directory)
    return {
        "wood": finish("01 • Hand-hewn walnut", "87482F", .46, image=wood, bump=.0016),
        "leather": finish("02 • Orchid leather / pebbled grain", "783093", .49, image=leather, bump=.0008),
        "welt": finish("03 • Aubergine leather edges", "4B235E", .54),
        "gold": finish("04 • Polished honey gold", "F1B95A", .28, .76),
        "goldhi": finish("05 • Gold / bright bevel", "FFE191", .23, .79),
        "antique": finish("06 • Antiqued gold recess", "97521D", .34, .68),
        "fabric": finish("07 • Royal violet pennant", "6F268D", .5),
        "fold": finish("08 • Plum / reverse and folds", "501963", .54),
        "inlay": finish("09 • Cloisonné violet enamel", "572274", .22, .42),
        "rune": finish("10 • Lilac enamel glyphs", "FFC8FF", .23, .2, "DA80FF", .68),
        "trail": finish("11 • Lilac orbit light", "E9ACFF", .27, .05, "E699FF", 2.8),
    }


def crystal_cut(directory, tier, strength, pale=False):
    """Polished facets with a violet body, a lighter cut edge and a bright pavilion."""
    colors = ("901DD4", "6911A4", "B837ED", "460D79", "DB6BFA", "7C13D2")
    v, u = np.mgrid[0:192, 0:80]
    v, u = v / 191, u / 79
    result = []
    for i, color in enumerate(colors):
        path = directory / f"{'Rose' if pale else 'Violet'}-facet-{i+1}.png"
        pigment = np.array([int(color[k:k+2],16) for k in (0,2,4)], dtype=float)
        if pale:
            pigment = pigment * .48 + [117, 41, 126]
        # PNG rows count from the top. The darker waist divides the crown and pavilion.
        h = 1 - v
        cloud = np.exp(-((h - (.24 + .09*u)) / .22)**2)
        shoulder = np.exp(-((h - .66) / .16)**2)
        edge = np.exp(-((u - .014) / .026)**2) + .5*np.exp(-((u - .984) / .024)**2)
        value = (.72 + .28*u + .24*cloud - .18*shoulder)[...,None]
        rgb = pigment*value + cloud[...,None]*[47, 5, 25] + edge[...,None]*[50, 37, 31]
        png(path, rgb)
        mat = finish(f"Amethyst {tier} / {i + 1:02d}", color, .20, .34,
                     color, strength, image=path)
        tree = mat.node_tree
        bs = tree.nodes.get("Principled BSDF")
        tex = next(n for n in tree.nodes if n.type == "TEX_IMAGE")
        tex.extension = "EXTEND"
        tree.links.new(tex.outputs["Color"], bs.inputs["Emission Color"])
        bs.inputs["Specular IOR Level"].default_value = .25
        halo = tree.nodes.new("ShaderNodeOutputAOV")
        halo.aov_name = "Crystal light"
        # A separate photographic bloom pass preserves the colour of the hard facets.
        halo.inputs["Color"].default_value = tuple(c * strength * 2.8 for c in (.64,.042,.97)) + (1,)
        coverage = tree.nodes.new("ShaderNodeOutputAOV")
        coverage.aov_name = "Crystal coverage"
        coverage.inputs["Value"].default_value = 1
        result.append(mat)
    return result
