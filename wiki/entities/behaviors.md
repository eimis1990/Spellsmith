---
type: entity
tags: [spells, balance]
aliases: [Behaviors, Projectile, Burst, Vortex]
updated: 2026-12-07
reviewed: true
---
# Behaviors

The second of a spell's three runes. A behavior decides how the spell travels and where its impacts land.

## Current design

Code: `Behaviors` table in `SpellDefinitions.luau`; executors in `SpellService.luau`; limits in `Config.luau`.

| Behavior | Base damage | Cooldown | Mana | Unlocked at |
|---|---|---|---|---|
| Projectile | 22 | 0.65 s | 8 | Start |
| Burst | 38 | 2.5 s | 25 | 3 defeats |
| Vortex | 9 per tick (8 ticks) | 5 s | 40 | 8 defeats |

**Projectile**: speed 90 studs/s, range 95, hit radius 1.5. Flies level in the aim direction and hits the first enemy in its path, with a small knockback. Stops on map geometry such as trees and pillars, except parts marked `SpellsPass` (the lobby training ground's fence and the reeds and stems of the lobby's stream and pond), which it flies through (`wallHit` in `SpellService.luau`).

**Burst**: instant explosion of radius 10 at the aimed spot, up to 60 studs from the caster. Hits up to 12 enemies.

**Vortex**: an area of radius 12 at the aimed spot (up to 60 studs away) for 4 s. Every 0.5 s it damages up to 8 enemies inside and pulls them to its center at speed 15. Pulled enemies cannot attack. A player can have 2 alive; casting a third removes the oldest.

Roles: Projectile is the sustainable single-target spell, Burst clears a group at once, Vortex holds a group in place.

## Decisions

- **2026-12-07 — Three behaviors with cooldowns from the brief.**
- **2026-12-07 — Vortex pull is implemented as forced movement.** Enemies walk to the center instead of being dragged by physics. *Why:* simple and predictable with Humanoid enemies. Golems and the boss ignore it ([[status-effects]]).
- **2026-12-07 — Two vortexes per player.** *Why:* the brief asks to limit persistent spells.
- **2026-12-07 — Cast range 60 for placed spells.** *Why:* keeps targets on screen and stops casting across the map.

## Related

[[spell-system]] · [[elements]] · [[modifiers]] · [[mana-and-cooldowns]] · [[effects-and-audio]]
