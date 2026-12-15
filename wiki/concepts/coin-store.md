---
type: concept
tags: [progression, ui, balance]
aliases: [Coin Shop, Coin store, Robux, Coin packs, Developer products, In-game purchases, ProcessReceipt]
updated: 2026-12-14
reviewed: true
---
# Coin Shop

The Coin Shop sells coins for Robux (since 2026-12-12). Since 2026-12-14 it is also the Coins tab of the [[shop]], which sells passes, potions and bundles beside it through the same purchase path. Five packs, from a 49-Robux pouch to a 799-Robux vault, each a developer product of the experience, sit side by side in a window over the game. A bigger pack pays a bigger bonus, two carry a ribbon, and each card says what its coins would buy at Wands & Staffs. The shop opens from the "+" on every purse and from a shop's "Need N more coins". The server pays a pack only once Roblox has confirmed the purchase and the coins are saved, so a purchase is paid exactly once; the pack then turns over in the [[item-reveal]] and its coins fly into the purse.

## Current design

**The packs** (`Config.CoinPacks`; pictures generated with Nano Banana 3, [[gui-art]])

| Pack | Robux | Coins | Bonus on its card | Coins per Robux | Its coins match | Ribbon | Picture |
|---|---:|---:|---|---:|---|---|---|
| Coin Pouch | 49 | 1,000 | STARTER | 20.4 | Twin Satellites (800), or about four runs of Mission 1 | | a purple velvet pouch, coins spilling out |
| Coin Sack | 99 | 2,200 | +10% BONUS | 22.2 | Walnut Crook, the first staff (2,000) | | a leather sack overflowing |
| Treasure Chest | 199 | 5,000 | +25% BONUS | 25.1 | Sunwheel (4,500) | MOST POPULAR | an open chest piled high |
| Dragon's Hoard | 399 | 11,200 | +40% BONUS | 28.1 | Astral Compass, the dearest staff (9,000), and change | | a mountain of coins, gems and a crown, a green dragon's tail |
| Archmage's Vault | 799 | 25,600 | +60% BONUS | 32.0 | All five staffs (25,000) | BEST VALUE | a violet chest with an orb, stacks of coins, light rays |

The bonus is over a base of 20 coins a Robux rounded to the price (1,000, 2,000, 4,000, 8,000 and 16,000), so the Vault gives about 1.57 times the Pouch's coins per Robux. For scale: a run of Mission 1 pays 350 coins the first time and 250 after ([[progression]]); everything the shops sell costs about 80,000 coins (the runes 17,100, the ready spells 35,100, the wands and staffs 27,850).

**The window** (`CoinStore.luau`). A dim over the game (a click on it closes the shop), and a window of starry violet velvet in a gold frame with filigree corners, the "Coin Shop" lettering over its top edge, a line under it ("Fill your purse and claim the wands, staffs and spells you want now."), the player's purse at the top right and a close button. The five cards stand in a row: the pack's picture (still; it grows and tilts when hovered; until the evening of 2026-12-12 it bobbed), its name in the gold serif, the coins beside a coin, the bonus in a green pill (the Pouch's says STARTER in violet), "ENOUGH FOR" and what the pack's coins and the purse together would buy, and a green gem button with Roblox's Robux sign and the price. The two tagged cards glow, pulse and wear a crimson ribbon. "Enough for" names the dearest wand or staff not owned that the coins reach, then counts how many more the rest reaches ("Astral Compass  + 4 more"); with every wand and staff owned it says "More runes and ready spells". A footer says the coins land at once and are saved. The window is 1500 × 760 at scale 1 and fits the screen; on a screen that would show it smaller than 0.62 (a phone) it turns compact: no line or footer, a smaller title, and the cards as big as the height allows in a row that scrolls sideways (on an emulated iPhone 6 Plus, 735 × 413, four cards show and the fifth peeks in). Gamepad: B closes it.

**Where it opens**

- The purse under the minimap: the whole purse with its "+" (until 2026-12-12 a tap said where coins come from) ([[hud-and-spellbook]]).
- The "+" on the purse of Wands & Staffs, the Spells Market and the Spellbook (until 2026-12-12 the book shops' "+" showed a line about earning coins, and the Spellbook's did nothing). The shop opens over the book.
- A shop's button when the purse is short: "NEED 2,250 MORE COINS" at Wands & Staffs ([[equipment]]) and in the Spells Market ([[spells-market]]) still looks shut, with its lock, but a press opens the Coin Shop; so does the cape viewer's "NEED 4,000 MORE" ([[wizard-capes]]).
- The [[shop]]'s Coins tab (since 2026-12-14): since that evening it shows the five packs as its own tiles, with the chosen pack's coins, bonus and "Enough for" line in the Shop's pane, and buys through `CoinStore.buy`, the same prompt, payment and reveal; the bought coins fly into the Shop's purse while its window is open. Until then the tab opened this window over the Shop.

**Buying**

1. A press on a card or its button asks Roblox for the purchase (`MarketplaceService:PromptProductPurchase`) and shows "..." on the button until Roblox's own prompt closes. A purchase that went through says "Thank you! Your coins are on their way."
2. Roblox calls `MarketplaceService.ProcessReceipt` on the buyer's server (`StoreService.luau`, set first thing in `Main`). It finds the product by its id, among the coin packs, the potions and the bundles (since 2026-12-14), and calls `ProgressionService.grantProduct` (`grantPack` until 2026-12-14, kept as a wrapper for a pack).
3. `grantProduct` waits up to 10 s for a player whose progress is still loading, takes one purchase per player at a time, and pays nothing twice: a purchase id already in the save answers yes at once. Otherwise it writes the player's save with what the product gives (the pack's coins; a potion's minutes; a bundle's coins, cape, minutes and its name among the bundles bought) and the purchase id added, and only when that write succeeds adds it to the live progress (a spend made while it was writing is kept) and says yes; Roblox then hears `PurchaseGranted`. On a failed write, a live server whose progress did not load, a player who left, or an unknown product it says no (`NotProcessedYet`), and Roblox asks again, on this server or on the player's next join.
4. The server sends the player `State` and the `Fx` event `purchased` (`{ pack, coins }`) and prints the payment to its log. The client shows the [[item-reveal]]: the pack's name, "+5,000 Coins", the picture over the sunburst, "Thank you for supporting Spellsmith!", with the reveal's sound. As it is put away 24 coins fly from the middle of the screen into the Coin Shop's purse (the HUD's when the shop is shut), each with a clink, and the purse counts up. The HUD's purse holds the bought coins back until then (`HUD.holdCoins`).

**Saved**: `receipts`, the newest 50 purchase ids paid (`Config.ReceiptsKept`), in the player's save ([[progression]]). DEV reset and `devRestore` keep it. An old save without it reads as one that has bought nothing.

**The developer products** (made on 2026-12-12 at the owner's word, through Studio's Open Cloud tool, `POST /developer-products/v2/universes/10782116400/developer-products`; on sale at a fixed price, Roblox's managed pricing off, the pack's picture as the icon, a description naming its coins and bonus):

| Pack | Product id | Price |
|---|---|---:|
| Coin Pouch | 3744257099 | 49 |
| Coin Sack | 3744257377 | 99 |
| Treasure Chest | 3744257548 | 199 |
| Dragon's Hoard | 3744257722 | 399 |
| Archmage's Vault | 3744257895 | 799 |

A product's price is set on Roblox, not by the game: to change one, change the product (Creator Dashboard, or Open Cloud's `PATCH` of the product) and its `robux` in `Config.CoinPacks`, which is only what the card shows. Roblox cannot delete a developer product; one no longer wanted is taken off sale. A pack whose `productId` is 0 (a pack added later, before its product is made) still shows: a Studio playtest pays it as Roblox's free test purchase would (the `Gear` remote's `devPack` with the pack's id and, for the checks, an optional purchase id; the server refuses it outside Studio), and a live server answers "Coming soon!". With real ids Studio shows Roblox's own test prompt ("This is a test purchase. Your account will not be charged."), and the whole path above runs.

**Code**: `Config.CoinPacks`, `Config.ReceiptsKept`, `Config.coinPack` (by pack id or product id); `StoreService.luau` (ProcessReceipt, `studioTest`); `ProgressionService.grantProduct` (with `grantPack` for a pack) and the `receipts` field; `CoinStore.luau` (the window, its art ids in `ART`, the purchase prompt, the celebration); `Rewards.fly`; `ItemReveal` (`picture`, `after`); `HUD.holdCoins`.

**Checked in Studio playtests on 2026-12-12** (desktop, one client; the place's copy of `ProgressionService` saved to a test key, `test_coinshop_u_<id>`, deleted afterwards; the owner's save untouched): the shop opened from the HUD's purse, the Spellbook's "+", Wands & Staffs' "NEED 2,250 MORE COINS" and the Spells Market's "NEED 1,500 MORE COINS"; a test purchase of the Treasure Chest (the reveal, the coins flying into the shop's purse, the purse counting from 250 to 5,250), written to the test save with its purchase id; the same purchase id sent twice paid once, and again after a rejoin it paid nothing; unknown packs paid nothing; the compact window on an emulated iPhone 6 Plus; no errors from the shop in either log. Then, with the products made, a real Studio test purchase of the Treasure Chest through Roblox's own prompt: `ProcessReceipt` paid it, the server logged "coin pack Chest (5000 coins) paid", the test save held 5,250 coins and Roblox's purchase id, the client heard `purchased` and then Roblox's `PromptProductPurchaseFinished` (bought), and Roblox showed "Purchase completed". Not checked: a purchase with real Robux on a live server, a failed DataStore write, two purchases at once, the prompt on a phone.

## Decisions

- **2026-12-12 — Five packs, 49 to 799 Robux, with a bonus that grows.** Pouch 1,000, Sack 2,200 (+10%), Chest 5,000 (+25%), Hoard 11,200 (+40%), Vault 25,600 (+60%). *Why:* the owner asked for at least four packs, "logical" and "very tempting" ([[feedback-2026-12-12-coin-shop-and-sounds]]). Roblox's usual price steps read as familiar; a bonus that grows makes each step up the better deal; each pack's coins land on something the shop sells (the first staff, the dearest staff, all five staffs), so a pack reads as a goal reached rather than a number; the Pouch at 49 is a small first step. Claude's call. *Instead of:* four packs, or one rate for all sizes.
- **2026-12-12 — MOST POPULAR on the Chest, BEST VALUE on the Vault.** *Why:* a highlighted middle pack is where most buyers settle, and the biggest pack's rate is the anchor that makes the others look fair. *Instead of:* no tags.
- **2026-12-12 — Each card says what its coins would buy for this player.** *Why:* "a Sunwheel and 3 more" tempts more than "5,000 coins", and it follows what the player still lacks. *Instead of:* a fixed line per pack.
- **2026-12-12 — A pack is paid only once its coins and purchase id are saved.** *Why:* Roblox repeats `ProcessReceipt` until it hears yes; paying before saving could lose a paid pack in a crash, and saying yes without the id saved could pay it twice on another server. *Instead of:* paying at once and saving at the next autosave, or a second DataStore just for purchases.
- **2026-12-12 — The shop works before the products exist.** Product id 0 shows the pack, Studio pays it as a test purchase, a live server says "Coming soon!". *Why:* Roblox cannot delete a developer product, so making five of them is the owner's call; the shop could be built and tried meanwhile. *Instead of:* making the products without asking.
- **2026-12-12 — Short of coins, a shop's button opens the Coin Shop.** *Why:* that is the moment a player wants coins. The button still looks shut, so it does not read as a purchase. *Instead of:* a button that does nothing.
- **2026-12-12 — The five developer products are made.** On sale at fixed prices (managed pricing off), named as the packs, the pack pictures as icons, through Studio's Open Cloud tool. *Why:* the owner said yes when asked ("Yes, create them"), and switched on Money & monetization → `developer-product:write` and an upload folder for the icons. *Instead of:* the Creator Dashboard by hand, or Roblox's managed pricing, which would move the prices the cards show.
- **2026-12-12 — The pack pictures stand still.** The bob of 4 px is gone; the hover's grow and tilt stay. *Why:* the owner found the floating "a bit laggy" and asked for them static. *Instead of:* a smoother bob.
- **2026-12-14 — One grant for every developer product.** `grantPack` became `grantProduct`, which pays a coin pack, a potion or a bundle by the same save-first rule; the Coin Shop became the Shop's Coins tab. *Why:* the potions and bundles of the [[shop]] are developer products too, and Roblox allows one `ProcessReceipt`. *Instead of:* a second purchase path for them.

- **2026-12-14 — The packs show in the Shop's Coins tab.** As tiles beside the Shop's pane, bought through `CoinStore.buy`; this window stays for the purses' "+" and the shops' "Need N more coins". *Why:* the tab only opened this window over the Shop, a detour ([[shop]], [[feedback-2026-12-14-ui-consistency]]). *Instead of:* two windows stacked.

## Open questions

- The prices are untried with players. A first-purchase bonus (double coins on a player's first pack), a limited-time offer and analytics of what sells were not built.
- Not yet tried: a purchase with real Robux on a live server (the live game needs publishing first), a failed save during a purchase, a phone's purchase prompt.

## Related

[[progression]] · [[equipment]] · [[spells-market]] · [[hud-and-spellbook]] · [[item-reveal]] · [[gui-art]] · [[audio]] · [[architecture]] · [[feedback-2026-12-12-coin-shop-and-sounds]] · [[open-questions]]
