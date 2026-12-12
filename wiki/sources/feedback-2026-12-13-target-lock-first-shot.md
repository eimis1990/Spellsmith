---
type: source
tags: [combat]
aliases: [Target lock first shot, Oversized lock reticle]
updated: 2026-12-13
reviewed: true
---
# Feedback 2026-12-13: the target lock's first shot and its oversized reticle

The owner tried the target lock in Mission 1 ([[feedback-2026-12-12-target-lock]]): picking a target should also fire the first spell, and locking a far Frost Slime gave a reticle many times its size, with a pink, gold-edged ellipse on the ground round it. Saved unchanged in `raw/2026-12-13-feedback-target-lock-first-shot.md`; the two screenshots are not kept, because they show the licensed map pack's pieces ([[studded-map-pack]]).

The cause: the reticle was sized from the enemy model's bounding box, which holds a Frost Slime's aura disc (the slowing area, 24 studs across), so it reached its 48-stud cap; and the lock's `Highlight` outlined and tinted the whole model, aura disc included, drawn over everything.

## Current design

| The owner asked | Built | Page |
|---|---|---|
| A first shot when a target is set | A click or tap on an enemy locks onto it and casts the spell in hand at it, on desktop and touch | [[combat-and-controls]] |
| Fix the scaled-up target | The reticle is 1.3 times the enemy's body plus 20 px, hung on an invisible part of its own and drawn behind the player; the outline is gone | [[combat-and-controls]] |

## Decisions

- **2026-12-13 — Picking a target casts at it.** The owner's. Details on [[combat-and-controls]].
- **2026-12-13 — The lock's reticle fits the body and stays behind the player; no outline.** Claude's calls on the fix. Details on [[combat-and-controls]].

## Related

[[combat-and-controls]] · [[feedback-2026-12-12-target-lock]]
