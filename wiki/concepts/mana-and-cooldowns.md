---
type: concept
tags: [spells, combat, balance]
aliases: [Mana, Cooldowns]
updated: 2026-12-14
reviewed: true
---
# Mana and cooldowns

Mana exists to push players to switch between spells, not to make them wait. The basic projectile can be cast forever: once mana runs out it keeps firing at the pace mana regenerates. Bigger spells are paced by their cooldowns and cost.

## Current design

| Setting | Value | Where |
|---|---|---|
| Maximum mana | 100, plus 10 to 50 with a staff in hand, and since 2026-12-14 2 a level above 1 and 10 a rebirth | `Config.MaxMana`, `mana` in `Config.Equipment` ([[equipment]]), `Config.Stats` ([[player-stats]]) |
| Mana regeneration | 12 per second, and since 2026-12-14 0.1 more a level above 1 (16.9 at level 50) | `Config.ManaRegen`, `Config.Stats.regenPerLevel` |
| Cooldowns and costs | per behavior and modifier | [[behaviors]], [[modifiers]] |
| Cooldown with an item in hand | the spell's cooldown × (1 − the item's reduction, 0% to 18%) | `Config.cooldown` ([[equipment]]) |
| Swapping the item in hand | at most once a second | `Config.SwapCooldown` |

- Cooldown and mana cost come from the spell's runes, a ready spell's from its recipe ([[spell-system]], [[ready-spells]]). Rapid cuts both (cooldown × 0.6, mana × 0.8); the other modifiers raise them ([[modifiers]]). The wand or staff in hand shortens the cooldown; it does not change the cost. Server and client both work it out with `Config.cooldown`, so the hotbar's prediction matches the server.
- Taking another item in hand changes the maximum: mana above the new maximum is cut to it.
- Fireball held down without a break costs 8 mana every 0.65 s, about 12.3 per second against 12 regeneration: a net drain of about 0.3 per second. From full mana that lasts about 5½ minutes. After that it keeps casting at regeneration pace (every 0.67 s instead of 0.65 s), and the hint line and deny sound report "Not enough mana" about once a second. Worked out from the code, not playtested. Since 2026-12-14 regeneration grows with the level: from level 4 (12.3 a second) a held Fireball with no cooldown reduction no longer drains.
- Each slot of each item has its own cooldown. Saving a different spell into a slot does not reset that slot's cooldown, and swapping to the other carried item does not reset or share cooldowns: the slots of the item put away keep running.
- Mana is not ticked every frame. The server stores the value and the time it last changed and computes the current value when needed. It publishes both as player attributes (`Mana`, `ManaT`).
- The client predicts mana and cooldown the moment the player casts, so the hotbar reacts instantly. The server re-checks with a small tolerance for network jitter (0.1 s on cooldown, 2 mana) and corrects the client through the attributes.
- "Test Spell" at the training dummy costs no mana and ignores cooldown, limited to one cast per 0.6 s ([[hud-and-spellbook]]).

## Decisions

- **2026-12-07 — Starting values taken from the brief.** 100 mana, 12 per second, cooldowns 0.65 s / 2.5 s / 5 s.
- **2026-12-07 — Fireball is sustainable forever.** It costs 8 mana every 0.65 s, about 12.3 per second against 12 regeneration. *Why:* the brief says a player must always be able to keep fighting with a simple spell. *Corrected on 2026-12-07:* those figures do not balance exactly. Held down, it slowly drains and then casts at regeneration pace with a "Not enough mana" warning, as described above. Whether to make it balance exactly is open ([[open-questions]]).
- **2026-12-07 — Complex spells pay through modifiers.** Chain and Echo multiply mana and cooldown. *Why:* the brief asks complex combinations to cost more.
- **2026-12-07 — Cooldown belongs to the slot, not the spell.** *Why:* otherwise re-saving a spell would reset its cooldown.
- **2026-12-07 — Client predicts, server decides.** *Why:* instant feedback without trusting the client. See [[architecture]].
- **2026-12-08 — Staffs raise max mana; no item changes regeneration or cost.** *Why:* a bigger pool suits a fourth spell slot, while regeneration decides how long Fireball can be held, which is balanced on its own ([[equipment]]).
- **2026-12-08 — Cooldowns belong to the item's slot.** Two carried items are two sets of cooldowns. *Why:* an item is a preset with its own state; mana, which is shared, still limits casting. *Instead of:* one cooldown per spell across items.
- **2026-12-14 — Levels and rebirths raise mana and its regeneration.** +2 mana and +0.1 a second a level, +10 mana a rebirth; the server and the client both take them from `Stats.luau`. *Why:* the owner asked for mana that increases as players progress ([[player-stats]]); a slightly faster refill also lets a high-level player hold Fireball longer. Supersedes "no item changes regeneration" of 2026-12-08 for levels only: items still do not. *Instead of:* mana from items alone.

## Open questions

- Whether Fireball should balance exactly, so the warning never shows. See [[open-questions]]. A cooldown reduction makes the drain faster: with Astral Compass a held Fireball costs 8 mana every 0.53 s, about 15 a second against 12.

## Related

[[spell-system]] · [[equipment]] · [[behaviors]] · [[modifiers]] · [[combat-and-controls]]
