---
type: concept
tags: [map, progression, combat, ui, architecture]
aliases: [Missions, Mission run, Run, Loading screen, Cutscene, Cinematic, Mission complete, Completion view, Objective, Teleport, Place split]
updated: 2026-12-10
reviewed: true
---
# Missions

A mission is a run with a beginning and an end. The lobby's portal takes a player there behind a loading screen, a short cinematic shows what lies ahead, the mission's enemies are there once and stay defeated, and reaching the goal brings up a completion view and the trip back to the lobby. The first mission is [[mission-1-forest-path]]; its goal is to defeat the [[crystal-guardian]]. How the places are laid out is on [[level-structure]].

## Current design

Code: `MissionService.luau` (the run, the trip, the goal), `Config.Missions`, `Config.LobbyPlace` and `Config.missionHere` in `Config.luau`; on the client `MissionController.luau` (the trip's sequence, the objective panel, the completion view), `LoadingScreen.luau` and `Cutscene.luau`.

**A run, step by step**

| Step | What happens |
|---|---|
| 1. The portal | A player with a wand or staff steps into the lobby's portal ([[lobby]]). The portal sounds and flares, and the server starts the trip |
| 2. Loading screen | The mission's wallpaper covers the view in 0.35 s, with "MISSION 1", the mission's name, its goal, and a gold progress line. 0.8 s after the trip starts, the server begins the run and puts the player at the trail head. The screen stays for at least 2.6 s |
| 3. Cinematic | Three shots of what lies ahead, about 10 s, between black bars. Any key, click or tap skips it. The HUD is hidden and the player cannot move or cast meanwhile |
| 4. The run | The mission's enemies spawned when the run began: one per marker (15 in Mission 1 Option B). A defeated enemy is gone for the rest of the run. Two Golden Key chests (`KeyBox1` in the West Ice Cavern Alcove, guarded by 3 Frost Slimes tagged `GuardKey = 1`; `KeyBox2` in the fully enclosed single-doorway East Sunken Reliquary, guarded by 2 Armored Golems tagged `GuardKey = 2`) are encased in shimmering magical `Ward` spheres and floor rings that refuse opening until all of that chest's guardians are defeated (shattering with sound and VFX on the final guardian's fall). Pressing `E` on an unwarded chest plays an unlock chime, bursts golden sparkles, and flies a non-fullscreen Golden Key directly from the chest into its engraved square key slot under the Mission parchment with a lock-in chime and slot flash. At `2 / 2` keys, Objective 1 changes to "Unlock the Boss Gate (E)"; walking to the Boss Gate and pressing `E` triggers the **Gate Opening Cutscene** as the golden barrier dissolves (`"locked"` → `"opening"` → `"open"`). Stepping past the open gate into the Crystal Guardian Court triggers the **Gate Sealing Cutscene** looking back as crimson-violet bars slam shut behind the player (`"sealing"` → `"sealed"`) so they must fight the boss. The compass ribbon switches to the mission number, and the parchment objective panel below the top-right minimap and wallet lists both objectives, "Enemies defeated N / 15", and two right-aligned engraved key slots underneath |
| 5. Falling | A player who dies comes back at the trail head after Roblox's respawn time, with everything they defeated and keys collected kept. A boss that is still standing is back at full health, and if the boss arena gate was sealed with no players left inside, it reopens so the player can walk back in |
| 6. The goal | When the Crystal Guardian falls the run is complete: all boss-summoned minions immediately dissolve (`Enemy.banishMinions()`) and remaining enemies stand down (`Enemy.setPeaceful(true)`) so no attack or telegraph can harm the player after victory. 2.5 s later the completion view opens |
| 7. Completion | A hand-painted storybook parchment & bronze-walnut frame crowned with a winged amethyst crest (`HUDArt.missionCompletePanel`) displays "Mission Complete!", the time, enemies defeated, coins from enemies (coin icon + number, no "coins" label), XP, and a highlighted golden completion bonus band: 150 the first time, 50 after ([[progression]]). Controls lock while open; the ornate gold "Return to Lobby" button (`HUDArt.missionCompleteButton`) goes back, and the view returns automatically after 20 s |
| 8. Back | The lobby's wallpaper covers the view, the player is put on the lobby's spawn, and the run ends: what was still standing is removed. The next trip through the portal starts a new run with every enemy back |

- **Leaving early**: "Leave" on the objective panel, clicked twice within 3 s, goes back to the lobby the same way, without the bonus.
- **Joining the game** shows the same loading screen with the lobby's wallpaper (in a mission's own place, the mission's) until the game's images and the player's progress have loaded, at least 1.5 s.
- The trail head is 27 studs from the nearest slime, outside its territory, so nothing attacks during the cinematic.
- The Guardian's summoned slimes are not counted in the tally. They pay coins and XP like any slime.

**The trip: one place today, a place per mission next** (the owner's choice of 2026-12-08, "staged real split")

| | Today, and always in Studio | Once the mission has its own place |
|---|---|---|
| When | `Config.Missions[1].place` is 0, or the game runs in Studio, where teleports cannot run | `place` is the mission place's id and the game runs live |
| Into the mission | The server moves the player to the trail head inside the place | The lobby saves the player's progress and teleports them to a reserved server of the mission's place (`TeleportService:TeleportAsync` with `ShouldReserveServer`) |
| The run | Belongs to the server: players who enter while it is going join it and share its enemies | Belongs to that server's one player: a solo run |
| Back | The server moves the player to the lobby's spawn | The mission's server saves and teleports them to the lobby's place (`Config.LobbyPlace`) |
| Loading screen | The game's own, for at least 2.6 s | The same screen, handed to the engine with `SetTeleportGui`, its line creeping; the place that is reached shows its own when it starts |

Everything else is the same code in both: the run, the goal, the cinematic, the completion view. Only the real teleport has never run.

**To switch the real split on** (the owner's part, not done)

1. Add a place to the experience and publish a copy of the current place to it: it then holds the mission's map, the libraries and the scripts.
2. Put that place's id in `Config.Missions[1].place`, get `src/` into both places, and publish both.
3. Play the trip in the Roblox client: Studio cannot run it.

Both places then hold both maps; each uses only its own half. Trimming each place to its own map is a later step that changes no code.

**The loading screen**

A full-screen painted wallpaper of the place being loaded, dark towards the bottom, with a small heading, the place's name in gold, one line of text and the progress line with "Loading N%". The line shows whichever is further behind: the share of the game's images that have loaded, or the share of the least time the screen stays up. The mission's screen names the goal first, then cycles tips; the lobby's cycles tips. On a touch screen the tip about the Spellbook leaves out its key, "(B)", as the HUD's banner does. The wallpapers are on [[gui-art]].

**The cinematics** (Mission 1 Option B, `Cutscene.luau`)

| Cinematic | Shots & seconds | The camera | Captions |
|---|---|---|---|
| Arrival | 3 shots (~10.8 s) | Arrival Glade to Blossom Crossroads; sweep across West/East wings toward the Boss Gate; push toward the Crystal Guardian in its court | "MISSION 1" · "Forest Path"; "Find two Golden Keys and unlock the Boss Gate"; "YOUR GOAL" · "Defeat the Crystal Guardian" |
| Boss Gate opening (`playGateOpen`) | 2 shots (~3.5 s) | Low heroic angle on the Rune-Stone Bridge watching the golden barrier rise and dissolve at 0.85 s (`unlock` chime + golden burst), then gliding through the archway to reveal the Crystal Guardian | "BOSS GATE" · "The Seal Breaks!"; "CRYSTAL GUARDIAN COURT" · "Enter the arena to face the Guardian" |
| Boss Gate sealing (`playGateSeal`) | 1 shot (~2.1 s) | Inside the Boss Arena looking back South at the Boss Gate behind the player as crimson-violet bars slam shut from above at 0.45 s (`slam` SFX + shockwave + camera shake) | "NO ESCAPE" · "The Boss Gate Seals Shut!" |

All three cinematics share `Cutscene.luau`'s letterboxed runner: they hide the HUD and objective panel, lock player controls, dip to black at each end, and can be skipped with any key, click or tap after a 0.35 s grace window. The Crystal Guardian's 44-stud aggro radius sits safely beyond the arena doorway threshold (50 studs from the boss), so the player is not attacked during the closing cutscene.

**Checked in Studio playtests on 2026-12-08** (one player, desktop): the join screen gone within 5 s, with only the dummy standing; the trip in (the screen up at 0.5 s, the player at the trail head and 14 enemies by 1.8 s, the cinematic from 3.4 s as the screen lifts); the mission's and the lobby's loading screens by eye, the lobby's with its line at 62%; the cinematic's captions, the HUD hidden during it, a key and a click skipping it; the objective panel; dying and coming back at the trail head with the Guardian healed from 32 to 60; the completion view by eye, with 150 coins the first time and 50 the second; the automatic return after 20 s and the Leave button; a second and a third run each starting with 14 enemies; no errors from the game's scripts on client or server. The Guardian had 60 health for these runs, restored afterwards. The three shots' paths were checked to be clear of parts, with the Guardian in sight all through the third, and each was looked at as a still in Edit mode, where no enemies stand. Not checked: a real teleport in either direction, the cinematic at full length by eye, a full fight with the real Guardian, phones, two players sharing a run.

## Decisions

- **2026-12-08 — A mission is a run with a goal.** Enemies spawn once when a run begins and never respawn; defeating the boss completes it. *Why:* the owner: "enemies not just respawns forever... we should need to reach some goal there and then get mission completed view" ([[feedback-2026-12-08-mission-run-loading-cutscene]]). *Instead of:* a standing world whose enemies come back after a few seconds.
- **2026-12-08 — The goal is the boss, and completion follows by itself.** The view opens 2.5 s after the Guardian falls. *Why:* the mission already builds up to the Guardian, and the end gate behind it leads nowhere while Mission 2 does not exist. Claude's call. *Instead of:* walking through an opened end gate, which stays the plan for when a next mission exists ([[level-structure]]).
- **2026-12-08 — Staged real split.** Build the trip so it works inside one place, with the real teleport to a solo server in the same code, switched on by a place id. *Why:* the owner's choice among three: teleports cannot run in Studio, so the whole trip stays testable there, and the real one needs only a place and a published build from the owner. *Instead of:* staying in one place with no teleport code, or two places at once, each with only its own map, where the trip could no longer be tried in Studio at all.
- **2026-12-08 — Fall, and come back at the mission's start with progress kept.** The boss heals. *Why:* the owner's choice among three. *Instead of:* "Mission failed" and back to the lobby, or three checkpoints along the trail.
- **2026-12-08 — A completion bonus: 150 coins the first time, 50 after.** *Why:* a run's enemies pay the same every time; the first clear should feel like more, and a repeat should still be worth the walk. Claude's call; first guesses ([[progression]]).
- **2026-12-08 — The loading screen stays at least 2.6 s on a trip and 1.5 s on joining.** *Why:* inside one place nothing needs loading, and a screen that flashes by reads as a glitch; the owner asked for a wallpaper and a progress line. *Instead of:* showing it only as long as loading takes.
- **2026-12-08 — The cinematic is skippable and client-side.** *Why:* a player on their fifth run should not sit through it, and a camera move concerns nobody else. *Instead of:* a cinematic the server times.
- **2026-12-08 — The run's state is on the server, shown through attributes.** `Mission` on the player, `MissionDefeated` and `MissionTotal` on the workspace. *Why:* the client only draws; attributes replicate by themselves.
- **2026-12-10 — Exploration keys unlock the Boss Gate, which seals on arena entry.** Mission 1 places 2 Golden Key loot boxes (`KeyBox1` west, `KeyBox2` east; `E` prompt) replicated via `MissionKeys` and `MissionKeysTotal`, with `BossGateState` (`"locked"` → `"open"` at 2 keys → `"sealed"` once a player enters `BossGate`'s `ArenaMin`..`ArenaMax` bounds, reopening on boss defeat or solo respawn). *Why:* the owner wanted exploration rewarded rather than running straight to the boss, and wanted players committed to the fight inside a larger boss arena. *Instead of:* an unlocked straight corridor where players can kite out of the boss court. Refined on 2026-12-10 by guardian wards and manual gate unlock cutscenes below.
- **2026-12-10 — Guardian-warded key chests and single-entrance Sunken Reliquary.** Both Golden Key chests now carry visible shimmering `ForceField` `Ward` domes + glowing floor rune rings and require defeating their tagged guardians (`GuardKey = 1`: 3 Frost Slimes at Frozen Brook Bridge & Ice Cavern Arch; `GuardKey = 2`: 2 Armored Golems at the Sunken Reliquary doorway & dais) before `E` will open them (`shatter` SFX + VFX burst when the final guardian falls). The Sunken Reliquary walls were closed flush on North, East, and South leaving a single Golem-guarded West doorway. *Why:* owner playtest feedback that it was possible to walk around the back of the Golems and grab `KeyBox2` without defeating them. *Instead of:* relying only on enemy aggro without physical walls or chest wards.
- **2026-12-10 — Manual Boss Gate unlock (`E`) with opening and closing cutscenes.** Collecting `2 / 2` keys no longer opens the Boss Gate remotely; it switches the Boss Gate's eye-level prompt to `"Unlock Boss Gate"` (`E`). Pressing `E` runs `Cutscene.playGateOpen` (`~3.5 s`, golden barrier dissolves upward into sparkles) and entering the Boss Arena runs `Cutscene.playGateSeal` (`~2.1 s`, looking back as crimson-violet bars slam shut behind the player's back while `Wall.CanCollide` locks immediately). *Why:* owner requested coming to the gate, pressing `E` to unlock with an opening cutscene, and seeing a cutscene when the gate closes behind their back. *Instead of:* remote auto-opening from across the map with only a toast.
- **2026-12-10 — Banish minions and halt enemy attacks on boss defeat; illustrated storybook Mission Complete UI.** Immediately upon boss death, `EnemyService.banishMinions()` dissolves all boss-summoned slimes with a death puff (no extra rewards) and `EnemyService.setPeaceful(true)` halts all enemy chasing, melee attacks, and in-flight telegraphs (reset when the next run starts). Replaced the legacy dark-purple `frame_window` completion modal with bespoke hand-painted storybook parchment/walnut/amethyst-crest panel (`HUDArt.missionCompletePanel`) and carved gold return button (`HUDArt.missionCompleteButton`), displaying coin icons + numbers (no redundant `"coins"` text) and locking controls while open. *Why:* owner reported summoned minions attacking and killing players while reading the Mission Complete screen, and requested illustrated Mission Complete UI matching the rest of Spellsmith's HUD theme. *Instead of:* leaving minions alive during victory or keeping the legacy flat purple dialog.

- **2026-12-09 — Place the objective under the compass.** The mission goal, tally and Leave action travel together. *Why:* navigation stays visible while following the run objective. *Instead of:* drawing both panels in the same corner.

## Open questions

- The real teleport is untested and waits for the owner's place ([[open-questions]]).
- While players share a run (one place, live), someone who enters after the Guardian fell is told to try again in a moment.
- A mission select map for when there is more than one mission ([[hud-and-spellbook]]).
- Whether a repeat run should be harder or pay differently.

## Related

[[level-structure]] · [[mission-1-forest-path]] · [[crystal-guardian]] · [[enemy-behavior]] · [[progression]] · [[lobby]] · [[hud-and-spellbook]] · [[gui-art]] · [[architecture]]
