---
type: concept
tags: [spells, combat, balance]
aliases: [Mana, Cooldowns]
updated: 2026-12-07
reviewed: true
---
# Mana and cooldowns

Mana exists to push players to switch between spells, not to make them wait. The basic projectile is sustainable forever; bigger spells are paced by their cooldowns and cost.

## Current design

| Setting | Value | Where |
|---|---|---|
| Maximum mana | 100 | `Config.MaxMana` |
| Mana regeneration | 12 per second | `Config.ManaRegen` |
| Cooldowns and costs | per behavior and modifier | [[behaviors]], [[modifiers]] |

- Cooldown and mana cost come from the spell's runes ([[spell-system]]).
- Each hotbar slot has its own cooldown. Saving a different spell into a slot does not reset that slot's cooldown.
- Mana is not ticked every frame. The server stores the value and the time it last changed and computes the current value when needed. It publishes both as player attributes (`Mana`, `ManaT`).
- The client predicts mana and cooldown the moment the player casts, so the hotbar reacts instantly. The server re-checks with a small tolerance for network jitter (0.1 s on cooldown, 2 mana) and corrects the client through the attributes.
- "Test Spell" at the training dummy costs no mana and ignores cooldown, limited to one cast per 0.6 s ([[hud-and-spellbook]]).

## Decisions

- **2026-12-07 — Starting values taken from the brief.** 100 mana, 12 per second, cooldowns 0.65 s / 2.5 s / 5 s.
- **2026-12-07 — Fireball is sustainable forever.** It costs 8 mana every 0.65 s, about 12.3 per second against 12 regeneration. *Why:* the brief says a player must always be able to keep fighting with a simple spell.
- **2026-12-07 — Complex spells pay through modifiers.** Chain and Echo multiply mana and cooldown. *Why:* the brief asks complex combinations to cost more.
- **2026-12-07 — Cooldown belongs to the slot, not the spell.** *Why:* otherwise re-saving a spell would reset its cooldown.
- **2026-12-07 — Client predicts, server decides.** *Why:* instant feedback without trusting the client. See [[architecture]].

## Related

[[spell-system]] · [[behaviors]] · [[modifiers]] · [[combat-and-controls]]
