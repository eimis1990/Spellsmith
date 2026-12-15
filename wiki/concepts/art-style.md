---
type: concept
tags: [map, effects, workflow]
aliases: [Art style, Stud style, Stud texture, Studs MaterialVariant, Glow rule, Lantern Court look, Palette, Colours, Look, Scale, Sizes]
updated: 2026-12-15
reviewed: true
---
# Art style

Spellsmith's world uses the Lantern Court look: chunky, smooth, bevelled pieces in bright lime greens, tan loam, lilac-gray stone, and purple and gold heraldry. Since 2026-12-07 every piece also carries a stud texture, small classic studs on every face, after the owner's references. Both come from the owner's art references ([[art-references-2026-12-07]], [[art-reference-lobby-2026-12-07]]).

## Current design

The held-prop designs in [[wand-upgrades]] use lengthwise walnut grain, pebbled leather and polished gold. The stones have luminous facets, with enamel and pennants on the upper tiers. The models follow the owner's wand sheet ([[art-reference-wand-upgrades-2026-12-08]]). Since 2026-12-12 each tier has a colour, shared by the wand and the staff of that tier: I purple, II blue, III green, IV orange, V white with gold; the wands' crystals and grips take it ([[feedback-2026-12-12-wand-staff-colours]]).

The [[wizard-staffs]] use a carved walnut crook with tan saddle leather on I, and lacquered shafts on II–V. Polished gold catches the light on the fittings. Free and mounted diamonds have cut facets and a transmissive Blender material. The Studio models use lightly transparent Glass with separately coloured facets and the original walnut and leather colour and normal maps; since 2026-12-12 II–V each have a theme of colours and materials: II frost (ice horns, pale silver, deep blue, ice-blue diamonds), III grove (gold sun wheel on wood, leaf shoulders, a vine, emeralds), IV inferno (a lava crescent on basalt, fire gold, orange diamonds), V celestial (gold on midnight blue, white diamonds).

Forest Path enemies use smooth, faceted creature meshes. Translucent jelly reveals a coloured core in the slimes. Metallic silver separates the golem’s breastplate from its stone limbs. On the crab, broad blue spines and pink eye lenses stand out from the purple shell. [[animated-forest-path-enemies-2026-12-08]]

**Lantern Court (the world's look)**

- Mission 1 and most of the lobby's ground, stonework and trees come from the Lantern Court library ([[asset-kit]]): smooth surfaces with modelled bevels, colours baked into the meshes. The lobby's gate, market stalls, sigil, lanterns, fences, crystals and props are box-kit pieces. Its stream, pond, waterfall, bridge, paths, gate stairs, two maples and a willow come from the owner's bought map pack ([[studded-map-pack]]): Plastic parts with Roblox's Studs surfaces, which look like the classic studs of the texture.
- Foliage (every leaf mass, blossom, grass tuft, ivy and fallen petal) has no collision and is ignored by raycasts: players and the camera pass through leaves, and canopies never catch spells or the cursor. Trunks, branches, stonework and boulders are solid; stones smaller than scale 1.6 are walk-through.
- Flat tints are used only on leaves (the frosted spruces). Tinted ground tiles were tried and rejected.
- No neon and no lights in the forest. The magic comes from colour: pink blossom trees, frosted spruces, purple and gold banners, and a lilac haze.
- In the lobby only the pink crystals and the portal glow. A crystal is a glass prism and tip (Glass, 15% transparent, in `crystal_shell` and `crystal_shell_dark`) round a Neon core in `crystal_pink`: the facets show and the core glows through. The lobby has 16 crystals (16 Neon cores, 80 Glass parts) and a pink PointLight in the tallest of each group (4). The portal is its surface, swirl and gold trim: 132 Neon parts in the gate's portal colours. The gate's lantern glass is matt, and so are the map pack's lamp globes, recoloured to the kit's lantern glass. Apart from the crystals' lights the world has no lights of its own; the portal's light is added by each client with the portal's motion and sparkles ([[mission-gate]]).
- Mission 3, the Crystal Spore Grotto, glows freely too (since 2026-12-13): its crystals (the map pack's, recoloured cyan and violet), giant mushrooms (their white spots turned to glowing pale cyan), braziers, spore vents, the arrival pad, the checkpoint and the puzzle's beam are Neon, many with lights, under its own bright night look ([[mission-3-map]]). Its ground is the stud tiles of `studio/build_mission3.luau`: zone colours (grass, marsh, sand, stone, cave violet) on caps, earth and rock bodies under them, rock columns round every edge.
- The [[battle-arena]] glows freely: its ring wall, crystals, lamps, pads and gates are Neon with lights, as the owner's night concept shows ([[battle-arena-map]]). Its ground is the training lawn's checks, 8 studs each, as a texture over the stud ground.

**Studs**

- One MaterialVariant named "Studs", created in `MaterialService` by `studio/build_map.luau`: base material SmoothPlastic, a colour map and a normal map, no roughness map, `StudsPerTile` 1 (each image holds one stud), pattern Regular. It draws one small classic Roblox stud per stud of surface on every face, shaded by its normal map, and the part's own colour (or a union's baked colours) shows through.
- `Kit.build` gives it to every Lantern Court and box-kit part that is not Neon, and `Kit.tree` to every tree. Left without studs: Lantern Court's grass tufts, fallen petals, ivy spills and north-star banners (`NO_STUDS` in `Kit`), and box-kit parts marked without studs, such as the gate's name plate and the stall's kickboard. The map pack's 1,158 parts in the lobby keep their own Studs surfaces instead. 8,754 of the world's 12,299 parts carried it on 2026-12-08, before the back wall behind the gate was cleaned up.
- The images are the classic Studs surface maps that the Studio plugin Resurface (by cxmeel) uses for its own Studs MaterialVariant: colour `rbxassetid://10509831729`, normal `rbxassetid://10509831753`. They belong to the plugin's author, not to the owner. If they were ever taken down, the studs would vanish.
- The fallback is the first stud texture, drawn by `assets/kit/stud_texture.py` (round studs, 2 × 2 per image, `StudsPerTile` 2) and uploaded to Roblox on 2026-12-07: colour `rbxassetid://124381467372321`, normal `rbxassetid://87888372857697`, roughness `rbxassetid://130252195971063`. It is no longer used.

**GUI** ([[hud-and-spellbook]], [[gui-art]])

- The Spell Forge follows the owner's original GUI concepts ([[gui-concepts-2026-12-07]]): dark purple panels with gold frames, glossy cartoon icons, gold-framed buttons (gold for the main action, purple for the second).
- The gameplay HUD uses painted wood, brass, parchment, ruby HP, sapphire MP and gold XP. Dark lettering sits on parchment and light lettering sits on leather or wax. The market uses an illustrated open book ([[gui-art]]).
- Original forge titles in Merriweather Heavy with a pale-to-deep gold gradient and a dark purple outline; everything else in Nunito Heavy or ExtraBold with a thin dark outline.
- Theme colours are in `UIKit.Theme`: panel 34,24,52 · gold 255,205,90 · lilac 196,178,236 · health 110,214,64 · mana 80,150,255.
- The Spell Forge sign above the forge and the enemy and dummy plates use the same fonts.

**Box kit**

- Box assets are `SmoothPlastic` with the Studs variant (`Kit.studs = true`). Until 2026-12-07 they used `Plastic` with `TopSurface = Studs`, which Roblox draws only on Plastic Parts (tested: SmoothPlastic and Slate show no studs) and not on unions such as Lantern Court's pieces.
- Glowing parts (lanterns, runes, portals, crystals' cores) are `Neon` in the kit; in the lobby only the crystals' cores and the portal stay Neon. Crystals are glass round their core (`crystal()` in `kit.py`).
- Foliage colours and small decoration have no collision and are ignored by raycasts.

**Scale and grid**

| Rule | Value |
|---|---|
| Unit | 1 stud |
| Ground tile | 8 x 8 studs, 1.28 deep, top at y = 0 |
| Tile grid | Tile corners on multiples of 8 (centres at 8k + 4), so every map shares one grid |
| Transitions | Whole transition tiles chosen by which corners hold the second material ([[asset-kit]]) |
| Ground height | Flat at y = 0 everywhere players and enemies walk (spell hit tests are 2D) |

**Sizes in the world** (a Roblox player is about 5.5 studs tall)

| Thing | Height in studs | Compared with the player |
|---|---|---|
| Grass tuft | 3.4 to 4.9 | knee to chest |
| Garden parapet | 5.6 | head |
| Low pier | 7.7 | above the head |
| Lobby wall | 9.8, piers 12.9 | above a jump (about 7.2) |
| High wall behind the gate | 19.8, piers 22.9 | above the eyes of a player on the gate's landing (about 13) |
| Spells Market (the Spell Forge) | 13.0 to the front posts' caps, counter top 3.6, sign 9.9 to 12.5 | twice the player |
| Wands & Staffs | 16.0 to the front post caps, counter top 3.6, sign 12.9 to 15.5 | Eight alternating white and purple wall stripes continue the awning pattern behind the staffs |
| Crenellated wall | 13.3 | more than twice |
| Tall pier | 16.2 (banner rail at 13.3) | three times |
| Boulders (scale 2.2 to 4.6) | 4.4 to 9 | chest to twice |
| Young trees | 26 to 31, leaves from 15 | under-storey |
| Spruces | 50 to 63, branches from 12 to 15 | the forest |
| Oaks and tall oaks | 58 to 78, leaves from about 30 | the canopy high overhead |

Sizes of the box kit's assets: grass tuft and flower about 1, mushroom 1.25, fern 1.4 to 2, crate 2.4, bush 2 to 4, fence post 5.5, sapling 6 to 10, lantern post 11.6, composed trees 10 to 16 (placed at 14 to 34), forest giants 32 to 53, gate arch 21; lobby pieces: Spells Market stall 18.25 × 13.0 × 9.1 and Wands & Staffs stall 18.25 × 16.0 × 9.1, spawn sigil 12 across, curb 1.2 high; the [[training-ground]]: a lawn 34.6 across in 3-stud checks, fence 3.7 tall (rails at 1.1 to 1.7 and 2.2 to 2.9), training dummy 5.3 tall, daisies 1.1, tufts 1.4.

The [[mission-gate]] at scale 1 is 29.9 tall to its gear, with a 32 × 16 footprint, the landing 6.5 up, the portal opening 12 × 14.5 (2.6 times the player), lanterns 4.1 on 1.8 pedestals. In the lobby it stands at scale 1.25: 37.4 tall, landing 8.1, opening 15 × 18.1 ([[lobby]]). Its stone has the stud texture. On the owner's sheet its portal, swirl, trim, lantern glass and crystals glow; in the lobby all but the lantern glass do.

**Palette of the original kit** (sampled from the references; source of truth is `PALETTE` in `assets/kit/kit.py`). Lantern Court's colours are baked into its meshes; the forge sign still uses the kit's gold.

| Group | Colours (RGB) |
|---|---|
| Ground | grass 132,199,52 · grass_light 176,224,60 · grass_dark 92,156,34 · dirt 204,140,92 · stone 200,182,206 · snow 232,242,252 |
| Wood | wood 196,138,80 · wood_dark 146,96,56 · wood_light 224,170,112 · trunk 160,104,58 |
| Foliage | leaf 138,204,44 · leaf_light 186,226,40 · leaf_dark 100,168,28 · pine 84,152,56 · blossom 250,112,202 · moss 122,188,40 |
| Stone | rock 166,160,182 · cliff 150,132,176 · cliff_dark 116,100,146 · metal 110,108,124 |
| Accents | banner 126,58,172 · gold 244,190,52 · lantern_glow 255,206,96 · crystal 146,70,238 · crystal_pink 214,84,240 · crystal_shell 240,140,255 · crystal_shell_dark 205,96,236 · ice 120,196,255 · portal 160,76,244 |
| Other | mushroom_red 226,62,58 · white 246,242,236 · flower_yellow 255,214,60 |
| Lobby wall (since 2026-12-11) | wall_concrete 184,162,130 · wall_concrete_light 204,184,154 · wall_concrete_dark 154,134,106: warm concrete, a little sandy so it stays warm under the lobby's pink light; the piers keep their gate_gold band and ball |
| Mission gate stone and heraldry | gate_stone 184,162,130 · gate_stone_light 204,184,154 · gate_stone_dark 154,134,106 (the wall's warm concrete since 2026-12-11; sampled from the sheet as 162,140,194 · 184,164,214 · 138,116,170 before) · gate_gold 246,178,44 · gate_purple 118,38,166 · gate_purple_light 152,70,200 · gear_dark 86,60,92 · lantern_dark 74,44,50 · sign_text 255,247,234 · sign_stroke 62,22,92 |
| Training ground (`tg_`, sampled from its image, then darkened a little so the sheet matches it) | tg_grass_light 128,168,36 · tg_grass_dark 100,145,30 · tg_wood 198,112,58 · tg_wood_dark 160,90,42 · tg_wood_deep 118,64,28 · tg_base 170,104,70 · tg_star 246,230,200 · tg_lilac 222,168,238 · tg_peach 247,200,148 · tg_stem 108,150,36 · tg_leaf 122,164,42 · tg_tuft 156,196,60 · tg_tuft_dark 120,162,44 |
| Mission gate glow | trim_glow 255,172,52 · portal_violet 140,44,214 · swirl_outer 178,56,236 · swirl_mid 218,78,248 · swirl 240,124,252 · swirl_light 255,214,255 · crystal_pink 214,84,240 |

**Lighting**. The lobby, the missions and the Battle Arena still share one place and one `Lighting`; the arena's night is `Config.Arena.look`, swapped in like a mission's ([[battle-arena]]). Its own settings are the lobby's, set by `studio/build_map.luau`; a mission's look is in `Config.Missions[n].look`, and each client swaps it in during a run of that mission and back after (`MissionLook.luau`, [[missions]]).

| | Lobby (the place's own, the owner's of 2026-12-11) | Mission 1 (`Config.Missions[1].look`, the place's own until 2026-12-11) |
|---|---|---|
| Sky | "Strawberry Cream Cloudlight Sky" (Creator Store 112182890716234), named `LobbySky`: pink and cream clouds on turquoise; no sun disc, moon 11 | "Scandinavian Cliff Sky" (131901020859521): white clouds on blue; no sun or moon disc |
| Clock, latitude | 14, 40 | 15.6, 28 |
| Brightness | 2 | 2.6 |
| Ambient · outdoor ambient | 200,160,225 · 125,100,150 | 96,98,112 · 140,146,160 |
| Colour shift bottom · top | 0,0,0 · 215,190,135 | 0,0,0 · 0,0,0 |
| Environment diffuse · specular | 0.3 · 0.25 | 0.6 · 0.2 |
| Shadow softness | 0.2 | 0.25 |
| Haze or fog | fog 200,170,250, ending at 2,500 studs; no Atmosphere (it would hide the fog) | a lilac-blue Atmosphere: density 0.42, offset 0.25, colour 214,222,240, decay 130,150,160, glare 0.15, haze 1.2 |
| Grade (`Lighting.Grade`, renamed from `ForestGrade`) | brightness 0.05, contrast 0.1, saturation 0.15, warm tint 255,249,240 | brightness 0, contrast 0.05, saturation 0, same tint |
| Technology | ShadowMap: set by hand in Studio (scripts run through the MCP may neither read nor set it; see [[open-questions]]) | the same: it is the place's |

Both keep the faint sun rays (0.07), mild bloom (0.25), clouds and depth of field off.

## Decisions

- **2026-12-07 — Stud style from the owner's references.** Blocky pieces, top studs, the references' colours. *Why:* the owner asked for stud style matching the four images. Paused on 2026-12-07 by "Lantern Court is the world's look" below.
- **2026-12-07 — Studs come from Roblox's Studs surface on Plastic parts.** *Why:* they cost nothing to render, need no textures or uploads, and look identical everywhere. *Instead of:* modelled studs on uploaded meshes, which would add geometry and an upload pipeline. *Trade-off:* parts in Roblox have sharp edges; the Blender previews show bevels. Superseded on 2026-12-07 by "Studs return as a texture on every piece" below.
- **2026-12-07 — Assets are Parts, not uploaded meshes.** *Why:* no Open Cloud uploads or moderation, the repo stays plain text, and the map can be rebuilt from the repo alone. *Instead of:* exporting Blender meshes and uploading them as Roblox assets. Revisit if part counts become a performance problem.
- **2026-12-07 — 8-stud tiles on a shared grid with 2-stud transition cells.** *Why:* big enough to keep part counts low, and stepped grass/road edges line up with studs like the reference tile kit.
- **2026-12-07 — Crystals and portals use a deeper purple than first sampled.** Neon brightens colours, and the first value rendered pink in Studio.
- **2026-12-07 — Brighter daylight than the POC arena.** *Why:* the references are sunny and saturated; the POC used a purple haze.
- **2026-12-07 — Everything is sized against a 5.5-stud player.** Mushrooms shrank from 2.5 to 1.25 studs, flowers and tufts by about a third, fence posts from 7.8 to 5.5, crates from 3 to 2.4; forest giants were added at 32 to 53 studs (first recorded here as 38 to 52; corrected on 2026-12-07 from the kit data). *Why:* the owner said sizes should make sense: "mushrooms should not be half size of trees" ([[feedback-2026-12-07-deep-forest]]).
- **2026-12-07 — Foliage never collides or blocks raycasts.** *Why:* in a forest the canopy is everywhere: it must not stop players, pop the camera, eat spells or catch the cursor.
- **2026-12-07 — Forest lighting for Mission 1.** Late afternoon (clock 15.2), thicker green-tinted haze, faint sun rays and a light colour grade. *Why:* shafts of light under a canopy, and haze that hides how long the strip is. Superseded the earlier early-afternoon settings. Superseded on 2026-12-07 by "Lilac haze for a magical forest" below.

- **2026-12-07 — Keep the approved Lantern Court surface treatment.** Smooth faces and modeled bevels preserve the Blender shapes while the stud-texture pass is deferred. The bevels stay; the deferred stud-texture pass was done on 2026-12-07 ("Studs return as a texture on every piece" below).

- **2026-12-07 — Lantern Court is the world's look; the stud style is paused.** The lobby and Mission 1 are rebuilt from Lantern Court, and box assets build without studs (`Kit.studs = false`). *Why:* the owner: "use our new assets, you can get rid of stud style for now" ([[feedback-2026-12-07-explorable-forest]]). *Instead of:* a stud-texture pass on Lantern Court, still possible later. The pause was superseded on 2026-12-07 by "Studs return as a texture on every piece" below; Lantern Court stays the look.
- **2026-12-07 — No neon and no lights in the forest.** *Why:* the owner: "don't add random unnecessary objects or neons, it's a magical forest." *Instead of:* glowing crystals and lantern posts along the trail.
- **2026-12-07 — Lilac haze for a magical forest.** Clock 15.6, a lilac-blue atmosphere (density 0.42), no extra saturation in the grade. *Why:* Lantern Court's colours are already saturated, and the cooler haze reads as magical rather than murky while hiding long views through the open forest. *Instead of:* the green-tinted haze. Superseded on 2026-12-11 for the lobby by "The lobby's own pink-lilac light" below; Mission 1 keeps it.
- **2026-12-07 — The GUI has its own look, from the owner's GUI concepts.** Gold-framed purple panels and Merriweather and Nunito fonts, the same on screen and on in-world signs and plates. *Why:* the owner supplied concepts and asked for the GUI to match them exactly. *Instead of:* the dark translucent panels and Gotham fonts.
- **2026-12-07 — The mission gate's colours come from the owner's gate sheet.** Sampled from its hero view, then made a little greyer and the trim more orange after comparing renders side by side. *Why:* the owner asked for the exact gate ([[art-reference-mission-gate-2026-12-07]]). *Instead of:* the kit's existing stone, banner and portal colours, which are paler and bluer.
- **2026-12-07 — Flat tints only on leaves, never on ground tiles.** *Why:* a flat-tinted snow tile loses its baked colours and looked like a rug on the grass; on leaf masses the shape still carries the shading.
- **2026-12-07 — Studs return as a texture on every piece.** A "Studs" MaterialVariant on SmoothPlastic, with images drawn in the repo and uploaded to Roblox, applied by `Kit.build` and `Kit.tree` to every part except Neon and small greenery. *Why:* the owner asked for "a stud texture so it would look like in reference image" ([[feedback-2026-12-07-lobby-decisions]]). A MaterialVariant shows on every face of Parts and of Lantern Court's unions alike, keeps their colours, and costs the same however many parts use it. *Instead of:* Roblox's Studs surface, which needs Plastic, draws on Parts only and would leave Lantern Court bare; or modelled studs, which add geometry to every piece. Its drawn images were replaced on 2026-12-07 by "Small classic studs, with the Resurface plugin's maps" below; the variant itself stays. It reaches Mission 1 too, since both are built by the same `Kit` module; whether Mission 1 keeps it is the owner's call ([[open-questions]]).
- **2026-12-07 — In the lobby only the pink crystals glow.** Every other Neon part there is made matt by the map script, and the lobby has no lights. *Why:* the owner: "Glow only in those pink diamonds, don't add random glow." *Instead of:* the gate glowing as on its sheet, with lantern and portal lights. Superseded in part on 2026-12-08 by "The portal glows too" below.
- **2026-12-08 — The portal glows too.** In the lobby the gate's portal surface, swirl and gold trim stay Neon, and each client adds a light, motion and sparkles to it ([[mission-gate]]). Everything else keeps the rule: only the pink crystals glow, and the map has no lights. *Why:* the owner asked for the portal to "glow and animate", "fancy and with particle effects" ([[feedback-2026-12-08-training-ground-portal-wall]]). *Instead of:* the lantern glass and the map pack's lamps glowing too, which the owner did not ask for.
- **2026-12-07 — Small classic studs, with the Resurface plugin's maps.** The "Studs" variant takes the colour and normal maps of the classic Studs surface that the Resurface plugin uses, at one stud per stud, with no roughness map. The owner: "I don't like our circular stud textures, I want more like real small studs" ([[feedback-2026-12-07-classic-studs]]). *Why:* the owner's call. These maps give each stud a lit top and a shadowed side, as on a real brick, while the drawn texture read as large flat rings. Setting them in `studio/build_map.luau` keeps the world reproducible. Every part already uses the variant by name, so nothing else changed. *Instead of:* pressing the plugin's buttons on the parts, which the Studio MCP cannot do (the plugin offers it no actions) and which every map rebuild would undo; or redrawing our own images in the classic style, which is still possible and would end the dependence on another creator's images ([[open-questions]]).
- **2026-12-07 — The map pack's pieces keep their own studs, with three colour changes.** They stay Plastic with the pack's Studs surfaces, without the "Studs" MaterialVariant. When the map is built, the water pieces' turf takes the lawn's green, the swamp paths' browns are 30% lighter, and glowing parts take the kit's lantern-glass colour and turn matt ([[studded-map-pack]]). *Why:* the pack's studs are already classic Roblox studs and sit well beside the texture. The pack's darker grass framed the pond in a dark square; the paths, made for brighter light, looked near black in the lobby's tree shade (a test with SmoothPlastic looked the same, so the material was not the cause); matt lime globes read as green balls. *Instead of:* putting the Studs variant on the pack's parts, or using its colours as bought.
- **2026-12-08 — Signs and cloth stay smooth.** The gate's name plate and the north-star banners have no studs. The owner: "Remove stud texture from mission 1 table and from all flags" ([[feedback-2026-12-08-smooth-plates-markets-salesmen]]). *Why:* the owner's call; studs make a plate or a cloth read as bricks. *Instead of:* studs on every piece without exception.

- **2026-12-08 — Use material-specific finishes for the wands.** Walnut shows its grain, purple leather winds around the grip, and the gold has cut reflective edges. *Why:* the owner wants each material to read clearly on a hand-held prop. *Instead of:* the uniform stud treatment used on map pieces.
- **2026-12-08 — Crystals are glass round a glowing core.** A Neon part is lit evenly, so a Neon crystal reads as a flat shape. Glass shows its faces, and the core glows through it. The owner: "Those crystals should look more like crystals and not just glow max should glow but also be visible that they're crystals" ([[feedback-2026-12-08-clean-gate-wall-crystals]]). *Why:* the owner's call; Glass at 15% transparency was clearest of the variants tried in Studio. *Instead of:* all-Neon crystals; or half-transparent SmoothPlastic, which hid the core.

- **2026-12-08 — Model the staff diamonds as cut gemstones.** Give the violet stones refraction and thickness, and distinguish mounted stones from free ones through their settings and motion. *Why:* the owner identified the violet parts as diamonds in [[art-reference-wizard-staffs-2026-12-08]]. *Instead of:* using opaque violet enamel for both the stones and the crown.

- **2026-12-09 — Carry the illustrated book style into play.** The portrait seal, parchment, compass rim and jewelled trays come from the supplied gameplay sheets. *Why:* the owner wants the gameplay controls to match the new market. *Instead of:* the earlier purple panel skin for those controls.
- **2026-12-11 — The lobby's own pink-lilac light, under the Strawberry Cream sky; Mission 1 keeps the forest light.** The place's Lighting takes the owner's settings (table above) and the "Strawberry Cream Cloudlight Sky"; Mission 1's lilac haze, light and the "Scandinavian Cliff Sky" move to `Config.Missions[1].look`, swapped in by the client. *Why:* the owner gave these settings and this sky for the lobby; since the lobby and Mission 1 share one `Lighting`, setting them on the place alone would have changed Mission 1 too. *Instead of:* one look for the whole place. Fog instead of haze in the lobby because the owner's settings name fog, which an Atmosphere hides.
- **2026-12-11 — The gate, its stairs and the bannered towers are the wall's warm concrete.** `gate_stone` takes the concrete's three shades. The two Lantern Court towers are tinted flat `wall_concrete`, the rock bases of their crystal clusters take the concrete too, and the Grass Stairs' grey steps are mapped to concrete by brightness. *Why:* the owner: the gate and the two side towers "stand out in that purple" against the concrete wall. The banners, name plate, crystals and portal keep their purple, gold and pink. *Instead of:* the gate's lilac stone from its sheet.
- **2026-12-12 — The glow rule is the lobby's; the arena glows.** *Why:* the owner's arena concept is a magical night full of light. *Instead of:* matt pieces in the arena too.
- **2026-12-12 — A colour per tier for the wands and staffs.** I purple, II blue, III green, IV orange, V white with gold, the same on the wand and the staff of a tier; the staffs take materials to match (Ice, Wood, CrackedLava and Basalt). *Why:* the owner found them too alike and too purple ([[feedback-2026-12-12-wand-staff-colours]]). *Instead of:* purple and gold on every item.
- **2026-12-15 — Checks over studs for the endless tower's walls.** Brown blocks in two shades under a layer of grass blocks, the darker checks a texture laid over the studded parts by world position, so the studs show through and no part is added ([[tower-map]]). *Why:* the owner's reference for the tower's walls, a cliff of brown blocks laid as checks ([[feedback-2026-12-15-tower-changes]]); the Battle Arena's checked grass is laid the same way. *Instead of:* a part for every check.
- **2026-12-15 — The tower's stage ground has the Universal studs.** The Resurface plugin's Universal surface (a stud with an inlet), as a `Universal` MaterialVariant, on the tower's floors alone; every other part keeps the classic studs ([[tower-map]]). *Why:* the owner: "make stud for this ground to be universal instead of default stud style (resurface plugin has that stud style) so just for ground in stages" ([[feedback-2026-12-15-tower-polish]]). *Instead of:* the classic studs there too.

## Related

[[asset-kit]] · [[mission-gate]] · [[lobby]] · [[feedback-2026-12-07-lobby-decisions]] · [[art-references-2026-12-07]] · [[art-reference-mission-gate-2026-12-07]] · [[gui-concepts-2026-12-07]] · [[gui-art]] · [[level-structure]] · [[mission-1-forest-path]]
