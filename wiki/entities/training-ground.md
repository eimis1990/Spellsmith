---
type: entity
tags: [map]
aliases: [Training ground, Training ring, training_ground, training_ring, Practice yard, Fenced ring, Checkered lawn]
updated: 2026-12-11
reviewed: true
---
# Training ground

The fenced practice yard from the owner's training ground image ([[art-reference-training-ground-2026-12-07]]): a round lawn of light and dark green checks, a two-rail wooden fence of 20 posts with a gap at the front, a wooden training dummy with a star on its chest in the middle, and a few daisies and grass tufts. It was modelled piece by piece in the Blender box kit ([[asset-kit]]), so `Kit.build` can place it. Its pieces are in the place's asset library, `ServerStorage.Spellsmith.TrainingGround`. Since 2026-12-11 the [[lobby]] uses a square version of it (`training_square`, 45 a side) in the west of its south half, beside the spawn ground, with the game's [[training-dummy]] in the middle; the dummy has the kit's wooden look.

## Current design

Status: modelled, exported to KitData, loaded into the place and in its asset library; placed in the [[lobby]] by `studio/build_map.luau`, and its dummy is the game's training dummy. Review sheet: `assets/kit/previews/training.jpg`: a hero view from the front like the owner's image, the top and front views, then every piece.

**Use**: `Kit.build("training_ground", cframe)` builds the whole round yard with its dummy. `Kit.build("training_ring", cframe)` builds the same without the dummy, and `Kit.build("training_square", cframe)` the square yard without the dummy, for a spot where the game's own dummy (an enemy record built by `EnemyService`) stands in the middle. The origin is the ground under the centre of the lawn, and the gap in the fence faces −Z. `scale` works as for every kit asset.

**Scale**: measured on the image in checker cells: the lawn is about 11.5 cells across, the dummy 1.75 cells tall and the fence 1.2. One cell is 3 studs, which makes the dummy about a player's height.

**Size** (studs; the player is 5.5)

| Measure | Value |
|---|---|
| Footprint | lawn 34.6 across (radius 17.3); 35.1 including the posts (at scale 1; in the lobby it stands at 1.256) |
| Lawn | 0.3 thick, lying on the ground. Checks 3 × 3, with a check corner at the centre; the check with corner (3i, 3j) is light when i + j is even. Checks at the edge are cut along the circle with flat wedges |
| Fence | 20 posts on a circle of radius 17, 17.5° apart; posts 1.2 square and 3.5 tall, caps 0.7 square up to 3.72; two rails 0.45 deep, the upper from 2.18 to 2.91 up, the lower from 1.06 to 1.69 |
| Gap | at the front, 27.5° of the circle: 8.1 between the post centres, 6.9 clear |
| Dummy | 5.34 tall on the lawn's top (5.64 above the ground). Round base 2.6 across and 0.42 tall; post 0.85 square; body 1.55 wide, 1.95 tall, 1.2 deep, from 1.97 to 3.92; arms 4 across, 0.75 square, 0.15 under the body's top; a round neck; an octagonal head 1.04 across and 1.17 tall. A cream star 1.0 wide and 1.28 tall on the body's front |
| Dressing | three daisies about 1.1 tall (two white, one lilac) and four grass tufts about 1.4 tall, where the image has them |
| Parts | 371: 255 blocks, 96 wedges, 20 cylinders; 349 without the dummy |

**Pieces** (all in `assets/kit/kit.py`, category `training`)

| Asset | What it is | Size (x × y × z) | Parts |
|---|---|---|---:|
| `training_floor` | The checkered lawn | 34.6 × 0.3 × 34.6 | 164 |
| `training_post` | Fence post with its cap and a board seam on its outer and inner faces; its front faces out of the ring | 1.2 × 3.72 × 1.24 | 4 |
| `training_rails` | The two rails of one span, 4.27 long, reaching 0.15 into the posts at both ends | 4.27 × 1.85 × 0.45 | 2 |
| `training_dummy` | The dummy on its base, facing −Z | 4 × 5.34 × 2.6 | 22 |
| `training_flower` | A daisy: stem, two leaves, five round white petals round a yellow middle, tilted 35° to its front. The lilac one is the same asset with `colors = { white = "tg_lilac", flower_yellow = "tg_peach" }` | 0.82 × 1.17 × 0.7 | 9 |
| `training_tuft` | Three pointed blades in a fan facing the front, two more across it | 1.55 × 1.4 × 1.1 | 10 |
| `training_ring` | Assembled, without the dummy | 35.1 × 3.72 × 34.8 | 349 |
| `training_ground` | Assembled, with the dummy in the middle | 35.1 × 5.64 × 34.8 | 371 |
| `training_floor_square` | The square checkered lawn: 15 × 15 checks of 3 studs, the centre a check's centre | 45 × 0.3 × 45 | 225 |
| `training_rails_square` | The two rails of one span of the square fence, 4.65 long | 4.65 × 1.85 × 0.45 | 2 |
| `training_square` | Assembled square yard, without the dummy: the lawn, 30 posts 5.55 apart on a square 44.4 across (just inside the lawn's edge), their rails, and the dressing at 1.2 times its round-yard distances; a gap of two spans (11.1) in the middle of its front (−Z) side | 45.7 × 3.72 × 45.7 | 485 |

**In the lobby** (since 2026-12-11): `training_square` at full size, centred at (−36.5, 64) (`YARD_X`, `YARD_Z`), the west 40% of the lobby's south half, named `Map.Lobby.TrainingGround`, its gap facing east towards the spawn at (24, 64). Its lawn runs x −59 to −14 and z 41.5 to 86.5, with about 8 studs of lawn to the stream's bank and the walls. It is sunk 0.27 into the ground, so the lawn's top is 0.03 up and the aim circle (0.09) and the spells' ground effects show on it. Every part above the lawn (posts, rails, daisies, tufts) has the attribute `SpellsPass`, so spells fly through the fence while players still collide with it ([[behaviors]]). The game's dummy stands in the middle on the Dummy marker, facing the gap; `EnemyService` builds it from `training_dummy` ([[training-dummy]]). Its square lawn (22.5 either way from the centre in x and z) is the only place in the lobby where spells can be cast ([[lobby]]). The map script works out the cast square, the sink and the dummy's marker from `YARD_X`, `YARD_Z` and `YARD_HALF`. The round `training_ring` is no longer placed.

**In the place's library**: `ServerStorage.Spellsmith.TrainingGround`, beside Lantern Court and the gate's `MissionGate`. `Parts` holds `training_floor`, `training_post`, `training_rails`, `training_dummy`, `training_flower`, `training_flower_lilac` (the daisy with the lilac colours) and `training_tuft`; `Assemblies` holds `training_ground` and `training_ring`. 940 parts in all. Each model has a `KitAsset` attribute with its asset name (`training_flower` for the lilac one), and its pivot is the ground point under it. Copy one into `Workspace` to use it by hand. The folder is generated by `studio/build_kit_libraries.luau` from Kit and KitData and replaced on every run, so changes are made in `kit.py`, then KitData is imported and the script re-run.

**Assembly** (`training_ring` in `kit.py`): the lawn at the origin; posts at ±13.75° + 17.5° × k (k = 0 to 9) round the circle, measured from the front towards +X; a rail span between each pair of neighbouring posts (19, none across the gap); daisies at (12.7, 9.6), (11.4, 10.6, lilac) and (−11.3, −8.7); tufts at (9, 13), (−9.8, 12.5), (12.8, −7.8) and (−10.2, −10.1). `training_ground` adds the dummy at the centre on the lawn.

**Look**: SmoothPlastic with the lobby's stud texture on every block (the lawn, posts, rails, body and arms); wedges and cylinders have none. No glow. Colours from the image, darkened a little so the review sheet matches it (palette `tg_*` on [[art-style]]). The lawn, posts, rails and dummy are solid; the seams, star, daisies and tufts never collide and are ignored by raycasts.

**Checked on 2026-12-07**: the review sheet against the owner's image (proportions, colours, the dummy's pieces, where the dressing stands); `Kit.build` of each assembly in Studio, in a running playtest's server datamodel, on an unparented copy of the repo's Kit and the training assets of the new KitData: part counts and shapes as above, bounding boxes 35.1 × 5.6 × 34.8 and 35.1 × 3.7 × 34.8, 204 parts with the stud texture, the lilac recolour. The new KitData only adds to the old one: every existing asset and colour is unchanged. Later the same day, with the new KitData in the place: both assemblies built by the place's own `Kit`, and a copy of `training_ground` looked at in Studio's renderer from the front, close to the dummy and through the gap (`assets/kit/previews/training_studio_check.jpg`): the stud texture on the lawn, posts, rails and body, the seams, the star, the daisies and tufts all show as on the sheet. The copy was removed afterwards. Not checked then: walking on it and casting at its dummy. Placed in the lobby and checked in a Studio playtest on 2026-12-07: looked at from above, from the spawn through the gap and close to the dummy; Test Spell from the forge and a Fireball through the south fence both hit the dummy. Again after the move south of the stream: Test Spell from in front of the forge counter, 54.3 studs away, flew over the stream and through the fence and hit the dummy. Again on 2026-12-08 at the owner's size: looked at from above, the lawn 0.03 above the ground, the fence clear of the lobby wall, a Fireball cast 19.8 studs from the centre, and a click 23.5 studs out refused. Not checked: walking into the fence and through the gap. The square yard on 2026-12-11: `kit.py` run, KitData imported, placed in the place and looked at from above and at an angle; its bounding box 45.7 × 3.7 × 45.7; `CastZones` allows casting on its lawn and refuses it outside. Not checked: its review sheet (the sheet still shows the round yard), `studio/build_kit_libraries.luau` (the library does not hold it yet), a cast at its dummy, walking through its gap.

## Decisions

- **2026-12-07 — Modelled piece by piece from the owner's image.** A lawn, a post, a rail span, the dummy, a daisy and a tuft, plus two assemblies, with and without the dummy. *Why:* the owner asked for this design for the training ground, in headless Blender as with the gate. *Instead of:* the box kit's existing `fence_post` and `fence_segment` (5.5 tall, 8 apart, with leaves and lanterns), which do not look like the image.
- **2026-12-07 — One checker cell is 3 studs.** *Why:* the dummy then comes out at 5.3, about a player's height and close to the game's dummy (6 tall), and the fence at 3.7, below a player's shoulder as on the image. *Instead of:* 2-stud cells (the stud grid), which would make the dummy 3.5 tall, or 4-stud cells, which make the yard 46 across, too big for the practice ring's spot.
- **2026-12-07 — The lawn's edge is cut along the circle.** Each check that crosses the circle is cut along the chord of the arc (within 0.07 studs of the circle), as blocks and one flat wedge. *Why:* the image's lawn has a clean round edge. *Instead of:* a stepped edge of whole or half checks.
- **2026-12-07 — It has the stud texture.** *Why:* the owner's rule for the lobby, where it is meant to go: every piece carries the "Studs" texture ([[art-style]]). The image shows smooth grass and wood. *Instead of:* smooth parts.
- **2026-12-07 — Kept in the place's asset library, generated from the repo.** `studio/build_kit_libraries.luau` builds every piece, the lilac daisy and both assemblies into `ServerStorage.Spellsmith.TrainingGround`. *Why:* the owner asked to add it to the place's assets, as with the gate. *Instead of:* models made by hand in Studio, which only the place would hold.
- **2026-12-07 — A version without the dummy.** *Why:* the game's dummy is an enemy record that `EnemyService` builds itself, with its own stats sign; a second, decorative dummy on the same spot would stand inside it. *Instead of:* one assembly only.
- **2026-12-07 — Placed in the lobby in place of the practice ring.** At (−45, 28), its gap facing the spawn circle, sunk so its lawn's top is 0.03 above the ground. The owner asked for it on the right side of the spawn ([[feedback-2026-12-07-lobby-spawn-area]], [[lobby]]). *Why:* the owner's request. It is sunk because a lawn 0.3 high would hide the aim circle (0.09 up) and the ground effects. *Instead of:* the old ring's centre (−44, 26), 1.2 studs from the Spells Market's apron. Its spot was superseded on 2026-12-07 by "Moved south of the stream" below.
- **2026-12-07 — Its fence lets spells through.** *Why:* Test Spell is cast from the forge, outside the fence. *Instead of:* a fence that stops spells as trunks do ([[lobby]]).
- **2026-12-07 — The game's dummy takes its look.** `EnemyService` builds `training_dummy` for the training dummy. *Why:* the yard and its dummy were drawn together from the owner's image, and the old straw dummy would not match the yard. *Instead of:* the old post, straw body, red target and ball head ([[training-dummy]]).
- **2026-12-07 — Moved south of the stream.** It stands at (−45, 51), its gap still facing the spawn circle, which moved to (0, 58). *Why:* the lobby's new stream runs through its old spot ([[lobby]]). From the forge's counter Test Spell now crosses the stream, so its range went up to 60 ([[training-dummy]]). *Instead of:* north of the stream, where the Spells Market's apron leaves no room. Moved 1 stud east on 2026-12-07: see "A stud east, and the lobby's only place to cast" below.
- **2026-12-07 — A stud east, and the lobby's only place to cast.** It moved from (−45, 51) to (−44, 51), and spells in the lobby work only on its lawn ([[lobby]], [[feedback-2026-12-07-lobby-wall-and-casting]]). *Why:* the new lobby wall's plinth and piers reach 1.4 to 2 studs into the lobby, and at x −45 the fence would have touched them; casting only here was the owner's request. *Instead of:* a gap in the wall beside it. Its spot and size were superseded on 2026-12-08 by "At the owner's size" below.
- **2026-12-08 — At the owner's size.** It stands at scale 1.256, centred at (−39.8, 56.2). The owner had scaled it up by hand in Studio and asked for the dummy and the cast area to follow ([[feedback-2026-12-08-training-ground-portal-wall]]). *Why:* the owner's size, written into the map script so a rebuild keeps it. The cast radius (17.3 × 1.256 = 21.7), the sink (0.35, so the lawn's top stays 0.03 up) and the dummy's marker are worked out from the same constants. *Instead of:* a new asset at the bigger size; scaling the placed copy keeps the kit's asset as drawn from the owner's image.
- **2026-12-11 — A square version, in the lobby.** `training_square`: the same lawn checks, posts and rails on a square 45 a side, with a gap of two spans in its front side, built at full size. It replaces the round yard in the lobby. *Why:* the owner asked for the training ground to be square and to fill the west 40% of the area south of the stream ([[lobby]]). *Instead of:* scaling or stretching `training_ring`, which would keep its round lawn. Supersedes "At the owner's size" for the lobby's yard.

## Related

[[art-reference-training-ground-2026-12-07]] · [[training-dummy]] · [[lobby]] · [[asset-kit]] · [[art-style]] · [[mission-gate]] · [[open-questions]]
