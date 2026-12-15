---
type: source
tags: [map, ui, workflow]
aliases: [New lobby layout, Lobby sketch 2026-12-15, Tutorial focus overlay, Dark overlay request]
updated: 2026-12-15
reviewed: true
---
# Feedback 2026-12-15: a new lobby layout, building the tower, a dark overlay for the tutorial

On the Windows PC, after pulling the redesign of the same day ([[feedback-2026-12-15-endless-tower-coop-gear]]), the owner drew a new lobby and asked for the tower to be built at once: "do all in phases without me, take your decisions on each larger implementation please playtest and do screenshots to check if visually game looks great", with no overlapping surfaces or stray pieces. Mid-build they asked for a dark overlay during the tutorial that leaves only the button and its arrow and key in view. Saved unchanged in `raw/2026-12-15-feedback-new-lobby-layout.md`, with the owner's drawing `raw/2026-12-15-art-new-lobby-layout.webp` and their outline of the old lobby `raw/2026-12-15-art-lobby-outline.webp`. Their screenshot of the old lobby from above shows the map pack's pieces and stays on the owner's PC (`raw/2026-12-15-screenshot-lobby-from-above.webp`, in `.gitignore`: [[studded-map-pack]]); it showed the walled court north of the stream with the gate and both markets, the training wing's four yards, the spawn star and the Cape Hall's long aisle to the east.

## Current design

What the drawing asked for, and what was built ([[lobby]]):

| The owner's drawing | Built |
|---|---|
| One wide plaza with the spawn in its middle | The plaza x −240 to 224, z 32 to 160, the spawn at (0, 96) in a round of loam, facing north |
| The infinite map straight north of the spawn, between brown walls, a chain of octagons | The [[endless-tower]] on the spawn's line, entered over the stream and bridge, through a funnel ([[tower-map]]) |
| "Co-op portal" at the corner where the map meets the lobby, angled | The mission gate at (−48, 60), turned to face the spawn; its sign "Missions" until the co-op project |
| Five training grounds on the left, two over three | Four, the existing yards in two rows of two, west of the spawn (the owner's choice of four, 2026-12-12; the drawing is "idea is like that") |
| Spells market and Wands & Staffs side by side, north-east | At (88, 40) and (128, 40), counters to the plaza, the salesmen moved with them |
| Capes exposition at the east end, two columns of ten | The Cape Hall turned north and south at x 160 to 224: two columns parted by a cross aisle from the arch, on the spawn's line, to the Rebirth Altar |
| Three leaderboards along the south edge | Power, Highest Stage and Rebirths at (−32, 150), (0, 150), (32, 150), facing the spawn |
| "Other offers to buy", an annex to the south-east, two rows of five | The shop's annex x 64 to 160, z 160 to 192, open to the plaza: the five passes in front, the bundles and potions behind, between them |
| No stream shown | The stream and its bridge kept as the tower's threshold (the approved design: "The bridge stays"), with a waterfall at each end |

The overlay ([[onboarding]]): while one of the tutorial's own pointers shows (the Spellbook button, the forge's rows, Forge & Equip), the rest of the screen goes 70% dark, four panes round a clear box about the gold ring; the ring, the arrow and the key cap stand over it. Not in a fight: a tower stage not yet cleared, a mission run or the Battle Arena.

## Decisions

- **2026-12-15 — The lobby is rebuilt to the owner's drawing.** *Why:* the owner: "we need new layout, more clear and better for players". Recorded on [[lobby]].
- **2026-12-15 — Four training grounds, not five.** *Why:* the owner chose four on 2026-12-12; a fifth in the lower row would have pushed the spawn and the tower east, and the owner said the drawing could be adjusted. *Instead of:* five, as drawn.
- **2026-12-15 — The stream stays as the tower's threshold.** *Why:* the approved design kept the bridge; crossing it marks leaving the lobby for the tower.
- **2026-12-15 — The tutorial's pointers dim the screen round their button, out of a fight.** The owner's request. *Why:* the owner: "this would increase the focus on what player needs to press". Claude's call: not during a fight or on the cast pointer, where the player must see the world. *Instead of:* "nothing dims" (2026-12-12, [[onboarding]]).

## Related

[[lobby]] · [[endless-tower]] · [[tower-map]] · [[onboarding]] · [[feedback-2026-12-15-endless-tower-coop-gear]] · [[wizard-capes]] · [[shop]]
