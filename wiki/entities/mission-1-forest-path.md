---
type: entity
tags: [map, enemies]
aliases: [Mission 1, Forest Path, First mission, First level, Deep forest]
updated: 2026-12-07
reviewed: true
---
# Mission 1: Forest Path

The first mission: a winding dirt trail through a deep forest, from the [[lobby]] gate to a sealed end gate. Giant trees stand across the whole play area and their canopies close overhead. Four clearings hold the fights.

## Current design

Source: `studio/build_map.luau`. Coordinates are (x, z) in studs; the mission runs towards -Z. A player is 5.5 studs tall.

**Shape**

| Measure | Value |
|---|---|
| Play area | x from -64 to 64 (128 studs), z from -39 (lobby gate) to -512 |
| Length | about 470 studs in a straight line; the trail is longer |
| Trail | Dirt, 16 to 24 studs wide, with stepped grass (or snow) edges. Its centre line joins these points with S-curves: (0, -36), (0, -60), (-4, -84), (22, -128), (14, -170), (0, -204), (-24, -240), (-18, -282), (0, -320), (24, -360), (16, -400), (0, -452), (0, -504) |
| Bounds | Invisible walls at x = ±64, beside the lobby gate and at z = -512, hidden behind bushes and ferns |

**Clearings**

| Clearing | Centre, radius | Floor and dressing | Enemies (home) |
|---|---|---|---|
| Slime clearing | (-4, -84), 24 | Grass and flowers, the trail running through | 5 [[green-slime]]: (-12, -72), (6, -76), (-4, -90), (-16, -98), (8, -100) |
| Frost glade | (0, -204), 34 | Snow with a dirt trail, ice-blue crystals round it, giant pines | 3 [[frost-slime]]: (-12, -196), (12, -202), (0, -216) |
| Ruins | (0, -320), 30 | Broken stone and dirt plaza, a ring of ruin pillars and walls | 2 [[armored-golem]]: (-14, -316), (14, -324) |
| Guardian clearing | (0, -452), 36 | Stone plaza, four rune tiles, a ring of large purple crystals | [[crystal-guardian]]: (0, -452) |
| End gate | (0, -500) | `gate_arch` with a sealed, solid portal, cliffs behind it | none |

**The forest, in layers**

| Layer | Where | Rule |
|---|---|---|
| Giant trees (`tree_giant_oak`, `tree_giant_pine`, `tree_ancient`; a rare pink oak) | Everywhere off the trail, inside and outside the walls | At least 14 studs from the trail's centre line, 21 apart; scaled 0.95 to 1.3. Pines only near the frost glade |
| Younger trees (the composed kit trees scaled 1.5 to 2.1) | Between the giants | At least 20 studs from the trail's centre line, so their lower crowns stay out of the camera's way |
| Backdrop trees | Beyond x = ±92 and far round the lobby | Simple four-part trees where the haze hides detail |
| Undergrowth | Off the trail, inside the walls | 14 large logs, 12 boulders, 16 stumps, 60 saplings, 150 bushes, 320 ferns, 180 forest-floor patches, 240 grass tufts, mushrooms at the feet of about half the trees, flowers in the slime clearing |

- 516 trees in the whole world, 207 of them giants or backdrop trees.
- Lantern posts every 46 studs along the trail edge, alternating sides, outside the clearings; a short fenced approach just past the lobby gate.
- The haze is thicker than the lobby's first version, so the far end of the strip fades out.
- Nothing solid stands on the trail: a check of 675 points along a 10-stud lane down its middle touched no solid part.

**Size**: 2,315 kit models and 16,310 parts for the whole world: forest 5,779, undergrowth 7,541, ground 1,180, lobby 996, props 381, cliffs 396. 17 point lights.

## Decisions

- **2026-12-07 — First mission built as a forest road with four encounters.** The encounters reuse the POC's enemies in the same order of difficulty ([[level-structure]]).
- **2026-12-07 — The boss guards the end gate.** *Why:* a clear finale before the gate.
- **2026-12-07 — Themed sections: frost glade for Frost Slimes, ruins for Golems.** *Why:* keeps the POC's link between where an enemy lives and what it is.
- **2026-12-07 — Trees in the margins, the dense forest outside the walls; a 32-stud straight road.** Superseded on 2026-12-07: the owner said it was "still a path with trees on the sides" ([[feedback-2026-12-07-deep-forest]]).
- **2026-12-07 — A deep forest instead of a road past one.** Giant trees fill the play area and their canopies close over the trail. *Why:* the owner wants to feel like walking in a forest. *Instead of:* lining a road with trees.
- **2026-12-07 — A winding trail inside a straight strip.** S-curves of up to 24 studs to either side, with trunks and haze cutting off long views. *Why:* the owner asked that the straight map not feel straight. *Instead of:* bending the strip itself, which would break the straight-line structure ([[level-structure]]).
- **2026-12-07 — Fights happen in clearings on the trail.** *Why:* the forest is dense, and fights need room to dodge and to place Bursts and Vortexes.
- **2026-12-07 — Play area widened from 100 to 128 studs.** *Why:* room for the trail to wind with forest on both sides of it.
- **2026-12-07 — Cliffs only behind the end gate.** *Why:* the forest itself now closes the view at the sides.
- **2026-12-07 — Ground stays flat at y = 0.** *Why:* spell hits are tested in 2D ([[spell-system]]). Height comes only from trees, logs, rocks and props.

## Open questions

- Performance of about 16,300 parts on phones was not measured; undergrowth is nearly half of them and is the first thing to thin. See [[open-questions]].
- No checkpoints; dying means walking back from the lobby.

## Related

[[level-structure]] · [[lobby]] · [[asset-kit]] · [[art-style]] · [[enemy-behavior]] · [[feedback-2026-12-07-deep-forest]]
