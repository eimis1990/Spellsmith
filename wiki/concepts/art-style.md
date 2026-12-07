---
type: concept
tags: [map, effects, workflow]
aliases: [Art style, Stud style, Palette, Colours, Look, Scale, Sizes]
updated: 2026-12-07
reviewed: true
---
# Art style

Spellsmith uses Roblox stud style: blocky, toy-like pieces with round studs on their top faces, bright saturated colours, and a lilac-purple and gold accent set. The look comes from the owner's four art references ([[art-references-2026-12-07]]).

## Current design

**Original stud-style kit**

- Every non-glowing part is `Plastic` with `TopSurface = Studs`. Roblox draws one stud per stud of surface, on Plastic only (tested: SmoothPlastic and Slate show no studs).
- Glowing parts (crystals, lanterns, runes, portals) are `Neon` and have no studs.
- Small decoration (grass blades, flowers, mushrooms, ferns, cracks, vines, banners) has no studs, no collision, and is ignored by raycasts, so it never blocks spells or aim.
- All foliage (every leaf, pine and blossom colour) has studs but no collision and is ignored by raycasts: players and the camera pass through leaves, and canopies never catch spells or the cursor. Trunks stay solid.
- The original 80 assets use native Roblox Parts.

**Lantern Court**

This additional library uses the Blender surfaces directly as native Studio solids. Warm lilac-gray stone, chestnut rails, purple pennants, gold trim and graduated greens carry across the pieces. Real bevels shape the edges. Foliage and small ornaments allow movement and raycasts through them. Flame and lantern cores use Neon. The oak has eleven staggered leaf lobes with broad faces and a narrow corner radius. Lantern Court surfaces are smooth, ready for a future stud-texture pass. See [[asset-kit]] for the stud measurements.

**Scale and grid**

| Rule | Value |
|---|---|
| Unit | 1 stud |
| Ground tile | 8 x 8 studs, 2 deep, top at y = 0 |
| Tile grid | Tile centres at 8k + 4 on both axes, so every map shares one grid |
| Transition cells | 2 x 2 studs inside a tile, so stepped edges line up with the studs |
| Ground height | Flat at y = 0 everywhere players and enemies walk (spell hit tests are 2D) |

**Sizes against the player** (a Roblox player is about 5.5 studs tall)

| Thing | Height in studs | Compared with the player |
|---|---|---|
| Grass tuft, flower | about 1 | ankle |
| Mushroom (cluster) | 1.25 (1.4) | shin |
| Fern | 1.4 to 2 | knee |
| Crate | 2.4 | waist |
| Bush | 2 to 4 | waist to shoulder |
| Fence post (rails at 1.4 and 3.6) | 5.5 | head |
| Sapling | 6 to 10 | head and above |
| Lantern post | 11.6 | twice the player |
| Younger trees (kit trees scaled 1.5 to 2.1) | 15 to 28 | under-storey |
| Forest giants | 38 to 52 (canopy from about 22) | the canopy overhead |
| Gate arch | 21 (opening 14) | monumental |

**Palette** (sampled from the references; source of truth is `PALETTE` in `assets/kit/kit.py`)

| Group | Colours (RGB) |
|---|---|
| Ground | grass 132,199,52 · grass_light 176,224,60 · grass_dark 92,156,34 · dirt 204,140,92 · stone 200,182,206 · snow 232,242,252 |
| Wood | wood 196,138,80 · wood_dark 146,96,56 · wood_light 224,170,112 · trunk 160,104,58 |
| Foliage | leaf 138,204,44 · leaf_light 186,226,40 · leaf_dark 100,168,28 · pine 84,152,56 · blossom 250,112,202 · moss 122,188,40 |
| Stone | rock 166,160,182 · cliff 150,132,176 · cliff_dark 116,100,146 · metal 110,108,124 |
| Accents | banner 126,58,172 · gold 244,190,52 · lantern_glow 255,206,96 · crystal 146,70,238 · ice 120,196,255 · portal 160,76,244 |
| Other | mushroom_red 226,62,58 · white 246,242,236 · flower_yellow 255,214,60 |

**Lighting** (set by `studio/build_map.luau`): late afternoon (clock 15.2), bright sun, green-tinted haze thick enough to fade the far end of a mission, faint sun rays, a light warm colour grade, clouds, mild bloom, depth of field off.

## Decisions

- **2026-12-07 — Stud style from the owner's references.** Blocky pieces, top studs, the references' colours. *Why:* the owner asked for stud style matching the four images.
- **2026-12-07 — Studs come from Roblox's Studs surface on Plastic parts.** *Why:* they cost nothing to render, need no textures or uploads, and look identical everywhere. *Instead of:* modelled studs on uploaded meshes, which would add geometry and an upload pipeline. *Trade-off:* parts in Roblox have sharp edges; the Blender previews show bevels.
- **2026-12-07 — Assets are Parts, not uploaded meshes.** *Why:* no Open Cloud uploads or moderation, the repo stays plain text, and the map can be rebuilt from the repo alone. *Instead of:* exporting Blender meshes and uploading them as Roblox assets. Revisit if part counts become a performance problem.
- **2026-12-07 — 8-stud tiles on a shared grid with 2-stud transition cells.** *Why:* big enough to keep part counts low, and stepped grass/road edges line up with studs like the reference tile kit.
- **2026-12-07 — Crystals and portals use a deeper purple than first sampled.** Neon brightens colours, and the first value rendered pink in Studio.
- **2026-12-07 — Brighter daylight than the POC arena.** *Why:* the references are sunny and saturated; the POC used a purple haze.
- **2026-12-07 — Everything is sized against a 5.5-stud player.** Mushrooms shrank from 2.5 to 1.25 studs, flowers and tufts by about a third, fence posts from 7.8 to 5.5, crates from 3 to 2.4; forest giants were added at 38 to 52 studs. *Why:* the owner said sizes should make sense: "mushrooms should not be half size of trees" ([[feedback-2026-12-07-deep-forest]]).
- **2026-12-07 — Foliage never collides or blocks raycasts.** *Why:* in a forest the canopy is everywhere: it must not stop players, pop the camera, eat spells or catch the cursor.
- **2026-12-07 — Forest lighting for Mission 1.** Late afternoon (clock 15.2), thicker green-tinted haze, faint sun rays and a light colour grade. *Why:* shafts of light under a canopy, and haze that hides how long the strip is. Superseded the earlier early-afternoon settings.

- **2026-12-07 — Keep the approved Lantern Court surface treatment.** Smooth faces and modeled bevels preserve the Blender shapes while the stud-texture pass is deferred.

## Related

[[asset-kit]] · [[art-references-2026-12-07]] · [[level-structure]] · [[mission-1-forest-path]]
