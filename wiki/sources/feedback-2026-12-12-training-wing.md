---
type: source
tags: [map, workflow]
aliases: [Training wing request, Four training grounds request]
updated: 2026-12-12
reviewed: true
---
# Feedback 2026-12-12: four long training grounds

The owner asked for the lobby's training side to grow, with four training grounds where there was one, so more players can train at once, and chose a layout from three Claude drew. Saved unchanged in `raw/2026-12-12-feedback-training-wing.md`.

## Current design

| The owner asked | Built | Page |
|---|---|---|
| Extend the lobby's training side, and change nothing else | The training wing: the lobby's south-west corner grown west to x −176 and south to z 160, walled like the rest. The spawn ground, stream, markets, gate and walls elsewhere did not move | [[lobby]] |
| The same ground with a dummy inside | Each yard is the square yard's checkered lawn, fence and dressing, with a training dummy in the middle | [[training-ground]], [[training-dummy]] |
| Not square but a rectangle, longer on the entrance side, the width as now | `training_long`: 69 along the side with the gate, 45 deep as the square was | [[training-ground]] |
| Four of them, so more players can train at once | Two rows of two; every gate opens onto one lane of loam running west from the spawn ground. Spells work on all four lawns, and Test Spell aims at the nearest dummy | [[lobby]], [[combat-and-controls]] |
| (The layout) B: 2×2 south-west | As drawn: the first yard where the square one stood, its east edge on the same line | [[lobby]] |

How long the long side is was not said: Claude made it 69 studs (23 checks), about 1.5 times the 45 of the width.

## Decisions

- **2026-12-12 — The owner chose layout B.** Two rows of two in a wing grown west and south, every gate on one lane from the spawn ground. *Why:* four yards of 45 × 69 do not fit in the lobby's south half (128 × 64), so the lobby had to grow; B keeps the training on its old side, puts the first yard where the square one stood, and is the shortest walk (the farthest gate about 155 studs from the spawn). *Instead of:* A, a row of four west along the stream (the farthest about 300 studs away), or C, two rows south of the spawn ground (the old yard's spot left empty).

## Related

[[lobby]] · [[training-ground]] · [[training-dummy]] · [[combat-and-controls]] · [[onboarding]]
