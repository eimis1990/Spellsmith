---
type: concept
tags: [ui, effects, progression]
aliases: [Item reveal, Item acquired, Item acquisition animation, Acquired screen, ItemReveal]
updated: 2026-12-14
reviewed: true
---
# Item reveal

The moment a player gets something. The screen dims, the item pops up in the middle and turns over a sunburst that spins behind it, with what happened and the item's name above; then it is put away, shrinking down into the hotbar. One sound plays as it appears and another as it is put away. Today it shows for every wand or staff bought and for every rune or ready spell bought in the [[spells-market]]; it is built so that things collected in missions can use it later.

## Current design

Code: `ItemReveal.luau` (the screen), `Preview.new(host, model, "bare")` in `WandPreview.luau` (the turning item), the `bought` event in `init.client.luau` (what shows it), `rays` in `tools/ui_art/add_icons.py` (the sunburst), `SFX2` and `SFX3` in `tools/audio/make_audio.py` (the sounds).

| Moment | What happens | Timing |
|---|---|---|
| In | The game's other screens (the HUD, the shop) are hidden. The screen dims to a dark purple at 0.2 transparency and the world blurs (size 16). A white flash swells from the middle; the sunbursts and the glow pop open; the item springs up out of them; the heading and the name pop in, then the detail line. Sound: `reveal` for a wand or staff, `learned_rune` for a rune, `learned_spell` for a ready spell | Dim and blur 0.25 s; flash 0.55 s; light 0.5 s; item 0.9 s (elastic) from 0.05 s; words 0.4 s from 0.25 s; detail 0.35 s from 0.45 s |
| Held | Two sunbursts turn against each other: gold in front at 24° a second, violet behind at 14° a second the other way. The glow breathes, 14 sparkles twinkle, and the item turns once in about 4.8 s, its crystals moving as they do on the rack. After 0.9 s "Click to continue" shows ("Tap to continue" on touch) | 3.6 s (`HOLD`), or until a click, a tap, Space, Enter or gamepad A, but not before 0.9 s (`SKIP_AFTER`) |
| Out | The other screens come back. The words shrink away, the light closes, and the item shrinks to a tenth of its size and drops to the bottom centre of the screen, where the hotbar is; a gold puff shows where it lands. Sound: `stash` | 0.5 s (`OUT`), then 0.3 s for the puff |

**What is on it**

| Part | Content |
|---|---|
| Heading | What happened, in small lilac capitals: "WAND ACQUIRED", "STAFF ACQUIRED", "RUNE LEARNED" or "SPELL LEARNED"; for a Coin Shop pack its name ("TREASURE CHEST") |
| Name | The item's name in the gold title type, 58 px |
| Item | The wand's or staff's own model, whole, with nothing under it, with its particle effects drawn over it since 2026-12-12 (`PreviewParticles.luau`, [[vfx-library]]); or a picture, which floats instead of turning: a rune's icon or a ready spell's painting, or `RuneArt`'s fallback for them ([[gui-art]]), or since 2026-12-12 a Coin Shop pack's picture, 330 px ([[coin-store]]) |
| Detail | What it gives: "Holds 3 spells · Spell damage ×1.16"; for a rune or ready spell, its description |
| Behind | `fx_rays` twice (gold, 700 px; violet, 900 px), `glow_round`, `orn_sparkle` ([[gui-art]]) |

- It is laid out on a 720 × 720 stage in the middle of the screen, scaled by the smaller of height ÷ 720 and width ÷ 640, limited to 0.45–1.8.
- Its layer is 60: above the shop (35), below the cinematic (90) and the loading screen (100).
- While it is up the game takes no input of its own (casts, slot keys, dash), and the screen itself takes every click, so nothing under it can be pressed.
- Only the game's own screens are hidden (those named `Spellsmith…` and `WandMarket…`); Roblox's touch controls and chat are left alone.
- **Who shows it**: the server's `bought` event, sent when a wand or staff is bought ([[equipment]]), its `learned` event, sent when a rune or ready spell is bought ([[spells-market]]), and since 2026-12-12 its `purchased` event, sent when a Coin Shop pack is paid: the name reads "+5,000 Coins" and the detail "Thank you for supporting Spellsmith!", and as it is put away the coins fly into the purse ([[coin-store]]). Since 2026-12-13 also the `cape` event, when a player buys one of the [[wizard-capes]] (or takes the free one): "CAPE ACQUIRED", its name and "Double-tap Jump to levitate · Ns afloat", the cape turning (a copy of the one on show in the Cape Hall, at the podium until 2026-12-14; `Capes.displayModel`). Since 2026-12-14 the `purchased` event also brings a game pass ("GAME PASS", its first perk), a potion ("POTION", "2x coins for 30 minutes of play") or a bundle ("BUNDLE UNLOCKED", its coins and cape), each with its picture ([[shop]]). Equipping something already owned does not, nor putting a cape on again. After a rune's reveal the HUD's "NEW RUNE LEARNED" notification follows ([[hud-and-spellbook]]).
- While a reveal is up, the Spell Merchant's prompt does not open the shop.
- **For later**: `Reveal.show({ heading, name, detail, model, image, picture, after })`. `model` is a wand or staff on the market's rack; `image` is the name of a picture in `UIAssets`, for things without a model; `picture` an image's asset id (since 2026-12-12, the Coin Shop's packs); `after` runs once the item is put away. `Reveal.showImage({ title, name, line, rune or spell })` shows a rune or a built spell through `RuneArt`. Reveals asked for while one is up wait their turn.

**Checked in a Studio playtest on 2026-12-08** (one player, desktop): the reveal for a wand (Suspended Focus) in the lobby and for a staff (Sunwheel) over the open shop, recorded with the MCP's video capture and looked at frame by frame: the flash, the sunbursts opening, the item springing up, the words, the hold, and the item dropping away as the shop returned. The HUD and the shop were hidden during it and back after; the blur and the screen were gone after; Space skipped it; the new sound sheet loaded; no script errors. Both were started by sending the `bought` event from the server, so the owner's save stayed as it was. Not verified: the two sounds by ear, a purchase from the Buy button after this change (the server's side did not change), two reveals in a row, phones.

**Checked in a Studio playtest on 2026-12-13** (one player, desktop, a throwaway save key): E at the Ember Cloak's stand, recorded: "CAPE ACQUIRED", "Ember Cloak" and "Double-tap Jump to levitate" over the sunburst, the cloak turning with its hood and flames ([[wizard-capes]]).

**Checked on 2026-12-12** (one player, desktop; the `bought` event sent from the server, so the save was not touched): Astral Compass turned with its white bloom, gold halo and arcs over it, and no client errors. Not checked: a purchase from the Buy button, phones.
## Decisions

- **2026-12-08 — Getting an item is a moment of its own.** The owner asked for an item acquisition animation like the one in an article they linked, "maybe even nicer", for things bought and things collected in missions later ([[feedback-2026-12-08-item-acquisition-animation]]). *Instead of:* the "<item> is yours!" toast and the purchase sound.
- **2026-12-08 — The item is shown as itself, in 3D and turning.** *Why:* the wands and staffs already have models, the ones the shop shows; a turning model shows more of them than a picture. The article shows a still picture, and a picture is still possible for things that have no model. Claude's call.
- **2026-12-08 — Two sunbursts, gold and violet, turning against each other.** *Why:* the owner asked for the effect behind to be "shining and spinning maybe"; two layers at different speeds keep changing, where one turning image repeats every turn. Gold and violet are the game's two interface colours ([[hud-and-spellbook]]). *Instead of:* the article's single sunburst.
- **2026-12-08 — The words are the kind of item with "ACQUIRED", over its name.** The owner: "title above - Item name + acquired word or collected". A pickup in a mission can say "COLLECTED". Claude's wording.
- **2026-12-08 — It ends by itself after 3.6 s, or on a click.** *Why:* the owner described an ending ("when item is acquired and we're ending this effect"); one that waits for input would hold a player who gets something in the middle of a mission. A click cannot end it in its first 0.9 s, because the click that bought the item is still going. Claude's call.
- **2026-12-08 — The item is put away into the hotbar.** The owner: a second sound "like we just took this item into our volt". *Why:* the hotbar is where a wand's spells appear, so that is where the item goes. *Instead of:* fading out in place.
- **2026-12-08 — The other screens step aside.** *Why:* in the first playtest the HUD's banner showed through the dim behind the heading, and the hotbar behind the detail line. *Instead of:* a darker dim, which would also hide the blurred world.
- **2026-12-08 — The sunburst is drawn by script; the sounds come from sonilo.** *Why:* the sunburst must be white and even, so the game can tint and turn it ([[gui-art]]). `reveal` took the place of `purchase` on the second sound sheet, and `stash` is new ([[audio]]).
- **2026-12-08 — Runes and ready spells bought get the reveal too.** "RUNE LEARNED" or "SPELL LEARNED" over the picture. *Why:* the design asks for a short reveal in the style of the item reveal after every purchase in the Spells Market ([[spells-market]]). *Instead of:* a toast.
- **2026-12-09 — A rune and a ready spell have their own sound as they appear.** `learned_rune` and `learned_spell`, on the third sound sheet; a wand or staff keeps `reveal`, and everything is put away with `stash`. Checked in a playtest by sending the `learned` and `bought` events from the server. From the plan of checkpoint 2 ([[audio]]). *Instead of:* `reveal` for everything.
- **2026-12-12 — The revealed item shows its particles.** *Why:* the owner asked for the effects before buying as well as after; the reveal uses the shop's preview, so it draws them too. *Instead of:* a bare model.
- **2026-12-12 — A Coin Shop pack gets the reveal, and its coins fly in after.** *Why:* buying with Robux is the biggest purchase a player makes, and the reveal is the game's moment for getting something; the coins flying into the purse show where they went. *Instead of:* a toast ([[coin-store]]).
- **2026-12-14 — Passes, potions and bundles get the reveal too.** With their generated pictures ([[shop]]). *Why:* every Robux purchase should feel like one, as the coin packs' do. *Instead of:* a toast.

## Open questions

- Nobody has listened to `reveal`, `stash`, `learned_rune` and `learned_spell`.
- Nothing can be collected in a mission yet. When something can: enemies keep attacking while the reveal is up and the player cannot cast, so a pickup in a fight needs a smaller version or a pause ([[open-questions]]).
- Whether other gains should use it: a level, a mission's completion reward.
- When the shop comes back, its thumbnails take a few frames to redraw. Not seen on a phone.

## Related

[[equipment]] · [[onboarding]] · [[hud-and-spellbook]] · [[effects-and-audio]] · [[audio]] · [[gui-art]] · [[feedback-2026-12-08-item-acquisition-animation]]
