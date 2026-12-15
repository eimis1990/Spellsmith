---
type: entity
tags: [map, workflow]
aliases: [Studded map pack, 1000+ Studded Map Pack, StuddedPack, Map pack, Bought assets, EmperorDrJack]
updated: 2026-12-15
reviewed: true
---
# Studded map pack

The "1000+ Studded Map Pack" by drjackkykill aka @EmperorDrJack, which the owner bought on BuiltByBit (seller: macvankiem). It has 1,000 modular map pieces in 20 biomes, built from anchored Plastic parts with Roblox's Studs surfaces, without meshes, textures or asset ids. Since 2026-12-07, 14 of its pieces are in our place at `ServerStorage.Spellsmith.StuddedPack`, and the [[lobby]] uses 10 of them for its stream, pond, waterfall, bridge, paths, gate stairs and three trees. The pack's licence forbids sharing the pieces, so they live only in the Studio place, never in this public repo.

## Current design

**Licence** (the pack's BuiltByBit Standard EULA notice): use in unlimited projects of the licence holder; modification, hosting and commercial use allowed; redistribution not permitted; reselling, transferring or sublicensing prohibited; the existing creator credit must not be removed or changed. For this repo that means:

- No piece, part list or generated import script may be committed. The pieces exist only in the place, which travels between machines through Roblox ([[architecture]]).
- Every piece keeps the credit: the library folder has the attributes `Product`, `Credit` ("drjackkykill aka @EmperorDrJack"), `Seller` and `License`, and every model has `Credit` = "@EmperorDrJack".
- The wiki may describe and name the pieces. It holds no screenshots of them.
- Nor does `raw/` (since 2026-12-15): an owner's screenshot that shows the pieces in a map is described on its wiki source page and kept on the owner's PC only, listed in `.gitignore`. Three of Mission 1 are kept that way (`raw/2026-12-11-screenshot-boss-gate.webp`, `-gate-river-walls.webp`, `-level-up-panel.webp`), as later sessions already did with others.

**Library**: `ServerStorage.Spellsmith.StuddedPack`, one Model per piece. Each keeps the pack's attributes (`PackId`, `Kind`, `Biome`, `PartCount`, `Grid`) and its PrimaryPart `Body`. `studio/build_map.luau` stops with an error naming the folder if it is missing.

| Piece | Pack id | Biome | Kind | Parts | In the lobby |
|---|---|---|---|---:|---|
| Autumn Maple | B02-038 | Deep Forest | Plant | 199 | 1, the south-east corner, scale 2.6 (the south-west one went on 2026-12-11) |
| Grass Stairs 16 | B01-007 | Grassland | Terrain | 54 | the gate's stairs, widened |
| Pond Tile 32 | B01-044 | Grassland | Water | 76 | the pond, east corner |
| River Corner 32 | B01-046 | Grassland | Water | 53 | not used |
| River Straight 32 | B01-045 | Grassland | Water | 47 | 3, the stream, cut to 16 wide |
| Waterfall Cliff 16 | B01-047 | Grassland | Water | 77 | at the west wall |
| Swamp Lamp Post | B10-030 | Murky Swamp | Decor | 9 | not used |
| Swamp Path Corner | B10-012 | Murky Swamp | Path | 12 | not used |
| Swamp Path Cross | B10-014 | Murky Swamp | Path | 19 | the crossroads |
| Swamp Path Straight | B10-011 | Murky Swamp | Path | 9 | 4 |
| Swamp Path T Junction | B10-013 | Murky Swamp | Path | 13 | not used |
| Swamp Pillar Lamp | B10-026 | Murky Swamp | Fence | 46 | 2, beside the crossroads |
| Swamp Plank Bridge 16 | B10-021 | Murky Swamp | Path | 72 | over the stream |
| Weeping Willow | B10-036 | Murky Swamp | Plant | 235 | by the pond, scale 2.6 |

**The pack's grid**: ground tiles are 32 × 32 and 4 thick, their pivot at the tile's centre and bottom, so the walkable top is 4 above it. River channels are 12 wide and centred on the tile, so river, pond and waterfall pieces line up. Path pieces are 16 × 16 with an 8-wide track and lie on a tile's top. Stairs rise 8. Our ground's top is y = 0, so the lobby puts water tiles at y −4 and path pieces at y 0. The pack's own zones put a waterfall 13 studs beyond its river tile's centre and 3.4 higher; the lobby copies that.

**How the lobby uses them** (`studio/build_map.luau`, lobby section): `packAt` clones a piece, applies the colour changes, scales it if asked, and places it in `Map.Lobby`. Changes made at build time, never to the library:

- `trimX` cuts each river tile across its channel to 16 wide (the channel and a 2-stud bank each side), so the stream takes 16 studs of the lobby instead of 32.
- The Grass Stairs' steps are 5 studs wider (16) and their grass-topped cheeks move 2.5 outward, to fill the gate's stair opening ([[mission-gate]]).
- Trimmed since 2026-12-11: the swamp paths' loose boards and stones are taken out (parts under 4 studs across), and the river and pond tiles' blue water slabs are replaced by Terrain water ([[lobby]]).
- Colours ([[art-style]]): the water pieces' turf takes the lawn's green (150, 196, 66); the swamp paths' browns are 30% lighter; glowing parts take the kit's lantern-glass colour, and the lobby's glow rule then makes them matt.
- The water pieces' thin parts (reeds and stems narrower than 1 stud, 92 parts in the lobby) carry `SpellsPass`, so spells fly over the stream ([[behaviors]]).
- The trees' leaves (the parts of a `Plant` piece that are green, or orange where the bark is a dull brown) do not collide and are left out of raycasts, like every canopy in the world: players walk through them, and spells, the aim and the camera pass.
- They keep the pack's material, Plastic with Studs surfaces; `Kit`'s "Studs" MaterialVariant is not put on them.

The lobby holds 1,176 of the pack's parts.

**The Battle Arena** (since 2026-12-12) uses the pack too, through `studio/build_arena.luau`, with the same rules: pieces cloned from the library at build time, scaled and recoloured there (trees' leaves to purple, teal or gold; the Ice Castle Tower to grey stone; crystals to violet or cyan), never edited in the library. Unlike the lobby it keeps the pack's Neon glowing. For it 16 more pieces were copied from the pack's place on 2026-12-12, with their attributes and the credit kept: Potion Stand, Witch Brew Stand, Fortune Teller Tent, Camp Tent, Bazaar Stall, Market Stall, Crooked Witch Tower, Broken Pillar Ruins, Crystal Shrub, Gem Sprouts, Open Geode, Plateau Block 32, Lantern Post, Tiki Torches, Fallen Crystal and Grassy Hill. The library held 131 pieces before (the table above lists the lobby's first 14; the missions' were copied in Studio) and 147 after ([[battle-arena-map]]).

**Getting more pieces**: open the pack's place ("1000+ Studded Map Pack.rbxl") in a second Studio window. Its pieces stand in `Workspace.StuddedMapPack.<biome>.Pieces`, 50 per biome. Copy a Model from there and paste it into our place's `ServerStorage.Spellsmith.StuddedPack`, then add `Credit` = "@EmperorDrJack" to it. On 2026-12-07 the 14 pieces were instead read through the Studio MCP and rebuilt in our place by generated scripts, which stayed on the PC and are not in the repo.

**Mission 3** (since 2026-12-13) uses the pack through `studio/build_mission3.luau`, with the same rules (cloned at build time, recoloured there, the credit kept, nothing committed): Giant Red Mushroom (caps to violet, spots to glowing cyan), Tall Blue Mushroom, Glow Spore Bush, Glow Sprout Patch, Mushroom Cluster, Mushroom Lamp Post, Cattail Clump, Tall Grass Clump, Swamp Fern, Mossy Boulder, Forest Boulder (to sandstone), Fallen Log, Bubbling Bog Pit, Fairy Ring Pool, Camp Tent, Fortune Teller Tent, Potion Stand, Lantern Post, Tiki Torches, Crystal Shrub, Gem Sprouts, Ice Crystal Cluster, Blue Crystal Spire, Purple Crystal Tree, Mega Crystal, Open Geode, Fallen Crystal, Crystal Pillar Lamp, Broken Pillar Ruins, Fallen Ruin Column, Vine Wall 16, the Crystal Zone Gate (the Ancient Runic Gate, scale 1.3) and the Crystal Zone Portal (the exit portal). All were already in the library ([[mission-3-map]]).

**Mission 2** is generated from the pack too since 2026-12-13, through `studio/build_mission2.luau` on the shared `MapBuilder`, with the same rules: Oak Tree, Birch Tree, Weeping Willow, Mangrove Tree and Withered Oak (leaves to the mire's greens), Giant Red Mushroom and Tall Blue Mushroom (to violet and blue, spots glowing), Mushroom Lamp Post, Swamp Lamp Post, Swamp Pillar Lamp, Haunted Lamp Post, Stone Lantern, Fairy Ring Pool, Glow Spore Bush, Glow Sprout Patch, Cattail Clump, Fern Cluster, Swamp Fern, Tall Grass Clump, Flower Patch, Mossy Boulder, Mossy Stump, Fallen Log, Broken Pillar Ruins, Tombstone Cluster, Crypt Mausoleum, Step Temple, Blue Crystal Spire, Purple Crystal Tree, the Haunted Zone Gate (the Boss Gate) and the Swamp Zone Gate (the sealed way on). The Studio-made Mission 2 it replaced, built by hand from the pack, is kept in `ServerStorage.Spellsmith.Backups.Mission2Studio` ([[mission-2-map]]).

## Decisions

- **2026-12-07 — The pack's pieces live only in the place.** They are copied into `ServerStorage.Spellsmith.StuddedPack` and never committed: no pieces, no part lists, no import scripts. *Why:* the licence forbids redistribution, and the repo is public. *Instead of:* rebuilding them from the repo, as the box kit's libraries are, which would publish them.
- **2026-12-07 — The creator credit stays on the folder and on every piece.** *Why:* the licence says the existing credit must not be removed or changed. *Instead of:* plain copies without attributes.
- **2026-12-07 — Only the pieces in use are copied.** 14 pieces: the six on the owner's screenshots and the ones they need (river straight and corner, waterfall, the other path shapes, a plain lamp post). *Why:* a small library is easy to keep track of and more can be copied at any time. *Instead of:* whole biomes, 50 pieces each.
- **2026-12-07 — Changes are made when the map is built, not to the library.** Cutting, widening, recolouring and `SpellsPass` happen in `studio/build_map.luau`. *Why:* the library stays as bought, and every change is in the repo and reproducible. *Instead of:* editing the pieces in Studio, which would leave the changes only in the place.
- **2026-12-07 — The trees at scale 2.6, their leaves walk-through.** The maples and the willow are placed at twice their first scale, and their leaves stop colliding when the map is built. *Why:* the owner asked for them about twice as large ([[feedback-2026-12-07-lobby-wall-and-casting]]); at that size their leaves hang over the lawn, the wall and the pond ([[lobby]]). *Instead of:* solid leaves, which would block players and spells under the low branches.
- **2026-12-10 — 57 more pack pieces copied for Mission 1 Option B (71 pieces total in `StuddedPack`).** Grassland tiles/paths/cliffs/trees, Deep Forest trees/foliage, Frozen Tundra snow/ice river/bridge/arch/pines/crystals/watchtower, Crystal Cavern arena tiles/walls/bridge/gate/portal/spires, Sakura Garden cherry blossom tree/peonies/lanterns, Jungle Ruins vine walls/columns/temple hut, and Coral Reef treasure chest were copied from the owner's open pack place into `ServerStorage.Spellsmith.StuddedPack` with `Credit = "@EmperorDrJack"` on every piece; six pieces whose `PrimaryPart` was tilted or off-centre were normalized to upright bottom-centre pivots. Nothing from the pack is committed to the repo; `studio/build_mission1_option_b.luau` references pieces by name only ([[mission-1-forest-path]]). *Why:* the owner asked to build Mission 1 Option B from the bought pack instead of hand-building assets. *Instead of:* building new box-kit geometry.
- **2026-12-15 — Screenshots that show the pack stay off GitHub, in `raw/` too.** Three screenshots of Mission 1 that a commit of 2026-12-12 had added to `raw/` were taken out of the branch's commits before the branch was pushed for the first time, and are git-ignored; the files stay on the owner's PC. *Why:* the repo is public, a push cannot be taken back, and the rule above already kept such screenshots out of the wiki; the owner, asked before the push, chose to leave them out. Sessions since 2026-12-12 had been leaving such screenshots out already. *Instead of:* pushing the commits as they were.
- **2026-12-12 — The arena's pieces were copied by a throwaway script, not kept.** A script read each piece's parts in the pack's place and rebuilt them in ours through the Studio MCP; it was not committed. *Why:* the licence forbids import scripts in the public repo. *Instead of:* a copy tool in `tools/`.

## Open questions

- Should the bridge's globes and the pillar lamps glow? By the lobby's glow rule they are matt ([[open-questions]]).

## Related

[[lobby]] · [[feedback-2026-12-07-map-pack-lobby]] · [[asset-kit]] · [[art-style]] · [[architecture]] · [[mission-gate]] · [[open-questions]]
