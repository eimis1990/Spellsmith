---
type: source
tags: [effects, ui, progression]
aliases: [Enchant auras request, Aura per enchant level, Enchant dot exclamation, Feedback 2026-12-16 night]
updated: 2026-12-16
reviewed: true
---
# Feedback 2026-12-16 (night): an aura for every enchant level, and the "!" on the enchant dot

The night of 2026-12-16 the owner asked for two things, with a screenshot and four reference pictures: the Enchant button's red dot should carry the "!" the other red dots have, and enchanting should grow the item's aura level by level, one design for every item at each level but in each item's own colour, for the wand, the staff and the cape alike, "smooth and clean ... premium and polished", never "splashing fast", and fitted to the whole item rather than a spot in the middle of a staff. Saved unchanged in `raw/2026-12-16-feedback-enchant-auras.md`; the images are kept on the owner's PC only (git-ignored) and described there: a sword wrapped in smooth violet flames, three elemental swords (lightning, fire spiralling, ice), five elemental staffs with ribbons down their shafts, and four arrows in long soft columns of light with star flares.

## Current design

| Asked | Built the same night |
|---|---|
| "!" on the enchant red dots | The Gear tab pane's Enchant button had the only plain one (the forge list's and the menu's dots had "!"): it has the "!" now ([[gear-and-enchanting]]) |
| An upgraded aura at every level, "if an item can be enhanced 10 times we should create 9 more auras" | Levels run to +20. One aura grows at every level (denser, larger, brighter) and gains a layer every fifth: a sheath of soft light and slow motes from +1, a light from +3, ribbons spiralling round the item from +5 (two from +7, three from +12), calm flame tongues from +10, a turning four-pointed flare and halo at the crown from +15, a column of light and white-gold stars at +20 ([[gear-and-enchanting]]) |
| The same aura on every item, a different colour per item; staff and cape alike | Each wand and staff has two colours of its own (`Config.Enchant.colors`, from its crystals and effects); a cape uses its own colour and accent. The cape wears the same layers over its cloth, its ribbons weaving across its back |
| Taken from the reference pictures | The flames hugging the sword's edges (the flame tongues), the ribbons down the staffs' shafts (the spiralling ribbons), the arrows' columns and star flares (+20's column, +15's flare) |
| "not just splashing fast ... smooth and clean ... premium and polished" | Lifetimes of one to three seconds, drifts under a stud a second, ribbons turning at about a turn every 14 s with a glow travelling up them, soft images drawn for it with no hard edges (`tools/vfx/enchant_textures.py`); colour that holds by day instead of washing to white |
| "stretch nicely to fit the staff" | The aura measures each item along its length from its parts: its light fills the whole shaft from the grip's end to the crown, swells round a big crown, and its ribbons follow the item's outline |

**Claude's calls**: twenty steps from one design rather than twenty separate designs (each level visibly more, a new layer every five, at the grades the window already names); the colours of each item; the aura drawn by each client from attributes the server sets, so its ribbons can move every frame and it follows a running wizard; the forge in the Wizard Gear window drawing the aura's particles over the item, so a player sees the new level's aura the moment they enchant.

## Decisions

- **2026-12-16 — An aura at every enchant level, one design in each item's colours.** The owner's request; the design is Claude's. Recorded on [[gear-and-enchanting]].
- **2026-12-16 — The "!" on the Enchant button's dot.** The owner's call.

## Related

[[gear-and-enchanting]] · [[feedback-2026-12-16-gear-and-enchanting]] · [[wizard-capes]] · [[equipment]] · [[vfx-library]] · [[effects-and-audio]]
