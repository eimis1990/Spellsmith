---
type: entity
tags: [enemies, balance, combat]
aliases: [Spore Shaman, Shaman, Mushroom wizard]
updated: 2026-12-13
reviewed: true
---
# Spore Shaman

A small mushroom wizard with a glowing staff. Mission 2's caster and healer: it stays back, mends its allies and blinks away from a player who closes in, so it is worth hunting first.

## Current design

Code: `Types.SporeShaman` in `EnemyService.luau`, `Brains.SporeShaman` in `EnemyBrains.luau`, `sporeShaman` in `EnemyAnimation.client.luau`. The model and its rig: [[mission-2-enemies]]. Shared rules: [[enemy-behavior]].

| Stat | Value |
|---|---|
| Health | 140 |
| Speed | 8 |
| Aggro radius | 44 (40 for a chest's guards); the [[enemy-behavior|alarm]] calls it to others' fights |
| Attack range | 32; it keeps 12 studs from a player (inside its territory, never off a ledge) |
| Attack cooldown | 2.8 s |
| XP / coins | 30 / 12 ([[progression]]) |
| Resists | Arcane, 50 %: a mage, raw magic washes over it |
| Body | radius 1.9, root 3 × 6.4 × 3, one collider 3 × 6.2 × 3 |

**Attacks and moves**

| Pattern | When | What |
|---|---|---|
| Spore Burst | two casts in three | Raises the staff for 0.7 s and thrusts it: three spore orbs arc from the staff's orb onto the player and 6 studs either side (circles of 5 and 4, landing 0.8 s after they leave, a tenth of a second apart), 14 damage each |
| Fungal Bloom | every third cast | Lifts the staff overhead and drives it down: a circle of 8 under the player that bursts with spores after 1.5 s, 22 damage |
| Mend | an ally within 34 studs below 70 % health (never a boss), at most every 9 s | Staff and free hand raised; a stream of green motes to the ally, which gets a third of its health back 0.8 s later |
| Blink | a player within 7 studs, at most every 7 s | Spins away in a puff of spores and reappears 15 studs further off (the first clear spot of five directions, on the same floor and inside its territory) |

**Motion**: waddles with its robe swaying, its legs stepping; floats a little as it breathes; the hat and its curled tip trail the body on a spring. The orb's light brightens as it casts, the eyes as it mends.

Five in Mission 2: on the hub, on the drowned temple's platform (key 1), two at the spore shrine (key 2), one in the crypt's yard (key 3). Below half health the [[mycelium-overlord]] calls two.

## Decisions

- **2026-12-13 — A support caster: mend and blink.** *Why:* the owner asked for interesting attacks with at least two patterns; a healer among brutes and toads changes which enemy to fight first. *Instead of:* a second plain ranged attacker.
- **2026-12-13 — Resists Arcane.** *Why:* by what it is: a mage ([[enemy-behavior]]).
- **2026-12-13 — Notices from further, and the alarm calls the others.** Territory 36 → 44 studs; a chest's guards' 40. *Why:* the owner: enemies "fights me one at the time or they have small area where I have to go close to them in order them to notice me" ([[feedback-2026-12-13-mission-2-map-rebuild]], [[enemy-behavior]]). *Instead of:* each enemy fighting alone from its old radius.

## Related

[[mission-2-enemies]] · [[enemy-behavior]] · [[mission-2-map]]
