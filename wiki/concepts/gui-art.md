---
type: concept
tags: [ui, workflow]
aliases: [GUI art, UI art, UI art pipeline, fal.ai, UIAssets, Generated GUI images]
updated: 2026-12-10
reviewed: true
---
# GUI art

The art in the HUD and the Spell Forge window is generated images, not hand-drawn. It covers icons, runes, frames, buttons and the 27 spell preview pictures ([[hud-and-spellbook]]). The original set was made with fal.ai from crops of the owner's two GUI concepts ([[gui-concepts-2026-12-07]]), cut out and cleaned by script, and uploaded to Roblox. The scripts are in `tools/ui_art/`. The images themselves are not in git: they live on Roblox, and their asset IDs are registered in `UIAssets.luau`, `MarketBookArt.luau` and `HUDArt.luau`.

## Current design

The gameplay HUD uses two 1024 × 1024 sprite atlases, separate baked terrain charts (`minimapLobby`, `minimapMission1`, `minimapMission1B`), key-slot icons (`keyEngraved`, `keyGolden`), and the storybook Mission Complete frame & gold return button (`missionCompletePanel`, `missionCompleteButton`) in `HUDArt.luau`. The two HUD sheets in `assets/ui/hud/source/` feed `tools/ui_art/build_hud.py`. It removes the grey matte, opens the portrait and compass centres, and makes separate empty and full HP, MP and XP artwork. `tools/ui_art/bake_hud_map.py <studio id>` samples the open place in Edit mode. After a layout change, rebake the chart, upload it and update its asset ID. The client shows a 104-stud square of the chart through the compass and updates position and heading five times per second.

The [[spells-market]] uses five additional Roblox images registered in `MarketBookArt.luau` (the library, two book halves and two sprite atlases). `tools/ui_art/build_market_book.py` rebuilds them from the five original files in the local `assets/ui/market-book/source/` folder. Prices, lock requirements, descriptions and stat values are live UI text.

The **Spellbook** uses three bespoke Roblox images registered in `SpellbookArt.luau` — a clean two-page open leather & parchment spread (`bookLeft` `rbxassetid://77810698137744`, `bookRight` `rbxassetid://135137209855586`) and a packed `1024 × 1024` sprite atlas (`atlas0` `rbxassetid://93916170569224`: illuminated gold `"Spellbook"` calligraphy, 16:9 amethyst-cornered preview frame, carved gold & purple action buttons, normal/gold rune tiles, octagonal formula medallion, and amethyst-topped active hotbar slot plaque) — built by `tools/ui_art/build_spellbook.py` while sharing the matching library backdrop, tabs, rows, wallet, seals and stat icons from `MarketBookArt.luau`.

**Original UIAssets registry** (133 registered images: 86 uploaded on 2026-12-07, six on 2026-12-08 and 41 on 2026-12-09)

| Group | Names | Count |
|---|---|---|
| Runes | `rune_<id>` for all ten elements, ten behaviors and ten modifiers | 30 |
| Ready spells | `spell_<id>` paintings and `icon_<id>` square icons | 20 |
| Spell icons | `spell_<element>_<behavior>` (Fire, Frost, Lightning × Projectile, Burst, Vortex) | 9 |
| Icons | heart, mana, spellbook, runes, quests, dash, wand, mouse, lock, drop, stopwatch, check, play | 13 |
| Row icons and ornaments | `cat_element`, `cat_behavior`, `cat_modifier`; `orn_sparkle`, `orn_gem`, `orn_crest` | 6 |
| Frames | window, title plaque, close, rune and selected rune, octagon, tile and gold tile, stat box, gold, purple and square buttons, portrait ring, level badge, bar, hotbar, slot and selected slot, badge, dash | 20 |
| Glows | `glow_soft` (9-slice) and `glow_round`, tinted in code | 2 |
| Spell previews | `preview_<element>_<behavior>_<modifier>`, 768 × 429 | 27 |
| Loading screens (2026-12-08) | `wallpaper_lobby`, `wallpaper_mission1`: 1024 × 576, the most Roblox keeps of an image ([[missions]]) | 2 |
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
- **Wallpapers**: `add_icons.py` also makes each picture in its `WALLPAPERS` list. A clean screenshot of the place, taken in Studio's Edit mode and saved by hand as `refs/<name>.jpg`, is painted over by fal.ai (the same model, 16:9) into key art that keeps the place's layout and its stud-brick look, then cut to 1024 × 576. The lobby's is the hub at golden hour from above the training ground; Mission 1's is the trail into the Guardian's court at dusk, with the Guardian glowing in it. A new mission's wallpaper is named `wallpaper_mission<id>`.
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
- **2026-12-10 — Bespoke open-book Spellbook spread and packed sprite atlas.** Generated an open leather & clean-parchment spread (omitting Spells Market's centre zodiac wheel so both pages hold wide rune rows, spell lists and slot pickers), gold `"Spellbook"` calligraphy, 16:9 amethyst preview frame, rune tiles, formula medallion, active slot plaque, and gold/purple action buttons; extracted and packed them via `tools/ui_art/build_spellbook.py` into `bookLeft`, `bookRight` and `atlas0` (`SpellbookArt.luau`). *Why:* owner asked for a dedicated Spellbook sprite sheet matching the Spells Market style. *Instead of:* forcing Forge controls over Spells Market's zodiac-printed pages or keeping the dark-purple forge window.

## Open questions

- The play icon on Test Spell is slightly soft at large sizes.
- The 100 element-behavior paintings remain outstanding.

## Related

[[hud-and-spellbook]] · [[gui-concepts-2026-12-07]] · [[art-style]] · [[architecture]]
