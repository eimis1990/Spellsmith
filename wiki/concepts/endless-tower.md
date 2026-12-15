---
type: concept
tags: [map, enemies, progression, combat, balance]
aliases: [Endless tower, Tower, Infinite map, Stages, Stage, Private enemies, Tag and hide, Owned enemies, Owner, Jump stone, Tower Stone, Lap, Highest Stage, TowerService, TowerController, TowerStages]
updated: 2026-12-15
reviewed: true
---
# Endless tower

The single-player mode in front of the spawn, the owner's "infinite map" of 2026-12-15 ([[feedback-2026-12-15-endless-tower-coop-gear]]): a chain of thirty octagonal arenas north of the [[lobby]]'s bridge ([[tower-map]]), one stage each, a boss every tenth, endless because stage 31 is arena 1 again, stronger. Every player walks the same arenas but meets only their own enemies: a tower enemy belongs to one player, fights and pays only them, and is taken out of every other client's world. Clearing a stage turns the gate ahead green for that player; their highest cleared stage is saved, is kept through a rebirth and has its own leaderboard. It is also the new first minute: a new player's first fight is Stage 1's three Green Slimes, seconds after spawning ([[onboarding]]).

## Current design

Code: `Config.Tower` and `Config.Funnel` (`Config.luau`), `TowerStages.luau` (the stages as data, server and client), `TowerService.luau` (each player's stage, on lobby servers), `TowerController.luau` (what one client sees: gates, the stage bar, Stage 1's runes, the jump stone's list, other wizards' enemies removed), ownership in `EnemyService.luau`, private casts in `SpellService/init.luau` and `Targets.luau`, `Progression.towerClear`, `takeRune` and `funnel` (`ProgressionService.luau`), the map's marks in `CastZones.luau`, the map itself `studio/build_tower.luau` ([[tower-map]]). Checks: `studio/check_tower.luau` (edit mode, "ok: tower") and `studio/check_casts.luau`'s "owner:", "first minute:" and "tower:" sections.

**Stages** (`TowerStages`, over `Config.Tower`)

| Stages | Arenas' look | Enemies drawn from | Boss (stage 10, 20, 30) |
|---|---|---|---|
| 1 to 10 | Forest: grass, a dirt path, brown rock | [[green-slime]], [[frost-slime]], [[armored-golem]] | [[crystal-guardian]] |
| 11 to 20 | Mire: marsh, mossy rock | [[venom-spitter]], [[spore-shaman]], [[mire-brute]] | [[mycelium-overlord]] |
| 21 to 30 | Grotto: cave floor, a violet path, cave rock | [[crystal-crawler]], [[spore-stalker]], [[crystal-wing-bat]] | [[crystalline-spore-behemoth]] |
| 31 on | Arena ((n − 1) mod 30) + 1 again: lap 1, 2, ... | as that arena | as that arena |

| Number | Value | Meaning |
|---|---|---|
| `mix` | {3,0,0} {3,1,0} {2,2,0} {3,2,0} {3,1,1} {2,2,1} {3,2,1} {2,3,1} {2,2,2} | how many of the theme's first, second and third enemy stages 1 to 9 of each ten hold; stage 1 is three Green Slimes |
| `bossMinions` | 3 | a boss stage: the boss in the middle and three of the theme's first enemy |
| `maxEnemies` | 8 | the most a player's stage holds at once, the boss and its summons included (a summons is skipped at the cap: `EnemyService.ownedCap`). A first guess: the trial at full load on a phone has not been run |
| `growth` | 0.03 | strength(n) = 1 + 0.03 × (n − 1): stage 10 is ×1.27, 30 ×1.87, 60 ×2.77. It multiplies an enemy's health, every hit it deals, and its coins and XP |
| `clear` | coins 20 + 5n, XP 10 + 5n, ×5 on a boss stage | a stage's first clear (above the player's best): stage 1 pays 25 and 15, stage 10 350 and 300 |
| `beat` | 1.2 s | from walking into a stage to its enemies appearing |
| `ring`, `aggro`, `bossAggro` | 16, 36, 48 studs | the regulars stand on a ring round the arena's middle, the first nearest the way in; how far they and the boss see |
| `open` | `math.huge` | the highest stage that can be entered (10 during the build, while stages 11 to 30 waited) |
| `firstRunes`, `runeSpacing`, `runeReach` | Frost, Burst, Chain; 10; 4 studs | Stage 1's runes ([[onboarding]]) |
| `stoneReach`, `coverBeyond` | 14, 200 studs | how near the jump stone a jump is obeyed; a move farther than this is behind the travel screen |

**Playing** (`TowerService`, every 0.2 s for each living player, on lobby servers only: `Mission.isMissionServer()` is false)

- A player's stage is lap × 30 + the arena they stand in (`CastZones.towerArena`: arena i's slot runs from gate i to gate i + 1). The lap is 0 again once they are out of the tower.
- **Into an arena whose stage is unlocked** (stage ≤ best + 1): their enemies go, `TowerStage` is set, and after the beat the stage's enemies appear for them at its strength. A boss that sleeps until a mission's gate seals (the Behemoth) is woken at once.
- **Clearing**: the last enemy that is not a summons falls. Leftover summons go, `TowerCleared` is set, the client's bar says "Clear", and a stage above their best becomes their best and pays its clear reward (`Progression.towerClear`). A cleared stage entered again, from either side, brings its enemies again: a stuck player replays for coins.
- **Leaving**: out of every arena, Leave on the bar, dying and leaving the game all remove their enemies at once. A fallen player's next character comes back inside the gate of the arena they fell in, in the same lap, and the stage starts over.
- **A locked stage** (only a client that cheats its gate gets there): nothing spawns; the player is put back inside the gate if they came from the arena before it, else at the tower's entrance.
- **The lap**: the strip behind gate 31, with this lap's stage 30 cleared, starts the next lap's first stage in arena 1 (stage 31, ×1.9). Without it the player is put back into arena 30.
- **The jump stone** (by the bridge's south end): its prompt opens a list of the stages a player may jump to, their next one and every boss stage they have beaten (`TowerStages.jumps`); the server obeys a jump only from within 14 studs of the stone, to one of those stages.
- **Moves**: a move farther than 200 studs is behind the travel screen (`Fx "travel"`, quick: no least time, `LoadingScreen.luau`); the place there streams in first. Only a player's newest move lands, and while one is on its way the tick leaves them alone.
- **The first minute**: while a player's best is 0, Stage 1's three slimes stand waiting in arena 1 for them, the first thing a new player sees across the bridge; walking in, they are that stage's. Once Stage 1's rune is owed, arena 1 brings them no enemies and the three runes float in its middle ([[onboarding]]).
- **Saved** (`ProgressionService`): `tower = { best, rune }`, `best` the highest stage cleared, `rune` "owed" or "taken"; a save without it starts at 0. A rebirth keeps it ([[rebirths]]).
- **Rewards**: an enemy pays its coins and XP times its strength (`Progression.onDefeat`); a first clear pays the clear reward. Essence, the gear screen's material, comes with that project.

**Private enemies** ("A: tag and hide", the owner's choice)

- An enemy spawned with an owner (`EnemyService.spawn(type, pos, { ownerId, strength })`; its model's `Owner` attribute is set before it is parented) chases, hurts, slows and pays only its owner, is hit only by their spells (`EnemyService.damage` gives 0 to anyone else; `Targets` only offers a caster the shared enemies and their own), alarms and heals only enemies of the same owner, and its summons are its owner's. Every event it sends (death, telegraphs, shots, hazards, heals, summons, burns' numbers, the Behemoth's roar) goes to its owner's client alone (`send` in `EnemyService.luau`).
- A mission's calls (`clear`, `banishMinions`, `healBosses`, `awaken`, the peace after a boss falls) leave owned enemies alone, and `MissionService`'s `anyBossAlive` counts only shared ones, because in Studio a run shares the lobby's server.
- **On other clients** `TowerController` destroys every enemy model whose `Owner` is someone else's, those there at the start and each as it arrives (and as it streams in again), so no other client's cursor, aim, target lock, boss bar or animator meets one.
- **Collisions**: an owned enemy's parts are in the collision group `TowerEnemy`, which collides with the map but not with `Wizards` (every part of every character, set in `Main.server.luau`) or itself. On a lobby server wizards pass through each other too, so nobody blocks a gate.
- **Spells**: a cast made while `TowerStage` is set is private: its effects (the cast, its bolts, hits and every behavior's event) go to the caster alone; every other client gets `{ player, element, behavior, pose = true }` and plays only the wizard's casting gesture.
- **Other wizards** in the tower (their `TowerStage` set) are drawn half see-through on this client (`LocalTransparencyModifier` 0.5), as "in their own run".

**What one client sees** (`TowerController`)

- Each gate shows its stage number on both faces ("Stage n", this lap's) and "BOSS" on every tenth; up to the player's best plus one it is green and open (0.62 transparent, not solid on this client), past it red and solid (0.38). The server never trusts it.
- The stage bar (`SpellsmithTower`, a `PlaceBar` under the minimap, like a run's): "Stage n  ·  k left", then "Stage n  ·  Clear", and Leave (two clicks). The goals panel steps aside while it shows ([[hud-and-spellbook]]).
- Stage 1's runes, while one is owed: three floating icons (Frost, Burst, Chain) over glowing rings in arena 1's middle, 10 studs apart, bobbing, for this player alone.
- The jump stone's list: "Stage n" rows, "Stage n  ·  Boss" for a boss stage, and Close.
- The music: the lobby's track, all the way north ([[audio]]).

**Highest Stage**: a third leaderboard, the middle of the three along the lobby's south wall ([[player-stats]]): "HIGHEST STAGE", from `data.tower.best`, `SpellsmithStage_v1`.

**The funnel** (`Config.Funnel`, `Progression.funnel`): nine steps logged once each per player to Roblox's onboarding funnel (`AnalyticsService:LogOnboardingFunnelStepEvent`): Joined, First cast, First kill, Stage 1 cleared, Rune picked, Spell forged (a spell with an earned rune), Stage 2, 5 and 10 cleared. Only players whose first visit comes after it are counted (`funnel.on` in the save). Roblox records it on live servers only; in Studio the client hears each step (`Fx "funnel"`) for the checks. Read on the Creator Hub's analytics, under Funnels.

**Checked in Studio playtests on 2026-12-15** (Windows, one player, desktop; saving off or on a throwaway key): the edit-mode check "ok: tower", and `check_spells` "ok: 1020 spells"; `check_casts`' "owner:" (4), "first minute:" (5), "tower:" (9), "progression" (13), "tutorial:" (6) and "hud:" (2) sections, ALL PASS; no server or client errors mentioning Spellsmith. By hand: a new player's three slimes waiting in arena 1, killed with six Fireballs from the client (each event reached the caster), level 2, the three runes, Burst taken, the forge ending the tutorial; Stage 2's three Green Slimes and a Frost Slime at 36 health; a locked stage 3 putting the player back at the entrance; a fall restarting stage 1 inside its gate; Leave; the jump stone; stage 10's Crystal Guardian at 1,270 health with three minions, never more than six at once. A stranger's enemy (owner −1) made on the server never appeared on the client. Not checked: two players at once (the fade, two wizards' private fights side by side), a phone, a published server, the full load of 20 players with 8 enemies each, the funnel on Roblox's dashboard.

## Decisions

- **2026-12-15 — Thirty stages at launch, with the three bosses the game has at 10, 20 and 30; after 30 the arenas repeat, stronger.** *Why:* seven new bosses before any real player has tried the tower is the costliest part to get wrong ([[feedback-2026-12-15-endless-tower-coop-gear]]). *Instead of:* the owner's first thought of ten bosses and 100 stages at once, which stays the aim for later updates.
- **2026-12-15 — Private enemies by tagging the server's enemies with an owner and taking them out of other clients' worlds.** *Why:* every enemy type and boss keeps its behaviour, and missions and the arena keep the same code. The owner's choice, "A: tag and hide". *Instead of:* numbers on the server with models built on each player's device (the fallback if the trial fails), a shared corridor with respawning enemies, a private server for each player, or side-by-side lanes.
- **2026-12-15 — One strength multiplier for health, hits, coins and XP: 1 + 0.03 × (n − 1).** *Why:* one number to tune, and a stronger stage always pays more. Claude's call. *Instead of:* separate curves.
- **2026-12-15 — Removed, not hidden, on other clients.** A stranger's enemy is destroyed on each client that is not its owner's. *Why:* nothing that walks the enemies (cursor, aim, lock, boss bar, animator) needs to know about owners; a model that streams in again is removed again. In the playtests a removed model never came back and raised no error. *Instead of:* hiding it in place (`LocalTransparencyModifier`, `CanQuery` off), the plan's fallback.
- **2026-12-15 — Owned enemies collide with the map only; wizards pass through each other on a lobby server.** *Why:* one player's fight must never block another's, and nobody should block a gate or a counter. Claude's call, approved with the design. *Instead of:* the game's single collision group.
- **2026-12-15 — The arenas are octagons 96 across, 104 apart, joined by necks two tiles (16 studs) wide.** *Why:* the owner's sketch is a chain of octagons meeting at narrow waists; the tile grid gives necks of 16 or 32, and a boss (12 across) passes 16. *Instead of:* the plan's first guesses, pitch 120 and necks 20 wide ([[tower-map]]).
- **2026-12-15 — The cap of 8 enemies a player stands as a first guess.** *Why:* the trial at full load needs a published private copy and a real phone, the owner's steps (the plan's Task 2); until then 8 is the design's number. *Instead of:* building on a lower cap untested.
- **2026-12-15 — Only the newest move lands.** A covered move waits for the screen and for the place to stream in; a later one (Leave, then a jump) cancels it, and while one is on its way the tick does not judge where the player stands. *Why:* the checks found a Leave's late move pulling a player back from the jump stone, and a locked stage's put-back cancelling itself every tick. *Instead of:* `MissionService`'s move, which cannot be cancelled.
- **2026-12-15 — Leave does nothing outside the tower.** *Why:* it is on the stage bar only; a stray one would move a player in the lobby to the tower's entrance.
- **2026-12-15 — A rebirth keeps the tower's progress.** *Why:* a rebirth resets only the level and XP (and trims the carried items); a reborn wizard keeps their wand, coins and stage. Claude's call, approved with the design ([[rebirths]]).

## Open questions

- Is a cap of 8 light enough for 20 players on a phone? The trial at full load (the plan's Task 2) is the owner's to run ([[open-questions]]).
- Two wizards in the same arena have not been tried: the fade, each one's private fight, no damage numbers crossing.
- The seven further bosses and stages 31 to 100 with their own arenas: later updates.

## Related

[[tower-map]] · [[onboarding]] · [[lobby]] · [[enemy-behavior]] · [[progression]] · [[rebirths]] · [[player-stats]] · [[hud-and-spellbook]] · [[architecture]] · [[feedback-2026-12-15-endless-tower-coop-gear]] · [[feedback-2026-12-15-new-lobby-layout]] · [[open-questions]]
