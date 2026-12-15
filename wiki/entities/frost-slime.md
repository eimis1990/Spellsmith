---
type: entity
tags: [enemies, balance]
aliases: [Frost Slime]
updated: 2026-12-14
reviewed: true
---
# Frost Slime

A tougher slime that punishes relying on Frost and slows players who stand near it.

## Current design

Code: `Types.FrostSlime` in `EnemyService.luau`. Shared rules: [[enemy-behavior]].

Three swept ice blades rise from a broad, translucent blue jelly body. Its mantle is 25% wider and 13% taller than the green slime’s, and fine branching lines cross the ice faces. The body stretches on ascent and settles on landing. Its rigid crest rocks through a smaller arc than the green slime’s fern. A faint ground disc shows the 12-stud slowing radius. See [[animated-forest-path-enemies-2026-12-08]].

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
| Frost damage taken | 25%, and it is never slowed ([[enemy-behavior]]) |
| Aura | Players within 12 studs move at speed 13.5 instead of 24 (`Config.SlowedWalkSpeed` and `Config.WalkSpeed`, since 2026-12-14; 9 instead of 16 before), and the HUD shows "Chilled" |

Four live in [[mission-1-forest-path]]: three in the frost glade, (-12, -206), (12, -210), (0, -226), and one in the ice hollow, (-46, -266). Its plate says "Resists Frost". Measured in playtest: Ice Bolt dealt 5, Fireball 22, a Lightning bolt 29.

## Decisions

- **2026-12-07 — Resists Frost and slows nearby players, from the brief.** *Why:* shows why switching elements matters.
- **2026-12-07 — Resistance is 25% damage taken, plus slow immunity.** *Why:* strong enough that the damage number makes the lesson obvious. First guess.
- **2026-12-07 — Homes moved with the frost glade, and one more in the ice hollow.** The glade's centre moved from (0, -204) to (0, -214). *Why:* layout B; the dead-end pocket needs a reason to visit ([[mission-1-forest-path]]).
- **2026-12-08 — Give the crest the sweep of the reference.** Use three asymmetrical cut-ice blades over a low, wide body. *Why:* The owner wanted the first concept reflected in the model. *Instead of:* Three narrow, evenly shaped spikes. [[feedback-2026-12-08-slime-and-crab-models]]

- **2026-12-08 — Give the ice crest weight.** *Why:* the crystal should read as solid even as the jelly deforms. *Instead of:* three rectangular spikes welded to an oval. [[animated-forest-path-enemies-2026-12-08]]
- **2026-12-08 — Health and resistance kept.** 90 health is four Fireballs; the quarter damage from Frost and no slow stay as they were. The slow immunity now follows from the rule that a resisted element's status does not apply ([[enemy-behavior]]).
- **2026-12-14 — The chill keeps its share of the walk: 13.5 of 24.** Players walk at 24 since that day ([[combat-and-controls]]); the chill slows them to `Config.SlowedWalkSpeed`, the same 56% as 9 of 16. *Why:* the owner asked players to run half again as fast ([[feedback-2026-12-14-compact-hud-and-run-speed]]); a chill at the old 9 would have become a far harsher slow. *Instead of:* keeping 9.

## Related

[[enemy-behavior]] · [[elements]] · [[status-effects]] · [[green-slime]]
