# WP_StarStaff asset brief

Reference: `ref/concept_front.png` (the owner's image, stored unchanged as `raw/2026-12-08-art-star-staff.webp`).
Cleaned matte: `ref/matte_front.png` (alpha = pixels with max(R, G) > 110 or B > 175, plus B > 130 inside three boxes
round the dark shaft and the two purple cups, closed by 3 px; drops the background glow). Both files are made from the
raw image by `build/make_matte.py`.
Scale used everywhere: k = 1.50 m / 1445 px = 0.0010381 m per pixel. x = (column − 512.5) · k, z = (1468 − row) · k.

```text
ASSET      WP_StarStaff (Star Staff)
CATEGORY   weapon, staff (rigid, no hinges; the star, the two rings and the top gem float free of the body)
VIEWS      one image, 1024 x 1536: straight front view drawn almost orthographic (az 0, el 0, lens 0).
           Only the glowing rings show a tilt, modelled as tilted rings, not as a camera elevation: a thin
           halo line through the star ring's end gems (23.6 degrees), and C-shaped bands round the star
           (10.8 degrees) and the crystal (11.5 degrees), fitted to the matte's columns. Subject fills rows 23 to 1468 (0.941 of the image height); the bottom tip of
           the spike is the ground line, row 1468 (ground-frac 0.044, top 0.985). Centre line column 512.5.
SCALE      no scale cue in the image. Total height 1.50 m (inferred: about the Spellsmith player figure,
           5.5 studs = 1.54 m at 0.28 m per stud). Check: the shaft is 41 px = 0.043 m, inside the
           0.03 to 0.045 m grip range. Width over the crescent horns 0.368 m. Depth not shown.
PROPORTIONS measured on the front view (fractions of the 1.50 m height H unless stated)
           1  star centre height                     0.885 H (row 190)
           2  star width (left to right point)        0.192 H (278 px)
           3  star height (up to down point)          0.168 H (66 to 310)
           4  star ring width incl. end gems          0.231 H (346 to 679)
           5  crescent horn span                      0.245 H (335 to 689)
           6  horn tip height                         0.792 H (row 324)
           7  crown crystal width / height            0.066 H / 0.110 H
           8  crown diamond frame centre              0.664 H (row 508), 84 x 107 px
           9  shaft width / height                    0.028 H / 0.315 H (rows 655 to 1110)
           10 middle ornament centre, width           0.440 H (row 831), 65 px
           11 lower ornament span over the hooks      0.141 H (410 to 614)
           12 spike widest                            0.073 H (105 px, row 1332)
           13 head (shaft top to top gem) : foot (shaft bottom to tip) = 632 px : 358 px = 1.77
PARTS      (construction and overlap order; all rigid; separate object = separate Roblox MeshPart)
           Shaft + middle gem + crown crystal + horn gems + crown gem + lower gem + spike  -> Crystal (one object)
           Collars, crown cup ribs, leaves, crescent horns, diamond frames, middle frame,
           lower hooks, spike holder                                                     -> Gold (one object)
           Star: gold rim star                         -> StarFrame (pivot at star centre, may spin)
           Star: purple facet star inside the rim      -> StarFacets (same pivot)
           Star: glowing 4-point core                  -> StarCore (same pivot)
           Star ring: two tapered C arcs + a thin halo line through 2 end diamonds
                                                        -> StarRing (gold glow) + StarRingGems (purple), pivot on the axis
           Crystal ring: two tapered C arcs             -> CrystalRing (pivot on the shaft axis, may spin)
           Floating top diamond                         -> TopGem
SILHOUETTE 1 the eight-point star floating over the head
           2 the two crescent horns, widest part of the staff
           3 the long crown crystal between the horns
           4 the thin straight shaft with one ornament at 0.44 H
           5 the hooked lower ornament and the long crystal spike
MATERIALS  Gold: stylised polished gold, sRGB median 234,152,71 lit / 186,85,52 shade; roughness 0.25-0.35, metallic 1; no wear.
           Crystal: glowing violet, sRGB 170,60,250 (shaft 176,50,250, spike 165,32,244); roughness 0.1; emission violet.
           StarCore: warm white-gold glow, sRGB 254,246,191; emission.
           StarFacets: pink-violet, sRGB 218,118,168 at the arms; emission low.
           Rings: gold glow, orange-gold; emission.
           In Roblox: Gold = Metal or SmoothPlastic coloured, crystals, core and rings = Neon (as the portal's glow parts).
ARTICULATION none (static prop). Sockets: SOCKET_grip at z 0.750 (row 745, the upper shaft, inferred hand position),
           SOCKET_tip at the star centre z 1.327 (spell origin). Axis: local +Y along the staff toward the star,
           +Z toward the viewer of the reference. No rig, no animation.
INFERRED   all depth (Y) dimensions (constants at the end of build/staff_parts.py): shaft round (octagonal);
           star 0.016 m thick at its edge, faceted to 0.056 m at the centre; crescent horns 0.016 m at the edge
           and 0.030 m on the ridge; leaves, ribs, hooks and arms 0.014 to 0.022 m; diamond frames 0.050 to
           0.064 m; crystals 0.7 as deep as wide, the purple cups 0.45. The back of every part mirrored from the
           front. The size (1.50 m). The grip height. The shaft's swirl stripe (not modelled, one flat colour).
           The rings' tilt angles and thickness (the matte includes their glow, so it shows them thicker).
TARGET     Roblox (MeshParts), GLB, 1 unit = 1 m (import with the 3D importer's scale unit set to metres:
           1.50 m = 5.36 studs). Budget: hero weapon, kept low for Roblox: LOD0 under 12,000 triangles in all and
           every object under Roblox's 20,000 per mesh. No LOD1/LOD2: Roblox makes its own (RenderFidelity Automatic).
           Game camera: third person behind the player, az 30, el 20, about 5 m, 50 mm; staff about 128 px tall.
```
