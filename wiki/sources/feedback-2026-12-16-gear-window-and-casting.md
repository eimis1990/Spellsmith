---
type: source
tags: [ui, combat, open-question]
aliases: [Gear window fixes, Avatar pose feedback, Empty slot Equip bug, Cast on key press request, Quick cast request, Feedback 2026-12-16 evening]
updated: 2026-12-16
reviewed: true
---
# Feedback 2026-12-16 (evening): the gear window's avatar and Equip, and casting on a key press

The evening after the gear screen was built ([[feedback-2026-12-16-gear-and-enchanting]]), the owner tried it and sent three points with five screenshots: the wizard's picture in the Gear tab looked broken (the staff stood up beside the face, the figure filling the circle to its edge) and should be zoomed out a little and hold its wand or staff "as it holds those in a game's safe zone (not fight ready pose)"; putting an item into an empty slot from the window did nothing; and spells should fire when their slot is pressed, at the locked target or else where the player aims, with the mouse only picking targets. While Claude worked, the owner asked for a suggestion instead: "maybe idea fire on spell slot press is wrong?"; to Claude's suggestion, quick cast, they answered "Yes, build it" in the conversation. Saved unchanged in `raw/2026-12-16-feedback-gear-window-and-casting.md`; the screenshots are kept on the owner's PC only (git-ignored) and described there.

## Current design

| Asked | What became of it |
|---|---|
| The avatar "a bit zoomed out", holding its wand or staff as in the lobby | Done the same day ([[gear-and-enchanting]]): the copy carries a staff exactly as the lobby does (the arm down, the staff ahead and pointing down, `CastGestures`' own resting carry) and a wand pointing out of the fist; it stands turned 30° to show the staff along its length, swaying 26° either way, and the camera stands back far enough for the whole sway, centred on the figure with its staff, so nothing is cut off; a drag still turns it all the way round, the camera backing off while the staff swings across |
| An item put into an empty slot from the window "fails and doesn't work" | Fixed the same day: the client's request helper passed on only two of its three values, so the slot never reached the server, which refused the request without a slot. Every weapon change in the window failed the same way; the checks had sent the request straight to the server and so never saw it. A new "gear:" check now clicks through the window's Change and Equip |
| Spells fire when their slot is pressed; a click only picks a target | Built the same day as Claude suggested (below), at the owner's "Yes, build it": quick cast ([[combat-and-controls]]); the tutorial's cast pointer now points at slot 1 with "1" ("TAP" on touch) ([[onboarding]]) |

**Claude's suggestion for casting** (built as suggested): cast on a press, as most action games do. A key 1–4 or a tap on a slot casts that spell at once (held, it keeps casting as the cooldown allows): at the locked target if there is one, otherwise where the player aims (under the mouse on a computer; on a phone the aim assist's enemy nearest the middle of the screen, else straight ahead). A click or tap on an enemy only locks it, undoing "Picking a target casts at it" (2026-12-13, [[combat-and-controls]]); a click on empty ground lets go. The last spell cast stays lit in the bar, its circle or crosshair still shows where the next one lands, and F or the gold Cast button repeat it. The cost: an area spell's circle can no longer be placed before committing; the other way, holding a key to see the circle and releasing it to cast, is slower and awkward on phones.

## Decisions

- **2026-12-16 — The avatar stands as in the lobby.** The owner's request; how it is framed is Claude's. Recorded on [[gear-and-enchanting]].
- **2026-12-16 — Quick cast.** The owner's request, then Claude's suggestion for how targeting works with it, which the owner approved ("Yes, build it"). Recorded on [[combat-and-controls]].

## Open questions

- Whether players miss placing an area spell's circle before it lands, now that a press casts at once ([[open-questions]]).

## Related

[[gear-and-enchanting]] · [[combat-and-controls]] · [[hud-and-spellbook]] · [[feedback-2026-12-16-gear-and-enchanting]] · [[feedback-2026-12-13-target-lock-first-shot]] · [[open-questions]]
