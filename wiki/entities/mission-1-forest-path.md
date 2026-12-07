---
type: entity
tags: [map, enemies]
aliases: [Mission 1, Forest Path, First mission, First level]
updated: 2026-12-07
reviewed: true
---
# Mission 1: Forest Path

The first mission: a straight, wide road through a forest, from the [[lobby]] gate to a sealed end gate, with four encounters of rising difficulty.

## Current design

Source: `studio/build_map.luau`. Coordinates are (x, z) in studs; the mission runs towards -Z.

**Shape**

| Measure | Value |
|---|---|
| Play area | x from -50 to 50, z from -39 (lobby gate) to -512 |
| Length | about 470 studs (about 30 seconds of walking) |
| Road | 32 studs wide (x -16 to 16) with stepped grass edges out to x = ±24 |
| Bounds | Invisible walls at x = ±50, beside the lobby gate and at z = -512, hidden behind bushes |

**Sections**

| Section | Where | Ground and dressing | Enemies (home) |
|---|---|---|---|
| Woodland approach | z -44 to about -150 | Stone road, lantern posts, mushrooms, crates | 5 [[green-slime]]: (-10, -66), (10, -70), (0, -84), (-16, -100), (14, -104) |
| Frost glade | around (0, -204), snow radius 42 | Stone road with snow edges, snow margins, ice-blue crystals, pines | 3 [[frost-slime]]: (-12, -196), (12, -202), (0, -216) |
| Ruins | z -252 to -388 | Dirt road (stepped dirt/stone joins at both ends), ruin pillars and walls, rocks, a log | 2 [[armored-golem]]: (-14, -316), (14, -324) |
| Guardian clearing | around (0, -452), radius 34 | Stone plaza, four rune tiles, ring of large purple crystals | [[crystal-guardian]]: (0, -452) |
| End gate | (0, -500) | `gate_arch` with a sealed, solid portal | none |

**Dressing along the whole road**

- Lantern posts at x = ±27, every 80 studs on each side, staggered by 40, none inside the Guardian clearing.
- Wooden borders at x = ±31 for z -128 to -168, -264 to -296 and -344 to -376.
- Trees inside the play area at x 34 to 47 (13 studs apart), and a dense forest outside it at x 55 to 96; pines around the frost glade. 370 trees in the whole world, including the lobby's.
- Small props on the grass margins: tufts, flowers, mushrooms, rocks, bushes, crates, logs.
- Cliffs at x = ±106 and behind the end gate (z -538), randomly low, mid or high.

**Size**: the whole world (lobby included) is 1,390 kit models and 12,801 parts.

## Decisions

- **2026-12-07 — First mission built as a forest road with four encounters.** *Why:* the owner asked for a straight, forest-path first level about three times wider than the reference. The encounters reuse the POC's enemies in the same order of difficulty ([[level-structure]]).
- **2026-12-07 — The boss guards the end gate.** *Why:* a clear finale before the gate.
- **2026-12-07 — Themed sections: frost glade for Frost Slimes, ruins for Golems.** *Why:* keeps the POC's link between where an enemy lives and what it is, and gives the long road variety.
- **2026-12-07 — Trees in the margins, the dense forest outside the walls.** *Why:* the road should feel like it runs through a forest while the middle stays open for fighting. Enemy homes are kept clear of trees and props.
- **2026-12-07 — Ground stays flat at y = 0.** *Why:* spell hits are tested in 2D ([[spell-system]]). Height comes only from props, trees and cliffs.

## Open questions

- Performance of about 12,800 parts on phones was not measured (Studio throttled the playtest window). See [[open-questions]].
- No checkpoints; dying means walking back from the lobby.

## Related

[[level-structure]] · [[lobby]] · [[asset-kit]] · [[art-style]] · [[enemy-behavior]]
