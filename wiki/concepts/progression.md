---
type: concept
tags: [progression]
aliases: [Progression, Rune unlocks, Levels, XP]
updated: 2026-12-08
reviewed: true
---
# Progression

In the proof of concept, progression means discovering runes. Defeating enemies unlocks them at fixed milestones. Levels and XP exist on screen but do nothing yet. Decided on 2026-12-07, not built: forging spends spell charges, which are bought, and a proposal for the Spells Market waits on the owner.

## Current design

Code: `ProgressionService.luau`, milestones in `Config.luau`.

**Rune milestones** (total enemy defeats)

| Defeats | Unlock |
|---|---|
| 0 (start) | Fire, Projectile, None |
| 1 | Frost |
| 3 | Burst |
| 5 | Chain |
| 8 | Vortex |
| 12 | Lightning |
| 15 | Echo |

**XP and levels**

| Enemy | XP |
|---|---|
| [[green-slime]] | 10 |
| [[frost-slime]] | 20 |
| [[armored-golem]] | 45 |
| [[crystal-guardian]] | 200 |

- XP needed for the next level: 40 + 20 × current level.
- A level grants nothing: no stats, no unlocks, no level-up message.

**Rules**

- A defeat counts once for every player who damaged the enemy.
- Each unlock shows a notification with the rune's icon, name, explanation and an "Open Spellbook" button ([[hud-and-spellbook]]).
- The HUD always shows "Runes X / 9" and the next rune with how many defeats remain.
- Progress lasts for the session only. Nothing is saved.
- In Studio only, the spellbook has "DEV: unlock all runes". The server refuses it outside Studio.

**Spell charges** (decided by the owner on 2026-12-07, not built; [[feedback-2026-12-07-lobby-decisions]])

- Each spell has a count of charges: 5 Fireball means Fireball can be forged into a wand slot 5 times ([[spell-system]]).
- Forging uses one charge, so forging is not infinite: spells are bought to forge again.
- The owner's idea, not decided: spells are bought or unlocked as missions progress, and the forge is where the player decides how to use them.

**Proposed, not decided: the Spells Market** (for the owner to confirm)

- The Spells Market in the [[lobby]] sells spell charges.
- Mission progress widens what it stocks: clearing a mission adds new spells to its shelves, the way rune milestones work today.
- A currency is earned in missions, for defeats and for completing a mission, and pays for charges.
- The forge stays at the market's counter: there the player spends a charge to write a spell into a wand slot.

**Wands Market equipment preview**

In Studio, the Wand Merchant offers five wands in a local shopping preview. The player starts with 1,200 preview coins, Set Spark equipped and Bound Amethyst owned. Buy spends those coins and Equip changes the baseline in the comparison. A new play session resets the preview. All five [[wizard-staffs]] can be inspected on the Staffs tab. Staff purchases, equipment and bonus values are still pending. The catalog and display-only bonus values are on [[feedback-2026-12-08-wand-merchant-ui]]. Permanent ownership, currency earnings and combat balance are pending.

## Decisions

- **2026-12-07 — Guaranteed milestones by defeats.** *Why:* the brief wants every rune within 3–5 minutes with no grinding. *Instead of:* random drops.
- **2026-12-07 — Credit every contributing player once.** *Why:* the brief; shared enemies in multiplayer.
- **2026-12-07 — Session-only progress.** *Why:* the brief allows it for the POC; saving comes later.
- **2026-12-07 — Levels are display-only for now.** They were built because the brief's HUD lists them, but given no effect.
- **2026-12-07 — Forging spends spell charges.** Each spell has a count; forging it into a wand uses one; more are bought. *Why:* the owner: "forging isn't infinity you need to buy spells to re-forge spells" ([[feedback-2026-12-07-lobby-decisions]]). *Instead of:* forging as often as the player likes, as today. Not built.

- **2026-12-08 — Give equipment upgrades combat value.** The shop will explain the gain over the equipped wand or staff before purchase. *Why:* the owner wants players to have a gameplay reason to save for an upgrade. *Instead of:* cosmetic-only purchases.

## Open questions

- The Spells Market proposal above waits on the owner. With it: the currency (its name, how much a defeat and a mission give), prices, how many charges a player starts with, and whether rune milestones stay as they are.
- Wands and charges are long-lived progress, which makes saving necessary even before the places split.

- Progress is session-only, but the decided split into a lobby place and mission places ([[level-structure]]) needs it saved: a teleport starts a new server, so unlocks, XP and saved spells would be lost on the way to a mission. A DataStore, which every place of the experience shares, is the usual answer; teleport data passes through the client and cannot be trusted with progress.
- Levels do nothing, the boss gives no reward, and nothing follows the 15th defeat, so the POC does not yet show long-term progression. A proposal exists but is not decided. See [[open-questions]].

## Related

[[spell-system]] · [[hud-and-spellbook]] · [[open-questions]]
