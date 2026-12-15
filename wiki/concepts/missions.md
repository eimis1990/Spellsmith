---
type: concept
tags: [map, progression, combat, ui, architecture]
aliases: [Missions, Mission run, Run, Loading screen, Cutscene, Cinematic, Mission complete, Completion view, Objective, Teleport, Place split]
updated: 2026-12-14
reviewed: true
---
# Missions

A mission is a run with a beginning and an end. The lobby's portal takes a player there behind a loading screen, a short cinematic shows what lies ahead, the mission's enemies are there once and stay defeated, and reaching the goal brings up a completion view and the trip back to the lobby. The first mission is [[mission-1-forest-path]]; its goal is to defeat the [[crystal-guardian]]. How the places are laid out is on [[level-structure]].

## Current design

Code: `MissionService.luau` (the run, the trip, the goal), `Config.Missions`, `Config.LobbyPlace` and `Config.missionHere` in `Config.luau`; on the client `MissionController.luau` (the trip's sequence, the mission's bar, the completion view), `PlaceBar.luau` (the bar's look and its Leave), `LoadingScreen.luau` and `Cutscene.luau`.

**A run, step by step**

| Step | What happens |
|---|---|
| 1. The portal | A player with a wand or staff steps into the lobby's portal ([[lobby]]). The portal sounds and flares, and the server starts the trip |
| 2. Loading screen | The mission's wallpaper covers the view in 0.35 s, with "MISSION 1", the mission's name, its goal, and a gold progress line. 0.8 s after the trip starts, the server begins the run, streams the trail head to the player and puts them there. The screen stays for at least 5 s (`Config.LoadingMinSeconds`, since 2026-12-12; 2.6 s before), and on until the player has been moved and the ground under them has streamed in (at most 15 s more) |
| 3. Cinematic | Three shots of what lies ahead, about 10 s, between black bars. Any key, click or tap skips it. The HUD is hidden and the player cannot move or cast meanwhile |
| 4. The run | The mission's enemies spawned when the run began: one per marker, 14 in Mission 1. A defeated enemy is gone for the rest of the run. The compass ribbon switches to the mission number. Below the top-right minimap and wallet, a slim parchment bar shows only the mission's name and Leave (since 2026-12-14), with a slot for each of the mission's Golden Keys under it, filled as keys are found ([[hud-and-spellbook]]). Until 2026-12-14 a tall objective panel there also showed "MISSION 1", the key and boss objectives and "Enemies defeated N / 14"; the loading screen and Mission Select still say the goal |
| 5. Falling | A player who dies comes back at the trail head after Roblox's respawn time, with everything they defeated still defeated. A boss that is still standing is back at full health |
| 6. The goal | When the Crystal Guardian falls the run is complete. 2.5 s later the completion view opens |
| 7. Completion | "Mission Complete!" with the time, enemies defeated, coins and XP from enemies, and the completion bonus: 150 coins the first time, 50 after ([[progression]]). "Return to the lobby" goes back; so does the view by itself after 20 s |
| 8. Back | The lobby's wallpaper covers the view, the player is put on the lobby's spawn, and the run ends: what was still standing is removed. The next trip through the portal starts a new run with every enemy back |

- **Leaving early**: "Leave" on the mission's bar, clicked twice within 3 s (the first click turns it to "Confirm?"), goes back to the lobby the same way, without the bonus.
- **Joining the game** shows the same loading screen with the lobby's wallpaper (in a mission's own place, the mission's) until the game's images and the player's progress have loaded and the ground under the player has streamed in, at least 5 s (1.5 s until 2026-12-12). On a mission's own server it also waits for the player to be at the trail head, since a character first appears on the lobby's spawn there.
- The trail head is 27 studs from the nearest slime, outside its territory, so nothing attacks during the cinematic.
- The Guardian's summoned slimes are not counted among the run's enemies (`MissionDefeated` of `MissionTotal`, which the completion view reports). They pay coins and XP like any slime.

**The trip: a private server per run** (since 2026-12-12; the owner: "it should be individual mission per player", [[feedback-2026-12-12-multiplayer-fixes]])

| | On a live server | In Studio, where teleports cannot run |
|---|---|---|
| Into the mission | The lobby saves the player's progress and teleports them alone to a new reserved server (`TeleportService:TeleportAsync` with `ShouldReserveServer`): of the mission's own place when `Config.Missions[n].place` is set, else of this same place, whose copy of the mission map is then theirs. The teleport data carries the mission and the lobby server's `JobId` | The server moves the player to the trail head inside the place |
| The mission server | A reserved server with no private-server owner (`game.PrivateServerId ~= ""`, `PrivateServerOwnerId == 0`) is a mission server: its player's join data names the mission, it sets the workspace's `MissionServer` attribute, and the run starts as the player arrives. The client knows from its own teleport data (`Config.missionHere`) | |
| The run | One player's alone: nobody else can join a reserved server, so a friend who enters the portal gets a run of their own | Belongs to the server: players who enter while it is going join it and share its enemies |
| Back | The mission server saves and teleports them to the lobby server they came from (`ServerInstanceId`), so friends who came together find each other again; if that server is closed or full (`TeleportInitFailed`), to any lobby server | The server moves the player to the lobby's spawn |
| Loading screen | The same screen, handed to the engine with `SetTeleportGui`, its line creeping; the server that is reached shows its own when it starts | The game's own, for at least 5 s |

Everything else is the same code in both: the run, the goal, the cinematic, the completion view. Code: `MissionService.luau` (`isSplit`, `teleport`, `RESERVED`, `cameFrom`) and `Config.missionHere`.

**Not yet tried live** (Studio cannot teleport): the trip in either direction, two friends entering the portal one after the other, and the way back to the same lobby server. A reserved server of the lobby's place holds the whole place, lobby included; its player only ever sees the mission. Giving a mission a place of its own, trimmed to its map, still works by setting `place` and changes nothing else.

**The look of a run** (sky and lighting)

While a player's `Mission` attribute names a mission whose `Config.Missions` entry has a `look`, that player's client swaps the place's own sky and lighting (the lobby's) for the mission's: its sky (six skybox faces, sun and moon sizes), Lighting properties, an Atmosphere and the `Grade` colour correction. When the attribute clears, the place's own come back. Only the player's own `Lighting` changes, since the lobby and the missions still share one place. Code: `MissionLook.luau` on the client (`MissionSky.luau` until later the same day, sky only). The numbers are on [[art-style]].

| Where | Look |
|---|---|
| 1 Forest Path | `look`: the forest afternoon with its lilac haze, under the "Scandinavian Cliff Sky" (Creator Store 131901020859521): blue sky with tall white clouds |
| 2 Whispering Mire | `look` (since 2026-12-13): "Simple Sunset Sky" (Creator Store 82796424171704; a pink and orange sunset under a starry violet top, no sun or moon) and dusk light (clock 17.3, brightness 2.1, exposure −0.15, warm top colour shift), a light lilac haze (atmosphere density 0.3, haze 1.5), a touch of contrast in the grade; the mushrooms, lamps, pools and the enemies' glow show against it |
| 3 Crystal Spore Grotto | `look` (since 2026-12-13): the Battle Arena's purple starry sky ("Purple Space Sky Galaxy Night Skybox Stars Dark HD", 138820118883293) and bright night (clock 0.3, brightness 3, exposure 0.75), a lilac haze; the map's crystals and mushrooms glow |
| Lobby | the place's own: the owner's pink-lilac light and fog under the "Strawberry Cream Cloudlight Sky" (112182890716234), set by `build_map.luau` |

Checked in Studio playtests on 2026-12-11 by setting and clearing the `Mission` attribute from the server: the sky, clock, ambient, haze and grade switched both ways and back to the lobby's exactly, looked at upwards in both states. Not checked: a full trip through the portal.

**Mission 1's map** is `Map.Mission1B` at x 3000, made in Studio; the first map, built by `build_map.luau`, was deleted on 2026-12-11 ([[mission-1-forest-path]]). A new player's first Mission 1 trip gets a step-by-step guide after the cinematic ([[onboarding]]). Its river (the map pack's river pieces: a snow river down x 2872 from z −2904 to −3160, round a corner and east along z −3192 past the Boss Gate to x 3192, under the Snow Bridge and the Rune Bridge) has been Roblox Terrain water since 2026-12-11, like the lobby's stream: `studio/terrain_water.luau` turned its 21 blue slabs into water, surface 0.8 below the ground, and a player wades in it; the Terrain water's look is the place's, so the snow river is the same blue as the rest.

**Tidied on 2026-12-11** by `studio/mission1_tidy.luau` (run once in Edit mode; it refuses a second run): the dirt and snow paths lost every loose stone and board (parts under 4 studs across), and the cobble paths only their pebbles (under 1.5; their cobblestones, 1.8 across, are the surface). The first run took the cobblestones too; the 12 cobble pieces were put back from the pack's copy, without pebbles. The low stone wall along the river's near bank was moved 2.9 studs back (z −3179.2 to −3182.1) to line up with the Rune Bridge's end posts, and short joint pieces cut from the same wall and cliff models close the gaps between the bridge posts, the walls either side and the Boss Gate's cliffs (x 2988 to 2989.5 and 3010.5 to 3012; cliffs 2984 to 2987.5 and 3012.5 to 3016).

**The Boss Gate's barrier** (`MissionService.setBossGate`): while locked its bars are solid gold (SmoothPlastic, 236, 178, 62) with a softly glowing field behind them (Neon, transparency 0.78); sealed behind the player, the bars glow crimson (Neon). Until 2026-12-11 the locked bars were glaring yellow Neon.

**Golden Keys and the Boss Gate** (built in Studio, synced into `src/` on 2026-12-11): each mission's map has key chests (`KeyBoxes`, each with a `KeyIndex`) and a `BossGate` whose `ArenaMin`/`ArenaMax` attributes mark the boss arena. A chest whose guards (markers with that `GuardKey`) are still standing is warded, and its prompt names them ("Guarded Chest (2 Spore Shamans left)"; "guards" for a mix, since 2026-12-13); opened, it gives a key. With all the mission's keys, E at the gate plays the opening cinematic and the barrier lifts; stepping into the arena seals it behind the player with the sealing cinematic. Enemies stand down once the boss falls and its summoned minions vanish. Code: `MissionService.luau` (`setBossGate`, `refreshBoxVisual`, `guardWord`).

**Mission 3, the Crystal Spore Grotto** (since 2026-12-13; `Config.Missions[3]`: folder `Mission3`, 3 Golden Keys, objective "Defeat the Crystalline Spore Behemoth", 450 coins the first time and 180 after, `vaultCoins` 100, `chests` naming the key chests in the toasts, a `look` of its own). Its map is built by `studio/build_mission3.luau` ([[mission-3-map]]); its enemies are on [[mission-3-enemies]]; its boss, the [[crystalline-spore-behemoth]], sleeps until the gate seals. Three things are new with it, and work for any mission whose map has them (`MissionService.luau`):

| What | In the map | What happens |
|---|---|---|
| Checkpoints | `Checkpoints`, pads (Mission 3: one, in the courtyard) | A player on the run within 7 studs of a pad comes back there when they fall (`run.respawn`, used by `arrival(player)`), instead of at the trail head; the pad lights and a toast says "Checkpoint reached" (`Fx` `checkpoint`) |
| Catch boxes | `VoidCatches`, invisible boxes with a `Return` point | A player inside one (fallen into Mission 3's chasm) is put back at its `Return`, 12 damage the poorer, with a notice |
| A Reward Vault | `Vault`: `Barrier`, `Chest`, `ExitPortal` with a `Trigger` | When the boss falls, the barrier fades and the toast says so (`vaultOpen`); the chest pays `vaultCoins` once to each player (`Progression.treasure`, `vaultLooted`); stepping into the portal's trigger sends that player's completion view (`Mission.finish`), which comes by itself 120 s after the boss falls (`VAULT_WAIT`); without a vault it comes after 2.5 s, as before |
| A puzzle | `PrismPuzzle` (`PrismPuzzle.luau`) | Set up afresh each run; its prompts work for players on the run; solved, it fires `prismSolved` (a short cinematic and a toast); the first visit to its `Area` toasts what to do (`prismIntro`) |

The seal also wakes a sleeping boss: `AWAKEN_AT` (2.1 s) after the gate seals, as its cinematic reaches the boss, the server calls `EnemyService.awaken` ([[crystalline-spore-behemoth]]).

**Mission 2, the Whispering Mire** (`Config.Missions[2]`: folder `Mission2`, 3 Golden Keys, objective "Defeat the Mycelium Overlord" since 2026-12-13 ("Explore Whispering Mire" before), 300 coins the first time and 120 after). Its map, zones and 20 enemies are on [[mission-2-map]]; its enemies on [[mission-2-enemies]]; its boss, the [[mycelium-overlord]], completes it. Its map is generated by `studio/build_mission2.luau` since 2026-12-13, and it has a sunset look of its own (above).

**Mission Select and the Battle Arena** (since 2026-12-12): on a lobby server the portal always opens Mission Select, "Choose Your Path" (until then only when there was more than one mission). Since 2026-12-13 it is a larger scroll card, 760 wide and 560 to 720 tall as the screen allows (its frame 9-sliced, so only the plain middle stretches; scaled 0.5 to 1.05 to fit), with a scrolling list under the title: the [[battle-arena]] first, in lilac, with how many of its 10 places are taken and a Fight button, then each mission. Each row is 104 tall, with its place's loading picture, its badge, its name, its goal and its button; a row under the pointer lights up. A soft fade at the list's foot shows while more lies below; on a short screen (a phone) the card is shorter and the list scrolls further, so the text keeps its size. The arena is not a run: it stays in the lobby's server, shared by its players, and its trip is a move inside the place on live servers too. Code: `MissionController.showMissionSelect`, `MissionService.portalUsed`.

**The loading screen**

A full-screen painted wallpaper of the place being loaded, dark towards the bottom, with a small heading, the place's name in gold, one line of text and the progress line with "Loading N%". The line shows whichever is further behind: the share of the game's images that have loaded, or the share of the least time the screen stays up. The mission's screen names the goal first, then cycles tips; the lobby's cycles tips. On a touch screen the tip about the Spellbook leaves out its key, "(B)". Since 2026-12-12 every screen stays up at least 5 s (`Config.LoadingMinSeconds`), on joining and on every trip, and the wallpaper drifts slowly closer (to 107 % over that time); after the least time the line waits at 95 % for the world round the player to stream in, at most 15 s more ([[architecture]]). Each place has its own wallpaper, all four painted anew on 2026-12-12 with Nano Banana 3: the lobby, Mission 1, Mission 2 (its first; until then its screen stopped on "unknown UI image") and the Battle Arena; a mission without one would show the lobby's. The wallpapers are on [[gui-art]].

**The cinematic** (Mission 1)

| Shot | Seconds | The camera | Caption |
|---|---:|---|---|
| 1 | 3.6 | A low glide down the trail from the trail head towards the fork, over the first slimes | "MISSION 1" · "Forest Path" |
| 2 | 3.0 | Past the frost glade to the ruins | "An old forest, full of slimes and worse" |
| 3 | 3.8 | A push in along the trail towards the Guardian, seen in its court between the court's piers | "YOUR GOAL" · "Defeat the Crystal Guardian" |

Shots are cuts; the first comes up as the loading screen lifts, and the last dips to black and back to the player. The shots are camera points in `Cutscene.luau`, taken from `studio/build_map.luau`; a mission without shots has no cinematic.

**The cinematics of Mission 2** (`Cutscene.luau`, from M2 = (6000, 0, −3000))

| When | Shots | Captions |
|---|---|---|
| Arrival | down the trail to the hub; over the wings; towards the sanctum | "MISSION 2" · "Whispering Mire"; "Explore three elevated mire wings for 3 Golden Keys"; "THE SANCTUM" · the objective |
| The gate opens (E with three keys) | in on the gate as the barrier lifts (the unlock sound and a gold burst 0.42 s in); through the open arch to the dais (since 2026-12-13 it starts in front of the arch, not inside it) | "IRON-VINE BOSS GATE" · "The Threefold Seal Breaks!"; "MYCELIUM OVERLORD SANCTUM" · "Step onto the high sanctum" |
| The gate seals (a player steps into the sanctum) | back at the gate as it slams (a shake); since 2026-12-13 a push in on the Overlord as it roars, 3.2 s | "NO ESCAPE" · "The Sanctum Gate Seals Shut!"; "MYCELIUM OVERLORD" · "Lord of the Whispering Mire" |

**The cinematics of Mission 3** (`Cutscene.luau`, from M3 = (9000, 0, −3000))

| When | Shots | Captions |
|---|---|---|
| Arrival | from the arrival pad up the outpost's path over the marsh; a high sweep from over the quarry to over the caverns; a push over the courtyard towards the arena and the sleeping Behemoth | "MISSION 3" · "Crystal Spore Grotto"; "Find three Golden Keys: in the marsh, the quarry and the crystal caverns"; "THE GROTTO'S HEART" · the objective |
| The Prism Seal breaks | on the caverns' door as the beam strikes it (an unlock, a shatter and a violet burst) | "THE PRISM SEAL BREAKS" · "The Crystal Caverns lie open" |
| The gate opens (E with three keys) | in on the Runic Gate as the barrier lifts; through it up the grand stairs to the arena | "ANCIENT RUNIC GATE" · "The Threefold Seal Breaks!"; "THE BEHEMOTH'S ARENA" · "Climb the stairs, if you dare" |
| The gate seals (a player passes it) | back at the gate as it slams, 2.1 s; low on the sleeping Behemoth as its eyes and heart ignite, 2.6 s; close and low as it rises and roars and spikes burst round it, 2.4 s (a shake); wide as it raises its fists and slams the arena, 2.7 s (a heavier shake) | "NO ESCAPE" · "The Runic Gate Seals Shut!"; "Something stirs at the heart of the grotto..."; "CRYSTALLINE SPORE BEHEMOTH" · "Colossus of the Crystal Spore Grotto"; "Shatter its crystal heart!" |

Unlike Mission 2's, the boss's part is the server's (`EnemyService.wake`): every player sees it, and the cinematic's cues only shake the camera with the roar and the slam (`SEAL_SHAKES`). All of Mission 3's cinematics were watched in playtests (recorded), the arrival's last shot and sweep as stills.

The roar is played on the client that watches: the cinematic sets the boss's `Action` to Roar locally (`EnemyAnimation` poses it), with a violet burst, a deep boom and a shake; the server's next action takes over. Its camera points were checked as stills in Edit mode with the Overlord on its dais, and the whole seal cinematic recorded in a playtest (the event fired from the server). Mission 1's cinematics are unchanged.

**Checked in Studio playtests on 2026-12-12** (one player, desktop): the Mission 1 trip's screen up 5.57 s and 5.55 s with the new wallpaper and "Forest Path", the player at the trail head with Mission 1 streamed in (53,032 parts on the client, 12 before: its two chests); the arena trip's 5.55 s with its wallpaper; the way back to the lobby. Not checked: joining on a live server, a mission's own server, a slow connection.

**Checked in Studio playtests on 2026-12-08** (one player, desktop): the join screen gone within 5 s, with only the dummy standing; the trip in (the screen up at 0.5 s, the player at the trail head and 14 enemies by 1.8 s, the cinematic from 3.4 s as the screen lifts); the mission's and the lobby's loading screens by eye, the lobby's with its line at 62%; the cinematic's captions, the HUD hidden during it, a key and a click skipping it; the objective panel; dying and coming back at the trail head with the Guardian healed from 32 to 60; the completion view by eye, with 150 coins the first time and 50 the second; the automatic return after 20 s and the Leave button; a second and a third run each starting with 14 enemies; no errors from the game's scripts on client or server. The Guardian had 60 health for these runs, restored afterwards. The three shots' paths were checked to be clear of parts, with the Guardian in sight all through the third, and each was looked at as a still in Edit mode, where no enemies stand. Not checked: a real teleport in either direction, the cinematic at full length by eye, a full fight with the real Guardian, phones, two players sharing a run.

## Decisions

- **2026-12-08 — A mission is a run with a goal.** Enemies spawn once when a run begins and never respawn; defeating the boss completes it. *Why:* the owner: "enemies not just respawns forever... we should need to reach some goal there and then get mission completed view" ([[feedback-2026-12-08-mission-run-loading-cutscene]]). *Instead of:* a standing world whose enemies come back after a few seconds.
- **2026-12-08 — The goal is the boss, and completion follows by itself.** The view opens 2.5 s after the Guardian falls. *Why:* the mission already builds up to the Guardian, and the end gate behind it leads nowhere while Mission 2 does not exist. Claude's call. *Instead of:* walking through an opened end gate, which stays the plan for when a next mission exists ([[level-structure]]).
- **2026-12-08 — Staged real split.** *Superseded on 2026-12-12 by "Every live run is one player's, in a reserved server of this place" below.* Build the trip so it works inside one place, with the real teleport to a solo server in the same code, switched on by a place id. *Why:* the owner's choice among three: teleports cannot run in Studio, so the whole trip stays testable there, and the real one needs only a place and a published build from the owner. *Instead of:* staying in one place with no teleport code, or two places at once, each with only its own map, where the trip could no longer be tried in Studio at all.
- **2026-12-08 — Fall, and come back at the mission's start with progress kept.** The boss heals. *Why:* the owner's choice among three. *Instead of:* "Mission failed" and back to the lobby, or three checkpoints along the trail.
- **2026-12-08 — A completion bonus: 150 coins the first time, 50 after.** *Why:* a run's enemies pay the same every time; the first clear should feel like more, and a repeat should still be worth the walk. Claude's call; first guesses ([[progression]]).
- **2026-12-08 — The loading screen stays at least 2.6 s on a trip and 1.5 s on joining.** *Why:* inside one place nothing needs loading, and a screen that flashes by reads as a glitch; the owner asked for a wallpaper and a progress line. *Instead of:* showing it only as long as loading takes. Superseded on 2026-12-12 by "Every loading screen stays at least 5 s, and until the world has streamed in" below.
- **2026-12-08 — The cinematic is skippable and client-side.** *Why:* a player on their fifth run should not sit through it, and a camera move concerns nobody else. *Instead of:* a cinematic the server times.
- **2026-12-08 — The run's state is on the server, shown through attributes.** `Mission` on the player, `MissionDefeated` and `MissionTotal` on the workspace. *Why:* the client only draws; attributes replicate by themselves.

- **2026-12-09 — Place the objective under the compass.** *What it shows superseded on 2026-12-14 by "The run's panel becomes a bar" below; the place stays.* The mission goal, tally and Leave action travel together. *Why:* navigation stays visible while following the run objective. *Instead of:* drawing both panels in the same corner.
- **2026-12-11 — Mission 1 gets its own sky, switched on the client.** The "Scandinavian Cliff Sky" shows during a Mission 1 run; the lobby keeps its forest sky. The sky's face ids are data in `Config.Missions[1].sky`. *Why:* the owner asked for this sky in Mission 1, and while both share a place, one `Lighting` sky would change the lobby too; data in `Config` keeps it reproducible from the repo. *Instead of:* replacing the place's only sky, or keeping the inserted Sky only in the place.
- **2026-12-11 — A mission's whole look, not just its sky, is swapped in on the client.** `Config.Missions[n].look` holds sky, lighting, atmosphere and grade. *Why:* the owner gave the lobby its own lighting the same day; Mission 1 keeps the forest light it was built under. *Instead of:* a sky only, which would have put Mission 1 under the lobby's pink light.
- **2026-12-11 — Mission 1's river is Terrain water.** *Why:* the owner: "put a real roblox river inside this mission 1 map too", as in the lobby. Mission1B is made in Studio, so the change is a script of its own (`studio/terrain_water.luau`) rather than part of `build_map.luau`. *Instead of:* the map pack's blue stud slabs.

- **2026-12-11 — Mission 1's paths are clean and its bridge walls and gate are joined.** *Why:* the owner: "remove those rocks and other pieces from our path and fix that smaller wall on both sides of the bridge … not connected with a bridge"; "make boss gates a bit nicer and cleaner also connect with the walls on both sides of it". A one-off script, as Mission1B is made in Studio. *Instead of:* rebuilding the river bank.
- **2026-12-11 — The locked Boss Gate's bars are gold, not neon.** *Why:* "nicer and cleaner": the neon bars glared over the whole gate. *Instead of:* the yellow Neon bars.
- **2026-12-12 — Every live run is one player's, in a reserved server of this place.** The portal on a live server always teleports the player alone to a new reserved server, of the mission's own place if it has one, else of the same place; the way back returns them to the lobby server they came from. *Why:* the owner joined Mission 1 after a friend and landed in the friend's run: "it should be individual mission per player". A reserved server of the same place needs no new place to publish, so it works with the one place the game has today. *Instead of:* waiting for a separate mission place (the 2026-12-08 plan), or copies of the mission map per player inside one server, which would need the map, its Terrain river, the cutscene's camera points and every enemy moved per copy.
- **2026-12-12 — Mission Select always opens on a lobby server, with the Battle Arena last.** *Why:* the owner asked for an extra choice at the portal to go to the arena ([[feedback-2026-12-12-battle-arena]]). *Instead of:* a portal of its own for the arena. *The arena's place in the list superseded on 2026-12-13 by "Mission Select: larger, scrolling, the arena first".*

- **2026-12-13 — Mission 2's seal cinematic ends on its boss.** A second shot shows the Mycelium Overlord roaring, with its name and title. *Why:* the owner: "make sure we show cut scene for boss like we do for mission 1 boss"; the gate's cinematics never showed the boss. Cues in `Cutscene.playSequence` (`cues`) play the roar on the shot it comes into view. *Instead of:* the gate shots alone ([[mycelium-overlord]]).
- **2026-12-13 — Mission 3: checkpoints, catch boxes, a vault and a puzzle, as map features any mission can use.** *Why:* the owner's Mission 3 reference shows a checkpoint, a reward vault and exit portal, and asked for a puzzle; reading them from the map's folders keeps `MissionService` one script for all missions. *Instead of:* code written for Mission 3 alone.
- **2026-12-13 — With a vault, completion waits for the exit portal.** *Why:* the reference ends the mission at the vault's portal; the completion view still comes by itself after 120 s, so nobody is left in an empty run. *Instead of:* the completion view 2.5 s after the boss falls.
- **2026-12-13 — Mission 3's boss wakes on the server, on the seal cinematic's cue.** *Why:* the owner wanted the boss to "show how strong he is" in its cinematic; on the server everyone sees it, and it cannot attack while the cinematic plays. *Instead of:* Mission 2's roar on the watching client.
- **2026-12-13 — Mission 2's goal is its boss.** The objective "Explore Whispering Mire" became "Defeat the Mycelium Overlord". *Why:* the mission now has its boss, and the run completes when it falls, as Mission 1's does. *Instead of:* an exploration goal with nothing to complete it.
- **2026-12-12 — Every loading screen stays at least 5 s, and until the world has streamed in.** Superseding "The loading screen stays at least 2.6 s on a trip and 1.5 s on joining" (2026-12-08). *Why:* the owner: "Make sure loading screen loads at least 5s"; with instance streaming on, the time also lets the place round the player arrive before the screen lifts ([[feedback-2026-12-12-onboarding-and-goals]]). *Instead of:* the shorter times, which with streaming could lift the screen over a world still arriving.
- **2026-12-13 — Mission 2 gets a sunset look.** `Config.Missions[2].look`. *Why:* the owner, with the map's rebuild: "choose a good sky and lighting to match the map"; dusk shows the mire's glow ([[mission-2-map]]). *Instead of:* the lobby's daylight it had shown until then.
- **2026-12-13 — Mission Select: larger, scrolling, the arena first.** A taller card whose list scrolls, rows with each place's picture. *Why:* the owner: "should be nicer, now it feels strange and not ready, maybe make it larger and do proper scroll for mission and battle arena put at the top of the list" ([[feedback-2026-12-13-arena-trail-select-music]]); four fixed rows were squeezed to fit, and a list that scrolls has room for more missions. *Instead of:* rows shrunk to fit the card.
- **2026-12-13 — Each mission its own music.** ([[audio]]) *Why:* the owner: "generate nice background music for each mission different matching with the map and theme". *Instead of:* Mission 1's track in every mission.

- **2026-12-14 — The run's panel becomes a bar: the mission's name and Leave.** The objectives and the tally leave the screen; the key slots stay, at 40 px instead of 56. Superseding "Place the objective under the compass" (2026-12-09) in what it shows; the bar keeps that place. *Why:* the owner: "make it much more compact it takes now a lot of space should be just mission's name and leave button, same in battle arena" ([[feedback-2026-12-14-compact-hud-and-run-speed]]). The loading screen and Mission Select already say the goal, and the key slots are the run's only sign of keys found and where a found key flies. *Instead of:* a smaller copy of the whole panel, or no key slots. Asked whether to keep the slots, which go beyond "just mission's name and leave button", the owner said "Keep them" the same night.
## Open questions

- The real teleport is untested: it runs only on a live server ([[open-questions]]).
- While players share a run (in Studio only, since 2026-12-12), someone who enters after the Guardian fell is told to try again in a moment.
- Playing a mission together with friends (a party entering one reserved server) is not built; every run is solo.
- The trail head is 7 studs in front of the lobby's back wall, so the camera sits close behind a player who has just arrived.
- A mission select map for when there is more than one mission ([[hud-and-spellbook]]). Since 2026-12-13 Mission Select's rows are compact to fit three missions and the arena.
- Whether a repeat run should be harder or pay differently.

## Related

[[level-structure]] · [[mission-1-forest-path]] · [[mission-2-map]] · [[mycelium-overlord]] · [[mission-3-map]] · [[crystalline-spore-behemoth]] · [[crystal-guardian]] · [[enemy-behavior]] · [[progression]] · [[lobby]] · [[hud-and-spellbook]] · [[gui-art]] · [[architecture]]
