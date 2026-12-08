---
type: concept
tags: [architecture, workflow]
aliases: [Architecture, Modules, Client and server, Remotes, Workflow]
updated: 2026-12-08
reviewed: true
---
# Architecture

How the code is organised, what the server and client each own, and how code, map and decisions are kept in this repo.

## Current design

**Modules**

| Location in the place | Repo path | Module | Role |
|---|---|---|---|
| ReplicatedStorage.Spellsmith | `src/ReplicatedStorage/Spellsmith` | `Config` | Balance and progression settings, the ten wands and staffs with their prices and bonuses, and the shared rules `Config.item`, `Config.carryLimit` and `Config.cooldown` ([[equipment]]) |
| | | `SpellDefinitions` | Data for all runes |
| | | `SpellFactory` | Derives a spell's name and stats from its three runes |
| | | `CastZones` | Whether a character may cast where it stands: in the lobby only on the training ground, from attributes on `Map.Lobby`; used by the client and `SpellService` ([[combat-and-controls]]) |
| | | `Remotes` (folder) | The RemoteEvents listed below |
| ServerScriptService.Spellsmith | `src/ServerScriptService/Spellsmith` | `Main` | Wires remotes and the services' hooks, spawns enemies, puts the wand or staff in hand (`hold`), starts the portal |
| | | `Salesmen` (Script) | Loops the R15 idle on each tagged salesman and attaches Browse shop ("Wands & Staffs") to the Wand Merchant ([[lobby]]) |
| | | `SpellService` | Validates casts, runs behaviors and modifiers |
| | | `EnemyService` | Enemy types, AI, damage, statuses; clearing the enemies at the end of a run and healing a boss |
| | | `MissionService` | A mission run: the trip in and back (inside the place, or a teleport once a mission has its own place), spawning the mission's enemies once, the goal, completion, respawning at the mission's start ([[missions]]) |
| | | `ProgressionService` | Each player's progress: unlocks, XP and levels, coins, the owned wands and staffs with the spells stored in each, what is carried and in hand, the tutorial step; mana and cooldowns; buying, equipping and swapping; loading and saving in a DataStore ([[progression]], [[equipment]]) |
| | | `PortalService` | The lobby portal's trigger: lets a player with a wand or staff through, plays the portal's sound for them and its flare for everyone (`portalFlash`), and hands them to `MissionService` |
| ServerStorage.Spellsmith | `src/ServerStorage/Spellsmith` | `Kit` | Builds the original kit from `KitData` and clones Lantern Court templates for map scripts ([[asset-kit]]); at run time `EnemyService` builds the training dummy's look with it |
| | | `ForestEnemyLibrary`, `EnemyImportData` | Assemble the four Forest Path rigs from the owner’s Roblox model IDs and the Blender joint manifest ([[animated-forest-path-enemies-2026-12-08]]) |
| | | `WandDisplay` | Populates the counter wand rack and the staff mounts on the back wall from `ServerStorage.Spellsmith.Wands` ([[wand-upgrades]]) and `ServerStorage.Spellsmith.Staffs` ([[wizard-staffs]]). The Edit-mode staff installer reads the GLB material and pivot manifest in `StaffImportData` |
| StarterPlayerScripts.Spellsmith | `src/StarterPlayerScripts/Spellsmith` | `EnemyAnimation` (LocalScript) | Blends the streamed enemy rigs’ joints and slime deformation from motion and server attack timestamps |
| StarterPlayerScripts.Spellsmith | `src/StarterPlayerScripts/Spellsmith` | `WandIdle` (LocalScript) | Drives tagged joints from server time. Wands use a six-second cycle for turns, orbits and hover. Staff diamonds use the joint’s eight-second `LoopSeconds` value |
| StarterPlayerScripts.Spellsmith | `src/StarterPlayerScripts/Spellsmith/SpellsmithClient` | `init.client` | Input, prediction, wiring |
| | | `SpellEffectsController` | All visuals and sound effects |
| | | `PortalEffects` | The lobby portal's turning swirl, light and particles, and its flash when someone steps through; runs only near the portal ([[mission-gate]]) |
| | | `CastGestures` | The casting gestures: arm and hand poses blended over the character's animations ([[combat-and-controls]]) |
| | | `AimIndicator` | The magic circle where an area spell will land and the projectile crosshair ([[combat-and-controls]]) |
| | | `MarketController`, `MarketView`, `WandPreview` | The Wands & Staffs shop: the merchant prompt, the full-screen layout, interactive views of the display's meshes, and the Buy and Equip requests. It draws coins, ownership and the item in hand from the state the server sends and decides nothing itself ([[equipment]]). It creates the viewport cameras while open. |
| | | `ItemReveal` | The item reveal: a bought wand or staff presented in the middle of the screen over a spinning sunburst, then put away into the hotbar; it hides the game's other screens meanwhile ([[item-reveal]]) |
| | | `GuideArrows` | The tutorial's line of flowing chevrons, from the player along the route to the place to go, and its hovering arrow, for the step the server's state names ([[onboarding]]) |
| | | `MissionController`, `LoadingScreen`, `Cutscene` | The client's side of a mission run: the loading screen with its wallpaper and progress line, the arrival cinematic, the objective panel and the completion view ([[missions]]) |
| | | `MusicController` | The lobby and Mission 1 music, crossfaded by where the player is ([[audio]]) |
| | | `AudioAssets` | Generated list of the uploaded audio: the sound sheet with each sound's region, and the music. Never edit by hand ([[audio]]) |
| | | `HUDController` | HUD |
| | | `SpellbookController` | Forging window |
| | | `UIKit` | Shared UI helpers and theme |
| | | `UIAssets` | Generated list of the GUI images on Roblox, with sizes and 9-slice margins ([[gui-art]]). Never edit by hand |

**Who owns what**

- Server: spell ownership, cast validation, mana, cooldowns, hits and damage, statuses, enemies, progression, coins, what a player owns, carries and holds, the tutorial step, saving.
- Client: input, HUD, spellbook, camera effects, cast feedback, visuals and audio.
- The client sends only intent: which slot, where it aimed, which runes to save, which item to buy or equip, a swap. The server never accepts a damage value, an unlock, a price or a coin amount from a client, and checks every argument's type: a request it cannot read is ignored.
- The services do not require each other in a circle. `Main` joins them through hooks: `Enemy.onDefeat`, `Enemy.onDeath` and `Enemy.defense`, `Progression.onGear` (the item in hand changed), `Portal.refusal` and `Portal.onUse`. `MissionService` requires `EnemyService` and `ProgressionService` directly; nothing requires it back.

**Remotes**

| Direction | Events |
|---|---|
| Client to server | `Ready`, `Cast`, `SaveSpell`, `TestSpell`, `DevUnlockAll`, `Gear` (an action and an item id: `buy`, `equip`, `swap`; in Studio also `devReset` and `devCoins`), `Mission` (`leave`) |
| Server to client | `State` (snapshot of a player's progress: runes, defeats, level and XP, coins, owned items with their spells, the carried ids, which is in hand, the carry limit, the tutorial step), `Unlock` (rune discovered), `Fx` (anything to draw or play) |

`Fx` carries a kind and data: cast (with the caster, element and behavior, for other players' gestures), projectile (with the caster, so the ball can leave their wand's tip), projectileEnd, burst, vortex, vortexEnd, chain, hits, death, telegraph, portal (sent only to the player the portal moved), portalFlash (sent to every client when the portal moves a player, with that player), and four sent only to the player they concern: coins (an amount and where the enemy fell), levelUp (the level, and the carry limit if it rose), bought (the item, which the client presents with the item reveal), notice (a short message, such as the portal refusing a player without a wand), travel (a trip is starting: to a mission or the lobby, and whether by teleport), travelFailed, and missionComplete (the run's time, defeats, coins, XP and bonus). The run's state reaches clients as attributes: `Mission` on the player, `MissionDefeated` and `MissionTotal` on the workspace.

**Performance limits**

Caps on targets, vortexes and modifier impacts ([[spell-system]]); mana computed on demand instead of ticking; enemy AI at 0.15 s; one frame loop for spell effects and a separate simulation callback for nearby enemy rigs; damage numbers batched per impact.

**Where things live**

- Players' progress is in the DataStore `SpellsmithPlayer_v1` ([[progression]]). The place has Studio access to API services on, so a Studio playtest reads and writes the same saves as the live game: finish a test with the shop's "DEV: reset progress" when the next player should be new.
- The game runs from a Roblox Studio place, which is not in the repo. Decided on 2026-12-07, not built: the game becomes one experience of several places, the lobby as the start place and a place for each mission, with players moved between them by `TeleportService` ([[level-structure]]).
- `src/` is the code of record and must equal the scripts in the place. `tools/studio_bridge.py` serves the repo to Studio on localhost: `studio/export_scripts.luau` copies Studio to `src/`, and `studio/import_scripts.luau` copies `src/` into Studio. Rojo (`default.project.json`) can do the second job too. Where Studio blocks the bridge, `tools/push_src.py <studio id>` does the import through the Studio MCP instead and then checks the place against `src/` (`--check` only checks). The RemoteEvents are not scripts: a new one is added to `default.project.json` and created by hand in the place's `Remotes` folder (`Gear` and `Mission` on 2026-12-08).
- The world (lobby and Mission 1) is generated by `studio/build_map.luau` from the [[asset-kit]] ([[level-structure]]). Its root is `workspace.Map`; spells raycast against it and the client finds the forge prompt in it. The script also creates the "Studs" MaterialVariant in `MaterialService` ([[art-style]]), and gives the lobby portal's invisible `PortalTrigger` the attributes `Mission` and `Arrival`, which `PortalService` reads, and `Map.Lobby` the attributes `NoCastMin`, `NoCastMax`, `CastCentre` and `CastRadius`, which `CastZones` reads ([[lobby]]).
- The world is built mainly from the Lantern Court library, which exists only in the Studio place (`ServerStorage.Spellsmith.LanternCourt`); Rojo is told to leave it alone. `Kit.build` places its models and `Kit.tree` composes trees from its tree parts. The box kit is defined in `assets/kit/kit.py`; the lobby uses it for the mission gate, the market stalls and its dressing ([[asset-kit]]). Beside Lantern Court, `ServerStorage.Spellsmith.MissionGate` holds the [[mission-gate]]'s pieces and `ServerStorage.Spellsmith.TrainingGround` the [[training-ground]]'s, both generated from the repo by `studio/build_kit_libraries.luau`; Rojo leaves them alone too. `ServerStorage.Spellsmith.StuddedPack` holds the pieces of the owner's bought map pack ([[studded-map-pack]]): like Lantern Court it exists only in the place, and its licence forbids putting it in the repo. `studio/build_map.luau` stops if it is missing; `studio/export_scripts.luau` copies only scripts, so it never writes the pack's pieces to `src/`. `ServerStorage.Spellsmith.VFXSource` holds the effects copied from the owner's two VFX places, and `ReplicatedStorage.SpellsmithVFX` the library that `studio/build_vfx.luau` builds from them for the items, the spells and the status effects ([[vfx-library]]); both exist only in the place, and the library sits beside `ReplicatedStorage.Spellsmith` because Rojo mirrors that folder from `src/`. `Kit`'s data is the `KitData` ModuleScript with one child module per category, generated by `kit.py`, because Studio refuses a script source of 200,000 characters or more.
- The place itself is the only copy of Studio-made assets. It has been published to Roblox and has Team Create on: on 2026-12-07 the Windows PC opened it from the cloud, and saving in Studio writes a new place version to Roblox (the Mission 1 rebuild is version 9; the GUI rebuild, with its uploaded images in use, is version 13; the lobby build with the stud texture is version 17; the casting gestures, aim markers and generated audio are version 20; the training ground library and the lobby's redesigned spawn area with the training ground in place are version 25; the small classic studs are version 27; the map pack's lobby (stream, bridge, paths, stairs, trees, with the pack's pieces in `ServerStorage.Spellsmith.StuddedPack`), the lobby wall, the markets facing their path and casting only on the training ground are version 38; the training ground at the owner's size, the high wall behind the gate and the glowing portal are version 45).
- `studio/build_wands.luau` loads the owner’s five Roblox model assets in Edit mode, restores their materials and rigs, and populates an existing market rack. `studio/build_map.luau` uses the same placement helper on rebuilds. The source IDs and run instructions are on [[wand-upgrades]].
- The GUI art is made by the scripts in `tools/ui_art/` (fal.ai, then cut-out and upload); the images live on Roblox and their working files in the git-ignored `assets/ui/` ([[gui-art]]).
- The aim circle and crosshair images are made by `tools/vfx/aim_textures.py`, working files in the git-ignored `assets/vfx/` ([[combat-and-controls]]). Sound effects and music are made by the scripts in `tools/audio/` (fal.ai, Blender for the music loops, upload through the Studio MCP), working files in the git-ignored `assets/audio/` ([[audio]]).
- Decisions live in this wiki; the rules for keeping it current are in `AGENTS.md`.

## Decisions

- **2026-12-07 — Server-authoritative with client prediction.** *Why:* the brief; responsive feel without trusting clients.
- **2026-12-07 — Fewer modules than the brief's example list.** Combat and status logic are inside `EnemyService`, and the three rune tables are in one `SpellDefinitions`. *Why:* they only act on enemy records and are small. Split when players can be spell targets or the files grow.
- **2026-12-07 — One `Fx` event for all visuals.** *Why:* one place to see everything the server tells clients to draw.
- **2026-12-07 — Session-only data.** *Why:* allowed by the brief; persistence is a later step.
- **2026-12-07 — Streaming turned off.** *Why:* the map is small, and client code can assume everything is loaded.
- **2026-12-07 — Code, map script and wiki in a public GitHub repo; no binary assets.** *Why:* the owner wants code, logic and decisions tracked, not large files.
- **2026-12-07 — `src/` mirrors Studio, in Rojo layout.** *Why:* the game was built directly in Studio, so the repo follows it; Rojo layout keeps the option of working from files. Live Rojo sync is untested.
- **2026-12-07 — The world root is `workspace.Map`, not `workspace.Arena`.** *Why:* it now holds a lobby and missions. Two code references changed with it (spell raycasts, forge prompt lookup).
- **2026-12-07 — Asset libraries made in Studio stay out of git.** Owner's instruction. `.gitignore` excludes `assets/kit/lantern_court/`, and `default.project.json` sets `$ignoreUnknownInstances` on `ServerStorage.Spellsmith` so Rojo never deletes them. *Instead of:* committing the library's 3.2 MB of Rojo model files.
- **2026-12-08 — A checksum check for when the bridge is blocked.** In the Team Create place, Studio's Assistant HTTP allowlist refused requests to the bridge (`127.0.0.1:34873`). `studio/script_checksums.luau` lists every script's size and FNV-1a checksum without HTTP, and `tools/compare_scripts.py` compares that list with `src/`. *Why:* agents must still be able to prove the place and the repo match. The real fix is adding the bridge's address to that place's allowlist (`AGENTS.md`).
- **2026-12-07 — A local bridge for both directions between the repo and Studio.** *Why:* generated files such as KitData are too large to paste, and Rojo live sync needs a click in Studio that agents cannot make. *Instead of:* relying on Rojo alone.
- **2026-12-07 — Commands documented for Windows as well as macOS.** Work continues on a second PC running Windows, where `python3` is only a Microsoft Store shortcut and Blender installs under Program Files. `AGENTS.md`, the README, `assets/kit/kit.py` and [[asset-kit]] give both forms. *Why:* the commands were written on a Mac and did not run as written on Windows. *Instead of:* a wrapper script, which is more than two commands need.
- **2026-12-07 — GUI images are generated, uploaded to Roblox, and listed in a generated module.** `UIAssets.luau` is written by `tools/ui_art/build_assets_module.py`; the PNGs stay out of git. *Why:* the GUI follows the owner's concepts with real art, and the repo holds no binary assets. *Instead of:* committing the images.
- **2026-12-07 — Design wiki in the Karpathy LLM-wiki pattern, with agent rules in `AGENTS.md`.** *Why:* the owner wants every decision tracked and every AI tool on every machine reminded to keep it current.
- **2026-12-08 — The portal's effect runs on each client.** `PortalEffects` builds and animates it locally, and the server's only part is the `portalFlash` event. *Why:* effects never decide gameplay, and turning 116 parts every frame on the server would replicate them to every client for nothing ([[mission-gate]]). *Instead of:* a server script animating the gate.
- **2026-12-07 — The portal is a touch trigger handled on the server.** `PortalService` listens to `PortalTrigger.Touched`, finds the player from the character, and moves them to the trigger's `Arrival`, with a 2 s cooldown per player. *Why:* the server decides where a player goes, with no remote for a client to fake, and the same trigger can call `TeleportService` once the places split. *Instead of:* a ProximityPrompt, an extra key press the reference's walk-in portal does not have.
- **2026-12-07 — Audio is generated, uploaded to Roblox, and listed in a generated module.** `AudioAssets.luau` is written by `tools/audio/build_audio_module.py`; the audio files stay out of git. *Why:* the same rule as the GUI images: the repo holds no binary assets. *Instead of:* committing the files.
- **2026-12-08 — The VFX packs live only in the place too.** The copied effects stay in `ServerStorage.Spellsmith.VFXSource`; the repo holds `studio/build_vfx.luau`, which only chooses and tunes them. *Why:* the packs' origin and licences are not recorded and the repo is public ([[vfx-library]]). *Instead of:* committing them as model files.
- **2026-12-07 — Bought assets live only in the place.** The map pack's pieces are kept in `ServerStorage.Spellsmith.StuddedPack`, never in git, and so are the scripts that copied them in. *Why:* the pack's licence forbids redistribution and the repo is public ([[studded-map-pack]]). *Instead of:* committing them as Rojo model files like a generated library.

- **2026-12-08 — Progress is saved in a DataStore, loaded on join and saved on leave, on close and every 120 s.** A load that fails leaves the player unsaved for that session. No session lock. *Why:* coins and bought items must outlast a visit ([[progression]]). *Known ceiling:* two servers holding the same player, which the split into places will make possible.
- **2026-12-08 — `tools/push_src.py` imports `src/` through the Studio MCP.** It runs `studio/import_scripts.luau` with the file list written into the code: every path, and the source of each script that differs from the place, in batches of 150,000 characters. It compares checksums before and after. `tools/ui_art/studio_mcp.py` now finds Studio's MCP program on macOS as well as Windows. *Why:* the Team Create place's HTTP allowlist still blocks the bridge on the Mac, and copying 17 changed scripts by hand through the MCP's edit tools is slow and error-prone. *Instead of:* waiting for the allowlist, which remains the simpler fix.
- **2026-12-08 — `studio/import_scripts.luau` keeps a script that has children when it only needs a folder.** It used to replace `Kit` and `KitData` with folders on the way to their child modules and rebuild them from their `init` files; with `KitData/init.luau` sorting between its siblings, the last replacement left `KitData` a folder without its source. Found when the first push emptied `Kit`; both were restored from `src/` and the checksums match. *Instead of:* depending on the order the files arrive in.

- **2026-12-08 — One trip, two transports.** `MissionService` moves a player inside the place or teleports them to the mission's place, by `Config.Missions[n].place` and whether the game runs in Studio; the run, the loading screen, the cinematic and the completion are the same either way. *Why:* teleports cannot run in Studio, and the owner chose a split that stays testable there ([[missions]]). *Instead of:* separate code for the one-place game and the split one.
- **2026-12-08 — A place knows which mission it is by its place id.** `Config.missionHere()` compares `game.PlaceId` with the missions' places, on server and client alike. *Why:* it needs no setting inside the place and no message from the server before the first screen.

## Open questions

- Rojo live sync and rebuilding the place on a new machine have not been tried. See [[open-questions]].
- Splitting into places ([[level-structure]]): the trip, the save before a teleport and the solo reserved server are written and untested ([[missions]]). Still to do when the owner adds the place: getting `src/` into every place, each place's own map script, the Lantern Court library in each, and a lock on saves ([[progression]]). Teleports do not run in Studio playtests, so they are tested in the published experience.

## Related

[[spell-system]] · [[asset-kit]] · [[gui-art]] · [[audio]] · [[vfx-library]] · [[combat-and-controls]] · [[level-structure]] · [[open-questions]]
