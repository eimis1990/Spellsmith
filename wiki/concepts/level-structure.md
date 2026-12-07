---
type: concept
tags: [map, progression]
aliases: [Level structure, Missions, Mission flow, World layout, Gates]
updated: 2026-12-07
reviewed: true
---
# Level structure

The world is a small circular lobby with a gate into Mission 1, and each mission is a straight path through the world that ends at a gate to the next mission.

## Current design

- **[[lobby]]**: a safe circular hub where players spawn, forge spells and test them on the training dummy. One gate leads into Mission 1.
- **Missions**: straight, wide corridors, each with its own theme, encounters that get harder along the way, a boss near the end, and an end gate. Mission 1 is [[mission-1-forest-path]].
- **End gates**: the gate at the end of a mission leads to the next one. Mission 1's end gate is sealed for now, because Mission 2 does not exist.
- **Width**: about three times wider than the owner's scene reference or more. Mission 1's play area is 128 studs wide, with a 16-to-24-stud trail winding through it.
- **Inside the environment**: a mission is walked through, not past: Mission 1's forest fills the whole strip and the trail winds between the trees, so the straight layout does not read as straight.
- **One place, one continuous world**: the lobby and Mission 1 are in the same place, joined by the gate. Players who die respawn in the lobby.
- **Generated, not hand-built**: each area is placed by `studio/build_map.luau` from the [[asset-kit]], so it can be rebuilt from the repo.

```
  forest ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ forest
   ( lobby ) ──gate──> [ Mission 1: trail winding through the forest ~~~ boss ] ──end gate──> (Mission 2, not built)
  forest ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ cliffs behind the gate
```

## Decisions

- **2026-12-07 — Lobby hub with straight missions and a gate at the end of each.** Owner's design. *Why:* simple to read and to extend one mission at a time.
- **2026-12-07 — Mission corridors are about three times wider than the reference.** Owner's request. Interpreted as a 100-stud corridor with a 32-stud road, so there is room to dodge and to place Vortexes and Bursts. Widened to 128 studs on 2026-12-07 so a narrower trail can wind with forest on both sides.
- **2026-12-07 — Mission 1 is a path through a forest.** Owner's request. Trees line and fill the margins, a dense forest stands beyond the play area, and cliffs close the view, as in the reference. Reworked on 2026-12-07 into a deep forest with a winding trail ([[mission-1-forest-path]]).
- **2026-12-07 — Straight missions must not feel straight.** Owner's request ([[feedback-2026-12-07-deep-forest]]). The strip stays straight; the path inside it winds, and the scenery blocks long views.
- **2026-12-07 — One continuous place for now.** *Why:* simplest; no teleports or loading. *Instead of:* a separate Roblox place per mission. Revisit when missions grow.
- **2026-12-07 — End gate sealed until Mission 2 exists.** What happens on reaching it is undecided; see [[open-questions]].
- **2026-12-07 — The POC arena is replaced.** The single arena ([[arena-map]]) became the lobby and Mission 1; its encounters moved into Mission 1 in the same order.

## Open questions

- What reaching an end gate does (mission complete, reward, unlock, teleport), whether missions have checkpoints, and whether a mission resets. See [[open-questions]].

## Related

[[lobby]] · [[mission-1-forest-path]] · [[asset-kit]] · [[art-style]] · [[progression]]
