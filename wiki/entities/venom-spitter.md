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
| Speed | 10, in hops (jump power 30, a hop every 0.6 to 1 s) |
| Aggro radius | 34 |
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

**Motion**: hops (the server makes it jump); rising, the hind legs kick back and the front legs reach; falling, the legs reach for the ground; it squats on landing. Its throat and belly swell as it breathes, its head looks about. The belly's light brightens as the throat swells before a spit.

Five in Mission 2: one by the stream in the meadow, two on the mushroom hub, two in the pond wing guarding the first key ([[mission-2-map]]). The [[mycelium-overlord]] summons them two at a time.

## Decisions

- **2026-12-13 — A ranged toad whose spit lingers.** *Why:* the owner's lineup puts it second, after the slime; a ranged enemy that leaves puddles teaches the next lesson after melee slimes, and its two patterns change with distance so standing close is no answer. *Instead of:* a second melee enemy.
- **2026-12-13 — Resists Water.** *Why:* every enemy partly resists one element by what it is; a toad shrugs off water ([[enemy-behavior]]).

## Related

[[mission-2-enemies]] · [[enemy-behavior]] · [[mission-2-map]] · [[mycelium-overlord]]
