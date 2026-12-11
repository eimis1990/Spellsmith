# AR_WandsStaffsStall asset brief

Reference: `ref/turnaround.png` (unchanged copy of `raw/2026-12-10-art-wands-staffs-market-stall.jpg`, 1024 × 576).
Orthographic crops and cleaned alpha mattes (`ref/front.png`, `ref/side.png`, `ref/back.png`, `ref/matte_*.png`) are regenerated from `raw/` by `build/make_matte.py`. All three crops share vertical rows 90..500 (height 410 px), ground row 395 (`raw y = 485`) and top crest row 16 (`raw y = 106`), giving subject height 380 px.

Scale used everywhere: `H = 5.04 m` (= 18.0 studs at Roblox's 0.28 m/stud), so `k = 5.04 / 380 = 0.01326316 m/px`.
Axes: Blender metric (`1 unit = 1 m`), Z up, Front facing `-Y`, Back `+Y`, Right `+X`, ground contact at `z = 0`.
World-to-pixel mapping:
- Front (`az = 0`): `x = (col - 190.0) * k`, `z = (395.0 - row) * k`
- Side (`az = 90`, right view): `y = (col - 160.25) * k`, `z = (395.0 - row) * k`
- Back (`az = 180`): `x = (190.0 - col) * k`, `z = (395.0 - row) * k`

```text
ASSET      AR_WandsStaffsStall (Wands & Staffs Market Stall)
CATEGORY   architecture, hero building (static fantasy timber market stall with awning, sign, lanterns, shelving and hanging charms)
VIEWS      1024 x 576 three-view orthographic turnaround (all az/el lens = 0, shared ground line at raw y=485, crest at raw y=106):
           - front: raw box (11, 90, 391, 500) -> 380 x 410 px, az 0, el 0, lens 0, subject-frac 0.9268, ground-frac 0.0366, axis_col 190.0
           - side:  raw box (378, 90, 658, 500) -> 280 x 410 px, az 90 (right side), el 0, lens 0, subject-frac 0.9268, ground-frac 0.0366, axis_col 160.25
           - back:  raw box (640, 90, 1020, 500) -> 380 x 410 px, az 180, el 0, lens 0, subject-frac 0.9268, ground-frac 0.0366, axis_col 190.0
           Note on view consistency: the concept sheet has ~2% perspective flare on the front posts (291 px wide at base vs 303 px at sign level) and slightly narrower lantern span in Back vs Front (325 px vs 341 px); posts are modelled plumb vertical (294 px = 3.90 m outer span, caps 310 px = 4.11 m) and lanterns match the Front/Side bracket projection.
SCALE      Total height H = 5.04 m (18.0 studs at 0.28 m/stud). Evidence: Spellsmith's lobby Wands & Staffs stall (16.0 studs to post caps, 9.87 studs lowest valance tip, 3.6 studs counter top, 5.5 studs = 1.54 m player). At H = 5.04 m:
           - Post cap height: 4.70 m (16.8 studs)
           - Counter top height: 0.94 m (3.36 studs; standard human counter 0.90-1.00 m)
           - Lowest valance tip: 2.77 m (9.90 studs vs 9.87 studs in lobby)
           - Outer posts width (X): 3.90 m (13.9 studs); total width across lanterns: 4.52 m (16.15 studs)
           - Frame depth front-to-back posts (Y): 2.47 m (8.82 studs); total depth awning tip to back eave: 3.29 m (11.75 studs)
PROPORTIONS measured on the turnaround (fractions of H = 5.04 m = 380 px):
           1  outer post span (X, front base to sign)    0.774 H (294 px = 3.90 m)
           2  post cap outer span (X)                    0.816 H (310 px = 4.11 m)
           3  total width across lanterns (X)            0.897 H (341 px = 4.52 m)
           4  timber frame depth (Y, outer posts)        0.489 H (186 px = 2.47 m)
           5  total depth (Y, awning tip to rear eave)   0.653 H (248 px = 3.29 m)
           6  counter top height (Z)                     0.187 H (71 px = 0.942 m, raw y=414)
           7  lower interior shelf height (Z)            0.318 H (121 px = 1.605 m, raw y=364)
           8  upper interior shelf height (Z)            0.413 H (157 px = 2.082 m, raw y=328)
           9  lowest valance tab tip (Z)                 0.550 H (209 px = 2.772 m, raw y=276)
           10 awning rod & side header beam (Z)          0.645 H (245 px = 3.249 m, raw y=240)
           11 sign board bottom / roof front ridge (Z)   0.732 H (278 px = 3.687 m, raw y=207)
           12 sign board top / outer post cap top (Z)    0.932 H (354 px = 4.695 m, raw y=131)
           13 central baroque crest peak (Z)             1.000 H (380 px = 5.040 m, raw y=106)
           14 lantern body vertical span (Z)             0.476 H to 0.621 H (2.40 m to 3.13 m)
           15 mid-side post position (Y)                 -0.36 m (separates open front bay from curtained rear bay)
PARTS      (construction order, all rigid static meshes; logical Roblox MeshParts kept under 20k tris each)
           1  TimberFrame   - 4 corner posts with stepped bases & flared caps, 2 mid-side posts, 1 back center post with T-corbel, side/back header beams, 6 diagonal knee braces, sloped rafters & rear roof fascia/deck, sign backing plank wall with scrolled top eaves
           2  Counter       - U-shaped waist-high wooden counter (front, left, right, back wainscot), plinth base, bevelled overhanging counter top with open central merchant well, 3 framed front bays (vertical wood planks on left/right, inset framing)
           3  Shelves       - 2 tiers of U-shaped wooden interior display shelves with triangular timber support corbels (kept separate so Studio can swap for wall-mounted staffs if desired)
           4  SignBoard     - royal purple bevelled enamel sign panel & center counter purple panel
           5  SignText      - 3D extruded & bevelled gold "Wands & Staffs" lettering (separate MeshPart for easy localisation or sign swap)
           6  GoldTrim      - sign gold frame, top baroque scroll crest, side diamond frames, bottom diamond bezel, counter filigree bars/scrolls/center diamond frame, 4 ornate post foot corner brackets, 2 front-post vertical diamond plaques, awning rod with end finials, valance gold trim, hanging crescent moon & star charms
           7  GemsAndStars  - faceted violet gemstones (sign crest, bottom diamond, post plaques, counter side/foot gems) & glowing gold 4-point stars (sign left/right diamonds, counter center diamond)
           8  Awning        - 8-stripe (cream/purple) front sloped awning with 8 scalloped pointed valance tabs + rear sloped roof canopy cloth draping over the rear eave
           9  BackCurtain   - striped cream/purple draped fabric curtain enclosing the back wall and back half of left/right side walls with soft vertical cloth folds
           10 Lanterns      - 2 curved wrought-iron wall brackets, hanging loops, stepped pagoda lantern caps, corner mullions, lattice grids, and tapered finials
           11 LanternGlass  - 2 warm glowing amber glass lantern cores (separate MeshPart so glow/Neon can be toggled in Roblox)
SILHOUETTE 1  tall wooden header facade crowned by symmetrical gold baroque crest with central gem
           2  sloped 8-stripe awning projecting forward with pointed scalloped valance tabs and hanging crescent charm
           3  two wrought-iron hanging lanterns projecting cleanly beyond both outer front posts
           4  sloped rear timber roof descending from behind the tall front sign board to overhanging rear eave
           5  open side pass-through bay above a solid waist-high counter with flared corner foot brackets
MATERIALS  All PBR with procedural wood grain / woven fabric / burnished gold / enamel baked or vertex/UV-mapped cleanly into GLB:
           - Wood (TimberFrame, Counter, Shelves): warm carved oak/walnut timber, sRGB base ~(132, 86, 52), darker crevices ~(82, 50, 30), roughness 0.62-0.78, subtle vertical/horizontal wood grain bump
           - Gold (GoldTrim, SignText): antique burnished gold, sRGB ~(224, 174, 82), metallic 0.88, roughness 0.28-0.38
           - PurplePanel (SignBoard): deep satin royal purple enamel, sRGB ~(116, 62, 152), roughness 0.35, metallic 0.08
           - FabricAwning / FabricCurtain (Awning, BackCurtain): woven matte canvas with 8 alternating cream sRGB ~(234, 224, 206) and royal purple sRGB ~(138, 86, 176) stripes, roughness 0.84
           - GemViolet (GemsAndStars): faceted translucent/rich violet amethyst, sRGB ~(188, 92, 232), roughness 0.14, subtle inner sheen
           - GoldStar (GemsAndStars): bright pale-gold emblem stars, sRGB ~(255, 226, 128), roughness 0.20, mild emission
           - Iron (Lanterns): dark wrought iron, sRGB ~(54, 46, 44), metallic 0.78, roughness 0.45
           - LanternGlow (LanternGlass): warm glowing amber lantern glass, sRGB ~(255, 198, 96), emission strength 2.2 (in Roblox: toggle Neon vs SmoothPlastic per lobby glow rule)
ARTICULATION static architecture (no skeleton, no animation).
           Sockets (SOCKETS collection, +Y forward, +Z up):
           - SOCKET_merchant: (0.0, 0.12, 0.0) center of interior well where the Wand Merchant stands
           - SOCKET_counter_display: (0.0, -0.88, 0.942) center top of front counter for wand rack / goods
           - SOCKET_lantern_L / SOCKET_lantern_R: center of left and right lantern bulbs for optional PointLights
           - SOCKET_sign: (0.0, -1.24, 4.18) front center of sign face
           Colliders (COLLISION collection, simple closed prisms):
           - COL_counter_base, COL_post_FL, COL_post_FR, COL_post_BL, COL_post_BR, COL_roof, COL_back_wall
INFERRED   - Interior floor / merchant standing well depth & thickness (counter rim 0.46 m front, 0.40 m sides, 0.22 m back rail; open floor inside well at z = 0)
           - Interior wood finish of hidden underside of sloped roof deck & back of side curtains (continues warm timber rafters and striped cloth)
           - Exact 3D relief depth of baroque crest, gold filigree scrolls, post plaques and foot brackets (modelled with 0.03-0.06 m layered relief)
           - Left side view (mirrored from right side view, except the asymmetric hanging awning charms seen in Front view)
           - Exact lantern cross-section (4-sided tapered lantern matching Front, Side and Back views)
TARGET     Roblox (MeshParts via GLB 3D Importer, scale unit = metres -> 5.04 m = 18.0 studs).
           Budget: Hero building, kept lean for Roblox — LOD0 target 15,000 to 35,000 tris total, every individual MeshPart well under Roblox's 20,000-tri mesh limit. No LOD1/LOD2 (Roblox generates LODs via RenderFidelity Automatic).
           Game camera: Spellsmith third-person lobby camera, az 30, el 20, dist 12 m, lens 50 mm; stall ~240 px tall on screen.
```
