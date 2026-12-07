---
type: entity
tags: [enemies, ui]
aliases: [Training Dummy, Dummy, Test Spell target]
updated: 2026-12-07
reviewed: true
---
# Training Dummy

A target that cannot die, for measuring spells. It stands in the [[lobby]] at (20, 2), facing the plaza centre.

## Current design

Code: `Types.Dummy` and `updateDummy` in `EnemyService.luau`.

- Takes damage from every spell and status but has no health, no AI and does not move. It cannot be pulled.
- A sign above it shows the last hit, damage per second and total damage.
- Damage per second is total damage divided by the time since the first hit of the current measurement. After 6 s without a hit the next hit starts a new measurement.
- Hitting it gives no XP and no progress toward runes.
- "Test Spell" in the spellbook casts the unsaved spell at it for free when the player is within 45 studs ([[hud-and-spellbook]]).
- The lobby has no enemies ([[enemy-behavior]]).

## Decisions

- **2026-12-07 — The dummy is an enemy record with special flags.** *Why:* every spell, modifier and status works on it without any dummy-specific spell code.
- **2026-12-07 — Free test casts, only near the dummy.** *Why:* the brief; lets players compare combinations without spending a slot or mana.

## Related

[[lobby]] · [[hud-and-spellbook]] · [[spell-system]]
