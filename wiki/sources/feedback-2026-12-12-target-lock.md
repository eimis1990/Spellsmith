---
type: source
tags: [combat, ui]
aliases: [Target lock request, Auto targeting request, Shield key G, Fire key F, Book title on phones]
updated: 2026-12-12
reviewed: true
---
# Feedback 2026-12-12: a target lock, F and G, the shield bar and the books on a phone

The owner's second round on the phone layout the same evening: the shield bar too big, the books' title lettering under Roblox's buttons, and aiming unclear on touch. They asked for a target lock on both platforms, with F to cast at the target and G for the shield on desktop. Saved unchanged in `raw/2026-12-12-feedback-target-lock.md`, with the Spellbook screenshot (`raw/2026-12-12-screenshot-spellbook-phone.webp`); the shield screenshot is not kept, because it shows the licensed map pack's pieces ([[studded-map-pack]]). Both screenshots again show the desktop layout on a phone-sized screen (the Swap button's R, labelled ability buttons), which the size-based phone layout of the same day covers ([[feedback-2026-12-12-mobile-hud]]).

## Current design

| The owner asked | Built | Page |
|---|---|---|
| The shield bar much more compact on phones, its top level with Roblox's buttons, half the height, no timer, only the progress line | 240 × 20 px with the emblem and the fill, at the top of Roblox's buttons, narrowed to stay clear of them; 380 × 42 with "SHIELD" and the seconds elsewhere | [[combat-and-controls]] |
| On phones the books' title turned 90° and centred on the left side of the book | The Spellbook's, the Spells Market's and Wands & Staffs' lettering stands on its side in the margin left of the book, reading upwards, centred on the pages' height | [[hud-and-spellbook]], [[spells-market]], [[equipment]] |
| Tap an enemy to track it, every spell aimed at it until it dies, another tap to switch; the same with the mouse on PC | The target lock: a click or tap on an enemy locks onto it and marks it with a turning red reticle (with a gold outline too, until 2026-12-13); casts follow it until it falls or goes 150 studs away. Since 2026-12-13 picking it also casts at it ([[feedback-2026-12-13-target-lock-first-shot]]) | [[combat-and-controls]] |
| On PC, F fires the selected spell at the target, G raises the shield | F casts at the locked target (held, it keeps casting; with no lock, at the cursor); G raises the shield | [[combat-and-controls]], [[onboarding]] |

## Decisions

- **2026-12-12 — A click or tap locks onto a target.** Claude's calls on the details. Details on [[combat-and-controls]].
- **2026-12-12 — F casts at the target, G raises the shield.** The owner's. Details on [[combat-and-controls]].
- **2026-12-12 — On phones the shield bar is a slim line.** The owner's. Details on [[combat-and-controls]].
- **2026-12-12 — On phones the books' titles stand on their side.** The owner's; reading upwards is Claude's call. Details on [[hud-and-spellbook]].

## Related

[[combat-and-controls]] · [[hud-and-spellbook]] · [[feedback-2026-12-12-mobile-hud]]
