---
type: entity
tags: [spells, effects, workflow]
aliases: [First five wands, Wand upgrades, Wand models]
updated: 2026-12-08
reviewed: true
---
# First five wand upgrades

Five modular Blender assemblies follow the owner's [[art-reference-wand-upgrades-2026-12-08|wand sheet]]. A forked twig grows into a gold crescent crown. Walnut grain, a spiralling purple leather grip and gold fittings carry through the five designs. The existing hand-held wand in the Roblox place is documented in [[spell-system]].

## Current design

| Wand | Main diamond height in model units | Mount and idle motion | Distinguishing pieces |
|---|---:|---|---|
| I | 0.165 | A tiny, bright, fixed diamond set into the wood | Crooked twig with a pruned shoot, short wrap and a brass pin |
| II | 0.4325 | A larger, less emissive amethyst seated in gold | Full-length wrap, gold pommel, ferrule and lozenge on the socket |
| III | 0.510 | A softly glowing diamond floats between two open gold horns and turns once in 6 seconds | Jeweled pommel and narrow gold shaft band |
| IV | 0.750 | A larger glowing focus turns once in 6 seconds. Two smaller stones, opposite each other, orbit once in the same interval and turn about their own axes | Swept horns, two trailing arcs and gold-edged violet pennants |
| V | 0.750 | The same-sized focus keeps turning. A four-point star above it rises 0.09 units and returns every 3 seconds, keeping its orientation | Enamelled crescent horns, swept crossguard, split luminous halo, long pennants and gold star setting |

Dimensions and timings come from `assets/kit/wands/wand_library.py` and `geometry.py`. One Blender unit is one design stud. The playback range is frames 1–144 at 24 fps. Each animated GLB includes the closing pose at frame 145. The main stone has independent geometry and a pivot through its centre. Wand IV's satellites share an inclined orbit pivot. Wand V's star has a separate vertical track and carries its own luminous inlay.

**Working with the pieces.** Open `assets/kit/spellsmith_wands.blend`. Each wand has a collection named `W01` through `W05` followed by its wand number. Move its **Grip pivot** to move the assembly. Select the shaft, spiral binding, goldwork, pennants or crystals individually to edit them. Press Play to watch the loop. Each `assets/kit/wands/build/Wand-01.glb` through `Wand-05.glb` contains one assembled wand with its grip at the origin and its images embedded.

**Rebuild.** Run the [[asset-kit]] Blender command with `-- --only wands`. It generates the local Blender file, five GLBs, texture maps and `assets/kit/previews/wands.jpg`. The generator and review sheet travel through Git. The Blender file and exports are local build products. The models have been checked in Blender. In-hand scale, materials and animation playback in Roblox are unverified.

## Decisions

- **2026-12-08 — Keep the construction editable.** Each shaft, wrap, fitting and animated ornament is a named part under a common grip pivot. *Why:* the owner wants the pieces to assemble into a complete wand and the moving pieces to act independently. *Instead of:* one joined mesh per tier.
- **2026-12-08 — Change the motion at each upper tier.** The third wand suspends one focus, the fourth adds two orbiting stones, and the fifth exchanges the satellites for a hovering star. *Why:* the silhouette and movement distinguish the upgrades even when the last two focus stones have the same size. *Instead of:* enlarging the fifth stone or rotating its star.

## Related

[[art-reference-wand-upgrades-2026-12-08]] · [[spell-system]] · [[asset-kit]] · [[art-style]]
