---
type: source
tags: [effects, ui, workflow]
aliases: [Wand and staff colours request, Tier colours request, Ornaments on both sides request, Shop particles request]
updated: 2026-12-12
reviewed: true
---
# Feedback 2026-12-12: ornaments on both sides, a colour per tier, effects in the shop

The owner asked for three things: the wands' and staffs' ornaments on both sides, not only the front; colours that set the tiers apart and grow more impressive, instead of purple everywhere; and the items' particle effects shown in the Wands & Staffs shop, not only once bought. Two shop screenshots showed Suspended Focus from the front and from the back, and a sheet of five "epic" staffs was the inspiration for the staffs. Saved unchanged in `raw/2026-12-12-feedback-wand-staff-colours.md`, with the two screenshots; the staff sheet stays on this PC only (`.gitignore`).

## Current design

| The owner asked | Built | Page |
|---|---|---|
| Ornaments reflected on the opposite side | Every front-only ornament has a copy on the back: the crown bezels and stones, throat and grip lozenges, pommel lozenges and inlays on the wands, and on V the heraldry, its enamel stone, the star's heart and the horns' enamel channels and quills; the keystone, throat bezels and stones, wheel keystone, crescents, clasp, fillet and collar drop on the staffs | [[wand-upgrades]], [[wizard-staffs]] |
| Wand I as it is | Unchanged | [[wand-upgrades]] |
| Wand II: light blue diamond and handle, the ring's stones purple | Sky-blue main crystal and grip; the two stones on the crown ring stay violet | [[wand-upgrades]] |
| Wand III: green diamond, dark green handle, the purple stones lighter | Emerald focus, forest-green grip, the four small stones lilac | [[wand-upgrades]] |
| Wand IV: orange diamond, the two orbiting stones orange and glowing more, light orange handle | Orange focus, the satellites orange at glow 2.6 (the focus 1.27), a pale orange grip; their comet trails orange too | [[wand-upgrades]] |
| Wand V: dark grey handle, white diamond | White focus, charcoal grip | [[wand-upgrades]] |
| Staffs: more distinctive colours and materials, after the sheet; Staff I as it is | II frost, III grove, IV inferno, V celestial; Walnut Crook unchanged | [[wizard-staffs]] |
| (more impressive with each level) | The effects take each item's colour: II sky blue, III green, IV orange with small flames, V white and gold | [[vfx-library]] |
| Particle effects in the store too | The shop's turning model and the item reveal draw the item's particles over the 3D view | [[equipment]], [[item-reveal]], [[vfx-library]] |

Which sheet staff went to which of our staffs, and the colours not named (the staffs, the wands' enamel seats, the effects), were Claude's call: each staff was matched to its name, and the tiers share a colour between wands and staffs.

## Decisions

- **2026-12-12 — A colour per tier, shared by the wand and the staff of that tier.** II blue, III green, IV orange, V white with gold; tier I keeps the original purple. *Why:* the owner named these for the wands; giving the staff of each tier the same colour makes the tier readable at a glance across both tabs, and the sheet's frost, druid, inferno and celestial staffs map onto the four. *Instead of:* the sheet's Void Necromancer (black and violet), which would have kept a purple top tier.
- **2026-12-12 — Applied in the Studio build scripts, not in Blender.** *Why:* the place loads the five wand and five staff GLBs that the owner uploaded; mirroring ornaments and recolouring materials in `build_wands.luau` and `build_staffs.luau` keeps those uploads and stays reproducible from the repo. *Instead of:* re-exporting and re-uploading ten GLBs. The Blender kit and its preview sheets still show the one-sided, purple originals ([[open-questions]]).

## Related

[[wand-upgrades]] · [[wizard-staffs]] · [[vfx-library]] · [[equipment]] · [[item-reveal]] · [[art-style]]
