---
type: entity
tags: [enemies, balance, combat]
aliases: [Glacial Titan, GlacialTitan, Titan, Glacier boss, stage 50 boss]
updated: 2026-12-17
reviewed: true
---
# Glacial Titan

The endless tower's boss of stage 50 (the Glacier's tenth arena, [[endless-tower]]): a 26-stud bearded giant in plates of glossy blue ice over white fur, a horned helm, ice-spiked fists and a fur loincloth on a studded belt. In its right hand it holds the game's own Silver Horns staff (Staff02, [[wizard-staffs]]), enlarged 3.2 times to 18 studs: the owner's idea. It throws spears of ice, brings down hail, and its stomps and novas slow.

## Current design

Code: `Types.GlacialTitan` in `EnemyService.luau`, `Brains.GlacialTitan` in `EnemyBrains.luau`, `glacialTitan` in `EnemyAnimation.client.luau`, the frost effects in `SpellEffectsController.luau` (`frost`, `hail`, `frostnova`, `frostlance`, the `icicle` shot, `enemyCharge`). The model, rig, materials and staff: [[tower-enemies]]. Shared rules: [[enemy-behavior]]. First guesses, to be tuned ([[open-questions]]).

| Stat | Value |
|---|---|
| Health | 4,400 (×2.47 at stage 50: 10,868) |
| Speed | 5.5 |
| Aggro / attack range | 96 / 16 |
| Attack cooldown | 2.8 s, 2.1 s below half health |
| XP / coins | 800 / 340 |
| Crowd control | durations × 0.25; cannot be pulled or pushed |
| Resists | Frost (takes 25 %), Water (50 %): a giant of ice. Its attacks are Frost |
| Slows | 2 s (`chill`); its spears half that, its nova half as long again |
| Body | radius 6.5, root 13 × 25.6 × 9; colliders: a body 12 × 13 × 8 and two legs 4.2 × 9 × 5 |

**Attacks**: a cycle of five, six below half health

| Pattern | What |
|---|---|
| Glacial Stomp | A player within 15: on the cycle's first step, and 45 % of the time on the others but the Nova. The right foot raised high for 1.15 s and stamped: a circle of 13 centred 6 in front, 42, a field of ice spikes and frost mist; it slows 2 s |
| Ice Spears | The staff drawn back while frost gathers at its head (0.75 s), then thrust: five spears of ice fly point first in a fan at the player (10° apart, to the player's distance and 2 more, 14 to 44 studs), leaving at 0.75 s (0.06 s later each step out), 0.3 s flight, circles of 4, 28 each; they slow 1 s |
| Hail | Staff and hand raised to the sky: for every player, a hailstone the size of a boulder falls on them (circle of 6, 1.6 s) and three more within 16 studs (circles of 5, 1.7 to 2.3 s), 30 each; they slow 2 s |
| Frost Lances | The staff lifted and driven down into the ice in a crouch: three lines of ice spikes burst up towards the player (5.5 wide, from 5 to 54 studs, 20° apart), filling over 1.15 s (0.15 s later on the sides), 32 |
| Summon | Arms spread: two [[frost-shardling|Frost Shardlings]] 14 studs away (at most three minions; with three it brings hail instead) |
| Blizzard Nova | Below half health only: a crouch, arms crossed, for 2.2 s while a circle of 28 round it fills, then ice bursts out of it, 40; it slows 3 s |
| Roar | Once, at half health: head back, arms out; it calls two more Frost Shardlings and attacks a quarter faster from then on |

**Motion**: ponderous strides; frost mist pours off its shoulders and snow falls round its head; frost wreathes its fists; its belt gem and eyes glow cold. The staff follows its right hand through every pose.

**In Mission 4** (since 2026-12-17, [[mission-4-map]]): on its ice dais in the throne at the top of the glacier wing, with two Frost Shardlings, it guards the first Golden Key, at strength 0.65 (2,860 health, its hits 0.65 ×, 13 essence) from its marker's `Strength`. Its fall does not complete the run (the mission's boss is the Lich).

## Decisions

- **2026-12-16 — The boss of stage 50, the Glacier's.** *Why:* the owner's six bosses, one every ten stages; recorded on [[endless-tower]].
- **2026-12-16 — It holds the Silver Horns, enlarged.** *Why:* the owner's idea ("titan could have silver horns"); the ice-blue staff belongs to it. Its sparkle grown with the staff hid the staff's head in Studio; the staffs' effects now grow as scale ^ 0.6. *Instead of:* the ice spear of the concept art.
- **2026-12-16 — Its frost slows.** *Why:* a frost giant's attacks should be felt beyond their damage, and slowing is the game's frost ([[status-effects]]).
- **2026-12-17 — Mission 4's first key guardian, at strength 0.65.** *Why:* a wing should end in a fight, but not one as long as the final; 0.65 brings it near the Behemoth's 2,400 health. *Instead of:* its full 4,400.

## Related

[[tower-enemies]] · [[frost-shardling]] · [[endless-tower]] · [[enemy-behavior]] · [[wizard-staffs]] · [[feedback-2026-12-16-tower-to-sixty]] · [[mission-4-map]]
