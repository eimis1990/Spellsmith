---
type: source
tags: [map, effects, combat]
aliases: [Bigger training ground request, Fancy portal request, Wall behind the gate request]
updated: 2026-12-08
reviewed: true
---
# Feedback: a bigger training ground, a glowing portal, a wall behind the gate, 2026-12-08

The owner's next requests after the lobby wall and the casting rule. Before sending them, the owner had scaled up the training ground by hand in Studio. Stored unchanged at `raw/2026-12-08-feedback-training-ground-portal-wall.md`.

## Current design

**What the owner asked for**

- The training ground was scaled up by hand in Studio. Move the dummy and the area where spells work to match: both still had the old size and spot.
- Make the gate's portal glow and animate: "fancy", with particle effects.
- From behind the gate the player could see Mission 1's enemies. Wall that view off.

**What changed because of it**

| Request | Change | Page |
|---|---|---|
| Bigger training ground | The owner's size and spot are now in the map script: `training_ring` at scale 1.256 (`RING_SCALE`), centred at (−39.8, 56.2). Its lawn is 43.5 across and spells work within 21.7 studs of the centre. The dummy marker moved with it. Test Spell's range went from 75 to 80, because the forge's anvil is now 64.2 from the dummy | [[training-ground]], [[lobby]], [[training-dummy]], [[combat-and-controls]], [[hud-and-spellbook]] |
| Glowing, animated portal | In the lobby the portal, its swirl and the gold trim are Neon again (132 parts). On each client, `PortalEffects.luau` turns the swirl and makes the surface and a violet light breathe. It adds a spiral haze, sparkles pulled in from the rim, sparkles spilling out and rising from the threshold, and a soft aura. When someone steps through, the portal flashes for everyone and the others hear the portal sound | [[mission-gate]], [[effects-and-audio]], [[architecture]], [[art-style]] |
| Wall behind the gate | A high stone wall along the whole north edge at z −41: 8 sections 19.8 high between 9 piers 22.9 high, from new box-kit pieces `lobby_wall_high` and `lobby_wall_pier_high` (kit version 7) | [[lobby]], [[asset-kit]], [[art-style]] |

## Decisions

- **2026-12-08 — Ingested.** The resulting decisions are on [[lobby]], [[training-ground]], [[training-dummy]], [[mission-gate]], [[art-style]], [[asset-kit]] and [[effects-and-audio]].

## Related

[[lobby]] · [[training-ground]] · [[training-dummy]] · [[mission-gate]] · [[effects-and-audio]] · [[asset-kit]] · [[art-style]] · [[open-questions]]
