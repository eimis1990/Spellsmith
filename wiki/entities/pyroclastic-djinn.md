---
type: entity
tags: [enemies, balance, combat]
aliases: [Pyroclastic Djinn, PyroclasticDjinn, Djinn, Inferno boss, stage 40 boss]
updated: 2026-12-17
reviewed: true
---
# Pyroclastic Djinn

The endless tower's boss of stage 40 (the Inferno's tenth arena, [[endless-tower]]): a 24-stud demon of black lava armour seamed with glowing fire, horns and a crown of flame, and wings of fire 17 studs across. In its right hand it holds the game's own Jeweled Crescent staff (Staff04, [[wizard-staffs]]), enlarged 2.6 times, its orange swirl turning round the crescent: the owner's idea. It fights from range with fire from the staff and the sky, and crushes whoever comes close.

## Current design

Code: `Types.PyroclasticDjinn` in `EnemyService.luau`, `Brains.PyroclasticDjinn` in `EnemyBrains.luau`, `pyroDjinn` in `EnemyAnimation.client.luau`, the fire effects in `SpellEffectsController.luau` (`magma`, `meteor`, `inferno`, `flamewave`, the `fireball` shot, the `fire` patch, `enemyCharge`). The model, rig, materials and staff: [[tower-enemies]]. Shared rules: [[enemy-behavior]]. First guesses, to be tuned ([[open-questions]]).

| Stat | Value |
|---|---|
| Health | 3,400 (×2.17 at stage 40: 7,378) |
| Speed | 6 |
| Aggro / attack range | 96 / 16 |
| Attack cooldown | 2.7 s, 2.025 s below half health |
| XP / coins | 650 / 280 |
| Crowd control | durations × 0.25; cannot be pulled or pushed |
| Resists | Fire (takes 25 %), Earth (50 %): armour of black lava rock. Its attacks are Fire |
| Body | radius 6, root 12 × 23.6 × 8; colliders: a body 10 × 12 × 6.5 and two legs 3.6 × 8 × 4.2 |

**Attacks**: a cycle of five, six below half health

| Pattern | What |
|---|---|
| Lava Slam | A player within 15: on the cycle's first step, and 45 % of the time on the others but the Nova. The left fist raised for 1.1 s and driven into the ground in a crouch: a circle of 12 centred 8 in front, 40, the ground erupting in fire |
| Fireball Volley | The staff levelled at the player while a ball of fire swells at its head (0.8 s), jolting as it fires three fireballs: at the player and 7 studs to either side, leaving at 0.8, 1.02 and 1.24 s (0.55 s flight), circles of 6, 30 each, each leaving a patch of fire (radius 4.5) for 2.5 s, 5 a tick |
| Meteor Rain | Staff and claw raised to the sky, head back, wings spread: for every player, a burning rock falls on them (circle of 6, 1.6 s) and three more within 16 studs (circles of 5.5, 1.7 to 2.3 s), 30 each |
| Flame Wave | The staff drawn back to its right and swept low across: three waves of fire race out along the ground towards the player (6 wide, from 5 to 52 studs, 22° apart), filling over 1.15 s (0.15 s later on the sides), 32 |
| Summon | Arms spread: two [[cinder-scamp|Cinder Scamps]] 14 studs away (at most three minions; with three it rains meteors instead) |
| Inferno Nova | Below half health only: a deep crouch, wings folded, for 2 s while a circle of 26 round it fills, then fire bursts out of it in a ring, 38 |
| Roar | Once, at half health: head back, wings and arms spread, a shockwave; it calls a [[cinder-scamp|Cinder Brute]] and attacks a quarter faster from then on |

**Motion**: slow, heavy strides; the flame wings beat slowly (spread wide for its big moments, folded in its crouch); its heart of lava pulses; tall flames burn on its crown and wing tips; embers rise off its body and its left hand. The staff follows its right hand through every pose.

**In Mission 4** (since 2026-12-17, [[mission-4-map]]): in its lava-ringed circle before the step temple in the forge at the top of the caldera wing, with two Cinder Scamps, it guards the second Golden Key, at strength 0.65 (2,210 health, its hits 0.65 ×, 13 essence) from its marker's `Strength`. Its fall does not complete the run (the mission's boss is the Lich).

## Decisions

- **2026-12-16 — The boss of stage 40, the Inferno's.** *Why:* the owner: six bosses, one every ten stages, make sixty stages; fire first after the Grotto, ice at 50, the Lich last. *Instead of:* a boss order by element wheel.
- **2026-12-16 — It holds the Jeweled Crescent, enlarged.** *Why:* the owner's idea ("djin could have Jeveled staff"); the staff's orange crescent matches its fire, and its own effects come with it, grown more gently than the staff (scale ^ 0.6) so they do not swamp it. *Instead of:* a lava staff modelled for it.
- **2026-12-16 — Ranged first, not all on the ground.** *Why:* the owner wants bosses that "fire different kind of attacks like a blast, or arrow": fireballs from the staff, meteors from the sky and waves along the ground, the slam only up close. *Instead of:* the earlier bosses' ground circles and lines alone.
- **2026-12-17 — Mission 4's second key guardian, at strength 0.65.** *Why:* as the Titan's: a wing ends in a fight shorter than the final one. *Instead of:* its full 3,400.

## Related

[[tower-enemies]] · [[cinder-scamp]] · [[endless-tower]] · [[enemy-behavior]] · [[wizard-staffs]] · [[feedback-2026-12-16-tower-to-sixty]] · [[mission-4-map]]
