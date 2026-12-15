---
type: entity
tags: [map, effects]
aliases: [Battle Arena map, Arena map, Tournament stage, Ring wall, Holographic wall, Map.Arena]
updated: 2026-12-12
reviewed: true
---
# Battle Arena map

The map of the [[battle-arena]], built from the owner's concept art (`raw/2026-12-12-battle-arena-concept.webp`) by `studio/build_arena.luau`: a round island of checkered grass at x −3000, far west of the lobby, under a purple starry night. A square white stone tournament stage with a spire at each corner stands in the middle of a ring 260 studs across, walled by glowing holographic glass with runes circling it; a sparse set of ruins, crystals, columns and two raised plateaus gives cover inside. The safe zone round the ring holds the spawn pads, the portal back to the lobby, market stalls, two towers, spectator stands with a scoreboard, blocky trees and a cliff wall. Its pieces of the owner's map pack live only in the place ([[studded-map-pack]]).

## Current design

**Built by** `studio/build_arena.luau`, run in Edit mode; safe to re-run (it rebuilds `Map.Arena` and `Map.Ground.Arena` only, and `build_map.luau` leaves both alone). Walkable surfaces go in `Map.Ground.Arena`, where spells look for the floor. 9,805 parts (about 10,500 before 2026-12-13). It ends with `MapBuilder.unflicker` (2,559 faces drawn back), so no two faces flicker in one plane ([[mission-2-map]]). Studs: the `Studs` MaterialVariant (as in the lobby) on every part but the stage's tiles, the glass and the glowing parts.

**Marks the game reads**: `Map.Arena`'s attributes `ArenaCentre` (−3000, 0, 0), `RingRadius` 130, `ArenaRadius` 222, `StageTop` 5.4 and `Arrival` (26 studs in front of the return portal, facing the centre); the spawn pads in `Map.Arena.Spawns` (attribute `Spawn`); the prompt in `Map.Arena.ReturnPortal`; the text in `Map.Arena.Scoreboard`. Textures with `ScrollU`/`ScrollV`, images with `Spin` and parts with `Bob` are moved by the client ([[battle-arena]]).

Positions below are from the centre: angle in degrees (0 east, 90 south, 270 north) and distance in studs.

| Part | What | Size and place |
|---|---|---|
| Ground | A grass disc in the training lawn's light green (128, 168, 36) under see-through dark checks (`arena_checker`), 8-stud checks, a check corner at the centre, as on the lobby's training ground (the owner, 2026-12-12) | radius 256, top at y 0 |
| Stage | A stone plinth, 7 × 7 smooth tiles with dark joints, a dark lip broken by the steps, five steps 24 wide on every side, low cheeks beside them | 84 × 84, floor at 5.4; the steps reach 12 out |
| Spires | At each corner: a plinth 8 wide, a shaft narrowing in three steps (5.6 × 15, 4.4 × 12, 3.3 × 9) with bands, and a four-sided point 9 tall | 4 above the stage's corners, 48.5 tall |
| Stage circle | The astral magic circle, lilac, its two layers turning | 46 across, on the stage |
| Ring wall | 96 panels of Neon glass, gold north and south to lilac east and west, in three bands fading upward (transparency 0.74, 0.83, 0.9); a skin of rising light (`arena_flow`, 6 studs a second); two rows of runes (`arena_runes`) at heights 4.5 and 19, turning opposite ways (2.5 and 2 studs a second); a glowing edge on top; a glowing lip at the foot with sparkles rising from every third piece; a rune band on the ground inside, turning slowly | radius 130, 24 tall; players walk through, spells stop on the glass |
| Crystal lamps | The pack's Crystal Pillar Lamp (scale 2.3) with a violet light and a pillar of light 70 studs tall above it | 11, every 30° but 90 (the arrival's view), radius 132.5 |
| Gates | Two stone pillars with cyan crystals and a teal board: "SAFE ZONE" read from inside, "COMBAT ZONE" from outside | 45, 135, 225, 315 |
| Cover (since 2026-12-13, "objects that would help to hide, to climb up") | Built of stud stone like the stage, lilac trims, cyan rune strips: two **watchtowers**, 12 square and 24 tall, four flights of twelve half-stud steps (4 wide) winding round them on pillared landings with rails 3.6 tall, a crenellated top with a banner (red east, blue west); two **terraces**, 32 × 14, 8 tall north and 6 south (lower where arriving players look in), stairs down both ends, a parapet of merlons towards the stage, a back wall; four **L walls**, two arms 14 long and 9 tall, each with a window 3 wide, merlons, the corner towards the stage, two stone blocks in the shelter; four **rune obelisks**, 13 tall, a glowing band and a cyan gem | towers 0 and 180 at 96; terraces 270 and 90 at 98; L walls 45, 135, 225, 315 at 84; obelisks 22.5, 157.5, 202.5, 337.5 at 72 |
| Spawn pads, healing (since 2026-12-13) | A stone rim, a dark green top, a glowing green ring and the grove magic circle (leaves in a heptagram) in green, a green light, soft green motes rising; attribute `Heal`. A player standing on one is healed ([[battle-arena]]) | 6: 0, 40, 75, 105, 140, 180, at 164 |
| Return portal | The pack's Crystal Zone Portal (1.5) on the solar circle in orange, the prompt "Return to the Lobby", a sign "TO THE LOBBY" | 90, at 182 |
| Stands | Six stone tiers with wooden benches in nine straight runs | 240 to 300, from 170 out |
| Scoreboard | "WIZARDS BATTLE ARENA", "ACTIVE COMBATANTS: N" (kept by the server), "CURRENT MATCH: FREE-FOR-ALL", a bar, "SAFE ZONE OUTSIDE RING"; two floodlight towers either side | 270, at 204, 38 up |
| Towers | The pack's Ice Castle Tower (1.7) turned to grey stone with a purple roof; the Crooked Witch Tower (1.8) | 226 and 312, at 192 |
| Stalls and tents | Potion Stand, Witch Brew Stand, Fortune Teller Tent, Market Stall, Bazaar Stall, Camp Tent (1.4), facing the ring | 196, 160, 122, 22, 340, 58 |
| Lights | 16 Lantern Posts (1.6) and 4 Tiki Torches (1.3) | 150 out; by the stalls |
| Banners | Poles with red (east) or blue (west) cloth, a gold band and emblem | 9, at 176 |
| Trees | Oak, Birch and Autumn Maple (1.9 to 2.4) with purple, teal or gold leaves, leaves walk-through | about 22, at 192 to 206, none by the stands and towers |
| Cliffs | The pack's Cliff Wall 16 (3.4) turned inwards, taller crags behind every third | 28, at 228 |
| Edge | An invisible wall 80 tall | 212 |
| Sky decor | Eight floating rune cubes, glowing violet and teal; the client bobs and turns them | 150 to 200 out, 34 to 52 up |

**Textures** (drawn by `tools/vfx/arena_textures.py`, uploaded 2026-12-12; the working files are in the git-ignored `assets/vfx/out/arena/`):

| Name | Id | What |
|---|---|---|
| `arena_checker` | `rbxassetid://109564228413130` | 2 × 2 checks, the dark ones (60, 110, 20) at 40 % over the lawn green |
| `arena_runes` | `rbxassetid://79687611019646` | Eight glowing glyphs in a strip, white on nothing |
| `arena_flow` | `rbxassetid://119001809109144` | Soft streaks of light with faint scan lines, white on nothing, tiling |

**Minimap**: `HUDArt.minimapArena` (`rbxassetid://87096739898493`, baked again on 2026-12-13 for the new cover; `rbxassetid://86994982243149` before), baked on 2026-12-12 with `tools/ui_art/bake_hud_map.py --region -3256 -256 -2744 256`, the ring then drawn on it in lilac (the glass barely shows to the bake's rays). `HUDController`'s `MINIMAPS.arena` maps it; the minimap switches to it west of x −1500.

**The pack's pieces** it uses that were copied into the place for it on 2026-12-12: Potion Stand, Witch Brew Stand, Fortune Teller Tent, Camp Tent, Bazaar Stall, Market Stall, Crooked Witch Tower, Broken Pillar Ruins, Crystal Shrub, Gem Sprouts, Open Geode, Plateau Block 32, Lantern Post, Tiki Torches, Fallen Crystal and Grassy Hill (the last few unused since the ring was thinned) ([[studded-map-pack]]).

## Decisions

- **2026-12-12 — The arena is built by a script, from procedural parts and the map pack.** `studio/build_arena.luau`, like `build_map.luau` for the lobby. *Why:* the world stays reproducible from the repo (AGENTS.md), and the pack's pieces stay in the place. *Instead of:* building it by hand in Studio, as the missions were.
- **2026-12-12 — A square stone tournament stage with corner spires.** *Why:* the owner asked for "that tournament arena from a dragon ball z anime", and the concept shows a square tiled stage with steps and four spires. Built as a generic stone fighting stage in the concept's form, with no names or marks from the show. *Instead of:* a round stage.
- **2026-12-12 — The ring is 130 studs out, the arena 212.** *Why:* the concept's ring is several times the stage across; 260 studs gives room for up to ten wizards and for meteors and vortexes, and the safe zone round it room for pads, stalls and stands. Claude's call.
- **2026-12-12 — The wall is glowing glass that players walk through and spells cannot pass.** *Why:* the concept's "holographic circle wall"; a solid wall would trap fallen players' respawns, and spells flying out would reach the safe zone. *Instead of:* a ForceField-material wall, which barely showed from a distance (tried first).
- **2026-12-12 — The wall made more magical.** Light rising through it, two rings of runes circling it the opposite ways, sparkles rising from its foot, a turning rune band on the ground and pillars of light over the crystal lamps. *Why:* the owner: "make the magical wall more magical, it looks just like simple border now". *Instead of:* plain glowing glass.
- **2026-12-12 — Checkered grass, no paths.** *Why:* the owner: "don't need those brown paths just do a grass same chess grid style like we have a training ground in lobby". The checks are a texture over the stud ground, not parts: the lobby's 3-stud checks would take thousands of parts across the arena, so the arena's are 8 studs. *Instead of:* dirt walks, paths and stepping stones (the first build).
- **2026-12-12 — Sparse cover, the same all round.** *Why:* the owner: "make less random objects inside battle circle". *Instead of:* the first build's 30 or so scattered crystals, shrubs, boulders, walls and patches.
- **2026-12-12 — The arena glows.** Its wall, crystals, lamps, pads and gates use Neon and lights. *Why:* the concept is a magical night scene full of glowing things; the lobby's rule that only the pink crystals glow is the lobby's ([[art-style]]). *Instead of:* matt pieces as in the lobby.
- **2026-12-12 — A night look of its own.** *Why:* the concept's purple starry sky; the client swaps it in like a mission's look ([[battle-arena]]).
- **2026-12-12 — Arrivals stand 26 studs in front of the portal, and no lamp stands on their line of sight.** *Why:* in the first playtest the camera behind a player arriving 12 studs out sat inside the portal's glowing gate and showed white, and a lamp blocked the view into the ring. *Instead of:* arriving at the portal.
- **2026-12-13 — Cover that is used: towers, terraces, L walls, obelisks.** Built in stud stone like the stage, symmetric, and each piece for one thing: a tower to climb and shoot from, a terrace for high ground, an L to hide in, an obelisk to duck behind near the stage. *Why:* the owner: "it has many random objects in whole map... think of objects that would help to hide, to climb up, maybe a tower with stairs circling around to reach a top" ([[feedback-2026-12-13-arena-trail-select-music]]). *Instead of:* the map pack's plateaus, ruins and crystals. Supersedes "Sparse cover, the same all round" in what stands there; it stays the same all round.
- **2026-12-13 — Rails 3.6 tall on the towers.** *Why:* a playtest walk went up the first flight and over the landing's 2.4-stud wall, which a character steps over. *Instead of:* low rails.
- **2026-12-13 — The spawn pads heal, in green.** *Why:* the owner: "those glowing circles on ground in safe zone could be green and if player steps it starts healing player". *Instead of:* cyan spawn pads that only marked where players came back.

## Related

[[battle-arena]] · [[feedback-2026-12-12-battle-arena]] · [[studded-map-pack]] · [[art-style]] · [[magic-circles]] · [[lobby]] · [[asset-kit]]
