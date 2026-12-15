---
type: concept
tags: [spells, enemies, combat]
aliases: [Status effects, Burn, Slow, Stun, Crack, Knockback, Soak, Poison, Daze, Drain, Root, Crowd control]
updated: 2026-12-15
reviewed: true
---
# Status effects

Each element but Arcane applies one status to the enemies it damages. Status kinds are generic, so a new element reuses them through data alone.

## Current design

Code: `EnemyService.applyStatus`, `EnemyService.damage`, `EnemyService.knock`, `EnemyService.pull` and the AI step in `EnemyService.luau`; each element's status numbers in `SpellDefinitions/Elements.luau` ([[elements]]).

| Kind | Applied by | Effect |
|---|---|---|
| burn | Fire | Damage each second equal to 30% of the hit that applied it, for 3 s, in six ticks every 0.5 s |
| slow | Frost | Movement speed × 0.5 for 3 s |
| stun | Lightning | Cannot move or attack for 0.5 s |
| crack | Earth | Takes 1.2 × the damage of every hit and tick for 4 s |
| knockback | Wind | Pushed 8 studs straight away from the caster, unless it is being pulled |
| soak | Water | Movement speed × 0.75 for 3 s, and Lightning hits it for 1.5 × meanwhile |
| poison | Nature | Damage each second equal to 20% of the hit, for 5 s, in ten ticks every 0.5 s; it runs beside a burn |
| daze | Light | Starts no attack for 2 s; it still moves |
| drain | Shadow | Heals the caster 15% of the damage dealt, up to their maximum, a killing blow included |
| root (since 2026-12-14) | no element: Briarheart Eruption's second status | Movement speed × 0.15 for 3 s: held nearly still, with none of a chill's frost. It shares the slow's timer and never loosens a stronger slow |

- **A ready spell may carry its own status** (since 2026-12-14, `SpellFactory`): `status` replaces its element's for that spell (Glacial Lance: a slow of 4 s to × 0.3, "+ deep freeze"; Thunder Cage: a stun of 1.6 s, "+ long stun"), and `also` adds a second one beside it (Briarheart Eruption: its poison and a root). Forged spells always carry their element's. See [[ready-spells]].

- Burn and poison each keep the stronger one: a weaker one only refreshes the timer. Their ticks credit the caster for the kill and never trigger modifiers, Volatile included ([[modifiers]]).
- Burn and poison ticks keep a schedule of one every 0.5 s from the hit. The AI step that deals them runs every 0.15 s, so a tick lands up to 0.15 s late, and the next one is still due 0.5 s after the last was due; the tick due as the status ends lands too. A burn deals its full 90% of the hit and a poison its full 100%.
- Each enemy type can shorten crowd control (`ccMult`: the golem 0.5, the Guardian 0.25): slow, stun, crack, soak and daze last that much of their time, and a knockback goes that much of its distance. Burn and poison always last their full time. See [[armored-golem]], [[crystal-guardian]].
- An enemy that resists an element is not touched by that element's status at all: the Frost Slime and the Guardian are never slowed, the golem never burns, the Green Slime is never stunned ([[enemy-behavior]]). No enemy resists the seven new elements yet.
- **Soak** also slows. It never loosens a stronger chill: on a Frost-slowed enemy the speed stays at half.
- **Knockback** is a forced move. The enemy is driven at 30 studs a second for distance × `ccMult` ÷ 30 seconds (Wind: 0.27 s), facing as it faced, and its AI leaves it alone until it stops: no steering and no attack. Only enemies that can be pulled move: golems, the Guardian and the dummy never do. The push is away from the caster, not from the point of the hit. A projectile's hit also shoves its enemy 1 stud along the bolt's flight, whatever the element, and Nova throws enemies 10 studs outward ([[behaviors]]). A newer push replaces one under way only if it would end later, so a bolt's 1-stud shove never cuts a Wind or Nova push short.
- **Pull**: a Vortex tick and the Gravity modifier make enemies walk to a point at speed 15, and pulled enemies cannot attack. Golems and the boss cannot be pulled.
- **A pull beats a push.** An enemy being pulled is not pushed at all, by a knockback, a Nova or a bolt's shove. A pull that starts ends a push under way at once and the enemy walks to the pull's point. An impact applies its status before its modifier, so with Wind and Gravity the push starts and the pull ends it in the same moment. Wind with Gravity or Vortex therefore only drags enemies in, never out first; Gale Sphere is one ([[ready-spells]]). Enemies a Wind spell hits outside its pull are pushed as usual.
- **Checked in Mission 1 on 2026-12-09**, after the change, with the slimes' positions read on the server: a Gale Sphere's slime walked towards each pulse's centre and never moved faster than the pull's 15 studs a second ([[ready-spells]]); a plain Wind bolt still pushed a slime 8.0 studs at 30 studs a second; a Lightning Nova pushed two slimes 11.0 and 9.8 studs, and a third, hit by a bolt during the Nova's push, still went 11.0. Burn and poison: the status check now counts exactly ten poison ticks in 5 s, together 20% of the hit a second.
- **Checked on 2026-12-09, after checkpoint 2's ruling R23**, in a test session restored with `devRestore`, from the `hits` events and the client's `workspace.Effects`: a Wind bolt on a Green Slime in Mission 1 was marked `knocked`, puffed once and pushed the slime 8.1 studs; two Wind bolts on the Training Dummy were not marked and puffed nothing; a Wind bolt with Gravity on a slime was marked and puffed, and the slime moved 1.2 studs ([[open-questions]]).
- Each status shows as particles over the enemy's whole body, switched on and off by the server. Burn (flames and sparks), Chill (cold mist, frost sparkle and glints), Shock (violet crackle and white stars), Daze (gold stars and a spinning gold halo over the enemy's head), Soak (drops of water falling off the enemy and wet blue spray on it), Crack (chips of rock and sandy dust falling off it) and Poison (green gas round it and lime bubbles rising off it and popping) come from the [[vfx-library]] and grow with the enemy, up to 2.6 times on the Guardian; Soak's, Crack's and Poison's start on the surface of the enemy's box, so they show outside the body. A soak slows as a chill does, but only Frost's slow shows Chill: a soaked enemy shows Soak alone, and one hit by both shows both. In a place without the library every status shows plain sparkles in the element's colours. A drain hit sends the library's `Status.DrainWisp`, a green-gold wisp, from the enemy to the caster's chest, a killing blow included; a knockback hit that pushed its enemy puffs the library's `Status.Knock` where it lands, facing away from the caster: white gust streaks, a swirl and a puff of mist blowing the way the enemy is thrown ([[effects-and-audio]], [[vfx-library]]). The server marks such a hit `knocked` (`EnemyService.knock` and `applyStatus` say whether they pushed), so a Wind hit on the dummy, a golem, the Guardian, a pulled enemy or one under a longer push shows no puff. With Wind and Gravity the push starts before the pull ends it, so that hit still puffs. While they last, the enemy's model has the attributes `Cracked`, `Soaked`, `Poisoned` and `Dazed`.
- **On players** (since 2026-12-12, in the [[battle-arena]] only): every status works on the wizards in the ring through `ArenaService.applyStatus`. Burns and poisons tick for their full time; slows, roots, cracks, soaks and dazes last half their time (`Config.Arena.cc`); a slow or a root sets the player's walk speed; a daze stops their casting; a knockback or a pull moves them on their own client (the `shove` event; a pull at 22 studs a second since 2026-12-14); the same emitters show on their body. **A stun** (since 2026-12-14) lasts its spell's whole time, 2 s at most, and for 4 s after it ends the wizard cannot be stunned again; while it lasts their walk and jump are 0 and their `Stunned` attribute stops their casting, teleport and levitation, shows "Stunned" on the HUD and plays the stun's sound for everyone ([[audio]]). Until then a stun on a player was halved like the rest: 0.25 s. The numbers are on [[battle-arena]].

The Frost Slime's aura that slows players is separate from these; see [[frost-slime]].

**Known limitations**

- A soak lengthens a stronger chill: a Water hit on a Frost-slowed enemy keeps it at half speed until the later of the two ends.
- A push has no ground or ledge check.

**On players** (since 2026-12-13): Mission 3's spore clouds and the Spore Stalker's Root Snare slow a player (walking speed 13.5 of 24 since 2026-12-14, 9 of 16 before: `Config.SlowedWalkSpeed`, as the Frost Slime's chill does) for a second after each cloud's tick, or 2 s for the snare; the player's `Spored` attribute shows "Spored" on the HUD where "Chilled" shows ([[spore-stalker]], [[hud-and-spellbook]]). Code: `EnemyService.slowPlayers`.

## Decisions

- **2026-12-07 — Generic status kinds instead of per-element code.** *Why:* a new element should need only data ([[spell-system]]).
- **2026-12-07 — Burn scales with the hit and does not stack.** *Why:* keeps big single hits and many small ticks both meaningful without runaway damage.
- **2026-12-07 — Tough enemies resist crowd control.** Golem × 0.5, boss × 0.25, neither can be pulled. *Why:* a mini boss that can be stun-locked or dragged around is not a fight.
- **2026-12-07 — Pulled enemies cannot attack.** *Why:* gives Vortex a clear defensive use that other behaviors lack.
- **2026-12-08 — Status effects drawn with the owner's VFX packs.** *Why:* part of the request for effects with "the most epic look" ([[feedback-2026-12-08-vfx-for-items-and-spells]]). *Instead of:* one plain sparkle emitter per status.
- **2026-12-08 — Resisting an element means its status does not apply.** *Why:* one rule a player can learn, in place of a list of immunities for each enemy ([[enemy-behavior]]). *Instead of:* `immune = { slow = true }` on the Frost Slime alone.
- **2026-12-08 — Six new status kinds: crack, knockback, soak, poison, daze and drain.** As Claude proposed them with the new elements; `ccMult` shortens crack, soak and daze and the knockback's distance, the way it shortens slow and stun. *Why:* each new element needed a reason to be chosen; the owner answered "all good" ([[feedback-2026-12-08-spells-market]]). *Instead of:* reusing burn, slow and stun.
- **2026-12-09 — Knockback is a forced move at a set speed.** The enemy walks at 30 studs a second for the push's length while its AI pauses, its speed set at the start and at the stop. *Why:* the Humanoid's own controller cancelled a physics impulse within a tenth of a second, so a Wind hit moved a slime 3 to 5 studs instead of 8; measured after the change: 8.5 studs. Claude's ruling during the build (ruling R16). *Instead of:* `ApplyImpulse` on the enemy.
- **2026-12-09 — Burn and poison are not shortened by `ccMult`; drain heals on a killing blow.** *Why:* burn and poison are damage, not crowd control; and the hit that kills is often the biggest, so losing its heal would punish finishing an enemy. Fixed after the review of the build.
- **2026-12-09 — A pull beats a push.** An enemy being pulled ignores new pushes, and a pull that starts ends a push under way at once. *Why:* Gale Sphere is sold as "A large storm orb that drags enemies in as it drifts", but its Wind knocked them out of its own pull on every pulse; one rule settles every forged Wind with Gravity or Vortex too. Claude's ruling after the final review of the checkpoint (ruling R31), for the owner to confirm. *Instead of:* a push that overrides a pull, as built; or only ignoring pushes during a pull, which would still have let each spell's first hit push enemies out before its own pull began.
- **2026-12-09 — Only Frost's slow shows Chill.** EnemyService keeps a `chillUntil` beside the shared `slowUntil` and shows Chill's emitters while it lasts, and Soak's while a soak does; the slow itself (`slowFactor`, `slowUntil`, a soak never loosening a chill) is unchanged. *Why:* a soak sets the shared slow timer, which turned Chill on with every Water hit, so Water's status carried Frost's look and Chill's glints and mist outweighed the drips (Task 4's review). Checkpoint 2's ruling R18. *Instead of:* Chill for any slow.
- **2026-12-09 — A weaker push never cuts a stronger one short.** A push that would end sooner than the one under way is ignored. *Why:* a bolt's 1-stud shove landing during a Nova's or a Wind hit's push stopped it after a stud or two. Part of ruling R31. *Instead of:* the newest push always winning.
- **2026-12-09 — The Knock puff plays only where the server pushed the enemy.** `EnemyService.knock` returns whether it pushed (not for an enemy that cannot be pulled, one being pulled, or a push that would end sooner than the one under way), `applyStatus` passes that on (nothing for a resisted element), each hit of the `hits` event carries `knocked = true` when it pushed, and the client puffs `Status.Knock` only for those. *Why:* the client puffed at every unresisted Wind hit, so the Training Dummy, golems and the Guardian, which are never pushed, showed a gust on every hit, and a player reads the puff as "pushed" (the final review of checkpoint 2). Checkpoint 2's ruling R23. *Instead of:* the puff at every Wind hit, as built, with a line here saying so.

- **2026-12-12 — Statuses work on players in the arena, crowd control at half its time.** *Why:* every element should feel the same against a wizard as against a slime, but a chain of stuns and dazes must not lock a player down ([[battle-arena]]). *Instead of:* damage only in PvP.
- **2026-12-14 — Slows on players scale with the faster walk.** Players walk at 24 instead of 16 ([[combat-and-controls]]); the chill and the spores slow them to 13.5 (9 before), and a spell's slow in the Battle Arena is 24 times its factor (`ArenaService`'s `WALK` is `Config.WalkSpeed`). *Why:* the owner's "50% faster" ([[feedback-2026-12-14-compact-hud-and-run-speed]]); each slow keeps the share of the walk it took. *Instead of:* the old fixed speeds.
- **2026-12-14 — A stun on a player lasts its whole time, with a cap and a rest after it.** 2 s at most, then 4 s in which no stun takes. *Why:* the owner asked for a stun ([[feedback-2026-12-14-arena-combat-and-mythic-spells]]); halved to 0.25 s the one the game had was never felt. Reasons and what was rejected on [[battle-arena]]. On enemies nothing changed: a stun lasts its time × the enemy's `ccMult`.
- **2026-12-14 — A root, and ready spells with a status of their own.** `root` is a slow to nearly nothing that shows no frost; a ready spell's `status` replaces its element's and its `also` adds a second. *Why:* the mythic spells needed stronger control than their elements give (a deep freeze, a long stun, thorns that hold), and a root that looked like a chill would read as Frost. Still data: no element was changed, and forged spells keep their element's status. *Instead of:* a new element for each, or changing Lightning's stun for every Lightning spell.

## Related

[[elements]] · [[enemy-behavior]] · [[spell-system]] · [[modifiers]] · [[vfx-library]] · [[battle-arena]] · [[ready-spells]]
