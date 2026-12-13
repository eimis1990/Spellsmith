---
type: entity
tags: [map, enemies]
aliases: [Mission 2 map, Whispering Mire, Mission2, Whispering Mire map, Mission 2 tidy]
updated: 2026-12-13
reviewed: true
---
# Mission 2 map: the Whispering Mire

Mission 2's map, made in Studio from the owner's map pack (`Map.Mission2` and `Map.Ground.Mission2` at x 6000, z −3000, about 690 × 790 studs with its forest, 92,000 parts), the way Mission1B is. A trail head in a meadow, a stream, a hub of giant mushrooms on a terrace, three wings with a Golden Key each, and a raised sanctum where the [[mycelium-overlord]] waits behind the Boss Gate ([[missions]]).

## Current design

**Layout** (floor heights from a collision scan, 2026-12-13)

| Zone | Where | Floor | What is there |
|---|---|---:|---|
| Meadow and trail head | x 5822 to 6178, z −2856 to −2734; arrival (6000, 3.5, −2764) | 0 | A dirt path through the ruined gate between two watchtowers, oaks and birches; walled by invisible bounds |
| Stream | z −2912 to −2856 | −4 to 0 | Crossed only by the bridge corridor (x 5991 to 6009) up to the terrace |
| Hub | round plaza at (6000, −3019) | 8 | Eight giant mushrooms ring the plaza, with eight mushroom lamps |
| Pond wing, west (key 1) | the pond x 5760 to 5880, the drowned temple x 5768 to 5844, z −3168 to −3104 | 6 (pond bed), 8 (boardwalk, lily island), 12 (temple) | A boardwalk round a lily island to the temple's steps; key 1's chest on the temple's platform (5804, −3128) |
| Spore shrine, east (key 2) | the round step at (6181, −3058) | 8 to 9 | Giant mushrooms, two spore pools; key 2's chest on the step (6180, −3060) |
| Crypt, north-east (key 3) | yard x 6132 to 6228, z −3216 to −3128 | 12 | A mausoleum, tombstones in rows, a fenced wall; key 3's chest (6188, −3172) |
| Sanctum | ring of radius 66 round (6000, −3290); gate at z −3210 | 16 | The Boss Gate, a ring of pillars and walls, crystal spires, the Overlord's dais; the sealed Mission 3 gate behind |

The moat north of the hub (y −4) is crossed by the walled causeway up to the gate.

**Enemies**: 20 markers in `workspace.EnemySpawns` (`MissionId` 2), put there by `studio/mission2_markers.luau`. It stands each on the floor under it and, where an enemy would stand in a solid part, moves it to the nearest clear spot on the same level within 12 studs (three did: two shamans clear of a lamp post and a spore pool, and the shrine's brute, first placed on a giant mushroom's cap).

| Zone | Enemies |
|---|---|
| Meadow | 3 [[green-slime|Green Slimes]], 1 [[venom-spitter]] by the stream |
| Hub | 2 Venom Spitters, 2 Green Slimes, 1 [[spore-shaman]] |
| Pond wing, key 1 | 2 Venom Spitters (lily island, boardwalk), 1 Spore Shaman (temple platform) |
| Spore shrine, key 2 | 2 Spore Shamans, 1 [[mire-brute]] on the step |
| Crypt, key 3 | 2 Mire Brutes, 1 Spore Shaman in the yard; 1 Mire Brute on the approach |
| Sanctum | the [[mycelium-overlord]], facing the gate |

A key's chest opens once its guards are down; its prompt names them ("Guarded Chest (2 Spore Shamans left)", "guards" when they are of mixed kinds). Checked in Studio playtests: all 20 spawned on their floors (the Overlord on the dais at 16, the brutes in the yard at 12).

**Tidied on 2026-12-13** by `studio/mission2_tidy.luau` (run once in Edit mode; it refuses a second run and marks `Map.Mission2` with `Tidied`), after the owner's review ([[feedback-2026-12-13-mission-2-enemies-and-map]]):

| What | Removed or added |
|---|---|
| Paths | The dirt and swamp paths lost their loose planks and stones (48 parts under 4 studs across, as Mission 1's did); the paved and cobble paths everything lying on their 1.8-stud tiles (1,014 white specks, grass blades and stray leaves) |
| Props | 10: the three fallen ruin columns, three swamp ferns, the two small mushroom clusters (one beside key 2's chest), the two tombstone clusters outside the crypt's yard |
| Ruin walls | 2 loose wall pieces at odd angles on the hub terrace's east side (the meadow's four, symmetric round the ruined gate, stay) |
| Trees | 5 whose trunks stood on the hub terrace's southern lip, two pairs of them overlapping |
| The lip's trench | The terrace's top tiles stopped at z −2920 while its earth went on to the boundary at −2912, 4 studs lower (at the pond end a slot down to the meadow): a strip a player could drop into and be stuck in. Each of the 14 edge tiles got a strip of its own grass top out to the boundary (`Map.Ground.Mission2.LipFill`), 0.02 below the tile so the cliff walls' tops show over it |

A collision scan of the whole map at 2 studs, before and after, found the trench gone; the other narrow dips it finds lie behind the invisible bounds or outside the sanctum's ring, where nobody can walk. Overlap check: tree canopies, giant mushrooms, towers, arches and props were compared footprint against footprint; besides the trees on the lip, nothing overlapped.

## Decisions

- **2026-12-13 — Mission 2's enemies, by zone.** Slimes and a spitter where a player arrives; each key guarded by a different mix (toads and a shaman; shamans and a brute; brutes and a shaman); the boss in the sanctum. *Why:* the owner's lineup, and each wing teaches one enemy before the boss mixes them. *Instead of:* the empty map the mission had.
- **2026-12-13 — Tidy by script, once.** *Why:* the map is made in Studio, as Mission1B is; a script records exactly what was removed and fills, and refuses to run twice. *Instead of:* hand edits that leave no record.
- **2026-12-13 — Fill the lip's trench with strips of the edge tiles' own grass.** *Why:* "nothing should... have spaces like between wall and map where player could fit or drop or stuck"; a strip of the tile's own top matches its studs and colour. *Instead of:* moving the cliff walls in, which would leave the earth's step showing.
- **2026-12-13 — Keep the sky and light the lobby's.** *Why:* not asked for; the glow shows in daylight. *Instead of:* a dusk look of its own, which would show the glow better ([[open-questions]]).

## Related

[[missions]] · [[mission-2-enemies]] · [[mycelium-overlord]] · [[studded-map-pack]] · [[level-structure]]
