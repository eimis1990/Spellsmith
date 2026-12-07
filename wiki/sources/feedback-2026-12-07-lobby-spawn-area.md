---
type: source
tags: [map]
aliases: [Spawn area feedback, Lobby spawn redesign request, Dirt spawn circle request]
updated: 2026-12-07
reviewed: true
---
# Feedback: the lobby's spawn area, 2026-12-07

The owner found the area round the lobby's spawn random: borders in places with no reason, and paving meeting the loam walks unnaturally. They asked for a larger circle of dirt instead of the paving, and for the [[training-ground]] on the right side. Stored unchanged at `raw/2026-12-07-feedback-lobby-spawn-area.md`. The screenshot sent with it is not stored. It showed the spawn circle from the gate side, with its curb, its lanterns, the fences beside it and the practice ring on the right (west).

## Current design

**What the owner asked for**

- No random details round the spawn. The example given: borders (the stone curb and the short fence runs) placed for no reason.
- No paving at the spawn, because paving and dirt meet unnaturally. A somewhat larger circle of dirt instead.
- The new training ground from the asset library on the right side.

**What changed because of it**

| Request | Change | Page |
|---|---|---|
| No paving | The spawn circle is loam: every tile corner within 26 studs of (0, 40), about 52 across where the old paving was 32. Its edge is the same meadow-to-loam edge as the walks | [[lobby]] |
| No random borders | The curb and all four fence runs are gone. The four lanterns stand on the circle's diagonals. Grass tufts now grow only at the feet of the edge pieces (cliffs, parapet, oaks) | [[lobby]] |
| Training ground on the right | Placed at (−45, 28), its gap facing the spawn. It replaces the paved practice ring and its crates, and spells pass through its fence | [[lobby]], [[training-ground]] |
| (follows from it) | The game's dummy now has the training ground's wooden look | [[training-dummy]] |

## Decisions

- **2026-12-07 — Ingested.** The resulting decisions are on [[lobby]], [[training-ground]] and [[training-dummy]].

## Related

[[lobby]] · [[training-ground]] · [[training-dummy]] · [[lobby-layout-plan]] · [[open-questions]]
