---
type: concept
tags: [combat, map, ui, balance, architecture]
aliases: [Battle Arena, Arena, PvP, Player versus player, Wizards Battle Arena, Kills, Safe zone, Combat zone, Ring]
updated: 2026-12-15
reviewed: true
---
# Battle Arena

The Battle Arena is where players fight each other instead of enemies. It is a large round arena far west of the lobby, in the same place, so the players of one lobby server meet there. Inside its holographic ring wall every wizard's spells hurt every other wizard; outside it, in the safe zone, nobody can be hurt or cast. A fallen player comes back on a spawn pad in the safe zone. The top middle of the screen shows a slot for each wizard there, with their kills. The lobby portal's Mission Select offers it beside the missions. The map is on [[battle-arena-map]]; the owner's request is [[feedback-2026-12-12-battle-arena]].

## Current design

Code: `ArenaService.luau` (the trip, the fighters, damage, statuses, kills, respawn), `SpellService/Targets.luau` (what a spell can hit), `Config.Arena`, `CastZones.luau` (the ring and the safe zone) on the server and shared; `ArenaController.luau` (the slots, the kill feed, the arena's name bar, pushes and pulls, the wall's motion), `PlaceBar.luau` (the bar), `MissionController.luau` (its row in Mission Select), `LoadingScreen.luau` and `MissionLook.luau` on the client. The map is made by `studio/build_arena.luau`.

**Getting there and back**

| Step | What happens |
|---|---|
| The portal | On a lobby server the portal always opens Mission Select, "Choose Your Path": "Battle Arena" first (since 2026-12-13; last until then), in a lilac row, then the missions ("PLAYER VS PLAYER · N / 10 IN THE ARENA", "Defeat other wizards inside the glowing ring", a Fight button). The portal's own refusals apply first (no wand, the tutorial not done) |
| The trip | The `Mission` remote's `arena` action. The arena's loading screen ("PLAYER VS PLAYER", "Battle Arena", arena tips over `wallpaper_arena`, repainted on 2026-12-12) covers the view for at least 5 s while the arena streams in (since 2026-12-12: [[architecture]]); 0.8 s in, the player is moved 26 studs in front of the return portal in the south, at full health, with the `Arena` attribute. No cinematic. Entering also ends the tutorial, like a mission trip (the last step is stepping into the portal) |
| Full | At most `Config.Arena.maxPlayers` (10) at once: an eleventh is told "The Battle Arena is full (10 / 10)" |
| Back | The return portal's prompt "Return to the Lobby" (hold 0.4 s), or Leave on the arena's bar (two clicks within 3 s): the lobby's loading screen, the lobby's spawn, full health, the attributes cleared |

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
| Players' health | Their own, as everywhere since 2026-12-14: 100 for a new wizard, about 600 at level 50 with ten rebirths and the top cape ([[player-stats]]); Roblox's default regeneration | the character |
| Healing pads (since 2026-12-13) | a player standing on one of the six spawn pads (within 6.5 studs of its middle) gets back 20% of their health a second while hurt, under rising green plus signs and sparkles and a green light, made and switched on by the server, so everyone sees them. Not within 5 s of taking or dealing a spell's hit (since 2026-12-14) | `Config.Arena.heal` (`radius`, `rate`, `after`), `ArenaService` (`healOnPad`, `healEffects`); the plus sprite from `tools/vfx/heal_textures.py` (`rbxassetid://110879215577107`) |
| A spell hit on a player | the spell's damage × the caster's damage multiplier × `Config.Arena.damage` (0.75 since 2026-12-14; 0.5 before) × the target's share after defense, their [[wizard-capes|cape]]'s resistance to the spell's element (since 2026-12-13) and shield. Since 2026-12-14 those three together take at most 70% off (`maxReduction`): the share is never under 0.3 | `Config.Arena.damage`, `Config.Arena.maxReduction`, `Config.Capes` |
| A tier 5 or 6 spell's invoke | the invoking player takes no damage, from players too (`Progression.defense`; the 70% cap does not apply to it) | [[spell-tiers]] |
| Crowd control on players | slows, roots, cracks, soaks and dazes last `Config.Arena.cc` (0.5) of their time; burns and poisons their full time; a stun its full time (below) | `Config.Arena.cc` |
| A stun on a player (since 2026-12-14) | its spell's whole time, 2 s at most (`stunMax`); for 4 s after it ends (`stunImmunity`) they cannot be stunned again | `Config.Arena.stunMax`, `stunImmunity` |
| Teleport (since 2026-12-14) | a wizard in the arena can teleport once every 5 s (1.2 s elsewhere); the server passes on at most one per 3.75 s | `Config.Arena.teleportCooldown`, `Config.teleportCooldown` |
| The kill | goes to the last player who hit them, if within `Config.Arena.killCredit` (10) s of the fall | `Config.Arena.killCredit` |

| Status | On a player |
|---|---|
| Burn, poison | Ticks every 0.5 s from the hit's dealt damage, credited to the caster; the caster sees the numbers |
| Slow (Frost), soak (Water) | Walk speed 24 (`Config.WalkSpeed`, since 2026-12-14; 16 before) × the factor (12 for Frost), set by the server |
| Stun (Lightning; Thunder Cage's long one) | Walk speed and jump 0, and the `Stunned` attribute: their own client refuses to cast, teleport or lift off and brings them down if they float ("Stunned!"), the HUD's status label reads "Stunned", and every client plays the stun's sound on them. The server refuses their casts too and ends a beam they were firing |
| Root (Briarheart Eruption, since 2026-12-14) | Held nearly still: walk speed 24 × 0.15 for 3 s × 0.5, with none of a chill's frost |
| Crack (Earth), soak's Lightning bonus | Later hits do more |
| Daze (Light) | The `Dazed` attribute: no casting ("Dazed! You cannot cast for a moment"), refused by the server too |
| Knockback (Wind), Nova's push | The victim's own client throws them along the push at 40 studs a second for its distance (the `shove` event); a bolt's small shove does not move players |
| Pull (Vortex, Gravity) | The victim's own client drags them to the spot at 22 studs a second (`Config.Arena.pullSpeed`, since 2026-12-14; 15 before) for the pull's time × 0.5 |
| Drain (Shadow) | Heals the caster, as on enemies |

Each status shows the effect library's emitter on the player while it lasts, as on enemies ([[status-effects]]). Players resist nothing.

**Hitting a wizard** (since 2026-12-14; [[combat-and-controls]]): a bolt or a beam cast at a wizard goes to the middle of their body, up or down to 60°, so one who floats can be hit; a bolt is led by up to 0.75 s for one who is walking; a firing beam swings after its caster's aim; hits are tested in three dimensions (`Targets.onLine`). Before, bolts and beams flew level and passed under anyone in the air.

**Falling**: the kill feed tells everyone in the arena ("A defeated B", "You defeated B!" in gold with the unlock sound, "B defeated you" in red, "B fell"), the victim's `ArenaDeaths` and the killer's `ArenaKills` go up, and after Roblox's respawn time the player comes back on one of the six spawn pads, facing the ring, with no statuses. Kills and falls last while the player stays; leaving clears them. They pay nothing.

**The HUD in the arena** (`ArenaController.luau`; [[hud-and-spellbook]])

| Where | What |
|---|---|
| Top middle | A slot for each wizard in the arena, up to 10, apart from each other (12 px gaps) and centred: the hotbar slot's frame (`frame_player_slot`, cut from the owner's HUD sheet) with their avatar headshot, their kills in the round socket where the hotbar shows a slot's number, their name and a health bar under it. The most kills first; a crest over the leader (once anyone has a kill); a gold glow round the player's own slot; a fallen wizard's slot greyed. Scaled with the screen's height, and down to fit 10 across |
| Under the slots | The kill feed: four lines at most, each fading after 5 s; joins and leaves in grey |
| Under the minimap | Since 2026-12-14 the same slim bar as on a mission run ([[hud-and-spellbook]]): "Battle Arena" and Leave. Until then the arena panel on the objective panel's parchment: "PLAYER VS PLAYER", "Battle Arena", "In the ring: you can be hurt" (red) or "Safe zone: nobody can hurt you" (green), "Kills N · Falls N" and Leave. The ring's glowing wall and the toast on arrival ("Step inside the glowing ring to fight. Outside it, you are safe.") still say where it is safe; kills show in the player slots, falls nowhere |
| Minimap and compass | The arena's baked plan with the ring drawn in lilac; the compass reads "ARENA" |
| Top banner | Off in the arena: the slots have the top of the screen. The shield bar sits below the slots |
| Arriving | "Step inside the glowing ring to fight. Outside it, you are safe." as a toast |

Touch aim assist and the desktop cursor also lock onto other wizards in the arena.

**The look** (`Config.Arena.look`, put on by `MissionLook` while the player has the `Arena` attribute): the "Purple Space Sky Galaxy Night Skybox Stars Dark HD" sky (Creator Store 138820118883293; sun hidden, moon 8), clock 0.3, brightness 3, exposure +0.7, ambient (150, 140, 180), outdoor ambient (176, 166, 206), colour shift top (130, 120, 170), a lilac atmosphere (density 0.24, haze 1.1) and a grade (contrast 0.12, saturation 0.18, tint (248, 244, 255)): a bright night under a purple starry sky, as in the concept.

**Checked on the night of 2026-12-14** in a one-player Studio playtest (saving switched off, a level 50 test state): in the arena the first Q moved the wizard 21.5 studs and presses 0.9 s and 1.8 s later did nothing; with the `Stunned` attribute set from the server the HUD read "Stunned", Q was refused and a double press of Jump did not lift; every mythic spell was cast in the ring. `check_casts.luau`'s behavior, modifier, drawn, progression, tier, sound, drain, crack, soak and poison sections pass. **Not checked: two players.** The damage share, the 70% cap, a stun's time and the 4 s after it, the pads' wait, the pull's speed and a led bolt were read in the code, not felt in a fight ([[open-questions]]).

**Checked on 2026-12-12** in Studio: a one-player playtest (the owner's save; entering the arena changes nothing in it): the trip in and out, the HUD, the arena panel switching between the zones, a cast refused in the safe zone and sent in the ring, Mission Select with the arena row, the loading screen, no errors from the game's scripts. Then a local server with two test players (Studio's "Server & Clients", the admin menu's "portal" giving each Wand I): Player1's Fire bolt hit Player2 for 11 and its burn ticked six times; Player1 kept firing until Player2 fell, which gave Player1 1 kill (with the crest and "You defeated Player2!") and Player2 1 fall and a respawn on the pad at 140°; a Wind bolt threw Player2 about 10 studs, a Frost vortex dragged them to its middle and slowed them to 8; with Player2 just outside the wall, two casts from inside hit nothing; Leave took Player2 back to the lobby; the scoreboard read 2. No server errors. **Not checked:** real players on a live server, avatar pictures (Studio's test players have none), phones, more than two players, a stun or daze felt by hand.

## Decisions

- **2026-12-12 — A Battle Arena where players fight each other.** *Why:* the owner's request ([[feedback-2026-12-12-battle-arena]]). *Instead of:* PvP anywhere in the missions.
- **2026-12-12 — The arena is part of the lobby's place, shared by its server's players.** The trip is a move inside the place, on live servers too. *Why:* a fight needs other players, and the friends in a lobby server are the ones to fight; a separate place or a reserved server would put each player alone, as the missions do on purpose. *Instead of:* a teleport to an arena place or server.
- **2026-12-12 — A spell hits a player only while both stand in the ring.** Casting is off in the safe zone, and spells already cast stop hurting players once their caster leaves the ring. *Why:* "a safe zone around that holographic circle wall"; nobody can snipe from safety or leave a pool behind and step out. *Instead of:* a safe zone that only protects the players in it.
- **2026-12-12 — Players take half a spell's damage, and half the crowd control.** *Superseded in part on 2026-12-14 by "Fights are faster" and "A stun holds a wizard" below: the damage share is 0.75 and a stun is no longer halved.* `Config.Arena.damage` 0.5, `Config.Arena.cc` 0.5, players at 100 health. *Why:* spell damage was tuned for enemies with up to 1,000 health; at full damage a staff's tier 3 meteor would take 140 of 100. Half makes a Wand I's Fire bolt hit for 11 (and its burn tick about 1.7 for 3 s), and a stun last 0.25 s rather than 0.5 s, so a chain of crowd control cannot lock a player down. Claude's call; first guesses. *Instead of:* more health for players in the arena.
- **2026-12-12 — Every spell can hit players through one target layer.** Behaviors and modifiers ask `SpellService/Targets.luau` for targets; it gives the enemies and, in the arena, ArenaService's records of the other players, and sends hits, statuses, pushes and pulls on to the right service. *Why:* the rule that no combination is implemented by itself; the comment in EnemyService already planned it ("split out a CombatService when players can be spell targets"). *Instead of:* PvP code in each behavior, or player records in the enemy list.
- **2026-12-12 — Pushes and pulls on a player move them on their own client.** *Why:* a player's client owns their character's physics; a velocity set by the server is overwritten. The server only says how far and where. *Instead of:* server-side impulses, which do nothing to a client-owned character.
- **2026-12-12 — A daze stops a player's casting.** *Why:* on enemies a daze stops them starting an attack; the same for players. *Instead of:* no daze on players.
- **2026-12-12 — The kill goes to the last hit within 10 s.** *Why:* a burn or a fall well after a fight should not credit an old opponent. *Instead of:* the player who did the most damage.
- **2026-12-12 — Kills pay nothing for now.** *Why:* two friends could trade kills for coins and XP; a reward needs rules against that first ([[open-questions]]). *Instead of:* coins and XP per kill.
- **2026-12-12 — The player slots: the hotbar's slot art, apart and centred, kills in the socket.** *Why:* the owner: "same style slots like we have our spells … maybe slots should be centered but separate … each of slots also shows player kills number". The socket holds the number on the hotbar, so it holds the kills here. *Instead of:* one tray holding all ten.
- **2026-12-12 — Mission Select always opens on a lobby server, retitled "Choose Your Path".** *Why:* the owner: "just give extra choice there to go to battle arena". *Instead of:* a second portal.
- **2026-12-13 — The spawn pads heal: 20% a second.** Five seconds from nothing to full, so a player who steps out of the ring hurt can be back soon, but not mid-fight (the pads are in the safe zone). The look is the server's (emitters in the character, like the statuses), so everyone sees who is healing. *Why:* the owner asked for green pads that heal "with nice particle effect and + symbols rising up while it's active" ([[feedback-2026-12-13-arena-trail-select-music]]). *Instead of:* a client-only effect, which others would not see.
- **2026-12-14 — The arena panel becomes the run's name bar.** "Battle Arena" and Leave only; the zone line and the kills and falls leave the screen. *Why:* the owner, of the run's panel: "should be just mission's name and leave button, same in battle arena" ([[feedback-2026-12-14-compact-hud-and-run-speed]]). *Instead of:* keeping the zone line (the ring's glowing wall shows the same) or the falls (no other place shows them).
- **2026-12-14 — Fights are faster: 0.75 of a spell's damage, and at most 70% taken off.** `Config.Arena.damage` 0.75; `maxReduction` 0.7 caps what the item's defense, the cape's resistance and the shield take off together. *Why:* the owner: fights "feels bad, feels too slow" ([[feedback-2026-12-14-arena-combat-and-mythic-spells]]). Since health began to grow with level, rebirths and capes ([[player-stats]]), two new wizards needed about 10 Fire bolts each and two in top gear about 25, and a top staff, cape and shield together took 87% off a hit. Damage alone was not the trouble (hits rarely landed: see the next decisions), so it rises by half, not more. Claude's call; first guesses. *Instead of:* full damage (a staff's ultimate would fell most wizards at once), or one fixed health for everyone in the arena (it would throw away what a player has earned; still an open question).
- **2026-12-14 — Spells can reach a wizard who floats or walks.** A bolt or a beam cast at a target goes to its body in three dimensions, a bolt is led, a beam swings after its caster's aim ([[combat-and-controls]]). *Why:* the owner: a bolt "goes in straight line even if other player or enemy is above that line", and beams feel "a bit out of line". A wizard on a cape was above every bolt, and one walking at 24 studs a second was missed from about 12 studs. *Instead of:* homing bolts for every spell (nothing could be dodged): a lead assumes the target keeps going, so a turn, a jump, a lift-off or a teleport still dodges.
- **2026-12-14 — In the arena the teleport waits 5 s.** `Config.Arena.teleportCooldown`; 1.2 s everywhere else. *Why:* the owner: "players can just keep teleporting and it's impossible to hit them". At 22 studs every 1.2 s it outran every spell; at 5 s it is one escape that has to be timed. *Instead of:* a longer cooldown everywhere (missions are fine as they are, and enemies' circles are dodged with it), or two charges that refill (more to learn; noted on [[open-questions]]).
- **2026-12-14 — A stun holds a wizard: its whole time, 2 s at most, then 4 s free of stuns.** While it lasts they cannot move, jump, cast, teleport or float. *Why:* the owner: "We also need maybe stunt effect or spell". A stun halved to 0.25 s was never felt; nothing held a wizard long enough for a slow spell to land. The cap and the 4 s keep two wizards, or one with a staff of stuns, from holding someone down. Claude's call; first guesses. *Instead of:* a new stun element (Lightning already stuns; Thunder Cage is the long one), or a stun that only slows.
- **2026-12-14 — A pull drags at 22, and the pads wait 5 s after a fight.** *Why:* at 15 studs a second a pull was slower than walking's 24 and held nobody; a wizard could step out of the ring, fill up on a pad in 5 s and step back in mid-fight. *Instead of:* pads that never heal anyone who fought in the last minute, which would punish a clean retreat.

## Open questions

- Two players have not fought since the changes of 2026-12-14: the damage share, the 70% cap, the stun's 2 s and 4 s, the teleport's 5 s, the pull and the lead are first guesses ([[open-questions]]).
- Whether an ultimate's invoke should keep its caster safe from other wizards: every tier 5 and 6 spell gives 0.75 s in which nothing hurts them.
- Whether everyone in the arena should fight with the same health and gear, so that a new wizard can beat an old one.
- Rewards for kills, and rules against trading them ([[open-questions]]).
- Whether the arena should get rounds (a match timer, a winner) like the scoreboard's "CURRENT MATCH: FREE-FOR-ALL" suggests; today it is a free-for-all with no end.
- Whether a full arena (10) should open a second arena, or queue.
- Not tried on a live server or with real avatars, nor on a phone.

## Related

[[battle-arena-map]] · [[feedback-2026-12-12-battle-arena]] · [[feedback-2026-12-14-arena-combat-and-mythic-spells]] · [[player-stats]] · [[ready-spells]] · [[missions]] · [[level-structure]] · [[status-effects]] · [[combat-and-controls]] · [[hud-and-spellbook]] · [[spell-system]] · [[spell-tiers]] · [[gui-art]] · [[architecture]] · [[open-questions]]
