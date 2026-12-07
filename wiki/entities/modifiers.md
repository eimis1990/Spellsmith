---
type: entity
tags: [spells, balance]
aliases: [Modifiers, None, Chain, Echo]
updated: 2026-12-07
reviewed: true
---
# Modifiers

The third of a spell's three runes. A modifier adds something after an impact lands and makes the spell cost more.

## Current design

Code: `Modifiers` table in `SpellDefinitions.luau`; executors in `SpellService.luau`.

| Modifier | Mana × | Cooldown × | Effect | Unlocked at |
|---|---|---|---|---|
| None | 1.0 | 1.0 | Nothing extra | Start |
| Chain | 1.4 | 1.25 | From the first enemy hit, jumps to up to 3 enemies within 22 studs at 60% power | 5 defeats |
| Echo | 1.3 | 1.2 | Repeats the impact at the same spot after 0.6 s at 60% power | 15 defeats |

How each combines with [[behaviors]]:

| | Projectile | Burst | Vortex |
|---|---|---|---|
| Chain | Jumps from the enemy hit | Jumps from the enemy nearest the center to enemies outside the blast | Jumps on every tick to enemies outside the vortex |
| Echo | A small burst (radius 6) at the impact point | The burst again, same radius | Each tick repeats |

Rules: chained and echoed impacts apply the element's status but never trigger a modifier again. One cast can generate at most 12 modifier impacts.

Name prefixes for generated names: "Chain " and "Echoing ".

## Decisions

- **2026-12-07 — None counts as a rune.** *Why:* the brief counts 27 combinations including the neutral modifier.
- **2026-12-07 — Chain picks enemies the impact missed.** *Why:* on area spells it extends reach instead of hitting the same enemies twice.
- **2026-12-07 — Echo on a Projectile is a small area burst.** *Why:* it stays useful when the first hit killed the target, and gives the single-target spell a little splash.
- **2026-12-07 — 60% power for modifier impacts.** First guess.

## Related

[[spell-system]] · [[elements]] · [[behaviors]] · [[mana-and-cooldowns]]
