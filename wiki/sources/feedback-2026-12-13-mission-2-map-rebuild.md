---
type: source
tags: [map, enemies, ui, effects]
aliases: [Mission 2 rebuild request, Fix the Mission 2 map]
updated: 2026-12-13
reviewed: true
---
# Owner feedback, 2026-12-13: fix the Mission 2 map

After Mission 3, the owner sent four screenshots of Mission 2 and asked for its map to be fixed: most stairs could not be climbed, the target reticle still grew very large on big enemies, many walls had gaps, and the whole map should get Mission 3's clean look (no overlaps, perfect walls, nice water, a sky and lighting to match, particles where they make sense). Enemies also seemed "stupid": they fought one at a time at a key, and noticed a player only close up. Saved unchanged as `raw/2026-12-13-feedback-mission-2-map-rebuild.md`.

## What was done

| Asked | Done |
|---|---|
| Stairs that work | The map is rebuilt by `studio/build_mission2.luau` on the stud-tile grid Mission 3 uses: every change of floor has stairs of half-stud steps between walls, four flights in all, each walked up with the keyboard in a playtest ([[mission-2-map]]) |
| A small reticle, always | The lock's reticle is a 58-pixel ring at the body's middle, the same size near or far on any enemy ([[combat-and-controls]]) |
| Perfect walls, no gaps or overlaps | Rock columns round every tile's open edge with invisible bounds over them, the sanctum's own walls, nothing hand-placed; a scan found no hole beside any floor ([[mission-2-map]]) |
| Mission 3's clean look, nice water, sky, lighting, particles | The same layout and heights, rebuilt clean: Terrain water in the stream, the pond and the moat, a sunset sky and dusk lighting (`Config.Missions[2].look`), fireflies, mist and spores ([[mission-2-map]], [[missions]]) |
| Enemies that fight together and notice sooner | The alarm: an enemy that sees or is hit by a player calls the others within 48 studs and its chest's other guards, and keeps calling while it fights; Missions 2 and 3's enemies notice from 42 to 46 studs (34 to 38 before), their chest guards from 40 (30 before) ([[enemy-behavior]]) |

The shared builder that Mission 3 used, now `MapBuilder.luau`, builds both maps ([[architecture]]). The old Studio-made map is kept, out of the world, in `ServerStorage.Spellsmith.Backups.Mission2Studio`.

## Checked

In Studio playtests on the Windows PC with saving switched off in the place's copy, then put back with `tools/push_src.py`: see [[mission-2-map]].

## Related

[[mission-2-map]] · [[enemy-behavior]] · [[combat-and-controls]] · [[missions]] · [[feedback-2026-12-13-mission-2-enemies-and-map]]
