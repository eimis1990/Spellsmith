---
type: entity
tags: [progression, combat, effects, map, balance]
aliases: [Wizard capes, Capes, Cape, Cape tiers, Wanderer's Cloak, Ember Cloak, Frostweave Cape, Wildwood Mantle, Astral Mantle, Stormcaller Cloak, Tidecaller Cape, Holo Mantle, Void Shroud, Chrono Mantle, Sakura Mantle, Phoenix Plume, Aurora Veil, Abyssal Leviathan, Dragonscale Mantle, Amethyst Geode, Phantom Veil, Solar Eclipse, Nebula Sovereign, Archmage Regalia, Cape viewer, CapeViewer, Cape Hall stands, Cape podium, CapePodium, CapeService, Capes.luau, CapeLooks, SpellsmithCapeFX]
updated: 2026-12-14
reviewed: true
---
# Wizard capes

Twenty capes a wizard can wear, a ladder of upgrades from tier I, the plain Wanderer's Cloak, to tier XX, the Archmage Regalia. They float in two rows of ten in the [[lobby]]'s Cape Hall; E at a stand, or a click or tap on its cape, opens the cape viewer full screen, with the cape large, its stats and one button to buy, wear or take it off. Every cape adds to its wearer's spell damage and health ([[player-stats]]), gives them levitation, a double press of Jump ([[combat-and-controls]]), and resists magic; the higher the tier, the more of each, and the more it does to the eye: from tier V moving parts in and around it, and from tier XI cloth that glows by itself in gradients (a lit lower edge, a glowing emblem, bioluminescent spots, molten seams), never neon stripes. The top seven need rebirths ([[rebirths]]). Each cape is one skinned mesh with bones, made in headless Blender from code; its cloth was painted by fal.ai's Nano Banana 3 over each cape's own painted layout ([[feedback-2026-12-13-wizard-capes-and-levitation]], [[feedback-2026-12-13-ten-capes]], [[feedback-2026-12-13-cape-looks]], [[feedback-2026-12-14-capes-progression-monetization]]).

## Current design

Code: `Config.Capes`, `Config.Rarities`, `Config.cape`, `Config.capeResist`, `Config.levitation`, `Config.CapeRange` and the `Levitate…` numbers in `Config.luau`; `CapeService.luau` (server); `Capes.luau`, `CapeLooks.luau`, `CapeViewer.luau` and `Levitation.luau` (client); buying and the saved fields in `ProgressionService.luau` (`toggleCape`, `capeAction`). Assets: `assets/models/capes/`; `studio/build_capes.luau`, `studio/build_cape_fx.luau`; the hall is `src/ServerStorage/Spellsmith/CapeHall.luau` with the box kit's `hall_stand`, `hall_stand_fancy` and the other hall pieces ([[asset-kit]]).

**The ladder** (`Config.Capes`; damage is the percent added to spell damage, health the health added)

| Tier | Cape (`id`) | Rarity | Coins | Level | Rebirths | Damage | Health | Float | Speed afloat | Cooldown | Trail | Resists |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| I | Wanderer's Cloak (`Wanderer`) | Common | free | 1 | – | +2% | +5 | 4 s | ×1.00 | 9 s | none | nothing |
| II | Ember Cloak (`Ember`) | Common | 400 | 2 | – | +4% | +10 | 4.5 s | ×1.00 | 8.5 s | 0.25 | Fire 20% |
| III | Frostweave Cape (`Frost`) | Common | 800 | 3 | – | +6% | +15 | 4.5 s | ×1.05 | 8 s | 0.3 | Frost 25% |
| IV | Wildwood Mantle (`Wildwood`) | Uncommon | 1,400 | 5 | – | +8% | +20 | 5 s | ×1.10 | 8 s | 0.35 | Nature 30%, Earth 10% |
| V | Astral Mantle (`Astral`) | Uncommon | 2,200 | 7 | – | +10% | +25 | 5.5 s | ×1.15 | 7.5 s | 0.5 | Arcane 30%, Light 10%, Shadow 10% |
| VI | Stormcaller Cloak (`Storm`) | Uncommon | 3,200 | 9 | – | +13% | +30 | 5.5 s | ×1.40 | 7 s | 0.6 | Lightning 35%, Wind 20% |
| VII | Tidecaller Cape (`Tide`) | Rare | 4,500 | 11 | – | +16% | +35 | 7 s | ×1.15 | 7 s | 0.6 | Water 35%, Fire 15%, Frost 15% |
| VIII | Holo Mantle (`Holo`) | Rare | 6,500 | 13 | – | +19% | +40 | 6.5 s | ×1.30 | 6.5 s | 0.8 | Light 40%, every other 10% |
| IX | Void Shroud (`Void`) | Rare | 9,000 | 16 | – | +22% | +45 | 7 s | ×1.40 | 6 s | 0.9 | Shadow 50%, every other 20% |
| X | Chrono Mantle (`Chrono`) | Epic | 12,500 | 20 | – | +25% | +50 | 8 s | ×1.50 | 5 s | 1.0 | every element 35% |
| XI | Sakura Mantle (`Sakura`) | Epic | 15,000 | 23 | – | +29% | +60 | 8.5 s | ×1.50 | 5 s | 1.0 | Nature 50%, Water 30%, every other 25% |
| XII | Phoenix Plume (`Phoenix`) | Epic | 19,000 | 26 | – | +33% | +70 | 8.5 s | ×1.60 | 4.8 s | 1.0 | Fire 55%, every other 27% |
| XIII | Aurora Veil (`Aurora`) | Legendary | 24,000 | 29 | – | +37% | +80 | 9 s | ×1.55 | 4.6 s | 1.0 | Frost 55%, Light 35%, every other 28% |
| XIV | Abyssal Leviathan (`Abyss`) | Legendary | 30,000 | 32 | 1 | +41% | +90 | 9 s | ×1.60 | 4.4 s | 1.0 | Water 60%, Shadow 35%, every other 30% |
| XV | Dragonscale Mantle (`Dragon`) | Legendary | 38,000 | 35 | 1 | +46% | +100 | 9 s | ×1.65 | 4.2 s | 1.0 | Earth 60%, Fire 40%, every other 31% |
| XVI | Amethyst Geode (`Geode`) | Legendary | 48,000 | 38 | 2 | +51% | +115 | 9.5 s | ×1.65 | 4 s | 1.0 | Arcane 60%, Earth 40%, every other 33% |
| XVII | Phantom Veil (`Phantom`) | Mythic | 60,000 | 41 | 2 | +56% | +130 | 9.5 s | ×1.70 | 3.8 s | 1.0 | Shadow 60%, Arcane 40%, every other 34% |
| XVIII | Solar Eclipse (`Eclipse`) | Mythic | 75,000 | 44 | 3 | +62% | +145 | 10 s | ×1.70 | 3.6 s | 1.0 | Light 60%, Shadow 50%, every other 36% |
| XIX | Nebula Sovereign (`Nebula`) | Mythic | 95,000 | 47 | 4 | +68% | +160 | 10 s | ×1.75 | 3.4 s | 1.0 | Arcane 65%, Light 45%, every other 38% |
| XX | Archmage Regalia (`Archmage`) | Mythic | 120,000 | 50 | 5 | +75% | +180 | 10 s | ×1.80 | 3.2 s | 1.0 | every element 45% |

- **Damage** multiplies every spell's damage by (1 + the percent), after the item in hand's multiplier and before the rebirths' ([[player-stats]]); **health** adds to the wearer's maximum health. Both count only while the cape is worn.
- **Rarity** colours the cape's name on its stand's label and in the viewer (`Config.Rarities`: Common grey, Uncommon green, Rare blue, Epic purple, Legendary gold, Mythic pink) and the viewer's glow.
- **Float** is how long a levitation lasts; **speed afloat** multiplies the wearer's walking speed while afloat (a slow still slows them); **cooldown** counts from one lift-off to the next; **trail** is how strong the trail they leave while afloat is (its width, life and opacity; since 2026-12-13 from strength 0.5 two twisting streamers too, and more star dust the stronger it is), and the Void Shroud's and the Chrono Mantle's also show when the wearer runs (over 12 studs a second). The Sky Walker pass adds 3 s to the float and takes 2 s off the cooldown, never under 2.5 s ([[shop]]).
- **Resists** takes that share off the damage of a hit of that element that reaches the wearer: another player's spell in the [[battle-arena]], and since 2026-12-13 every enemy attack, which has an element ([[enemy-behavior]]). The share is the cape's number for that element, else its "every other element" number (`Config.capeResist`), multiplied in after the item in hand's defense and before the shield (`ProgressionService.defense`). A burn or poison tick is already worked out from a resisted hit. Statuses are not shortened. From tier XI every cape resists every element by at least a quarter.
- **Buying** (`Progression.capeAction`, through the viewer's button; `Progression.toggleCape` is the same rule): a cape the player has not got is bought if they have its rebirths, its level and the coins; the price is taken, it is added to their capes and put on; else a notice says "The Abyssal Leviathan needs 1 rebirth", "Reach level 23 for the Sakura Mantle" or "The Sakura Mantle costs 15000 coins". The server takes the viewer's buy, wear and take-off only from a player within 40 studs of the cape's stand (`Config.CapeRange`, `CapeService.request`): in the hall. Capes bought are kept for good, and a cape owned stays wearable whatever the level (after a rebirth too). The bundles give one cape each at once, whatever the level ([[shop]]). The first time a cape is bought (or the free one taken), the [[item-reveal]] shows "CAPE ACQUIRED", its name and "Double-tap Jump to levitate · Ns afloat"; after that a toast says it is on, or taken off. A cape of tier XI or higher bought is told to the whole server ("<name> unlocked the Sakura Mantle!", a banner and a chat line).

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
| Sakura | silk crepe from blossom white through pink to plum, cherry branches with blossoms embroidered in pink and white silk, a gold blossom crest; the lower blossoms lit like lanterns (1) | deep plum silk with blossom shadows | plum silk collar | 0.55 |
| Phoenix | a firebird's plumage: crimson silk burning down through scarlet and orange to gold, painted feathers, a gold phoenix with spread wings; the lower feathers glowing like embers (2) | dark crimson silk with an ember sheen | feathers of the same plumage | 0.6 |
| Aurora | night-blue silk under three curtains of northern lights, teal and green into violet and pink, brightest at their lower edges; silver stars (2) | navy satin with teal ripples | white fur | 0.32 |
| Abyss | deep-sea silk from black-navy to luminous teal, a glowing jellyfish whose tendrils run down every strip, bioluminescent cyan and violet spots growing towards the tips (1) | black-navy silk with teal ripples | – | 0.3 |
| Dragon | emerald dragon scales darkening to charred obsidian at the wing hem, molten fire glowing in the seams and the wing veins, a golden dragon's eye (1) | dark red dragon leather | ivory horns | 0.5 |
| Geode | slate stone cloth crazed with glowing purple veins, a geode split open on the back (quartz, lilac and amethyst bands round a glowing pink-white core), the hem turning to faceted amethyst (1) | deep violet velvet | amethyst | 0.62 |
| Phantom | ghost silk from dusky blue-grey to glowing spectral cyan, curls of mist, a teal soul flame, violet runes; it fades to nothing over its lower 40% (1) | dusky-blue silk with mist | – | 0.4 |
| Eclipse | black velvet warming to ember red, a total eclipse high on the back (a black disc in a golden-white corona) with gold rays to every point of the hem, gold stars (1) | ember-red silk | black velvet collar with gold rays | 0.6 |
| Nebula | deep-space velvet in nebula clouds of magenta, teal and violet, a spiral galaxy with a white-gold core, stars (2) | deep violet satin with silver stars | deep-space velvet capelet | 0.5 |
| Archmage | royal purple velvet with a damask lattice, a gold filigree border set with cyan gems, a golden arcane circle with the ten elements' sigils round it (1) | crimson silk with gold damask | ermine (white fur, black spots) | 0.66 |

Metal lowers the roughness further (by 0.45 at full metal); the Archmage's cloth is 12% metal all over besides its gold. The Wildwood's leaf cards keep their painted leaf colours. The capes from tier XI glow by their picture's own light (their layouts mark what glows: the Sakura's lower blossoms, the Phoenix's lower feathers, the Aurora's curtains, the Abyss's jellyfish and spots, the Dragon's seams, the Geode's core and veins, the Phantom's flame, mist and runes, the Eclipse's corona and rays, the Nebula's galaxy and clouds, the Archmage's circle and gems), at a glow of 1.7 to 2.5 (`specs.py`).

**The twenty looks**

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
| X Chrono | Gold over bronze, engraved gear sockets joined by circuit lines, a clock dial, glowing blue gems | Five pointed panels; gold pauldrons (two plates each) | gold dust (V2-18), glints (V1-35) | four gold gears turning on the cloth over their sockets, riding its bones; two clock hands turning on the dial (6 s and 60 s a turn); a glowing dial (2.2 across) and a gear turning against each other 1.7 studs behind the back and 2.2 up |
| XI Sakura | White to pink to plum, two cherry branches climbing from the lower corners in blossom, petals drifting down, a gold blossom crest | Seven rounded petals, each notched at its tip; a collar; gold clasps | cherry petals drifting down and turning (a petal sprite), a soft glow (V2-199) | none |
| XII Phoenix | Crimson burning down to gold, rows of feathers, a gold phoenix with spread wings | Nine long tail feathers fanning out; 17 feather cards in two rows over the lower back, the bottom row's tips the hem's points; gold clasps | embers rising off the cloth; feathers falling from the hem (a feather sprite), sparks (V1-54) | none |
| XIII Aurora | Three curtains of northern lights over a night sky, silver stars | A long flowing hem in three soft swells; a white fur mantle | a shimmer from teal to violet to pink (V2-199), snow from the hem (V2-250) | the glow's tint drifts through the aurora's colours (teal, green, violet, pink) |
| XIV Abyss | Black-navy to teal, a great jellyfish high on the back, its tendrils down seven strips lit by growing spots | Seven tentacles with rounded tips parted by deep splits; no hood (it covered the jellyfish) | bubbles rising (V2-202), cyan and violet glints (V2-191) | three glowing jellyfish (a glass bell over a bright core, its rim trailing light) swimming round the wearer, bobbing |
| XV Dragon | Emerald scales into charred obsidian, molten seams and wing veins, a golden eye | A dragon's wing: five bony points with membranes curving up between them; three ivory horns on each shoulder, black-tipped, sweeping back | glowing ash rising, smoke from the hem (V1-91) | the molten glow beats like a heart; four embers circling low, bobbing |
| XVI Geode | Slate stone, purple veins, an open geode, an amethyst hem | Seven crystal points of uneven height, each with two flat facets meeting off-centre; four amethyst crystals on each shoulder | glints (V1-35), violet sparkles (V2-190) | five glowing amethyst shards circling, turning as they go |
| XVII Phantom | Blue-grey to spectral cyan, mist, a soul flame, violet runes | Eight long wisps curling one way like candle smoke; fades out from 60% of the way down (the colour map's transparency); no hood (it covered the flame) | glowing mist off the cloth (V2-21), smoke wisps from the hem (V1-88) | three soul wisps (glowing balls trailing light) weaving round the wearer |
| XVIII Eclipse | Black velvet to ember red, the eclipse with its corona, gold rays to every hem point | Eleven sun rays, long and short in turn; a collar of 13 gold rays standing round the neck; gold clasps | gold dust (V2-18), glints (V1-35), cinders from the hem | the eclipse itself above and behind the head (as the Chrono's halo stands): a glowing corona ring (2.3 across) round a black moon, six sun flares turning round it |
| XIX Nebula | Nebula clouds in magenta, teal and violet, a spiral galaxy, stars | One long sweeping curve, longest in the middle; a capelet over the shoulders, its edge dipping in the middle; gold clasps | nebula clouds (V2-191), stars twinkling | three small planets, each in a glow with a tilted turning ring, on orbits of their own at three heights, two one way and one the other |
| XX Archmage | Royal purple, gold filigree with cyan gems, the golden arcane circle with the ten elements' sigils | Five broad scallops, the middle one pointed; an ermine capelet; gold clasps | gold and violet sparkles (V2-199), gold dust (V2-18) | a magic circle ("astral", 3.1 across) turning upright behind the head; the ten elements as glowing orbs in their colours circling the wearer |

All twenty share the cut: a lining, cloth 0.045 thick, three soft folds deepening to the hem, a hem flaring behind the legs, a fine twill in the normal map, metallic thread (`MetalnessMap`; the Chrono Mantle's cloth is half metal), the glow mask (`EmissiveStrength` 0 to 2.6). Particles thicken 2.5 times while the wearer levitates. Moving parts and particles show only within 110 studs of the camera; the bones bend within 160. The petal and feather sprites are drawn by `tools/vfx/cape_particle_sprites.py` (petal `rbxassetid://112989490532842`, feather `rbxassetid://107103902613661`); the jellyfish, embers, gems, wisps, planets and the eclipse's moon are built of parts by each client (`Capes.luau`), the stars, gears, shards and dial ring from the props model.

| Cape | Triangles | Roblox model |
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
| Sakura | 13,280 | 126453490090540 |
| Phoenix | 14,350 | 77864871920244 |
| Aurora | 12,892 | 76769508111053 |
| Abyss | 14,888 | 77310232239122 |
| Dragon | 14,032 | 115994154135260 |
| Geode | 12,088 | 93734190160262 |
| Phantom | 14,352 | 93568760811024 |
| Eclipse | 15,996 | 114513853162080 |
| Nebula | 15,472 | 95286611886006 |
| Archmage | 16,712 | 82140126410145 |
| Props (moving parts) | Star, Gear, Shard, Dial, HandLong, HandShort | 124896914425957 |

The maps' ids are in `src/ServerStorage/Spellsmith/CapeData.luau` (the Phantom's colour map with its fading transparency as `colorAlpha`, set as the `SurfaceAppearance`'s `ColorMap` with `AlphaMode` Transparency).

**Wearing one** (`CapeService.luau`)

- In the hall: E at a stand within 10 studs (its prompt "View", titled with the tier and name), or a click or tap on its floating cape, opens the cape viewer; its button buys, wears or takes off (the server checks 40 studs, `Config.CapeRange`).
- Saved: the capes a player has (`capes`) and the one worn (`cape`) ([[progression]]). The cape worn is put back on every new character, once the avatar's look has loaded (at most 6 s), and on joining.
- The player's `Cape` attribute names the cape worn; levitation, the stats and every client's drawing read it.

**The fit** (`CapeService.fit`)

| Step | Rule |
|---|---|
| Made for | R15's blocky avatar: an upper torso 2 wide, 1.6 tall and 1 deep, its top 4 studs over the floor |
| Stretched | Across by the torso's width / 1.9 (the cape's shoulders), down by the height of the torso's top over the floor / 4, out by the torso's depth / 1; each clamped to 0.6–1.8 (depth 0.6–1.6). The mesh's size, every bone's place in it (parents first) and the pivot are scaled together, so the bones still bend it right. The owner's slender avatar (torso 1.50 × 1.77 × 0.90, shoulders 4.4 up) gets 0.79 × 1.10 × 0.90. The cape's moving parts are placed by the same stretch (the cape's `Fit` attribute) |
| Seated | The cape's origin, the middle of its top edge over the back, on the torso's top-back edge: the avatar's `NeckAttachment` gives the height and its `BodyBackAttachment` the back, 0.03 behind it (the torso's size where they are missing; an R6 `Torso` works the same) |
| Held | A `Weld` to the upper torso (`CapeWeld`); the cape's mesh is massless and does not collide, touch or block raycasts, so spells, aim and the camera ignore it |
| Back accessories | Accessories on the back (`BodyBackAttachment`, `WaistBackAttachment`: wings, swords, packs) are hidden while a cape is on, their own transparency kept in an attribute and put back when it comes off |

On the cape, the top edge lies on the shoulders (its ends 0.36 forward of the back, by the neck in the middle; a collar starts behind the head), rolls over the back edge of the torso and hangs down, never forward of the back, so it does not cut into the body. The Dragon's horns and the Geode's crystals stand outside the head's width; the capelets of the Nebula and the Archmage lie 0.065 off the cape (0.045 over the shoulders) and ride its weights, so the two bend as one. Checked on six avatars: the owner's, R15 blocky, tall and thin (width 0.7), Rthro-proportioned, short (height 0.9), R6.

**How it moves** (`Capes.luau`, on every client, for every cape; a bone's `Transform` does not replicate)

- Bones: Root (deforms nothing, Roblox's rule), Collar (never turned: the run over the shoulders, the collar, hood rim, mantle, pauldrons, clasps, horns and crystals), and three chains of four bones, `L1`…`L4`, `M1`…`M4`, `R1`…`R4`, hanging down the back at a fifth, the middle and four fifths of its width. Weights blend two chains across and two bones down (at most four), set in code; the Wildwood's leaves, the Phoenix's feathers, the capelets and the hoods ride the cloth's weights where they lie.
- A worn cape swings back with the wearer's forward speed (about 0.66 rad, 38°, at walking speed 16, the speed until 2026-12-14; more at today's 24), lifts as they fall, drops a little as they rise, never forward of the legs, and lags to the side when they strafe; both on damped springs (stiffness 55 and 40), shared down each chain (half at the shoulders, the rest curling lower). A wave runs down it, faster and larger with speed; the outer chains twist against each other. While its wearer levitates it billows (0.3 rad more, a bigger and faster wave), its glow rises to 1.9 times and its trail shows.
- A cape is decorated (its particles, moving parts and trail) on its first frame with the effect library `ReplicatedStorage.SpellsmithCapeFX` on the client; a cape whose mesh or bones have not all arrived is tried again every half second.
- Moving parts are placed every frame: those circling from the cape's origin frame (so they follow the torso), those on the cloth from their bone's moved frame (`Bone.TransformedWorldCFrame`), the Stormcaller's lightning between bones' moved points, the Void's tendrils from the hem bones. The Aurora's glow drifts through its colours, the Dragon's beats (its own beat brightens it afloat instead of the runes' rise). The trail (since 2026-12-13, `trailFor` and `stepTrail`) is layered, all from points low on the wearer's back and all by the trail's strength s (0 to 1): a ribbon of curling wisps (the `ribbon` texture, wrapping every 3 + 4s studs), half as wide as (0.4 + 0.75s) studs × the cape's width scale, lasting 0.25 + 0.75 s, its head 0.7 − 0.5s see-through, drawn mostly in its own colours (light emission 0.35) from the cape's colour to its accent; a thin bright core down its middle, whiter; from s 0.5 two thin streamers whose points circle the back in opposite phase, so they twist round each other; and star dust shed along the path (4 + 26s a second). The Void's ribbon is drawn with its wisp smoke. Its textures are white on nothing, drawn by `tools/vfx/cape_trail_textures.py`: ribbon `rbxassetid://80177950574107`, streak `rbxassetid://100606516655773`, star `rbxassetid://129263943569688`.
- **In the hall** (since 2026-12-14): each cape is anchored by the server 4.4 over its stand (its hem about half a stud over the plate), its outside to the aisle; each client bobs it 0.22, sways it a touch (0.06 rad) and billows it gently, but does not turn it (the owner: "don't spin them just make them levitate"), lays a small magic circle of its colours on the stand (1.7 across), and runs its particles and moving parts. A label 9.6 over each stand (clear of the halos) shows the tier and name in its rarity's colour and "WEARING", "OWNED · E to view", "FREE · E to view", the price in coins (orange when short), "Level 23 · 15,000 coins" (red: the level not reached) or "Rebirth 1 · Lv 32 · 30,000" (pink: rebirths missing); a stand's label shows only while the player stands within 17 studs of it (and the camera within 46), so the rows' labels never stack up in perspective.

**The cape viewer** (`CapeViewer.luau`, since 2026-12-14; WindowKit's panel, [[shop]])

| Side | What it shows |
|---|---|
| Left | The cape itself, large, turning slowly back and forth (drag to turn it; it does not spin), in a glow of its rarity's colour over a soft floor glow in the cape's colour; "7 / 20"; arrows (and the arrow keys or the gamepad's D-pad) step through all twenty |
| Right | Rarity and tier ("LEGENDARY · TIER XIV"), the name; "Double-tap Jump to levitate · trail strength 100%"; bars against the strongest cape for spell damage (+41%), health (+90), levitation ("9s afloat, every 4.4s") and speed afloat (×1.60); its resistances as chips in the elements' colours, or "Resists every element (at least 30%)"; what it changes over the cape worn ("Over your Sakura Mantle: +12% spell damage, +30 health"), or "You are wearing this cape."; what it needs ("Needs Level 32 · 1 rebirth", each green when reached and red when not) or "OWNED"; the price with a coin |
| Button | "BUY" / "TAKE (FREE)", "WEAR", "TAKE OFF", "REACH LEVEL 32" (dim), "NEEDS 1 REBIRTH" (opens the Rebirth window) or "NEED 4,000 MORE" (opens the Coin Shop) |

The cape in the viewer is a clone of the cape's mesh with its bones taken out, in a ViewportFrame (a skinned mesh with bones did not render there), with its moving parts left out.

**From code to game**

| Step | Where | What |
|---|---|---|
| 1. Layout | `assets/models/capes/paint.py --layout` (system Python, Pillow) | Each design drawn in studs on a canvas (stars stay round however the cape widens): `layout.png` |
| 1b. Generate | `assets/models/capes/gen_art.py main`, `pick`, `swatch` (fal.ai, `FAL_KEY`) | Nano Banana 3 repaints each layout (two takes, `gen_main_1.png`, `gen_main_2.png`); the take chosen (`build/picks.json`) is the reference for the lining and extra-piece sheet (`gen_swatch.png`) |
| 1c. Paint | `assets/models/capes/paint.py` | The maps from the chosen take and sheet (the painted design alone with `--procedural`), warped into the texture's outside band; the lining, trim, extra piece's and leaf bands below it. Writes the colour, glow, metalness, roughness and normal maps, 1024 × 1024, and for a fading cape (`fade` in `specs.py`: the Phantom) `color_alpha.png` |
| 2. Build | `assets/models/capes/build.py` (headless Blender) | The sheet as a grid over the shoulders and down the back to the hem, given thickness by a Solidify (its inner shell takes the lining, its rim the trim); the collar, hood, mantle, pauldrons, capelet, ray collar, feathers, horns or crystals, the leaf cards and the clasps; the armature and weights from `specs.py`; renders on a box avatar (back, front, side, a running swing); a GLB with the skin. Blender (−X, Z, Y) is the cape's (X, Y, Z), as Roblox's import turns it |
| 2b. Props | `assets/models/capes/props.py` (headless Blender) | The moving parts' meshes: a star, a gear, a crystal shard, a dial ring with hour marks, two clock hands, each 1 stud across, made round the point it turns about |
| 2c. Sprites | `tools/vfx/cape_particle_sprites.py` (run from `assets/vfx`, Pillow) | The petal and feather particle sprites, `assets/vfx/out/cape_sprites/` |
| 3. Upload | `assets/models/capes/upload.py` | Each GLB as a Model through Open Cloud, the maps (and `color_alpha.png`) through the MCP's `upload_image`; ids in `build/ids.json` |
| 4. Data | `assets/models/capes/write_data.py` → `CapeData.luau` | The ids and each cape's glow, size and see-through share, and the props model; a cape not uploaded yet is left out |
| 5. Assemble | `studio/build_capes.luau` (Studio Edit) → `ServerStorage.Spellsmith.Capes` | Each cape a Model of one MeshPart `Cape` with its 14 bones and a `SurfaceAppearance`, its pivot at the cape's origin. Kept in the place: `SurfaceAppearance` maps can only be set in Studio |
| 6. Effects | `studio/build_cape_fx.luau` (Studio Edit) → `ReplicatedStorage.SpellsmithCapeFX` | The props (`Props`, with each mesh's `Center`), each cape's tuned emitters (`<id>.Cloth`, put in the cape's mesh; `<id>.Hem`, put on the hem's bones) cloned from the pack copies in `VFXSource` or made with the sprites, and the Void's tendril beam (`Void.Wisp`). Kept in the place ([[vfx-library]]) |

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

then `tools/push_src.py`, `studio/build_capes.luau` and `studio/build_cape_fx.luau` in Edit mode. The `build/` folder is not in the repo; `preview.jpg` is. The texture's layout (`specs.py`): the outside 0–0.66 of its height, the lining 0.67–0.75, the trim 0.76–0.78, the extra piece 0.79–0.945, the Wildwood's leaves 0.955–1.

**Checked in Studio playtests on 2026-12-13** (Windows PC, a throwaway save key): the first round (three capes: the reveal, wearing and taking off, the save, the fit on six avatars, a recorded levitation); then the ladder of ten on the old podium with their particles and moving parts; a cape refused below its level; the Chrono Mantle and the Void Shroud bought, worn and recorded afloat; seven NPC avatars wearing seven capes.

**Checked on 2026-12-14** (a throwaway save key, deleted after): `studio/build_capes.luau` "ok: capes" (twenty, 14 bones each) and `build_cape_fx.luau` "ok: cape fx"; all twenty floating in the hall with their labels; the viewer for the Ember, Sakura, Phoenix, Dragonscale, Phantom (its fade seen) and Archmage; at level 30 the Sakura Mantle bought (coins −15,000, health +60, damage ×1.29, the server's announcement), the Abyssal Leviathan refused before a rebirth and offered after; with 5 rebirths and level 50 the Archmage Regalia bought and worn: its halo and the ten orbs seen on the player, the Nebula's planets seen; a click on a floating cape opened the viewer; a double jump lifted the player. No errors from the change in the server's log. Not checked: other players seeing the new capes, each new cape worn and looked at up close (the Eclipse's corona, the Abyss's jellyfish, the Geode's shards, the Phantom's wisps, the Dragon's embers and beat), touch and gamepads in the viewer, the frame rate with many capes on screen.

## Decisions

- **2026-12-13 — Three capes, each an element's.** Fire (the Ember Cloak), Arcane (the Astral Mantle) and Frost (the Frostweave Cape), each with its own silhouette (a hood, a collar, a fur mantle; flames, a V, icicles) and its element's magic circle. *Why:* the owner asked for three nice designs; tying them to elements reuses the circles and colours players already know. *Instead of:* three colourways of one cape.
- **2026-12-13 — Skinned capes, bent on the client.** One mesh, three chains of four bones, weights from code; each client turns the bones from the wearer's motion. *Why:* a cape that swings and ripples reads as cloth and as worn; a skinned mesh bends without seams, and bones cost nothing to replicate. *Instead of:* rigid panels on hinges, or a flat cape welded still.
- **2026-12-13 — A cape is stretched to the avatar on each axis.** *Why:* "make sure cape is put on a player perfectly": scaled by the torso's width alone, the cape on the owner's slender avatar came out 0.75 times and ended at the hips. Stretching by width, height and depth on their own, with the bones moved to match, fits it to the ankles; checked on five body shapes. *Instead of:* `Model:ScaleTo` by the torso's width.
- **2026-12-13 — Back accessories hide while a cape is on.** *Why:* wings, swords and packs on the back would stick through the cape. *Instead of:* leaving them to clip.
- **2026-12-13 — Free for now, saved.** E puts a cape on; the capes had and the one worn are saved, so a price can be added later without losing what players have. *Why:* the owner: "for now for free". *Instead of:* a session-only cape. Superseded on 2026-12-13 by "Capes are bought with coins, tier I free" below.
- **2026-12-13 — The podium east of the spawn.** *Why:* the owner asked for it close to the spawn; the loam between the willow and the maple was free, and from there it faces the spawn. *Instead of:* north of the spawn on the walk to the bridge, where it would stand in the path. Superseded on 2026-12-14 by "The Cape Hall: two rows of ten" below.
- **2026-12-13 — Ten capes as a ladder of upgrades, seven new.** Tier I the plain Wanderer's Cloak, II–III the first Ember and Frost, IV Wildwood, V the first Astral, then Stormcaller, Tidecaller, Holo, Void and Chrono; five of the new ones after the owner's concept image (Holo, Wildwood, Stormcaller, Void, Chrono), two of Claude's (Wanderer, Tidecaller). *Why:* the owner: "I need all 10 then to be like upgrades … from simples to most amazing"; asked, they chose ten in all over eleven. The plain first tier makes the climb visible and gives every player levitation for free. *Instead of:* eleven capes; or the three first capes at the top. Extended on 2026-12-14 by "Twenty capes" below.
- **2026-12-13 — Capes are bought with coins, tier I free.** Prices from 400 to 12,500 and levels from 2 to 20, beside the wands' (100–1,300) and staffs' (2,000–9,000); capes already taken stay owned. *Why:* the owner chose it; the stats make them worth buying, and the Coin Shop turns Robux into coins. *Instead of:* keeping them free, or showing prices while they stay free.
- **2026-12-13 — Stats that differ: float, speed, cooldown, trail, resistances.** Each tier floats longer or faster than the last and resists more; some lean one way (the Stormcaller is fast, the Tidecaller floats long); the two highest resist every element (20% and 35%) on top of their own. Resistances count against enemies too, whose attacks have elements now ([[enemy-behavior]]). *Why:* the owner asked for faster or longer floating, more visible trails and elemental resistances, the last two resisting nearly everything, "something that would make players want these to buy". *Instead of:* looks only, or one stat rising with the tier.
- **2026-12-13 — Moving parts from tier V, built by each client.** Orbiting props, parts riding the cloth's bones, lightning segments and smoke beams, all client-side round every cape, with particles from the owner's VFX packs tuned in Studio. *Why:* the owner expected moving parts in and around the capes from number 5 and pointed at their VFX place. Client-side parts cost no replication and can follow the bones' moved frames, which only clients have. *Instead of:* parts welded on the server, which cannot ride a bending cloth.
- **2026-12-13 — Two rows on the podium, one card at a time.** Tiers I–V in front, VI–X raised behind; only the nearest stand's card shows. *Why:* ten stands in one row would be 46 studs long, past the willow and the maple; ten cards at once covered the back row's capes in a playtest. *Instead of:* one long row, or a card over every stand. Superseded on 2026-12-14 by "The Cape Hall: two rows of ten" and "A label over every stand, shown near it" below.
- **2026-12-13 — The capes' cloth is generated from their painted layouts.** Nano Banana 3 repaints each cape's own layout, two takes, Claude picks one; a second sheet gives the lining and extra piece; the maps are drawn from the pictures, with a roughness per cloth. *Why:* the owner: "use more interesting materials and textures. You can also generate images for capes using fal.ai via nano banana 3. We need more fancy capes" ([[feedback-2026-12-13-cape-looks]]). Repainting the layout keeps every emblem where the mesh, the trims and the moving parts (the Chrono's gears) expect it, which a picture from words alone would not. *Instead of:* the flat colours of the painted designs; or pictures made without a layout.
- **2026-12-13 — Decorate a cape when the effect library is there.** *Why:* the owner's Chrono Mantle showed no moving parts until put on again: their cape arrived before the library. *Instead of:* decorating once, on arrival.
- **2026-12-13 — The Chrono Mantle's halo above and behind the head.** 1.7 studs behind the back, 2.2 up. *Why:* at 0.55 behind it stood through the owner's wide hat ("maybe we could make it further away from avatar"); moved only back (1.9) it cleared the brim but covered the head from the camera behind the player. *Instead of:* behind the head, close.
- **2026-12-13 — A layered trail: wisps, a core, twisting streamers, star dust.** The trail keeps its ladder (nothing at strength 0, wider, longer and stronger by tier, the cape's colours, the Void's smoke), drawn as a soft ribbon of curling wisps with a bright core, two streamers twisting round each other on the stronger capes, and dust shed along the path; mostly its own colours, since a fully additive trail washed out over bright ground in a playtest. *Why:* the owner: "improve our trail affect, I want that trails would be not just simple line... do smth nicer a bit" ([[feedback-2026-12-13-arena-trail-select-music]]). *Instead of:* one flat band (light emission 0.7) between two points.
- **2026-12-14 — Twenty capes, every one adding damage and health.** Ten new tiers (XI Sakura to XX Archmage), from 15,000 to 120,000 coins at levels 23 to 50; damage from +2% (I) to +75% (XX) and health from +5 to +180, rising every tier; rarities from Common to Mythic. *Why:* the owner asked for ten more, "weakest and simplest cape 1 to the strongest and most fancy and magical looking cape 20", each giving damage by its level, so players "would really want to upgrade" ([[feedback-2026-12-14-capes-progression-monetization]]). *Instead of:* looks-only capes, or damage only on the top tiers.
- **2026-12-14 — The new capes glow in their cloth, not in stripes.** Each layout marks what glows (a lit lower edge, an emblem, spots, seams, veins), Nano Banana 3 paints it as light in the material, and the glow map follows the picture's brightness there; new silhouettes (petals, feathers, tentacles, a dragon's wing, crystal points, wisps, sun rays) and new extra pieces (a ray collar, capelets, ermine, feathers, horns, crystals) keep each one its own. *Why:* the owner: "nice glowing parts but not just neon stripes … it should look like cape itself has gradient, has one part glowing", materials "perfectly matched", "no overlapping elements". *Instead of:* Neon parts or emissive bands over the cloth.
- **2026-12-14 — No hood where it would cover the emblem.** The Abyssal Leviathan and the Phantom Veil have none. *Why:* in the first build the hood covered the jellyfish and the soul flame high on the back, the capes' best part. *Instead of:* lowering the emblems.
- **2026-12-14 — The Phoenix's feathers in two layered rows, their roots matched to the cloth.** *Why:* the first feather cards read as blobs, and roots in their own crimson made patches against the cloth's orange. *Instead of:* one row of wide cards.
- **2026-12-14 — The top seven capes need rebirths.** Tiers XIV and XV one rebirth, XVI and XVII two, XVIII three, XIX four, XX five. *Why:* gives rebirths a goal everyone sees in the hall ([[rebirths]]). *Instead of:* levels alone.
- **2026-12-14 — The Cape Hall: two rows of ten.** The capes moved from the podium by the spawn into a new east wing of the lobby: tiers I to X along the north row, XI to XX along the south row, facing each other across a carpeted aisle that ends at the Rebirth Altar ([[lobby]]). *Why:* the owner: "a nice and fancy line up two lines 10 capes on each and properly spaced etc so players could come to any to view it". Twenty did not fit the podium's loam. *Instead of:* a bigger podium, or a separate place.
- **2026-12-14 — The capes levitate, they do not spin; the viewer opens full screen.** *Why:* the owner: "don't spin them just make them levitate and once pressed show full screen with stats and buy button". *Instead of:* turning capes and a card over the stand.
- **2026-12-14 — A label over every stand, shown near it.** Each stand has its own label, shown only within 17 studs of the player. *Why:* with twenty stands every label at once overlapped in perspective in a playtest; one near the player reads, and the viewer holds the rest. *Instead of:* the old podium's one card for the nearest stand.
- **2026-12-14 — Floating is half again as fast, with the walk.** A cape's speed afloat multiplies the walking speed, which went from 16 to 24 that day ([[combat-and-controls]]); the capes' multipliers did not change. *Why:* the owner asked players to run 50% faster ([[feedback-2026-12-14-compact-hud-and-run-speed]]); floating slower than walking would make a cape a step down. *Instead of:* dividing every cape's `speed` by 1.5 to keep the old float speeds.

## Open questions

- Are the ladder's numbers right: the prices against what missions pay, the resistances in the arena (the top capes resist every element by 25–45%), the damage of the top capes in PvP, the speed afloat in PvP ([[open-questions]])?

## Related

[[player-stats]] · [[rebirths]] · [[shop]] · [[combat-and-controls]] · [[lobby]] · [[item-reveal]] · [[progression]] · [[enemy-behavior]] · [[battle-arena]] · [[asset-kit]] · [[vfx-library]] · [[magic-circles]] · [[feedback-2026-12-13-wizard-capes-and-levitation]] · [[feedback-2026-12-13-ten-capes]] · [[feedback-2026-12-13-cape-looks]] · [[feedback-2026-12-14-capes-progression-monetization]] · [[mission-2-enemies]]
