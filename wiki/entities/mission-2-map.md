---
type: entity
tags: [map, enemies, effects]
aliases: [Mission 2 map, Whispering Mire, Mission2, Whispering Mire map, Mission 2 tidy, build_mission2]
updated: 2026-12-13
reviewed: true
---
# Mission 2 map: the Whispering Mire

Mission 2's map, generated since 2026-12-13 by `studio/build_mission2.luau` on the shared `MapBuilder` (`Map.Mission2` and `Map.Ground.Mission2` round x 6000, z −3000, about 510 × 660 studs, 23,455 parts). A meadow where a run starts, a stream, a hub of giant mushrooms on a terrace, three wings with a Golden Key each, and a raised sanctum where the [[mycelium-overlord]] waits behind the Boss Gate ([[missions]]). It is the Studio-made map of 2026-12-08 rebuilt in [[mission-3-map|Mission 3]]'s clean style, in the same layout and at the same heights; that map is kept in `ServerStorage.Spellsmith.Backups.Mission2Studio`.

## Current design

**How it is built.** Run `studio/build_mission2.luau` in Edit mode (through the MCP's `execute_luau` or the command bar). It rebuilds only what it makes: `Map.Mission2` (marked with the attribute `Built`), `Map.Ground.Mission2`, the Terrain water in its area and the `EnemySpawns` markers with `MissionId` 2. Its first run moved the Studio-made map into the backup folder. `MapBuilder` (`src/ServerStorage/Spellsmith/MapBuilder.luau`, [[architecture]]) does the rest:

- the floor is stud tiles on an 8-stud grid, each a cap over an earth body;
- every tile with an open edge gets a rock column there, with an invisible bound above it, so the walls are continuous and have no gaps;
- at the end, faces that lie in one plane and overlap (which flicker as the camera moves) are parted: `MapBuilder.unflicker` gives the faces in each plane depths as a graph is coloured, biggest part first, and draws the rest back 0.08 studs a depth (since 2026-12-13; 2,458 faces in this map, and left only two pairs of log bark too thin to move);
- wherever the floor changes height there are stairs of half-stud steps between walls;
- the stream, the pond and the moat are Terrain water.

Props come from the [[studded-map-pack]] (recoloured for the mire). The key chests and the gate's barrier are copies of the Studio-made map's, kept in `ServerStorage.Spellsmith.MissionKit`.

**Layout** (world coordinates; floor heights in studs)

| Zone | Where | Floor | What is there |
|---|---|---:|---|
| Meadow | x 5824 to 6176, z −2856 to −2720; arrival (6000, 3.5, −2764) on a glowing pad | 0 | A path up the middle with lamp posts; two watchtowers and a ruined gate where it leaves; oaks, birches and willows, boulders, a fallen log, ferns and flowers |
| Stream | z −2904 to −2856, water from −5 to −0.8 | | Crossed by a plank bridge on the path (x 6000) |
| Stairs up | x 5984 to 6016, z −2920 to −2904 | 0 → 8 | 16 steps |
| Hub terrace | x 5880 to 6224, z −3104 to −2904 | 8 | A paved plaza of radius 30 round (6000, −3016) with a fairy-ring pool; eight giant mushrooms on a ring of 42, eight mushroom lamps; trails out to each wing; trees, ruins and ferns |
| Pond wing, west | x 5744 to 5880, z −3104 to −2904 | 8 | The pond (an ellipse round (5812, −3008), bed 3, water to 7.2) with 16 lily pads, cattails and a lily island; a boardwalk from the terrace to the island and on to the temple's stairs |
| Drowned temple (key 1) | x 5760 to 5864, z −3176 to −3112; stairs x 5800 to 5824 | 12 | The Step Temple, stone lanterns, ruins; key 1's chest (5812, 12, −3128) |
| Spore shrine (key 2) | a round step of radius 24 round (6176, −3032) | 9 | Six giant mushrooms, two glowing spore pools; key 2's chest (6176, 9, −3034) |
| Crypt (key 3) | x 6112 to 6232, z −3216 to −3112; stairs x 6160 to 6192 | 12 | The mausoleum, rows of tombstones, haunted lamp posts, withered oaks; key 3's chest (6176, 12, −3170) |
| Moat and causeway | x 5888 to 6112, z −3160 to −3104, water from 1 to 6.2; causeway x 5992 to 6008 | 8 | The causeway's low walls with six lamps |
| Sanctum stairs | x 5984 to 6016, z −3184 to −3160 | 8 → 16 | 16 steps between walls |
| Forecourt and gate | x 5960 to 6040, z −3208 to −3184; the gate at z −3210 | 16 | Walled; the Haunted Zone Gate with the kit's barrier (`BossGate.GateArch`, `BossGate.Barrier`) |
| Sanctum | a court of radius 66 round (6000, −3290) | 16 | A rim of walls, eight pillars crowned with crystals, a band of rune tiles and glyphs, the Overlord's dais (a glowing ring and the grove magic circle), eight giant mushrooms on rock spurs outside; the sealed way on to Mission 3 at z −3357 |

`BossGate` carries `ArenaMin` (5928, 8, −3362) and `ArenaMax` (6072, 96, −3220). The cinematics' camera points (`Cutscene.luau`) and the gate's spot (`MissionController`'s `BOSS_GATE_POS[2]`, (6000, 23, −3210)) are unchanged.

**Particles**: fireflies over the meadow, the terrace and the pond wing; mist low over the stream, the pond, the moat and (lilac) the crypt; spores rising at the shrine; motes on the arrival pad, the dais, the spore pools and the sealed way on.

**Look**: a sunset sky and dusk light ([[missions]]).

**Minimap**: `HUDArt.minimapMission2` (`rbxassetid://129380227845992`), baked from the rebuilt map ([[hud-and-spellbook]]).

**Enemies**: 20 markers, placed by the build script; the chest guards' territory (`Aggro`) is 40 studs, the Overlord's 64.

| Zone | Enemies (world x, z) |
|---|---|
| Meadow | [[green-slime|Green Slimes]] at (5952, −2800), (6052, −2812), (6100, −2764); a [[venom-spitter]] by the stream (5930, −2842) |
| Hub | Venom Spitters (5960, −2958), (6044, −2972); Green Slimes (5956, −3058), (6048, −3062); a [[spore-shaman]] (6000, −3080) |
| Pond wing, key 1 | Venom Spitters on the lily island (5812, −3010) and by the boardwalk (5864, −3080); a Spore Shaman on the temple (5794, −3132) |
| Spore shrine, key 2 | Spore Shamans (6156, −3024), (6198, −3014); a [[mire-brute]] (6176, −3054) |
| Crypt, key 3 | Mire Brutes (6150, −3190), (6204, −3150); a Spore Shaman (6212, −3196); and a Mire Brute on the way up (6150, −3088) |
| Sanctum | the [[mycelium-overlord]] on its dais (6000, 16, −3296), facing the gate |

A key's chest opens once its guards are down; its prompt names them.

**Checked in Studio on 2026-12-13** (the Windows PC, saving switched off in the place's copy, put back with `tools/push_src.py`):

- a scan from above on a 8-stud grid found no hole beside any floor; the only gaps lie outside the boundary walls or under tree tops;
- each flight of stairs was walked up with the keyboard (W held, the camera behind): the bridge to the terrace (ended on floor 8.3), the boardwalk to the temple (12.3), the terrace to the crypt (12.3), the causeway to the forecourt (16.3);
- all 20 enemies spawned; each key's guards were killed by casting at them, and E opened each chest (keys 3 / 3);
- E at the gate opened it; walking in sealed it; the Overlord fell, and the run ended back in the lobby with no script errors;
- the alarm: standing beside one crypt guard brought the other two, and all three were still fighting after 30 s;
- the lock's reticle stayed small on a brute.

**Not checked**: the cinematics' shots against the new walls (only the gate states were read), the minimap in a run, two players, phones.

## Decisions

- **2026-12-13 — Mission 2's enemies, by zone.** Slimes and a spitter where a player arrives; each key guarded by a different mix (toads and a shaman; shamans and a brute; brutes and a shaman); the boss in the sanctum. *Why:* the owner's lineup, and each wing teaches one enemy before the boss mixes them. *Instead of:* the empty map the mission had.
- **2026-12-13 — Tidy by script, once.** *Why:* the map is made in Studio, as Mission1B is; a script records exactly what was removed and fills, and refuses to run twice. *Instead of:* hand edits that leave no record. *Superseded on 2026-12-13 by the rebuild below: the tidied map is the backup.*
- **2026-12-13 — Fill the lip's trench with strips of the edge tiles' own grass.** *Why:* "nothing should... have spaces like between wall and map where player could fit or drop or stuck"; a strip of the tile's own top matches its studs and colour. *Instead of:* moving the cliff walls in, which would leave the earth's step showing. *Superseded on 2026-12-13 by the rebuild below.*
- **2026-12-13 — Keep the sky and light the lobby's.** *Why:* not asked for; the glow shows in daylight. *Instead of:* a dusk look of its own, which would show the glow better ([[open-questions]]). *Superseded on 2026-12-13 by "A sunset look of its own" below.*
- **2026-12-13 — Rebuild the map by script, in the same layout.** `studio/build_mission2.luau` on the shared `MapBuilder`: stud tiles on the 8-stud grid, rock columns round every open edge, stairs of half-stud steps wherever the floor changes, Terrain water. *Why:* the owner: "I can't go on almost any stairs", "a lot of places has very bad walls with spaces", "do same clean look like you did for mission 3"; the Studio-made map's stairs were pack pieces set by hand, and its walls were pack cliffs meeting at odd angles. Keeping the layout and the heights keeps the cinematics, the gate and the boss where they were. *Instead of:* fixing each stair and gap in the Studio-made map (92,000 parts, many of them a dense forest), or a new layout.
- **2026-12-13 — Keep the Studio-made map, out of the world.** Its first run moves `Map.Mission2` and `Map.Ground.Mission2` into `ServerStorage.Spellsmith.Backups.Mission2Studio`. *Why:* the place is the only copy of it, and the owner may want a piece of it back. *Instead of:* deleting it.
- **2026-12-13 — A forest on the ridges instead of on the floor.** Every fourth rock column round the meadow, the terrace and the pond wing carries a tree. *Why:* the Studio-made map was ringed by forest; on the columns the trees frame the mire without standing on paths or overlapping walls. *Instead of:* the dense forest of the old map.
- **2026-12-13 — A sunset look of its own.** `Config.Missions[2].look`: "Simple Sunset Sky" and dusk lighting. *Why:* the owner: "choose a good sky and lighting to match the map"; at dusk the glowing mushrooms, lamps, pools and the enemies' glow show, and the pink sky suits the mire's greens and lilacs. *Instead of:* "ForestFantasySky", already in the place, whose daylight is close to the lobby's; and a night like Mission 3's, which would make the two missions look alike.
- **2026-12-13 — Particles where the mire lives.** Fireflies over the grass, mist low over the water, spores rising at the shrine, motes on the arrival pad, the dais and the pools. *Why:* the owner: "add particles in places where it makes sense". *Instead of:* particles everywhere.
- **2026-12-13 — The chest guards' territory is 40 studs.** *Why:* the owner felt they noticed a player only close up; at 40 a player sees them come before reaching the chest, while the [[enemy-behavior|alarm]] brings the rest. *Instead of:* 30, which Mission 3's guards also had.
- **2026-12-13 — No two faces in one plane.** Every build ends with `MapBuilder.unflicker`. *Why:* the owner, with a screenshot of the forecourt's walls over the moat: "a wall here has overlap surfaces so flickers" ([[feedback-2026-12-13-arena-trail-select-music]]); the walls were built flush with the floor's body, the bridge rails with their decks, the sanctum's segments overlapped, and the pack's pieces have faces 0.01 apart. *Instead of:* fixing each wall by hand, which would leave the next one to find.

## Related

[[missions]] · [[mission-2-enemies]] · [[mycelium-overlord]] · [[studded-map-pack]] · [[level-structure]] · [[mission-3-map]] · [[feedback-2026-12-13-mission-2-map-rebuild]]
