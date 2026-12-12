---
type: entity
tags: [spells, effects, workflow]
aliases: [First five wands, Wand upgrades, Wand models]
updated: 2026-12-12
reviewed: true
---
# First five wand upgrades

The five wands on the [[lobby|Wands & Staffs]] rack follow the owner's [[art-reference-wand-upgrades-2026-12-08|wand sheet]]. A forked twig grows into a gold crescent crown. Walnut grain, a spiralling leather grip and gold fittings carry through the five designs. Since 2026-12-12 each tier has its own colour in its main crystal and grip (I purple, II sky blue, III green, IV orange, V white with a charcoal grip), and the ornaments sit on both faces ([[feedback-2026-12-12-wand-staff-colours]]). The existing hand-held wand in the Roblox place is documented in [[spell-system]].

## Current design

| Wand | Main diamond height in model units | Mount and idle motion | Distinguishing pieces | Colours (since 2026-12-12) |
|---|---:|---|---|---|
| I | 0.165 | A tiny, bright, fixed diamond seated in a small gold ferrule above the wood | Crooked twig with a pruned shoot, short wrap and a brass pin | Rose diamond, purple grip (unchanged) |
| II | 0.4325 | A larger, less emissive crystal seated in gold | Full-length wrap, gold pommel, ferrule and lozenge on the socket | Sky-blue crystal and grip; the socket's stones stay violet |
| III | 0.510 | A softly glowing diamond floats between two open gold horns and turns once in 6 seconds | Jeweled pommel and narrow gold shaft band | Emerald focus, forest-green grip and seat, lilac crown and pommel stones |
| IV | 0.750 | A larger glowing focus turns once in 6 seconds. Two smaller stones, opposite each other, orbit once in the same interval and turn about their own axes | Swept horns, a ring-mounted gold diamond and gold-edged violet pennants | Orange focus, brighter orange satellites, pale orange grip, amber seat |
| V | 0.750 | The same-sized focus keeps turning. A four-point star above it rises 0.09 units and returns every 3 seconds, keeping its orientation | Enamelled crescent horns, swept crossguard, long pennants, a gold star setting and two ring-mounted diamonds | White focus, charcoal grip and seat |

Dimensions and timings come from `assets/kit/wands/wand_library.py` and `geometry.py`. One Blender unit is one design stud. The playback range is frames 1–144 at 24 fps. Each animated GLB includes the closing pose at frame 145. The main stone has independent geometry and a pivot through its centre. Wand IV's satellites share an inclined orbit pivot. Wand V's star has a separate vertical track and carries its own luminous inlay.

**Gold mounts.** On III–V, a hollow gold ring encircles the shaft below the crown. Each diamond-shaped gold ornament is seated on the front face of its ring with both tips clear of the walnut. V uses the same construction at the grip. In Blender, moving the ring carries its ornament. The fixed tip diamonds on I and II seat into gold above the wood. Each upper-tier pommel carries its diamond inlay on a gold backing.

**Both faces.** The Blender pieces carry these ornaments on the front (−Z) only. Since 2026-12-12 `studio/build_wands.luau` adds a copy of each on the back, turned half a turn about the shaft (`MIRRORED`): on II the crown bezel and its stone; on III and IV also the throat lozenge, the pommel lozenge and the pommel inlay; on V the four-point heraldry and its enamel stone, the throat and grip lozenges, the pommel lozenge and inlay, the north star's heart (turned about the star's own middle, so it follows the star), and the horns' enamel channels and quills (turned about the horns' middle and set 0.012 studs further back, where the horn's back has no recess for them). A copy follows the same pivot as its original. Wand I's brass pin stays single.

On the Studio rack, orange particles trail IV’s orbiting stones (lilac until 2026-12-12). Two drifting white-to-gold wisps circle V’s crown and sparkles flicker at its star. The [[effects-and-audio|particle settings]] live in Studio. The Blender scene and GLBs supply the crystals, emissive materials and star.

**Effects by tier.** Since 2026-12-08 wands II to V also carry effects from the owner's VFX packs on their grip, in hand and on the rack, added by the server at run time, in each wand's colour since 2026-12-12: II a sky-blue bloom and a glint on the crystal; III green glitter drifting off the floating focus; IV orange arcs and small flames round the focus beside its comet trails; V a white bloom, gold arcs and a gold halo, and gold rays and twinkles on the star. Set Spark has none. They are listed, with their sources, on [[vfx-library]]. The shop and the item reveal draw them over their 3D views too ([[equipment]]).

**Working with the pieces.** Open `assets/kit/spellsmith_wands.blend`. Each wand has a collection named `W01` through `W05` followed by its wand number. Move its **Grip pivot** to move the assembly. Select the shaft, spiral binding, goldwork, pennants or crystals individually to edit them. Press Play to watch the loop. Each `assets/kit/wands/build/Wand-01.glb` through `Wand-05.glb` contains one assembled wand with its grip at the origin and its images embedded.

**Rebuild.** Run the [[asset-kit]] Blender command with `-- --only wands`. It generates the local Blender file, five GLBs, texture maps and `assets/kit/previews/wands.jpg`. The generator and review sheet travel through Git. The Blender file and exports are local build products. In Studio, sync `src/` and run `studio/build_wands.luau` in Edit mode. It loads the five approved model assets, restores the gold, cloth and crystal finishes, gives II–V their tier colours (`THEMES`) and back ornaments (`MIRRORED`), and welds the named pieces to their grip or moving pivot. The installed templates include these material repairs, the rigs and the particle emitters. The uploaded model IDs below identify the source imports.

| Tier | Roblox model ID | Rest height (studs) | Editable groups | MeshParts |
|---|---:|---:|---:|---:|
| I | `114889258013637` | 2.185 | 7 | 17 |
| II | `113374049755519` | 2.506 | 9 | 25 |
| III | `112396459226629` | 2.725 | 17 | 47 |
| IV | `113600623839756` | 2.975 | 22 | 64 |
| V | `83523052133948` | 3.541 | 39 | 77 |

Clone `Wand01` through `Wand05` from `ServerStorage.Spellsmith.Wands` to reuse a finished assembly. Each has a `Grip` primary part, editable models under `Pieces` and joints under `Rig`. Play in Studio to see the motion. The placed copies live in `Workspace.Map.Lobby.WandsMarket.stall_goods_wands.WandDisplay`. Future map builds populate the rack from the same templates.

**Imported texture images.** The client loaded these 14 unique images during the Studio playtest. Wood and leather are shared across tiers. Each stone has six facet textures shared across matching crystal finishes.

| Finish | Roblox image IDs |
|---|---|
| Walnut | `117365580645417` |
| Purple leather | `136169383305001` |
| Tier I facets | `106130567108464`, `111513545453398`, `120641495279910`, `121295737524295`, `129538081447716`, `86376927134216` |
| Tier II–V facets | `108027882541857`, `110434463887598`, `122545110426482`, `138347945268133`, `72435517057207`, `85415587894849` |
| Grey facets, tinted per tier (since 2026-12-12) | `95434174942604`, `73878662310805`, `135553574024978`, `125920124438684`, `117589498831378`, `128169574981567` (Blender slots 1–6) |
| Grey leather, tinted per tier | `132941724585070` |

**Tier colours.** The main crystals of II–V and the lilac stones of III swap their violet facet images for grey copies with the same light-to-dark gradients, and every grip from II up swaps the orchid leather for a grey copy; `SurfaceAppearance.Color` then tints them, and each crystal glows in its own colour (`EmissiveTint`). The grey images come from `assets/kit/wands/neutral_textures.py`, which reads the kit's violet facets and leather in `assets/kit/wands/build/` (run the wands kit target first); they were uploaded once through the Studio MCP. The tints, from `build_wands.luau`'s `THEMES`:

| Tier | Crystal tint / glow tint / glow strength | Grip (texture tint / binding edge) | Enamel seat |
|---|---|---|---|
| II | `96D7FF` / `A8E4FF` / 1.0 on the main crystal | `82CDFA` / `3C78AA` | |
| III | `5AEB78` / `78FF96` / 0.55 on the focus; `D49CFF` / `E2BEFF` on the crown and pommel stones | `2D693C` / `1B4426` | `1D4A2A` |
| IV | `FF9628` / `FFA040` / 1.27 on the focus; `FFA032` / `FFB450` / 2.6 on the two satellites | `FFAF55` / `D07A2C` | `6E3210` |
| V | `FFFFFF` / `F2F6FF` / 1.6 on the focus | `46484F` / `2A2B31` | `2E2F36` |

The Wand Merchant’s full-screen shop uses the same five meshes in its inventory and its interactive model viewer. A solo playtest checked the market display at rest and over a full crystal rotation.

**In the game.** The five wands are the first five items of [[equipment]]: Set Spark is every player's first wand, and each next one costs more and adds spell damage, defense and cooldown reduction. Each stores three spells. The wand a player equips is cloned from `ServerStorage.Spellsmith.Wands` into their right hand, pointing out of the fist. Set Spark was looked at in the hand in a playtest on 2026-12-08; the other four were not.

## Decisions

- **2026-12-08 — Keep the construction editable.** Each shaft, wrap, fitting and animated ornament is a named part under a common grip pivot. *Why:* the owner wants the pieces to assemble into a complete wand and the moving pieces to act independently. *Instead of:* one joined mesh per tier.
- **2026-12-08 — Change the motion at each upper tier.** The third wand suspends one focus, the fourth adds two orbiting stones, and the fifth exchanges the satellites for a hovering star. *Why:* the silhouette and movement distinguish the upgrades even when the last two focus stones have the same size. *Instead of:* enlarging the fifth stone or rotating its star.

- **2026-12-08 — Gold rings carry the shaft ornaments.** Fit a hollow band below the crowns of III–V and another at the grip on V. Keep the fixed tip stones and pommel inlays clear of the walnut as well. *Why:* the owner's close-ups showed the wood cutting across the diamond facets ([[feedback-2026-12-08-wand-mounts]]). *Instead of:* embedding decorative plates directly into the shaft.
- **2026-12-08 — Reserve the white strokes for Studio particles.** The first Blender build included curved satellite trails on IV and a split halo on V. That treatment was superseded on 2026-12-08 by the owner's direction to remove both sets of meshes. *Why:* the lines in the reference illustrate a future effect. *Instead of:* exporting solid glowing curves with the models.

- **2026-12-08 — Install reusable Studio models and display all five together.** Keep one finished copy per tier in ServerStorage and show clones on the Wands Market rack. *Why:* the owner requested the five approved models in Studio, with their moving parts and upper-tier particles ([[feedback-2026-12-08-wand-studio-import]]). *Instead of:* placing the raw GLBs directly on the counter with their imported material defaults.
- **2026-12-12 — Ornaments on both faces.** Every front-only ornament of II–V gets a copy on the back, turned half a turn about the shaft, added by `build_wands.luau`. *Why:* the owner's screenshots showed the crown bezel and stone on the front and a bare socket behind ([[feedback-2026-12-12-wand-staff-colours]]). *Instead of:* new Blender meshes and new GLB uploads; a true mirror is not possible in Roblox, and these ornaments are symmetric left to right, so a half turn gives the same shape.
- **2026-12-12 — A colour per tier.** II sky blue, III emerald with lilac side stones, IV orange with brighter satellites, V white with a charcoal grip; I unchanged. Grey copies of the facet and leather images are tinted in Studio. *Why:* the owner found the wands too alike and too purple and named these colours. *Instead of:* a recoloured set of facet images per tier (24 uploads), or Glass crystals like the staffs', which would have lost the facet gradients and glow of Wand I's look.

## Related

[[feedback-2026-12-08-wand-mounts]] · [[feedback-2026-12-12-wand-staff-colours]] · [[art-reference-wand-upgrades-2026-12-08]] · [[spell-system]] · [[vfx-library]] · [[asset-kit]] · [[art-style]]
