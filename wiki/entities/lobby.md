---
type: entity
tags: [map]
aliases: [Lobby, Hub, Spawn, Spell Forge, Training corner]
updated: 2026-12-07
reviewed: true
---
# Lobby

The circular hub where every player spawns. It holds the Spell Forge and the training dummy, has no enemies, and opens through one gate into [[mission-1-forest-path]].

## Current design

Source: the lobby section of `studio/build_map.luau`. Coordinates are (x, z) in studs; -Z points towards Mission 1.

| Feature | Where | Notes |
|---|---|---|
| Stone plaza | centre (0, 0), radius 34 | Stone tiles, four rune tiles in the middle |
| Player spawn | (0, 16) | Faces the gate |
| Spell Forge | (-20, 2) | `forge_altar` facing the centre; press E within 14 studs to open the spellbook ([[hud-and-spellbook]]) |
| Training dummy | (20, 2) | Faces the centre ([[training-dummy]]) |
| Lobby gate | (0, -38) | `gate_arch` with an open, walk-through portal into Mission 1 |
| Fence ring | radius 38 | Head-high posts (5.5 studs) every 12 degrees with lanterns and banners; open for 60 degrees around the gate |
| Crystals | (-24, -18), (24, -18), (-22, 24), (22, 24) | Purple crystal clusters |
| Lantern posts | (-13, -30), (13, -30) | Either side of the gate |

- Invisible walls at radius 40 close the lobby except through the gate; players cannot leave over the fence.
- Giant trees enclose the lobby outside the ring, so it reads as a sunlit clearing in the forest.
- The first [[green-slime]] stands about 89 studs from spawn and is visible through the open gate, inside Fireball range (95).

## Decisions

- **2026-12-07 — A small circular lobby with a gate to Mission 1.** Owner's design.
- **2026-12-07 — The lobby is safe.** No enemies, and walls stop anything chasing a player in. *Why:* forging and testing spells needs quiet. This replaces the POC's safe zones and greeter slime ([[enemy-behavior]]).
- **2026-12-07 — Forge and dummy moved into the lobby.** *Why:* they are hub functions, not mission content.
- **2026-12-07 — First enemies are visible from spawn through the gate.** *Why:* the brief wants a first kill within about 10 seconds. Verified in playtest, again after the forest rework: Fireballs cast from spawn killed the nearest slime and unlocked Frost.

## Related

[[level-structure]] · [[mission-1-forest-path]] · [[training-dummy]] · [[asset-kit]]
