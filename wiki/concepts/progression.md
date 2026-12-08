---
type: concept
tags: [progression]
aliases: [Progression, Rune unlocks, Levels, XP, Coins, Currency, Economy, Saving, DataStore]
updated: 2026-12-08
reviewed: true
---
# Progression

Progression is discovering runes, earning coins and buying better [[equipment]]. Defeating enemies unlocks runes at fixed milestones and pays coins and XP. Coins buy wands and staffs at Wands & Staffs; levels unlock carrying a second one. Runes, XP, coins and equipment are saved between visits. Decided on 2026-12-07, not built: forging spends spell charges, which are bought, and a proposal for the Spells Market waits on the owner.

## Current design

Code: `ProgressionService.luau`, milestones, `StartCoins` and `CarrySlots` in `Config.luau`, each enemy's `xp` and `coins` in `Types` in `EnemyService.luau`.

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

**XP, coins and levels**

| Enemy | XP | Coins |
|---|---:|---:|
| [[green-slime]] | 10 | 4 |
| [[frost-slime]] | 20 | 8 |
| [[armored-golem]] | 45 | 20 |
| [[crystal-guardian]] | 200 | 100 |

- One clear of [[mission-1-forest-path]] (7 slimes, 4 frost slimes, 2 golems, the Guardian) pays 440 XP and 200 coins from its enemies, plus the completion bonus: 150 coins the first time a mission is completed and 50 every time after (`firstBonus` and `bonus` in `Config.Missions`). So a first clear pays 350 coins and a repeat 250. Enemies no longer respawn: more coins means another run ([[missions]]).
- A new player starts with 100 coins (`Config.StartCoins`), the price of the first wand ([[onboarding]]). Coins are spent only at Wands & Staffs ([[equipment]]).
- Each coin reward shows as "+N" with a coin where the enemy fell, with a coin sound, for the player who earned it. The purse is on the HUD ([[hud-and-spellbook]]).
- XP needed for the next level: 40 + 20 × current level.
- In the tutorial's training step, each of the five casts that hit the training dummy pays 12 XP (60 ÷ `Config.TrainingHits`), which is exactly level 2 ([[onboarding]]). Nothing else about the dummy pays.
- Level 8 (840 XP in all, about two clears) lets a player carry two wands or staffs instead of one (`Config.CarrySlots`). Other levels grant nothing yet.
- Every level gained shows a "LEVEL UP" notification with a sound; level 8's says what it unlocked.

**Rules**

- A defeat counts once for every player who damaged the enemy.
- Each unlock shows a notification with the rune's icon, name, explanation and an "Open Spellbook" button ([[hud-and-spellbook]]).
- The HUD always shows "Runes X / 9" and the next rune with how many defeats remain.
- In Studio only, the spellbook has "DEV: unlock all runes", and the shop "DEV: reset progress" (back to a new player) and "DEV: +1,000 coins". The server refuses all three outside Studio.

**Saving**

- Saved for each player in the DataStore `SpellsmithPlayer_v1`, under `u_<UserId>`: unlocked runes, defeats, level, XP, coins, every owned item with its stored spells, which items are carried and which is in hand, the tutorial step with its count of training hits, and how many times each mission was completed. Mana and cooldowns last for the session.
- Loaded when the player joins; saved when they leave, when the server closes, every 120 s if something changed, and before a teleport to another place, so the next server reads what this one wrote ([[missions]]).
- What is loaded is checked against the game: a rune, item or spell that no longer exists is dropped, and a player who owns items but carries none gets their best one in hand.
- If loading fails (the DataStore is down, or Studio has no access to it), the player plays as a new player and nothing is saved for them that session, so a failed load can never overwrite real progress.
- In Studio, saving needs Game Settings → Security → Enable Studio Access to API Services, which the place has on. A Studio playtest reads and writes the same save as the live game.

**Spell charges** (decided by the owner on 2026-12-07, not built; [[feedback-2026-12-07-lobby-decisions]])

- Each spell has a count of charges: 5 Fireball means Fireball can be forged into a wand slot 5 times ([[spell-system]]).
- Forging uses one charge, so forging is not infinite: spells are bought to forge again.
- The owner's idea, not decided: spells are bought or unlocked as missions progress, and the forge is where the player decides how to use them.

**Proposed, not decided: the Spells Market** (for the owner to confirm)

- The Spells Market in the [[lobby]] sells spell charges.
- Mission progress widens what it stocks: clearing a mission adds new spells to its shelves, the way rune milestones work today.
- A currency is earned in missions, for defeats and for completing a mission, and pays for charges.
- The forge stays at the market's counter: there the player spends a charge to write a spell into a wand slot.

**Checked in a Studio playtest on 2026-12-08** (one player): nine slimes paying 4 coins each, with the purse rising from 1,000 to 1,036; the level-up event at level 2; progress loaded on the next join (coins, items, spells, tutorial step); DEV reset giving a new player, and that surviving a rejoin. Not checked: a failed load, two servers at once, the autosave, the look of the coin popup and the level notification (Studio's capture did not show them), the sounds by ear.

## Decisions

- **2026-12-07 — Guaranteed milestones by defeats.** *Why:* the brief wants every rune within 3–5 minutes with no grinding. *Instead of:* random drops.
- **2026-12-07 — Credit every contributing player once.** *Why:* the brief; shared enemies in multiplayer.
- **2026-12-07 — Session-only progress.** *Why:* the brief allows it for the POC; saving comes later. Superseded on 2026-12-08 by "Progress is saved" below.
- **2026-12-07 — Levels are display-only for now.** They were built because the brief's HUD lists them, but given no effect. Superseded on 2026-12-08 by "Level 8 unlocks a second carried item" below.
- **2026-12-07 — Forging spends spell charges.** Each spell has a count; forging it into a wand uses one; more are bought. *Why:* the owner: "forging isn't infinity you need to buy spells to re-forge spells" ([[feedback-2026-12-07-lobby-decisions]]). *Instead of:* forging as often as the player likes, as today. Not built.

- **2026-12-08 — Give equipment upgrades combat value.** The shop will explain the gain over the equipped wand or staff before purchase. *Why:* the owner wants players to have a gameplay reason to save for an upgrade. *Instead of:* cosmetic-only purchases.
- **2026-12-08 — The currency is coins, earned from defeats.** 4, 8, 20 and 100 by enemy; 100 to start. The server owns the purse; the client never sends an amount. *Why:* the owner: "we should introduce monetary system, maybe coins and give user just enough to buy first wand" ([[feedback-2026-12-08-equipment-economy-tutorial]]). The rewards follow the XP, at 40 to 50% of it. *Instead of:* a reward only for finishing a mission, which does not exist yet.
- **2026-12-08 — Progress is saved.** A DataStore holds runes, XP, coins, equipment and the tutorial step. *Why:* bought items that vanish on leaving are not worth saving coins for; the owner approved saving with the proposal. It also answers what the split into places will need ([[level-structure]]). *Instead of:* session-only progress.
- **2026-12-08 — A failed load never saves.** *Why:* otherwise one DataStore outage would replace a player's progress with a new player's. *Instead of:* retrying forever, or saving regardless.
- **2026-12-08 — Completing a mission pays a bonus, larger the first time.** 150 and 50 coins for Mission 1; first guesses. *Why and instead of what:* on [[missions]].
- **2026-12-08 — Level 8 unlocks a second carried item.** *Why:* the owner wants carrying more to come with level ([[equipment]]). It is the first thing a level gives. *Instead of:* buying the second place.

## Open questions

- The Spells Market proposal above waits on the owner. With it: what a charge costs in coins, how many charges a player starts with, what a mission's completion pays, and whether rune milestones stay as they are.
- Saves have no session lock: one place and one server per player make it safe today. Once missions are places of their own ([[level-structure]]), a teleport can start the next server before the last one has saved, so the save needs a lock or a handover then.
- Levels other than 8 give nothing, and nothing follows the 15th defeat. See [[open-questions]].
- The Guardian's summoned slimes pay coins and XP like any slime, so a long boss fight pays more than a short one. Not decided whether that should be so.

## Related

[[equipment]] · [[onboarding]] · [[spell-system]] · [[hud-and-spellbook]] · [[open-questions]]
