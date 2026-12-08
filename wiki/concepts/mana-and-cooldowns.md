---
type: concept
tags: [spells, combat, balance]
aliases: [Mana, Cooldowns]
updated: 2026-12-08
reviewed: true
---
# Mana and cooldowns

Mana exists to push players to switch between spells, not to make them wait. The basic projectile can be cast forever: once mana runs out it keeps firing at the pace mana regenerates. Bigger spells are paced by their cooldowns and cost.

## Current design

| Setting | Value | Where |
|---|---|---|
| Maximum mana | 100 | `Config.MaxMana` |
| Mana regeneration | 12 per second | `Config.ManaRegen` |
| Cooldowns and costs | per behavior and modifier | [[behaviors]], [[modifiers]] |

- Cooldown and mana cost come from the spell's runes ([[spell-system]]). The equipment proposal would multiply that base cooldown by one minus the equipped item’s cooldown reduction. The example percentages are shopping mockup values ([[feedback-2026-12-08-market-equipment]]).
- Fireball held down without a break costs 8 mana every 0.65 s, about 12.3 per second against 12 regeneration: a net drain of about 0.3 per second. From full mana that lasts about 5½ minutes. After that it keeps casting at regeneration pace (every 0.67 s instead of 0.65 s), and the hint line and deny sound report "Not enough mana" about once a second. Worked out from the code, not playtested.
- Each hotbar slot has its own cooldown. Saving a different spell into a slot does not reset that slot's cooldown.
- Mana is not ticked every frame. The server stores the value and the time it last changed and computes the current value when needed. It publishes both as player attributes (`Mana`, `ManaT`).
- The client predicts mana and cooldown the moment the player casts, so the hotbar reacts instantly. The server re-checks with a small tolerance for network jitter (0.1 s on cooldown, 2 mana) and corrects the client through the attributes.
- "Test Spell" at the training dummy costs no mana and ignores cooldown, limited to one cast per 0.6 s ([[hud-and-spellbook]]).

## Decisions

- **2026-12-07 — Starting values taken from the brief.** 100 mana, 12 per second, cooldowns 0.65 s / 2.5 s / 5 s.
- **2026-12-07 — Fireball is sustainable forever.** It costs 8 mana every 0.65 s, about 12.3 per second against 12 regeneration. *Why:* the brief says a player must always be able to keep fighting with a simple spell. *Corrected on 2026-12-07:* those figures do not balance exactly. Held down, it slowly drains and then casts at regeneration pace with a "Not enough mana" warning, as described above. Whether to make it balance exactly is open ([[open-questions]]).
- **2026-12-07 — Complex spells pay through modifiers.** Chain and Echo multiply mana and cooldown. *Why:* the brief asks complex combinations to cost more.
- **2026-12-07 — Cooldown belongs to the slot, not the spell.** *Why:* otherwise re-saving a spell would reset its cooldown.
- **2026-12-07 — Client predicts, server decides.** *Why:* instant feedback without trusting the client. See [[architecture]].

## Open questions

- Whether Fireball should balance exactly, so the warning never shows. See [[open-questions]].

## Related

[[spell-system]] · [[behaviors]] · [[modifiers]] · [[combat-and-controls]]
