---
type: entity
tags: [enemies, balance]
aliases: [Frost Slime]
updated: 2026-12-08
reviewed: true
---
# Frost Slime

A tougher slime that punishes relying on Frost and slows players who stand near it.

## Current design

Code: `Types.FrostSlime` in `EnemyService.luau`. Shared rules: [[enemy-behavior]].

It shares the [[green-slime]] model builder and hop. Its pale blue oval is 4 studs wide, 3 tall and 4 deep, with the same bead eyes and white highlight. Three pale rectangular ice spikes rise from its back. A faint blue disc under it shows the full 12-stud radius of its slowing aura.

| Stat | Value |
|---|---|
| Health | 90 |
| Speed | 9 (hops while moving) |
| Attack | 8 damage, melee, every 1.2 s, range 6 |
| Aggro radius | 30 |
| XP | 20 |
| Coins | 8 ([[progression]]) |
| Respawn | None: it spawns once for a mission run ([[missions]]) |
| Body radius | 2.2 |
| Frost damage taken | 25% |
| Immune to | slow |
| Aura | Players within 12 studs move at speed 9 instead of 16, and the HUD shows "Chilled" |

Four live in [[mission-1-forest-path]]: three in the frost glade, (-12, -206), (12, -210), (0, -226), and one in the ice hollow, (-46, -266). Measured in playtest: Ice Bolt dealt 5, Fireball 22.

## Decisions

- **2026-12-07 — Resists Frost and slows nearby players, from the brief.** *Why:* shows why switching elements matters.
- **2026-12-07 — Resistance is 25% damage taken, plus slow immunity.** *Why:* strong enough that the damage number makes the lesson obvious. First guess.
- **2026-12-07 — Homes moved with the frost glade, and one more in the ice hollow.** The glade's centre moved from (0, -204) to (0, -214). *Why:* layout B; the dead-end pocket needs a reason to visit ([[mission-1-forest-path]]).

## Related

[[enemy-behavior]] · [[elements]] · [[status-effects]] · [[green-slime]]
