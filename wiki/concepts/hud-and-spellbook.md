---
type: concept
tags: [ui]
aliases: [HUD, Spellbook, Spell Forge window, Forge window, Hotbar, Unlock notification, GUI, Toast, Tutorial banner, Purse, Wallet, Swap button, Shop window, Objective panel]
updated: 2026-12-08
reviewed: true
---
# HUD and spellbook

The HUD and the Spell Forge window are built to match the owner's two GUI concepts ([[gui-concepts-2026-12-07]]). Both use dark purple panels with gold frames, glossy icons and a chunky serif for titles. The HUD keeps the screen centre clear. The Spell Forge is one centred window where spells are made. The art was generated with fal.ai from the concepts and uploaded to Roblox ([[gui-art]]). Layout, text and bars are built in code.

## Current design

Code: `HUDController.luau`, `SpellbookController.luau`, `MarketController.luau` and `MarketView.luau` (the shop), `UIKit.luau` (theme and helpers), `UIAssets.luau` (the uploaded images, generated: never edit by hand). Fonts: Merriweather Heavy for titles, with a gold gradient and dark outline; Nunito Heavy and ExtraBold for everything else.

**HUD**

| Area | Contents |
|---|---|
| Top left | Player panel: the player's Roblox headshot in a gold ring with a "Lv. N" badge, their display name, HP bar (heart icon) and MP bar (mana crystal icon) with "current / max" (the max follows the item in hand), a slim XP bar under them, and "Chilled" while slowed. Beside the bars, the purse: a coin and the player's coins ([[progression]]) |
| Left, under the panel | Spellbook, Runes and Quests buttons. Runes opens a popover: "Runes X / 9", a bar, and "Next: <rune> in N defeats" |
| Top centre | The banner. Where spells work and a wand is in hand: "Cast your spell!", then "Click [mouse] to throw a <spell> and defeat the slimes!" (touch: "Hold the round button to throw a …"), until the first cast or the first forged spell. During the tutorial it shows the step instead: "Get your first wand!", "Learn to cast!" (on the training ground "Hit the training dummy!" with the hits so far, "N / 5"), then "Adventure awaits!" ([[onboarding]]). Otherwise it is out of sight. Below the top bar: the boss bar (within 80 studs of the [[crystal-guardian]]), with what the boss resists under it ("Resists Frost") and one notification panel with a queue: "NEW RUNE DISCOVERED" with an Open Spellbook button, and "LEVEL UP" with the new level and, at level 8, what it unlocked |
| Bottom centre | Hotbar: a gold-framed tray with a gem and the slots of the item in hand, three for a wand and four for a staff, with number badges; the tray is as wide as its slots. The selected slot glows orange; cooldowns darken the slot and count down. An empty slot shows "+". Without a wand there is no hotbar. Left of the tray, once two items are carried: the Swap button (a wand, "Swap", and an "R" badge on desktop) ([[equipment]]) |
| Top right | On a mission run, the objective panel: "MISSION 1", the mission's name, its goal beside a gem, "Enemies defeated N / 14", and Leave, which takes two clicks ([[missions]]) |
| Bottom right | Desktop: a round Dash button (118 px at scale 1). Touch: a Cast button (96) showing the equipped spell, and Dash (70), up-left of Roblox's jump button |
| Toasts | Short messages ("Not enough mana", "Spells work only in the training ground", "Quests are coming soon", "Stand near the training dummy to test spells", "Buy your first wand at Wands & Staffs", "<item> in hand"). Above the hotbar; while the forge is open, at the bottom edge under its window. They have their own layer above the forge |

- The HUD scales with screen height: height ÷ 720, limited to 0.6–1.7, with a floor of 0.62 on touch screens.
- Areas are placed relative to Roblox's top bar (`GuiService:GetGuiInset`), so nothing hides under it.
- Quests is a placeholder: it only shows "Quests are coming soon".
- The loading screen, the mission's cinematic and the completion view are screens of their own, above the HUD; the HUD and its toasts are hidden during the cinematic ([[missions]]).
- Roblox's own health bar and backpack are turned off.

**Spell Forge window** (opened with B, the Spellbook button, E at the forge, an unlock notification, or by pressing an empty slot)

| Part | What it shows |
|---|---|
| Title | "Spell Forge" on a gold-framed plaque with a crest; close X top right |
| Rune rows | Element, Behavior and Modifier, each with its icon and three rune buttons generated from the rune data. The chosen rune has a gold frame, a glow and a check badge. Locked runes show a lock and "N more defeats" |
| Formula | The three chosen runes as octagons joined by gold "+" signs |
| Runes Unlocked | A strip of all nine runes: chosen runes framed in gold, locked ones with a lock |
| Preview | A painted illustration of the exact combination (27 pictures, one per Element × Behavior × Modifier), the spell name between sparkles, its description, and a gold damage line: the runes' damage, and "(×1.42 with Walnut Crook)" when the item in hand has a multiplier |
| Stats | Mana Cost and Cooldown boxes; the cooldown is the one the item in hand gives |
| Buttons | Create & Equip (gold) with the target slot on its badge; Test Spell (purple, with a play icon) |

- The window is centred at 956 × 534 at scale 1. Scale = the smaller of (screen height − 80) ÷ 604 and (screen width − 24) ÷ 976, at most 1.6. On a phone in landscape that is about 0.52.
- While it is open, the screen dims (black at 0.55 transparency), the world is blurred (`BlurEffect` size 10), and the HUD steps back to a compact "Lv. N" and XP bar in the top left.
- Create & Equip saves into the slot on its badge, in the item in hand, and selects it. Clicking the badge cycles through that item's slots, and keys 1–4 set it while the forge is open (4 only with a staff).
- The forge does not open without a wand: it says "Buy your first wand at Wands & Staffs".
- Test Spell casts the unsaved spell at the [[training-dummy]] for free within 80 studs of it (`Config.TestRange`; it was 45, then 60, then 75 on 2026-12-07, and became 80 on 2026-12-08 when the training ground grew: [[training-dummy]]). The window and blur step away for 2.4 s so the cast can be watched. Away from the dummy the button is dimmed and explains why when clicked.
- "DEV: unlock all runes" appears only in Studio; the server refuses it elsewhere.

**Rules**

- The hotbar slots are the spell slots of the wand or staff in hand: three or four ([[equipment]]).
- Opening from an unlock notification preselects the new rune.
- The default save target is the first empty slot, so nothing is overwritten by accident.
- Pressing an empty slot opens the forge for that slot.
- A spell's icon is the picture for its element and behavior, with the modifier's rune in a badge.

**Decided, not built** (the owner, 2026-12-07, [[feedback-2026-12-07-lobby-decisions]])

- **Mission map**: stepping into the lobby portal opens a progression map. The lobby sits in the centre and the missions spiral outward from it in a circular web. Each mission is a square picture of its map with its number above it. A locked mission has a dark overlay on its picture and a lock icon in the centre. Picking an unlocked mission teleports the player there ([[level-structure]]). The mission pictures will be generated later.

**Wands & Staffs shop.** Use Browse shop at the Wand Merchant to open the full-screen view, titled "Wands & Staffs". Two tabs, Wands and Staffs, list five items each with a thumbnail, the name, and "In hand", "Carried", "Owned" or the price. Drag the central 3D model or use its turn buttons. A table compares the item in hand with the selected one: spell damage, damage taken, spell cooldown, max mana and spell slots, green where the selected one is better, red where it is worse, and "—" in the first column before the first wand. Under it a line says how many items are carried or that level 8 allows two. The button buys (which also puts the item in hand), equips, or says how many coins are missing. The purse shows the player's coins with the coin icon. The server decides every purchase; the window redraws from the state it sends ([[equipment]]). A bought item is presented by the [[item-reveal]], and the shop and the HUD step aside until it is put away. The thumbnails and the selected staff follow the diamond poses on the wall behind the merchant. The close button returns control to the player. In Studio the header has "DEV: reset progress" and "DEV: +1,000 coins".

## Decisions

- **2026-12-07 — Saved spells and hotbar slots are the same three things.** *Why:* simplest reading of "save up to three spells and equip them in the hotbar". *Instead of:* a separate spell library. Superseded on 2026-12-08 by "The hotbar is the item in hand" below.
- **2026-12-07 — Spellbook docked left, not centered.** *Why:* the player can watch a test cast and keep an eye on enemies. Superseded on 2026-12-07 by "The Spell Forge is a centred window" below.
- **2026-12-07 — Locked runes are shown with their unlock distance.** *Why:* the brief wants curiosity about future combinations.
- **2026-12-07 — Notification preselects the new rune.** *Why:* gets a new player to their first custom spell in two clicks.
- **2026-12-07 — HUD scale raised and tied to screen height.** At a fixed size it was too small on high-resolution screens, and boss bar and notification overlapped the XP bar. They now sit in one scaled stack. The touch floor of 0.75 was superseded on 2026-12-07 by "The GUI follows the owner's concepts" below.
- **2026-12-07 — Emoji as placeholder icons.** *Why:* no art assets needed. One glyph without font support rendered as an empty box on the cast button, which is why that button shows the element icon. Superseded on 2026-12-07 by "The GUI follows the owner's concepts" below.
- **2026-12-07 — The GUI follows the owner's concepts.** The HUD and spellbook were rebuilt to match two concept images: player panel with portrait top left, Spellbook/Runes/Quests buttons, a tutorial banner, a framed hotbar, a round Dash button, and the Spell Forge window. Icons, frames, buttons and the 27 preview pictures are generated images ([[gui-art]]). The touch floor of the HUD scale dropped from 0.75 to 0.62 because the new panels are larger at scale 1. *Why:* the owner asked for the GUI "exactly like in these images". *Instead of:* the emoji icons and plain translucent panels.
- **2026-12-07 — The Spell Forge is a centred window.** It dims and blurs the world and the HUD shrinks to a level bar, as in the concept. Test Spell hides the window for 2.4 s instead, so test casts can still be watched. *Instead of:* the window docked left of centre.
- **2026-12-07 — Concept details not taken over.** The concept's level locks on slots 2 and 3 ("Lv. 3", "Lv. 5") would contradict "three saved spells"; levels grant nothing yet ([[progression]]). Its mana cost of 47 for Infernal Storm is a mock-up: the game shows the code's value, 56. Enemy plates show no level because enemies have none. These stay open in [[open-questions]].
- **2026-12-07 — The target slot sits on the Create & Equip button.** A numbered badge on the button, cycled by clicking it or by keys 1–3. *Why:* the concept has no slot picker, and the default (first empty slot) is right most of the time. *Instead of:* the old "Save to slot" row.
- **2026-12-07 — Toasts have their own layer above the forge.** *Why:* in playtest, messages raised inside the forge (such as clicking a locked rune) were hidden with the hotbar.
- **2026-12-07 — The mission list is a spiral progression map.** The lobby in the centre, missions spiralling out as square pictures with their numbers above, locked ones dark with a lock icon. *Why:* the owner's design ([[feedback-2026-12-07-lobby-decisions]]); it shows how far a player has come and what lies ahead. *Instead of:* a plain list of unlocked missions. Not built.
- **2026-12-07 — Saved spells will live in wands of four slots.** Two wands to start. When built, this supersedes "Saved spells and hotbar slots are the same three things" above ([[spell-system]]). *Why:* the owner's wand design. Not built. Superseded on 2026-12-08 by "The hotbar is the item in hand" below.
- **2026-12-07 — The tutorial banner steps away where spells are off.** While the player stands in the lobby outside the training ground, the banner moves out of sight; it comes back on the lawn or in Mission 1, until the first cast as before. *Why:* it says "Cast your spell!" and "defeat the slimes", which the lobby no longer allows there ([[lobby]], [[feedback-2026-12-07-lobby-wall-and-casting]]). *Instead of:* leaving it up, telling players to do what is refused; or a lobby text of its own, which the owner has not asked for.

- **2026-12-08 — Build the full-screen wand inspector first.** The player can browse, rotate, compare, buy and equip in the preview. *Why:* the owner wants to try the interaction in the game before connecting combat. *Instead of:* activating staff sales or combat modifiers with the first UI build.

- **2026-12-08 — Open the staff collection for inspection.** Staff rows select the same models as the physical display. *Why:* players can inspect the imported crowns and moving diamonds in the existing showcase. *Instead of:* the empty Staffs collection from the first UI build. See [[feedback-2026-12-08-staff-market]].
- **2026-12-08 — The hotbar is the item in hand.** Three slots for a wand, four for a staff; no hotbar without one; a Swap button once two are carried. *Why:* the owner: "bottom middle will appear fourth slot once player caries a staff" ([[feedback-2026-12-08-equipment-economy-tutorial]]). *Instead of:* three fixed slots.
- **2026-12-08 — The shop is real, and compares five numbers.** The server owns the purse and the inventory; the preview wallet is gone. Max mana and spell slots joined the comparison; the "Equipment bonuses" heading and the staff descriptions made room for them. *Instead of:* the client-only preview of the first build.
- **2026-12-08 — One banner for the tutorial and the cast hint; one panel for runes and levels.** *Why:* the tutorial's steps and "Cast your spell!" never apply at the same place, and a level-up is the same kind of news as a rune. *Instead of:* a second banner and a second panel.
- **2026-12-08 — The purse sits beside the HP and MP bars.** *Why:* the top right belongs to Roblox's own menu and player list. Claude's call.
- **2026-12-08 — A bought item gets the item reveal, not a toast.** The "<item> is yours!" toast is gone. *Why:* the owner asked for an acquisition animation with the item in the middle of the screen ([[item-reveal]]).

## Open questions

- Quests has no content yet, and levels unlock nothing ([[open-questions]]).
- Mission map: whether locked missions show their picture under the overlay or a blank, how far ahead the spiral shows, and how it fits a phone screen.
- The HUD does not name the item in hand: a toast names it on a swap, and the hand shows it. The forge does not say which item it writes into either.
- The shop's five comparison rows, the purse and the Swap button have not been seen on a phone.
- On a phone the forge window is scaled to about 0.52 and its rune buttons are small. Not tried on a real device.

## Related

[[gui-art]] · [[gui-concepts-2026-12-07]] · [[combat-and-controls]] · [[progression]] · [[equipment]] · [[onboarding]] · [[spell-system]] · [[art-style]]
