---
type: entity
tags: [enemies, balance]
aliases: [Green Slime, Slime, Greeter slime]
updated: 2026-12-07
reviewed: true
---
# Green Slime

The weakest enemy and the first thing a new player fights. Two Fireballs kill it.

## Current design

Code: `Types.GreenSlime` in `src/ServerScriptService/Spellsmith/EnemyService.luau`. Shared rules: [[enemy-behavior]].

| Stat | Value |
|---|---|
| Health | 35 |
| Speed | 7 (hops while moving) |
| Attack | 3 damage, melee, every 1.5 s, range 5.5 |
| Aggro radius | 26 (the greeter: 50 on its first spawn) |
| XP | 10 |
| Respawn | 4 s |
| Body radius | 1.8 |

- Five live in the combat arena ([[arena-map]]). The center one is the greeter that walks up to a new player.
- The [[crystal-guardian]] summons them as minions; those have an aggro radius of 60 and do not respawn.
- No resistances or immunities.

## Decisions

- **2026-12-07 — Dies to two Fireballs.** *Why:* the brief wants the first kill within about 10 seconds.
- **2026-12-07 — Damage lowered from 6 to 3, attack interval raised from 1.2 s to 1.5 s, speed from 8 to 7.** In playtest an idle new player died too quickly.
- **2026-12-07 — Aggro radius lowered from 45 to 26, with one greeter at 50.** *Why:* keeps the spawn pad and forge safe after the first fight. See [[enemy-behavior]].

## Related

[[enemy-behavior]] · [[frost-slime]] · [[crystal-guardian]] · [[progression]]
