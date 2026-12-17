---
type: concept
tags: [ui, workflow]
aliases: [GUI art, UI art, UI art pipeline, fal.ai, UIAssets, Generated GUI images, ShopArt]
updated: 2026-12-17
reviewed: true
---
# GUI art

The art in the HUD and the Spell Forge window is generated images, not hand-drawn. It covers icons, runes, frames, buttons and the 27 spell preview pictures ([[hud-and-spellbook]]). The original set was made with fal.ai from crops of the owner's two GUI concepts ([[gui-concepts-2026-12-07]]), cut out and cleaned by script, and uploaded to Roblox. The scripts are in `tools/ui_art/`. The images themselves are not in git: they live on Roblox, and their asset IDs are registered in `UIAssets.luau`, `MarketBookArt.luau` and `HUDArt.luau`.

## Current design

The gameplay HUD uses two 1024 × 1024 sprite atlases and one terrain chart in `HUDArt.luau`. The two ability buttons, Teleport and Shield, are separate images since 2026-12-11; that evening they were generated (below), replacing the ones `tools/vfx/ability_buttons.py` draws from the atlas's dash button frame; their ids are in `HUDController.luau`.

**Generated pieces** (since 2026-12-11): `tools/ui_art/gen_ui.py <set>` (sets `guide`, `book`, since 2026-12-12 `goals` and `coins`, and since 2026-12-14 `shop` and `meta`) asks fal.ai's Nano Banana 3 (`google/nano-banana-3/edit`, `FAL_KEY` in the environment) for each piece on a transparent background, two takes each, with a board of the HUD's own sprites (cast, dash, menu, selected, scroll, nameplate from `hud1.png`) as the style reference and a system prompt for the style (gold filigree frames, small purple gems, parchment and brown leather, no text). `--finish name=take …` trims the chosen takes and sizes them; they were uploaded through Studio's `upload_image`. Working files are in the git-ignored `assets/ui/gen/guide/`.

| Piece | Size | Asset | Used in |
|---|---|---|---|
| Guide card: parchment in a slim gold frame, a purple gem on top | 1024 × 417 | `rbxassetid://98724278280310` | Unused since 2026-12-12 (the guide's cards went: [[onboarding]]); was `MissionGuide.luau`, nine-sliced (centre 130, 100 to 894, 317) |
| Key chip: plum key-cap, gold rim | 384 × 261 | `rbxassetid://99425166800103` | The tutorial's pointers' key cap, `Tutorial.luau` (since 2026-12-12; `MissionGuide.luau` before), nine-sliced (centre 70, 70 to 314, 191; scale 0.18) |
| "Got it" button: gold and amber | 768 × 157 | `rbxassetid://87392550445044` | Unused since 2026-12-12; was `MissionGuide.luau` |
| Teleport button | 512 × 512 | `rbxassetid://109880245344231` | `HUDController.luau` |
| Shield button | 512 × 512 | `rbxassetid://78993566939325` | `HUDController.luau` |
| Goals panel: cream parchment, slim brass frame, a filigree bracket with rivets in each corner (set `goals`, at 2K, take 1; referenced on the HUD sheet's parchment, nameplate and scroll and the owner's screenshot `raw/2026-12-12-screenshot-goals-panel.webp`) | 1024 × 654 | `rbxassetid://92902771586561` | `Goals.luau`, nine-sliced (centre 160, 160 to 864, 494; scale 0.28) |

The `coins` set (2026-12-12, the [[coin-store]]) is referenced on a board of the HUD's purse and its coin, the "Wands & Staffs" lettering, the chosen item card, the gold button, the Teleport button and `frame_window`; the pack pictures ask for "shiny gold coins exactly like the reference coin (round, polished gold, a raised four-point star)". Working files in the git-ignored `assets/ui/gen/coins/`; uploaded through Studio's `upload_image`; ids in `CoinStore.luau` (`ART`).

| Piece | Size | Asset | Used for |
|---|---|---|---|
| Coin Pouch: a purple velvet pouch with a gold cord, coins spilling out (take 0) | 512 square | `rbxassetid://87447000723913` | its card, its reveal; the developer product's icon |
| Coin Sack: a brown leather sack overflowing, a purple gem (take 0) | 512 square | `rbxassetid://117336516249372` | the same |
| Treasure Chest: an open chest with gold bands and purple studs, piled high (take 0) | 512 square | `rbxassetid://123524521658726` | the same |
| Dragon's Hoard: a mountain of coins, violet and sapphire gems, a goblet, a crown, a green dragon's tail (take 0) | 512 square | `rbxassetid://70915809581893` | the same |
| Archmage's Vault: a violet chest with a rune seal and an orb, stacks of coins, light rays (take 0) | 512 square | `rbxassetid://117643357639793` | the same |
| Card: violet quilted velvet in a slim gold frame, purple gems top and bottom (take 1) | 531 × 768 | `rbxassetid://104417976455355` | a pack's card, stretched to 256 × 490 |
| Glowing card: royal violet, gold light rising from below, amber gems, sparkles (take 1) | 574 × 768 | `rbxassetid://78805418333189` | the MOST POPULAR and BEST VALUE cards |
| Ribbon: crimson satin, swallow-tail ends, gold edge with filigree (take 1) | 768 × 142 | `rbxassetid://119957789865353` | the tag over a card |
| Price button: an emerald gem face in a gold rim with filigree ends (take 0) | 768 × 176 | `rbxassetid://139297161886097` | each card's price |
| "Coin Shop" lettering, gold blackletter between two coins (take 1) | 768 × 337 | `rbxassetid://129072835887944` | the window's title |
| Window: dark starry velvet in a gold frame, filigree and a purple gem at each corner (take 0, at 2K) | 1024 × 554 | `rbxassetid://91619256124002` | the window, nine-sliced (centre 128, 128 to 896, 426; scale 0.75) |

The `shop` set (since 2026-12-14, [[feedback-2026-12-14-capes-progression-monetization]]) takes the `coins` set's board with the Treasure Chest's and the Archmage's Vault's pictures beside it as the reference, so its pictures are their siblings: chunky, cute, readable small, seen from slightly above, at 1K, two takes each. The round pieces are cut to a circle's bounds; the five letterings are the pieces asked for with words, in the "Coin Shop" lettering's gold blackletter. `tools/ui_art/upload_shop_art.py <studio id>` (run from `assets/ui`) serves `gen/shop/final/` on localhost, uploads each through Studio's `upload_image` and writes the ids into `ShopArt.luau` (an id already there is kept). The windows reuse the Coin Shop's window, cards, ribbon and price button through `WindowKit` ([[hud-and-spellbook]]).

| Piece (take) | Size | Asset | Used for |
|---|---|---|---|
| VIP: a gold crown with violet and amber gems on a purple velvet cushion (1) | 512 square | `rbxassetid://114984936437194` | its card and display, the reveal, the name plates' crown |
| 2x Coins: two giant coins wrapped in a ribbon of golden light (1) | 512 square | `rbxassetid://80333189564430` | its card and display |
| 2x XP: an open spellbook with two twin violet-blue stars rising (0) | 512 square | `rbxassetid://121481384086803` | the same |
| Arcane Holster: a leather holster with gold buckles holding three wands (0) | 512 square | `rbxassetid://97714179861575` | the same |
| Sky Walker: winged boots over a cloud and a ring of blue magic (1) | 512 square | `rbxassetid://91331757849211` | the same |
| Coin Potion: a round flask of liquid gold with star coins (0) | 512 square | `rbxassetid://106017382040824` | its card and display, the HUD's coin potion pill |
| XP Potion: a tall flask of glowing violet-blue liquid with stars (1) | 512 square | `rbxassetid://90280954680932` | the same, the XP pill |
| Mega Potion: a crystal flask with a crown stopper, half gold and half violet (1) | 512 square | `rbxassetid://85311938071163` | its card and display |
| Starter Pack: a small chest with an ice-blue cape, coins and a potion (0) | 512 square | `rbxassetid://140220638563307` | its card and display, the reveal |
| Hero Bundle: a steel-and-gold chest, a storm-grey cape with a lightning bolt, coins, potions (0) | 512 square | `rbxassetid://101717959560886` | the same |
| Legend Bundle: a violet lacquered chest, a black-violet runed cape, coins, gems, light rays (0) | 512 square | `rbxassetid://99995372698825` | the same |
| Round buttons: Shop (an awning over a coin bag, 1), Daily (a gift box with a calendar tag, 0), Rebirth (a phoenix in a circular arrow, 0), Stats (a shield with a wand and a heart gem, 0), Codes (a scroll with a seal and a key, 0), Invite (two wizard hats and a green plus, 0), Gifts (a gold present, 0), each on a gold-rimmed violet face | 256 square | `btnShop` … `btnGift` in `ShopArt.luau` | the HUD's seven round buttons |
| Power: a gold lightning bolt in a four-point star of light (1) | 256 square | `rbxassetid://119679352815283` | the Power pill in the player panel, Wizard Stats, the Rebirth window's damage tile |
| Sigil: a golden phoenix in rings of violet runes (0) | 512 square | `rbxassetid://92921640774215` | the Rebirth window, its celebration, the altar's floating sigil |
| Letterings: "Shop" (1), "Rebirth" (0), "Daily Rewards" (0), "Wizard Stats" (1), "Codes" (0) | 768 wide | `titleShop` … `titleCodes` in `ShopArt.luau` | the windows' titles |

The `gear` set (2026-12-16, [[gear-and-enchanting]]): the Wizard Gear window's pictures. Its board is four of the shop set's pictures (the holster, the boots, the spellbook, the starter bundle), its Stats button and "Wizard Stats" lettering, and the meta set's tile; 1K, two takes each. `upload_shop_art.py` uploads its finals (`gen/gear/final/`) into `ShopArt.luau` too.

| Piece (take) | Size | Asset | Used for |
|---|---|---|---|
| Lettering "Wizard Gear" in the windows' gold blackletter (0) | 768 wide | `titleGear` `rbxassetid://130851466245060` | the window's title |
| Slot pictures: a violet wizard hat (0), crystal fairy wings (1), a green and violet robe (1), brown buckled boots (0), a gold-cornered grimoire (0), a star amulet (1), a sapphire ring (0), a royal-blue cape (0), a wand and a staff crossed (0) | 384 square | `slotHead` `rbxassetid://82693823588607`, `slotWings` `rbxassetid://117356122337099`, `slotRobe` `rbxassetid://123263683660565`, `slotBoots` `rbxassetid://104430674846090`, `slotGrimoire` `rbxassetid://105214467056286`, `slotAmulet` `rbxassetid://78032221273782`, `slotRing` `rbxassetid://135765968502626`, `slotCape` `rbxassetid://113729352383236`, `slotWeapon` `rbxassetid://121732789811383` | the locked slots, dark under the padlock; an empty weapon or Cape slot, faint |
| The cape picture in light greys (made from the cape take with Pillow: greyscale, contrast, brighter) | 384 square | `capeTint` `rbxassetid://74282256842068` | every cape's picture, tinted with its colour (the cards, the Change list, the forge until the worn cape's copy is there) |
| A gold padlock with a violet gem (0) | 256 square | `padlock` `rbxassetid://71800973304728` | the locked slots |
| Essence: three violet crystals (1) | 256 square | `essence` `rbxassetid://123421238486004` | the essence purse, the forge's cost, the pops and flying crystals, the tower bar's counter |

The `meta` set (the evening of 2026-12-14, [[feedback-2026-12-14-ui-consistency]]): what the HUD's menu and the meta windows lacked. Its board is four of the shop set's round buttons, the HUD sheet's three menu icons (the book, the rune emblem, the quest scroll) and the Coin Shop's two cards, button and ribbon; 1K, two takes each. `upload_shop_art.py` uploads its finals too (`gen/meta/final/`), into the same `ShopArt.luau`.

| Piece (take) | Size | Asset | Used for |
|---|---|---|---|
| Round buttons, siblings of the shop set's seven: Spellbook (the purple tome, 1), Runes (the gold rune emblem, 0), Quests (the scroll with a check, 0), Menu (four gold tiles, 1) | 256 square | `btnSpellbook` `rbxassetid://87416666687009`, `btnRunes` `rbxassetid://93534150639073`, `btnQuests` `rbxassetid://128599776759873`, `btnMenu` `rbxassetid://118908553736235` | the HUD's menu and the phone's Menu ([[hud-and-spellbook]]); Quests also on the Daily window's quest plates |
| Tab: a dim plum velvet plaque in a slim gold rim, a filigree bracket in each corner (0) | 512 × 110 | `tab` `rbxassetid://116120838149417` | a window's tab, not chosen; drawn whole |
| Chosen tab: lit royal violet with a golden glow from below, a thicker rim, an amber gem on its top edge (1) | 512 × 122 | `tabOn` `rbxassetid://101927212878003` | the chosen tab, a little larger |
| Tile: square plum velvet, quilted, in a gold frame with filigree corners and a purple gem on its top edge (0) | 497 × 512 | `tile` `rbxassetid://128906776619296` | the Shop's square tiles, the Daily window's days and gifts, the Rebirth window's gains; drawn whole |
| Glowing tile: the tile's velvet royal violet with a golden radiance and rays from its lower middle, the frame brighter (drawn, not generated) | 497 × 512 | `tileHot` `rbxassetid://133453189810039` | the chosen tile, a day or gift ready to claim |
| Row plate: the tab's first take at 1024, no gems | 1024 × 221 | `row` `rbxassetid://130831913845338` | the Shop's banners and pane, the quest plates, the Rebirth window's plates; drawn whole near its own shape, nine-sliced (centre 70, 70 to 954, 151; scale at most 0.62) otherwise |
| Glowing row plate (drawn, not generated) | 1024 × 221 | `rowHot` `rbxassetid://73383655840045` | the chosen banner |

fal.ai refused the set's last three pieces (the glowing tile, a row plate of its own and a green check seal): "Exhausted balance". So the row plate is the tab's first take kept large, the check is the HUD's own `icon_check`, and the two glowing twins are drawn from the plain pieces by `tools/ui_art/tile_hot.py` (run from `assets/ui`): it finds the gold frame by colour, lifts the velvet to royal violet, lays a golden radiance with fourteen faint rays over the lower middle and brightens the frame. Generated takes can replace them once the balance is topped up (their prompts are in the set).

**Nine-slice, as seen on 2026-12-14**: with `SliceScale` under 1 the corners are drawn smaller but the image's middle and edges are drawn cropped at the image's own size, not shrunk. On a plain frame nobody sees it; on art with a gem in the middle of an edge or a glow in its middle, the gem lands off-centre and the glow breaks into bands at the slice lines (the old cards showed both). So the tiles are drawn whole (`ScaleType.Stretch`, at close to their own shape), and only plain plates are sliced: the window's panel, the row plate, the frames in `UIAssets` (`WindowKit.setPlate`).

**The passes' icons on Roblox** (since 2026-12-14): Roblox trims a game pass's icon to a circle, so `tools/ui_art/pass_icons.py` puts each pass picture on a round badge like the HUD's round buttons: a violet disc (lighter at the centre), a soft glow behind the picture in its own colour, the picture's solid part scaled to fit 85% of the radius with a soft shadow, and a gold rim with dark edges. It writes `assets/ui/gen/shop/pass_icons/` (512 square, clear outside the circle), which `tools/store_products.py` uploaded with the passes ([[shop]]). The potions' and bundles' products use their pictures as they are.

The `book` set takes the owner's Wands & Staffs mock-up (`raw/2026-12-11-art-wands-staffs-book-reference.webp`) and the market book's sprites as references; its ids are in `MarketBookArt.luau`. Two of its pieces are edits of the market's own pages (`blankLeft`, `blankRight`: the list frame and astrolabe painted out, scaled back to the page's 1024 × 979). The title is the one piece asked for with words.

| Piece | Size | Asset | Used for |
|---|---|---|---|
| Tab band: brown tooled leather, brass ends | 1024 × 100 | `rbxassetid://70515974763593` | all three books' tabs, nine-sliced (centre 64, 28 to 960, 72) |
| Item card / selected card (gold-tinted in the shop) | 768 × 167 / 768 × 179 | `rbxassetid://85851768454342` / `rbxassetid://95629008817509` | Wands & Staffs rows |
| Star chart disc | 768 round | `rbxassetid://84878669657710` | the turntable, 624 across |
| Astrolabe ring, hollow (hole radius 300 of 1024) | 1024 round | `rbxassetid://114047173229493` | over the page's ring, 1012 across at (1360, 800) |
| Pedestal | 640 × 327 | `rbxassetid://135926553020093` | under the turning model |
| Turn arrows (the right one mirrored) | 192 square | `rbxassetid://138104754719093`, `rbxassetid://134995200086736` | the turntable |
| "Wands & Staffs" lettering | 768 × 267 | `rbxassetid://86280139586840` | the shop's title |
| Blank pages, left and right | 1024 × 979 each | `rbxassetid://90559532693478`, `rbxassetid://113088813604677` | the Spellbook | The two HUD sheets in `assets/ui/hud/source/` feed `tools/ui_art/build_hud.py`. It removes the grey matte, opens the portrait and compass centres, and makes separate empty and full HP, MP and XP artwork. `tools/ui_art/bake_hud_map.py <studio id>` samples the open place in Edit mode; with `--region x0 z0 x1 z1 --out <name>.png` it bakes any area at one sample per stud and 2 pixels a stud, for the per-area charts `HUDController`'s `MINIMAPS` lists (`minimapLobby`, `minimapMission1B`, `minimapMission2`, since 2026-12-13 `minimapMission3`, `rbxassetid://140624127161566`, its 1,440 × 1,504 bake cut to 980 × 1,024, and since 2026-12-17 `minimapMission4`, `rbxassetid://116538039749830`, its 1,696 × 1,584 bake cut to 1,024 × 956). After a layout change, rebake the chart, upload it (Studio's `upload_image` takes only http URLs: serve `assets/ui/hud/out/` on localhost first) and update its asset ID in `HUDArt.luau`. The baker also samples Terrain (drawn in the water's colour, lightened). The lobby's chart was rebaked twice on 2026-12-11, for the square training ground and then for the concrete wall and Terrain water (`--region -128 -100 128 156`, 512 × 512, `rbxassetid://76238458370754`), and again on 2026-12-12 for the training wing (`--region -208 -100 128 192`, 672 × 584, `rbxassetid://86438507111728`, with `MINIMAPS.lobby` widened to match), and on 2026-12-14 for the Cape Hall (`--region -208 -100 224 192`, 864 × 584, now `rbxassetid://119714475360244`); each time seen in the HUD in a playtest. The client shows a 104-stud square of the chart through the compass and updates position and heading every frame, placing the chart by its AnchorPoint for sub-pixel movement (since 2026-12-11).

The [[spells-market]] uses five additional Roblox images registered in `MarketBookArt.luau` (the library, two book halves and two sprite atlases). `tools/ui_art/build_market_book.py` rebuilds them from the five original files in the local `assets/ui/market-book/source/` folder. Prices, lock requirements, descriptions and stat values are live UI text.

**Original UIAssets registry** (133 registered images: 86 uploaded on 2026-12-07, six on 2026-12-08 and 41 on 2026-12-09)

| Group | Names | Count |
|---|---|---|
| Runes | `rune_<id>` for all ten elements, ten behaviors and ten modifiers | 30 |
| Ready spells | `spell_<id>` paintings and `icon_<id>` square icons: 20 for the first ten spells, and 20 for the ten mythic spells, uploaded on 2026-12-14 (below) | 40 |
| Spell icons | `spell_<element>_<behavior>` (Fire, Frost, Lightning × Projectile, Burst, Vortex) | 9 |
| Icons | heart, mana, spellbook, runes, quests, dash, wand, mouse, lock, drop, stopwatch, check, play | 13 |
| Row icons and ornaments | `cat_element`, `cat_behavior`, `cat_modifier`; `orn_sparkle`, `orn_gem`, `orn_crest` | 6 |
| Frames | window, title plaque, close, rune and selected rune, octagon, tile and gold tile, stat box, gold, purple and square buttons, portrait ring, level badge, bar, hotbar, slot and selected slot, badge, dash | 20 |
| Glows | `glow_soft` (9-slice) and `glow_round`, tinted in code | 2 |
| Spell previews | `preview_<element>_<behavior>_<modifier>`, 768 × 429 | 27 |
| Loading screens (2026-12-08; all painted anew on 2026-12-12, the lobby's again on 2026-12-17) | `wallpaper_lobby` (`rbxassetid://117071968326962`; `75806677127069` from 2026-12-12 to 2026-12-17), `wallpaper_mission1` (`rbxassetid://82106156402064`), `wallpaper_mission2` (`rbxassetid://120859881919962`, its first), `wallpaper_arena` (`rbxassetid://117431381940789`) since 2026-12-13 `wallpaper_mission3` (`rbxassetid://112423199702572`, its first) and since 2026-12-17 `wallpaper_mission4` (`rbxassetid://101052520502378`, its first): 1024 × 576, the most Roblox keeps of an image ([[missions]], [[battle-arena]]) | 5 |
| The arena's player slot (2026-12-12) | `frame_player_slot` (`rbxassetid://121338474578013`), 256 × 256: the first slot of the hotbar's wand tray with its round socket, cut by `add_icons.py` (`player_slot`, a drawn image) from the owner's HUD sheet with the tray's wood made clear ([[battle-arena]]) | 1 |
| Coins and the tutorial (2026-12-08) | `icon_coin` (the purse, the shop, the coin popup), `icon_arrow` (the tutorial's hovering arrow), `guide_chevron` (the tutorial trail's tile, drawn by script) | 3 |
| Item reveal (2026-12-08) | `fx_rays`: a white sunburst of twelve rays, every other one shorter, 512 × 512, drawn by script; the game tints it and turns it ([[item-reveal]]) | 1 |

- Icons and runes are 256 × 256 with transparent backgrounds.
- 12 frames are 9-slice: `UIAssets` stores their slice margins, and `UIKit.setImage` sets `SliceCenter` and `SliceScale`, so one image fits any size.
- Glows are drawn as siblings behind their target (one ZIndex lower), because children always draw above their parent.

**What has no art yet** (since 2026-12-08). Most pairs of an element and a behavior still lack a dedicated painting. All 30 runes have their own icons. `RuneArt.luau` decides every rune and spell picture, so the game shows art where it exists and a fallback that looks meant where it does not:

| Picture | Uses, in this order | Fallback |
|---|---|---|
| A rune | `rune_<id>` | The `frame_octagon` tinted in the element's colour (gold for a behavior, lilac for a modifier) with the rune's first letter on it |
| A spell's painting (the forge's preview, the shop) | a ready spell's `spell_<id>`; the original preview of the exact combination (the 27); `paint_<element>_<behavior>` | A card: a gradient in the element's two colours, the spell's runes on it, and its name |
| A spell's icon (the hotbar) | a ready spell's `icon_<id>`, then its painting; `spell_<element>_<behavior>` (the 9 of before); the preview; the painting | The same card, smaller and without the name |
| The modifier | `RuneArt.badge`: the modifier's rune in a round badge on the picture's corner, drawn above any card; none for None | |

New art is picked up by these names without code changes. The design plans 21 rune icons, 100 paintings (one per element and behavior, the modifier shown as the badge), and ten ready-spell paintings with their icons, for checkpoint 3 ([[feedback-2026-12-08-spells-market]]).

The Windows art set in `assets/ui/ready-spells/` has a 768 × 429 painting and a 256 × 256 icon for each ready spell. The square crops were reviewed at 42 px alongside the paintings in `review.jpg`. The masters and generation prompts are in the same folder. Studio uses the uploaded paintings in market rows and both large previews. The forge tiles and hotbar use the square crops.

**The mythic spells' pictures are shots of the spells in the game** (since 2026-12-14; `tools/ui_art/spell_shots.py`). fal.ai refused every call that night ("Exhausted balance"), so nothing could be painted. Each spell was cast in a playtest in the Battle Arena with the HUD and the wizard's name plate hidden, filmed by the Studio MCP's `video_capture` from a still camera set low and close (4 to 7 studs up, so the dark sky is behind the effect), and one frame cut out with `ffmpeg` (3824 × 1680). The tool compares that frame with one from before the cast to find the effect, dims the ground away from it (to 78% for the painting, 60% for the icon) and lifts the colour a little, then cuts the 16:9 painting and the square icon at the places its `SHOTS` table names, with the first ten paintings' soft rounded edge. `SHOTS` also records each shot's camera, aim and moment, so a shot can be taken again. The frames are in `assets/ui/ready-spells/shots/`, the cuts in `masters/`, `paintings/` and `icons/`, and `review_shots.jpg` shows every painting with its icon at 256 and at 42 px. `assets/ui/gen_mythic_spells.py` (in the git-ignored working folder; written that night, never run past its first refused call) holds a prompt for each of the ten in the first ten's style, for when the account has credit: `gen`, then `finish`, then `review`, then the two upload steps below.

The 21 newer rune icons were generated with ImageGen from the Fire, Burst and Vortex icons. Local 256 × 256 transparent exports are in `assets/ui/rune-icons/icons/`. The Roblox IDs are in `UIAssets.luau`. In Studio all 30 runes loaded their expected images in the market row, market detail, forge tile and forge formula.

**Pipeline** (scripts in `tools/ui_art/`, run from the git-ignored working folder `assets/ui/`)

| Step | Script | What it does |
|---|---|---|
| 1 | `gen_sheets.py` | Crops the concepts in `raw/` as references and asks fal.ai (`fal-ai/nano-banana-pro/edit`) for sheets of items on flat green (#00FF00): icon grids and stacks of empty frames |
| 2 | `gen_previews.py` | One preview picture per rune combination, in the style of the concept's Infernal Storm art. Fire + Vortex + Chain is a high-resolution redraw of that art |
| 3 | `process_all.py` (with `process.py`) | Keys out the green (alpha from greenness, colours unmixed from the green, spill removed), cuts sheets into items, mirrors frames to make them symmetric, fits icons to 256, adds soft glows, writes `out/*.png` and `out/manifest.json` |
| 4 | `upload_all.py` | Uploads new images through the Studio MCP `upload_image` tool (via `studio_mcp.py`) from a localhost server, writing `out/ids.json` |
| 5 | `build_assets_module.py` | Writes `src/StarterPlayerScripts/Spellsmith/SpellsmithClient/UIAssets.luau` |

- **Adding single icons**: `add_icons.py`, run from `assets/ui/`, makes each icon in its `ICONS` list as one fal.ai image (`fal-ai/nano-banana-2.1/edit`, with two crops of the HUD concept as the style reference) on flat green, keys it and fits it to 256 px into `out/`. Images in its `DRAWN` list are drawn by the script instead: the trail's chevron, which must tile and have a clean edge, and the item reveal's sunburst, which must be white and even so it can be tinted and turned. Then upload the new files, add their ids to `out/ids.json`, and run step 5. On a machine without `out/manifest.json` and `out/ids.json` (they exist only on the PC that made the first art) it first rebuilds both from `UIAssets.luau`; the module it then writes was checked to equal the old one plus the new lines.
- **Wallpapers**: `add_icons.py` also makes each picture in its `WALLPAPERS` list. A clean screenshot of the place, taken in Studio's Edit mode and saved by hand as `refs/<name>.jpg`, is painted over by fal.ai into key art that keeps the place's layout and its stud-brick look, then centre-cropped to 16:9 and cut to 1024 × 576. Since 2026-12-12 the model is Nano Banana 3 (`WALLPAPER_MODEL`, `google/nano-banana-3/edit`, 16:9 at 2K, two takes each, `gen/<name>_1.png` and `_2.png`); the first take goes to `out/`, and `--take wallpaper_lobby=2` puts the other there instead. Until then it was nano-banana-2.1, one take. A new mission's wallpaper is named `wallpaper_mission<id>`.
- **The wallpapers of 2026-12-12** ([[feedback-2026-12-12-onboarding-and-goals]]): the screenshots were taken through the Studio MCP with the edit camera set by script (its `Focus` set too, or Studio's camera turns it back), with nobody in them. The lobby's was painted again on 2026-12-17 the same way, after the lobby's new layout of 2026-12-15 ([[lobby]]); the old reference and takes are kept beside the new ones as `refs/lobby_2026-12-12.jpg`, `gen/wallpaper_lobby_2026-12-12_1.png` and `_2.png`.

| Wallpaper | Screenshot | Painted as | Take |
|---|---|---|---|
| `wallpaper_lobby` (2026-12-17) | From above the south wall at (0, 50, 158), looking north to (0, 4, 30) over the spawn, field of view 65, cut to 16:9 | The plaza at golden hour under a pink-lilac sky: the crossroads of loam with the glowing gold star sigil, the co-op portal on its stair dais beside a training lawn on the left, the willow, the stream and its bridge, both markets on the right, the maple at the left edge, and beyond the bridge the endless tower's cliffs and its path of pink gates running on into the mist | 2 |
| `wallpaper_mission1` | Over the Blossom Crossroads of the Studio-made Forest Path, (3000, 55, −2930) looking south | A bright afternoon valley: the pink blossom tree on its stone plaza, the frozen brook with snowy pines on the left, the overgrown keep and its tower on the right, a ring of violet crystals round a glowing gate far off | 2 |
| `wallpaper_mission2` | From the trail head of Whispering Mire, (6006, 40, −2752), up the path and stairs to the sanctum | A misty marsh at twilight: a plank bridge over dark water, stone stairs to the sanctum, white birches, glowing blue and purple mushrooms, fireflies | 1 |
| `wallpaper_mission3` (2026-12-13) | From above the Spore Marsh's path, (9010, 64, −2764) looking north, in Edit mode under the lobby's light | The Crystal Spore Grotto under a violet starry night, framed by a cave arch hung with glowing crystals: the marsh's glowing mushrooms and ponds, the stairs and courtyard, the golden Runic Gate, the crystal-crowned arena, the quarry's mine tower left, the purple caverns right | 1 |
| `wallpaper_mission4` (2026-12-17) | From above the camp's gate, (12020, 130, −2580) looking to (12000, 0, −3040), field of view 65, in Edit mode under the lobby's light | The Frostfire Necropolis at night under green aurora curtains: the snowfield with blue pines and the palisade gate in front, the stairs up to the citadel of icy stone with its blue-roofed towers and the glowing crystal fountain, the soulfire gate and the sanctum crater glowing green on the summit, the glacier lake on the left, the black caldera with rivers of lava on the right, the misty graveyard in the corner, snow and embers in the air | 1 |
| `wallpaper_arena` | The screenshot of the arena's first wallpaper (`refs/arena.jpg`) | The ring at night under a starry sky, the stage and its spires, the glowing wall, the stands and the scoreboard | 2 |

- Until 2026-12-17 the lobby's picture was the 2026-12-12 one, from above the old training wing at (−95, 48, 150) looking north-east over the four yards, the spawn ground and the stream to the gate against the north wall: the layout the lobby had before 2026-12-15.
- The old pictures showed the lobby before its training wing and the first Mission 1, deleted on 2026-12-11; Mission 2 had none.
- On the Mac the upload was done by calling the Studio MCP's `upload_image` tool directly on files served from `assets/ui/out` on localhost; `upload_all.py` does the same through `studio_mcp.py`.
- fal.ai needs the `FAL_KEY` environment variable. It is never stored in the repo.
- Every fal.ai call is logged without images to `assets/ui/fal_log.jsonl`. The first run logged 35 generations: 26 at 1K and 9 at 2K.
- After step 5, import `src/` into Studio (AGENTS.md, "Keeping Studio and src in sync").
- `assets/ui/` holds the raw sheets, crops and processed PNGs. It exists only on the Windows PC that made it. The uploaded images on Roblox are what the game uses; to change one, regenerate or edit it there and rerun steps 3 to 5.

## Decisions

- **2026-12-07 — GUI art is generated with fal.ai from the owner's concepts.** *Why:* the owner asked to "use fal.ai" for the GUI elements and buttons and to match the concepts exactly. *Instead of:* cutting pieces straight out of the concept images (too small, with baked-in text) or drawing everything with Roblox frames and strokes.
- **2026-12-07 — Sheets on flat green, keyed by script.** *Why:* the model cannot output transparency; a flat key colour can be removed cleanly. Unmixing the green from edge pixels avoids green fringes. Lightning's violet needed extra despill.
- **2026-12-07 — Frames are empty 9-slice images; text, numbers and bars are Roblox objects.** *Why:* text in images cannot change, and 9-slice frames stretch to any size without blurring corners. *Instead of:* whole buttons with baked labels.
- **2026-12-07 — A painted preview for each of the 27 combinations.** *Why:* the concept's preview picture is the reward of forging; a generic picture per element would lose it. Adding a rune now means generating its combinations too. Superseded in part on 2026-12-08 by "One painting per element and behavior, with the modifier as a badge" below: the 27 stay for their own combinations, and new runes need paintings per element and behavior only.
- **2026-12-07 — Generated images stay out of git.** `assets/ui/` is git-ignored. *Why:* the repo holds no binary assets ([[architecture]]); the images live on Roblox and the scripts can remake them.

- **2026-12-08 — The coin and the arrow come from nano banana 2.1; the chevron is drawn.** The owner asked for fal.ai, "maybe nano banana 2.1 or openai's image generation" ([[feedback-2026-12-08-equipment-economy-tutorial]]). *Why the chevron is drawn:* a beam repeats its texture, and a generated image neither tiles nor has a clean transparent edge ([[onboarding]]).
- **2026-12-08 — The item reveal's sunburst is drawn too.** `fx_rays` is white on nothing. *Why:* it is shown twice, tinted gold and violet and turning, so it needs even rays around an exact centre and no colour of its own ([[item-reveal]]). *Instead of:* a generated picture of a sunburst.

- **2026-12-08 — Wallpapers are painted from screenshots of the game, without a player character.** *Why:* the loading screen should show the place the player is about to see, in the game's own look. Asked for "a small blocky toy wizard", the model drew a figure in the likeness of a branded toy, so both pictures were made again without anyone in them. *Instead of:* art invented from a text prompt alone.
- **2026-12-08 — One painting per element and behavior, with the modifier as a badge.** With 1,000 combinations, a picture for each is not possible; 100 paintings and a badge for the modifier cover them all, and the 27 original previews stay for their own combinations. *Why:* Claude's advice to the owner's question of limiting the combinations, which the owner took ([[feedback-2026-12-08-spells-market]]). *Instead of:* a painting per combination, or fewer combinations. Painted in checkpoint 3.
- **2026-12-09 — Fallbacks that look meant, in one module.** `RuneArt` draws a tinted octagon with a letter for a rune and a card in the element's colours for a spell, wherever art is missing; the modifier's badge is drawn by one helper for the forge's preview and the hotbar. *Why:* the 21 new runes made the HUD fail on a missing image ("unknown UI image"), and a blank or a lock where a spell should be reads as broken. The badge rule is Claude's ruling during the build (ruling R23). *Instead of:* a lock icon for every missing image.

- **2026-12-09 — Match ready-spell art to the slot shape.** Market rows and previews use the landscape painting. Forge tiles and the hotbar use its square crop. *Why:* this keeps the spell recognizable at small sizes. *Instead of:* fitting one landscape image into every slot.

- **2026-12-09 — Use the supplied sheets for the gameplay HUD.** Pack the interface pieces into atlases and bake the chart from the place. *Why:* the reference provides both equipment frames, and the map must match the playable ground. *Instead of:* a static screenshot behind the compass or a second live 3D world.

- **2026-12-10 — Storybook Mission Complete frame & button art, plus 10 geometric element magic circles.** Generated hand-painted walnut/bronze/parchment Mission Complete window (`mission_complete_panel.png`, `rbxassetid://109152918947285`, `828×739`) and carved gold return button (`mission_complete_button.png`, `rbxassetid://134940403967439`, `640×195`) on chroma `#00FF00`, keyed cleanly with `tools/ui_art/process.py`, and registered them in `HUDArt.luau`. Generated 10 distinct supersampled (`2048→1024`) element ground magic circles + 1 orbital halo via `tools/vfx/build_element_circles.py` and registered their asset IDs in `AimIndicator.luau`. *Why:* owner requested illustrated Mission Complete UI matching the storybook HUD theme and distinct ground ornament patterns for each element rather than recolours of one circle. *Instead of:* keeping the legacy dark-purple `frame_window` dialog or a single shared rune texture.
- **2026-12-10 — Bespoke open-book Spellbook spread and packed sprite atlas.** Generated an open leather & clean-parchment spread (omitting Spells Market's centre zodiac wheel so both pages hold wide rune rows, spell lists and slot pickers), gold `"Spellbook"` calligraphy, 16:9 amethyst preview frame, rune tiles, formula medallion, active slot plaque, and gold/purple action buttons; extracted and packed them via `tools/ui_art/build_spellbook.py` into `bookLeft`, `bookRight` and `atlas0` (`SpellbookArt.luau`). *Why:* owner asked for a dedicated Spellbook sprite sheet matching the Spells Market style. *Instead of:* forcing Forge controls over Spells Market's zodiac-printed pages or keeping the dark-purple forge window. *Superseded on 2026-12-11 by "The Spellbook is the Spells Market's book" on [[hud-and-spellbook]].*
- **2026-12-11 — Missing UI pieces are generated with Nano Banana 3 in the HUD sheet's style.** The guide card, its key chip and button, and the Teleport and Shield buttons. *Why:* the owner, after the guide card was rebuilt from the HUD's scroll: "poor quality … use our fal.ai api key to generate missing UI elements", naming Nano Banana 3. *Instead of:* panels built from flat frames in code, the HUD scroll stretched to a card, and buttons drawn by `ability_buttons.py`.

- **2026-12-11 — The book shops' missing pieces are generated too.** *Why:* the owner wanted Wands & Staffs in the Spells Market's style after a mock-up, and the Spellbook with the market's look; the market's sheets have neither blank pages nor the mock-up's pieces. *Instead of:* cutting them from the mock-up image, which is a single flat picture.
- **2026-12-12 — The arena's slots reuse the hotbar's slot, cut clean.** *Why:* the owner asked for "same style slots like we have our spells"; cutting the slot from the owner's own sheet keeps the art exact, and clearing the tray's wood lets each slot stand apart. *Instead of:* a new generated frame.

- **2026-12-12 — The wallpapers are painted again, with Nano Banana 3, two takes each.** *Why:* the owner: the maps and the lobby had changed and the screens showed old images; "generate them with new nano banana 3 in fal.ai". Two takes give a choice, which costs one call. *Instead of:* nano-banana-2.1 and one take, as on 2026-12-08.
- **2026-12-12 — The Coin Shop's art is its own set.** Five pack pictures, two cards, a ribbon, a green button, a title and a window, generated with Nano Banana 3 on the HUD's and the books' sprites. *Why:* the owner asked for generated assets for "nice coins store" that match the theme ([[feedback-2026-12-12-coin-shop-and-sounds]]); the pack pictures double as the developer products' icons. A green price button, unlike the game's gold ones, because Robux purchases are green across Roblox. *Instead of:* the forge's frames and buttons.
- **2026-12-14 — The Shop's art as the Coin Shop's siblings.** Twenty-five pieces (pass, potion and bundle pictures, seven round HUD buttons, the power icon, the phoenix sigil, five letterings) generated with Nano Banana 3 against the Coin Shop's board and two of its pack pictures; the windows reuse the Coin Shop's frame. *Why:* the owner asked for images generated with fal.ai for the monetization, shown "with nice floating presentation" ([[feedback-2026-12-14-capes-progression-monetization]]); one family of pictures makes the Shop, the HUD and the lobby's displays read as one game. *Instead of:* a new style, or text buttons.
- **2026-12-14 — Round badges for the passes' icons on Roblox.** *Why:* Roblox trims a pass's icon to a circle (its guide asks for no important details outside it), which would cut the VIP cushion's tassels, Sky Walker's wings and the 2x Coins coins; a violet disc with a gold rim matches the HUD's round buttons. Drawn in code from the Shop's pictures. *Instead of:* the square pictures as they are, or new pictures generated for a circle.

- **2026-12-14 — The windows get pieces of their own, and the menu four more round buttons.** Tabs, a square tile, a row plate, and Spellbook, Runes, Quests and Menu in the round buttons' family, generated against the pieces they sit beside. *Why:* the owner: the Shop's "buttons and UI doesn't match our theme (what you need you can generate with nano banana 3 …)", and all the menu's buttons in one style ([[feedback-2026-12-14-ui-consistency]]). The tabs were flat rectangles drawn in code and the only tile was the Coin Shop's tall card. *Instead of:* stretching the tall card to a square, or leather squares for all ten buttons.
- **2026-12-14 — The two glowing twins are drawn in code.** *Why:* fal.ai's balance ran out mid-set; a glowing tile is the plain tile with brighter velvet and a radiance, which a script can make exactly, in register with the plain one. *Instead of:* waiting for a top-up with the windows half restyled.
- **2026-12-14 — Art with a gem or a glow is never nine-sliced.** *Why:* the slicing above. *Instead of:* nine cropped images a tile.
- **2026-12-14 — The mythic spells' pictures are cut from the game.** *Why:* the owner asked for the ten spells "with images" ([[feedback-2026-12-14-arena-combat-and-mythic-spells]]) on a night when fal.ai's balance was spent; a shot shows the spell as it really looks, which a painting only promises, and the low camera against the night sky gives each a clear shape at hotbar size. They are in a different hand from the first ten's paintings, which is the cost. *Instead of:* shipping the spells with the fallback card (a gradient with the runes on it), or waiting.
- **2026-12-16 — The gear screen's pictures are generated as the shop set's siblings; the items themselves are drawn from their models.** The slot pictures, padlock, essence and lettering came from Nano Banana 3 against the shop set's board; the wands and staffs show as their own models in viewports and capes as one grey picture tinted per cape ([[gear-and-enchanting]]). *Why:* the slots that open later need a picture now, in the game's painted style; a generated picture of every wand, staff and cape would drift from the real items. *Instead of:* twenty-nine generated item pictures.
- **2026-12-17 — The lobby's loading picture is painted again for the new lobby.** Take 2 of Nano Banana 3's two, over a shot from the south wall looking north up the tower. *Why:* the owner: the lobby's loading screen was outdated; it showed the lobby as it was before 2026-12-15, with no tower. Take 2 keeps the tower's path running on into the mist, as the endless tower does. *Instead of:* take 1, which ends the path at an invented mountain top with an arch; or a view over the training grounds, which leaves the tower out.
- **2026-12-17 — Mission 4's loading picture, and its minimap.** `wallpaper_mission4`, take 1 of Nano Banana 3's two over a shot from above the camp's gate (take 2 painted a castle on the summit that the map does not have); `minimapMission4` baked from the built map ([[mission-4-map]]). *Why:* a new mission gets its own picture for its trip and Mission Select, and its own chart.

## Open questions

- The ten mythic spells have shots, not paintings: with credit on fal.ai, `assets/ui/gen_mythic_spells.py` can paint them in the first ten's style; the owner to say whether to ([[open-questions]]).
- The glowing tile and row plate, a row plate of its own and a green check seal were never generated (fal.ai's balance): the drawn twins and the HUD's check stand in.
- The play icon on Test Spell is slightly soft at large sizes.
- The 100 element-behavior paintings remain outstanding.

## Related

[[hud-and-spellbook]] · [[gui-concepts-2026-12-07]] · [[art-style]] · [[architecture]] · [[ready-spells]] · [[mythic-effects]]
