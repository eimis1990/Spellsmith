---
type: entity
tags: [progression, combat, effects, map, balance]
aliases: [Wizard capes, Capes, Cape, Cape tiers, Wanderer's Cloak, Ember Cloak, Frostweave Cape, Wildwood Mantle, Astral Mantle, Stormcaller Cloak, Tidecaller Cape, Holo Mantle, Void Shroud, Chrono Mantle, Cape podium, CapePodium, CapeService, Capes.luau, CapeLooks, SpellsmithCapeFX]
updated: 2026-12-13
reviewed: true
---
# Wizard capes

Ten capes a wizard can wear, a ladder of upgrades from tier I, the plain Wanderer's Cloak, to tier X, the clockwork Chrono Mantle. They float over a podium on the [[lobby]]'s spawn ground; E at one buys it with coins (tier I is free) and puts it on, E at one the player has puts it on, and E at the one worn takes it off. A worn cape hangs from the shoulders, swings and ripples as its wearer moves, and gives them levitation, a double press of Jump ([[combat-and-controls]]). The higher the tier, the longer and faster the float, the stronger the trail, the more magic it resists, and the more it does to the eye: from tier V each has moving parts in and around it as well as its particles. Each cape is one skinned mesh with bones, made in headless Blender from code; its cloth was painted by fal.ai's Nano Banana 3 over each cape's own painted layout, in rich materials whose thread glows and shines ([[feedback-2026-12-13-wizard-capes-and-levitation]], [[feedback-2026-12-13-ten-capes]], [[feedback-2026-12-13-cape-looks]]).

## Current design

Code: `Config.Capes`, `Config.cape`, `Config.capeResist`, `Config.CapeRange` and the `Levitate…` numbers in `Config.luau`; `CapeService.luau` (server); `Capes.luau`, `CapeLooks.luau` and `Levitation.luau` (client); buying and the saved fields in `ProgressionService.luau`. Assets: `assets/models/capes/`; `studio/build_capes.luau`, `studio/build_cape_fx.luau`; the podium is the box kit's `cape_podium` ([[asset-kit]]).

**The ladder** (`Config.Capes`)

| Tier | Cape (`id`) | Coins | Level | Float | Speed afloat | Cooldown | Trail | Resists |
|---|---|---:|---:|---:|---:|---:|---:|---|
| I | Wanderer's Cloak (`Wanderer`) | free | 1 | 4 s | ×1.00 | 9 s | none | nothing |
| II | Ember Cloak (`Ember`) | 400 | 2 | 4.5 s | ×1.00 | 8.5 s | 0.25 | Fire 20% |
| III | Frostweave Cape (`Frost`) | 800 | 3 | 4.5 s | ×1.05 | 8 s | 0.3 | Frost 25% |
| IV | Wildwood Mantle (`Wildwood`) | 1,400 | 5 | 5 s | ×1.10 | 8 s | 0.35 | Nature 30%, Earth 10% |
| V | Astral Mantle (`Astral`) | 2,200 | 7 | 5.5 s | ×1.15 | 7.5 s | 0.5 | Arcane 30%, Light 10%, Shadow 10% |
| VI | Stormcaller Cloak (`Storm`) | 3,200 | 9 | 5.5 s | ×1.40 | 7 s | 0.6 | Lightning 35%, Wind 20% |
| VII | Tidecaller Cape (`Tide`) | 4,500 | 11 | 7 s | ×1.15 | 7 s | 0.6 | Water 35%, Fire 15%, Frost 15% |
| VIII | Holo Mantle (`Holo`) | 6,500 | 13 | 6.5 s | ×1.30 | 6.5 s | 0.8 | Light 40%, every other element 10% |
| IX | Void Shroud (`Void`) | 9,000 | 16 | 7 s | ×1.40 | 6 s | 0.9 | Shadow 50%, every other element 20% |
| X | Chrono Mantle (`Chrono`) | 12,500 | 20 | 8 s | ×1.50 | 5 s | 1.0 | every element 35% |

- **Float** is how long a levitation lasts; **speed afloat** multiplies the wearer's walking speed while afloat (a slow still slows them); **cooldown** counts from one lift-off to the next; **trail** is how strong the trail they leave while afloat is (its width, life and opacity), and the Void Shroud's and the Chrono Mantle's also show when the wearer runs (over 12 studs a second).
- **Resists** takes that share off the damage of a hit of that element that reaches the wearer: another player's spell in the [[battle-arena]], and since 2026-12-13 every enemy attack, which now has an element ([[enemy-behavior]]): Mission 1's Green Slimes Nature, Frost Slimes Frost, Armored Golems Earth, the Crystal Guardian Arcane; Mission 2's Venom Spitter, Spore Shaman and Mycelium Overlord Nature, the Mire Brute Earth. The share is the cape's number for that element, else its "every other element" number (`Config.capeResist`), multiplied in after the item in hand's defense and before the shield (`ProgressionService.defense`). A burn or poison tick is already worked out from a resisted hit. Statuses are not shortened.
- **Buying** (`Progression.toggleCape`): E at a cape the player has not got buys it if they have reached its level and have the coins, takes the price, adds it to their capes and puts it on; else a notice says "Reach level 9 for the Stormcaller Cloak" or "The Stormcaller Cloak costs 3200 coins". Capes bought are kept for good; the three first capes, free until 2026-12-13, stay owned by whoever took them. The first time a cape is bought (or the free one taken), the [[item-reveal]] shows "CAPE ACQUIRED", its name and "Double-tap Jump to levitate · Ns afloat"; after that a toast says it is on, or taken off.

**The cloth** (since 2026-12-13, [[feedback-2026-12-13-cape-looks]]): each cape's design is first painted in code (`paint.py`: its outline, hem, emblems and bands where the mesh and the moving parts expect them), then repainted by Nano Banana 3 (`gen_art.py`, `google/nano-banana-3/edit`, the layout as the reference, 3:4 at 2K, two takes) as a rich material that keeps the layout; a second generated sheet gives each its lining and its extra piece's material. `paint.py` then takes the colour from the chosen take, keeps its own crisp trim along the mesh's edges, and draws the glow (the layout's glowing features where the picture is bright on them, and colours that glow by each cape's rule), the metal (gold or silver thread found by colour), the relief for the normal map (the picture's own fine detail: embroidery, weave, engraving) and the roughness, from how each cloth takes the light:

| Cape | Cloth (take used) | Lining | Extra piece | Roughness |
|---|---|---|---|---:|
| Wanderer | worn brown wool felt, a stitched line, leather edging (1) | undyed brown linen | – | 0.88 |
| Ember | crimson velvet, flames embroidered in orange and gold silk, an ornate top band (2) | charcoal-red silk with embers | crimson velvet hood with a gold edge | 0.72 |
| Frost | ice-silk satin, snow white to sapphire, silver snowflakes, frost lace (2) | navy satin with silver snowflakes | arctic fur | 0.5 |
| Wildwood | moss and bark fibres under painted leaves, pink flowers, fireflies (1) | woven leaf-fibre cloth | thick moss | 0.9 |
| Astral | midnight velvet, nebulae, gold-thread stars and constellations, an ornate gold top (1) | violet satin with silver stars | midnight velvet with gold stars | 0.7 |
| Storm | storm-grey wool, clouds, glowing lightning thread, a silver medallion (2) | grey silk with lightning veins | cloud wool with lightning threads | 0.8 |
| Tide | ocean silk with a wet sheen, foam-crested waves, pearls, caustics (2) | navy silk with ripples | turquoise wave silk | 0.38 |
| Holo | holographic film: shimmering iridescent facets with glowing edges (2) | pearlescent lavender film | the same film | 0.18 |
| Void | glossy black-violet silk, glowing runes, the eye and its cracks (2) | matte black-violet silk | black silk | 0.42 |
| Chrono | gold brocade and engraved bronze plates: gear sockets, circuit lines, rivets, an enamel dial, cyan gems (1) | dark leather with gold stitching | engraved gold armour plate | 0.45 |

Metal lowers the roughness further (by 0.45 at full metal). The Wildwood's leaf cards keep their painted leaf colours.

**The ten looks**

| Tier | Design (the layout's motifs) | Shape (`build.py`) | Particles (`build_cape_fx.luau`) | Moving parts (`CapeLooks.luau`) |
|---|---|---|---|---|
| I Wanderer | Brown wool, a stitched line inside a leather edge and over the hem; nothing glows | A plain, slightly worn hem; bronze clasps | none | none |
| II Ember | Crimson, flame tongues rising from the hem, embers, a gold sun | Seven flame tongues; a draped hood | embers rising off the cloth (Roblox's sparkle) | none |
| III Frost | White to deep blue, snowflakes, frost ferns, a great snowflake | Eleven icicles; a fur mantle | snow falling from the hem (pack V2-250) | none |
| IV Wildwood | Bark brown into moss green, vines with leaves, glowing flowers and fireflies | Nine leaf tips; 70 3D leaf cards over the cloth in four colours; a moss mantle | fireflies drifting round it (V2-224) | none |
| V Astral | Midnight starfield, constellations, a gold eight-point star | A shallow V; a stand-up collar; gold clasps | stardust twinkling over it (V2-103) | five gold stars circling upright behind the back, twinkling |
| VI Storm | Slate storm sky, clouds, forks of glowing lightning, a bolt in a silver ring | Eleven jagged points; a hood | small zaps over the cloth (V2-114), cloud rolling off the hem (V2-209) | three forks of lightning between random points of the cloth, redrawn every 0.09 s (faster afloat) |
| VII Tide | Deep blue to teal, wave bands with foam crests, bubbles, light netting, a shell spiral of foam and pearls | Six breaking waves; a wave collar; silver clasps | bubbles rising (V2-202), drops falling from the hem (V2-25) | three water orbs (glass round a glowing core) circling the waist, bobbing |
| VIII Holo | Iridescent glass facets with glowing white edges, prism stars; the whole cloth glows a little | Two long tails (a deep V up the middle); a faceted hood; 35% see-through | rainbow glitter (V2-199) and red and blue glitch squares (V2-37) | seven glass prisms in two rings round the body, turning both ways and shifting hue; the glow cycles through the hues |
| IX Void | Black-violet, a faint nebula, two columns of glowing runes, an eye with violet cracks running from it | Thirteen ragged strips; a deep hood | shadow smoke off the cloth (V2-21), violet motes (V2-191), smoke from the hem (V1-88) | five glowing violet tendrils streaming back from the hem, waving; three black orbs in violet rings circling the body; a smoke trail |
| X Chrono | Gold over bronze, engraved gear sockets joined by circuit lines, a clock dial, glowing blue gems | Five pointed panels; gold pauldrons (two plates each) | gold dust (V2-18), glints (V1-35) | four gold gears turning on the cloth over their sockets, riding its bones; two clock hands turning on the dial (6 s and 60 s a turn); a glowing dial (2.2 across) and a gear turning against each other 1.7 studs behind the back and 2.2 up, above and behind the head: clear of a wide hat's brim, and framing the hat from the camera behind the player (0.55 behind at the head's height until 2026-12-13, when it stood through the owner's hat) |

All ten share the cut: a lining, cloth 0.045 thick, three soft folds deepening to the hem, a hem flaring behind the legs, a fine twill in the normal map, metallic thread (`MetalnessMap`; the Chrono Mantle's cloth is half metal), the glow mask (`EmissiveStrength` 0 to 2.6). Particles thicken 2.5 times while the wearer levitates. Moving parts and particles show only within 110 studs of the camera; the bones bend within 160.

| Cape | Triangles | Roblox model (the generated cloth, 2026-12-13) |
|---|---:|---|
| Wanderer | 6,312 | 101529816105095 |
| Ember | 14,800 | 98725972406211 |
| Frost | 14,012 | 108759620343397 |
| Wildwood | 15,132 | 124555818412267 |
| Astral | 10,480 | 91746093632371 |
| Storm | 15,360 | 87808020036143 |
| Tide | 13,280 | 130674873638611 |
| Holo | 14,240 | 122143707333930 |
| Void | 18,440 | 116293961185057 |
| Chrono | 16,456 | 109031260539621 |
| Props (moving parts) | Star, Gear, Shard, Dial, HandLong, HandShort | 124896914425957 |

The maps' ids are in `src/ServerStorage/Spellsmith/CapeData.luau`.

**Wearing one** (`CapeService.luau`)

- E at a stand, within 9 studs (its prompt's reach; the server checks 14, `Config.CapeRange`). Each client sets the prompt's words for its own player: "Buy · 1,400", "Take (free)", "Level 9" (not yet), "Wear" or "Take off", and its title, the tier and name.
- Saved: the capes a player has (`capes`) and the one worn (`cape`) ([[progression]]). The cape worn is put back on every new character, once the avatar's look has loaded (at most 6 s), and on joining.
- The player's `Cape` attribute names the cape worn; levitation and every client's drawing read it.

**The fit** (`CapeService.fit`)

| Step | Rule |
|---|---|
| Made for | R15's blocky avatar: an upper torso 2 wide, 1.6 tall and 1 deep, its top 4 studs over the floor |
| Stretched | Across by the torso's width / 1.9 (the cape's shoulders), down by the height of the torso's top over the floor / 4, out by the torso's depth / 1; each clamped to 0.6–1.8 (depth 0.6–1.6). The mesh's size, every bone's place in it (parents first) and the pivot are scaled together, so the bones still bend it right. The owner's slender avatar (torso 1.50 × 1.77 × 0.90, shoulders 4.4 up) gets 0.79 × 1.10 × 0.90. The cape's moving parts are placed by the same stretch (the cape's `Fit` attribute) |
| Seated | The cape's origin, the middle of its top edge over the back, on the torso's top-back edge: the avatar's `NeckAttachment` gives the height and its `BodyBackAttachment` the back, 0.03 behind it (the torso's size where they are missing; an R6 `Torso` works the same) |
| Held | A `Weld` to the upper torso (`CapeWeld`); the cape's mesh is massless and does not collide, touch or block raycasts, so spells, aim and the camera ignore it |
| Back accessories | Accessories on the back (`BodyBackAttachment`, `WaistBackAttachment`: wings, swords, packs) are hidden while a cape is on, their own transparency kept in an attribute and put back when it comes off |

On the cape, the top edge lies on the shoulders (its ends 0.36 forward of the back, by the neck in the middle; a collar starts behind the head), rolls over the back edge of the torso and hangs down, never forward of the back, so it does not cut into the body. Checked on six avatars: the owner's, R15 blocky, tall and thin (width 0.7), Rthro-proportioned, short (height 0.9), R6.

**How it moves** (`Capes.luau`, on every client, for every cape; a bone's `Transform` does not replicate)

- Bones: Root (deforms nothing, Roblox's rule), Collar (never turned: the run over the shoulders, the collar, hood rim, mantle, pauldrons, clasps), and three chains of four bones, `L1`…`L4`, `M1`…`M4`, `R1`…`R4`, hanging down the back at a fifth, the middle and four fifths of its width. Weights blend two chains across and two bones down (at most four), set in code; the Wildwood's leaves and the hoods ride the cloth's weights where they lie.
- A worn cape swings back with the wearer's forward speed (about 0.66 rad, 38°, at walking speed 16, more running), lifts as they fall, drops a little as they rise, never forward of the legs, and lags to the side when they strafe; both on damped springs (stiffness 55 and 40), shared down each chain (half at the shoulders, the rest curling lower). A wave runs down it, faster and larger with speed; the outer chains twist against each other. While its wearer levitates it billows (0.3 rad more, a bigger and faster wave), its glow rises to 1.9 times and its trail shows.
- A cape is decorated (its particles, moving parts and trail) on its first frame with the effect library `ReplicatedStorage.SpellsmithCapeFX` on the client: a player's own cape can arrive with their character before the library does, and was until 2026-12-13 left bare until put on again. A cape whose mesh or bones have not all arrived is tried again every half second.
- Moving parts are placed every frame: those circling from the cape's origin frame (so they follow the torso, or a cape turning on the podium), those on the cloth from their bone's moved frame (`Bone.TransformedWorldCFrame`), the Stormcaller's lightning between bones' moved points, the Void's tendrils from the hem bones. The trail runs between two points low on the wearer's back, its width by the trail's strength; the Void's is drawn with smoke.
- On the podium: each cape is anchored by the server 4.4 over its stand (its hem about half a stud over the plate), turned to show its outside; each client turns it about the middle of the cloth (0.55 rad/s), bobs it 0.22, billows it gently, lays a small magic circle of its colours on the stand (1.7 across), and runs its particles and moving parts.

**The podium** (`cape_podium`, `Map.Lobby.CapePodium`)

On the loam east of the spawn, centred at (46, 67), its front turned west to the spawn, between the willow and the maple ([[lobby]]). A platform of warm concrete 23.6 wide and 15 deep in two levels: a low front row (0.9 up) with tiers I to V and a raised back terrace (2.3 up) with tiers VI to X, a step up at each end, gold bands along the front edges, a purple strip inlaid along each row. Ten pedestals of concrete, 4.6 apart, tier I on a visitor's left (north), each with a gold band, a name plate on its front and a purple top plate with a gold star, named `Stand_<cape id>`; the front row's tops 3.0 over the ground, the back row's 4.4. A purple sign "Wizard Capes" in a gold frame, 12.4 up, between two concrete piers behind. 197 parts with the stud texture; nothing glows. The server floats the capes and adds the prompts at start (`CapeService`); the podium streams in whole (`Atomic`).

Over the stand nearest the player (within 12 studs) a card shows the cape's tier and name; its price and level, "FREE · E to take", "OWNED · E to wear" or "WEARING" (red when the level is not reached, orange when the coins are short); its float, speed and cooldown; and what it resists, in its colour (`Capes.luau`).

**From code to game**

| Step | Where | What |
|---|---|---|
| 1. Layout | `assets/models/capes/paint.py --layout` (system Python, Pillow) | Each design drawn in studs on a canvas (stars stay round however the cape widens): `layout.png` |
| 1b. Generate | `assets/models/capes/gen_art.py main`, `pick`, `swatch` (fal.ai, `FAL_KEY`) | Nano Banana 3 repaints each layout (two takes, `gen_main_1.png`, `gen_main_2.png`); the take chosen (`build/picks.json`) is the reference for the lining and extra-piece sheet (`gen_swatch.png`) |
| 1c. Paint | `assets/models/capes/paint.py` | The maps from the chosen take and sheet (the painted design alone with `--procedural`), warped into the texture's outside band; the lining, trim, extra piece's and leaf bands below it. Writes the colour, glow, metalness, roughness and normal maps, 1024 × 1024 |
| 2. Build | `assets/models/capes/build.py` (headless Blender) | The sheet as a grid over the shoulders and down the back to the hem, given thickness by a Solidify (its inner shell takes the lining, its rim the trim); the collar, hood, mantle or pauldrons, the leaf cards and the clasps; the armature and weights from `specs.py`; renders on a box avatar (back, front, side, a running swing); a GLB with the skin. Blender (−X, Z, Y) is the cape's (X, Y, Z), as Roblox's import turns it |
| 2b. Props | `assets/models/capes/props.py` (headless Blender) | The moving parts' meshes: a star, a gear, a crystal shard, a dial ring with hour marks, two clock hands, each 1 stud across, made round the point it turns about |
| 3. Upload | `assets/models/capes/upload.py` | Each GLB as a Model through Open Cloud, the four maps through the MCP's `upload_image`; ids in `build/ids.json` |
| 4. Data | `assets/models/capes/write_data.py` → `CapeData.luau` | The ids and each cape's glow, size and see-through share, and the props model |
| 5. Assemble | `studio/build_capes.luau` (Studio Edit) → `ServerStorage.Spellsmith.Capes` | Each cape a Model of one MeshPart `Cape` with its 14 bones and a `SurfaceAppearance`, its pivot at the cape's origin. Kept in the place: `SurfaceAppearance` maps can only be set in Studio |
| 6. Effects | `studio/build_cape_fx.luau` (Studio Edit) → `ReplicatedStorage.SpellsmithCapeFX` | The props (`Props`, with each mesh's `Center`), each cape's tuned emitters (`<id>.Cloth`, put in the cape's mesh; `<id>.Hem`, put on the hem's bones) cloned from the pack copies in `VFXSource`, and the Void's tendril beam (`Void.Wisp`). Kept in the place ([[vfx-library]]) |

```
python assets/models/capes/paint.py --layout
python assets/models/capes/gen_art.py main
python assets/models/capes/gen_art.py pick Ember=2 ...
python assets/models/capes/gen_art.py swatch
python assets/models/capes/paint.py
& "C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe" -b --factory-startup --python assets/models/capes/build.py
& "C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe" -b --factory-startup --python assets/models/capes/props.py
python assets/models/capes/upload.py <studio id> <creator user id> <Cape ...> Props
python assets/models/capes/write_data.py
```

then `tools/push_src.py`, `studio/build_capes.luau` and `studio/build_cape_fx.luau` in Edit mode. The `build/` folder is not in the repo; `preview.jpg` is. The texture's layout (`specs.py`): the outside 0–0.66 of its height, the lining 0.67–0.75, the trim 0.76–0.78, the extra piece 0.79–0.945, the Wildwood's leaves 0.955–1 (the outside had 0–0.72 and the extra piece a thin strip until the cloth was generated, when all ten were rebuilt and uploaded again).

**Checked in Studio playtests on 2026-12-13** (Windows PC, a throwaway save key, deleted after, or the owner's save only read): the first round (three capes: the reveal, wearing and taking off, the save, the fit on six avatars, a recorded levitation); then the ladder: all ten floating on the new podium with their particles and moving parts; the nearest stand's card; a tier VI cape refused at level 1 ("Reach level 9 for the Stormcaller Cloak"); after an admin grant of level 20 and 60,000 coins, the Chrono Mantle bought (the purse 47,500, the reveal's event "first") and worn, its dial, hands, gears and halo seen, then a recorded levitation walking: 24 studs a second afloat (16 × 1.5) for 8 s, the golden trail and its circle; the Void Shroud bought and recorded afloat (orbs, eye, runes, its circle); seven NPC avatars wearing the seven new capes. No errors from the change in either log. Not checked: a resisted hit in play (an enemy's or a player's), other players seeing the capes, touch and gamepads, a phone, missions and the arena with a cape, the Stormcaller's lightning seen clearly in a capture, the frame rate with many capes.

## Decisions

- **2026-12-13 — Three capes, each an element's.** Fire (the Ember Cloak), Arcane (the Astral Mantle) and Frost (the Frostweave Cape), each with its own silhouette (a hood, a collar, a fur mantle; flames, a V, icicles) and its element's magic circle. *Why:* the owner asked for three nice designs; tying them to elements reuses the circles and colours players already know. *Instead of:* three colourways of one cape.
- **2026-12-13 — Skinned capes, bent on the client.** One mesh, three chains of four bones, weights from code; each client turns the bones from the wearer's motion. *Why:* a cape that swings and ripples reads as cloth and as worn; a skinned mesh bends without seams, and bones cost nothing to replicate. *Instead of:* rigid panels on hinges, or a flat cape welded still.
- **2026-12-13 — A cape is stretched to the avatar on each axis.** *Why:* "make sure cape is put on a player perfectly": scaled by the torso's width alone, the cape on the owner's slender avatar came out 0.75 times and ended at the hips. Stretching by width, height and depth on their own, with the bones moved to match, fits it to the ankles; checked on five body shapes. *Instead of:* `Model:ScaleTo` by the torso's width.
- **2026-12-13 — Back accessories hide while a cape is on.** *Why:* wings, swords and packs on the back would stick through the cape. *Instead of:* leaving them to clip.
- **2026-12-13 — Free for now, saved.** E puts a cape on; the capes had and the one worn are saved, so a price can be added later without losing what players have. *Why:* the owner: "for now for free". *Instead of:* a session-only cape. Superseded on 2026-12-13 by "Capes are bought with coins, tier I free" below.
- **2026-12-13 — The podium east of the spawn.** *Why:* the owner asked for it close to the spawn; the loam between the willow and the maple was free, and from there it faces the spawn. *Instead of:* north of the spawn on the walk to the bridge, where it would stand in the path.
- **2026-12-13 — Ten capes as a ladder of upgrades, seven new.** Tier I the plain Wanderer's Cloak, II–III the first Ember and Frost, IV Wildwood, V the first Astral, then Stormcaller, Tidecaller, Holo, Void and Chrono; five of the new ones after the owner's concept image (Holo, Wildwood, Stormcaller, Void, Chrono), two of Claude's (Wanderer, Tidecaller). *Why:* the owner: "I need all 10 then to be like upgrades … from simples to most amazing"; asked, they chose ten in all over eleven. The plain first tier makes the climb visible and gives every player levitation for free. *Instead of:* eleven capes; or the three first capes at the top.
- **2026-12-13 — Capes are bought with coins, tier I free.** Prices from 400 to 12,500 and levels from 2 to 20, beside the wands' (100–1,300) and staffs' (2,000–9,000); capes already taken stay owned. *Why:* the owner chose it; the stats make them worth buying, and the Coin Shop turns Robux into coins. *Instead of:* keeping them free, or showing prices while they stay free.
- **2026-12-13 — Stats that differ: float, speed, cooldown, trail, resistances.** Each tier floats longer or faster than the last and resists more; some lean one way (the Stormcaller is fast, the Tidecaller floats long); the two highest resist every element (20% and 35%) on top of their own. Resistances count against enemies too, whose attacks have elements now ([[enemy-behavior]]). *Why:* the owner asked for faster or longer floating, more visible trails and elemental resistances, the last two resisting nearly everything, "something that would make players want these to buy". *Instead of:* looks only, or one stat rising with the tier.
- **2026-12-13 — Moving parts from tier V, built by each client.** Orbiting props, parts riding the cloth's bones, lightning segments and smoke beams, all client-side round every cape, with particles from the owner's VFX packs tuned in Studio. *Why:* the owner expected moving parts in and around the capes from number 5 and pointed at their VFX place. Client-side parts cost no replication and can follow the bones' moved frames, which only clients have. *Instead of:* parts welded on the server, which cannot ride a bending cloth.
- **2026-12-13 — Two rows on the podium, one card at a time.** Tiers I–V in front, VI–X raised behind; only the nearest stand's card shows. *Why:* ten stands in one row would be 46 studs long, past the willow and the maple; ten cards at once covered the back row's capes in a playtest. *Instead of:* one long row, or a card over every stand.
- **2026-12-13 — The capes' cloth is generated from their painted layouts.** Nano Banana 3 repaints each cape's own layout, two takes, Claude picks one; a second sheet gives the lining and extra piece; the maps are drawn from the pictures, with a roughness per cloth. *Why:* the owner: "use more interesting materials and textures. You can also generate images for capes using fal.ai via nano banana 3. We need more fancy capes" ([[feedback-2026-12-13-cape-looks]]). Repainting the layout keeps every emblem where the mesh, the trims and the moving parts (the Chrono's gears) expect it, which a picture from words alone would not. *Instead of:* the flat colours of the painted designs; or pictures made without a layout.
- **2026-12-13 — Decorate a cape when the effect library is there.** *Why:* the owner's Chrono Mantle showed no moving parts until put on again: their cape arrived before the library. *Instead of:* decorating once, on arrival.
- **2026-12-13 — The Chrono Mantle's halo above and behind the head.** 1.7 studs behind the back, 2.2 up. *Why:* at 0.55 behind it stood through the owner's wide hat ("maybe we could make it further away from avatar"); moved only back (1.9) it cleared the brim but covered the head from the camera behind the player. *Instead of:* behind the head, close.

## Open questions

- Are the ladder's numbers right: the prices against what missions pay, the resistances in the arena (the top two might be too strong), the speed afloat in PvP ([[open-questions]])?

## Related

[[combat-and-controls]] · [[lobby]] · [[item-reveal]] · [[progression]] · [[enemy-behavior]] · [[battle-arena]] · [[asset-kit]] · [[vfx-library]] · [[magic-circles]] · [[feedback-2026-12-13-wizard-capes-and-levitation]] · [[feedback-2026-12-13-ten-capes]] · [[feedback-2026-12-13-cape-looks]] · [[mission-2-enemies]]
