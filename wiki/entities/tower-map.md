---
type: entity
tags: [map]
aliases: [Tower map, Map.Tower, Arenas, Arena 1, Gates, Gate, Funnel, Tower entrance, build_tower]
updated: 2026-12-15
reviewed: true
---
# Tower map

The [[endless-tower]]'s map: thirty octagonal arenas in a straight line running north from the [[lobby]]'s stream, after the owner's top-down sketch of 2026-12-15 (a chain of rounded arenas between side walls, "smth like steal an egg"). From the stream's far bank a funnel narrows into the first neck; each neck, two tiles wide, joins one arena to the next and holds that arena's gate, a holographic wall each client colours green or red from its own progress. The rock round the arenas is one solid ridge, 26 to 36 studs high, so nothing is seen over it. Arenas are clean: a floor, a path down the middle, a prop or two in the corners. Built by `studio/build_tower.luau` with the shared map builder.

## Current design

Source: `studio/build_tower.luau` (with `src/ServerStorage/Spellsmith/MapBuilder.luau`, required as a clone), sizes from `Config.Tower`. It builds `Map.Tower` and `Map.Ground.Tower` and nothing else; a re-run rebuilds those two alone. Coordinates (x, z) in studs, −Z north; the tower's line is x = 0.

| Part | Where | What |
|---|---|---|
| Funnel | z 16 (the stream's far bank) to −8 | floor where \|x\| + (16 − z) ≤ 34: 68 wide at the bank, 16 at its end; a dirt path down the middle |
| Neck i, gate i | z −8 to −16 for gate 1, then 104 further north each: gate i at z −12 − 104 (i − 1) | 16 wide (two tiles), 8 long; the gate across its middle |
| Arena i | centre (0, −64 − 104 (i − 1)); arena 30's at z −3,080 | an octagon: \|x\| ≤ 48, \|dz\| ≤ 48, \|x\| + \|dz\| ≤ 68 (96 across, flat sides 48 wide), floor at y 0 |
| Gate 31, the lap's strip | z −3,132; the strip to z −3,152 | gate 31 closes arena 30; the 16 studs behind it start the next lap ([[endless-tower]]) |
| Rock | every other cell of \|x\| < 72 from the bank to past the end | 8-stud rock cells 26 to 36 high (a smooth noise), their sides 40 deep at the ridge's edge |
| Ground under it | x −420 to 420, z −320 to −3,520 | a meadow slab (two parts), so from a high camera the ridge stands on ground (the lobby's slab ends at z −320) |
| Bounds | the ridge's sides (x ±72) and its far end | invisible walls 90 high |
| Jump stone | (20, 44), on the lobby's lawn east of the walk to the bridge | `Map.Tower.JumpStone`: a stone base, an upright stone `Stone` 9 high with a gold rune on both faces (not glowing: the lobby's glow rule) and a cap; its `JumpPrompt` (E, 10 studs): "Jump to a stage" · "Tower Stone" |

- **Looks** by ten: Forest (arenas 1 to 10): grass caps over dark dirt, a dirt path, brown rock with grass on top; Mire (11 to 20): marsh caps over mud, a dark path, mossy rock; Grotto (21 to 30): light cave floor, a violet rune path, cave rock. The funnel has the forest's.
- **Props**: two in each arena, against its diagonal walls (±34, ±22 from the middle), from the owner's map pack ([[studded-map-pack]]): Mossy Boulder, Fern Cluster, Mushroom Cluster, Round Bush; Swamp Fern, Cattail Clump, Glow Spore Bush, Mossy Stump (recoloured to the mire); Ice Crystal Cluster, Crystal Shrub, Blue Crystal Spire, Gem Sprouts (recoloured to crystal). Spells pass through them (`SpellsPass`).
- **Gates** (`Map.Tower.Gates`): `Gate1` to `Gate31`, each 16 × 24 × 0.6, Neon, attribute `Arena` = i, built red, solid and 0.55 transparent; each client recolours its own ([[endless-tower]]); a gold sill on the floor and a gold lintel over each (`Sill<i>`, `Lintel<i>`).
- **Marks** on `Map.Tower` (a Folder, so every client has them; `CastZones.tower()`): `Origin` (0, 0, −64), arena 1's middle; `Gate1` (0, 0, −12); `Pitch` 104; `Radius` 48; `Arenas` 30; `Entrance` = the bridge's south end, (0, 3.5, 36), facing north (where Leave and a locked stage put a player).
- **No columns** stand in the stream's strip south of the bank (`passages`): the builder's rock columns go only round the tower's own floors.
- **Size**: 14,038 parts (7,182 tiles, 3,249 bodies) when built on 2026-12-15: 3,684 floor cells and 3,498 rock cells; 444 flickering faces drawn back by `MapBuilder.unflicker`.
- **Checked** on 2026-12-15: `studio/check_tower.luau` returns "ok: tower" (31 gates with their arenas, the stone's prompt, `towerArena` for arena 1, its gate's sides, arena 2, beside the tower, arena 30 and the lap's strip, nothing of the lobby or its forest in the corridor). Looked at from the spawn, from above and inside arena 1 in Studio; walked in a playtest from the spawn over the bridge into arena 1.

## Decisions

- **2026-12-15 — The tower is its own script, built with the mission maps' builder.** *Why:* the lobby is built by `studio/build_map.luau`, which leaves the corridor north of the stream empty; the tower can then be rebuilt alone, and the map builder already gives tiles, rock that cannot be squeezed past, invisible walls and faces that do not flicker. *Instead of:* writing it into the lobby's script.
- **2026-12-15 — A funnel from the bank into the first neck, and arenas that nearly touch.** *Why:* the owner's sketch: the first arena's lower half opens onto the plaza, and the arenas meet at narrow waists. The funnel is 24 deep, so arena 1 begins about 112 studs (under 5 s at walk speed 24) from the spawn. *Instead of:* the plan's first arena right behind the bridge with no funnel, or a funnel the full width of the stream.
- **2026-12-15 — A solid ridge of rock, not walls.** Every cell of the corridor that is not floor is rock 26 to 36 high. *Why:* the owner's sketch has thick brown walls; with walls a high camera saw over them into empty space. *Instead of:* the builder's single ring of columns round each arena.
- **2026-12-15 — Each ten arenas has its colours; the sky stays the lobby's.** *Why:* the design: themes change colours only, the tower keeps the lobby's light and music. *Instead of:* `MissionLook`'s skies per theme.
- **2026-12-15 — Gates glow: green open at 0.62, red shut at 0.38.** *Why:* at 0.72 the open gate hardly showed in a playtest; the owner asked for holographic walls, green when unlocked and red when locked. *Instead of:* the ForceField material first built, which hardly showed at all.

## Related

[[endless-tower]] · [[lobby]] · [[studded-map-pack]] · [[level-structure]] · [[feedback-2026-12-15-endless-tower-coop-gear]] · [[feedback-2026-12-15-new-lobby-layout]]
