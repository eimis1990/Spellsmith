---
type: source
tags: [combat, workflow]
aliases: [Star staff reference, Star staff image, Purple star staff image]
updated: 2026-12-08
reviewed: true
---
# Star staff reference, 2026-12-08

One image the owner supplied, with the request "Now use this skill and build this staff in headless blender", meaning the newly installed `blender-image-to-3d` skill ([[asset-kit]]). It is stored unchanged at `raw/2026-12-08-art-star-staff.webp`. The model built from it is [[star-staff]].

## Current design

**What the image shows**

- A staff in a straight front view, 1024 × 1536 px, drawn almost orthographic on a dark violet background with a soft glow.
- At the top: a floating eight-point star with a gold rim, purple facets and a glowing cream core, under a small floating diamond. It sits inside a tilted gold ring with a purple diamond at each end.
- Below the star: two gold crescent horns that rise from a gold crown cup. Between them is a tall violet crystal circled by a second glowing ring.
- The middle: a gold diamond frame holding a gem, then a thin dark violet shaft with one gold ornament on it.
- At the bottom: a gold ornament of hooks and leaves around a gem, ending in a long violet crystal spike.
- No studs, and only the front is shown.

**Measured on it.** All are pixel rows and columns.

- The staff runs from row 23 to the spike's tip at row 1468, centred on column 512.5.
- The star's centre is at row 190, and it is 278 px across.
- The horns span columns 335 to 689. The shaft is 41 px wide, from row 655 to row 1110.
- Colours sampled from the image (sRGB):

| Part | Colour |
|---|---|
| Gold, lit | 234, 152, 71 |
| Gold, in shade | 186, 85, 52 |
| Crystal | 170, 60, 250 |
| Shaft | 176, 50, 250 |
| Spike | 165, 32, 244 |
| Star core | 254, 246, 191 |

The full list of proportions is in `assets/models/WP_StarStaff/asset-brief.md`.

**Taken from it**

- The whole design of [[star-staff]].
- Its front silhouette, traced row by row from a matte of the image.
- Its colours, as a starting point.

**Not taken**

- The background and its glow.
- The glow round the rings, which is drawn wider than the rings themselves.
- The swirl stripe on the shaft.
- The shading, which comes from the image's renderer.

**Not in it.** These were inferred and are listed on [[star-staff]]:

- The real size.
- Every depth.
- The back.

## Decisions

- **2026-12-08 — The image is kept in raw/ unchanged.** *Why:* it is the reference for the star staff.

## Related

[[star-staff]] · [[asset-kit]] · [[art-style]] · [[art-reference-training-ground-2026-12-07]]
