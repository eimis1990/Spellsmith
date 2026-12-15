---
type: entity
tags: [spells, balance]
aliases: [Behaviors, Projectile, Burst, Vortex, Barrage, Nova, Wave, Orb, Beam, Meteor, Rain]
updated: 2026-12-15
reviewed: true
---
# Behaviors

The second of a spell's three runes. A behavior decides how the spell travels and where its impacts land. There are ten: Projectile is owned from the start, and the other nine are bought in the [[spells-market]] from their level.

## Current design

Code: `SpellDefinitions/Behaviors.luau` (the numbers), `SpellService/Behaviors.luau` (one server executor each), the limits in `Config.luau`, one client handler each in `SpellEffectsController.luau` ([[effects-and-audio]]).

| Behavior | Base damage | Cooldown | Mana | Shape | Tier | Price | Level |
|---|---|---:|---:|---|---:|---:|---:|
| Projectile | 22 | 0.65 s | 8 | Bolt: speed 90, range 95, hit radius 1.5 | 1 | free | start |
| Burst | 38 | 2.5 s | 25 | Radius 10 at the aimed spot | 2 | 150 | 1 |
| Vortex | 9 per tick, 8 ticks | 5 s | 40 | Radius 12 at the aimed spot for 4 s, a tick every 0.5 s | 3 | 300 | 3 |
| Barrage | 11 per bolt | 1.5 s | 16 | 5 bolts in a 36° fan, speed 80, range 70 | 1 | 450 | 4 |
| Nova | 30 | 3 s | 26 | Radius 12 round the caster, enemies thrown back 10 studs | 2 | 550 | 5 |
| Wave | 30 | 3.5 s | 30 | A wall 12 wide rolling 42 studs at 45 a second | 2 | 650 | 6 |
| Orb | 8 per pulse | 5 s | 38 | Speed 18, range 48, hits within 4.5 every 0.3 s | 2 | 800 | 8 |
| Beam | 12 per tick, 5 ticks | 4 s | 32 | Charge 0.35 s, then a ray 45 long and 3 wide for 1 s, a tick every 0.2 s | 3 | 1,000 | 9 |
| Meteor | 70 | 6 s | 45 | Radius 9 at the aimed spot, landing 1.1 s after the cast | 3 | 1,200 | 11 |
| Rain | 14 per drop | 7 s | 50 | 15 drops in 3 s over radius 10 round the aimed spot, each hitting within 3.2 | 3 | 1,400 | 13 |

Tier: how heavy a forged spell of the behavior looks, sounds and feels, one more when overcharged ([[spell-tiers]]).

**Projectile**: speed 90 studs/s (× the element's bolt speed), range 95, hit radius 1.5. Cast at a target it flies to the middle of its body, led if it is moving; cast at the ground it flies at its own height over the ground, along slopes (since 2026-12-14; level in the aim direction before: [[combat-and-controls]]). It hits the first enemy in its path, tested in three dimensions, shoving it 1 stud along the bolt's flight ([[status-effects]]). Stops on map geometry such as trees and pillars, except parts marked `SpellsPass` (the lobby training ground's fence and the reeds and stems of the lobby's stream and pond), which it flies through (`wallHit` in `SpellService/init.luau`).

**Burst**: instant explosion of radius 10 at the aimed spot, up to 60 studs from the caster. Hits up to 12 enemies.

**Vortex**: an area of radius 12 at the aimed spot (up to 60 studs away) for 4 s. Every 0.5 s it damages up to 8 enemies inside and pulls them to its center at speed 15. Pulled enemies cannot attack. A player can have 2 alive; casting a third removes the oldest. A ready spell's storm can end in a last blast (since 2026-12-14; Singularity only): `finale = { radius, power }`, `power` ticks' damage over `radius` when the storm runs its full time, not when it is cut short.

**Barrage**: five bolts fanned evenly over 36° round the aim, each a Projectile's bolt (speed 80 × the element's bolt speed, range 70, hit radius 1.5) that strikes the first enemy in its path. Each bolt's hit is an impact of its own, so the modifier acts on each. The fan is aimed as a Projectile is. A ready spell's numbers can make the bolts seekers (since 2026-12-14; Astral Barrage only): `homing`, the degrees a second each bolt turns towards the target the cast was aimed at (or the one nearest the aimed spot); `loft`, the degrees they leave above the aim, to arc down onto it; `stagger`, the seconds from one bolt's launch to the next's.

**Nova**: a ring bursts out from the caster. Every enemy within 12 studs of them is hit (up to 12), then pushed 10 studs straight away from them (× the enemy's `ccMult`; golems and the Guardian are not moved). An enemy at the very centre is pushed along the cast's direction. An enemy being pulled is not pushed, so a Nova with Gravity drags enemies in to the caster ([[status-effects]]).

**Wave**: a wall 12 wide starts in front of the caster and rolls 42 studs forward at 45 a second (about 0.9 s). It passes through enemies and hits each once, 12 at most, as its front reaches their body: an enemy counts when its body overlaps the strip the front crossed and lies within half the wall's width plus its own radius of the line. It does not stop at walls. With a ready spell's `push` (since 2026-12-14; Worldbreaker 10, Tsunami 28) it throws each enemy it hits that many studs the way it rolls.

**Orb**: a slow orb (18 a second, range 48) flies from in front of the caster through enemies, and every 0.3 s hits everything within 4.5 of it (6 at most): about eight pulses over its 2.7 s. It stops at a wall or at the end of its range. A player can have 2 alive.

**Beam**: a charge of 0.35 s, then a ray 45 long and 3 wide hits everything on it every 0.2 s for 1 s (5 ticks), up to 8 enemies a tick, nearest first. The ray starts 2 studs in front of the caster and follows them; it stops at the first wall; it ends early if the caster dies, leaves or is stunned. One beam a player: a new one ends the old. Since 2026-12-14 it is aimed at the target's body and, while it fires, swings after its caster's aim at 70° a second (`Config.BeamTurn`), or at its spell's own `turn` (Dragon's Breath 110, Glacial Lance 40): the server turns it every frame towards the aim the caster's client sends ten times a second, or towards the target it was cast at, and tells the clients its new direction (`beamDir`) at most every 0.1 s. A ready spell's `flare` widens it by that many studs a stud on each side, a cone (Dragon's Breath: 0.26, 5 wide at the wand and 29 at 46 studs). Until then its direction was fixed at the cast. Test Spell's beam keeps its line.

**Meteor**: a circle of radius 9 marks the aimed spot (up to 60 studs away); 1.1 s later the meteor lands there and hits up to 12 enemies.

**Rain**: a circle of radius 10 marks the aimed spot (up to 60 studs away); for 3 s, 15 strikes fall there, one every 0.2 s, at random points spread evenly over the circle, each hitting up to 6 enemies within 3.2 of it. One rain a player: a new one ends the old. Every rain ends with an end event for clients, so its circle goes with its last drop.

Roles: Projectile is the sustainable single-target spell, Burst clears a group at once, Vortex holds a group in place. Barrage covers a cone at short range, Nova clears space round the caster, Wave sweeps a lane, Orb grinds through a crowd slowly, Beam pours damage down a line, Meteor is the biggest single blow after a warning, Rain covers an area for seconds.

Every behavior that lands several impacts (Barrage's bolts, a Wave's steps, an Orb's pulses, a Beam's ticks, a Rain's drops, a Vortex's ticks) triggers the modifier on each of them, within the cast's budget of 12 modifier impacts ([[modifiers]], [[spell-system]]).

**Known limitations**

- The client draws the beam from the caster's wand to where the server's ray ends, the first wall included, measured every frame the same way (since 2026-12-09, [[effects-and-audio]]); from right behind the caster the start of the beam is partly hidden by their body.
- A beam, a bolt or an orb starts 2 studs in front of the caster, so it can start on the far side of a thin wall.
- A wave's hit test is 2D and ignores map geometry.

## Decisions

- **2026-12-07 — Three behaviors with cooldowns from the brief.**
- **2026-12-07 — Vortex pull is implemented as forced movement.** Enemies walk to the center instead of being dragged by physics. *Why:* simple and predictable with Humanoid enemies. Golems and the boss ignore it ([[status-effects]]).
- **2026-12-07 — Two vortexes per player.** *Why:* the brief asks to limit persistent spells.
- **2026-12-07 — Cast range 60 for placed spells.** *Why:* keeps targets on screen and stops casting across the map.
- **2026-12-08 — Seven new behaviors: Barrage, Nova, Wave, Orb, Beam, Meteor and Rain.** The numbers are Claude's proposal. *Why:* the owner asked for seven more behaviors and for variety: projectiles of different kinds, "beam like (like from dragon ball there was a kamehame and similar attacks)" spells, and area spells "where we have that projection circle on ground" ([[feedback-2026-12-08-spells-market]]); they answered "all good". Meteor and Rain mark their circle before they land. First guesses.
- **2026-12-08 — Behaviors are bought, from a level.** Projectile is free; Burst costs 150 at level 1, and so on up to Rain at 1,400 from level 13 ([[progression]]). *Instead of:* unlocks by defeats (Burst at the third, Vortex at the eighth), which this supersedes.
- **2026-12-08 — Each impact of a multi-impact behavior triggers the modifier, within the budget.** *Why:* as Vortex ticks already did; one budget of 12 per cast keeps it bounded. Persistent behaviors are capped per player as vortexes are. *Instead of:* a modifier once per cast.
- **2026-12-09 — A wave's hit test counts the enemy's body.** An enemy is hit when its body overlaps the wall, as the beam's ray counts it. *Why:* a 12-wide wall would otherwise pass visibly through a Crystal Guardian (radius 5) whose centre was just outside 6 studs. Claude's ruling during the build (ruling R13). *Instead of:* testing the enemy's centre against half the width.
- **2026-12-09 — A rain always ends with an end event.** `rainEnd` is sent whether the rain ran out or was cut short by a new one or by its caster leaving. *Why:* without it a cut-short rain left its circle on the ground. Claude's ruling (ruling R14). *Instead of:* no end event.
- **2026-12-12 — Each behavior has a tier, 1 to 3.** Projectile and Barrage 1; Burst, Nova, Wave and Orb 2; Vortex, Beam, Meteor and Rain 3 ([[spell-tiers]]). *Why:* the behavior decides how big a spell lands, and so how heavy it should feel. Claude's call. *Instead of:* a tier computed from damage.
- **2026-12-14 — Bolts and beams are aimed at bodies, and a beam swings.** Reasons and what was rejected on [[combat-and-controls]].
- **2026-12-14 — Four behaviors learn a ready spell's extra numbers.** A Barrage's `homing`, `loft` and `stagger`, a Beam's `turn` and `flare`, a Vortex's `finale` and a Wave's `push` do nothing unless a ready spell's signature numbers set them, so no forged spell changed. *Why:* the mythic spells' shapes (seeking comets, a cone, a black hole that detonates, a wave that carries) had to stay recipes of three runes cast by the same executors ([[ready-spells]], [[spell-system]]). *Instead of:* new behaviors for each, which would also have had to be sold as runes, or code for each spell.

## Related

[[spell-system]] · [[spell-tiers]] · [[combat-and-controls]] · [[elements]] · [[modifiers]] · [[ready-spells]] · [[spells-market]] · [[mana-and-cooldowns]] · [[effects-and-audio]]
