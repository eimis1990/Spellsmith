---
type: entity
tags: [map, enemies]
aliases: [Mission 1, Forest Path, First mission, First level, Deep forest, Magical forest]
updated: 2026-12-11
reviewed: true
---
# Mission 1: Forest Path

**This map was deleted on 2026-12-11.** Mission 1 is now the Studio-made map in `Map.Mission1B` at x 3000 (arrival (3000, 3.5, −2952), two Golden Key chests, the Boss Gate), which the wiki does not yet describe ([[open-questions]]); its first-run guide is on [[onboarding]]. This page keeps the first map's design for history: it was built by `studio/build_map.luau` north of the lobby, later moved to z −3000 in Studio, and no longer used. `build_map.luau` builds only the lobby since then ([[feedback-2026-12-11-mission-1-guide]]).

The first mission: a magical forest to explore, from the trail head behind the [[lobby]]'s portal to a sealed end wall. It is played as a run ([[missions]]): its 14 enemies are there once, the goal is to defeat the [[crystal-guardian]] in its court, and that completes the mission. Trails lead the way through it. They fork round an old grove, pass dead-end pockets, split round a ruined keep and wind through a rocky gorge to the boss. The big trees stand apart on open meadow, so players can also leave the trail and wander. The forest scenery is built from the Lantern Court library ([[asset-kit]]).

## Current design

Source: `studio/build_map.luau`. Coordinates are (x, z) in studs; the mission runs towards -Z. A player is 5.5 studs tall.

The 14 spawn markers use the animated Blender enemies, including the crystal crab in the court. Summoned green slimes use the same fern rig as the opening clearing. [[animated-forest-path-enemies-2026-12-08]]

**Shape**

| Measure | Value |
|---|---|
| Play area | x from -64 to 64 (128 studs), z from -41 (the wall behind the lobby's gate) to -512 |
| Arrival | (0, -48) at the trail head, facing -Z: where the lobby portal puts players (`PortalService.luau`) |
| Trails | Loam, about 14 to 24 studs wide: half-width 8 on the main line, 7 on the forks and through the ruins, 6 on the side paths. Drawn on the 8-stud tile grid with meadow transition tiles |
| Off the trails | Open meadow under big trees, walkable everywhere inside the walls |
| Bounds | Invisible walls at x = ±64 (one pair shared with the lobby), at z = -41 behind the lobby's gate, and at z = -512. At z = -41 the lobby's high stone wall (19.8 high) closes the south end: from the trail head it reads as the lobby's back wall with the gate's crown above it, and from the lobby it hides Mission 1 ([[lobby]]). A closer tree line (trunks about 14 studs apart) hides the side walls |

**Trails** (smooth curves through these points)

| Trail | Points (x, z) |
|---|---|
| Trail head to the fork | (0, -40), (0, -62), (-4, -84), (-4, -106) |
| West fork, through the fern hollow | (-4, -106), (-26, -124), (-36, -150), (-26, -176), (0, -186) |
| East fork | (-4, -106), (20, -122), (34, -148), (26, -176), (0, -186) |
| Through the frost glade to the ruins | (0, -186), (0, -214), (-8, -244), (4, -266), (30, -276), (38, -294), (10, -292) |
| Side path to the ice hollow | (-10, -230), (-30, -248), (-42, -262) |
| Ruins, west of the keep wall | (10, -292), (-14, -300), (-22, -322), (-18, -346), (-8, -362) |
| Ruins, east of the keep wall | (10, -292), (22, -308), (24, -330), (12, -352), (-8, -362) |
| Side path to the tower nook | (23, -332), (34, -342), (44, -350) |
| The gorge, the guardian, the sealed gate | (-8, -362), (-22, -376), (-14, -392), (10, -402), (14, -424), (0, -452), (0, -504) |

**Places along the way**

| Place | Centre, radius | What is there | Enemies (home) |
|---|---|---|---|
| Slime clearing | (-4, -84), 24 | Open meadow; a blossom tree at (28, -74) | 5 [[green-slime]]: (-12, -72), (6, -76), (-4, -90), (-16, -98), (8, -100) |
| Old grove | (2, -152), between the forks | Five tall oaks on a ring of radius 15 round a blossom tree, fallen petals, a stone | none |
| Fern hollow | (-36, -150), 12 | A pocket on the west fork | 2 [[green-slime]]: (-40, -146), (-34, -156) |
| Frost glade | (0, -214), 30 | Open meadow ringed by frosted spruces | 3 [[frost-slime]]: (-12, -206), (12, -210), (0, -226) |
| Ice hollow | (-44, -264), 12 | A dead-end pocket among frosted spruces | 1 [[frost-slime]]: (-46, -266) |
| Ruins | (0, -320), 30 | A broken paved plaza. A keep wall (a crenellated bay between tall piers at (0, -310) and (0, -342), a banner on each end pier, ivy) splits the way in two. Low and tall broken piers stand on a ring of radius 27 | 2 [[armored-golem]]: (-20, -322) and (20, -326), one on each side of the wall |
| Tower nook | (46, -352), 11 | A dead-end pocket: the stump of a watchtower (a tall and a low pier, ivy), a stone, a blossom tree | none |
| Gorge | z from about -356 to -440 | Boulder outcrops at about (8, -380) and (-14, -416) that the trail winds between, and 12 boulders among the trees | none |
| Guardian court | (0, -452), 36 | A paved court of radius 27. Tall piers with north-star banners stand on a ring of radius 33, open where the trail comes in and towards the gate | [[crystal-guardian]]: (0, -452) |
| End wall | z = -500 | Crenellated bays between tall piers from x = -80 to 80. The bay between the two bannered piers at x = ±16 is the sealed gate; a paved way leads to it from the court | none |
| Cliffs | z about -522 | Great boulders (fieldstones scaled 7 to 9.5) behind the end wall | none |

**The forest**

| Rule | Value |
|---|---|
| Spacing of big trees | 15 to 29 studs apart inside the play area, varying smoothly across the map (groves and open stands); 14 in the tree line along the side walls; 19 outside the walls |
| Keep clear | Trunks stand at least 4 studs plus their foot radius outside a trail's edge, and never in a clearing, inside the old grove's ring, within 9 studs of an enemy home, or in the view from the trail head to the first slimes |
| Species | Frosted spruces within about 44 studs of the frost glade and 20 of the ice hollow, fading out by 74 and 36. From z = -160 to -300 and in the gorge: spruce 55%, tall oak 25%, oak 20%. Elsewhere: oak 42%, tall oak 40%, spruce 18%. Three blossom trees placed by hand |
| Younger trees | Inside the play area only, at least 13 studs from any tree and 7 outside a trail's edge, none near the frost |
| Outside the walls | Trees continue to x = ±126 and from z = 108 to -556 |
| Ground cover | Grass tufts at the feet of about half the trees and rocks, on meadow only; fallen petals under the blossoms; 16 small stones |

| Tree (Lantern Court, `Kit.tree`) | Count | Scale | Height | Lowest leaves | Trunk foot |
|---|---|---|---|---|---|
| Oak | 73 | 1.45 to 1.8 | 58 to 71 | 30 to 37 | 8 to 13 |
| Tall oak | 86 | 1.4 to 1.75 | 62 to 78 | 29 to 36 | 8 to 13 |
| Spruce | 87 | 1.3 to 1.65 | 50 to 63 | 12 to 15 | 7.5 to 12.5 |
| Young tree | 20 | 1.05 to 1.3 | 26 to 31 | 15 to 19 | 7 to 10 |
| Blossom | 3 | 1.3 to 1.55 | 48 to 58 | 20 to 24 | 9 to 12 |

- 269 forest trees, 86 of them inside the play area, plus the lobby's four framing oaks. Measured in Studio on 2026-12-07, after the lobby rebuild redrew the random forest (see Decisions).
- Nothing solid stands on the trails: 554 points down their centre lines (a 6-stud lane) touched only the sealed gate at the very end. Checked before the redraw, not again since.
- No undergrowth, lantern posts, crystals, neon or lights.
- Every piece has the stud texture, as in the lobby ([[art-style]]).

**Ground**: Lantern Court tiles from x = -128 to 128 and z = 112 to -560 (2,688 tiles). Each tile corner is meadow, loam trail or paving, and a tile whose corners differ is a transition tile chosen by its corner mask ([[asset-kit]]). 14% of plain trail tiles are gravelly loam; 40% of the ruins' plain paving is fractured. Each plain tile draws its variant and turn from its own seed, so changes elsewhere never reshuffle it. A meadow-green slab just below the tiles fills the distance; it is four slabs round a hole under the lobby's stream and pond, where no tiles are laid ([[lobby]]). Ground stays flat at y = 0.

**Size**: 12,343 parts for the whole world: ground 2,671, forest 4,081, lobby 5,392, grass and petals 103, rocks 38, stonework 39, cliffs 14, bounds 5. 8,779 carry the stud texture. 188 Neon parts, all in the lobby: its pink crystals and its portal. No lights in the map; each client adds the portal's. Measured in Studio on 2026-12-08; recounted on 2026-12-09: 12,671 in `Map`, the lobby 5,720 ([[lobby]]).

**Music**: the Mission 1 track (adventurous enchanted forest) plays from the gate wall at z = −40 northward, crossfading from the lobby track ([[audio]]).

## Decisions

- **2026-12-07 — First mission built as a forest road with four encounters.** The encounters reuse the POC's enemies in the same order of difficulty ([[level-structure]]).
- **2026-12-07 — The boss guards the end gate.** *Why:* a clear finale before the gate.
- **2026-12-07 — Themed sections: frost glade for Frost Slimes, ruins for Golems.** *Why:* keeps the POC's link between where an enemy lives and what it is.
- **2026-12-07 — Trees in the margins, the dense forest outside the walls; a 32-stud straight road.** Superseded on 2026-12-07: the owner said it was "still a path with trees on the sides" ([[feedback-2026-12-07-deep-forest]]).
- **2026-12-07 — A deep forest instead of a road past one.** Giant trees fill the play area and their canopies close over the trail. *Why:* the owner wants to feel like walking in a forest. *Instead of:* lining a road with trees. Refined on 2026-12-07 by "An explorable forest" below: the trees are bigger and stand apart.
- **2026-12-07 — A winding trail inside a straight strip.** S-curves of up to 24 studs to either side, with trunks and haze cutting off long views. *Why:* the owner asked that the straight map not feel straight. *Instead of:* bending the strip itself, which would break the straight-line structure ([[level-structure]]). Superseded on 2026-12-07 by layout option B.
- **2026-12-07 — Fights happen in clearings on the trail.** *Why:* the forest is dense, and fights need room to dodge and to place Bursts and Vortexes.
- **2026-12-07 — Play area widened from 100 to 128 studs.** *Why:* room for the trail to wind with forest on both sides of it.
- **2026-12-07 — Cliffs only behind the end gate.** *Why:* the forest itself now closes the view at the sides.
- **2026-12-07 — Ground stays flat at y = 0.** *Why:* spell hits are tested in 2D ([[spell-system]]). Height comes only from trees, rocks and stonework.
- **2026-12-07 — Layout option B: forks, pockets, a keep and a gorge.** The trail forks round an old grove, side paths lead to dead-end pockets (fern hollow, ice hollow, tower nook), a keep wall splits the ruins, and boulder outcrops make an S-bend in the gorge. *Why:* the owner chose it from two drawn proposals ("Nice I like B"); measured on the plan, the typical clear view down the trail drops from 88 to 66 studs. *Instead of:* option A, a switchback swinging from wall to wall.
- **2026-12-07 — An explorable forest, not a path.** Big trees (50 to 78 studs tall) stand 15 to 29 studs apart on open meadow with nothing between them, so players can leave the trail and wander; trails guide but do not fence. *Why:* the owner said the forest was "just a path" and the trees "too small and in one place", and wants to wander in it ([[feedback-2026-12-07-explorable-forest]]). *Instead of:* close trunks and undergrowth that kept players on the trail.
- **2026-12-07 — Rebuilt from Lantern Court: no undergrowth, lanterns or neon.** Ground, trees, stonework, rocks and grass all come from the Lantern Court library; the stud-kit ferns, bushes, logs, mushrooms, lantern posts and crystals are gone. *Why:* the owner asked for the new assets, a polished and clean map with no "random unnecessary objects or neons" in a magical forest. *Instead of:* the stud-style kit. The magic comes from colour instead: blossom trees, frosted spruces, purple banners and a lilac haze ([[art-style]]).
- **2026-12-07 — Two more green slimes and one more frost slime, in the pockets.** The fern hollow and the ice hollow each reward the detour; 14 enemies in the mission instead of 11. *Why:* option B's pockets need a reason to visit.
- **2026-12-07 — Golems on either side of the keep wall.** (-20, -322) and (20, -326), moved from (-14, -316) and (14, -324). *Why:* the wall splits the ruins, so each path meets one golem.
- **2026-12-07 — No snow on the ground; frosted spruces mark the frost glade.** *Why:* Lantern Court has no snow tiles, and meadow tiles tinted white looked like rugs laid on the grass. *Instead of:* tinted tiles. Snow pieces are an open question.
- **2026-12-07 — Spruces lift their lowest branches to about 13 studs.** *Why:* walking under low branches buried the third-person camera in leaves.
- **2026-12-07 — A walled end instead of a gate arch.** Crenellated bays run right across the strip; the bannered bay in the middle is the sealed gate. *Why:* the library has no gate piece, and a wall reads clearly as the end of the mission.
- **2026-12-07 — Mission 1 starts behind the lobby's portal.** The mission gate stands at the back of the rebuilt [[lobby]]; a wall at z = -41 behind it closes the lobby, and the portal puts players at the trail head, (0, -48). The old garden-wall gateway and the circular lobby walls are gone. *Why:* the lobby plan puts the portal at the back of the lobby, and Mission 1 will be a place of its own, reached only through the portal ([[level-structure]]). *Instead of:* walking out of the lobby through an open gateway. The first slimes are no longer seen from the spawn; the nearest is about 27 studs from the arrival point.
- **2026-12-07 — The random forest was redrawn once.** Ground tiles now draw their variants from their own seeds, which changed the shared random sequence the trees draw from: 269 trees instead of 293, 86 instead of 97 in play. Trails, clearings, landmarks and enemy homes are unchanged, and the lobby draws from its own sequence. *Why:* accepted once so that later changes to the lobby or the ground no longer reshuffle the forest. *Instead of:* keeping the old draw order, which any new lobby piece would have broken again. Checked from the trail head and from above: the forest still reads as open stands of big trees.
- **2026-12-10 — Mission 1 separated 3,000 studs north of the lobby.** All Mission 1 geometry, ground tiles, enemy spawn markers, cutscene camera shots (`Cutscene.luau`) and `PortalTrigger.Arrival` shifted by `MISSION1_Z_OFFSET = -3000` (arrival at `(0, 3.5, -3048)`), with its own four bounds walls, its own meadow slab, and meadow + dense forest closing the south edge (`z = -3040..-2976`). *Why:* the owner did not want the lobby visible behind the player after teleporting into Mission 1 ("I still see my lobby behind my once I'm teleported it should not be the case, mission's 1 map should be separated map"). *Instead of:* keeping Mission 1 glued behind the lobby's back wall at `z = -41`, or splitting into a second Roblox place immediately (which cannot be playtested in Studio). *Superseded on 2026-12-11 by "The first Mission 1 map is deleted" below.*
- **2026-12-10 — Option B prototype ("Ancient Crossroads & Twin-Route Valley") built alongside original Mission 1.** Built at `ORIGIN = (3000, 0, -3000)` (`studio/build_mission1_option_b.luau`) from 57 additional modular pieces of the [[studded-map-pack]] in `Map.Mission1B` and `Map.Ground.Mission1B`, while keeping original Mission 1 intact at `(0, -3000)` (disconnected from the portal; its 14 markers archived in `workspace.EnemySpawns_OldMission1`) for owner approval. Features Arrival Glade `(3000, -2952)`, the Great Blossom Crossroads (`(3000, -3032)`), West Wing Frozen Brook & Frost Glade with `Snow Plank Bridge` and Ice Cavern Alcove (`KeyBox1`), East Wing Overgrown Watchtower & Keep with Sunken Reliquary (`KeyBox2`), Rune-Stone Bridge & Gorge River, dynamic `BossGate` (`locked` → `open` on 2 keys → `sealed` on arena entry), and a large octagonal Crystal Guardian Court (`~112×112` studs, nearly 4× the original court) with 15 enemies (5 Green Slimes, 4 Frost Slimes, 3 Armored Golems, 2 eastern Green Slimes, 1 Crystal Guardian) and a baked `640×800` minimap (`HUDArt.minimapMission1B`). *Why:* the owner found the original narrow corridor too basic and chose Option B to encourage exploration with key chests and a locked boss fight. *Instead of:* deleting original Mission 1 before approval. *Superseded on 2026-12-11 by "The first Mission 1 map is deleted" below: Option B is Mission 1.*
- **2026-12-10 — Option B enclosed Sunken Reliquary, warded key chests, and unobstructed South-facing Boss Gate.** Closed the Sunken Reliquary stone/vine walls flush on North, East, and South (with interior backup colliders) leaving a single West doorway at `(98, -112)` directly guarded by 2 Armored Golems (`GuardKey = 2`), and tagged 3 Frost Slimes across the Frozen Brook Bridge & Ice Cavern Arch (`GuardKey = 1`) to guard `KeyBox1`; encased both Creator Store treasure chests in shimmering cyan/violet `ForceField` `Ward` domes + floor rings. Rotated `Crystal Zone Gate` to face South toward approaching players (`yaw = 180`), lifted its crystal crest cleanly onto the top stone lintel for full doorway clearance, and mounted `BossGatePrompt` at eye level `(0, 4.2, -209.5)` (`MaxActivationDistance = 16`). *Why:* owner feedback on sneaking behind Golems for `KeyBox2` plus playtest catch of the low hanging gate sign and high prompt anchor. *Instead of:* leaving back gaps around the Reliquary or a low sign obstructing the gate arch.
- **2026-12-11 — The first Mission 1 map is deleted.** Its 2,337 ground tiles, 265 trees, foliage, rocks, stonework, cliffs, 4 invisible walls and old enemy markers went from the place (saved first as version 265), and its sections from `studio/build_map.luau`. *Why:* the owner: "Delete old mission 1 map which is not used anymore"; Mission1B replaced it. *Instead of:* keeping it far off in the place.

## Open questions

- Performance of 10,784 parts on phones was not measured. See [[open-questions]].
- No checkpoints; dying means going back through the lobby portal.
- Mission 1 is to move into a place of its own ([[level-structure]]). The trip there and back, dying and completion are built and work inside today's one place ([[missions]]); the place itself is the owner's to add.
- A tall pier stands at (0, −419), in the mouth of the Guardian's court beside the trail. Found on 2026-12-08 when a test camera ended up inside it; whether it is meant to stand there is not known.
- Whether Mission 1 keeps the stud texture: the owner asked for it in the lobby, and the shared `Kit` module put it on the forest too.
- Snow and ice ground for the frost glade needs new pieces in the library. See [[open-questions]].

## Related

[[level-structure]] · [[lobby]] · [[asset-kit]] · [[art-style]] · [[enemy-behavior]] · [[feedback-2026-12-07-deep-forest]] · [[feedback-2026-12-07-explorable-forest]]
