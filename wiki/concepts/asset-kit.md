---
type: concept
tags: [map, workflow, architecture]
aliases: [Asset kit, Kit, Blender kit, Box kit, Modular assets, KitData, Lantern Court, Kit.tree, Tree composer, Kit.build]
updated: 2026-12-14
reviewed: true
---
# Asset kit

The reusable pieces every map is built from. The world is built mainly from the Lantern Court library, which lives in the Studio place; its forest trees are composed from its tree parts by `Kit.tree`. The box kit, defined in a Blender script, holds the [[mission-gate]], the lobby's new pieces (market stall and goods, spawn sigil, curb) and the [[training-ground]], and its props, fences, crystals and cliffs dress the [[lobby]]. Since 2026-12-07 `Kit` puts the stud texture on every piece of both. A third source, the owner's bought map pack, supplies the lobby's water, bridge, paths, gate stairs and three trees; its licence keeps it out of the repo ([[studded-map-pack]]). Mesh assets made from reference images with the `blender-image-to-3d` skill have their own folders in `assets/models/`. The first is the [[star-staff]], which is not in the game.

## Current design

**Wand models**. The five [[wand-upgrades]] are a separate mesh library built through `kit.py -- --only wands`. Their shafts, wraps, fittings and crystals are editable meshes. The output is a Blender scene and five individually assembled GLBs with packed textures. In Studio, `studio/build_wands.luau` rebuilds the rigged templates in `ServerStorage.Spellsmith.Wands` from five approved model IDs. The map builder places these on the Wands & Staffs rack when the library is present. This target writes its own files and leaves map KitData alone.

The five [[wizard-staffs]] build with `kit.py -- --only staffs`. Their scene, per-staff animated GLBs and packed material maps have their own output paths. The review sheet is `previews/staffs.jpg`. The target also writes the Studio material and pivot manifest at `src/ServerStorage/Spellsmith/StaffImportData.luau`. Sync the scripts, then run `studio/build_staffs.luau` in Edit mode to rebuild the templates and the back-wall display inside the Wands & Staffs. The map builder selects the taller `wand_market_stall` shell for this merchant. The shop model is still named `market_stall` in the place.

**Forest Path enemies.** Run `kit.py -- --only enemies` in Blender to rebuild `assets/kit/spellsmith_enemies.blend`. The four named collections share the design scale of half a Blender unit per stud. Individual GLBs, a scale lineup and front and back review sheets are generated in `assets/kit/enemies/build/`. The same target builds one Studio GLB per enemy and the joint and finish manifest in `EnemyImportData`. After syncing scripts, `studio/build_enemies.luau` installs the four rigs in `ServerStorage.Spellsmith.EnemyModels`. [[animated-forest-path-enemies-2026-12-08]] describes the runtime motion. [[forest-path-enemy-models-2026-12-08]] records the models and their Studio status.

**Lantern Court library**

In Studio, open `ServerStorage.Spellsmith.LanternCourt`. Copy a model from `Parts` or `Assemblies` into `Workspace.Map` to place it by hand. Map scripts build the same models with `Kit.build`. Each template has a `KitId` attribute and a `SnapGuide` attribute giving its pivot and sockets in Roblox coordinates. For example, `Kit.build("lc_tile_meadow", CFrame.new(4, 0, 4))` returns a meadow tile with its top at y = 0. Options: `scale` multiplies all dimensions; `tint` sets one flat colour on the whole model (it turns on `UsePartColor`, so the baked colours are lost). The Blender palette is baked into the solid geometry. With `Kit.studs` on (the default since 2026-12-07), `Kit.build` makes every part of the copy that is not Neon SmoothPlastic with the "Studs" MaterialVariant ([[art-style]]), except for three greenery templates listed in `NO_STUDS` in `init.luau`: `lc_grass_meadow_tuft`, `lc_bloom_fallen_petals` and `lc_ivy_coping_spill`.

| Lantern Court contents | Count |
|---|---:|
| Individual modules across seven families | 55 |
| Architectural and paving examples | 6 |
| Assembled trees (broken in the place, see below) | 8 |
| Complete courtyard | 1 |

Tile pivots sit at walking height. Centers are 8 studs apart, with the original 1.28-stud plate depth. Walls and railings share posts at 32-stud intervals. Bays run along local +X. Each stair lane spans 8 studs and climbs 8 studs over 16 studs along local −Z. Its five treads rise 1.6 studs each. Set the landing's front-left bottom pivot at the far end of the lane.

**Ground tiles and transitions**

Three materials: meadow, loam and paver (plus variants: meadow verge, gravelly loam, fractured paver). Every pair has four transition tiles: `lc_<first>_<second>_corner`, `_edge`, `_diagonal` and `_inset` (pairs meadow–loam, loam–paver, meadow–paver). A transition tile's mask has one bit per corner that holds the second material: SW = 1, SE = 2, NE = 4, NW = 8, with north at -Z. Unturned, corner is mask 1, edge 3, diagonal 5 and inset 14. Turning a tile +90 degrees of yaw moves each corner one step, SW to SE to NE to NW. So a map gives each tile corner a material and picks the tile and turn from the mask; `studio/build_map.luau` does this. A tile with all three materials cannot be drawn; the map draws its meadow as loam. Checked on a top-down capture on 2026-12-07.

**Trees: `Kit.tree(kind, cframe, opts)`**

The library's eight assembled trees (`lc_round_oak`, `lc_tiered_evergreen`, `lc_trailing_willow`, `lc_blossom_tree`, `lc_columnar_tree`, `lc_split_crown`, `lc_spreading_crown`, `lc_three_crown_topiary`) and `lc_path_and_plaza` are broken in the place: every piece sits at the origin. `Kit.tree` in `src/ServerStorage/Spellsmith/Kit/init.luau` composes trees from the tree parts instead, using the sockets in their SnapGuides.

| Kind | Built from | Height at scale 1 |
|---|---|---|
| `oak` | rooted base, 2 trunk extensions, broad fork, 8 oak lobes (main, both fork tips, a top lobe, a ring of 4), one long arm with a leaf bough | about 40 |
| `tall_oak` | as the oak with 3 extensions and a second long arm lower on the other side | about 44 |
| `spruce` | rooted base, 4 extensions, 7 stacked leaf skirts from y = 9 (scale 2.1 down to 0.66), a bud | about 38 |
| `young` | rooted base, fork, a leaf crown, two leaf offsets, a bud | about 24 |
| `blossom` | rooted base, 1 extension, broad fork, bloom crowns (1.35 times the oak lobe layout), a bloom bough | about 37 |

- Options: `scale` (uniform), `seed` (picks the quarter-turns of the leaf masses and ring offsets, so the same seed gives the same tree), `leafColor` (a flat tint on every leaf mass, used for frost).
- Leaf masses are turned only in quarter-turns relative to the trunk, which keeps the canopy grain aligned; the whole tree can turn freely.
- Leaves never collide and are ignored by raycasts; trunk and branches keep the library's collision.
- Sockets used: next trunk piece at y 9.44 on the rooted base, +4.8 per extension; fork centre at y 5.12, fork leaf sockets (5.20, 5.44, 0.096) and (-4.48, 5.04, -0.096), broad fork (7.04, 5.44, 0.096) and (-6, 5.04, -0.096); long arm's outer socket (6.8, 6, 0.096) from its inner elbow.
- The willow's hanging fronds looked like sticks when composed, so there is no willow kind.
- With `Kit.studs` on, every part of a composed tree, leaves included, gets the stud texture.

**Box kit libraries in the place**: two folders beside Lantern Court hold box-kit assets as Models to copy by hand, each with a `Parts` and an `Assemblies` subfolder:

| Folder | Parts | Assemblies | Parts in all |
|---|---|---|---:|
| `ServerStorage.Spellsmith.MissionGate` ([[mission-gate]]) | the eight gate pieces | `mission_gate` | 919 |
| `ServerStorage.Spellsmith.TrainingGround` ([[training-ground]]) | `training_floor`, `training_post`, `training_rails`, `training_dummy`, `training_flower`, `training_flower_lilac` (the daisy recoloured), `training_tuft` | `training_ground`, `training_ring` | 940 |

Unlike Lantern Court they are generated: `studio/build_kit_libraries.luau` rebuilds both from Kit and KitData, replacing the folders, so they can be recreated from the repo. Each model's `KitAsset` attribute names its asset and its pivot is the ground point under it.

**Map pack library**: `ServerStorage.Spellsmith.StuddedPack` holds 14 pieces of the owner's "1000+ Studded Map Pack" by @EmperorDrJack, each with its creator credit. It is not generated from the repo and must never be put in it: the pack's licence forbids redistribution. `studio/build_map.luau` places its pieces with `packAt`, not `Kit.build`, and changes them only in the built copy ([[studded-map-pack]]).

**Where Lantern Court lives**: in the Studio place only (`ServerStorage.Spellsmith.LanternCourt`, 70 templates, 857 parts, no scripts). The place is the copy that moves between machines: it has been published to Roblox, and the Windows PC opened it from the cloud on 2026-12-07. The library is not in git. Its Rojo source folder, `assets/kit/lantern_court/` (`default.project.json` plus `solids/`), exists only on the machine it was made on and is ignored by git. The repo's Rojo project marks `ServerStorage.Spellsmith` with `$ignoreUnknownInstances`, so a Rojo sync leaves the library alone; `studio/import_scripts.luau` only touches scripts, so it does too.

**Box kit pipeline** (the original kit, the mission gate, the lobby pieces and the training ground)

1. `assets/kit/kit.py` defines each asset as a list of parts (size, position, rotation, palette colour, flags), in Roblox units and axes. Assets can reuse other assets (`use(...)`), so composed trees are made of the trunk, branch and leaf modules. A part is a block, a cylinder (along local X), a ball, a wedge or a corner wedge, matching Roblox's part shapes: a wedge's slope rises towards its local +Z, and a corner wedge's apex is over its +X −Z corner (both measured in Studio by raycasting on 2026-12-07). Helpers build common forms from them: `tri` (a wedge from a right triangle), `star` (a four-point star from eight wedges), `pyramid` (four corner wedges), `crystal`, `bricks` (staggered blocks filling a box) and `ring` (arch voussoirs). A part can carry text for its front face (`text`), drawn in Roblox as a SurfaceGui. For the training ground's lawn, `disc_cell` cuts a square along a circle (blocks and one flat wedge) and `octagon_prism` makes the dummy's head; `star` takes a second radius for taller upper and lower tips.
2. Running it in headless Blender writes three things:
   - `assets/kit/spellsmith_kit.blend`: one scene per category, one collection per asset, for looking around in 3D. Regenerated, not committed.
   - `assets/kit/previews/*.jpg`: labelled review sheets (tiles, trees, fences, props, structures, `gate.jpg`, laid out like the owner's asset sheet: hero, front, side and top views, then the pieces, `lobby.jpg`, and `training.jpg`, laid out like the gate's: a hero view as on the owner's image, top and front views, then the pieces). Committed.
   - `src/ServerStorage/Spellsmith/Kit/KitData/`: the same boxes for Roblox: `init.luau` holds the palette and merges one child module per category (`tiles.luau`, `trees.luau`, `gate.luau`, `training.luau` and so on), each as JSON. Studio refuses a script source of 200,000 characters or more, so the script splits a category that would pass it into more modules (`training.luau` and `training_2.luau` since 2026-12-12) and checks every file against the limit. It writes them with LF line ends on every system, as Studio holds them (on Windows a run wrote CRLF until 2026-12-12, and the place no longer matched `src/` byte for byte). Committed, never edited by hand.
3. In Studio, `Kit.build(name, cframe, { scale, colors, text })` (in `src/ServerStorage/Spellsmith/Kit/init.luau`) turns an asset into a Model of anchored Parts ([[art-style]]). `text` replaces the text of every part that has one, such as the mission gate's plate and the market stall's sign. Parts are SmoothPlastic, or Neon where the kit marks them glowing; with `Kit.studs = true` (since 2026-12-07) every part marked `st` that does not glow gets the "Studs" MaterialVariant, which `studio/build_map.luau` creates. Since 2026-12-07 that includes the gate's stone.
4. Map scripts place them with `Kit.build`. Since 2026-12-07 the lobby does ([[lobby]]).

**Stud texture images**: the world's studs use the Resurface plugin's classic Studs maps, set in `studio/build_map.luau` ([[art-style]]). `assets/kit/stud_texture.py` (Python with Pillow), which drew the first, round stud images into the git-ignored `assets/kit/studs/`, is kept as the fallback and is not in use. To use drawn images again: edit the script, run `python assets/kit/stud_texture.py`, upload the three images through Studio, and put the new ids and `StudsPerTile` 2 in `studio/build_map.luau`.

Command, run from the repo root. On macOS:

```
/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python assets/kit/kit.py
```

On Windows, in PowerShell, with the installed version number in the path:

```
& "C:\Program Files\Blender Foundation\Blender <version>\blender.exe" -b --factory-startup --python assets/kit/kit.py
```

The Windows PC has Blender 5.3 from Steam, at `C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe`; the script ran there on 2026-12-07 (about 10 s for the gate sheet).

Add `-- --no-render` to skip the sheets, or `-- --only gate` (a comma-separated list of categories) to render only those sheets. A box-kit build writes KitData in full. Selecting only the wands, staffs or both mesh libraries skips KitData.

**Box kit asset list** (version 7, 108 assets, 3,220 parts)

| Category | Assets |
|---|---|
| Tiles (22) | tile_grass, tile_dirt, tile_stone, tile_snow; variants tile_grass_tufts, tile_grass_pebbles, tile_stone_cracked, tile_stone_pebbles, tile_stone_rune, tile_dirt_pebbles, tile_dirt_worn; edges tile_edge_grass_stone, _grass_dirt, _dirt_stone, _grass_snow, _snow_stone, _snow_dirt; corners tile_corner_grass_stone, _grass_dirt, _dirt_stone; tile_mixed_grass_dirt, tile_mixed_grass_stone |
| Trees (28) | modules: trunk_short, trunk_tall, trunk_thick, base_stone, base_grass, base_moss, branch_left, branch_right, branch_fork, leaf_small, leaf_medium, leaf_large, leaf_slab, leaf_cluster_a, leaf_cluster_b; composed: tree_oak, tree_tall, tree_wide, tree_pine, tree_twin, tree_willow, tree_bushy, tree_blossom (10 to 16 studs; scaled up as younger forest trees); forest giants: tree_giant_oak (40, canopy from 22), tree_giant_pine (40), tree_ancient (34, trunk 8 wide, canopy 34 wide); tree_backdrop (4 parts, for far away); sapling (about 7) |
| Fences (4) | fence_post, fence_post_lantern, fence_post_banner, fence_segment (8 studs between post centres) |
| Props (19) | lantern_post, crystal_cluster, crystal_cluster_large, rock_small, rock_large, mushroom, mushroom_cluster, crate, crate_stack, grass_tuft, flower, flower_patch, bush, log; forest floor: fern, stump, log_large (16 long), boulder, forest_floor_patch |
| Structures (7) | gate_arch (with a part named Portal), forge_altar (parts named Anvil and Gem), cliff_low, cliff_mid, cliff_high, ruin_pillar, ruin_wall |
| Mission gate (9) | pieces: gate_stairs, gate_stringer, gate_pillar, gate_portal (parts named Portal and Swirl), gate_sign_arch (plate part named Sign, with text), gate_banner, gate_crystals, gate_platform; assembled: mission_gate (500 parts). Sizes and layout on [[mission-gate]] |
| Lobby (19) | market_stall (18.2 × 13.0 × 9.1, 130 parts: a counter 14.1 long that fills the space between the front posts, its top at 3.6; on its front a dark kickboard, a gold band under the top and three framed light-wood panels: the outer two dark plank insets with gold rivets in the frame's corners, the middle one a purple inset with a gold diamond medallion, a lilac diamond and a gold star; shelves on a back board; front posts 12.6 tall with caps, rising through the awning to the sign, and back posts 10.4 tall, carrying a sloped purple and white striped awning whose valance ends in a point under each stripe; a purple sign board in a gold frame hung on the front posts' faces (part named Sign, with text, 9.9 to 12.5 up), with a gold star in each end diamond, at x ±6.25; two hanging lanterns); wand_market_stall (18.25 × 16.0 × 9.1, 138 parts) shares the counter footprint and carries a raised awning and eight matching strips on the back wall; stall_goods_spells (76 parts: books on the shelves, a stack, an open book, three potions); stall_goods_wands (39 original parts including the rack, six placeholder wands and boxes, with the five [[wand-upgrades]] displayed when the Studio library is installed); spawn_sigil (12 across, 72 parts: a gold ring of radius 5.65, an inner ring, a four-point star and four dots, flat on the ground); curb (8 long, 1.2 high, 1.6 deep); curb_diagonal (11.3 long, across a tile corner to corner); lobby_wall (16 × 9.8 × 2.8, 28 parts: a dark plinth 1.2 high and 2.8 deep, a body 1.8 thick of bricks about 4 long in three warm concrete shades (the gate's stone shades until 2026-12-11), a light coping); lobby_wall_pier (4 × 12.9 × 4, 12 parts: a dark base, four stone courses, a gold band, a light cap, a stone pyramid with a gold ball); lobby_wall_high (16 × 19.8 × 2.8, 58 parts: the same wall with bricks up to 19, for behind the gate); lobby_wall_pier_high (4 × 22.9 × 4, 18 parts: the same pier with more courses and a second gold band at 8.9, level with the low pier's); cape_podium (since 2026-12-13, 23.6 × 15 × 14.8, 197 parts: a warm concrete platform in two levels, a low front row 0.9 up and a raised back terrace 2.3 up with a step at each end, gold bands along their front edges and a purple strip along each row; ten pedestals 4.6 apart, five on each row, each with a gold-framed name plate and a purple top plate named `Stand_<cape id>` with a gold star; a purple sign "Wizard Capes" in a gold frame high on two piers behind; [[wizard-capes]]; three stands in one row, 14 across, until the same day; not placed since 2026-12-14). Since 2026-12-14 the Cape Hall's pieces, in the lobby wall's warm concrete and gold, only their crystals glowing: hall_stand (4.4 × 10.0 × 4.4, 33 parts: a stepped plinth with a gold band, a name plate on its front with the cape's text, a purple top plate named `Stand` with a gold star 2.8 up, and behind it a purple banner between two gold posts 10 tall); hall_stand_fancy (59 parts: the same with two glowing crystals at each front corner and gold balls on the posts, tiers XI to XX); hall_arch (36.8 × 18.8 × 4.8, 67 parts: two piers 32 apart in the wall's courses with banners, a beam, a purple sign "Hall of Capes" between gold bars and stars); rebirth_altar (16 × 16 × 17.3, 131 parts: a round dais of three gold-rimmed steps, four crystal clusters, a pedestal with a gold bowl named `AltarCore`, two piers behind with a purple sign "Rebirth Altar" and banners); leaderboard (15.6 × 22.8 × 3.2, 20 parts: a dark screen named `Screen` 12.2 × 15.8 in a concrete and gold frame on a plinth, a gold star on top); shop_plinth (4.2 × 2.4 × 4.2, 13 parts: a stepped octagon with a gold band and a purple top plate named `Display`, a small crystal at its front); hall_carpet (16 × 7, 5 parts: a purple runner with gold borders, flat on the floor). `CapeHall.luau` places them ([[lobby]]). Their front is −Z. The curbs are no longer placed: the spawn circle became loam without one ([[lobby]]) |
| Training ground (14) | pieces: training_floor (the checkered lawn, 34.6 across, 164 parts), training_post, training_rails, training_dummy (5.3 tall), training_flower, training_tuft, training_floor_square and training_rails_square (2026-12-11), training_floor_long and training_rails_long (2026-12-12); assembled: training_ring (no dummy, 349 parts), training_ground (371 parts), training_square (476) and training_long (no dummy, 69 × 45, 644 parts). Sizes and layout on [[training-ground]]. The lobby places four training_long, and `EnemyService` builds training_dummy as the game's dummies |

The sheets also show preview-only examples (a tiled path, a fence run and corner, tree sizes) and a 5.5-stud player figure on every sheet for scale; none of them is exported. Sizes are listed on [[art-style]].

**Conventions**

- Origin is the ground point under the asset; tiles' origin is the centre of their top face.
- An asset's front is its -Z side (Roblox LookVector): banners, lanterns and the forge face that way.
- Edge tiles put their first material on -X and the second on +X; rotate to fit. Corner tiles put the second material in the +X +Z quarter.
- Any asset scales uniformly (`scale`), and any palette colour can be swapped per placement (`colors = { crystal = "ice" }`, `{ leaf = "blossom" }`).
- Foliage colours make a part non-colliding and invisible to raycasts automatically (`FOLIAGE` in `kit.py`); root flares on giant trees are decoration too.

**Changing or adding an asset**

1. Edit or add its definition in `assets/kit/kit.py`; reuse existing parts where possible.
2. Re-run the command above and look at the sheet it lands on.
3. Load `src/` into Studio (`studio/import_scripts.luau` with `tools/studio_bridge.py`), then re-run the map script, and `studio/build_kit_libraries.luau` if a gate or training ground piece changed.
4. Update this page's asset list and log the change.

**Agent skills for making assets**

These are Claude Code skills installed for the owner's user on the Windows PC (`C:\Users\pc\.claude\skills\`), not files in the repo. Another PC or agent tool does not have them unless they are installed there too.

| Skill | What it does | Source |
|---|---|---|
| `blender-image-to-3d` | Builds a game asset in headless Blender from reference images, in gated phases (brief, calibration, blockout, forms, topology, UVs and baking, rig, secondary motion, animation, export with a manifest and reimport). Each gate compares a render against the reference by silhouette overlap and proportions. Exports GLB or FBX meshes | github.com/yorusd1/yoruskills, `skills/blender-image-to-3d`, MIT, installed 2026-12-08 |
| `mecha-forge` | Builds modular robots from interchangeable parts in headless Blender | Installed before 2026-12-08 |

`blender-image-to-3d` makes meshes, while the box kit makes Parts from box lists. Using its output in the game needs the open question on mesh assets settled first ([[open-questions]]). Its defaults (Unity, 1 unit = 1 m) must be replaced in each brief by Roblox and the kit's scale.

It was written for Blender up to 5.2. On 2026-12-08 it ran on this PC's 5.3 without changes, with one problem: its render scripts write a relative `--out` path from the drive root, so give them absolute paths.

**Mesh assets: `assets/models/`**

Each asset made with the skill has its own folder, `assets/models/<asset>/`. The folder holds:

- the brief, `asset-brief.md`;
- the build scripts, in `build/`;
- a review sheet, `preview.jpg`.

Each asset's numbered build scripts are its source, as `kit.py` is for the box kit. The `.blend` master, `ref/` (made from `raw/` by a script), `review/`, `textures/` (generated by the material script) and `exports/` (the GLB) are working files rebuilt by the scripts and are ignored by git.

| Asset | Page | Meshes | Triangles | In the game |
|---|---|---:|---:|---|
| `WP_StarStaff` | [[star-staff]] | 9 | 6,052 | No: not imported into Studio |
| `AR_WandsStaffsStall` | [[wands-staffs-market-stall]] | 11 | 25,332 | No: built in headless Blender, ready for Studio import |
| `mission2_enemies` | [[mission-2-enemies]] | 4 (one skinned mesh each) | 6,790 to 17,459 | Yes: Mission 2's Venom Spitter, Spore Shaman, Mire Brute and Mycelium Overlord |
| `mission3_enemies` | [[mission-3-enemies]] | 4 (one skinned mesh each) | 6,788 to 18,915 | Yes: Mission 3's Crystal Crawler, Spore Stalker, Crystal-Wing Bat and Crystalline Spore Behemoth |
| `capes` | [[wizard-capes]] | 20 (one skinned mesh each; ten until 2026-12-14), and 6 props | 6,312 to 18,440 | Yes: the twenty capes, tier I to XX, worn and in the lobby's Cape Hall (the podium until 2026-12-14); the props (stars, gears, shards, a dial, clock hands) move round the higher ones |

`mission2_enemies` is not made with the skill: it turns models the owner made elsewhere (Tripo, about 5 million triangles each) into rigged enemies, with `build.py` (decimate, glow mask, armature, weights, GLB), `upload.py`, `write_data.py` and its numbers in `specs.py`; its `build/` folder is ignored ([[mission-2-enemies]]). `mission3_enemies` (since 2026-12-13) runs the same scripts with its own `specs.py` ([[mission-3-enemies]]).

`capes` is not made with the skill either: the twenty capes are made from code (five of the first ten after the owner's concept image, described in `raw/2026-12-13-feedback-ten-capes.md`; tiers XI to XX on 2026-12-14, [[feedback-2026-12-14-capes-progression-monetization]]), and `props.py` makes their moving parts. `paint.py` (system Python, Pillow) paints each design's textures; `build.py` (headless Blender) builds the sheet, its extras, the bones and the weights from `specs.py` and exports a skinned GLB; `upload.py` and `write_data.py` follow the enemies' steps; `studio/build_capes.luau` assembles them in Studio. Its `build/` folder is ignored; `preview.jpg` is committed ([[wizard-capes]]).

## Decisions

- **2026-12-07 — Assets are authored in headless Blender as box lists.** *Why:* the owner asked for reusable assets made with headless Blender that can be reviewed and edited; box lists render in Blender and build in Roblox from the same data. *Instead of:* modelling meshes and uploading them ([[art-style]]).
- **2026-12-07 — The Python script is the single source of truth.** *Why:* text that agents and people can diff, review and regenerate. *Instead of:* treating the .blend as the source, which is binary and cannot be reviewed in git. *Consequence:* hand edits in the .blend are not read back; port them into the script.
- **2026-12-07 — Commit preview sheets and KitData; do not commit the .blend.** *Why:* the sheets are how assets are reviewed; the .blend can be regenerated in seconds and would bloat history.
- **2026-12-07 — Modules plus composed variants, as in the references.** Trees are built from trunk, branch and leaf modules; fences from posts and segments; tiles from 2-stud cells. *Why:* the owner's references show modular kits meant to be combined for variety.
- **2026-12-07 — The Kit module lives in ServerStorage.** *Why:* only the map builder needs it, so clients never download it.
- **2026-12-07 — Version 2: forest giants, undergrowth, and human-scale props.** *Why:* the owner wanted a deep forest with large trees and sensible sizes ([[feedback-2026-12-07-deep-forest]]). Giants are their own designs with tall clear trunks, root flares and thick limbs, *instead of* scaling up the small trees, whose short trunks look wrong when large.
- **2026-12-07 — A player figure on every preview sheet.** *Why:* so scale can be judged at a glance.
- **2026-12-07 — Map scripts require a copy of the Kit module.** Studio caches a module's first result for the whole edit session, so a freshly imported KitData was ignored until the copy was used.

- **2026-12-07 — Studio-made asset libraries live in the place, not in git.** Owner's instruction: "Don't push assets, those are stored inside roblox studio." Lantern Court's Rojo files were removed from the commit before it was pushed and are now ignored. *Consequence:* the repo cannot rebuild Lantern Court; the place must be saved to Roblox to move between PCs.
- **2026-12-07 — Add Lantern Court beside the original kit.** Templates share the existing tile grid and build API. Native solids preserve the approved Blender bevels, canopy colors, and eleven-lobe oak. Keeping stored templates in ServerStorage makes examples available for map construction.
- **2026-12-07 — Forest trees are composed from Lantern Court parts by `Kit.tree`.** *Why:* the library's assembled trees are broken in the place (every piece at the origin), and a composer gives every tree its own variation from a seed. *Instead of:* repairing the eight assemblies by hand in Studio, which is still possible.
- **2026-12-07 — Studs off for the box kit (`Kit.studs = false`).** *Why:* the owner paused the stud style ([[feedback-2026-12-07-explorable-forest]]). The flag keeps the way back open. Superseded on 2026-12-07 by "Studs on every piece through a MaterialVariant" below.
- **2026-12-07 — Version 3: the mission gate, wedges, corner wedges and text.** The owner's gate sheet needed sloped and pointed forms (stair side walls, plate ends, stars, crystal tips, leaves, banner tails) and a name on the plate. Wedges and corner wedges are Roblox's own part shapes, so the kit stays Parts; text is a SurfaceGui set per placement. *Why:* the owner asked for the exact gate, built from its parts ([[art-reference-mission-gate-2026-12-07]], [[mission-gate]]). *Instead of:* uploading meshes, or approximating slopes with stepped blocks.
- **2026-12-07 — Render only some sheets with `--only`.** *Why:* rendering one sheet while iterating on one asset takes seconds instead of all six.
- **2026-12-07 — Transition tiles are picked from corner masks.** *Why:* the library's tiles are made for it (SnapGuide: "second color corner mask … in SW, SE, NE, NW bit order"), and a corner grid gives smooth trail and plaza edges with no hand placement.
- **2026-12-07 — Version 4: the lobby pieces, in the box kit.** The market stall and both sets of goods, the spawn sigil and the curb, on a new `lobby` sheet. *Why:* the lobby needed them ([[lobby-layout-plan]]), and the box kit is the kit this PC can author; Lantern Court's Blender source is not here. *Instead of:* new Lantern Court pieces, as the plan first proposed.
- **2026-12-07 — Version 5: the training ground, in the box kit.** Six pieces and two assemblies on a new `training` sheet drawn like the gate's. *Why:* the owner asked for the training ground from their image, in headless Blender ([[art-reference-training-ground-2026-12-07]], [[training-ground]]). *Instead of:* the existing fence pieces, which look different, or Lantern Court pieces, whose Blender source is not on this PC.
- **2026-12-07 — KitData is one module per category.** `kit.py` writes `KitData/` (an `init.luau` with the palette that merges a module per category) instead of one `KitData.luau`. *Why:* with the training ground KitData was 293,631 characters, and Studio refuses to set a script source of 200,000 or more (the old file was already 198,201); the largest module is now the gate's, about 101,000. `Kit` still reads `KitData` as one table, so nothing else changed. *Instead of:* shortening the JSON (it would soon pass the limit again) or storing the data outside scripts.
- **2026-12-12 — A category too big for one module is split.** `export_luau` starts another module (`training_2.luau`) when the next asset would take a category's module past the limit, and writes LF line ends. *Why:* the long training ground took `training.luau` past 200,000 characters; `KitData/init.luau` already merges every child module. *Instead of:* dropping `training_square`, which the lobby no longer places but is part of the kit.
- **2026-12-07 — One script builds every box-kit library.** `studio/build_kit_libraries.luau` replaces `build_gate_library.luau` and builds `MissionGate` and `TrainingGround` from one list. *Why:* the owner asked for the training ground in the place's assets as with the gate; one list keeps the folders alike. *Instead of:* a second script per library.
- **2026-12-07 — Studs on every piece through a MaterialVariant.** `Kit.studs = true`; `Kit.build` and `Kit.tree` put the "Studs" variant on every non-Neon part of Lantern Court copies, composed trees and box-kit parts, except three thin greenery templates (`NO_STUDS`). The gate's stone, which had been kept smooth, gets it too. *Why:* the owner asked for a stud texture as in the reference ([[feedback-2026-12-07-lobby-decisions]], [[art-style]]). Doing it in `Kit` reaches every map from one place and leaves the library's templates untouched. *Instead of:* changing the templates in the place by hand, which only the place would hold.
- **2026-12-07 — A third source: the owner's bought map pack, kept only in the place.** 14 pieces are in `ServerStorage.Spellsmith.StuddedPack`, placed by `studio/build_map.luau` ([[studded-map-pack]]). *Why:* the owner bought the pack and asked for its pieces in the lobby ([[feedback-2026-12-07-map-pack-lobby]]); its licence forbids sharing them, so unlike the box kit they cannot be rebuilt from the repo. *Instead of:* modelling water, a bridge and stairs in `kit.py`.
- **2026-12-07 — Version 6: the lobby wall and a tidier market stall.** Two new pieces on the `lobby` sheet, `lobby_wall` and `lobby_wall_pier`, and a reworked `market_stall`: its counter fills the space between the front posts, the front posts rise through the awning and carry the sign (which had stood on posts of its own), and the valance ends in points. *Why:* the owner asked for a "nice and clean" wall round the lobby that players cannot jump over, and found parts of the stalls out of line ([[feedback-2026-12-07-lobby-wall-and-casting]], [[lobby]]). The wall uses the gate's stone and gold so the lobby's stonework reads as one set. *Instead of:* Lantern Court's garden parapet, lower than a jump.
- **2026-12-08 — Version 7: a high wall for behind the gate.** Two new pieces on the `lobby` sheet, `lobby_wall_high` (19.8 high) and `lobby_wall_pier_high` (22.9), made by the same functions as the low wall with a higher top (`WALL_TOP_HIGH`). *Why:* the owner could see Mission 1 from behind the gate ([[feedback-2026-12-08-training-ground-portal-wall]], [[lobby]]). The same bricks, bands and caps keep it one set with the low wall, and the high pier's extra band at 8.9 lines up with the low pier's. *Instead of:* the low wall scaled up, which would make its bricks and studs twice the size of the rest.
- **2026-12-08 — A smooth gate plate and smooth banners; a nicer stall front.** `gate_sign_arch` builds the plate's frame, ends and panel without studs, and `lc_banner_north_star` joins `NO_STUDS` in `Kit`. On `market_stall` the sign's stars sit in its end diamonds, and the counter's three plain panels and star became framed panels over a kickboard, under a gold band, with a medallion in the middle. Kept in version 7. The owner: "Remove stud texture from mission 1 table and from all flags", the stars "are not in those diamond places", and the counter front "could looks nicer" ([[feedback-2026-12-08-smooth-plates-markets-salesmen]]). *Why:* the owner's requests; studs on a sign or on cloth read as bricks. The placed copies in the place were patched to match without a rebuild ([[lobby]]). *Instead of:* turning the whole gate smooth; or a new version number for a change to existing pieces.
- **2026-12-08 — Install the `blender-image-to-3d` skill.** The owner asked for the skill from github.com/yorusd1/yoruskills. It was installed for the owner's user after its scripts were read (Blender, standard Python, Pillow and numpy only; no network calls; writes only to the paths given). *Why:* to turn reference images into 3D assets through measured, render-checked steps. *Not decided:* whether its mesh output may enter the game, which the 2026-12-07 box-list decision ruled out for the kit ([[open-questions]]). *Instead of:* writing such a pipeline into `kit.py`.
- **2026-12-08 — Mesh assets live in `assets/models/<asset>/`, with the scripts as their source.** The first is the [[star-staff]]. Its build scripts, brief and preview sheet are committed. The `.blend`, `ref/`, `review/` and the GLB in `exports/` are ignored and rebuilt by the scripts. *Why:* this follows the box kit's rule that the script is the source, and it keeps binaries out of history. *Instead of:* putting meshes in `assets/kit/` beside the box lists, or committing the GLB.

- The box kit and Lantern Court have no waterfall, water, bridge or cliff-top pieces; the lobby uses the map pack's, and Mission 1 has no water yet (the scene reference has waterfalls). See [[open-questions]].
- No snow or ice tiles: the frost glade has meadow underfoot ([[mission-1-forest-path]]).
- The eight assembled trees and `lc_path_and_plaza` are broken in the place; repair or delete them. See [[open-questions]].
- Lantern Court lives in one place's ServerStorage, but the lobby and each mission are to be separate places ([[level-structure]]). Publishing the library as a Roblox package would let every place share one copy and its updates.

- **2026-12-08 — Generate the five wand meshes as their own library.** The kit entry point builds named assemblies with UVs, per-piece pivots and idle tracks ([[wand-upgrades]]). *Why:* the leather wrap, tapered prongs and independently floating stones need mesh geometry and animation. *Instead of:* adding these held props to the map's box-part data.
- **2026-12-08 — Glass crystals round a glowing core, and a Glass material.** `crystal()` in `kit.py` now makes a glass prism and a pyramid tip in two shades (`crystal_shell`, `crystal_shell_dark`; `pyramid()` takes a second colour) round a Neon core 0.45 as wide, which reaches into the tip; `light=` puts a PointLight in the core. `gate_crystals` uses it, and `crystal_cluster` (and `crystal_cluster_large`, 1.8 times as big) is rebuilt from it: four crystals on a rock, pink, a light in the tallest (37 → 41 and 6 → 26 parts). Parts can now name a material (`mat="Glass"`, `"m"` in KitData); `Kit.build` sets it and gives such parts no studs and no shadow. The review sheet renders glass 55% transparent, closer to how Roblox shows it. The owner: "Those crystals should look more like crystals and not just glow max" ([[feedback-2026-12-08-clean-gate-wall-crystals]]). *Why:* Neon shows no shading, so the old crystals read as flat shapes. *Instead of:* half-transparent SmoothPlastic, which hid the core, tried in Studio side by side with Glass.

- **2026-12-08 — Give the staffs their own build target.** Keep the staff assemblies, grip pivots and texture maps together under the staffs target. *Why:* the new sheet depicts a distinct set of full-length props. *Instead of:* replacing the wand library.
- **2026-12-10 — Build `AR_WandsStaffsStall` under `assets/models/` and ignore generated `textures/`.** The owner supplied a three-view orthographic turnaround of the Wands & Staffs market stall ([[art-reference-wands-staffs-market-stall-2026-12-10]]). Built in headless Blender as 11 MeshParts (25,332 tris, 5.04 m / 18 studs) with 10 deterministically synthesized PBR textures packed into the GLB ([[wands-staffs-market-stall]]). `.gitignore` now also ignores `assets/models/*/textures/` alongside `ref/`, `review/` and `exports/`. *Why:* follows the mesh-asset rule that Python scripts are the source of truth and keeps binary textures out of git. *Instead of:* rewriting `wand_market_stall` as flat box primitives in `kit.py`.

- **2026-12-13 — The owner's own models become rigged enemies by script.** `assets/models/mission2_enemies/` keeps the steps from a source GLB to a skinned, glowing enemy as Python, the source GLBs outside the repo. *Why:* the scripts are the source, as for every asset; the source models are 150 MB each. *Instead of:* rigging by hand in a `.blend`, which could not be reviewed or rebuilt.
- **2026-12-13 — The wizard capes are made from code, the podium from the box kit.** `assets/models/capes/` paints and builds the three capes as Python with no reference image; `cape_podium` joins the `lobby` sheet. *Why:* the owner asked for three cape designs and a podium near the spawn ([[feedback-2026-12-13-wizard-capes-and-levitation]]); cloth that bends needs a skinned mesh, which the box kit cannot make, while the podium is stonework like the lobby's walls. *Instead of:* generated meshes, or a podium of Lantern Court pieces.
- **2026-12-14 — The Cape Hall's pieces join the lobby sheet.** `hall_stand` and `hall_stand_fancy`, `hall_arch`, `rebirth_altar`, `leaderboard`, `shop_plinth` and `hall_carpet`, in the lobby wall's concrete, gold and purple; `cape_podium` stays in the kit, unplaced. *Why:* the owner asked for a fancy line-up of twenty capes in the lobby ([[feedback-2026-12-14-capes-progression-monetization]]); stonework in the wall's set keeps the new wing one piece with the lobby, and the named parts (`Stand`, `AltarCore`, `Screen`, `Display`) tell the game where to float capes, the sigil, the boards and the shop's pictures. *Instead of:* Lantern Court pieces, or a hall of the map pack's.

## Related

[[art-style]] · [[mission-gate]] · [[training-ground]] · [[mission-1-forest-path]] · [[lobby]] · [[architecture]]
