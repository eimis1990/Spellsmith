---
type: entity
tags: [map, enemies]
aliases: [Mission 3 map, Crystal Spore Grotto, Mission3, Grotto, Prism Seal, Reward Vault, Ancient Runic Gate]
updated: 2026-12-13
reviewed: true
---
# Mission 3 map: the Crystal Spore Grotto

Mission 3's map, built by a script (`studio/build_mission3.luau`) after the owner's top-down layout (`raw/2026-12-13-art-mission-3-map.webp`): `Map.Mission3` and `Map.Ground.Mission3` round M3 = (9000, 0, −3000), about 690 by 750 studs, 17,690 parts. From the south: the Wizard Outpost where a run starts, the Spore Marsh, the Crystal Crawler Quarry to the west, the walled courtyard of the Ancient Runic Gate with the Prism Seal puzzle, the Crystal Caverns to the east behind the seal, the grand stairs to the round Boss Arena where the [[crystalline-spore-behemoth]] sleeps, and the Reward Vault with the exit portal behind it ([[missions]]).

## Current design

**Built from the repo**: unlike Mission1B, made in Studio, this map is a script (as Mission 2's is since 2026-12-13), ending with `MapBuilder.unflicker` (2,206 faces in one plane parted; the prism puzzle's 0.06-thin beam plates and some log bark too thin to move are left), on the shared `MapBuilder` module (`src/ServerStorage/Spellsmith/MapBuilder.luau`, since 2026-12-13; the rebuild after the move made the same 17,690 parts), re-run in Edit mode to rebuild it (it replaces only `Map.Mission3`, `Map.Ground.Mission3`, the Terrain water in its area and the `EnemySpawns` markers with `MissionId` 3). It uses the owner's bought map pack for props ([[studded-map-pack]]) and copies Mission 2's key chest and gate barrier, so it needs both in the place.

**The ground**: a grid of 8 by 8 stud tiles on the map grid (corners on multiples of 8: [[art-style]]), each a cap in its zone's colour; where a neighbour is lower, the cap sits on a body of earth or rock down to it, so the terraces read as stud-brick cliffs. Every tile with nothing beside it gets a rock column there, 7 to 30 studs over its floor by zone and topped with the zone's ground, and an invisible wall over the column: the map has no edge to drop off or squeeze past, and a levitating player cannot walk out over it ([[combat-and-controls]]). The courtyard, arena and vault build their own walls. Ponds and rivers are Roblox Terrain water over a mud bed 5 studs down. Every walkable surface is in `Map.Ground.Mission3`, where spells find the floor. The Studs material variant gives every built part its classic studs.

**Layout** (x and z from M3; floors are y)

| Zone | Where | Floor | What is there |
|---|---|---:|---|
| Wizard Outpost | x −64..64, z 296..408 | 0 | A log palisade with a gate north (torches) and closed doors south; the arrival pad, a blue ring at (0, 392); two camp tents, a fortune teller's tent, a potion stand, a notice board, a campfire, crates and barrels, six lantern posts along the dirt path |
| Spore Marsh | x −168..168, z 80..296 | 0 (ponds −5) | Two ponds (west round (−96, 192), east round (100, 168)) and two pools; the island of the first key (round (100, 168), radius 20, floor 1) reached by a plank walk; a boardwalk west over the big pond and the stream to the quarry; stepping stones; ten giant glowing mushrooms (violet and blue, recoloured pack pieces), glowing bushes and sprouts, cattails, ferns, mushroom lamp posts, a bubbling bog pit, a fairy ring |
| Stream, river, moat | x −192..−168 (z 80..296); x −192..−96 (z −80..64); z 64..80 (x −192..104) | water | Round the quarry and under the courtyard: the courtyard stands on a stone platform over the moat |
| Crystal Crawler Quarry | x −336..−192, z −72..296 | 1, 8, 14 | The sandy yard (1) entered from the boardwalk, crags of rock in it; a ramp up the west side; a rock mesa (16) crowned with a great crystal; the terrace (8) with mine rails and a cart, more crags; a ramp up to the headframe's ledge (14): a timber headframe with its wheel over a shaft, a tunnel mouth in the cliff, the second key; a dirt trail through all of it; crystals and boulders |
| The quarry's bridge | x −196..−92, z 8..24 | 8 | A stone deck on three arches over the river into the courtyard's west gate |
| Courtyard of the Ancient Runic Gate | x −96..96, z −72..56 | 8 | Checkered flagstones in ruined walls (12 to 14 high, merlons, pillars at the gaps); stairs up from the marsh (z 80 to 56); the Runic Gate north; the Prism Seal west; the caverns' sealed door east; a colonnade along the way to the gate, some pillars broken; a crystal fountain; braziers; vines; the checkpoint at (64, 34) |
| Grand stairs | x −16..16, z −72..−104 | 8 to 16 | Sixteen steps between walls, crystal lamp pillars |
| Boss Arena | round (0, −188), radius 80 | 16 | A rune ring of purple tiles (radius 36 to 46) with twelve glowing glyphs; the boss's circle (a glowing ring and the astral magic circle) at the centre; a rim wall with merlons, eight pillars crowned with crystals, great crystals on rock spurs outside |
| Reward Vault | x −32..32, z −316..−276 | 20 | Up four steps north of the arena: a gilded room behind a golden barrier; the Behemoth's hoard (a large treasure chest, coin piles) and the exit portal (the pack's crystal zone portal) |
| Crystal Caverns | x 96..336, z −224..88 | 8, 4, 3, 2 | A tunnel from the courtyard (8) and a ramp down; the west and east halls (4) round a chasm crossed by two plank bridges (z 0 and −144); a step down to the rune chamber (2), round (296, 60), with the third key on a violet magic circle; crags, stalagmites with crystal tips, high rock arches over the halls (they block nothing), spore vents, great crystals, crystals on the walls; a pale stone trail |

**Enemies**: 26 markers in `workspace.EnemySpawns` (`MissionId` 3): 25 enemies and the boss.

| Zone | Enemies |
|---|---|
| Spore Marsh | 2 [[spore-stalker|Spore Stalkers]], 2 [[crystal-wing-bat|Crystal-Wing Bats]]; 3 Spore Stalkers guard the first key on the island |
| Quarry | 2 [[crystal-crawler|Crystal Crawlers]] in the yard, 2 on the terrace, 1 Spore Stalker; 3 Crystal Crawlers guard the second key on the headframe's ledge |
| Courtyard | 1 Crystal Crawler, 1 Spore Stalker |
| Caverns | 3 Crystal-Wing Bats, 1 Crystal Crawler, 1 Spore Stalker in the halls; 2 Crystal-Wing Bats and 1 Crystal Crawler guard the third key in the rune chamber |
| Arena | the [[crystalline-spore-behemoth]], asleep, facing the stairs |

The guards' territory is 40 studs (`Aggro`; 30 until 2026-12-13), so a chest's guards stay near it, and the [[enemy-behavior|alarm]] brings the rest of a chest's guards when one of them sees a player.

**The way through**: the marsh's island gives the first key; the boardwalk leads west to the quarry, whose ledge gives the second; the quarry's bridge (or the stairs from the marsh) reaches the courtyard. There the Prism Seal must be solved to open the caverns, whose rune chamber gives the third key. With three keys, E at the Runic Gate opens it; past it the gate seals and the Behemoth wakes. When it falls, the vault opens.

**The Prism Seal** (the puzzle; `PrismPuzzle.luau` on the server, `Map.Mission3.PrismPuzzle`): a white crystal on a plinth at (−72, 36) shines a beam of light north across the courtyard. Three crystal prisms on pedestals, violet at (−72, 4), green at (−40, 4) and amber at (−40, −28), each turn 45° at a press of E ("Turn the Prism"); each reflects the beam like a mirror standing along its face (one across the beam sends it back and stops it, one along it lets it through). Turned right (each at 135°), the three carry the light north, east, north and east again, across the courtyard to the rune socket on the caverns' door at (92.6, −28): the seal's violet field and crystal bars fade, its wall stops blocking, and a short cinematic shows it ("THE PRISM SEAL BREAKS"). The beam takes each prism's colour after it; faint grooves in the floor mark the light's true path; a tablet by the source explains it ("Read the Inscription"), and the first visit to the courtyard tells the player in a toast. Each run starts every prism in a random wrong position. The server traces and draws the beam, so everyone sees the same light; players and enemies standing in it do not stop it.

**Checkpoints** (`Map.Mission3.Checkpoints`): a pad in the courtyard at (64, 34). A player on the run who reaches it comes back there if they fall, instead of at the outpost; it lights up and a toast says so ([[missions]]).

**The chasm**: two catch boxes below the chasm (`Map.Mission3.VoidCatches`) bring a player who falls in back to the west end of the nearer bridge, 12 damage the poorer.

**The Reward Vault**: shut until the Behemoth falls; then its barrier fades, "Claim the Treasure" on the hoard pays 100 coins once to each player on the run (`Config.Missions[3].vaultCoins`), and stepping into the exit portal brings up the completion view; it comes by itself 120 s after the boss falls ([[missions]]).

**The look**: Mission 3 has its own: a bright magical night under the Battle Arena's purple starry sky, its lighting, and a lilac haze (`Config.Missions[3].look`, [[art-style]]). The map glows freely, like the arena: crystals, mushrooms, braziers, vents, the arrival pad and the checkpoint have Neon and lights.

**Rebuild**: run `studio/build_mission3.luau` in Edit mode (about a minute). It returns the part count. Mission 3's minimap is baked from it (`tools/ui_art/bake_hud_map.py --region 8640 -3336 9360 -2584`, [[hud-and-spellbook]]).

**Checked in Studio playtests on 2026-12-13** (the Windows PC, saving switched off; the key count set to 0 in the place's copy of `Config` for the gate's test, put back after): the trip in and the arrival cinematic; all enemies on their floors; the island's three guards defeated, the chest's ward broken and the key taken with E; the Prism Seal solved with E presses and its cinematic; the gate opened with E and its cinematic; the seal and the Behemoth's awakening (recorded); the fight to its end; the vault opened, the hoard's coins paid (+100 in the wallet), the exit portal bringing up "Mission Complete!" with the 450 first-completion bonus; no errors from the game's scripts. Not checked: walking every route by hand (moves were teleports), the second and third keys' chests, the chasm's catch boxes, the checkpoint as a respawn after a fall, two players, phones.

## Decisions

- **2026-12-13 — The map is a script, on a grid of stud tiles.** *Why:* the owner wanted it "very close to the reference image" and "in stud style"; a script follows the reference's layout zone by zone, can be re-run after every change, and keeps the map reproducible from the repo (AGENTS.md). Tiles with stud caps and rock bodies give the reference's terraced stud-brick look, and the rock columns close every edge. *Instead of:* building it by hand in Studio like Mission 2.
- **2026-12-13 — The puzzle is a beam of light carried by prisms.** *Why:* the owner asked for "one logical challenge to solve like a easy puzzle"; turning three prisms to carry a visible beam is logical (the player sees where the light goes after each turn), easy (three prisms, four turns each) and fits a crystal grotto. It opens the caverns, so it sits on the way to the third key. *Instead of:* a memory sequence of lit runes, which is recall rather than logic.
- **2026-12-13 — The Runic Gate is the boss gate; the seal guards the caverns.** *Why:* the reference puts the Ancient Runic Gate before the stairs to the arena, and the keys open the boss gate in every mission; the puzzle then has to gate something on the way: the caverns, as the reference's path runs from the courtyard into them. *Instead of:* a second lock on the boss gate.
- **2026-12-13 — A checkpoint in the courtyard.** *Why:* the reference's legend shows a "Player Spawn / Checkpoint" pad there, and the map is large: a player who falls at the boss walks back from the courtyard, not from the outpost.
- **2026-12-13 — The vault and its exit portal end the run.** *Why:* the reference shows a "Reward Vault & Exit Portal" behind the arena; the completion view waits for the portal (or 120 s) so the vault is part of the ending, with a chest that pays. *Instead of:* the completion view 2.5 s after the boss falls, as in Missions 1 and 2.
- **2026-12-13 — A bright night look of its own.** *Why:* the reference shows glowing crystals on a dark ground; the first twilight look (clock 19.2, exposure 0.35) was too dark to read the stud map, so it took the Battle Arena's bright night (clock 0.3, exposure 0.75) with a lilac haze.
- **2026-12-13 — The builder becomes a shared module.** The helpers that built this map moved into `MapBuilder.luau`, which Mission 2's script uses too; the key chest and the gate barrier come from `ServerStorage.Spellsmith.MissionKit`. *Why:* Mission 2 was rebuilt in this map's style ([[mission-2-map]]), and one builder keeps the two the same. *Instead of:* a copy of the helpers in each script.

## Open questions

- The owner has not yet seen the map; the zones' detail (more props, more relief) may want a pass after their review ([[open-questions]]).

## Related

[[missions]] · [[mission-3-enemies]] · [[crystalline-spore-behemoth]] · [[studded-map-pack]] · [[level-structure]] · [[feedback-2026-12-13-mission-3-crystal-spore-grotto]]
