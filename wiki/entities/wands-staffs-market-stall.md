---
type: entity
tags: [map, workflow]
aliases: [Wands & Staffs market stall mesh, AR_WandsStaffsStall, Wands & Staffs shop building]
updated: 2026-12-15
reviewed: true
---
# Wands & Staffs market stall

A hero-detail stylized wooden market stall mesh asset built on 2026-12-10 in headless Blender from the owner's three-view orthographic turnaround ([[art-reference-wands-staffs-market-stall-2026-12-10]]), following the `blender-image-to-3d` workflow ([[asset-kit]]). It exports as 11 named meshes and 5 attachment sockets in one self-contained GLB with 10 packed PBR texture maps, ready for Roblox Studio's 3D Importer. It is not yet imported into the Studio place, where the lobby still places the box-kit `wand_market_stall` ([[lobby]]).

## Current design

**Size and pivot**

- Total height `5.04 m` (18.0 Roblox studs at 0.28 m/stud; exported GLB height `5.053 m` within 0.26% of target).
- Outer post width `3.86 m` (13.8 studs); total width across the hanging lanterns `4.51 m` (16.1 studs).
- Timber frame depth `2.47 m` (8.8 studs); total depth from awning front tip to rear roof eave `3.29 m` (11.8 studs).
- Key heights: counter top `1.10 m` (3.9 studs; apron `0.94 m` / 3.36 studs), shelves `1.61 m` and `2.08 m`, lowest valance tip `2.77 m` (9.90 studs, matching the lobby stall's 9.87 studs), awning rod `3.25 m`, sign board `3.69–4.66 m`, front post caps `4.70 m` (16.8 studs), baroque crest peak `5.04 m`.
- Origin at ground centre (`z = 0`), Z up, Front facing `−Y`. Every constant comes from `assets/models/AR_WandsStaffsStall/build/stall_dims.py` at `k = 5.04 / 380 = 0.013263 m/px`.

**Meshes.** Eleven logical delivery meshes in `LOW` (`AR_WandsStaffsStall_<Part>_LOD0`), every individual mesh kept well below Roblox's 20,000-triangle limit.

| Mesh | What it is | Triangles | Materials |
|---|---|---:|---|
| `TimberFrame` | 4 corner posts with caps, 2 mid-side posts, back centre post with T-corbel, header beams, 6 braces, awning struts, double rafters, sloped roof deck, plank sign backing wall | 2,420 | `MAT_Wood` |
| `Counter` | U-shaped counter with stepped plinth, bevelled top around open merchant standing well, 3 framed front bays, side & back vertical plank wainscoting | 3,168 | `MAT_Wood` |
| `Shelves` | 2 U-shaped interior wooden shelves with triangular corbels (separate so Studio can hide/swap them for wall-mounted staffs) | 1,056 | `MAT_Wood` |
| `SignBoard` | Bevelled royal purple enamel sign panel, side diamond insets, and centre counter purple bay panel | 124 | `MAT_PurpleEnamel` |
| `SignText` | 3D extruded & chamfered serif "Wands & Staffs" lettering (separate for easy sign swap) | 6,580 | `MAT_SignTextGold` |
| `GoldTrim` | Sign frame, baroque scroll crest, diamond bezels, counter filigree, 4 corner foot brackets, 2 front-post triple-gem plaques, awning rod & finials, valance piping, hanging crescent charms | 5,880 | `MAT_Gold` |
| `GemsAndStars` | Faceted amethyst gems (crest, sign bottom, post plaques, counter, feet, charm drop) and luminous 4-point gold stars (sign diamonds, counter centre) | 288 | `MAT_GemViolet`, `MAT_GoldStar` |
| `Awning` | 8-stripe cream/purple sloped front awning with scalloped pointed valance tabs, side flaps, and 8-stripe rear roof canopy | 2,616 | `MAT_FabricCream`, `MAT_FabricPurple` |
| `BackCurtain` | Pleated 8-stripe cream/purple back wall curtain and 4-stripe rear-side curtains | 1,664 | `MAT_FabricCream`, `MAT_FabricPurple` |
| `Lanterns` | 2 curved wrought-iron scroll wall brackets, pagoda caps, tapered 4-sided cages, mullions, and finials | 1,504 | `MAT_WroughtIron` |
| `LanternGlass` | 2 warm amber glass lantern cores (separate so Neon vs matt SmoothPlastic can be toggled per the lobby glow rule) | 32 | `MAT_LanternGlow` |
| **Total** | **11 MeshParts** | **25,332** | **10 materials** |

No hand-authored LOD1/LOD2 meshes are exported; Roblox generates LODs via `RenderFidelity = Automatic`.

**Materials and textures.** `build/05_materials.py` deterministically synthesizes 10 tileable stylized PBR PNG textures into `textures/` (OpenGL tangent-space normals, packed into the `.blend` and exported inside `AR_WandsStaffsStall.glb`):

- `wood_basecolor.png` (1024²), `wood_normal.png`, `wood_roughness.png` — warm honey-walnut vertical plank wood grain (`MAT_Wood`).
- `fabric_cream_basecolor.png` (512²), `fabric_purple_basecolor.png` (512²), `fabric_normal.png` — woven canvas cloth for the awning and curtains (`MAT_FabricCream`, `MAT_FabricPurple`).
- `gold_basecolor.png` (512²), `gold_normal.png`, `gold_roughness.png` — antique burnished brass-gold (`MAT_Gold`).
- `purple_enamel_basecolor.png` (512²) — satin royal purple enamel (`MAT_PurpleEnamel`).
- Solid PBR materials for `MAT_SignTextGold`, `MAT_GemViolet`, `MAT_GoldStar`, `MAT_WroughtIron`, and `MAT_LanternGlow`.

**Sockets and colliders.** Five sockets in `SOCKETS` (parented to `TimberFrame`, +Y forward, +Z up): `SOCKET_merchant` `(0, 0.12, 0.08)`, `SOCKET_counter_display` `(0, -0.96, 1.10)`, `SOCKET_sign` `(0, -1.32, 4.17)`, `SOCKET_lantern_L` `(-2.095, -1.436, 2.74)`, `SOCKET_lantern_R` `(2.095, -1.436, 2.74)`. Seven simple closed box colliders (`COL_counter_front`, `COL_counter_L`, `COL_counter_R`, `COL_back_wall`, `COL_post_FL`, `COL_post_FR`, `COL_roof`) sit in `COLLISION`.

**Verification**

| Check | Result | Target |
|---|---|---|
| Front world-registered silhouette (`world_gate.py`, az 0) | IoU `0.962` (ref-only 2.9%, model-only 0.9%) | ≥ 0.90 |
| Side world-registered silhouette (`world_gate.py`, az 90) | IoU `0.886` (ref-only 5.4%, model-only 6.8%) | ≥ 0.85–0.90 (diff from counter 3/4 lip + thin charm chain) |
| Back world-registered silhouette (`world_gate.py`, az 180) | IoU `0.949` (ref-only 1.5%, model-only 3.8%) | ≥ 0.90 |
| `validate.py` (`LOW,SOCKETS`, budget 40,000 tris, `--require-uv`) | `0 FAIL`, `1 WARN` (7 near-coincident verts on awning stripe flap seam), 25,332 tris | 0 FAIL |
| `roundtrip.py` (re-imported `AR_WandsStaffsStall.glb` into blank Blender) | 11 meshes (all 2-primitive splits intact), 5 sockets, 10 packed PBR images, height `5.053 m`, `0` errors | 0 errors, height ±1% |

**Files.** Everything lives in `assets/models/AR_WandsStaffsStall/`.

| Path | In git | What it is |
|---|---|---|
| `asset-brief.md` | Yes | Phase 0 brief: views, scale, proportions, parts, materials, inferred list |
| `build/make_matte.py` | Yes | Generates `ref/front.png`, `side.png`, `back.png` and cleaned alpha mattes from `raw/` |
| `build/stall_dims.py` | Yes | Measured pixel-to-metre dimension constants shared across all build scripts |
| `build/stall_ornaments.py` | Yes | Procedural bmesh builders for timber, gold scrolls, diamonds, stars, cloth, and 3D lettering |
| `build/02_blockout.py`, `build/03_forms.py`, `build/05_materials.py` | Yes | Re-runnable phase scripts for blockout, detailed forms, and packed PBR textures |
| `build/10_present.py`, `build/make_preview.py` | Yes | Cycles turnaround + three-quarter presentation renders and `preview.jpg` |
| `build/_template.py` | Yes | Skill build template |
| `preview.jpg` | Yes | Side-by-side comparison sheet: reference turnaround above 4 Cycles renders |
| `AR_WandsStaffsStall_master.blend`, `ref/`, `review/`, `textures/`, `exports/` (`AR_WandsStaffsStall.glb`, `asset-manifest.json`) | No (`.gitignore`) | Working files, generated textures, and GLB export rebuilt by the scripts |

**Rebuild.** From `assets/models/AR_WandsStaffsStall` (using absolute paths for the skill scripts):

1. `python -I build/make_matte.py`
2. Skill `init_master.py` with `--height 5.04 --ref-front ref/matte_front.png --ref-right ref/matte_side.png --ref-back ref/matte_back.png --subject-frac 0.9268 --ground-frac 0.0366 --cell 2.24 --capsule 0.35 1.54 --cam-elev 20 --cam-az 30 --cam-dist 12 --cam-lens 50`
3. `build/03_forms.py --master AR_WandsStaffsStall_master.blend`
4. `build/05_materials.py --master AR_WandsStaffsStall_master.blend`
5. Skill `validate.py`, `export_delivery.py` (`--format GLB --collections LOW,SOCKETS --no-animation --engine roblox`), and `roundtrip.py`
6. `build/10_present.py` then `python -I build/make_preview.py`

**In the lobby since 2026-12-15**: the stall (`Map.Lobby.WandsMarket`) stands at (128, 40), beside the Spells Market, its counter facing the plaza (south); the Wand Merchant moved with it ([[lobby]]). A new player already holds Set Spark, so the first purchase here is an upgrade.

## Decisions

- **2026-12-10 — Scale the turnaround to `5.04 m` (18.0 studs).** *Why:* matches the existing lobby `wand_market_stall` height (16.8 studs to post caps vs 16.0), lowest valance clearance (9.90 studs vs 9.87), counter ergonomics (3.36–3.9 studs), and 5.5-stud player scale. *Instead of:* arbitrary real-world sizing that would clash with the lobby's Wand Merchant and displayed staffs.
- **2026-12-10 — Split into 11 logical MeshParts with separate `Shelves`, `SignText`, and `LanternGlass`.** *Why:* keeps every mesh well under Roblox's 20,000-triangle limit (largest is 6,580 tris), lets Studio hide `Shelves` if wall-mounted staffs are displayed inside ([[lobby]]), swap `SignText` for another shop, and toggle `LanternGlass` between Neon and matt SmoothPlastic per the lobby glow rule ([[art-style]]). *Instead of:* fusing the whole stall into one monolithic mesh.
- **2026-12-10 — Generate deterministic tileable PBR textures in `build/05_materials.py` and pack into the GLB.** *Why:* procedural Blender shader nodes do not survive glTF/GLB export; synthesized tileable wood, woven fabric, antique gold, and royal purple enamel maps export cleanly to Roblox `SurfaceAppearance` while keeping the repo text-only (`textures/` is git-ignored and rebuilt by the script). *Instead of:* flat untextured shading or committing binary texture PNGs.
- **2026-12-15 — The stall moves to the plaza's north-east, beside the Spells Market.** *Why:* the owner's drawing ([[feedback-2026-12-15-new-lobby-layout]]). *Instead of:* at the east end of the old court's crossroads.

## Open questions

- Should this mesh building replace the box-kit `wand_market_stall` in the lobby (and, if so, should `Shelves` be hidden to keep the five wall-mounted [[wizard-staffs]] visible, and should `LanternGlass` stay matt per the lobby glow rule)?
- Not yet verified in Roblox Studio's 3D Importer (import with scale unit set to metres so `5.04 m` arrives as 18.0 studs).

## Related

[[art-reference-wands-staffs-market-stall-2026-12-10]] · [[asset-kit]] · [[lobby]] · [[art-style]] · [[wizard-staffs]] · [[wand-upgrades]] · [[star-staff]]
