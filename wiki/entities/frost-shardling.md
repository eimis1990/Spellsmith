---
type: entity
tags: [enemies, balance, combat]
aliases: [Frost Shardling, FrostShardling, Glacier minion]
updated: 2026-12-17
reviewed: true
---
# Frost Shardling

The endless tower's Glacier minion (stages 41 to 49, and on the 50th beside the [[glacial-titan]]), also one of the Crypt's three kinds: a stocky horned ice troll 6.5 studs tall, faceted plates of blue ice over a white fur collar, loincloth and cuffs, ice crystals on its shoulders and forearms, glowing pale eyes. Its hits are cold: they slow.

## Current design

Code: `Types.FrostShardling` in `EnemyService.luau`, `Brains.FrostShardling` in `EnemyBrains.luau`, `frostShardling` in `EnemyAnimation.client.luau`. The model, rig and materials: [[tower-enemies]]. Shared rules: [[enemy-behavior]]. First guesses, to be tuned ([[open-questions]]).

| Stat | Value |
|---|---|
| Health | 420 |
| Speed | 9.5 |
| Aggro / attack range | 46 / 24 |
| Attack cooldown | 2.2 s (its claws 1.87 s) |
| XP / coins | 80 / 32 |
| Resists | Frost (takes 25 %): it is ice. Its attacks are Frost |
| Slows | 1.5 s (`chill`) |
| Body | radius 2.4, root 3.8 × 6.4 × 3.4 |

| Attack | What |
|---|---|
| Frost Claws | A player within 7: the right claw winds back for 0.5 s and rakes across, then the left: two circles of 4.5 centred 3.8 in front, at 0.5 and 0.85 s, 20 each; the second freezes (slows 1.5 s) |
| Ice Shard | Within 24: it snaps a shard off and hurls it with the right arm: a spear of ice flying point first (0.6 s, 0.4 s flight) onto a circle of 4, 18, slowing who it hits 1.5 s |

It closes in until it is 6 studs from its player. **Motion**: a heavy, rolling stride, its tail swaying; frost mist sinks off its shoulders and snow drifts down round it.

**In Mission 4** (since 2026-12-17): on the snowfield, across the glacier wing and guarding the first key with the Titan ([[mission-4-map]]).

## Decisions

- **2026-12-16 — Its hits slow.** *Why:* it is the Glacier's minion, and the Frost Slime's aura already taught that frost slows ([[status-effects]]); a slow is what makes two minions' claws dangerous. *Instead of:* plain damage.

## Related

[[tower-enemies]] · [[glacial-titan]] · [[endless-tower]] · [[enemy-behavior]] · [[feedback-2026-12-16-tower-to-sixty]] · [[mission-4-map]]
