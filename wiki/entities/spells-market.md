---
type: entity
tags: [ui, progression, spells, balance]
aliases: [Spells Market, Spell shop, Rune shop, Browse spells, SpellMarketController, Spell Merchant's shop]
updated: 2026-12-15
reviewed: true
---
# Spells Market

The shop at the Spells Market stall in the [[lobby]], opened at the Spell Merchant. It sells the 27 runes that are not free and the ten [[ready-spells]] for coins, each once and for good, each from its own level. The full-screen shop opens an illustrated book in a starlit library. Its pages hold the catalogue, a framed painting or rune, and the details and action for the selected item. The server decides every purchase. Built as checkpoint 1 of the owner's request ([[feedback-2026-12-08-spells-market]]).

## Current design

Code: `SpellMarketController.luau` (the shop), `MarketBookView.luau` (the book layout and controls), `RuneArt.luau` (the pictures, [[gui-art]]), `Progression.buy` and `Progression.equipSpell` in `ProgressionService.luau` (the server), the `Market` remote in `Main.server.luau`, `SpellMarketPrompt` in `Salesmen.server.luau`, `Config.SpellShopRange`. Prices and levels are in `SpellDefinitions/` (one module per kind).

**Opening.** The Spell Merchant offers "Browse spells" (the prompt reads "Spells Market": E, 13 studs, through the counter). It does not open while an [[item-reveal]] is up. The forge does not open here any more: it opens from the HUD, anywhere ([[hud-and-spellbook]]).

**The view**

The owner’s reference sets the landscape composition. The tabs hang from a leather band with brass ends along the book's top edge (since 2026-12-11, generated art, [[gui-art]]): the current tab is a gold bookmark that hangs over the page, the others are purple and end at the page's edge. With four tabs the band is centred between the title and the purse (tabs 246 wide, 258 apart, centre x 1428); with two, on the spine. Until 2026-12-11 the tabs stood over a thin rail whose sprite carried a piece of a gold tab at its left end, which showed under the first tab when it was not selected. The selected row has a gold edge and level-locked entries carry a red seal with the actual required level. The action shows the live price or shortfall. The purse’s plus explains how to earn coins. Short screens scroll the shelf, and portrait moves the details below the list and preview.

| Part | What it shows |
|---|---|
| Header | "Spells Market" (on phones in landscape, since 2026-12-12, on its side in the margin left of the book, clear of Roblox's buttons: [[hud-and-spellbook]]), the four tabs, the purse (a coin and the player's coins; its "+" opens the [[coin-store]] since 2026-12-12), the close button |
| Tabs | Spells, Elements, Behaviors, Modifiers: ten entries each, in shop order |
| Rows | Each of the 30 runes has a dedicated icon in the row and detail view. Ready spells use their paintings; the name; "Owned", the price ("150 coins"), or "Level N" with a lock on the picture while the player is below that level |
| Detail | The large picture, the kind ("Element rune", "Ready spell · Tier V Ultimate", "Ready spell · Tier VI Mythic": a ready spell's heading names its tier, and its star moves to follow it; [[spell-tiers]]), the name, the description, a box of numbers, a note and one button |

Studio verification on 2026-12-09 covered all 40 entries across four tabs with no overflowing text labels in the desktop layout. A test profile with 1,650 coins bought Boulder Crash for 1,500, saw its reveal, and equipped it to slot 1. Selecting an owned rune opened the forge.

**Numbers shown**

| Kind | Rows |
|---|---|
| Element | Damage ×, Mana ×, Speed ×, Status with its time or distance ("Slow · 3 s", "Knockback · 8 studs") |
| Behavior | Damage ("38", "9 x 8 ticks", "11 x 5 bolts", "14 x 15 drops", "8 a pulse"), Cooldown, Mana, Shape (from its shape numbers: "radius 12 · 4 s", "5 bolts · 36° fan · range 70") |
| Modifier | Damage ×, Mana ×, Cooldown × (what it does is the description) |
| Ready spell | Damage as the forge writes it, with a multi-hit spell's count in the Behaviors tab's words ("33 x 7 ticks + daze", "24 x 24 drops + burn", "16 x 7 bolts + soak", "10 a pulse + knockback"; both come from `SpellFactory.hits`), Cooldown with the item in hand, Mana, Runes ("Earth + Projectile + Shards") |

The note reads "Combine runes into spells in your Spellbook." for a rune, and for a ready spell the damage multiplier of the item in hand when it is not 1 ("Damage ×1.42 with Walnut Crook").

**The button**

| Says | When | Pressing it |
|---|---|---|
| "Buy · N coins" | Not owned, at the player's level, a wand or staff carried, enough coins | Asks the server to buy it |
| "Need N more coins" | Short of coins (the button looks shut, with its lock) | Opens the [[coin-store]] (since 2026-12-12; nothing before) |
| "Reaches level N" | Below its level | Nothing |
| "Buy your first wand at Wands & Staffs" | No wand or staff (also for an owned ready spell) | Nothing |
| "Owned · open the forge" | An owned rune | Closes the shop and opens the forge with that rune chosen |
| "Equip to slot N" | An owned ready spell in no slot of the item in hand: the first empty slot, else the slot selected on the hotbar | Puts it there |
| "In slot N" | An owned ready spell already in slot N of the item in hand | Nothing |

**Prices and levels** (`price` and `level` in `SpellDefinitions/`; Fire, Projectile and None are free and owned from the start, level 0)

| Level | Element | Behavior | Modifier | Ready spell |
|---:|---|---|---|---|
| 1 | Frost 150 | Burst 150 | Chain 150 | |
| 3 | Lightning 250 | Vortex 300 | Echo 250 | |
| 4 | Earth 400 | Barrage 450 | Rapid 350 | |
| 5 | Wind 500 | Nova 550 | Shards 450 | Boulder Crash 1,500 |
| 6 | Water 600 | Wave 650 | Siphon 500 | Tidal Barrage 1,800 |
| 7 | Nature 700 | | Gravity 600 | Gale Sphere 2,000 |
| 8 | | Orb 800 | Lingering 700 | Thornstorm 2,400 |
| 9 | Light 900 | Beam 1,000 | | |
| 10 | Shadow 1,000 | | Overcharge 900 | Void Lance 3,000 |
| 11 | | Meteor 1,200 | | |
| 12 | Arcane 1,200 | | Volatile 1,000 | Radiant Cannon 3,600 |
| 13 | | Rain 1,400 | | Absolute Zero 3,800 |
| 15 | | | | Meteor Storm 4,500 |
| 17 | | | | Thunder Judgement 5,500 |
| 20 | | | | Arcane Cataclysm 7,000 |
| 22 to 50 | | | | The ten mythic spells (since 2026-12-14), one every three levels or so: Dragon's Breath 8,000 at 22, Glacial Lance 9,500 at 25, Thunder Cage 11,000 at 28, Worldbreaker 13,000 at 31, Tempest Ascendant 15,000 at 34, Tsunami 17,500 at 37, Briarheart Eruption 20,000 at 40, Astral Barrage 23,000 at 43, Singularity 26,000 at 46, Heaven's Verdict 30,000 at 50 ([[ready-spells]]) |

All the runes together cost 17,100 coins (elements 5,700, behaviors 6,500, modifiers 4,900) and the first ten ready spells 35,100; the ten mythic spells 173,000 more. A first clear of Mission 1 pays 350 coins and a repeat 250, and level 20 takes about ten clears' XP ([[progression]]), so the shelves are meant to last into later missions.

**Buying** (`Market` remote: `buy`, a kind and an id)

- The client names only the kind (`Element`, `Behavior`, `Modifier` or `Spell`) and the id.
- The server refuses, changing nothing and answering with the player's state, unless: the id is on that kind's shelf; the player carries a wand or staff; it is not owned; the player's level is at least its level; they have the coins; 0.3 s have passed since their last purchase (a spammed request buys once); and their character is within 24 studs of the Spell Merchant (`Config.SpellShopRange`, measured from his root). A purchase refused for the distance alone also brings the message "Walk back to the Spell Merchant", shown over the shop (the HUD's toast layer is above it).
- On success it takes the coins and the item is owned for good: a rune joins the player's runes, a ready spell their ready spells. A ready spell goes into the first empty slot of the item in hand, if there is one. A rune bought at the tutorial's `rune` step moves it on to `forge` ([[onboarding]]). The server sends `learned`, then the new state.
- `equip` (a ready spell's id and a slot) goes through the forge's save: any slot of the item in hand, an owned ready spell, from anywhere, as the forge saves.

**After buying.** The [[item-reveal]] shows "RUNE LEARNED" with the rune's icon or "SPELL LEARNED" with the spell's painting, its name and description, and its two sounds. After a rune's reveal the HUD's notification says "NEW RUNE LEARNED" with Open Spellbook ([[hud-and-spellbook]]). A ready spell bought into a slot then reads "In slot N".

**Selection.** Each visit opens on the last tab used (Spells the first time). A tab starts at the first entry the player can buy, else its first entry, and keeps its pick while the shop stays open. At the tutorial's `rune` step the shop opens on Elements at the first rune the player can buy (Frost for a new player), and the rows of the runes they can buy now pulse with a gold glow (Frost, Burst and Chain); buying one closes the shop behind its reveal.

**Closing.** The X, the gamepad's B, the character leaving, "Owned · open the forge", and the end of the tutorial's `rune` step close it. While it is open its backdrop covers the whole screen, the world's prompts are off, walking is meant to be off (see Open questions), and the gamepad's selection is kept and given back on closing. The view switches them off only once it is built, so a view that fails to build leaves them on.

**DEV buttons** (Studio only, under the picture): "DEV: reset progress", "DEV: +1,000 coins" and "DEV: unlock all", which gives every rune and ready spell. The server ignores them outside Studio.

**Checked in Studio playtests on 2026-12-09** (one player, desktop, saving off, test saves): every button state for a rune and for a ready spell; buying a rune and a ready spell, Equip and the automatic equip, confirmed in the server's state; the reveal; the tutorial's opening at Frost with the glow; closing by every route, with the prompts given back. The Wands & Staffs shop was unchanged: every GUI object of both its tabs was listed before and after and the lists were identical. The progression section of `studio/check_casts.luau` (14 checks since the final review's fixes) covers the server's rules ([[progression]]); it passed again after those fixes, with the tutorial section's shop checks. Also seen after them, in a screenshot: "Walk back to the Spell Merchant" over the open shop after Buy was pressed from 30 studs (the purse stayed at 1,000), and the Spells tab's Damage row for Meteor Storm reading "24 x 24 drops + burn". Not checked: phones, a second player.

**In the lobby since 2026-12-15**: the stall (`Map.Lobby.SpellForge`) stands at (88, 40) beside Wands & Staffs, its counter facing the plaza (south), a loam strip in front; the Spell Merchant moved with it ([[lobby]]). A new player owns Fireball's runes and gets a first rune free from the endless tower's Stage 1, so the market's first sale is no longer the tutorial's ([[onboarding]]).

## Decisions

- **2026-12-08 — The Spells Market sells runes and ready spells.** *Why:* the owner: "We need spells shop to open and offer to buy spells not to open our forge view" ([[feedback-2026-12-08-spells-market]]). Coins get a second use, and spells become something to save for. *Instead of:* the market's counter opening the forge, as since 2026-12-07 ([[lobby]]).
- **2026-12-08 — The same full-screen view as Wands & Staffs, with four tabs.** *Why:* the owner asked for "same kind of UI style like we have for wands and staffs store" with tabs for spells, elements, behaviors and modifiers. *Instead of:* a window of its own.
- **2026-12-08 — Bought once, owned for good; progress opens the shelves.** Each rune and ready spell has a level below which the shop shows it locked. The rules and the reasons are on [[progression]] ("Purchases are permanent", "Progress opens the shelves").
- **2026-12-08 — Prices and levels as Claude proposed.** Runes cost 150 to 1,400 coins from levels 1 to 13; ready spells 1,500 to 7,000 from levels 5 to 20. *Why:* the owner: "all good". Every number is a first guess, to tune by play.
- **2026-12-09 — No purchase without a wand or staff.** The shop says "Buy your first wand at Wands & Staffs". *Why:* a new player's 250 coins must pay for the wand first. A rune bought before the wand left the tutorial's rune step unpayable for good, and a purse that is topped up on every join without a wand would have bought runes for free. Claude's ruling after the review of the build (ruling R20). *Instead of:* selling to anyone with the coins, as the design said.
- **2026-12-09 — "In slot N" for a ready spell already in a slot.** *Why:* a spell its purchase put into slot 2 would otherwise offer "Equip to slot 3" and make a duplicate. It mirrors the wand shop's "In hand". Claude's call. *Instead of:* offering Equip again.
- **2026-12-09 — The shop closes itself after the tutorial's first rune.** *Why:* the forge step's banner and the glowing Spellbook button must be in sight when the reveal ends, and the full-screen shop would hide them. *Instead of:* leaving the shop open behind the reveal.
- **2026-12-09 — E does not open the shop while a reveal is up.** *Why:* the prompts come back as soon as the shop closes behind the tutorial's reveal, so E reopened it under the reveal. *Instead of:* holding the prompts off until the reveal ends.
- **2026-12-09 — One view for both shops.** `MarketView` takes a title, tab names and a picture mode, and holds the screen takeover (prompts, controls, gamepad selection) for both. *Why:* one copy of the layout and the takeover. *Instead of:* a second view for the Spells Market. Superseded on 2026-12-09 by the illustrated book layout.
- **2026-12-09 — A purchase refused for distance says so.** The server sends "Walk back to the Spell Merchant" ("…the Wand Merchant" at Wands & Staffs) as a notice, and toasts show above the shops. *Why:* the shops do not stop walking, so a keyboard player could drift past 24 studs behind the full-screen shop and press Buy with nothing happening. Fixed after the final review of the checkpoint. *Instead of:* a refusal with no word, or closing the shop when the player walks away, which needs the walking fixed first.

- **2026-12-09 — Give the Spells Market its own illustrated book.** The owner supplied a layout and four source images. *Why:* reproduce the parchment, celestial frame and catalogue controls while keeping live market data. *Instead of:* sharing the wand shop’s celestial layout.

- **2026-12-11 — The tabs hang from a leather band.** *Why:* the owner: the tabs looked "hanging in the air" and the unselected first tab still showed a selected tab's bottom (a piece of a gold tab baked into the rail's sprite); the owner's Wands & Staffs mock-up hangs them from a band ([[feedback-2026-12-11-book-tabs-wands-shop]]). *Instead of:* the rail.
- **2026-12-12 — A ready spell's heading names its tier.** "READY SPELL · TIER IV" or "· TIER V" ([[spell-tiers]]). *Why:* the tiers are what sets the ultimates apart, and the buyer should see it before paying. *Instead of:* a fifth row in the box of numbers, which has four.
- **2026-12-12 — Short of coins, the button opens the Coin Shop.** It still reads "Need N more coins" and looks shut. *Why:* that is when a player wants coins ([[coin-store]]). *Instead of:* a button that does nothing.
- **2026-12-15 — The stall moves to the plaza's north-east, beside Wands & Staffs.** *Why:* the owner's drawing ([[feedback-2026-12-15-new-lobby-layout]]). *Instead of:* at the west end of the old court's crossroads.

## Open questions

- Every price and level is a first guess, to tune by play ([[open-questions]]).
- Touch usability of the scrolling catalogue still needs a physical phone playtest.
- The shop does not stop the player walking. In this Studio the `PlayerModule` is not in PlayerScripts, so the controls cannot be switched off (Wands & Staffs has the same problem). A player who walks more than 24 studs away has their purchases refused, with the message "Walk back to the Spell Merchant".

## Related

[[ready-spells]] · [[progression]] · [[elements]] · [[behaviors]] · [[modifiers]] · [[hud-and-spellbook]] · [[item-reveal]] · [[onboarding]] · [[lobby]] · [[equipment]] · [[feedback-2026-12-08-spells-market]]
