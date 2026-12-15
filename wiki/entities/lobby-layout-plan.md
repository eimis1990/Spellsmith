---
type: entity
tags: [map, open-question]
aliases: [Lobby layout plan, Lobby plan, Lobby rebuild, Portal dais, Spells Market, Wands Market, Practice Ring, Spawn Circle]
updated: 2026-12-15
reviewed: true
---
# Lobby layout plan

The Wands Market of this plan has been called Wands & Staffs since 2026-12-08 ([[lobby]]). The plan for the [[lobby]] after the owner's lobby reference ([[art-reference-lobby-2026-12-07]]): a paved spawn circle facing a walk to a portal on a stair dais, the Spells Market (the Spell Forge) on the left, the Wands Market on the right, and the training dummy beside the Spells Market. The lobby becomes a place of its own, and one portal serves every mission: it opens the player's mission map and teleports them to the mission they pick ([[level-structure]]). Drawn to scale on 2026-12-07, answered by the owner the same day ([[feedback-2026-12-07-lobby-decisions]]), and built the same day inside today's place, with the [[mission-gate]] for the portal arch. The lobby as built is on [[lobby]]; the differences from this plan are listed below. Still to do: splitting the places (step 1 of the build order) and the vendor wizards of phase 4; its water was built on 2026-12-07 from the owner's map pack ([[studded-map-pack]]).

## Current design

Status: built on 2026-12-07 (steps 2 and 3 of the build order, and the water of step 4), with the changes in the next table. The drawing is `wiki/entities/lobby-layout-plan.svg`, with north (−Z) at the top; its numbered callouts match the zones below. It shows the plan, not the build.

**Where the build differs from the plan**

| Zone | Plan | Built |
|---|---|---|
| 1 Spawn Circle | Paved octagon 32 across with a curb, centre (0, 40); lantern posts at (±17, 34) and (±17, 46) | A round of loam about 52 across, no curb (owner, after the first build: [[feedback-2026-12-07-lobby-spawn-area]]), centre (0, 58), south of the stream; sigil 12 across as planned; lanterns on stone pedestals (`gate_pillar`, scale 1.2) on its diagonals at (±22, 36) and (±22, 80) |
| 2 Walk and court | Walk 12 wide; paved court x ±16 from z 8 to −8; lantern posts at (±14, −6); crystals at (±19, −18) | The map pack's swamp path, 8 wide, over the stream on a plank bridge, a crossroads at (0, −8) with branches that run in under both markets' counters, two pillar lamps at (±10.5, 2.5); no court; lantern pedestals at (±17.5, −16.5), where the owner moved them; no crystals (the owner removed them) |
| 3 Portal Dais | 12 landing blocks, 3 Lantern Court stair lanes, a 28-tall arch with a 16 × 20 opening; tall piers at (±20, −32) | The [[mission-gate]] at scale 1.25 (37.4 tall, opening 15 × 18.1), climbed by the map pack's Grass Stairs instead of its own; standing against the high wall on its own platform (the 8 landing blocks that continued its landing out to x ±36 went on 2026-12-08); tall bannered piers against the wall at (±40, −36), each with a large crystal cluster on top |
| 4, 5 Markets | Stalls at (±40, −8), aprons at (±32, 4), tall bannered piers at (±48, 10) | Stalls at (±43.4, −8) facing their path, which runs in under the counter; no aprons, the stalls stand on the lawn (owner, after the map-pack build: [[feedback-2026-12-07-lobby-wall-and-casting]]); crates at their sides; no tall pier. The Wands Market rack now displays the five [[wand-upgrades]]. |
| 6 Practice Ring | Paved ring r 8 at (−44, 26); dummy 32 studs from the counter | Since 2026-12-12 a training wing grown west and south of the lobby, with four of the box kit's long [[training-ground|training grounds]] in two rows of two and a dummy in each, their gates on a lane from the spawn ground; their lawns are the only places in the lobby where spells can be cast. Before it, the fenced yard at (−39.8, 56.2) and scale 1.256 (2026-12-08), then a square one at (−36.5, 64) (2026-12-11) |
| 7 Edges | Parapet along z −36 and down the east side; young trees at (±44, −26); fences at z 60 | A high wall (19.8) along the whole north edge behind the gate instead of the north parapet (the corner cliffs that first stood there went on 2026-12-08); instead of the east parapet, a stone wall 9.8 high with piers down both sides, running on to the high wall, and along the south edge; tall oaks at (±52, −24), the map pack's autumn maples at (±54, 84) and its willow at (50, 47); no fences; 44 flower patches and 10 bushes |
| 8 Stream and pond | From a waterfall in the north-west corner south to a pond r 9 at (−46, 58), x about −58 | Across the lobby on z = 24, from the map pack's waterfall at the west wall to its pond tile in the east corner (x 32 to 64); built on 2026-12-07 ([[studded-map-pack]]) |
| All | Lobby z −40 to 80; new pieces in the smooth Lantern Court style; the portal, sigil, lanterns and crystals glow | Lobby z −40 to 96; new pieces in the box kit, water, bridge, paths and stairs from the map pack; every piece has studs; only the pink crystals and the portal glow, and the portal turns and sparkles (owner) |

![Lobby layout plan, top-down](lobby-layout-plan.svg)

Coordinates are (x, z) in studs on the shared 8-stud tile grid ([[art-style]]); −Z is north, behind the portal. The ground is flat at y = 0 everywhere except the dais. The lobby fills x −64 to 64 and z −40 to 80 (128 × 120 studs; today's lobby is about 82 across). The reference is read as the view from a player standing on the spawn and looking north.

| # | Zone | Where | What is there |
|---|---|---|---|
| 1 | Spawn Circle | centre (0, 40) | Paved octagon 32 across (flats at x ±16, z 24 and z 56) with a low stone curb on the five edges no walk leaves from. A gold star sigil, r 6, in the middle. SpawnLocation at (0, 40) facing −Z. Lantern posts at (±17, 34) and (±17, 46) |
| 2 | Main Walk and Stair Court | z 24 to −8 | Loam walk 12 wide (x ±6) to z 8, then a paved court, x ±16, from z 8 to −8. Lantern posts at the stair foot (±14, −6); crystal clusters beside the stairs at (±19, −18) |
| 3 | Portal Dais | x ±24, z −24 to −40 | 12 `lc_landing_full_block` (top at y 8), climbed from z −8 by 3 `lc_stair_five_rise_lane` (x ±12). Portal arch at (0, −32) facing +Z: 28 wide, 4 deep, 28 tall (top at y 36), opening 16 × 20. Stepping into its swirl opens the list of the player's unlocked missions and teleports them to the one they pick; the plate names their next mission ("Mission 1" for now). Tall piers with north-star banners at (±20, −32); lantern posts at (±14, −26). Big trees close the view behind the dais |
| 4 | Spells Market (the Spell Forge) | stall (−40, −8) | Market stall 16 × 8 turned to face the spawn; paved apron r 12 at (−32, 4); tall bannered pier at (−48, 10); crates by its inner end. The counter holds the forge prompt (E, 14 studs). The model stays `Map.Lobby.SpellForge` with its invisible part `Anvil`, so the client needs no change |
| 5 | Wands Market | stall (40, −8) | The mirror: apron (32, 4), bannered pier (48, 10), crates. Dressing only until wands are designed |
| 6 | Practice Ring | (−44, 26) | Paved ring r 8 with the dummy in the middle, facing the Spells Market. It is 32 studs from the counter, so Test Spell (`TestRange` 45 in `Config.luau`) reaches it from the stall ([[training-dummy]]) |
| 7 | Edges | x ±64, z −40 to 80 | `lc_wall_garden_parapet` bays with `lc_pier_low` at the stations: along z −36 from x ±28 to ±60, and down the east side (x 60) to z 28. Framing tall oaks at (±56, 68), young trees at (±44, −26), two fence runs at z 60 (x ±12 to ±28), white flowers on the lawns. Invisible walls all round |
| 8 | Stream and pond (phase 4) | x about −58 | From a waterfall in the north-west corner south to a pond, r 9, at (−46, 58). Open lawn until then |

**Heights** (the player is 5.5)

| Thing | Height in studs |
|---|---|
| Dais top | 8 (five treads of 1.6) |
| Portal arch | 28 above the dais, top at 36; opening 20 tall |
| Tall pier on the dais | 16.2, top at 24.2 |
| Market stall | roof about 11, sign to 15 |
| Lantern post | about 7 |
| Garden parapet, low pier | 5.6, 7.7 |
| Framing oaks | about 57 |

**Distances**: spawn to the portal 72 studs, about 4.5 s at walk speed 16; spawn to each market apron about 48; Spells Market counter to the dummy 32.

**Pieces that already exist in Lantern Court** ([[asset-kit]])

| Piece | Used for | Count |
|---|---|---|
| `lc_tile_paver`, `lc_tile_meadow`, `lc_tile_loam` and their transition tiles | Octagon, court, aprons, ring; walks; lawns | the lobby's 240 tiles |
| `lc_landing_full_block` (8 × 8 × 8, walking surface at y 8) | The dais | 12 |
| `lc_stair_five_rise_lane` (8 wide, rises 8 over 16 along −Z) | The stairs | 3 |
| `lc_pier_tall` with `lc_banner_north_star` | Dais and market banners | 4 |
| `lc_wall_garden_parapet` with `lc_pier_low` | Edge walls | 4 bays, 6 piers |
| `Kit.tree` kinds `tall_oak` and `young` | Framing oaks, north lawns | 2 and 2 |
| `lc_ivy_coping_spill`, `lc_grass_meadow_tuft`, `lc_bloom_fallen_petals` | Greenery on walls and lawns | a few |

**New pieces to make** in the Lantern Court style (smooth, bevelled, colours baked in), where its Blender source lives. Made on 2026-12-07 in the box kit instead ([[asset-kit]]): the market stall with both sets of goods, the spawn sigil and the curb. Taken from existing box-kit pieces: the [[mission-gate]] as the portal arch, its lantern pedestals and the box kit's `lantern_post` as lanterns, `fence_post` and `fence_segment`, `crystal_cluster` in the gate's pink, crates, `flower_patch` and `bush`. Not made: the portal's motion, vendor wizards, water.

| Piece | Size in studs | Count |
|---|---|---|
| Market stall: counter, purple and white striped awning, two hanging lanterns, sign board; goods are spellbooks and potions, or a wand rack | 16 × 8, roof 11, sign to 15 | 2 |
| Portal arch: stone with gold trim, star crest, name plate. Modelled on 2026-12-07 from the owner's gate sheet as [[mission-gate]] (box kit, no studs): 32 × 16 × 29.9 with its own stair platform, opening 12 × 14.5. Its pieces are in the place at `ServerStorage.Spellsmith.MissionGate`. Which size wins is open | 28 × 4 × 28, opening 16 × 20 | 1 |
| Portal swirl: an effect in the opening that starts the teleport. The gate's swirl is static parts named `Portal` and `Swirl`; the motion and the teleport are not made | 16 × 20 | 1 |
| Lantern post with a warm glow | about 7 tall | 8 |
| Spawn sigil: gold ring and four-point star set in the paving | r 6 | 1 |
| Stone curb for the octagon | 8 long, about 1 high | 5 edges |
| Wooden fence segment | 8 between posts | 4 |
| Purple crystal cluster | 3 to 6 tall | 3 |
| Crates, white flower patches | player scale | a few |
| Vendor wizards with hat and robe (phase 4) | 5.5 | 2 |
| Water: channel, banks, waterfall, pond (phase 4) | 8 wide | 1 set |

**Build order**

1. **Split the places.** The lobby becomes the experience's start place and Mission 1 gets a place of its own, each built by its own script in `studio/` from the shared `src/`. Both places need Lantern Court, shared as a package. Progress moves to a DataStore so it survives the teleport ([[progression]]). The portal opens the mission list, with one entry for now ([[hud-and-spellbook]]). Teleports only work in the published experience, not in Studio playtests ([[architecture]]).
2. **Layout from existing pieces**: ground (octagon, walks, court, aprons, ring), the dais and stairs, parapets, piers and banners, trees, invisible walls, the spawn at (0, 40). Until the new pieces exist, the two bannered dais piers frame the portal, the brazier forge stands at the Spells Market, and the Wands Market apron stays empty. The dummy marker moves to (−44, 26). Playtest in the published game: spawn, the forge prompt, Test Spell from the stall, the portal to Mission 1 and back.
3. **New pieces**: stalls, the portal arch and swirl, lantern posts, sigil, curb, fences, crystals, sign boards.
4. **Water and people**: the stream, waterfall and pond, vendor wizards, brick tiles for the walks. Done on 2026-12-07: the stream, waterfall and pond, from the owner's map pack, and its path pieces instead of brick tiles. Not done: the vendor wizards.

Done out of order on 2026-12-07: steps 2 and 3 were built inside today's place, before step 1, because the owner asked to start building the lobby. The portal moves players to Mission 1 within the place until the split ([[lobby]]).

**Since 2026-12-15** the lobby follows the owner's drawing of a new layout instead ([[feedback-2026-12-15-new-lobby-layout]], `raw/2026-12-15-art-new-lobby-layout.webp`): this plan is history ([[lobby]]).

## Decisions

- **2026-12-07 — Layout drawn from the owner's lobby reference.** The reference is read as the view from the spawn: the portal dais to the north, the Spells Market to the west, the Wands Market to the east, the spawn circle in front. *Why:* the owner asked for a layout to follow when building the lobby, and the image already places each piece. The first draft put the dais on today's gateway line so that only Mission 1's first trail point would move; that reason was superseded on 2026-12-07 by "The portal teleports" below. *Instead of:* moving Mission 1, which would have changed every enemy home and trail.
- **2026-12-07 — The dummy stands in a practice ring beside the Spells Market.** The reference shows no dummy. *Why:* Test Spell only works within 45 studs of the dummy, and players use it from the forge. *Instead of:* a practice yard behind the spawn, out of Test Spell range.
- **2026-12-07 — The Spells Market keeps the forge's names.** The stall model is `SpellForge` with an invisible part `Anvil` holding the prompt. *Why:* the client finds the prompt at `Map.Lobby.SpellForge.Anvil.ForgePrompt`, so no code changes. Superseded on 2026-12-08 by "The Spells Market sells runes and ready spells" below: the `Anvil` and its prompt are gone; the model keeps the name `SpellForge`.
- **2026-12-07 — Phase 1 uses only pieces that exist.** *Why:* the layout can be played and judged before any new art is made, and new Lantern Court pieces need Blender and the library's source, which are not on the Windows PC. Since the places split, this is step 2 of the build order.
- **2026-12-07 — The portal teleports to the mission's own place.** The dais has no back stairs, and big trees close the view behind it. *Why:* the owner decided that the lobby and each mission are separate places ([[level-structure]]). *Instead of:* the first draft's walk-through arch with stairs down into Mission 1, which put the first slimes in sight of the dais.
- **2026-12-07 — One portal for every mission.** Stepping into the portal opens a list of the player's unlocked missions; picking one teleports them to its place. The plate names the next mission. *Why:* the owner chose it ("Yes, one portal"); it matches the reference's single "Mission 45" portal and keeps the lobby the same size whether there are 5 missions or 100. *Instead of:* a gate per mission in the lobby.

- **2026-12-07 — Solo runs for now.** Up to about 20 players share a lobby server; each goes into their own mission run, a server of their own. Party maps, to play with friends, may come later. *Why:* the owner: "Let's do solo for now" ([[feedback-2026-12-07-lobby-decisions]]). *Instead of:* the proposal that friends standing in the portal go together.
- **2026-12-07 — The portal opens a mission map.** A spiral web of missions round the lobby, each a square picture with its number above; locked missions dark with a lock ([[hud-and-spellbook]]). *Why:* the owner's design. *Instead of:* a plain list.
- **2026-12-07 — Only the pink crystals glow.** *Why:* the owner: "Glow only in those pink diamonds, don't add random glow." *Instead of:* this plan's proposal that the portal, sigil, lanterns and crystals glow. Superseded in part on 2026-12-08 by "The portal glows after all" below.
- **2026-12-08 — The portal glows after all.** The owner asked for the portal to glow and animate, with particles ([[mission-gate]]). The sigil and lanterns stay matt. *Why:* the owner's request, which settles this plan's open question on the portal's look. *Instead of:* a portal that marks itself by motion alone.
- **2026-12-07 — Built with the mission gate and box-kit pieces, studded.** The gate stands on the dais at scale 1.25, so its landing (8.1) is level with the landing blocks (8) and its opening (15 × 18.1) is close to the planned 16 × 20; it brings its own stairs, so the Lantern Court stair lanes are not used. The stall, goods, sigil and curb were made in the box kit. *Why:* the owner asked to use the new gate asset and as many existing assets as possible, with a stud texture; the box kit runs in Blender on this PC, while Lantern Court's Blender source is not here. *Instead of:* the 28-tall arch and new smooth Lantern Court pieces.
- **2026-12-07 — Wands are presets of forged spells.** Two wands to start, four slots each ([[spell-system]]). The Wands Market is where more wands will come from. *Why:* the owner's design. Until then the stall is dressing.
- **2026-12-07 — Phase 4's water is built from the map pack, across the lobby.** The stream runs east from a waterfall at the west wall to a pond in the east corner, crossed by the main path on a bridge; the spawn circle and the training ground moved south and the lobby grew to z 96 ([[lobby]]). The walks are the pack's path pieces, which settles the open question of the walk surface. *Why:* the owner asked for the pack's water corner, bridge and path ([[feedback-2026-12-07-map-pack-lobby]]); the planned course down the west side would have crossed the training ground. *Instead of:* the plan's west-side stream with a pond at (−46, 58); or brick tiles for the walks.
- **2026-12-08 — The Spells Market sells runes and ready spells.** The owner settled this plan's open question: the market is a shop opened at its merchant, the forge opens from the HUD anywhere, and coins buy runes and ready spells for good, opened by level ([[spells-market]], [[lobby]]). *Instead of:* the plan's proposal of spell charges spent at a forge on the counter.
- **2026-12-15 — The plan gives way to the owner's drawing.** *Why:* the owner: "we need new layout, more clear and better for players". *Instead of:* the plan's court and spawn circle, rebuilt piece by piece since 2026-12-07.

## Open questions

The calls still open on this plan, also listed in [[open-questions]]:

- **First kill.** The brief wants a first kill within about 10 s. The clock now starts on arriving in Mission 1, where the nearest slime is about 27 studs from the arrival point.

## Related

[[lobby]] · [[feedback-2026-12-07-lobby-decisions]] · [[art-reference-lobby-2026-12-07]] · [[studded-map-pack]] · [[mission-gate]] · [[art-reference-mission-gate-2026-12-07]] · [[level-structure]] · [[architecture]] · [[mission-1-forest-path]] · [[training-dummy]] · [[hud-and-spellbook]] · [[asset-kit]] · [[art-style]] · [[progression]] · [[open-questions]]
