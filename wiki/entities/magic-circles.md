---
type: entity
tags: [effects, combat, ui]
aliases: [Magic circles, Spell circles, Aim circle designs, Ground sigils, MagicCircles]
updated: 2026-12-11
reviewed: true
---
# Magic circles

Ten magic circles for the ground: the aim circle of every placed spell, and a stock of sigils that any effect can lay down at any size and in any colour. They were drawn on 2026-12-11 after the owner's reference sheet ([[feedback-2026-12-11-magic-circles-and-portal]]). The owner asked for "at least 10 much more interesting ones ... unique and cool, detailed with some particle effects, small but noticeable". Each design is two white layers, an outer ring with its rune band and an inner sigil, turning against each other on one disc, with sparkles and small rune motes rising from the rim. They are original drawings; nothing is traced from the sheet.

## Current design

Code: `tools/vfx/magic_circles.py` draws the textures, and `src/StarterPlayerScripts/Spellsmith/SpellsmithClient/MagicCircles.luau` shows them. The aim circle uses them through `AimIndicator.luau` ([[combat-and-controls]]).

**The ten designs**: each element has its own, chosen by `MagicCircles.FOR_ELEMENT`.

| Design | Element | Outer layer | Inner layer |
|---|---|---|---|
| `solar` | Fire | double ring, a band of 28 runes, 12 flame points | a hexagram, a hexagon in a ring, 16 sun rays long and short, a ringed core |
| `frost` | Frost | a ring of 48 ticks (every fourth longer), six ice diamonds, a hexagon | two hexagons, a six-armed snowflake with branches, a small hexagon at the centre |
| `storm` | Lightning | a 72-tick clock band between two rings | four kite points of a compass, eight zigzag bolts, a ringed core |
| `terra` | Earth | a heavy ring, eight square stones and a rune band with gaps | an octagram of two squares, two triangles, a small square and ring |
| `gale` | Wind | a dashed ring, 30 ticks, three sweeping arcs | three long and three short spiral arms (a triskele), 12 dots |
| `tide` | Water | a wavy ring between two rings, 28 dots | two wavy rings, six droplets, a crescent moon |
| `grove` | Nature | eight orbs and a band of 40 runes between two rings | a heptagram {7/3}, seven leaves, a ringed core |
| `dawn` | Light | a 48-tooth gear, hour marks of one to three bars | a 24-pointed radiant star, rings and a sun disc |
| `umbra` | Shadow | a ring broken in six, six triangles pointing out | a thin hexagram, an eye with a slit pupil, two crescents |
| `astral` | Arcane | a band of 44 runes, eight orbiting stars | an enneagram {9/4}, a hexagram, a ringed core |

**Textures**: 21 images, 1024 px, white on transparent with a soft halo, tinted in the game: `<design>_outer.png` and `<design>_inner.png` for each design, and `rune_motes.png`, a 2 × 2 sheet of four single runes in rings for the motes. Lines are 1.35% of the radius (about 14 px). The script writes them and two preview sheets into `assets/vfx/out/circles/` (git-ignored; made again by running it), with fixed seeds. They were uploaded to Roblox on 2026-12-11; the ids are in `MagicCircles.DESIGNS`.

**How one shows** (`MagicCircles.new(design)`): one invisible part lying flat, `diameter` studs across, with a SurfaceGui on its top (LightInfluence 0, Brightness 2.4) holding the two layers.

| Part | Numbers |
|---|---|
| Outer layer | turns 14° a second, clockwise seen from above; the main colour |
| Inner layer | turns 24° a second the other way; the accent colour mixed 35% towards the main one; 0.08 fainter |
| Sparkles | Roblox's `sparkles_main`, from the rim (a Disc emitter with `ShapePartial` 0.84: only the outer 16% of the radius emits), 0.5 a second per stud across, rising 1.2 to 2.8 with drag, 0.8 to 1.4 s, 0.45 shrinking to 0 |
| Rune motes | `rune_motes.png` (Grid2x2, a random rune changing 2 to 4 times a second), from the rim, 0.13 a second per stud across, rising 0.8 to 1.6, 1.1 to 1.7 s, up to 0.55 |
| Fading | `paint(main, accent, transparency)`: the motes' rates fall with the transparency, so a dimmed circle sheds fewer |
| Flash | `MagicCircles.flash(design, position, diameter, colour)`: the design at full strength swells by a quarter and fades in 0.45 s, its layers giving a last turn, while 8 to 40 sparkles (1.2 per stud across) and 3 to 10 runes fly up from its rim; removed after 1.8 s |

A 24-stud aim circle sheds about 12 sparkles and 3 runes a second. In the training ground on 2026-12-11 the client had 60 particle emitters running, the portal's included.

**Reuse**: `MagicCircles.new(name)` gives a rig with `place(position, diameter)`, `paint(main, accent, transparency)`, `step(dt)`, `show(parent)`, `design(name)` and `destroy()`, and `MagicCircles.flash` is a one-shot. Any size and colour works, so effects other than the aim circle (a boss's warning, a pickup, a cutscene) can use the same ten. `MagicCircles.preload()` loads all 21 images in the background.

**Checked in Studio on 2026-12-11**: the preview sheets on dark and on grass, judged by eye (one revision: thicker lines and sharper sun rays); in a playtest, all ten laid out on the training lawn at 8 studs across, turning, with motes rising; a real aim circle (Frost's, 24 studs, slot 3's Chain Frost Vortex) on the lawn with its sparkles; a cast flashed once and left nothing behind; no errors from the game's scripts on client or server. Not checked: each element's circle as a real aim circle, Nova's circle round the caster, phones, and how many emitters a busy fight runs.

## Decisions

- **2026-12-11 — Ten procedural circles, one per element, in two counter-turning layers with rim motes.** Drawn line by line in Pillow from simple parts: rings, star polygons, ticks, made-up runes, waves, leaves, crescents, a gear, an eye. *Why:* the owner asked for at least ten detailed circles with particles, reusable at any size and colour. A drawn script gives clean lines, fixed results and changes in code, and ten elements make ten designs. *Instead of:* generated images (like the first circle of 2026-12-07, from fal.ai), which are harder to keep crisp and consistent, or traced copies of the reference sheet.
- **2026-12-11 — The aim circle takes its element's design.** It replaced the per-element images of 2026-12-10 and the shared orbit halo. *Why:* the new designs are the element ornaments, now more detailed, and the outer layer turning against the inner one does what the halo did. *Instead of:* one design for all, coloured per element.

## Related

[[combat-and-controls]] · [[effects-and-audio]] · [[vfx-library]] · [[gui-art]] · [[mission-gate]]
