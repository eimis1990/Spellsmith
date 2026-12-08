---
type: source
tags: [ui, progression, map]
aliases: [Wand Merchant UI build]
updated: 2026-12-08
reviewed: true
---
# First playable Wand Merchant shop UI

The owner asked to build the chosen [[feedback-2026-12-08-market-equipment|astral showcase]] in Roblox Studio. The original request is in `raw/2026-12-08-feedback-wand-merchant-ui.md`.

## Current design

At the [[lobby|Wand Merchant]], players open the full-screen shop, select one of the five [[wand-upgrades]], and drag its model to inspect it. Arrow controls turn it by 30 degrees. The same imported meshes appear in the inventory thumbnails and the central preview. The first release opened an empty Staffs collection. The [[feedback-2026-12-08-staff-market|staff import]] filled it with the five [[wizard-staffs]] for inspection.

Buy spends local preview coins and marks the wand Owned. A separate Equip action changes the shop's comparison baseline. Reopening the shop in the same visit preserves both actions. A fresh client starts with 1,200 preview coins and the first two wands owned. Set Spark is equipped and Twin Satellites is initially highlighted. Live combat, the in-hand prop and player progression use their existing systems.

The following numbers come from the UI catalog in `MarketController.luau`. They are display values, available for visual review and balance iteration.

| Wand | Initial state or purchase price | Spell damage | Damage taken | Spell cooldown |
|---|---|---:|---:|---:|
| I · Set Spark | Equipped | ×1.00 | 0% | 0% |
| II · Bound Amethyst | Owned | ×1.05 | −2% | −1% |
| III · Suspended Focus | 300 coins | ×1.10 | −4% | −3% |
| IV · Twin Satellites | 450 coins | ×1.20 | −8% | −6% |
| V · Crowned Star | 650 coins | ×1.30 | −10% | −8% |

## Decisions

- **2026-12-08 — Ship the shopping interaction as a UI preview.** Connect the merchant, the inventory, the model viewer and the local Buy and Equip actions in Studio. *Why:* the owner wants to try the shop while staff assets and combat balance are still in development. *Instead of:* enabling staff purchases, persistent transactions or combat bonuses in this build.

## Related

[[feedback-2026-12-08-market-equipment]] · [[lobby]] · [[hud-and-spellbook]] · [[progression]] · [[architecture]]
