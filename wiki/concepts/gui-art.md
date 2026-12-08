---
type: concept
tags: [ui, workflow]
aliases: [GUI art, UI art, UI art pipeline, fal.ai, UIAssets, Generated GUI images]
updated: 2026-12-08
reviewed: true
---
# GUI art

The art in the HUD and the Spell Forge window is generated images, not hand-drawn. It covers icons, runes, frames, buttons and the 27 spell preview pictures ([[hud-and-spellbook]]). They were made with fal.ai from crops of the owner's two GUI concepts ([[gui-concepts-2026-12-07]]), cut out and cleaned by script, and uploaded to Roblox. The scripts are in `tools/ui_art/`. The images themselves are not in git: they live on Roblox, and their asset ids are in `UIAssets.luau`.

## Current design

**What exists** (92 images: 86 uploaded to Roblox on 2026-12-07, six on 2026-12-08)

| Group | Names | Count |
|---|---|---|
| Runes | `rune_<id>` for all nine runes | 9 |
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
- **2026-12-07 — A painted preview for each of the 27 combinations.** *Why:* the concept's preview picture is the reward of forging; a generic picture per element would lose it. Adding a rune now means generating its combinations too.
- **2026-12-07 — Generated images stay out of git.** `assets/ui/` is git-ignored. *Why:* the repo holds no binary assets ([[architecture]]); the images live on Roblox and the scripts can remake them.

- **2026-12-08 — The coin and the arrow come from nano banana 2.1; the chevron is drawn.** The owner asked for fal.ai, "maybe nano banana 2.1 or openai's image generation" ([[feedback-2026-12-08-equipment-economy-tutorial]]). *Why the chevron is drawn:* a beam repeats its texture, and a generated image neither tiles nor has a clean transparent edge ([[onboarding]]).
- **2026-12-08 — The item reveal's sunburst is drawn too.** `fx_rays` is white on nothing. *Why:* it is shown twice, tinted gold and violet and turning, so it needs even rays around an exact centre and no colour of its own ([[item-reveal]]). *Instead of:* a generated picture of a sunburst.

- **2026-12-08 — Wallpapers are painted from screenshots of the game, without a player character.** *Why:* the loading screen should show the place the player is about to see, in the game's own look. Asked for "a small blocky toy wizard", the model drew a figure in the likeness of a branded toy, so both pictures were made again without anyone in them. *Instead of:* art invented from a text prompt alone.

## Open questions

- The play icon on Test Spell is slightly soft at large sizes.
- Previews must be generated for every new rune's combinations; nothing checks that a combination has one (a missing one shows no picture).

## Related

[[hud-and-spellbook]] · [[gui-concepts-2026-12-07]] · [[art-style]] · [[architecture]]
