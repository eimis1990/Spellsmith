---
type: entity
tags: [enemies, balance, combat]
aliases: [Spore Stalker, Stalker, Treant]
updated: 2026-12-14
reviewed: true
---
# Spore Stalker

A hunched treant of bark and moss under a curled violet mushroom cap, a garden of mushrooms and pale green spore pods on its back. Mission 3's area-denial enemy: it fills the ground with spore clouds that hurt and slow, and its root claws punish a player who closes in.

## Current design

Code: `Types.SporeStalker` in `EnemyService.luau`, `Brains.SporeStalker` in `EnemyBrains.luau`, `sporeStalker` in `EnemyAnimation.client.luau`. The model and its rig: [[mission-3-enemies]]. Shared rules: [[enemy-behavior]].

| Stat | Value |
|---|---|
| Health | 200 |
| Speed | 9 |
| Aggro radius | 44 (40 for the chest's guards); the [[enemy-behavior|alarm]] calls it to others' fights |
| Attack range | 30; it keeps 9 to 21 studs from its target, backing off a player nearer than 9 (not out of its territory) |
| Attack cooldown | 2.4 s |
| XP / coins | 40 / 17 ([[progression]]) |
| Resists | Nature, 50 % and never poisoned: a walking spore garden. Its attacks are Nature |
| Body | radius 2.4, root 4.5 × 8.6 × 4, one collider 4 × 8.4 × 3.6 |

**Attacks**

| Pattern | When | What |
|---|---|---|
| Spore Spit | at range, most casts | Chest and head thrown back for 0.7 s, then a heave: a spore glob arcs onto the player (circle of 4.5, 0.75 s flight), 14 damage, and bursts into a spore cloud of 6 for 4 s |
| Root Claw | the player within 8 | The right claw swings across (circle of 5, 0.55 s), then the left (circle of 5, 1.05 s), 16 each |
| Toxic Exhale | every third cast with the player within 14 | Its chest swells and its arms spread for 0.9 s, then it breathes out a cloud of 11 round itself for 4.5 s |
| Root Snare | every fourth cast | Both claws raised and driven into the ground: roots burst under the player (circle of 5, 1.1 s), 16 damage, and hold them: slowed for 2 s |

A spore cloud hurts who stands in it 3 every 0.5 s and slows them for a second after each tick (walking speed 13.5 of 24 since 2026-12-14, 9 of 16 before; the HUD shows "Spored").

**Motion**: a lurching stride with its claws dangling, the cap and the back's mushrooms trailing on a spring; the eyes glow magenta, the caps' spots and gills pale blue, the pods green; the pods blaze when it exhales.

Eight in Mission 3: five in the Spore Marsh (three guard the first key on the island), one on the quarry's terrace, one in the courtyard, one in the caverns' east hall ([[mission-3-map]]).

## Decisions

- **2026-12-13 — Clouds that slow, not just hurt.** *Why:* the owner's lineup: "releases toxic spore clouds that damage and slow players over time"; the slow uses the same walking speed as the Frost Slime's chill, shown as "Spored". *Instead of:* a damage-only puddle like the Venom Spitter's.
- **2026-12-13 — Resists Nature.** *Why:* it is the grotto's own growth ([[enemy-behavior]]).
- **2026-12-13 — Notices from further, and the alarm calls the others.** Territory 36 → 44 studs, the chest's guards' 30 → 40. *Why:* the owner: enemies "fights me one at the time or they have small area where I have to go close to them in order them to notice me" ([[feedback-2026-12-13-mission-2-map-rebuild]], [[enemy-behavior]]). *Instead of:* each enemy fighting alone from its old radius.

## Related

[[mission-3-enemies]] · [[enemy-behavior]] · [[mission-3-map]] · [[status-effects]]
