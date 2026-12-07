---
type: source
tags: [map, workflow]
aliases: [Map pack request, Bought assets request, Lobby water and bridge request]
updated: 2026-12-07
reviewed: true
---
# Feedback: use the bought map pack in the lobby, 2026-12-07

The owner bought a map pack, the "1000+ Studded Map Pack" ([[studded-map-pack]]), opened its place in a second Studio, and asked for pieces from it in the [[lobby]]: a path, a water corner, a bridge over the water, and the pack's stairs for the portal. Six screenshots showed the pieces meant. The text is stored unchanged at `raw/2026-12-07-feedback-map-pack-lobby.md`. The screenshots are not stored, because they show a paid pack whose licence forbids sharing it.

## Current design

**What the owner asked for**

- Find the pieces on the screenshots in the pack's place and use them in the lobby: a plank bridge with globe lamps, a weeping willow, a swamp path crossroads with pillar lamps, an autumn tree, a pond tile, and the stairs "Grass Stairs 16".
- "A nice path", "that water corner somewhere" and "that nice bridge over the water".
- "Nicer stairs for our portal".

**What changed because of it**

| Request | Change | Page |
|---|---|---|
| Use the bought pieces | 14 pieces copied from the pack's place into ours, at `ServerStorage.Spellsmith.StuddedPack`, with the creator's credit on each. They live only in the place, never in git | [[studded-map-pack]], [[architecture]] |
| Water corner, bridge over the water | A stream across the lobby from a waterfall at the west wall to the pond tile in the east corner. The main path crosses it on the plank bridge. The spawn circle and the training ground moved south to make room, and the lobby grew from z 80 to z 96 | [[lobby]], [[lobby-layout-plan]], [[training-ground]] |
| A nice path | The loam walks are replaced by the pack's swamp path pieces: from the bridge to a crossroads with two pillar lamps, branches to both markets, and on to the gate | [[lobby]] |
| Nicer stairs for the portal | The pack's Grass Stairs, widened, replace the gate's own stairs in the lobby | [[mission-gate]] |
| The trees on the screenshots | Two autumn maples in the south corners and the willow by the pond | [[lobby]] |
| (follow-on) | Test Spell's range is now 60 studs (`Config.TestRange`), so it still reaches the dummy from the forge across the stream, and spells fly through the stream's reeds | [[training-dummy]], [[behaviors]] |

## Decisions

- **2026-12-07 — Ingested.** The resulting decisions are on [[lobby]], [[studded-map-pack]], [[mission-gate]], [[training-dummy]] and [[art-style]].

## Related

[[studded-map-pack]] · [[lobby]] · [[lobby-layout-plan]] · [[mission-gate]] · [[training-ground]] · [[training-dummy]] · [[art-style]]
