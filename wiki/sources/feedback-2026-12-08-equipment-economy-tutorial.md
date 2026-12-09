---
type: source
tags: [progression, combat, balance, ui, map]
aliases: [Equipment, coins and tutorial request, Wands & Staffs rename]
updated: 2026-12-09
reviewed: true
---
# Equipment, coins and the first-wand tutorial

The owner asked to connect the five wands and five staffs to the game: a name for the market now that it sells staffs, wands as starting equipment and staffs as the next tier, a currency, a tutorial with moving arrows that has new players buy their first wand, spells stored in the item (three in a wand, four in a staff), and carrying more than one item with level. They asked for suggestions first. Their message, and their answer to the proposal, are in `raw/2026-12-08-feedback-equipment-economy-tutorial.md`.

## Current design

What the owner asked for, and where it is recorded now:

| Request | Outcome | Page |
|---|---|---|
| Rename the Wands Market | "Wands & Staffs", the owner's pick over "Arcane Armory" and "Focus Market" | [[lobby]] |
| Wands first, staffs next; the first staff a bit stronger than the last wand | One ladder of ten items | [[equipment]] |
| Coins; just enough for the first wand | 100 coins to start, Set Spark for 100; enemies pay 4, 8, 20 and 100. Since 2026-12-08 the start is 250, for the wand and a first rune ([[feedback-2026-12-08-spells-market]]) | [[progression]] |
| Moving arrows to the market at spawn | A flowing chevron trail and a hovering arrow, then the same to the portal | [[onboarding]] |
| Bonuses: damage, defense, maybe cooldown, maybe more | Damage, damage taken, cooldown; staffs add max mana | [[equipment]] |
| Spells stored in the item: 3 in a wand, 4 in a staff, the fourth slot on the hotbar | Built | [[equipment]], [[hud-and-spellbook]] |
| One item at first, more with level | Carry two from level 8 | [[equipment]] |
| Images with fal.ai, sounds as before | A coin and an arrow (nano banana 2.1), four sounds (sonilo) on a second sheet | [[gui-art]], [[audio]] |

Claude proposed, and the owner approved with "Yes do as proposed": the price and bonus table; coins owned by the server; the first wand with Fireball in it; the portal shut without a wand; a second tutorial step to the portal; saving progress in a DataStore, with a reset button in Studio; leaving spell charges and the Spells Market out of this build.

## Decisions

- **2026-12-08 — The market is called Wands & Staffs.** The owner's choice. *Why:* it sells staffs too. *Instead of:* Wands Market.
- **2026-12-08 — Spell charges are not part of this build.** Forging stays free; coins buy equipment only. *Why:* a second shop and a cost on forging are a system of their own ([[progression]]). Claude's proposal, approved by the owner. Superseded in part on 2026-12-08 by the Spells Market ([[feedback-2026-12-08-spells-market]]): coins buy runes and ready spells too, forging stays free, and charges were dropped.

## Related

[[equipment]] · [[onboarding]] · [[progression]] · [[lobby]] · [[hud-and-spellbook]] · [[architecture]]
