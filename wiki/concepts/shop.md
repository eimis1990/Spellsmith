---
type: concept
tags: [progression, ui, balance, map]
aliases: [Shop, Robux shop, Game passes, Passes, VIP, 2x Coins, 2x XP, Arcane Holster, Sky Walker, Potions, Boosts, Coin Potion, XP Potion, Mega Potion, Bundles, Starter Pack, Hero Bundle, Legend Bundle, Shop displays, Monetization]
updated: 2026-12-15
reviewed: true
---
# Shop

Since 2026-12-14 everything sold for Robux is in one Shop window with four tabs: **Featured** (three bundles), **Passes** (five game passes), **Potions** (three timed doubles) and **Coins** (the [[coin-store|Coin Shop]]'s five packs). Each tab shows what it sells as tiles or banners on the left and the chosen one in a pane on the right, with the one buy button. It opens from the HUD's Shop button, from the Wizard Stats window, and from eleven floating displays in the entrance plaza of the [[lobby]]'s Cape Hall, where each item's picture hovers over a plinth. Since 2026-12-14, at the owner's word, all of them are on Roblox: the passes as game passes, the potions and bundles as developer products of the experience, each on sale at a fixed price ([[feedback-2026-12-14-capes-progression-monetization]]).

## Current design

Code: `Config.Passes`, `Config.Boosts`, `Config.Bundles`; `Shop.luau`, `ShopDisplays.luau`, `WindowKit.luau`, `ShopArt.luau` (client); `StoreService.luau` and `ProgressionService.grantProduct` (server); the plinths are the box kit's `shop_plinth`, placed by `CapeHall.luau` (`DISPLAYS`).

**Game passes** (bought once, Roblox keeps them; nothing about a pass is saved)

| Pass | Robux | Perks | Applied in |
|---|---:|---|---|
| VIP ("MOST POPULAR") | 349 | +25% coins and XP from everything; a gold crown and a gold name on the name plate; daily login coins doubled | `Stats.luau`, `RewardsService`, `NamePlates.luau` |
| 2x Coins | 249 | coins earned in play doubled; stacks with a coin potion (×4) and VIP | `Stats.luau` |
| 2x XP | 199 | XP doubled | `Stats.luau` |
| Arcane Holster | 129 | one more wand or staff carried: 2 below level 8, 3 from level 8 or once reborn ([[equipment]]) | `Config.carryLimit` |
| Sky Walker ("NEW") | 99 | levitation 3 s longer and its cooldown 2 s shorter (never under 2.5 s) | `Config.levitation`, `Levitation.luau` |

**Potions** (developer products, bought as often as wanted; [[player-stats]])

| Potion | Robux | Gives |
|---|---:|---|
| Coin Potion | 39 | 2x coins for 30 minutes of play |
| XP Potion | 29 | 2x XP for 30 minutes |
| Mega Potion ("BEST VALUE") | 149 | 2x coins and 2x XP for 2 hours |

A potion's time counts down only while its owner is in the game (saved with their progress), and a second one adds its minutes. The HUD shows a pill for each running potion with its time left; in the Shop its banner's price gives way to the time left and the pane says "RUNNING · 29:41 left". Daily rewards, playtime gifts and codes give potion minutes too ([[daily-rewards]]).

**Bundles** (developer products, once per wizard; "Worth" is what the parts would cost alone, shown on the card)

| Bundle | Robux | Coins | Cape (given at once, whatever the level) | Both potions | Worth |
|---|---:|---:|---|---|---:|
| Starter Pack ("80% OFF") | 99 | 3,000 | Frostweave Cape (III) | 30 min | 320 |
| Hero Bundle | 399 | 10,000 | Stormcaller Cloak (VI) | 1 h | 900 |
| Legend Bundle ("BEST VALUE") | 999 | 30,000 | Void Shroud (IX) | 3 h | 2,400 |

A bundle bought before shows "OWNED" and is not offered again; one bought anyway (a second Roblox purchase) pays its coins only. A bundle's cape joins the player's capes and is put on at its stand in the hall like any other ([[wizard-capes]]).

**On Roblox** (made on 2026-12-14 at the owner's word by `tools/store_products.py`, through Studio's Open Cloud tool, in universe 10782116400): each on sale at the price above, Roblox's managed pricing off, no trials, named as in the game, with a one-line description of what it gives.

| Item | Kind | Id | Robux |
|---|---|---|---:|
| VIP | game pass | 2121823281 | 349 |
| 2x Coins | game pass | 2120491493 | 249 |
| 2x XP | game pass | 2122273466 | 199 |
| Arcane Holster | game pass | 2121871462 | 129 |
| Sky Walker | game pass | 2121163136 | 99 |
| Coin Potion | developer product | 3745730924 | 39 |
| XP Potion | developer product | 3745731132 | 29 |
| Mega Potion | developer product | 3745731343 | 149 |
| Starter Pack | developer product | 3745731508 | 99 |
| Hero Bundle | developer product | 3745731700 | 399 |
| Legend Bundle | developer product | 3745731888 | 999 |

The ids are in `Config.Passes`, `Config.Boosts` and `Config.Bundles`. Roblox trims a pass's icon to a circle, so each pass's icon is its picture on a round badge, a violet disc with a gold rim like the HUD's round buttons (`tools/ui_art/pass_icons.py`, [[gui-art]]); the products' icons are their pictures as they are, as the coin packs' are. A price is set on Roblox, not by the game: to change one, change it on Roblox (Creator Dashboard, or Open Cloud's `PATCH`) and the item's `robux` in `Config`, which is only what the cards show. Roblox cannot delete a developer product; one no longer wanted is taken off sale. `store_products.py` makes only items whose id is 0 and first looks each up on Roblox by name, so a second run never makes one twice. Roblox counts a pass's creator as its owner: `UserOwnsGamePassAsync` says yes for all five on the owner's account, so the owner sees them OWNED, has their perks (VIP's crown and gold name too) and cannot test-buy them; trying a pass purchase needs another account.

**The window** (`Shop.luau`, through `WindowKit`: the Coin Shop's panel and the windows' tabs, tiles and plates, [[gui-art]]; 1500 × 800 at scale 1, since the evening of 2026-12-14): the "Shop" lettering; the four tabs, and at their right end a purse with the player's coins (a press shows the Coins tab; bought coins fly into it); on the left what the tab sells; on the right one pane for the chosen one.

| Part | What it shows |
|---|---|
| A tab of more than three (Passes, Coins) | Square tiles, 262 at scale 1, three across and centred, the second row centred under the first: the picture in a soft glow, the name, and a chip with the Robux price ("OWNED", dimmed, once bought; "..." while Roblox's prompt is open). A tagged item wears its ribbon across the top ("MOST POPULAR", "NEW", "BEST VALUE") |
| A tab of three or fewer (Featured, Potions) | A banner each, 830 × 176, one above the other, filling the side: the picture at the left, the name and one line of what is inside ("3,000 coins, a cape and 30 minutes of 2x"; "2x coins for 30 minutes"), the price chip at the right (a running potion's time left in its place), a tag's ribbon over the chip |
| The chosen one | Its tile or banner glows (the glowing twin of its plate). A tab chooses its first item not yet owned the first time it shows; a click on a tile or banner chooses it |
| The pane (546 × 576) | The chosen item's picture, large, over slowly turning rays; its name; a small heading ("GAME PASS · YOURS FOR GOOD", "POTION · BUY AS MANY AS YOU LIKE", "BUNDLE · ONCE PER WIZARD", "COIN PACK · IN YOUR PURSE AT ONCE"); up to four lines of what it gives, each after a small gem, the first in gold (a pass's perks; a potion's double, its time, that the time runs only in play, that it stacks with passes; a bundle's coins, its cape, its potion time, what the parts are worth apart; a coin pack's coins, its bonus over the Coin Pouch, and "Enough for <the dearest wand or staff it reaches> + N more"); a state line ("Yours for good", "Claimed", "RUNNING · 29:41 left"); and the buy button with the Robux price ("OWNED", dimmed; "..." while Roblox's prompt is open) |

Footer: "Purchases are saved with your progress. Everything here can also be earned in play, only slower." It opens on Featured, or on the tab a display names. Until the evening of 2026-12-14 each tab was a row of tall cards (250 × 560) carrying the picture, name, lines, state and price button, which left most of each card empty under small text, and the Coins tab opened the Coin Shop's own window over this one.

**Buying**: the pane's button asks Roblox (`PromptGamePassPurchase`, `PromptProductPurchase`; a coin pack through `CoinStore.buy`, [[coin-store]]). A pass is heard through `PromptGamePassPurchaseFinished` and, on every join, asked of Roblox (`UserOwnsGamePassAsync`); its perks follow at once. A product is paid by the experience's one `ProcessReceipt` (StoreService) through `Progression.grantProduct`, which writes the save with the purchase and its purchase id first and pays only then, so a purchase Roblox sends twice pays once ([[coin-store]]). Then the server's "purchased" event shows the item reveal ("GAME PASS", "POTION", "BUNDLE UNLOCKED" with the picture). With real ids (every item since 2026-12-14) a Studio playtest shows Roblox's own test prompt ("This is a test purchase. Your account will not be charged."), and the whole path above runs. An item whose id is 0 (one added later, before it is made on Roblox): in Studio the `Meta` remote's "devBuy" (refused outside Studio) pays it through the same grant as a test purchase (a pass for that playtest only); on a live server a press says "Coming soon!".

**The floating displays** (`ShopDisplays.luau`): eleven plinths in the shop's annex south-east of the lobby's plaza (since 2026-12-15, `ShopAnnex`, x 64 to 160, z 160 to 192, open to the plaza; in the Cape Hall's entrance plaza before), facing the plaza: the five passes in the front row (z 170, x 80 to 144), the three bundles and three potions in the back row (z 182, x 72 to 152), between them, so every picture shows. Over each, the client floats the item's picture (bobbing, in a soft glow) under its name and price, with "OWNED" once bought, and sparkles rising (gold for an item with a ribbon, lilac for the rest); E within 9 studs opens the Shop on its tab.

**Other ways in**: the HUD's Shop button (which gives a small beat every 7 s), "Boost in the Shop" in the Wizard Stats window, and, a minute and a quarter (75 s) after loading, a news card for a player without the Starter Pack ("STARTER PACK · 80% OFF"), since 2026-12-15 only once the tutorial is done and the player is out of the endless tower (until then for a player past the old tutorial's first steps).

**The pictures** (`ShopArt.luau`): the five passes, three potions and three bundles, the HUD's round buttons, the Power icon, the rebirth sigil and the window letterings, made with fal.ai's Nano Banana 3 from the existing UI art as reference (`tools/ui_art/gen_ui.py`, set "shop"), and since the evening of 2026-12-14 the windows' tabs, tiles and plates and four more round buttons (set "meta"); uploaded with `tools/ui_art/upload_shop_art.py` ([[gui-art]]).

**Checked in Studio playtests on 2026-12-14** (a throwaway save key): VIP took coins to ×1.50, the Starter Pack paid 3,000 coins, the Frostweave Cape and 30 minutes of both potions (coins ×3.00 with VIP), the Mega Potion added 2 hours to both clocks, the Holster gave a third carried item; the reveal showed each. The window's three tabs, the floating displays and E at the VIP plinth (opened the Shop on Passes) seen. Then, with the passes and products made (the same day, a throwaway save key deleted afterwards, with this account's two leaderboard entries): Roblox read all eleven back (names, prices, on sale, managed pricing off, no trials) and `GetProductInfo` named each new id; on joining, `UserOwnsGamePassAsync` said yes for all five passes on the owner's account and the Passes tab showed them OWNED; Studio test purchases through Roblox's own prompt of the Starter Pack (`ProcessReceipt` paid it, "bundle Starter paid": the purse from 250 to 3,250, the Frostweave Cape, 30 minutes of both potions, Roblox's purchase id saved, the card "Claimed" and OWNED) and the Coin Potion (30 more minutes on the coin clock, its purchase id saved). Not checked: a purchase with real Robux on a live server (the place must be published first), a pass bought through Roblox's prompt (this account owns them all; it needs another account), the other four products through the prompt (the same path as the two bought), the phone layout by touch.

**Checked in Studio playtests on the evening of 2026-12-14**, on the owner's save with nothing bought or claimed: the four tabs on a desktop screen (2554 × 1124) and on an emulated iPhone 16 Pro in landscape, the tiles' gems centred and the glow whole after the tiles stopped being nine-sliced; the Passes tab's five OWNED; choosing a tile filled the pane; the pane's button on the Coin Potion raised Roblox's test prompt naming "Coin Potion", the pane and the banner showed "..." meanwhile, and closing the prompt put the price back with the purse unchanged; no errors in the client's log. Not checked: a purchase through the new button to its end (the prompt, the path behind it and the reveal are as they were), bought coins flying into the window's purse, a running potion's time on its banner, the window in portrait or on a real phone.

## Decisions

- **2026-12-14 — Five passes, three potions, three bundles.** VIP, 2x Coins, 2x XP, a third carried item and longer levitation; timed doubles; bundles of coins, a cape and potions, the cheapest a Starter Pack. *Why:* the owner asked for passes, bundles "and maybe more"; these are what successful Roblox RPGs and simulators sell (permanent multipliers, quality-of-life passes, consumable boosts, a cheap first purchase), each tied to what the game already has. Nothing sells damage or a cape that cannot be earned. *Instead of:* a paid random spin (Roblox requires the odds shown and it is a heavier rule to get right; left as an open question), or passes that sell power directly.
- **2026-12-14 — One Shop window with tabs, and floating displays in the lobby.** *Why:* one place to look, and the owner asked for everything "easily visible in a lobby with nice floating presentation". *Instead of:* a window per kind, or a separate shop building.
- **2026-12-14 — Potions count down only while playing.** *Why:* a bought potion should not run out while its owner is away. *Instead of:* real time.
- **2026-12-14 — Products not made on Roblox until the owner agrees.** Ids stay 0 and live servers say "Coming soon!". *Why:* developer products cannot be deleted once made, and prices are the owner's call. *Instead of:* creating them during the build. Superseded on 2026-12-14 by "The passes and products are made" below.
- **2026-12-14 — The passes and products are made.** The five game passes and six developer products on Roblox at the prices in the tables, on sale at fixed prices (managed pricing off, no trials), named as in the game, each with a one-line description, by `tools/store_products.py` through Studio's Open Cloud tool; the passes' icons are round badges of their pictures. *Why:* the owner said "Yes, create them" when asked. The script takes the names and prices from `Config` and looks each item up by name before making it, so a run cut short can never make a second product that Roblox could not delete; Roblox trims a pass icon to a circle, which would cut the square pictures' corners. *Instead of:* the Creator Dashboard by hand, Roblox's managed pricing (which would move prices away from what the cards show), or the square pictures as pass icons.

- **2026-12-14 — Tiles and one pane, not cards.** Each tab shows its items as square tiles (banners where there are three or fewer) and the chosen one in a pane with the only buy button; the coin packs are tiles in the Coins tab. *Why:* the owner, with a screenshot of the Passes tab: the Shop's "buttons and UI doesn't match our theme", the spacing of what is sold "is bad as you can see vertically … maybe grid of square nice buttons" ([[feedback-2026-12-14-ui-consistency]]). A card 560 tall held 170 of picture, three lines at 17 px and a button, with a third of it empty; on a tile the picture is the item and the words sit in the pane at 23 px, where a phone can read them. One pane also means one buy button to find. Three items are banners because three squares in a row would leave half the side empty. The coin packs came in because a tab that only opened another window over this one was a detour. Claude's layout. *Instead of:* shorter cards, a grid of tiles with everything on each (the text would stay small), or one long scrolling page of every kind.
- **2026-12-15 — The displays in an annex of their own, open to the plaza.** *Why:* the owner's drawing ("Other offers to buy", an annex to the south-east: [[feedback-2026-12-15-new-lobby-layout]]). *Instead of:* the Cape Hall's entrance plaza.

## Open questions

- Should the owner's account keep the passes' perks? Roblox counts a pass's creator as its owner, so the owner plays with all five (VIP's crown and gold name, both doubles, the Holster, Sky Walker) and levels faster than a player who has bought nothing ([[open-questions]]).

## Related

[[coin-store]] · [[player-stats]] · [[rebirths]] · [[daily-rewards]] · [[wizard-capes]] · [[lobby]] · [[hud-and-spellbook]] · [[gui-art]] · [[equipment]]
