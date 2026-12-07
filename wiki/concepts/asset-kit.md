---
type: concept
tags: [map, workflow, architecture]
aliases: [Asset kit, Kit, Blender kit, Modular assets, KitData]
updated: 2026-12-07
reviewed: true
---
# Asset kit

The reusable stud-style pieces every map is built from: ground tiles, modular trees, a wooden border, props and structures. They are defined once in a Blender script, reviewed as rendered sheets, and built in Roblox from Parts.

## Current design

**Lantern Court library**

In Studio, open `ServerStorage.Spellsmith.LanternCourt`. Copy a model from `Parts` or `Assemblies` into `Workspace.Map` to place it by hand. The same models are available to map scripts through `Kit.build`. Each template has a `KitId` attribute. For example, `Kit.build("lc_round_oak", CFrame.new(12, 0, 4))` returns the complete oak with its pivot at the base. The optional `scale` multiplies all dimensions. The Blender palette is baked into the solid geometry.

| Lantern Court contents | Count |
|---|---:|
| Individual modules across seven families | 55 |
| Architectural and paving examples | 6 |
| Assembled trees | 8 |
| Complete courtyard | 1 |

Tile pivots sit at walking height. Centers are 8 studs apart, with the original 1.28-stud plate depth. Walls and railings share posts at 32-stud intervals. Bays run along local +X. Each stair lane spans 8 studs and climbs 8 studs over 16 studs along local −Z. Its five treads rise 1.6 studs each. Set the landing's front-left bottom pivot at the far end of the lane. Each individual model has a `SnapGuide` attribute in Roblox coordinates.

**Where it lives**: in the Studio place only (`ServerStorage.Spellsmith.LanternCourt`, 70 templates, 857 parts, no scripts). The place file is the copy that moves between machines, so it must be saved to Roblox (or copied) to reach another PC. The library is not in git. Its Rojo source folder, `assets/kit/lantern_court/` (`default.project.json` plus `solids/`), exists only on the machine it was made on and is ignored by git. The repo's Rojo project marks `ServerStorage.Spellsmith` with `$ignoreUnknownInstances`, so a Rojo sync leaves the library alone; `studio/import_scripts.luau` only touches scripts, so it does too.

**Original stud-style kit pipeline**

1. `assets/kit/kit.py` defines each original stud-style asset as a list of boxes (size, position, rotation, palette colour, flags), in Roblox units and axes. Assets can reuse other assets (`use(...)`), so composed trees are made of the trunk, branch and leaf modules.
2. Running it in headless Blender writes three things:
   - `assets/kit/spellsmith_kit.blend`: one scene per category, one collection per asset, for looking around in 3D. Regenerated, not committed.
   - `assets/kit/previews/*.jpg`: labelled review sheets (tiles, trees, fences, props, structures). Committed.
   - `src/ServerStorage/Spellsmith/Kit/KitData.luau`: the same boxes as JSON for Roblox. Committed, never edited by hand.
3. In Studio, `Kit.build(name, cframe, { scale, colors })` (in `src/ServerStorage/Spellsmith/Kit/init.luau`) turns an asset into a Model of anchored Parts ([[art-style]]).
4. Map scripts such as `studio/build_map.luau` place assets with `Kit.build`.

Command:

```
/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python assets/kit/kit.py
```

Add `-- --no-render` to skip the sheets.

**Original stud-style asset list** (version 2, 80 assets, 742 parts)

| Category | Assets |
|---|---|
| Tiles (20) | tile_grass, tile_dirt, tile_stone, tile_snow; variants tile_grass_tufts, tile_grass_pebbles, tile_stone_cracked, tile_stone_pebbles, tile_stone_rune, tile_dirt_pebbles, tile_dirt_worn; edges tile_edge_grass_stone, _grass_dirt, _dirt_stone, _grass_snow, _snow_stone, _snow_dirt; corners tile_corner_grass_stone, _grass_dirt, _dirt_stone; tile_mixed_grass_dirt, tile_mixed_grass_stone |
| Trees (29) | modules: trunk_short, trunk_tall, trunk_thick, base_stone, base_grass, base_moss, branch_left, branch_right, branch_fork, leaf_small, leaf_medium, leaf_large, leaf_slab, leaf_cluster_a, leaf_cluster_b; composed: tree_oak, tree_tall, tree_wide, tree_pine, tree_twin, tree_willow, tree_bushy, tree_blossom (about 11 studs; scaled up as younger forest trees); forest giants: tree_giant_oak (38, canopy from 22), tree_giant_pine (40), tree_ancient (34, trunk 8 wide, canopy 34 wide); tree_backdrop (4 parts, for far away); sapling (about 7) |
| Fences (4) | fence_post, fence_post_lantern, fence_post_banner, fence_segment (8 studs between post centres) |
| Props (19) | lantern_post, crystal_cluster, crystal_cluster_large, rock_small, rock_large, mushroom, mushroom_cluster, crate, crate_stack, grass_tuft, flower, flower_patch, bush, log; forest floor: fern, stump, log_large (16 long), boulder, forest_floor_patch |
| Structures (7) | gate_arch (with a part named Portal), forge_altar (parts named Anvil and Gem), cliff_low, cliff_mid, cliff_high, ruin_pillar, ruin_wall |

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
3. Load `src/` into Studio (`studio/import_scripts.luau` with `tools/studio_bridge.py`), then re-run the map script.
4. Update this page's asset list and log the change.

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

## Open questions

- No waterfall, water, bridge or cliff-top pieces yet (the scene reference has waterfalls). See [[open-questions]].

## Related

[[art-style]] · [[mission-1-forest-path]] · [[lobby]] · [[architecture]]
