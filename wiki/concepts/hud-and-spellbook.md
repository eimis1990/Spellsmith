---
type: concept
tags: [ui]
aliases: [HUD, Spellbook, Spell Forge window, Forge window, Hotbar, Unlock notification, Rune notification, GUI, Toast, Tutorial banner, Purse, Wallet, Swap button, Shop window, Objective panel, Ready spells row, Runes popover]
updated: 2026-12-11
reviewed: true
---
# HUD and spellbook

The gameplay HUD uses the owner's illustrated portrait, parchment, compass and equipment trays. The Spell Forge follows the earlier purple-and-gold concept ([[gui-concepts-2026-12-07]]). Both draw live game state over the uploaded artwork ([[gui-art]]).

## Current design

Studio Play adds an Admin button in the bottom-left safe area. It opens Playtest controls with the current coin balance and level, numeric entry with Set or Enter, and buttons for level gates, spell and rune ownership, and mission access. The panel opens above the button, confirms the server result and closes with the same button. See [[progression]].

Code: `HUDController.luau`, `SpellbookController.luau`, `MarketController.luau` and `MarketView.luau` (the Wands & Staffs shop), `SpellMarketController.luau` and `MarketBookView.luau` (the illustrated [[spells-market]]), `RuneArt.luau` (every rune and spell picture, and the modifier badge), `UIKit.luau` (theme and helpers), `UIAssets.luau` (the uploaded images, generated: never edit by hand). Fonts: Merriweather Heavy for titles, with a gold gradient and dark outline; Nunito Heavy and ExtraBold for everything else.

**HUD**

| Area | Contents |
|---|---|
| Top left | Player panel: the player's Roblox headshot in a gold ring with a "Lv. N" badge, their display name, HP bar (heart icon) and MP bar (mana crystal icon) with "current / max" (the max follows the item in hand), a gold XP gauge labelled XP showing current experience divided by the threshold for the next level, and "Chilled" while slowed ([[progression]]) |
| Left, under the panel | Spellbook, Runes and Quests buttons. Runes opens a popover: "Runes X / 30", a bar, and "Next in the Spells Market: <rune> at level N" (the rune with the lowest level above the player's; on a tie, elements first), or "The rest are in the Spells Market now" when none waits above their level, or "Every rune learned". During the tutorial's forge step the Spellbook button glows and bobs ([[onboarding]]) |
| Top centre | The parchment tutorial banner. Where spells work and a wand is in hand: "Cast your spell!", then "Click to throw a <spell> and defeat the slimes!" (touch: "Hold the round button to throw a …"), until the first cast or the first forged spell. During the tutorial it shows the step instead: "Get your first wand!", "Learn your first rune!", "Forge a new spell!", "Learn to cast!" (on the training ground "Hit the training dummy!" with the hits so far, "N / 5"), then "Adventure awaits!" ([[onboarding]]). Otherwise it is out of sight. Below the top bar: the boss bar (within 80 studs of the [[crystal-guardian]]), with what the boss resists under it ("Resists Frost") and one notification panel with a queue: "NEW RUNE LEARNED" with the rune's icon, name and description and an Open Spellbook button, after the reveal of a rune bought; and "LEVEL UP" with the new level, what the levels passed put on the Spells Market's shelves ("New in the Spells Market: Lightning, Vortex, Echo.") with a "Spells Market" button that closes the panel, and at level 8 what it unlocked |
| Bottom centre | Hotbar: a gold-framed tray with a gem and the slots of the item in hand, three for a wand and four for a staff, with number badges; the tray is as wide as its slots. The selected slot has a bright gold frame; cooldowns darken the slot and count down. An empty slot shows "+". Without a wand there is no hotbar. Left of the tray, once two items are carried: the Swap button (a wand, "Swap", and an "R" badge on desktop) ([[equipment]]) |
| Top right | A circular minimap, turned with the camera, follows the player every frame and turns its arrow to show their heading; the chart is placed by its AnchorPoint so it slides by fractions of a pixel (since 2026-12-11; before then it moved five times a second in whole pixels and jumped). Its ribbon reads LOBBY or the active mission number. The coin balance sits below it. Tapping the purse explains where coins come from. On a run, a parchment objective panel below the purse shows "MISSION 1", the mission's name, its goal beside a gem, "Enemies defeated N / 14", and Leave, which takes two clicks ([[missions]]) |
| Bottom right | The two ability buttons, a matched pair since 2026-12-11 (`tools/vfx/ability_buttons.py`): Teleport, a violet face with a leaping arc from a dotted trail to a sparkle, and Shield, a blue face with a shield and star, both in the HUD's gold frame with purple gems; each fades while it cools down ([[combat-and-controls]]). Desktop: 118 px at scale 1, labelled, Teleport in the corner and Shield left of it, one button and a 14 px gap apart at the HUD's scale (22 px at scale 1.56). Touch: a Cast button (96) showing the equipped spell left of Roblox's jump button; in landscape Teleport (70) straight above the jump button and Shield above it to the left, placed every frame from the jump button's own rectangle (on an emulated iPhone XR: no overlaps, gaps 5 to 11 px, clear of the wallet); in portrait both side by side above Cast. Until 2026-12-11 the buttons' places were fixed pixel offsets while their size followed the HUD's scale, so Shield overlapped Teleport on large screens and both rode into the minimap on a phone |
| Top centre, while the shield is up | A rounded blue bar with a white outline: a shield, "SHIELD" and the seconds left, its lighter fill draining; below the banner when the banner shows, and below Mission 1's guide card when that shows |
| Top centre, during Mission 1's first-run guide | The guide's cards ([[onboarding]]); the banner steps out meanwhile |
| Toasts | Short messages ("Not enough mana", "Spells work only in the training ground", "Quests are coming soon", "Stand near the training dummy to test spells", "Buy your first wand at Wands & Staffs", "<item> in hand", "<spell> equipped in slot N", "Learn <rune> at the Spells Market · Level N", "Walk back to the Spell Merchant"). Above the hotbar; while the forge is open, at the bottom edge under its window. They have their own layer above the forge and the shops |

- The HUD scales with screen height: height ÷ 720, limited to 0.6–1.7, with a floor of 0.62 on touch screens.
- On short landscape screens the header scales to fit between the corners. On portrait screens the tutorial banner moves below the player panel and the tray moves up from the bottom controls.
- Areas are placed relative to Roblox's top bar (`GuiService:GetGuiInset`), so nothing hides under it.
- Quests is a placeholder: it only shows "Quests are coming soon".
- The loading screen, the mission's cinematic and the completion view are screens of their own, above the HUD; the HUD and its toasts are hidden during the cinematic ([[missions]]).
- Roblox's own health bar and backpack are turned off.

**Spell Forge window** (opened anywhere with B, the Spellbook button, an empty slot, the Open Spellbook of a rune's notification, or an owned rune's "Owned · open the forge" in the Spells Market)

| Part | What it shows |
|---|---|
| Title | "Spell Forge" on a gold-framed plaque with a crest; close X top right |
| Rune rows | Element, Behavior and Modifier, each a row of ten 34-pixel buttons with the runes' icons, in shop order. The chosen one has a gold frame and a glow, and one line under the row names it, or the button under the mouse. A rune not owned is dimmed by a shade and has a lock: hovering it says "<rune> · Spells Market · Level N" under the row, and clicking it gives the toast "Learn <rune> at the Spells Market · Level N"; it cannot be chosen |
| Ready spells | A fourth row with the [[ready-spells]] the player owns, packed from the left in shop order, each with its square spell icon; "Buy ready spells at the Spells Market" while there are none. Choosing one shows its recipe in the formula and its picture, badge, name, description and numbers in the preview, and the main button becomes "Equip" |
| Formula | The three chosen rune icons in octagonal frames joined by gold "+" signs |
| Preview | The spell's picture: a ready spell's own painting, the original painting of the exact combination for the 27 that have one, a painting of its element and behavior, or else `RuneArt`'s card in its element's colours ([[gui-art]]); the modifier's rune sits on it in a badge. Then the spell name between sparkles, its description, and a gold damage line: the runes' damage with a multi-hit spell's count, as the Spells Market writes it ("Damage 24 x 24 drops + burn", `SpellFactory.hits`), and "(×1.42 with Walnut Crook)" when the item in hand has a multiplier |
| Stats | Mana Cost and Cooldown boxes; the cooldown is the one the item in hand gives |
| Buttons | Create & Equip (gold; "Equip" for a ready spell) with the target slot on its badge; Test Spell (purple, with a play icon) |

- The window is centred at 956 × 534 at scale 1. Scale = the smaller of (screen height − 80) ÷ 604 and (screen width − 24) ÷ 976, at most 1.6. On a phone in landscape that is about 0.52.
- While it is open, the screen dims (black at 0.55 transparency), the world is blurred (`BlurEffect` size 10), and the HUD steps back to a compact "Lv. N" and XP bar in the top left.
- Create & Equip saves into the slot on its badge, in the item in hand, and selects it. Clicking the badge cycles through that item's slots, and keys 1–4 set it while the forge is open (4 only with a staff). A forged spell is sent with `SaveSpell`, a ready spell with the `Market` remote's `equip`; the server checks both the same way.
- Opened on a slot that holds a ready spell, the forge chooses that spell in its row.
- During the tutorial's forge step the forge starts from the newest rune, targets the first empty slot and Create & Equip glows ([[onboarding]]).
- Everything fits in the window at 956 × 534; the "Runes Unlocked" strip of the nine-rune forge is gone.
- The forge does not open without a wand: it says "Buy your first wand at Wands & Staffs".
- Test Spell casts the unsaved spell, or the chosen ready spell, at the [[training-dummy]] for free within 80 studs of it (`Config.TestRange`; it was 45, then 60, then 75 on 2026-12-07, and became 80 on 2026-12-08 when the training ground grew: [[training-dummy]]). The window and blur step away for 2.4 s so the cast can be watched. Away from the dummy the button is dimmed and explains why when clicked.
- "DEV: unlock all" (every rune and ready spell) appears only in Studio; the server refuses it elsewhere.

**Rules**

- The hotbar slots are the spell slots of the wand or staff in hand: three or four ([[equipment]]).
- Opening from a rune's notification preselects that rune. When several runes are bought in a row, only the newest one's notification waits its turn.
- The default save target is the first empty slot, so nothing is overwritten by accident.
- Pressing an empty slot opens the forge for that slot.
- A spell's hotbar icon is the small picture for its element and behavior (a dedicated square crop for each ready spell), or else `RuneArt`'s card, with the modifier's rune in a badge drawn above it.
- The cast hint and the training banner say "an" before a spell name that starts with a vowel ("an Ice Bolt").

**Decided, not built** (the owner, 2026-12-07, [[feedback-2026-12-07-lobby-decisions]])

- **Mission map**: stepping into the lobby portal opens a progression map. The lobby sits in the centre and the missions spiral outward from it in a circular web. Each mission is a square picture of its map with its number above it. A locked mission has a dark overlay on its picture and a lock icon in the centre. Picking an unlocked mission teleports the player there ([[level-structure]]). The mission pictures will be generated later.

**Wands & Staffs shop.** Use Browse shop at the Wand Merchant to open the full-screen view, titled "Wands & Staffs". Two tabs, Wands and Staffs, list five items each with a thumbnail, the name, and "In hand", "Carried", "Owned" or the price. Drag the central 3D model or use its turn buttons. A table compares the item in hand with the selected one: spell damage, damage taken, spell cooldown, max mana and spell slots, green where the selected one is better, red where it is worse, and "—" in the first column before the first wand. Under it a line says how many items are carried or that level 8 allows two. The button buys (which also puts the item in hand), equips, or says how many coins are missing. The purse shows the player's coins with the coin icon. The server decides every purchase; the window redraws from the state it sends ([[equipment]]). A bought item is presented by the [[item-reveal]], and the shop and the HUD step aside until it is put away. The thumbnails and the selected staff follow the diamond poses on the wall behind the merchant. The close button returns control to the player. In Studio the header has "DEV: reset progress" and "DEV: +1,000 coins".

**Spells Market shop.** Browse spells at the Spell Merchant opens a full-screen parchment book in a library, with four tabs: Spells, Elements, Behaviors and Modifiers. Its rows, numbers, button states and rules are on [[spells-market]].

## Decisions

- **2026-12-07 — Saved spells and hotbar slots are the same three things.** *Why:* simplest reading of "save up to three spells and equip them in the hotbar". *Instead of:* a separate spell library. Superseded on 2026-12-08 by "The hotbar is the item in hand" below.
- **2026-12-07 — Spellbook docked left, not centered.** *Why:* the player can watch a test cast and keep an eye on enemies. Superseded on 2026-12-07 by "The Spell Forge is a centred window" below.
- **2026-12-07 — Locked runes are shown with their unlock distance.** *Why:* the brief wants curiosity about future combinations. Superseded on 2026-12-08 by "Progress opens the shelves" on [[progression]]: a rune not owned says where it is sold and from which level.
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
- **2026-12-08 — The purse sits beside the HP and MP bars.** *Why:* the top right belongs to Roblox's own menu and player list. Claude's call. Superseded on 2026-12-09 by “Give the compass the top-right corner” below.
- **2026-12-08 — A bought item gets the item reveal, not a toast.** The "<item> is yours!" toast is gone. *Why:* the owner asked for an acquisition animation with the item in the middle of the screen ([[item-reveal]]).
- **2026-12-08 — The forge opens from the HUD, not the market.** The Spellbook button, B and an empty slot open it, anywhere; E at the Spells Market opens its shop. *Why:* the owner: "Yes forging menu should open from forge button" ([[feedback-2026-12-08-spells-market]]). *Instead of:* the forge prompt on the Spells Market's counter.
- **2026-12-08 — Ten runes a row, and a row for ready spells.** The forge keeps its window and gives each kind a row of ten small icon buttons, with the chosen rune named under the row; a fourth row holds the ready spells owned, which Equip puts into a slot. *Why:* 30 runes do not fit as large buttons, and the design asks for owned ready spells in the forge. The "Runes Unlocked" strip went: with 30 runes its tiles were 8 pixels wide, and the rows' locks show the same. *Instead of:* a bigger window, or a strip of 30.
- **2026-12-08 — A level-up names what is new in the Spells Market.** Its button says "Spells Market" and closes the panel; it has no Open Spellbook. The Runes popover names the next rune on the shelves and its level. *Why:* the design: a level that opens shelves says what is new and where it is. The button cannot open the shop from afar, because purchases need the merchant within 24 studs. *Instead of:* "Next: <rune> in N defeats".
- **2026-12-09 — "NEW RUNE LEARNED" follows a rune bought.** It shows once the purchase's reveal is put away, with Open Spellbook, which preselects the rune; of several runes bought in a row only the newest waits its turn. *Why:* the design keeps the forge's lesson at the new rune, and nothing is discovered any more, so "NEW RUNE DISCOVERED" became "LEARNED". Queued panels of 8 s each for a row of purchases were too long. *Instead of:* a notification after a defeat.
- **2026-12-09 — One helper draws the modifier badge.** `RuneArt.badge` puts the modifier's rune on the forge's preview and on the hotbar's icons, above any card. *Why:* the design asks for the badge on the preview, and the hotbar's fallback card had covered it. Claude's ruling during the build (ruling R23). *Instead of:* two copies of the badge's code.
- **2026-12-09 — A locked rune's toast names the rune.** "Learn Arcane at the Spells Market · Level 12". *Why:* the buttons are icons only, and on touch there is no hover to say which rune "it" is. Claude's ruling (ruling R25). *Instead of:* "Learn it at the Spells Market · Level N".
- **2026-12-09 — Toasts show above the shops too.** Their layer moved from display order 20 to 40, over both shops' full-screen view (35 and 36) and under the item reveal (60). *Why:* a purchase refused because the player walked away from the merchant now says so, and the toast must be seen over the open shop ([[spells-market]]). *Instead of:* a message inside each shop's own view.
- **2026-12-09 — Put the Studio admin toggle at top right.** *Why:* the owner wants direct access while testing anywhere in the game. *Instead of:* walking to a merchant for each change. Superseded on 2026-12-09 by “Give the compass the top-right corner” below.

- **2026-12-09 — Give the compass the top-right corner.** The player keeps their vitals at top left and sees the local ground plan, heading and coins together at top right. Admin moves to bottom left in Studio. The two painted trays follow the item in hand. *Why:* the owner supplied separate wand and staff art and reserved the upper-right corner for navigation. *Instead of:* a purse beside the vitals and a top-right admin toggle.
- **2026-12-11 — The minimap moves every frame.** *Why:* the owner found it "lagging, not smooth": it was updated five times a second and rounded to whole pixels. Placing the chart by its AnchorPoint, a fraction, lets it slide smoothly. *Instead of:* a faster timer, which would still jump in whole pixels.
- **2026-12-11 — Ability buttons placed from the HUD's scale and, on touch, round the jump button.** *Why:* the owner saw the Shield and Teleport buttons overlap; fixed offsets with scaled sizes overlapped on large screens and reached the minimap on a phone. Placing from the jump button follows wherever Roblox puts it. *Instead of:* fixed offsets.
- **2026-12-11 — Teleport gets its own picture.** A violet button with a leaping arc, drawn as a pair with the Shield's. *Why:* the owner asked for proper icons; the Teleport button still showed the dash's running figure. *Instead of:* the HUD atlas's dash sprite.

## Open questions

- Quests has no content yet, and levels unlock nothing ([[open-questions]]).
- Mission map: whether locked missions show their picture under the overlay or a blank, how far ahead the spiral shows, and how it fits a phone screen.
- The HUD does not name the item in hand: a toast names it on a swap, and the hand shows it. The forge does not say which item it writes into either.
- The shop's five comparison rows, the purse and the Swap button have not been seen on a phone.
- On a phone the forge window is scaled to about 0.49 to 0.52, so its 34-pixel rune tiles are about 17 points square, against about 53 × 33 for the old buttons. A known phone regression, deferred to checkpoint 3; the owner decides the touch layout ([[open-questions]], ruling R32). Not tried on a real device or with touch.
- The forge row now shows the ten square spell icons. Their readability on a physical phone remains unverified. Their names show on hover and when chosen.
- The Spellbook button's glow in the forge step reads soft on bright backgrounds; the bob makes it read in motion. A round glow or a brighter tint would be louder.
- The level-up's "Spells Market" button only closes the panel. Should it lead the way there, as the tutorial's arrows do?
- A staff's fourth slot has not been tried with the new forge.

## Related

[[gui-art]] · [[gui-concepts-2026-12-07]] · [[combat-and-controls]] · [[progression]] · [[equipment]] · [[onboarding]] · [[spell-system]] · [[art-style]]
