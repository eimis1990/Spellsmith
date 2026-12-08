---
type: entity
tags: [spells, balance]
aliases: [Elements, Fire, Frost, Lightning]
updated: 2026-12-08
reviewed: true
---
# Elements

The first of a spell's three runes. An element sets the spell's damage multiplier, its status effect and its look. Elements are pure data.

## Current design

Code: `Elements` table in `src/ReplicatedStorage/Spellsmith/SpellDefinitions.luau`.

| Element | Damage × | Mana × | Projectile speed × | Status ([[status-effects]]) | Unlocked at |
|---|---|---|---|---|---|
| Fire | 1.0 | 1.0 | 1.0 | Burn: 30% of the hit per second for 3 s | Start |
| Frost | 0.9 | 1.0 | 1.0 | Slow: half speed for 3 s | 1 defeat |
| Lightning | 1.3 | 1.1 | 2.4 | Stun: 0.5 s | 12 defeats |

| Element | Colors | Name adjective |
|---|---|---|
| Fire | Orange (255, 130, 40) to red (255, 60, 20) | Flame |
| Frost | Blue (110, 200, 255) to white (230, 245, 255) | Frost |
| Lightning | Purple (175, 100, 255) to pale (235, 215, 255) | Thunder |

| Element | Resisted by ([[enemy-behavior]]) |
|---|---|
| Fire | [[armored-golem]] (takes 50%, never burns) |
| Frost | [[frost-slime]] (25%, never slowed), [[crystal-guardian]] (50%, never slowed) |
| Lightning | [[green-slime]] (50%, never stunned) |

Roles: Fire deals the most total damage over time, Frost controls movement, Lightning hits hardest up front and almost instantly, and stuns.

## Decisions

- **2026-12-07 — Three elements with one status each, from the brief.**
- **2026-12-07 — Lightning is fast, not instant.** Its projectile flies 2.4 × faster. *Why:* "instant damage" while keeping one projectile mechanic for every element.
- **2026-12-07 — Frost deals slightly less damage, Lightning more and costs 10% more mana.** *Why:* pays for Frost's control and Lightning's burst. First guesses.
- **2026-12-08 — Every element is resisted by an enemy of Mission 1.** *Why:* the owner wants players to choose the spell by the enemy, not shoot at random ([[feedback-2026-12-08-enemy-health-and-resistances]]). Which enemy resists what, and why, is on [[enemy-behavior]].

## Related

[[spell-system]] · [[behaviors]] · [[modifiers]] · [[effects-and-audio]] · [[enemy-behavior]] · [[frost-slime]]
