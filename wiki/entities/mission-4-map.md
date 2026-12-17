---
type: entity
tags: [map, enemies, effects]
aliases: [Mission 4 map, Frostfire Necropolis, Mission4, Necropolis, Lava Sluices, Frozen Crypt, Soulreaver's Gate, Soulreaver's Sanctum, Citadel Hub, Titan's Throne, Djinn's Forge, Layout B]
updated: 2026-12-17
reviewed: true
---
# Mission 4 map: the Frostfire Necropolis

Mission 4's map, built by a script (`studio/build_mission4.luau`) after Layout B, the owner's pick of 2026-12-17 ([[feedback-2026-12-17-mission-4]]): `Map.Mission4` and `Map.Ground.Mission4` round M4 = (12000, 0, −3000), about 810 by 750 studs of open ground in a filled rectangle of 848 by 792, 28,272 parts. A mountain where a glacier meets a volcano, crowned by the [[soulreaver-lich]]'s sanctum, at night under a green aurora. From the south: the expedition camp where a run starts and the snowfield; the walled citadel hub with a checkpoint; west over the Frostbite Ravine the glacier wing and, up a ramp, the [[glacial-titan]]'s throne with the first Golden Key; east over the lava trench the caldera wing with its lava river and, up a ramp, the [[pyroclastic-djinn]]'s forge with the second; south-east off the snowfield the necropolis, where the Lava Sluices melt the Frozen Crypt's ice door to the third key; north through the Soulreaver's Gate the grand stairs to the sanctum, a crater among the peaks where the Lich waits; and the Reward Vault behind it.

## Current design

**Built from the repo**, like Missions 2 and 3: a script on the shared `MapBuilder` (`src/ServerStorage/Spellsmith/MapBuilder.luau`), re-run in Edit mode to rebuild it in about 12 seconds (it replaces only `Map.Mission4`, `Map.Ground.Mission4`, the Terrain in its area and the markers with `MissionId` 4), ending with `MapBuilder.unflicker` (2,937 faces in one plane parted). Props come from the owner's map pack ([[studded-map-pack]]): the snow, graveyard and ruin pieces, recoloured with `ember` for the volcano and `crypt` for the necropolis ([[tower-map]]'s recolours); the key chests and the gate's barrier from `ServerStorage.Spellsmith.MissionKit`.

**The ground**: the grid of 8 by 8 stud tiles every map uses ([[art-style]]). The whole rectangle is first filled with crags: rock capped with snow where the noise runs high (ash beside the volcano, dark stone round the necropolis), 30 to 51 studs high; then the places are painted over it. A crag within three tiles of open ground is a terrace, 9, 18 and 27 studs over that ground (4, 10 and 18 round the sanctum, so its rim shows), so every mountainside rises in steps rather than as one sheer wall; each crag beside open ground carries an invisible wall 40 studs high, so the map has no edge to drop off or squeeze past and no gap between its places (no rock columns are needed: 0). The crags deeper in, out of reach, stand as blocks of 4 by 4 tiles, two parts each instead of sixteen tiles and their bodies. Lava tiles are Neon; the frozen lake's tiles are Ice that holds a wizard's feet like stone (`CustomPhysicalProperties` friction 0.5); one basalt tile in ten in the caldera has a glowing crack.

**Layout** (x and z from M4; floors are y)

| Zone | Where | Floor | What is there |
|---|---|---:|---|
| Expedition camp | x −72..72, z 296..408 | 0 | The arrival pad, a frost-blue ring at (0, 392) facing north; three camp tents, a potion stand, a supply stall, a campfire, crates and barrels with snow on them, six lantern posts; a log palisade capped with snow along its north side, its gate with stone lanterns and a green banner; pines round it |
| Snowfield | x −152..152, z 176..296, and x −104..104 to z 152 | 0 | The packed-snow road north from the camp's gate to the hub's stairs, stone lanterns along it; pines, boulders, snowdrops, ice crystals; a signpost at the fork east to the necropolis |
| Citadel hub | x −104..104, z −72..152 | 8 | Checkered icy flagstones with darker paving from the stairs to the gate and from gate to gate; walls 12 to 14 high with gaps south (stairs from the snowfield, z 176 to 152), west (the ravine bridge), east (the trench bridge) and north (the Soulreaver's Gate); four ice castle towers in its corners; a frozen fountain with a great ice crystal at (0, 28); a colonnade, some pillars broken; braziers (soulfire by the gate, fire by the stairs and the east gate, frost by the west); lanterns; snow drifts; green banners; the checkpoint at (56, 100) |
| Frostbite Ravine | x −152..−104, z −72..152 | chasm | A chasm west of the hub, its floor of dark ice far below with spires of glowing ice; a stone bridge at z 20..36 with icicles under it |
| Lava trench | x 104..152, z −72..152 | lava −2 | East of the hub; a basalt bridge on two arches at z 20..36 |
| Glacier wing | x −392..−152, z −144..152 | 8 (lake 7.2) | A frozen lake round (−272, 4) with three holes of open water (Terrain water), ice crystals standing in it; snow drifts; frosted pines (the pack's by the trail, stud pines further off), snowy pines, snow boulders; two great ice crystals; two frozen waterfalls on the west cliff; a snow rock arch over the trail by the bridge; an abandoned camp; a low wall along the ravine; a trail from the bridge round the lake to the ramp; the checkpoint "Glacier Pass" at (−264, −122) |
| Titan's throne | x −392..−200, z −336..−200 | 20 | Up a ramp from the glacier (x −312..−280, z −144 to −200) under a snow rock arch; an ice dais of radius 30 round (−296, −262) with a glowing ring; the throne of glass ice behind it, crowned with ice crystals; two ice castle towers, two great crystals, pines; the first key's chest at (−296, −300) |
| Caldera wing | x 152..392, z −144..152 | 8 (river 5) | Basalt with glowing cracks; the lava river (20 wide) from a fall under the forge's mountain at (236, −146) south and west to a tunnel in the necropolis's mountain at (182, 156), crossed by two basalt bridges (at (244, −20) and (233, 60)); two lava falls from the east cliffs into walled pools; vents breathing smoke and embers; clusters of obsidian; ember boulders, a ruined hut, ruins, tiki torches; a low wall along the trench; a trail over the bridge to the ramp; the checkpoint "Caldera Pass" at (264, −122) |
| Djinn's forge | x 200..392, z −336..−200 | 20 | Up a ramp from the caldera (x 280..312) under a rock arch; the step temple at (296, −316) as the forge, two anvils with glowing iron, four braziers; the Djinn's circle of radius 26 round (296, −250) with a lava ring; two lava pools (17) on its flanks behind invisible walls; the second key's chest at (296, −292) |
| Necropolis | x 152..344, z 176..392 | 0 | Dead grass with fields of frost; entered from the snowfield through the pack's haunted zone gate (smaller, at (152, 232)) in a crypt-stone wall; the lava fall from the caldera into a basin (−1) at the north edge; the Lava Sluices; tombstones, two withered oaks and three stud dead trees, haunted lamp posts glowing green, fenced plots, the crypt mausoleum, a crooked tower; green wisps; a flagstone trail from the gate to the crypt |
| Frozen Crypt | x 344..408, z 264..328 | 0 | Walls 16 high, its door west at z 280..304 sealed by ice until the sluices are solved; sarcophagi, soulfire braziers, icicles; the third key's chest at (396, 296) on a green magic circle |
| Grand stairs | x −16..16, z −72 to −120 | 8 to 24 | Sixteen steps between the crags, from the Soulreaver's Gate (the pack's haunted zone gate, ×1.3, its glow green) to the sanctum |
| Soulreaver's Sanctum | round (0, −212), radius 84 | 24 | Checkered dark violet stone, a ring of green rune tiles (radius 38 to 48) with twelve glyphs; the Lich's circle at (0, −224) with a green magic circle; a rim wall (radius 84 to 89) open south and north; eight pillars crowned with soulfire; tombstones; four crooked towers on the crags round the crater; soul wisps |
| Reward Vault | x −32..32, z −344..−304 | 28 | Up four steps north of the sanctum: the Lich's hoard behind a golden barrier and the exit portal (the pack's crystal zone portal, its glow green) |

**Enemies**: 33 markers in `workspace.EnemySpawns` (`MissionId` 4): 30 enemies and three bosses, all the endless tower's kinds ([[tower-enemies]]).

| Zone | Enemies |
|---|---|
| Snowfield | 2 [[frost-shardling|Frost Shardlings]], 1 [[cinder-scamp|Cinder Scamp]] |
| Hub | 1 Cinder Brute, 2 Crypt Wraiths |
| Glacier wing | 6 Frost Shardlings |
| Titan's throne | the [[glacial-titan]] at strength 0.65 (2,860 health) and 2 Frost Shardlings guard the first key |
| Caldera wing | 5 Cinder Scamps, 2 Cinder Brutes |
| Djinn's forge | the [[pyroclastic-djinn]] at strength 0.65 (2,210 health) and 2 Cinder Scamps guard the second key |
| Necropolis | 4 Crypt Wraiths |
| Frozen Crypt | 3 Crypt Wraiths guard the third key (territory 26 studs, so they wait inside) |
| Sanctum | the [[soulreaver-lich]] (5,600 health), asleep in its circle until the gate seals behind a player |

The marker's `Strength` scales a key guardian as a tower stage does: its health, its hits, its coins, XP and essence (`MissionService`). The Lich's `Asleep` makes it wait in its circle ([[missions]]).

**The way through**: the hub is the crossroads. West over the ravine, the glacier's trail leads round the lake to the ramp, the throne and the first key; east over the trench, the caldera's trail crosses the river to the ramp, the forge and the second key; from the snowfield, the necropolis gate leads to the Lava Sluices, which open the Frozen Crypt and the third key. The wings can be done in any order. With three keys, E at the Soulreaver's Gate opens it; on the stairs the gate seals behind the player and the Lich wakes. When it falls the vault opens; its portal ends the run.

**The Lava Sluices** (`Map.Mission4.SluicePuzzle`, played by `PrismPuzzle.luau` in its lava style): lava falls from the caldera into the basin; its spout (Source, at (184, 196)) sends a stream south along the floor. Three sluice gates, stone slabs on plinths at (184, 240), (264, 240) and (264, 292), each turn 45° at a press of E ("Turn the Sluice Gate") and turn the stream as a mirror would; their light comes on as the lava passes them. Set right (each at 45°: south to east, east to south, south to east) they carry the lava to the frost rune on the crypt's ice door (Receiver), and the door melts: its three slabs of ice sink into the floor as they fade, breathing out steam, the way is open, and a short cinematic shows it. Dry channels of dark stone run along the lava's true path, a hint for the eye, and the props stand clear of it. A tablet by the gate reads "Turn the three sluice gates (E) and lead the lava to the crypt's door of ice." Each run starts with the gates in a random wrong position.

**Checkpoints**: "Citadel Hub" at (56, 100), "Glacier Pass" at (−264, −122) and "Caldera Pass" at (264, −122), by each ramp, so a player who falls to a boss walks back from near it.

**Catches** (`Map.Mission4.VoidCatches`, each with its own `Damage` and `Notice`): the ravine (back to the nearer bridge end, 15 damage, "You fell into the Frostbite Ravine!"), the trench (25, "The lava burns! You scramble back out."), the lava river segment by segment (back onto its west bank, 25) and the forge's pools (25). Low walls along the ravine and the trench, and invisible walls over the forge's pools, the east falls' pools and the basin, keep players out of the lava; those invisible walls are lava-coloured, since a wall that collides is hit by raycasts whatever its `CanQuery`, and so it charts as lava on the minimap.

**The Reward Vault**: shut until the Lich falls; "Claim the Treasure" pays 150 coins and 25 essence once to each player on the run (`Config.Missions[4]`: `vaultCoins`, `vaultEssence`); its portal brings up the completion view ([[missions]]).

**The look** (`Config.Missions[4].look`): a frozen night under Mission 3's starry sky (moon size 10), a cold teal light (clock 0.1, exposure 0.7), a teal haze, and the aurora: five curtains of green light round the map in the sky, which `MissionLook` draws on the client (`look.aurora`). Each curtain is a row of tall ribbons (Beams 150 to 190 studs wide, 170 to 470 studs up) that fade upwards from green through teal to a breath of violet, drawn with a soft-sided texture of faint rays (`tools/vfx/aurora_texture.py`, `rbxassetid://129477789811166`) so they overlap into sheets of light; they ripple slowly. Snow falls over the camp, the snowfield, the hub, the glacier and the throne; embers rise over the caldera and the forge; green wisps drift over the necropolis and the sanctum (map emitters).

**Sound and pictures**: its own music, "mission4" ([[audio]]); its loading picture `wallpaper_mission4` (the camp's gate north over the citadel to the sanctum, under the aurora, painted by Nano Banana 3); its minimap `minimapMission4` ([[gui-art]], [[hud-and-spellbook]]).

**Rebuild**: run `studio/build_mission4.luau` in Edit mode. It returns the part count. Its minimap is baked from it (`tools/ui_art/bake_hud_map.py --region 11576 -3368 12424 -2576`, cut from 1,696 × 1,584 to 1,024 × 956).

**Checked in Studio playtests on 2026-12-17** (the Windows PC, the owner's save with saving switched off; for the walkthrough the 33 markers' `Strength` set to 0.05 in the place, and for the Lich's wake the key count set to 0 in the place's copy of `Config`; the map rebuilt and `src/` pushed back after, saving on): the trip in, the night look and the aurora (stills, before and after its texture); the essence counter on the bar; the Titan and its two shardlings fought on the dais (boss bar, 3 essence), the first key taken; the Djinn and its scamps, the second key; the Lava Sluices turned one by one, the stream redrawn after each (stills from above), solved, the ice melted (its slabs at 6% height, the wall gone), the cinematic recorded; the crypt's wraiths, the third key; the gate opened with three keys; on the stairs the gate sealed and the Lich fought (its soul beam, summoned wraiths, grave hands); with the Lich asleep, the seal cinematic recorded: the push in on the Lich standing in its circle as it roars, its first attack after the cinematic; the Lich defeated, the vault open, the hoard claimed (25 essence), the portal, the completion view with its essence rows; the loading picture shown on the trip and Mission 4's music playing. `check_tower` and `check_spells` pass. **Not checked**: the boss fights at full strength from start to end, a phone, two players, the real arrival cinematic watched whole, and how the 28,272 parts play on a phone.

## Decisions

- **2026-12-17 — Layout B: a citadel hub with wings.** The owner's pick of the two layouts proposed ([[feedback-2026-12-17-mission-4]]). The wings can be done in any order; the necropolis is reached from the snowfield, so the caldera's lava can fall into it. *Instead of:* Layout A, a one-way climb.
- **2026-12-17 — The tower's new bosses are the mission's: the Titan and the Djinn guard keys, the Lich is the goal.** *Why:* the owner asked for the new bosses here; a key guarded by a boss makes each wing end in a fight, and a mission names the boss whose fall completes it (`Config.Missions[4].boss`). The guardians fight at strength 0.65, so a wing is not longer than the final fight; the Lich at full strength. *Instead of:* one boss and the guardians as regular enemies.
- **2026-12-17 — The puzzle is the prism puzzle in lava: three sluice gates melt an ice door.** *Why:* the theme (the Djinn's lava against the Titan's ice) and a puzzle players already know how to read: the stream shows where it goes after each turn. One module plays both (`PrismPuzzle.luau`'s lava style). *Instead of:* a new puzzle with its own code.
- **2026-12-17 — Crags fill the map: terraces by the open ground, blocks deeper in.** *Why:* a mountain needs mountainsides, and filling every gap removes the voids between places that rock columns leave; terraces read as mountainsides where sheer walls looked like flat purple walls in the first build, and merging the unreachable crags into 4 × 4 blocks, with cheap stud pines on the slopes instead of the pack's (130 to 190 parts each), brought the map from 49,443 parts to 28,272. *Instead of:* rock columns round each place, as Mission 3.
- **2026-12-17 — A green aurora, drawn by the client.** *Why:* the theme's night, and a sky the game has no skybox for; Beams made on the client never stream out and cost little. Its first, untextured curtains looked like blocky slabs, so they got a soft-sided texture. *Instead of:* a new skybox from the Creator Store.
- **2026-12-17 — Three checkpoints.** *Why:* the map is large and both key guardians are far from the hub; a player who falls to one walks back from its ramp.

## Open questions

- The owner has not yet seen the map; the boss fights at full strength and the guardians' strength of 0.65 want a playthrough ([[open-questions]]).
- 28,272 parts, more than Mission 3's 17,690: how does it play on a phone?

## Related

[[missions]] · [[feedback-2026-12-17-mission-4]] · [[tower-enemies]] · [[soulreaver-lich]] · [[glacial-titan]] · [[pyroclastic-djinn]] · [[mission-3-map]] · [[studded-map-pack]] · [[gear-and-enchanting]] · [[level-structure]]
