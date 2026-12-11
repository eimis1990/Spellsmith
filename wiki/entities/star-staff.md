---
type: entity
tags: [combat, workflow]
aliases: [Star Staff, WP_StarStaff, Star staff mesh, Purple star staff]
updated: 2026-12-08
reviewed: true
---
# Star Staff

A purple and gold staff with a floating eight-point star at the top, between two crescent horns. It was built on 2026-12-08 in headless Blender from the owner's image ([[art-reference-star-staff-2026-12-08]]), using the `blender-image-to-3d` skill ([[asset-kit]]). It is the repo's first mesh asset: nine meshes exported in one GLB, meant to become Roblox MeshParts. It is not in the game yet. No script uses it, it has not been imported into Studio, and the player still holds the cosmetic wand part, 2.2 studs long ([[combat-and-controls]]). Whether meshes may enter the game is still open ([[open-questions]]).

## Current design

**Size and pivot**

- 1.50 m tall, which is 5.36 studs at 0.28 m per stud. It is 0.371 m wide across the horns and 0.091 m deep.
- The size is inferred: the image has no scale cue, so the staff was made about the player figure's height (5.5 studs). The shaft comes out 0.043 m thick, which is a hand grip.
- The origin is at the spike's tip, with Z up and the front facing −Y.
- Every number below comes from `assets/models/WP_StarStaff/build/staff_parts.py` and `03_forms.py`. The pixel scale is 1.50 m over 1,445 px of the image.

**Meshes.** Each mesh is one MeshPart, named `WP_StarStaff_<Mesh>_LOD0`. The star, the two rings and the top gem are separate meshes with their own pivots, so code can spin them.

| Mesh | What it is | Triangles | Size, W × D × H (m) | Pivot (height in m) |
|---|---|---:|---|---|
| Gold | Collars, the crown cup's ribs and leaves, the crescent horns, three diamond frames, the middle frame, the lower hooks, the spike holder | 3,124 | 0.371 × 0.091 × 1.099 | Spike tip (0) |
| Crystal | Shaft, crown crystal, horn gems, the crown, middle and lower gems, the spike | 456 | 0.294 × 0.080 × 1.190 | Spike tip (0) |
| StarFrame | Gold rim of the eight-point star | 252 | 0.282 × 0.054 × 0.251 | Star centre (1.327) |
| StarFacets | Purple faceted star inside the rim | 64 | 0.245 × 0.060 × 0.218 | Star centre (1.327) |
| StarCore | Glowing four-point core | 64 | 0.158 × 0.084 × 0.160 | Star centre (1.327) |
| StarRing | Two tapered C arcs round the star (tilted 10.8°), plus a thin halo line (23.6°) | 1,420 | 0.335 × 0.288 × 0.135 | Staff axis (1.293) |
| StarRingGems | The two diamonds at the halo's ends | 16 | 0.363 × 0.017 × 0.021 | Staff axis (1.293) |
| CrystalRing | Two tapered C arcs round the crown crystal (tilted 11.5°) | 648 | 0.208 × 0.164 × 0.038 | Staff axis (1.094) |
| TopGem | Floating diamond above the star | 8 | 0.023 × 0.018 × 0.038 | 1.480 |
| **Total** | | **6,052** | | |

The budget was 12,000 triangles for the whole staff, and every mesh stays under Roblox's 20,000 per mesh. There are no LOD1 or LOD2 meshes, because Roblox makes its own.

**Materials.** Colours are flat, with no textures. The colour is set on each MeshPart in Studio, and the glowing parts use Neon, as the portal does ([[art-style]]).

| Blender material | Meshes | sRGB | Roughness, metal | Roblox material |
|---|---|---|---|---|
| `MAT_Gold` | Gold, StarFrame | 236, 160, 70 | 0.25, 1 | Metal |
| `MAT_Crystal` | Crystal, StarRingGems, TopGem | 105, 30, 235 (faint glow) | 0.15, 0 | Neon |
| `MAT_StarFacets` | StarFacets | 130, 60, 235 (faint glow) | 0.20, 0 | Neon |
| `MAT_StarCore` | StarCore | 255, 240, 190 (strong glow) | 0.20, 0 | Neon |
| `MAT_RingGlow` | StarRing, CrystalRing | 255, 190, 90 (strong glow) | 0.30, 0 | Neon |

The violet base colours are darker than the reference because their glow brightens them. In the presentation render, the crystal came out at 193, 87, 255 against the reference's 170, 68, 252, and the spike at 123, 36, 255 against 165, 32, 244.

**Sockets.** These are empties parented to the Gold mesh. Local +Y runs along the staff toward the star, and +Z points toward the viewer of the reference.

| Socket | Height (m) | Use |
|---|---:|---|
| `SOCKET_grip` | 0.750 | Where the hand holds it, on the upper shaft (inferred) |
| `SOCKET_tip` | 1.327 | The star's centre, where spells would come from |

**How well it matches the image.** The front silhouette was compared against a matte cut from the image (`world_gate.py`), using the same world scale.

| Check | Result | Target |
|---|---|---|
| Front silhouette overlap (IoU) | 0.880 | 0.90 for forms |
| Overlap without the ring rows | 0.904 | |
| Overlap more than 2 px inside the edges | 0.957 | |
| Widest band-width difference | 0.0097 | 0.03 |
| `validate.py` (topology, UVs, sockets, budget) | 0 warnings, 0 failures | |
| GLB re-imported into a blank Blender (`roundtrip.py`) | 9 meshes and 2 sockets, 1.499 m tall, no errors | |

The overlap is below target for one reason. Of the 9,436 pixels the image has and the model lacks, 5,213 lie in the rings' rows, where the image draws a glow much wider than the ring itself. The rings were kept thin: their glow is for Neon to supply, not solid geometry.

**Inferred, not in the image.** The image shows only the front, so these were chosen:

- All depths. The shaft is octagonal. The star is 0.016 m thick at its edge and faceted to 0.056 m at the centre. The horns are 0.016 m at the edge and 0.030 m on the ridge. The frames are 0.050 to 0.064 m. The crystals are 0.7 as deep as they are wide.
- The back of every part, which mirrors the front.
- The 1.50 m size and the grip height.
- The rings' tilts and thickness.
- The shaft's swirl stripe was not modelled; the shaft is one flat colour.

**Files.** Everything is in `assets/models/WP_StarStaff/`.

| Path | In git | What it is |
|---|---|---|
| `asset-brief.md` | Yes | The brief: views, scale, proportions, parts, materials, inferred list, target |
| `build/staff_parts.py` | Yes | Shapes traced from the image in pixels, depth constants, mesh builders |
| `build/02_blockout.py`, `build/03_forms.py` | Yes | The blockout, and the delivery meshes with their materials and sockets |
| `build/make_matte.py` | Yes | Makes `ref/concept_front.png` and `ref/matte_front.png` from the raw image |
| `build/10_present.py`, `build/make_preview.py` | Yes | The presentation renders and the preview sheet |
| `build/_template.py` | Yes | The skill's build template, unchanged |
| `preview.jpg` | Yes | The review sheet: the reference beside the front and three-quarter renders |
| `WP_StarStaff_master.blend`, `ref/`, `review/`, `exports/` (with `WP_StarStaff.glb`) | No (`.gitignore`) | Working files and the export, all rebuilt by the scripts |

**Rebuild.** Run these from the asset folder, with Blender run as `blender -b --factory-startup --python <script> -- <args>`. Give absolute paths: a relative `--out` for the skill's render scripts lands at the drive root.

1. `python -I build/make_matte.py`
2. The skill's `init_master.py`, with `--out WP_StarStaff_master.blend --name WP_StarStaff --height 1.50 --ref-front ref/matte_front.png --subject-frac 0.985 --ground-frac 0.0443 --cell 0.56 --capsule 0.28 1.54 --cam-elev 20 --cam-az 30 --cam-dist 5 --cam-lens 50`
3. `build/02_blockout.py`, then `build/03_forms.py`, each with `--master <path to the .blend>`
4. Checks, all from the skill: `world_gate.py`; `validate.py --collections LOW,SOCKETS --budget-tris 12000 --require-uv`
5. `export_delivery.py --out exports --name WP_StarStaff --format GLB --collections LOW,SOCKETS --no-animation`, then `roundtrip.py`
6. The preview: `build/10_present.py --master <.blend> --out review/present.png`, then `python -I build/make_preview.py`

## Decisions

- **2026-12-08 — Built as meshes with the `blender-image-to-3d` skill.** The owner asked for it: "use this skill and build this staff in headless blender". *Why:* the crescent horns, the faceted star and the tilted rings cannot be built from boxes and wedges. *Instead of:* a box list in `kit.py`. This does not settle whether meshes may enter the game ([[open-questions]]).
- **2026-12-08 — One mesh per material, and separate meshes for the parts that may move.** *Why:* a Roblox MeshPart has one material and one colour, so one mesh per colour needs no textures. The star, the rings and the top gem have their own pivots, so code can spin them. *Instead of:* one mesh with a texture atlas.
- **2026-12-08 — Flat colours, no textures, no bake.** *Why:* the image is flat stylised colour, and Neon and the colours are set per part in Studio, so there are no images to upload. *Instead of:* the skill's high-to-low bake into normal, AO and colour maps.
- **2026-12-08 — No LOD1 or LOD2.** *Why:* Roblox builds its own LODs for MeshParts (RenderFidelity Automatic). *Instead of:* the skill's hand-made LODs.
- **2026-12-08 — 1.50 m, about the player's height.** *Why:* the image gives no scale, and at this size the shaft is a hand grip. *Instead of:* the 2.2-stud cosmetic wand's size, which would make the star a few centimetres across. Not checked against the player in Studio.
- **2026-12-08 — The rings' glow is not part of the silhouette.** The front overlap was accepted at 0.880, against a target of 0.90. *Why:* nearly all the shortfall is glow drawn round thin rings, and making the rings that thick would look heavy. The glow can come from Neon. *Instead of:* thicker rings that score higher.
- **2026-12-08 — Commit the scripts, brief and preview, not the .blend or the GLB.** *Why:* the scripts and the raw image rebuild everything, and binaries would bloat history. This is the box kit's rule for its .blend too. *Instead of:* committing the GLB, which another PC can rebuild as above.

## Open questions

- Will it be used in the game? That depends on whether it replaces the cosmetic wand, is given as a wand from the Wands Market, or is a prop, and on the mesh-asset question ([[open-questions]]).
- Not verified: the Studio import (with the importer's unit set to metres, 1.50 m should arrive as about 5.36 studs), the look in the game with Neon, and the grip socket on a real hand.
- The lobby's pieces all carry the stud texture. The staff has none; whether held items should is not decided ([[art-style]]).

## Related

[[art-reference-star-staff-2026-12-08]] · [[asset-kit]] · [[art-style]] · [[combat-and-controls]] · [[spell-system]] · [[open-questions]]
