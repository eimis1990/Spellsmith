---
type: concept
tags: [map, effects, workflow]
aliases: [Art style, Stud style, Palette, Colours, Look]
updated: 2026-12-07
reviewed: true
---
# Art style

Spellsmith uses Roblox stud style: blocky, toy-like pieces with round studs on their top faces, bright saturated colours, and a lilac-purple and gold accent set. The look comes from the owner's four art references ([[art-references-2026-12-07]]).

## Current design

**How studs are made**

- Every non-glowing part is `Plastic` with `TopSurface = Studs`. Roblox draws one stud per stud of surface, on Plastic only (tested: SmoothPlastic and Slate show no studs).
- Glowing parts (crystals, lanterns, runes, portals) are `Neon` and have no studs.
- Small decoration (grass blades, flowers, mushroom spots, cracks, vines, banners) has no studs, no collision, and is ignored by raycasts, so it never blocks spells or aim.
- No meshes or uploaded images: every asset is plain Parts.

**Scale and grid**

| Rule | Value |
|---|---|
| Unit | 1 stud |
| Ground tile | 8 x 8 studs, 2 deep, top at y = 0 |
| Tile grid | Tile centres at 8k + 4 on both axes, so every map shares one grid |
| Transition cells | 2 x 2 studs inside a tile, so stepped edges line up with the studs |
| Ground height | Flat at y = 0 everywhere players and enemies walk (spell hit tests are 2D) |

**Palette** (sampled from the references; source of truth is `PALETTE` in `assets/kit/kit.py`)

| Group | Colours (RGB) |
|---|---|
| Ground | grass 132,199,52 · grass_light 176,224,60 · grass_dark 92,156,34 · dirt 204,140,92 · stone 200,182,206 · snow 232,242,252 |
| Wood | wood 196,138,80 · wood_dark 146,96,56 · wood_light 224,170,112 · trunk 160,104,58 |
| Foliage | leaf 138,204,44 · leaf_light 186,226,40 · leaf_dark 100,168,28 · pine 84,152,56 · blossom 250,112,202 · moss 122,188,40 |
| Stone | rock 166,160,182 · cliff 150,132,176 · cliff_dark 116,100,146 · metal 110,108,124 |
| Accents | banner 126,58,172 · gold 244,190,52 · lantern_glow 255,206,96 · crystal 146,70,238 · ice 120,196,255 · portal 160,76,244 |
| Other | mushroom_red 226,62,58 · white 246,242,236 · flower_yellow 255,214,60 |

**Lighting** (set by `studio/build_map.luau`): early afternoon (clock 14), bright sun, light blue haze, clouds, mild bloom, depth of field off.

## Decisions

- **2026-12-07 — Stud style from the owner's references.** Blocky pieces, top studs, the references' colours. *Why:* the owner asked for stud style matching the four images.
- **2026-12-07 — Studs come from Roblox's Studs surface on Plastic parts.** *Why:* they cost nothing to render, need no textures or uploads, and look identical everywhere. *Instead of:* modelled studs on uploaded meshes, which would add geometry and an upload pipeline. *Trade-off:* parts in Roblox have sharp edges; the Blender previews show bevels.
- **2026-12-07 — Assets are Parts, not uploaded meshes.** *Why:* no Open Cloud uploads or moderation, the repo stays plain text, and the map can be rebuilt from the repo alone. *Instead of:* exporting Blender meshes and uploading them as Roblox assets. Revisit if part counts become a performance problem.
- **2026-12-07 — 8-stud tiles on a shared grid with 2-stud transition cells.** *Why:* big enough to keep part counts low, and stepped grass/road edges line up with studs like the reference tile kit.
- **2026-12-07 — Crystals and portals use a deeper purple than first sampled.** Neon brightens colours, and the first value rendered pink in Studio.
- **2026-12-07 — Brighter daylight than the POC arena.** *Why:* the references are sunny and saturated; the POC used a purple haze.

## Related

[[asset-kit]] · [[art-references-2026-12-07]] · [[level-structure]] · [[mission-1-forest-path]]
