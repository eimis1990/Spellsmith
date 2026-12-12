"""Grey copies of the wand crystal facets and the grip leather, for tinting per tier in Studio.

    python assets/kit/wands/neutral_textures.py

Reads the violet facet maps and the orchid leather that the wands kit target writes to assets/kit/wands/build/ (run
`kit.py -- --only wands` first) and writes Neutral-facet-1..6.png and Neutral-leather.png beside them. Each pixel keeps
its brightness (the largest of its channels, so the facets keep their light-to-dark gradients) and loses its hue; the
set is then stretched so its brightest pixel is white. studio/build_wands.luau gives wands II-V these images through
their SurfaceAppearances and tints them with SurfaceAppearance.Color (multiplied), so one upload serves every colour.
Wand I keeps its rose facets. The uploaded ids are in studio/build_wands.luau (wiki/entities/wand-upgrades.md).
"""
from pathlib import Path

import numpy as np
from PIL import Image

BUILD = Path(__file__).resolve().parent / "build"


def value(path):
    rgb = np.asarray(Image.open(path).convert("RGB"), dtype=np.float32)
    return rgb.max(axis=2)


def save(gray, path):
    Image.fromarray(np.uint8(np.clip(gray, 0, 255).round())).convert("RGB").save(path)
    print("wrote", path.relative_to(BUILD.parent.parent.parent.parent))


facets = [value(BUILD / f"Violet-facet-{i}.png") for i in range(1, 7)]
top = max(f.max() for f in facets)
for i, f in enumerate(facets, 1):
    # a slight lift keeps the darkest facet from turning black under a dark tint
    save(24 + f / top * (255 - 24), BUILD / f"Neutral-facet-{i}.png")

# The leather is one flat colour with a fine grain: centre it on a light grey so a tint reads as that colour, light
# (sky blue, pale orange) or dark (forest green, charcoal), with the grain kept.
leather = value(BUILD / "Orchid-leather.png")
save(222 + (leather - leather.mean()) * 1.35, BUILD / "Neutral-leather.png")
