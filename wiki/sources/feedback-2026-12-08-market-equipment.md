---
type: source
tags: [ui, progression, combat, balance]
aliases: [Astral showcase, Wands Market equipment comparison]
updated: 2026-12-08
reviewed: true
---
# Astral showcase and equipment comparison

The owner selected the third [[feedback-2026-12-08-market-view|Wands Market concept]] and asked for clearer merchandise and a reason to buy upgrades. Their original message is in `raw/2026-12-08-feedback-market-equipment.md`. The revised mockup is saved locally at `assets/ui/concepts/astral-market-equipment.png`.

## Current design

The chosen shop direction keeps the dark celestial room, rotating model and gold purchase button. The revision gives each staff or wand a row with an icon, its name and its purchase price, owned status or equipped status. Selecting a row updates the preview and compares that item against the one the player currently uses. The screenshot shows the [[wizard-staffs|Sunwheel and Jeweled Crescent]].

| Equipment bonus | Equipped Sunwheel | Selected Jeweled Crescent |
|---|---:|---:|
| Spell damage | ×1.10 | ×1.20 |
| Damage taken | −4% | −8% |
| Spell cooldown | −3% | −6% |

All values, prices and ownership states are sample data for the mockup. The proposed rule applies one equipped item's bonuses. A spell's runes determine base damage and cooldown. Multiply damage by the equipped item's damage factor and cooldown by one minus its reduction. Defense reduces an incoming hit by the displayed percentage. For example, with the sample Crescent a 2.50-second spell takes 2.35 seconds to recharge and a 25-damage hit deals 23. These equipment modifiers are a design proposal. The live combat formulas are on [[spell-system]] and [[mana-and-cooldowns]].

## Decisions

- **2026-12-08 — Choose the celestial showcase and show the inventory by name.** Keep the large item preview and give each purchasable item its own visible row. *Why:* the owner preferred the third design and found the original list hard to read. *Instead of:* relying on five silhouettes as the primary browsing control.
- **2026-12-08 — Show the gameplay value of upgrades.** Compare the equipped item with the selected one before purchase. *Why:* the owner wants a combat benefit worth buying. *Instead of:* making appearance the only difference a shopper can see.

## Open questions

- How much should each tier cost and how should its damage, defense and potential cooldown perks be tuned? The numerical examples await balance and playtesting.

## Related

[[feedback-2026-12-08-market-view]] · [[lobby]] · [[hud-and-spellbook]] · [[progression]] · [[open-questions]]
