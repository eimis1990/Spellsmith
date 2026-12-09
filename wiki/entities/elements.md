---
type: entity
tags: [spells, balance]
aliases: [Elements, Fire, Frost, Lightning, Earth, Wind, Water, Nature, Light, Shadow, Arcane]
updated: 2026-12-09
reviewed: true
---
# Elements

The first of a spell's three runes. An element sets the spell's damage and mana multipliers, the speed of its bolts, its status effect and its look. Elements are pure data. There are ten: Fire is owned from the start, and the other nine are bought in the [[spells-market]] from their level.

## Current design

Code: `src/ReplicatedStorage/Spellsmith/SpellDefinitions/Elements.luau`; the statuses are applied by `EnemyService.applyStatus` ([[status-effects]]).

| Element | Damage × | Mana × | Bolt speed × | Status ([[status-effects]]) | Price | Level |
|---|---:|---:|---:|---|---:|---:|
| Fire | 1.0 | 1.0 | 1.0 | Burn: 30% of the hit per second for 3 s | free | start |
| Frost | 0.9 | 1.0 | 1.0 | Slow: half speed for 3 s | 150 | 1 |
| Lightning | 1.3 | 1.1 | 2.4 | Stun: 0.5 s | 250 | 3 |
| Earth | 1.15 | 1.05 | 0.75 | Crack: takes 1.2 × damage for 4 s | 400 | 4 |
| Wind | 0.85 | 0.95 | 1.6 | Knockback: pushed 8 studs away from the caster, unless being pulled | 500 | 5 |
| Water | 0.95 | 1.0 | 1.1 | Soak: speed × 0.75 for 3 s, and Lightning hits it for 1.5 × | 600 | 6 |
| Nature | 0.9 | 1.0 | 1.0 | Poison: 20% of the hit per second for 5 s, beside any burn | 700 | 7 |
| Light | 1.1 | 1.1 | 1.3 | Daze: starts no attack for 2 s, still moves | 900 | 9 |
| Shadow | 1.1 | 1.1 | 1.0 | Drain: heals the caster 15% of the damage | 1,000 | 10 |
| Arcane | 1.25 | 1.2 | 1.0 | None | 1,200 | 12 |

The bolt speed multiplies the flight speed of Projectile and Barrage bolts; orbs and waves keep their own speed.

| Element | Colours | Name adjective |
|---|---|---|
| Fire | Orange (255, 130, 40) to red (255, 60, 20) | Flame |
| Frost | Blue (110, 200, 255) to white (230, 245, 255) | Frost |
| Lightning | Purple (175, 100, 255) to pale (235, 215, 255) | Thunder |
| Earth | Amber (200, 140, 60) to brown (110, 75, 40) | Stone |
| Wind | White (245, 255, 250) to mint (150, 235, 190) | Gale |
| Water | Blue (60, 140, 235) to teal (60, 215, 205) | Tidal |
| Nature | Green (70, 190, 70) to lime (190, 240, 80) | Thorn |
| Light | Gold (255, 215, 80) to white (255, 255, 240) | Radiant |
| Shadow | Dark violet (95, 40, 150) to black (15, 10, 25) | Void |
| Arcane | Pink (255, 100, 200) to magenta (190, 30, 150) | Arcane |

| Element | Resisted by ([[enemy-behavior]]) |
|---|---|
| Fire | [[armored-golem]] (takes 50%, never burns) |
| Frost | [[frost-slime]] (25%, never slowed), [[crystal-guardian]] (50%, never slowed) |
| Lightning | [[green-slime]] (50%, never stunned) |
| The seven new elements | No enemy yet |

Roles: Fire deals the most total damage over time, Frost controls movement, Lightning hits hardest up front and almost instantly, and stuns. Earth is heavy and slow and softens a target for the hits that follow. Wind is light and fast and pushes enemies off. Water slows and sets up Lightning. Nature adds poison, which runs beside a burn. Light is quick and stops attacks for a moment. Shadow keeps the caster alive. Arcane has no status and the most damage, and is the dearest.

Since 2026-12-09 all ten elements have their stages in the [[vfx-library]] ([[effects-and-audio]]): the seven new ones in checkpoint 2, Light, Shadow and Arcane first, then Wind and Water, and last Earth (brown rock and sandy dust) and Nature (leaves, thorns and pollen). Since 2026-12-09 every element has its own four spell sounds (cast, impact, burst and vortex): the seven new elements' are on the third sound sheet ([[audio]]).

## Decisions

- **2026-12-07 — Three elements with one status each, from the brief.**
- **2026-12-07 — Lightning is fast, not instant.** Its projectile flies 2.4 × faster. *Why:* "instant damage" while keeping one projectile mechanic for every element.
- **2026-12-07 — Frost deals slightly less damage, Lightning more and costs 10% more mana.** *Why:* pays for Frost's control and Lightning's burst. First guesses.
- **2026-12-08 — Every element is resisted by an enemy of Mission 1.** *Why:* the owner wants players to choose the spell by the enemy, not shoot at random ([[feedback-2026-12-08-enemy-health-and-resistances]]). Which enemy resists what, and why, is on [[enemy-behavior]]. Since the seven new elements of the same day, this holds for Fire, Frost and Lightning only.
- **2026-12-08 — Seven new elements, each with a status of its own.** Earth cracks, Wind knocks back, Water soaks, Nature poisons, Light dazes, Shadow drains; Arcane has none and the most damage. The numbers are Claude's proposal. *Why:* the owner asked for seven more elements ([[feedback-2026-12-08-spells-market]]) and answered "all good" to the list; a status of its own gives each a reason to be chosen. First guesses. *Instead of:* new elements that only change damage.
- **2026-12-08 — Elements are bought, from a level.** Fire is free; Frost costs 150 at level 1, and so on up to Arcane at 1,200 from level 12. *Why:* the owner: "maybe 3 free and then other must be bought and unlocked", with the shelves opened by progress ([[progression]]). *Instead of:* unlocks by defeats (Frost at the first, Lightning at the twelfth), which this supersedes.

## Related

[[spell-system]] · [[behaviors]] · [[modifiers]] · [[status-effects]] · [[spells-market]] · [[effects-and-audio]] · [[enemy-behavior]] · [[frost-slime]]
