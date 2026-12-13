---
type: concept
tags: [progression]
aliases: [Progression, Rune unlocks, Runes owned, Levels, XP, Coins, Currency, Economy, Saving, DataStore, Shelves]
updated: 2026-12-13
reviewed: true
---
# Progression

Progression is earning coins and XP and spending the coins: on runes and [[ready-spells]] in the [[spells-market]], and on wands and staffs at Wands & Staffs ([[equipment]]). A new player owns three runes (Fire, Projectile and None) and 250 coins. Every other rune and every ready spell is bought once and kept for good, from its level. Levels open the Spells Market's shelves and, at level 8, a second carried item. Runes, ready spells, XP, coins and equipment are saved between visits. Defeats no longer unlock runes, and spell charges were dropped before they were built.

## Current design

The bottom-left [[admin-menu]] (in Studio, and on live servers for the accounts in `Config.Admins`, today the owner's) acts on any player in the server. It can give, take or set their coins (0 to 1,000,000) and set their level (1 to 100). Changing level resets XP toward the next level. Lowering the carry limit keeps the equipped item and returns excess carried items to inventory. Unlock all level gates raises the player to the highest configured shelf or carry threshold (currently level 20), or keeps a higher level. Unlock all spells and runes grants the ten ready spells and 30 runes. Unlock mission portal finishes the tutorial and equips the starter wand if the player has nothing in hand. On a live server the edits save like any progress. In Studio the first edit switches the target's profile to session-only for the rest of that playtest.

Code: `ProgressionService.luau`; `StartCoins`, `CarrySlots` and `xpNeeded` in `Config.luau`; prices, levels and the free runes (`Defs.free`) in `SpellDefinitions/`; each enemy's `xp` and `coins` in `Types` in `EnemyService.luau`.

**What a player owns**

| | At the start | Later |
|---|---|---|
| Runes | Fire, Projectile, None | Bought in the Spells Market, each from its level (1 to 13) |
| Ready spells | None | Bought there too, from level 5 to 20 |
| Coins | 250 (`Config.StartCoins`): the first wand costs 100, and Frost, Burst and Chain 150 each at level 1, so the first two upgrades are affordable from the first second | From the tutorial's five training hits (10 each, `Config.TrainingHitCoins`, since 2026-12-12), defeats and completed missions, and since 2026-12-12 bought with Robux in the [[coin-store]] (five packs, 1,000 to 25,600) |
| Wands and staffs | None | Bought at Wands & Staffs |

The prices and levels of all 40 are on [[spells-market]].

**XP, coins and levels**

| Enemy | XP | Coins |
|---|---:|---:|
| [[green-slime]] | 10 | 4 |
| [[frost-slime]] | 20 | 8 |
| [[armored-golem]] | 45 | 20 |
| [[crystal-guardian]] | 200 | 100 |

- One clear of [[mission-1-forest-path]] (7 slimes, 4 frost slimes, 2 golems, the Guardian) pays 440 XP and 200 coins from its enemies, plus the completion bonus: 150 coins the first time a mission is completed and 50 every time after (`firstBonus` and `bonus` in `Config.Missions`). So a first clear pays 350 coins and a repeat 250. Enemies no longer respawn: more coins means another run ([[missions]]).
- Coins are spent at Wands & Staffs and in the Spells Market. All the runes together cost 17,100 and the ten ready spells 35,100, so the shelves are meant to last into later missions.
- Each coin reward shows as "+N" with a coin where the enemy fell, with a coin sound, for the player who earned it. The purse sits under the minimap on the HUD ([[hud-and-spellbook]]).
- XP needed for the next level: 40 + 20 × current level. Reaching level L takes (L − 1) × (40 + 10 × L) XP in all: 360 for level 5, 840 for level 8 (about two clears), 2,040 for level 13 and 4,560 for level 20 (about ten).
- In the tutorial's training step, each of the five casts that hit the training dummy pays 12 XP (60 ÷ `Config.TrainingHits`), which is exactly level 2, and since 2026-12-12 10 coins (`Config.TrainingHitCoins`), 50 in all ([[onboarding]]). Nothing else about the dummy pays. Every coin and XP earned is celebrated where it was earned ([[effects-and-audio]]).
- Levels open the Spells Market's shelves: a rune or ready spell can be bought from its level on. Level 8 also lets a player carry two wands or staffs instead of one (`Config.CarrySlots`). Nothing is opened after level 20.
- Every level gained shows a "LEVEL UP" notification with a sound. It names what the levels passed put on the Spells Market's shelves that the player does not own ("New in the Spells Market: Lightning, Vortex, Echo."), and level 8's also says what it unlocked ([[hud-and-spellbook]]).

**Rules**

- A defeat counts once for every player who damaged the enemy. Defeats are still counted and saved, but unlock nothing.
- A purchase is permanent. Forging is free, and nothing is spent by casting ([[spell-system]]).
- The Spells Market sells nothing to a player who carries no wand or staff, so a new player's coins pay for the wand first.
- The first wand's spell (`Config.Starting`, Fireball) must be made of the free runes (`Defs.free`): `ProgressionService` refuses to load otherwise, since a spell of runes the player does not own would never cast and would be dropped on the next load.
- Buying at either merchant, and taking a wand or staff in hand at the Wand Merchant, need the player within 24 studs of him (`Config.SpellShopRange`, `Config.ShopRange`). A request refused for that is answered with the message "Walk back to the Spell Merchant" (or "…the Wand Merchant"), shown over the shop ([[spells-market]]).
- A rune bought shows "RUNE LEARNED" ([[item-reveal]]), then the notification "NEW RUNE LEARNED" with an "Open Spellbook" button ([[hud-and-spellbook]]).
- The HUD's Runes popover shows "Runes X / 30" and the next rune the Spells Market puts on its shelves, with its level.
- In Studio only: the forge and the Spells Market have "DEV: unlock all" (every rune and ready spell), and both shops have "DEV: reset progress" (back to a new player) and "DEV: +1,000 coins". The server refuses them all outside Studio; the [[admin-menu]] is separate and also works on live servers for admins. The Spells Market's remote also takes `devRestore` with a saved table, which restores it as a join would and stops that session's saving; the checks use it to try old saves. Without a table it does nothing, since a plain reset saves. And `devWhere` answers with where the server sees the character: the checks wait for it after they move the character ([[architecture]]).

**Saving**

- Saved for each player in the DataStore `SpellsmithPlayer_v1`, under `u_<UserId>`: the runes owned, the ready spells owned, defeats, level, XP, coins, every owned item with the spells stored in its slots (forged spells or ready spells), which items are carried and which is in hand, the tutorial step with its count of training hits, and how many times each mission was completed. Mana and cooldowns last for the session. The save's version is still 1: the ready spells and the `{ SpellId }` slots are optional fields, so an older save reads as one that owns no ready spell.
- Loaded when the player joins; saved when they leave, when the server closes, every 120 s if something changed, and before a teleport to another place, so the next server reads what this one wrote ([[missions]]).
- What is loaded is checked against the game: a rune, ready spell, item or slot that no longer exists is dropped; a slot whose runes, or whose ready spell, the save does not own is dropped; a player who owns items but carries none gets their best one in hand.
- Runes owned before 2026-12-08, the ones the defeat milestones gave included, stay owned.
- A save that carries no item goes back to the tutorial's `wand` step with a purse of at least 250. A saved step the game does not know goes on to `portal`. A save at the `rune` step with no rune the player could buy (none at their level within their purse, which a later price rise could cause) goes on to `train`, as after a dearer first wand ([[onboarding]]).
- If loading fails (the DataStore is down, or Studio has no access to it), the player plays as a new player and nothing is saved for them that session, so a failed load can never overwrite real progress. The player's `Unsaved` attribute says so.
- In Studio, saving needs Game Settings → Security → Enable Studio Access to API Services, which the place has on. A Studio playtest reads and writes the same save as the live game.
- **Publishing an update that adds to what is saved** (the Spells Market's new runes and the `spells` field, for one): publish it with "Migrate to latest update", or shut down the running servers. A server still on the old code drops the runes it does not know and the `spells` field when it saves a player, so a player who reaches one after playing on a new server loses them.

**Checked in a Studio playtest on 2026-12-08** (one player): nine slimes paying 4 coins each, with the purse rising from 1,000 to 1,036; the level-up event at level 2; progress loaded on the next join (coins, items, spells, tutorial step); DEV reset giving a new player, and that surviving a rejoin. Not checked: a failed load, two servers at once, the autosave, the look of the coin popup and the level notification (Studio's capture did not show them), the sounds by ear.

**Checked in Studio playtests on 2026-12-08 and 2026-12-09** (one player, saving switched off in the place's copy of `ProgressionService`, test saves restored with `devRestore`): the progression section of `studio/check_casts.luau`, 13 checks then and 14 since the final review's fixes. An old save keeps its runes, slots, numbers and step; ready spells and their slots are kept only when owned; a save without a wand goes back to `wand` with 250; DEV unlock all and DEV reset; refused purchases cost nothing (too few coins, too low a level, unknown ids, a wrong kind, no wand); a purchase within 24 studs of the Spell Merchant takes the price once and never works from 30; a ready spell goes into the first empty slot, equips and casts; a slot whose runes are not owned is dropped and casts nothing; a restored test save never saves; a first wand that leaves no rune money goes on to the training; the tutorial's order. Added with the final review's fixes on 2026-12-09, and passed: a save at the `rune` step with 149 coins comes back at `train` (with 150 it stays at `rune`); the refusal from 30 studs comes with "Walk back to the Spell Merchant"; `devRestore` without a table changes nothing. The owner's real save was read before and after the change: under the new code it loads with every field equal, plus an empty list of ready spells, and it was never written.
- **Saved since 2026-12-11**: `guideM1`, `"done"` once the player has finished Mission 1's first-run guide, so it plays only until then ([[onboarding]]). Since 2026-12-12 the server sets it when the player first clears Mission 1 (the guide's arrows to the chests and the gate show on every run until then).
- **Saved since 2026-12-12**: `receipts`, the newest 50 Robux purchase ids paid (`Config.ReceiptsKept`), so a pack Roblox sends again is never paid twice; a pack is paid only once the save holds its coins and its id (`Progression.grantPack`). DEV reset and `devRestore` keep it; an old save without it has bought nothing ([[coin-store]]).
- **Saved since 2026-12-13**: `capes`, the list of the [[wizard-capes]] the player has (bought with coins from their level since the ladder of ten, tier I free; the first three were free that morning and stay owned), and `cape`, the one worn or nothing. Only capes `Config.Capes` knows are kept, and the one worn only if it is among them. An old save without them has had none. DEV reset clears them and takes the cape off.
- **Saved since 2026-12-12**: `hints`, the list of the tutorial's contextual introductions the player has had (`teleport`, `shield`, `swap`, `staff`, `runes`, `afford:<item id>`, `area:<mission id>`), so each comes once ([[onboarding]]). The client names one through the `Mission` remote's `hint`; the server keeps only ids of a word, optionally a colon and a second word, 40 characters at most, 64 at most per player. An old save without it reads as one that has had none. DEV reset clears it, and the admin action `guide` too ([[admin-menu]]).

## Decisions

- **2026-12-07 — Guaranteed milestones by defeats.** *Why:* the brief wants every rune within 3–5 minutes with no grinding. *Instead of:* random drops. Superseded on 2026-12-08 by "Progress opens the shelves" below: runes are bought from a level, and defeats unlock nothing.
- **2026-12-07 — Credit every contributing player once.** *Why:* the brief; shared enemies in multiplayer.
- **2026-12-07 — Session-only progress.** *Why:* the brief allows it for the POC; saving comes later. Superseded on 2026-12-08 by "Progress is saved" below.
- **2026-12-07 — Levels are display-only for now.** They were built because the brief's HUD lists them, but given no effect. Superseded on 2026-12-08 by "Level 8 unlocks a second carried item" below.
- **2026-12-07 — Forging spends spell charges.** Each spell has a count; forging it into a wand uses one; more are bought. *Why:* the owner: "forging isn't infinity you need to buy spells to re-forge spells" ([[feedback-2026-12-07-lobby-decisions]]). *Instead of:* forging as often as the player likes, as today. Not built. Superseded on 2026-12-08 by "Purchases are permanent" below.

- **2026-12-08 — Give equipment upgrades combat value.** The shop will explain the gain over the equipped wand or staff before purchase. *Why:* the owner wants players to have a gameplay reason to save for an upgrade. *Instead of:* cosmetic-only purchases.
- **2026-12-08 — The currency is coins, earned from defeats.** 4, 8, 20 and 100 by enemy; 100 to start. The server owns the purse; the client never sends an amount. *Why:* the owner: "we should introduce monetary system, maybe coins and give user just enough to buy first wand" ([[feedback-2026-12-08-equipment-economy-tutorial]]). The rewards follow the XP, at 40 to 50% of it. *Instead of:* a reward only for finishing a mission, which does not exist yet. The starting purse became 250 on 2026-12-08: see "The starting purse pays for the first wand and one rune" below.
- **2026-12-08 — Progress is saved.** A DataStore holds runes, XP, coins, equipment and the tutorial step. *Why:* bought items that vanish on leaving are not worth saving coins for; the owner approved saving with the proposal. It also answers what the split into places will need ([[level-structure]]). *Instead of:* session-only progress.
- **2026-12-08 — A failed load never saves.** *Why:* otherwise one DataStore outage would replace a player's progress with a new player's. *Instead of:* retrying forever, or saving regardless.
- **2026-12-08 — Completing a mission pays a bonus, larger the first time.** 150 and 50 coins for Mission 1; first guesses. *Why and instead of what:* on [[missions]].
- **2026-12-08 — Level 8 unlocks a second carried item.** *Why:* the owner wants carrying more to come with level ([[equipment]]). It is the first thing a level gives. *Instead of:* buying the second place.
- **2026-12-08 — Purchases are permanent.** A rune or a ready spell is bought once and owned for good, like a wand; forging stays free. *Why:* asked whether buying is permanent or spends charges, with Claude recommending permanent, the owner answered "Yeah do maybe 3 free and then other must be bought and unlocked" ([[feedback-2026-12-08-spells-market]]). *Instead of:* the spell charges decided on 2026-12-07 and never built, which this supersedes.
- **2026-12-08 — Three free runes, the rest bought.** Every player owns Fire, Projectile and None; every other rune, the six of before included, and every ready spell is bought with coins. *Why:* the owner's "maybe 3 free". *Instead of:* runes given by defeats.
- **2026-12-08 — Progress opens the shelves.** Each rune and ready spell has a level, and the shop shows it locked below that level. Defeats no longer unlock runes. *Why:* Claude recommended levels over everything for sale from the start, and the owner agreed: "yes, do the progress opens shelves". Levels now give something at nearly every step. *Instead of:* the defeat milestones, which this supersedes, or every shelf open at once.
- **2026-12-08 — Players keep what they have.** Runes unlocked by defeats before the change stay owned, and no saved rune, coin, item or forged spell is lost. *Why:* the design's first anti-goal: no existing player loses anything when this ships. *Instead of:* resetting everyone to the three free runes.
- **2026-12-08 — The starting purse pays for the first wand and one rune.** 250 coins, and Frost, Burst and Chain cost 150 from level 1. *Why:* the tutorial now has the player buy a rune after the wand ([[onboarding]]). *Instead of:* 100, exactly the first wand's price.
- **2026-12-09 — No Spells Market purchase without a wand or staff.** *Why:* a rune bought before the first wand left the tutorial's rune step unpayable, and a purse topped up on every join without a wand bought runes for free. Claude's ruling after the review of the build (ruling R20); details on [[spells-market]].
- **2026-12-09 — A restored test save never saves.** `devRestore` marks the session unsaved, as a failed load does. *Why:* a Studio playtest uses the owner's live save, so a check that restores a made-up save must never be able to write it, even with the manual save-off patch forgotten. Fixed after the review of the build. *Instead of:* relying on that patch alone.
- **2026-12-09 — Studio admin edits use a session-only profile.** The server applies each edit to the requesting player and disables further saves for that play session. *Why:* Studio shares the live progression store. *Instead of:* saving test balances and unlocks to the regular profile. Still so in Studio; narrowed on 2026-12-12 by "On live servers admin edits save; in Studio they stay session-only" on [[admin-menu]], where edits also act on any player in the server.
- **2026-12-12 — Admins edit any player's progress on live servers, and it saves.** The accounts in `Config.Admins` (the owner's) get the admin menu in the real game; its coin and level edits save like any progress. Coins are clamped to 0 to 1,000,000 and levels to 1 to 100. *Why:* the owner asked for the admin menu in the real game and for giving coins and levels to players in the server ([[feedback-2026-12-12-live-admin-menu]]). *Instead of:* Studio-only, self-only edits. Details and the other options on [[admin-menu]].

- **2026-12-09 — Move Studio progression controls to bottom left.** *Why:* the minimap and coin purse occupy the top-right corner in the new HUD. *Instead of:* opening Admin over the map.

- **2026-12-12 — The tutorial's training pays coins.** 10 a hit, 50 in all. *Why:* the owner asked for an early rewarding experience with visible number pop-ups; the first minute paid only XP. The first meaningful upgrades (the wand and a rune) were already affordable from the first second, so the starting purse stays ([[feedback-2026-12-12-onboarding-and-goals]]). *Instead of:* a smaller starting purse.
- **2026-12-12 — What the player has been introduced to is saved.** *Why:* contextual introductions come once ever, not once a session. *Instead of:* a per-session memory, which would teach a returning player the teleport again.
- **2026-12-12 — Coins can be bought with Robux.** Five packs in the Coin Shop, 1,000 coins for 49 Robux to 25,600 for 799, a bigger bonus on a bigger pack. *Why:* the owner asked for coin packs for Robux ([[feedback-2026-12-12-coin-shop-and-sounds]]). Everything stays earnable in play; the packs sell time, not things a player could not earn. Details and the price ladder on [[coin-store]]. *Instead of:* selling items or spells for Robux directly.

## Open questions

- Saves have no session lock: one place and one server per player make it safe today. Once missions are places of their own ([[level-structure]]), a teleport can start the next server before the last one has saved, so the save needs a lock or a handover then.
- Every price and level, and whether 250 coins plus 350 and 250 a clear pace the shelves well, are first guesses not yet tried in play. Nothing opens after level 20. See [[open-questions]].
- The Guardian's summoned slimes pay coins and XP like any slime, so a long boss fight pays more than a short one. Not decided whether that should be so.

## Related

[[equipment]] · [[spells-market]] · [[ready-spells]] · [[onboarding]] · [[spell-system]] · [[hud-and-spellbook]] · [[admin-menu]] · [[coin-store]] · [[open-questions]]
