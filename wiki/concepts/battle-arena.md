---
type: concept
tags: [combat, map, ui, balance, architecture]
aliases: [Battle Arena, Arena, PvP, Player versus player, Wizards Battle Arena, Kills, Safe zone, Combat zone, Ring]
updated: 2026-12-13
reviewed: true
---
# Battle Arena

The Battle Arena is where players fight each other instead of enemies. It is a large round arena far west of the lobby, in the same place, so the players of one lobby server meet there. Inside its holographic ring wall every wizard's spells hurt every other wizard; outside it, in the safe zone, nobody can be hurt or cast. A fallen player comes back on a spawn pad in the safe zone. The top middle of the screen shows a slot for each wizard there, with their kills. The lobby portal's Mission Select offers it beside the missions. The map is on [[battle-arena-map]]; the owner's request is [[feedback-2026-12-12-battle-arena]].

## Current design

Code: `ArenaService.luau` (the trip, the fighters, damage, statuses, kills, respawn), `SpellService/Targets.luau` (what a spell can hit), `Config.Arena`, `CastZones.luau` (the ring and the safe zone) on the server and shared; `ArenaController.luau` (the slots, the kill feed, the arena panel, pushes and pulls, the wall's motion), `MissionController.luau` (its row in Mission Select), `LoadingScreen.luau` and `MissionLook.luau` on the client. The map is made by `studio/build_arena.luau`.

**Getting there and back**

| Step | What happens |
|---|---|
| The portal | On a lobby server the portal always opens Mission Select, now titled "Choose Your Path": the missions, then "Battle Arena" in a lilac row ("PLAYER VS PLAYER · N / 10 IN THE ARENA", "Defeat other wizards inside the glowing ring", a Fight button). The portal's own refusals apply first (no wand, the tutorial not done) |
| The trip | The `Mission` remote's `arena` action. The arena's loading screen ("PLAYER VS PLAYER", "Battle Arena", arena tips over `wallpaper_arena`, repainted on 2026-12-12) covers the view for at least 5 s while the arena streams in (since 2026-12-12: [[architecture]]); 0.8 s in, the player is moved 26 studs in front of the return portal in the south, at full health, with the `Arena` attribute. No cinematic. Entering also ends the tutorial, like a mission trip (the last step is stepping into the portal) |
| Full | At most `Config.Arena.maxPlayers` (10) at once: an eleventh is told "The Battle Arena is full (10 / 10)" |
| Back | The return portal's prompt "Return to the Lobby" (hold 0.4 s), or Leave on the arena panel (two clicks within 3 s): the lobby's loading screen, the lobby's spawn, full health, the attributes cleared |

It is a move inside the place on a live server too, not a teleport: the arena is shared by the lobby server's players, unlike a mission run, which is one player's own reserved server ([[missions]]). Nobody is in a mission run and the arena at once, and a mission's server refuses the arena.

**The ring and the safe zone** (`CastZones.luau`, from `Map.Arena`'s attributes)

| Zone | Distance from the centre | Rules |
|---|---|---|
| The ring (combat zone) | up to 130 (`RingRadius`) | Spells work; a player's spells hit the others in the ring |
| The safe zone | 130 to 222 (`ArenaRadius`) | No casting ("Spells work only inside the arena's ring"); nobody is hit |

A hit counts only while both the caster and the target stand in the ring and are alive, checked at the moment of the hit: a pool or a vortex left behind stops hurting players once its caster steps out. The wall's glass stops spells.

**Damage and statuses on players** (`ArenaService.damage`, `applyStatus`)

| | Value | Where |
|---|---|---|
| Players' health | 100, Roblox's default regeneration | the character |
| A spell hit on a player | the spell's damage × the item's damage × `Config.Arena.damage` (0.5) × the target's share after defense, their [[wizard-capes|cape]]'s resistance to the spell's element (since 2026-12-13) and shield | `Config.Arena.damage`, `Config.Capes` |
| A tier 5 spell's invoke | the invoking player takes no damage, from players too (`Progression.defense`) | [[spell-tiers]] |
| Crowd control on players | slows, stuns, cracks, soaks and dazes last `Config.Arena.cc` (0.5) of their time; burns and poisons their full time | `Config.Arena.cc` |
| The kill | goes to the last player who hit them, if within `Config.Arena.killCredit` (10) s of the fall | `Config.Arena.killCredit` |

| Status | On a player |
|---|---|
| Burn, poison | Ticks every 0.5 s from the hit's dealt damage, credited to the caster; the caster sees the numbers |
| Slow (Frost), soak (Water) | Walk speed 16 × the factor (8 for Frost), set by the server |
| Stun (Lightning) | Walk speed and jump 0 |
| Crack (Earth), soak's Lightning bonus | Later hits do more |
| Daze (Light) | The `Dazed` attribute: no casting ("Dazed! You cannot cast for a moment"), refused by the server too |
| Knockback (Wind), Nova's push | The victim's own client throws them along the push at 40 studs a second for its distance (the `shove` event); a bolt's small shove does not move players |
| Pull (Vortex, Gravity) | The victim's own client drags them to the spot at 15 studs a second for the pull's time × 0.5 |
| Drain (Shadow) | Heals the caster, as on enemies |

Each status shows the effect library's emitter on the player while it lasts, as on enemies ([[status-effects]]). Players resist nothing.

**Falling**: the kill feed tells everyone in the arena ("A defeated B", "You defeated B!" in gold with the unlock sound, "B defeated you" in red, "B fell"), the victim's `ArenaDeaths` and the killer's `ArenaKills` go up, and after Roblox's respawn time the player comes back on one of the six spawn pads, facing the ring, with no statuses. Kills and falls last while the player stays; leaving clears them. They pay nothing.

**The HUD in the arena** (`ArenaController.luau`; [[hud-and-spellbook]])

| Where | What |
|---|---|
| Top middle | A slot for each wizard in the arena, up to 10, apart from each other (12 px gaps) and centred: the hotbar slot's frame (`frame_player_slot`, cut from the owner's HUD sheet) with their avatar headshot, their kills in the round socket where the hotbar shows a slot's number, their name and a health bar under it. The most kills first; a crest over the leader (once anyone has a kill); a gold glow round the player's own slot; a fallen wizard's slot greyed. Scaled with the screen's height, and down to fit 10 across |
| Under the slots | The kill feed: four lines at most, each fading after 5 s; joins and leaves in grey |
| Under the minimap | The arena panel (the objective panel's parchment): "PLAYER VS PLAYER", "Battle Arena", "In the ring: you can be hurt" (red) or "Safe zone: nobody can hurt you" (green), "Kills N · Falls N" and Leave |
| Minimap and compass | The arena's baked plan with the ring drawn in lilac; the compass reads "ARENA" |
| Top banner | Off in the arena: the slots have the top of the screen. The shield bar sits below the slots |
| Arriving | "Step inside the glowing ring to fight. Outside it, you are safe." as a toast |

Touch aim assist and the desktop cursor also lock onto other wizards in the arena.

**The look** (`Config.Arena.look`, put on by `MissionLook` while the player has the `Arena` attribute): the "Purple Space Sky Galaxy Night Skybox Stars Dark HD" sky (Creator Store 138820118883293; sun hidden, moon 8), clock 0.3, brightness 3, exposure +0.7, ambient (150, 140, 180), outdoor ambient (176, 166, 206), colour shift top (130, 120, 170), a lilac atmosphere (density 0.24, haze 1.1) and a grade (contrast 0.12, saturation 0.18, tint (248, 244, 255)): a bright night under a purple starry sky, as in the concept.

**Checked on 2026-12-12** in Studio: a one-player playtest (the owner's save; entering the arena changes nothing in it): the trip in and out, the HUD, the arena panel switching between the zones, a cast refused in the safe zone and sent in the ring, Mission Select with the arena row, the loading screen, no errors from the game's scripts. Then a local server with two test players (Studio's "Server & Clients", the admin menu's "portal" giving each Wand I): Player1's Fire bolt hit Player2 for 11 and its burn ticked six times; Player1 kept firing until Player2 fell, which gave Player1 1 kill (with the crest and "You defeated Player2!") and Player2 1 fall and a respawn on the pad at 140°; a Wind bolt threw Player2 about 10 studs, a Frost vortex dragged them to its middle and slowed them to 8; with Player2 just outside the wall, two casts from inside hit nothing; Leave took Player2 back to the lobby; the scoreboard read 2. No server errors. **Not checked:** real players on a live server, avatar pictures (Studio's test players have none), phones, more than two players, a stun or daze felt by hand.

## Decisions

- **2026-12-12 — A Battle Arena where players fight each other.** *Why:* the owner's request ([[feedback-2026-12-12-battle-arena]]). *Instead of:* PvP anywhere in the missions.
- **2026-12-12 — The arena is part of the lobby's place, shared by its server's players.** The trip is a move inside the place, on live servers too. *Why:* a fight needs other players, and the friends in a lobby server are the ones to fight; a separate place or a reserved server would put each player alone, as the missions do on purpose. *Instead of:* a teleport to an arena place or server.
- **2026-12-12 — A spell hits a player only while both stand in the ring.** Casting is off in the safe zone, and spells already cast stop hurting players once their caster leaves the ring. *Why:* "a safe zone around that holographic circle wall"; nobody can snipe from safety or leave a pool behind and step out. *Instead of:* a safe zone that only protects the players in it.
- **2026-12-12 — Players take half a spell's damage, and half the crowd control.** `Config.Arena.damage` 0.5, `Config.Arena.cc` 0.5, players at 100 health. *Why:* spell damage was tuned for enemies with up to 1,000 health; at full damage a staff's tier 3 meteor would take 140 of 100. Half makes a Wand I's Fire bolt hit for 11 (and its burn tick about 1.7 for 3 s), and a stun last 0.25 s rather than 0.5 s, so a chain of crowd control cannot lock a player down. Claude's call; first guesses. *Instead of:* more health for players in the arena.
- **2026-12-12 — Every spell can hit players through one target layer.** Behaviors and modifiers ask `SpellService/Targets.luau` for targets; it gives the enemies and, in the arena, ArenaService's records of the other players, and sends hits, statuses, pushes and pulls on to the right service. *Why:* the rule that no combination is implemented by itself; the comment in EnemyService already planned it ("split out a CombatService when players can be spell targets"). *Instead of:* PvP code in each behavior, or player records in the enemy list.
- **2026-12-12 — Pushes and pulls on a player move them on their own client.** *Why:* a player's client owns their character's physics; a velocity set by the server is overwritten. The server only says how far and where. *Instead of:* server-side impulses, which do nothing to a client-owned character.
- **2026-12-12 — A daze stops a player's casting.** *Why:* on enemies a daze stops them starting an attack; the same for players. *Instead of:* no daze on players.
- **2026-12-12 — The kill goes to the last hit within 10 s.** *Why:* a burn or a fall well after a fight should not credit an old opponent. *Instead of:* the player who did the most damage.
- **2026-12-12 — Kills pay nothing for now.** *Why:* two friends could trade kills for coins and XP; a reward needs rules against that first ([[open-questions]]). *Instead of:* coins and XP per kill.
- **2026-12-12 — The player slots: the hotbar's slot art, apart and centred, kills in the socket.** *Why:* the owner: "same style slots like we have our spells … maybe slots should be centered but separate … each of slots also shows player kills number". The socket holds the number on the hotbar, so it holds the kills here. *Instead of:* one tray holding all ten.
- **2026-12-12 — Mission Select always opens on a lobby server, retitled "Choose Your Path".** *Why:* the owner: "just give extra choice there to go to battle arena". *Instead of:* a second portal.

## Open questions

- Rewards for kills, and rules against trading them ([[open-questions]]).
- Whether the arena should get rounds (a match timer, a winner) like the scoreboard's "CURRENT MATCH: FREE-FOR-ALL" suggests; today it is a free-for-all with no end.
- Whether a full arena (10) should open a second arena, or queue.
- Not tried on a live server or with real avatars, nor on a phone.

## Related

[[battle-arena-map]] · [[feedback-2026-12-12-battle-arena]] · [[missions]] · [[level-structure]] · [[status-effects]] · [[combat-and-controls]] · [[hud-and-spellbook]] · [[spell-system]] · [[spell-tiers]] · [[gui-art]] · [[architecture]] · [[open-questions]]
