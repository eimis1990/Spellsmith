---
type: entity
tags: [enemies, balance, combat]
aliases: [Venom Spitter, Frog, Toad, Spitter]
updated: 2026-12-13
reviewed: true
---
# Venom Spitter

A crystal-backed toad that keeps its distance and spits venom. Mission 2's ranged skirmisher: it teaches players to keep moving and to step out of what is left on the ground.

## Current design

Code: `Types.VenomSpitter` in `EnemyService.luau`, `Brains.VenomSpitter` in `EnemyBrains.luau`, `venomSpitter` in `EnemyAnimation.client.luau`. The model and its rig: [[mission-2-enemies]]. Shared rules: [[enemy-behavior]].

| Stat | Value |
|---|---|
| Health | 110 |
| Speed | 10, in leaps (since 2026-12-13, `leap` in its `Types`): from rest it jumps (jump power 30, about 0.31 s in the air) and moves at 2.2 × its speed only while in the air, stops dead where it lands, rests 0.25 to 0.45 s and leaps again |
| Aggro radius | 42 (40 for a chest's guards); the [[enemy-behavior|alarm]] calls it to others' fights |
| Attack range | 30; it backs away from a player nearer than 10 (not out of its territory, never off a ledge) |
| Attack cooldown | 2.4 s |
| XP / coins | 22 / 9 ([[progression]]) |
| Resists | Water, 50 % and never soaked: water runs off a toad |
| Body | radius 2.3, root 4.2 × 3.6 × 4.4, one collider 4.2 × 3.4 × 4.6 |

**Attacks** (the server picks by distance)

| Pattern | When | What |
|---|---|---|
| Venom Glob | the player 12 to 30 studs away | Head back and throat swelling for 0.65 s, then a lunge: a glob arcs to where the player stood (circle of 5 studs, shown at once, lands 0.7 s after it leaves), 12 damage, and leaves a glowing venom puddle of 5 studs for 4 s that hurts 3 every 0.5 s |
| Toxic Spray | the player nearer than 12 | 0.5 s windup, then three quicker globs in a fan (±26°) at 7 to 11 studs, each a circle of 4, 9 damage |
| Retreat | the player nearer than 10 and the attack not ready | hops back 8 studs from them |

**Motion**: leaps (the server makes it jump, and it moves only in the air: it never glides along the ground); rising, the hind legs kick back and the front legs reach; falling, the legs reach for the ground; it squats on landing. Its throat and belly swell as it breathes, its head looks about. The belly's light brightens as the throat swells before a spit.

Five in Mission 2: one by the stream in the meadow, two on the mushroom hub, two in the pond wing guarding the first key ([[mission-2-map]]). The [[mycelium-overlord]] summons them two at a time.

## Decisions

- **2026-12-13 — A ranged toad whose spit lingers.** *Why:* the owner's lineup puts it second, after the slime; a ranged enemy that leaves puddles teaches the next lesson after melee slimes, and its two patterns change with distance so standing close is no answer. *Instead of:* a second melee enemy.
- **2026-12-13 — Resists Water.** *Why:* every enemy partly resists one element by what it is; a toad shrugs off water ([[enemy-behavior]]).
- **2026-12-13 — Notices from further, and the alarm calls the others.** Territory 34 → 42 studs; a chest's guards' 40. *Why:* the owner: enemies "fights me one at the time or they have small area where I have to go close to them in order them to notice me" ([[feedback-2026-12-13-mission-2-map-rebuild]], [[enemy-behavior]]). *Instead of:* each enemy fighting alone from its old radius.
- **2026-12-13 — It leaps from rest to rest instead of gliding between hops.** It moves only while airborne, 2.2 times faster, stops the moment it lands (on the Humanoid's Landed state) and rests before the next leap. In a playtest, sampled 20 times a second for 6 s, it moved in 14 of 15 samples in the air and in none of 87 on the ground. *Why:* the owner: "frog enemies kinda slides after jumps, should be just jumping not sliding a ground" ([[feedback-2026-12-13-arena-trail-select-music]]). *Instead of:* walking every step and jumping now and then, as the slimes still do (they are slimes: they glide).

## Related

[[mission-2-enemies]] · [[enemy-behavior]] · [[mission-2-map]] · [[mycelium-overlord]]
