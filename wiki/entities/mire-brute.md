---
type: entity
tags: [enemies, balance, combat]
aliases: [Mire Brute, Brute, Moss golem, Stone golem (Mission 2)]
updated: 2026-12-13
reviewed: true
---
# Mire Brute

A mossy stone giant with glowing mushrooms on its shoulders. Mission 2's heavy: slow and tough, with an answer for every range.

## Current design

Code: `Types.MireBrute` in `EnemyService.luau`, `Brains.MireBrute` in `EnemyBrains.luau`, `mireBrute` in `EnemyAnimation.client.luau`. The model and its rig: [[mission-2-enemies]]. Shared rules: [[enemy-behavior]].

| Stat | Value |
|---|---|
| Health | 320 |
| Speed | 7 |
| Aggro radius | 44 (40 for a chest's guards); the [[enemy-behavior|alarm]] calls it to others' fights |
| Attack cooldown | 2.6 s (the charge its own 8 s) |
| XP / coins | 60 / 26 ([[progression]]) |
| Crowd control | Durations × 0.5; cannot be pulled or pushed |
| Resists | Earth, 50 % and never cracked: it is made of stone |
| Body | radius 3.4, root 6 × 10.6 × 4.4; colliders: a torso 7.4 × 5.6 × 4.4 and two legs |

**Attacks** (by distance)

| Pattern | When | What |
|---|---|---|
| Ground Slam | the player within 9.5 studs | Both fists raised overhead for 1 s, brought down in a squat: a circle of 11 round itself, 30 damage |
| Mire Charge | the player 12 to 28 studs away, every 8 s | A crouch with its head down for 0.8 s while a band 7 studs wide shows its path, then a rush at 40 studs a second; a player it runs into takes 26 and is shoved 12 studs aside on their own client. The path is cut short before a drop or a wall, so it never leaves its terrace; with no room to run (under 6 studs) it does something else |
| Boulder Toss | the player 16 to 46 studs away | Its right arm swings back and over, the chest twisting, for 0.9 s: a boulder arcs to where the player stood (circle of 6, lands 0.85 s later), 24 damage and a shake |

**Motion**: heavy strides, the hips bobbing and turning, the arms swinging against the legs, the shoulder mushrooms wobbling on a spring. Its eyes flare during a windup.

Four in Mission 2: one at the spore shrine (key 2), one on the way up to the crypt, two in the crypt's yard (key 3) ([[mission-2-map]]).

## Decisions

- **2026-12-13 — Three attacks by range.** *Why:* "at least 2 patterns"; a heavy that only slams is beaten by staying away, one that charges and throws is not. The charge keeps its own cooldown so a player who keeps their distance meets it between the other attacks (in a first playtest it closed in and slammed before the charge was ready). *Instead of:* the [[armored-golem]]'s single slam.
- **2026-12-13 — Resists Earth.** *Why:* it is stone ([[enemy-behavior]]).
- **2026-12-13 — Notices from further, and the alarm calls the others.** Territory 38 → 44 studs; a chest's guards' 40. *Why:* the owner: enemies "fights me one at the time or they have small area where I have to go close to them in order them to notice me" ([[feedback-2026-12-13-mission-2-map-rebuild]], [[enemy-behavior]]). *Instead of:* each enemy fighting alone from its old radius.

## Related

[[mission-2-enemies]] · [[enemy-behavior]] · [[armored-golem]] · [[mission-2-map]]
