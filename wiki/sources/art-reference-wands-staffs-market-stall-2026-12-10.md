---
type: source
tags: [map, workflow]
aliases: [Wands & Staffs stall reference, Market stall turnaround, Shop building turnaround]
updated: 2026-12-10
reviewed: true
---
# Wands & Staffs market stall reference, 2026-12-10

A three-view orthographic turnaround sheet supplied by the owner with the request "Use headless blender to build for me this shop building for our game". Stored unchanged at `raw/2026-12-10-art-wands-staffs-market-stall.jpg`. The mesh model built from it is [[wands-staffs-market-stall]].

## Current design

**What the image shows**

- One 1024 × 576 orthographic turnaround ("WANDS & STAFFS MARKET STALL — 3D MODEL ORTHOGRAPHIC TURNAROUND") with Front, Side (right side), and Back views aligned along five horizontal dashed guide lines (ground line, counter apron, awning rod / side header beam, sign bottom / roof ridge, post top / sign top).
- Warm carved timber framing with four corner posts, mid-side posts separating an open front pass-through window from a curtained rear bay, a central back post with a T-corbel, six diagonal knee braces, and a sloped rear timber roof overhanging the back eave.
- A waist-high wooden counter with three framed front bays (left and right wood plank bays with gold filigree and violet diamond gems; center royal purple bay with a layered gold diamond medallion and four-point star), an overhanging bevelled top around a central merchant well, and vertical plank wainscoting on the sides and back.
- Two U-shaped interior wooden shelves with small corbel brackets against a pleated purple-and-cream striped back and rear-side curtain.
- A royal purple sign board reading "Wands & Staffs" in gold serif lettering, framed in antique gold with left and right diamond star emblems, a bottom hanging violet diamond, and a symmetrical baroque scroll crest crowned by an amethyst gem.
- An eight-stripe cream-and-purple sloped front awning over a turned gold rod with eight scalloped pointed valance tabs, hanging celestial charms (crescent moons and violet crystal drop), a matching eight-stripe cloth canopy over the rear roof, two wrought-iron hanging lanterns on curved brackets, triple-gem gold plaques on the front posts, and ornate gold corner foot brackets on all four posts.

**Measured on it.** All pixel rows and columns are on the 1024 × 576 sheet; subject spans raw rows 106 to 485 (380 px tall) across all three views.

- Front view: raw `x = 31..371` (341 px across lanterns, ~293 px across posts), centre `x = 201`.
- Side view: raw `x = 397..642` (246 px overall depth, 186 px across posts), midpoint between front and back post centres `x = 538.25`.
- Back view: raw `x = 668..992` (325 px across lanterns, ~284 px across posts), centre `x = 830`.
- Key heights from ground (`y = 485`): counter apron `y = 414`, counter top `y = 402`, shelves `y = 364` and `y = 328`, lowest valance tip `y = 276`, awning rod `y = 240`, sign bottom `y = 207`, post cap top `y = 131`, crest peak `y = 106`.

The full brief and proportions are in `assets/models/AR_WandsStaffsStall/asset-brief.md`.

**Taken from it**

- The full architecture, ornament layout, 8-stripe pattern, lighting and palette of [[wands-staffs-market-stall]].
- All three orthographic silhouettes, gated directly against cleaned mattes cut from the sheet.

**Not in it.** Inferred and recorded in the manifest and on [[wands-staffs-market-stall]]:

- Exact real-world scale (chosen as `5.04 m` = 18.0 studs to match Spellsmith's lobby stall and 5.5-stud player scale).
- Interior counter standing well depth and floor deck.
- Underside finish of the sloped roof deck and back of the curtains.
- Left side view (mirrored from the right side view except the asymmetric front awning charms).
- 3D relief depths of the baroque scroll crest, counter filigree and post plaques, and the 4-sided lantern cross-section.

## Decisions

- **2026-12-10 — Keep the turnaround sheet unchanged in `raw/`.** *Why:* source of record for [[wands-staffs-market-stall]] and its matte regeneration script (`build/make_matte.py`).

## Related

[[wands-staffs-market-stall]] · [[asset-kit]] · [[lobby]] · [[art-style]] · [[art-reference-star-staff-2026-12-08]]
