---
type: entity
tags: [effects, spells, architecture, workflow]
aliases: [Mythic effects, Spectacle, Spectacles, Spectacle.luau, Shows, Mythic VFX, SpellsmithMythic, MythicAssets, Hoop, Mythic textures, Mythic meshes]
updated: 2026-12-15
reviewed: true
---
# Mythic effects

The ten mythic spells ([[ready-spells]], tier VI on [[spell-tiers]]) each have a show of their own: a sigil in the sky with rays and a pillar of light, a black hole with a turning disc, a tornado of racing wind, a wall of water, a line of spires. The client's `Spectacle.luau` plays these shows from short recipes in `Spectacles.luau`, with its own textures and mesh pieces, on top of what `SpellEffectsController` already draws for any spell from its runes and the [[vfx-library]]. The server is untouched: it has decided every hit before a show starts. The owner asked for them with four reference videos ([[feedback-2026-12-14-arena-combat-and-mythic-spells]]).

## Current design

Code: `Spectacle.luau` (the player), `Spectacles.luau` (the ten recipes), `MythicAssets.luau` (the images' ids, written by the upload tool), all in `SpellsmithClient`; `SpellEffectsController.luau` starts and stops the shows. In the place: `ReplicatedStorage.SpellsmithMythic.Meshes`, built by `studio/build_mythic.luau`.

**When a show plays.** A spell event that carries a mythic spell's id starts the recipe's moment of the same name, if the recipe has one:

| Moment | Started by | The show's place |
|---|---|---|
| `invoke` | the cast event of a tier 5 or 6 spell, for its 0.75 s invoke | the caster |
| `cast` | the same event, once the invoke is over | the caster |
| `bolt`, `impact` | a projectile's event (the show rides the ball until it lands) and its end | the ball; where it hit |
| `charge`, `beam` | a beam's event: while it gathers, then while it fires (held until the beam ends) | the wand; the show looks down the beam and swings with it |
| `omen` | a meteor's event, for its delay | the warned circle |
| `burst`, `echo`, `volatile`, `finale` | a burst's event: a landing, an Echo's repeat, a Volatile blast, a storm's last blast | the middle of the burst |
| `vortex` | a storm's event (held until it ends) | its middle |
| `nova` | a nova's event | the caster |
| `wave` | a wave's event. A recipe with `rides = { wave = true }` moves with the wave's front (Tsunami); the others stay where the wave started and run out along it | the wave's start, looking the way it rolls |

**The pieces a recipe is made of** (`Show:image` and so on; positions in studs in the show's own frame, x to its right, y up, z ahead)

| Piece | What it is |
|---|---|
| `image` | a picture lying on the ground, or standing with `tilt = 90` (a SurfaceGui on a thin part) |
| `sign` | a picture facing the camera (a BillboardGui sized in studs) |
| `ball`, `column` | a sphere (a dome when half sunk, a blast, a core) and an upright cylinder |
| `mesh` | one of the eight mesh pieces: Spike, Lance, Thorn, Spire, Star, Torus, Blade, Funnel. It can rise out of the ground and sink back, lean, spin, travel and circle the show's middle |
| `beam` | a Roblox Beam between two points: a ray, a pillar, a wall's upright panel (`axis` across the wall), a crack flat on the ground, a cone (two widths) |
| `hoop` | four curved Beams joined into a circle, each a quarter drawn as a Bézier curve, so a flow image races round it: a tornado's bands of wind, a black hole's disc, rings of fire down a cone, briars round a crown. `flare` leans its band from upright (0) to flat (90) |
| `light`, `trail` | a PointLight; a wide Trail on a moving ball (a comet's tail) |
| `stage`, `chips` | one of the [[vfx-library]]'s stages for the spell's element (its particles), and chips of the ground thrown up, through `SpellEffectsController` |
| `after`, `every` | run more of the recipe later, or again and again until the show stops |

Every piece can start late (`delay`), grow (`{ from, to }` sizes with an easing), fade (`alpha`, `fadeAt`, `fadeIn`), pulse, and either live for a time (`life`) or be held until its show is stopped (`hold`), then fade out. A piece with `follow` rides its show's moving place. Pieces never collide and are never hit by rays. At most 520 pieces are alive on a client at once (`MAX_PIECES`: past it, pieces marked `extra` are left out), and a show more than 420 studs from the camera is not drawn at all. `Spectacle.count()` is 0 again a few seconds after the last spell.

**The ten shows** (`Spectacles.luau`; every one starts with the same invoke: three rings closing on the caster and a thread of light climbing from them)

| Spell | Its show |
|---|---|
| Dragon's Breath | Down the beam and swinging with it: three cones of flame (red at the edge, orange, a white-hot heart) that thin out to nothing at their far end, rings of fire running down them, gouts of the library's fire inside |
| Glacial Lance | Rings closing at the wand as it gathers; then a white lance mesh shot down the line, a shaft of light and a wider glow, rings blown open along the way, ice spikes bursting up under its whole length over level ground |
| Thunder Cage | Twelve violet bars rise in a ring round the warned circle, chained to each other by lightning at two heights; then a jagged bolt from 84 studs up, six strikes inside and a cracked floor |
| Worldbreaker | A crack running out with the wall: scorched ground, magma in it, a white-hot edge; rock spires up to 17 studs and glowing shards bursting up left and right of it in turn |
| Tempest Ascendant | A tornado round the caster: eleven hoops of racing wind, wider as they climb to 52 studs and circling a little off each other, six soft hoops between them, speed lines up its sides, arcs of wind, gusts over the ground; the Echo is a second, lower funnel turning the other way |
| Tsunami | Rides the wave's front: thirteen upright panels of rushing water in a crescent 46 studs wide and up to 22 tall, a foam crest curling over, foam at its foot, the water it leaves behind; it breaks where its run ends |
| Briarheart Eruption | Briars creep out over the warned circle; then a crown of 21 dark thorns round a 31-stud one, briars winding round it at three heights, glowing sap between the thorns, a bloom near each tip |
| Astral Barrage | Two star circles and nine stars gathering round the caster; each comet a spinning star in a glow with a long tail; a star burst where each lands |
| Singularity | A black ball 9.5 across hanging 7.5 studs up, two tipped rings and a flat disc of streaks circling it, a swirl on the ground, streaks falling in from the rim; then it folds in for a blink and goes: a dark dome, rings thrown off, a cracked floor |
| Heaven's Verdict | A golden sigil 38 studs up over the warned circle, eight rays coming down from it one after another; then a pillar of light 96 studs tall with rings climbing it, shafts falling round it, a cracked floor |

**The images** (`tools/vfx/mythic_textures.py`, numpy and Pillow, fixed seeds; uploaded by `tools/vfx/upload_mythic.py` through the Studio MCP; all white on transparent and tinted in the game)

| Kind | Names | Size |
|---|---|---|
| Along a Beam (they tile along it and fade at its sides) | `flow_soft`, `flow_fire`, `flow_water`, `flow_light`, `flow_wind`, `flow_bolt`, `flow_dark`, `flow_briar`, `fissure` | 256 × 512 |
| On the ground or facing the camera | `glow`, `flare`, `rays`, `ring_sharp`, `ring_soft`, `swirl`, `burst`, `slash`, `spark` | 512 × 512 (`spark` 128 × 128) |

A recipe may also name one of the [[magic-circles]] (`circle:dawn:outer`) or of the broken ground's images (`crack_glow`, [[spell-tiers]]).

**The mesh pieces** (`tools/vfx/mythic_meshes.py` in headless Blender: eight low shapes, 870 triangles together, one FBX uploaded as the Model `rbxassetid://87123007670304`). `studio/build_mythic.luau`, run once in Edit mode, loads that Model into `ReplicatedStorage.SpellsmithMythic.Meshes` and returns "ok: SpellsmithMythic with …"; the library is kept in the place, like the others. Without it (a fresh rebuild) a mesh piece is a plain block of the same height.

**Rebuilding**

| Step | Command |
|---|---|
| The images | `cd assets/vfx; python -I ../../tools/vfx/mythic_textures.py` (writes `out/mythic/*.png` and `sheet.jpg`) |
| The meshes | Blender, headless: `--python tools/vfx/mythic_meshes.py` (writes `assets/vfx/out/mythic/mythic_meshes.fbx`) |
| Upload | `cd assets/vfx; python ../../tools/vfx/upload_mythic.py <studio id> <creator user id>`: uploads what `out/mythic/ids.json` does not list yet and rewrites `MythicAssets.luau` (to upload an image again, delete its line there first; uploads cannot be deleted) |
| Into the place | `studio/build_mythic.luau` in Edit mode, then import `src/` |

**What was learnt building them** (seen in Studio on 2026-12-14)

- A Beam draws an image with its top at `Attachment0` and its bottom at `Attachment1`: the image's height runs along the beam and its width across it. The first set of flow images had the flow along the image's width and drew sideways (lightning as stacked zigzags, a tornado's wind as upright dashes); `mythic_textures.py` now saves them turned a quarter. The eight first uploads are still on the owner's account, unused.
- A Beam's width lies along its attachments' Y axis, and its curve's control points along their X axis (ahead of the first, behind the second): a quarter circle is two attachments whose X axes follow the circle, with both curve sizes 0.5523 of the radius. A hoop's picture joins up when a quarter's length is a whole number of repeats.
- A camera-facing Beam seen from where it ends stands up like a curtain as wide as that end. Dragon's Breath's cones therefore thin out to nothing at their far end.
- A Decal or a Texture on a MeshPart did not draw: mesh pieces are plain colours. Neon blooms to white in the arena's lighting when it is pale or wide (the Thunder Cage's bars are violet for that reason); the ForceField material reads well for domes.
- A newly uploaded image can log "Asset content representation is being generated" the first time a session uses it on a Beam, and draw untextured until then; `ContentProvider:PreloadAsync` reported all of them loaded minutes later.
- A tornado made of one cone-shaped mesh read as a paper cup. Bands that move round it are what make it a tornado: the hoops.

**Checked on the night of 2026-12-14** in Studio playtests on the Windows PC (one player, the Battle Arena and the lobby's training ground; saving switched off in the place's copy): every show recorded with the MCP's `video_capture` and looked at frame by frame, from a high camera and from low picture cameras; all ten cast one after another at the training dummy left 0 parts in `workspace.Effects` nine seconds later and no errors on the client or the server; `check_casts.luau`'s drawn, tier, sound and behavior sections pass. **Not checked:** frame rate (Studio throttles an unfocused window), phones, several mythic spells at once from several players, the Low graphics levels.

## Decisions

- **2026-12-14 — A show player of its own, driven by data.** Each spell's show is a recipe of a few dozen lines; the player moves plain Roblox instances every frame. *Why:* the references are staged effects (a gathering, a hit, an aftermath) at a scale the [[vfx-library]]'s particle stages cannot reach, and ten of them written by hand in `SpellEffectsController` would be ten special cases. The rune effects still play underneath, so a mythic spell stays readable as its element and behavior. *Instead of:* buying or generating particle packs for each spell, or ten hand-written effects.
- **2026-12-14 — Shows are extra: the server does not know them.** A show starts from the spell events every spell already sends, by the ready spell's id. *Why:* effects announce the game's decisions and never make them ([[architecture]]). *Instead of:* new remote events for the shows.
- **2026-12-14 — Images drawn in code, meshes made in code.** `mythic_textures.py` and `mythic_meshes.py`, like the kit and the other effect textures. *Why:* reproducible from the repo, and nothing bought or licensed in it. *Instead of:* textures from the owner's VFX packs, which may not be redistributed ([[vfx-library]]).
- **2026-12-14 — Hoops for anything that turns.** Four curved Beams, so a texture can race round a ring. *Why:* a spinning mesh with no texture shows no motion (see above), and particles cannot hold a ring's shape at 20 studs. *Instead of:* a funnel mesh, tried first.

## Open questions

- How the shows run on a phone and with several casters at once: nothing was measured. `MAX_PIECES` and the `extra` marks are first guesses ([[open-questions]]).
- A quality setting that drops `extra` pieces on weak devices does not exist yet.

## Related

[[ready-spells]] · [[spell-tiers]] · [[vfx-library]] · [[effects-and-audio]] · [[magic-circles]] · [[audio]] · [[gui-art]] · [[battle-arena]] · [[architecture]] · [[feedback-2026-12-14-arena-combat-and-mythic-spells]]
