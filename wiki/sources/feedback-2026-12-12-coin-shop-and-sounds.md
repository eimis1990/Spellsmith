---
type: source
tags: [ui, progression, balance, effects]
aliases: [Coin shop request, Button click request, Swap sound request]
updated: 2026-12-12
reviewed: true
---
# Feedback 2026-12-12: a click on every button, a louder swap, a coin shop

The owner heard the click only on the Spellbook's tabs and wanted it on every button, found the sound of swapping a wand for a staff too quiet, and asked for the next big piece: buying coins with Robux, at least four packs, with generated art in the game's theme and prices that tempt. Saved unchanged in `raw/2026-12-12-feedback-coin-shop-and-button-sounds.md`.

## Current design

| The owner asked | Built | Page |
|---|---|---|
| Every button has the click the Spellbook's tabs have | One watcher on the player's screens clicks every button when pressed (`ButtonSounds.luau`), so buttons made later click too; the game's own buttons (cast, teleport, shield, swap, the reveal's skip, the turntable's drag) stay silent. A press is heard once even where the button's code clicks as well | [[audio]] |
| The wand-to-staff switch is too quiet | The swap sound plays at 1.0 instead of the 0.45 every interface sound had (about 7 dB louder) | [[audio]] |
| Buy at least four packs of coins for Robux | The Coin Shop: five packs, 49 to 799 Robux, opened from the "+" on every purse and from a shop's "Need N more coins"; the server pays a pack once Roblox confirms it and the save has it | [[coin-store]] |
| Generate the assets; nice, in our theme | Eleven pieces made with Nano Banana 3 (`tools/ui_art/gen_ui.py coins`): five pack pictures (a pouch, a sack, a chest, a dragon's hoard, an archmage's vault), the card and its glowing twin, a crimson ribbon, a green price button, the "Coin Shop" lettering and the window | [[gui-art]], [[coin-store]] |
| Prices that are logical and tempting | Roblox's usual price steps, a bonus that grows with the pack (none, +10%, +25%, +40%, +60%), the coins pegged to what the shop sells, MOST POPULAR and BEST VALUE ribbons, and on each card what its coins would buy for this player | [[coin-store]] |

The five developer products waited for the owner: Roblox cannot delete a developer product, so Claude asked first. The owner answered "Yes, create them" and switched on the Open Cloud permission for developer products and an upload folder for the icons; Claude made them the same day and put their ids in `Config.CoinPacks`, then bought the Treasure Chest in a Studio test purchase through Roblox's own prompt ([[coin-store]]).

## Decisions

- **2026-12-12 — Five packs, 49 to 799 Robux, with a growing bonus.** Claude's call, on the owner's "at least 4". Details on [[coin-store]].
- **2026-12-12 — Every button clicks, from one place.** Claude's call. Details on [[audio]].
- **2026-12-12 — Make the five developer products.** The owner's answer to Claude's question. Details on [[coin-store]].

## Related

[[coin-store]] · [[audio]] · [[gui-art]] · [[progression]] · [[hud-and-spellbook]] · [[item-reveal]]
