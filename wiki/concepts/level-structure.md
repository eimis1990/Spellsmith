---
type: concept
tags: [map, progression]
aliases: [Level structure, Missions, Mission flow, World layout, Gates]
updated: 2026-12-15
reviewed: true
---
# Level structure

The world is a lobby with one portal into the missions, and each mission is a straight path through the world with a boss near its end. The owner decided on 2026-12-07 that the lobby and each mission become separate places of one experience, joined by teleports, and that runs are solo for now. Since 2026-12-12 a live trip is a real teleport to a reserved server, one player per run: of the mission's own place once it has one, of the same place until then. In Studio the trip still runs inside the one place ([[missions]]).

## Current design

- **[[lobby]]**: a safe hub where players spawn, buy wands and staffs, runes and ready spells at its two markets, and test spells on the training dummy. The portal in the [[mission-gate]] at its back leads into Mission 1 (built 2026-12-07 after the [[lobby-layout-plan]]).
- **[[battle-arena]]** (since 2026-12-12): a round PvP arena at x −3000 in the same place, reached from the portal's Mission Select and shared by the players of a lobby server; players fight inside its ring and are safe outside it. It is not a mission and stays in the lobby's server on live servers too ([[battle-arena-map]]).
- **Solo runs**: up to about 20 players share a lobby; each player goes into their own missions, alone. Decided on 2026-12-07; party maps may come later. Since 2026-12-12 every live run is in a reserved server of its own ([[missions]]).
- **Missions**: straight, wide corridors, each with its own theme, encounters that get harder along the way, a boss near the end, and an end gate. Mission 1 is [[mission-1-forest-path]].
- **End gates**: the gate at the end of a mission is meant to lead to the next one. Mission 1's end gate is sealed, because Mission 2 does not exist; the mission ends when its boss falls, and the completion view takes the player back to the lobby ([[missions]]).
- **Width**: about three times wider than the owner's scene reference or more. Mission 1's play area is 128 studs wide; trails 14 to 24 studs wide fork and wind through it.
- **Inside the environment, free to explore**: a mission is walked through, not past. Mission 1's forest fills the whole strip, its trails fork, wind and lead to side pockets, and the open ground between the big trees can be walked anywhere, so the straight layout does not read as straight.
- **One place today, built to split**: the lobby and Mission 1 are still in the same place, with a wall behind the lobby's gate between them. Stepping into the portal starts the trip: a loading screen, the player put at Mission 1's trail head, a cinematic, and a run that ends with a completion view and the trip back. Each mission in `Config.Missions` names its place; while that is 0, or in Studio, the trip moves the player inside the place, and once it is a place's id the lobby teleports the player to a reserved, solo server of that place and that server teleports them back. What the owner has to do to switch that on is on [[missions]].
- **Generated, not hand-built**: each area is placed by `studio/build_map.luau` from the [[asset-kit]], so it can be rebuilt from the repo.

```
  forest ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ forest
   ( lobby ) ─portal─> [ Mission 1: forks · grove · glade · ruins · gorge ~~~ boss ] ──end wall──> (Mission 2, not built)
  forest ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ boulder cliffs behind the wall
```

- **Three missions** since 2026-12-13: Mission 1 (Forest Path), Mission 2 (Whispering Mire) and Mission 3 (Crystal Spore Grotto, [[mission-3-map]]), all chosen at the portal's Mission Select. Each ends at its boss; Mission 3's ends at its Reward Vault's exit portal, behind its boss ([[missions]]).

**The endless tower** (since 2026-12-15): a fourth kind of destination, the single-player mode in front of the spawn on lobby servers: thirty octagonal arenas north of the lobby's stream, x 0 from z 16 to −3,152 ([[endless-tower]], [[tower-map]]). Missions (x 3,000, 6,000, 9,000) and the Battle Arena (x −3,000) are untouched.

## Decisions

- **2026-12-07 — Lobby hub with straight missions and a gate at the end of each.** Owner's design. *Why:* simple to read and to extend one mission at a time.
- **2026-12-07 — Mission corridors are about three times wider than the reference.** Owner's request. Interpreted as a 100-stud corridor with a 32-stud road, so there is room to dodge and to place Vortexes and Bursts. Widened to 128 studs on 2026-12-07 so a narrower trail can wind with forest on both sides.
- **2026-12-07 — Mission 1 is a path through a forest.** Owner's request. Trees line and fill the margins, a dense forest stands beyond the play area, and cliffs close the view, as in the reference. Reworked on 2026-12-07 into a deep forest with a winding trail ([[mission-1-forest-path]]).
- **2026-12-07 — Straight missions must not feel straight.** Owner's request ([[feedback-2026-12-07-deep-forest]]). The strip stays straight; the path inside it winds, and the scenery blocks long views. For Mission 1 the owner chose layout B on 2026-12-07: forks, pockets, a keep and a gorge ([[mission-1-forest-path]]).
- **2026-12-07 — One continuous place for now.** *Why:* simplest; no teleports or loading. *Instead of:* a separate Roblox place per mission. Revisit when missions grow. Superseded on 2026-12-07 by "The lobby and each mission are separate places in one experience" below.
- **2026-12-07 — End gate sealed until Mission 2 exists.** What happens on reaching it is undecided; see [[open-questions]].
- **2026-12-07 — The POC arena is replaced.** The single arena ([[arena-map]]) became the lobby and Mission 1; its encounters moved into Mission 1 in the same order.
- **2026-12-07 — Missions are explored, not only followed.** Trails guide, but the ground between the trees is open and walkable. *Why:* the owner wants to wander in the forest, not walk down a path ([[feedback-2026-12-07-explorable-forest]]). *Instead of:* a trail fenced in by close trunks and undergrowth.
- **2026-12-07 — The lobby and each mission are separate places in one experience.** The owner plans many missions, perhaps 100, each with its own map, and does not want them all in one place. The lobby is the experience's start place; each mission is a place of its own; the lobby portal and the end gates move players between places with teleports ([[lobby-layout-plan]]). *Why:* 100 maps in one place would make one huge place file that every server loads whole and that is slow to open and edit; separate places load only the map being played, and each can be built and published on its own. One experience keeps one game page, one player count and DataStores shared by every place. *Instead of:* one continuous place (above), or a separate experience per mission, which would split the game page, the players and the saved data. *Consequences:* progress must be saved to survive a teleport ([[progression]]); Lantern Court must reach every place ([[asset-kit]]); teleports cannot be tested in Studio playtests ([[architecture]]).
- **2026-12-07 — One lobby portal for every mission.** Stepping into it opens a list of the player's unlocked missions; picking one teleports them to its place ([[lobby-layout-plan]]). *Why:* the owner chose it; the lobby stays the same however many missions there are. *Instead of:* a gate per mission in the lobby.
- **2026-12-07 — Solo runs for now.** Up to about 20 players share a lobby server; each player's mission run is a server of their own (a reserved server once the places split), so they progress alone. Party maps, to play with friends, may come later. *Why:* the owner: "Let's do solo for now … each goes into their missions to progress" ([[feedback-2026-12-07-lobby-decisions]]). *Instead of:* going with the friends standing in the portal. *Consequence:* the lobby place's maximum players is about 20 (an experience setting, not set yet).
- **2026-12-07 — Until the split, the portal moves players within the place.** Mission 1 begins behind a wall at the back of the lobby, and `PortalService` puts a player who steps into the portal at the trail head ([[lobby]]). *Why:* the lobby was built before the places split, and a move inside the place can be tested in Studio. *Instead of:* a portal that does nothing until teleports exist.

- **2026-12-08 — The split is staged.** One code path for the trip, with the real teleport switched on by a place id. The owner's choice ([[feedback-2026-12-08-mission-run-loading-cutscene]]); the reasons and the options not taken are on [[missions]]. This is how "Until the split, the portal moves players within the place" and "The lobby and each mission are separate places in one experience" above meet.
- **2026-12-08 — A mission ends at its boss.** Completion, not the end gate, takes the player back to the lobby. *Why:* there is no next mission for the gate to lead to. The "End gate sealed until Mission 2 exists" decision stands.
- **2026-12-10 — Lobby and Mission 1 are spatially separated by 3,000 studs inside the shared place.** Mission 1 sits at `z = -3041..-3512` with its own bounds, ground slab and forest closing its south edge, and the lobby gets its own meadow and forest behind its north wall (`z = -41..-104`). *Why:* the owner asked that Mission 1 be a separate map where the lobby is never visible behind the player after teleporting. *Instead of:* leaving Mission 1 directly behind the lobby's north wall at `z = -41`. *The positions superseded on 2026-12-11 by "The first Mission 1 map is deleted" on [[mission-1-forest-path]]: Mission 1 is Option B's map at x 3,000; the separation stands.*
- **2026-12-12 — The Battle Arena is a third kind of destination beside the lobby and the missions.** It lives in the lobby's place and server. *Why:* players fight the others in their server; the missions stay solo ([[battle-arena]]). *Instead of:* an arena place of its own.
- **2026-12-15 — The tower runs north from the lobby, in the lobby's place and server.** *Why:* the owner: "this endless map would start where our gates are at the moment, in front of a player once he is spawn" ([[feedback-2026-12-15-endless-tower-coop-gear]]). *Instead of:* a place of its own, which would put a loading screen before the first fight.

## Open questions

- Whether missions that share a look share one place ([[open-questions]]).
- The real teleport has not run: it waits for the owner to add the mission's place and can only be tried in the Roblox client ([[missions]]).
- Whether a next mission is entered through the end gate or from the lobby's portal, once there is one.

## Related

[[lobby]] · [[mission-1-forest-path]] · [[asset-kit]] · [[art-style]] · [[progression]]
