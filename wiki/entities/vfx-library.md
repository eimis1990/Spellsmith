---
type: entity
tags: [effects, spells, workflow]
aliases: [VFX library, SpellsmithVFX, VFXSource, VFX packs, Particle packs, Item effects, Spell effects library]
updated: 2026-12-09
reviewed: true
---
# VFX library

The particle effects on the wands and staffs, on every stage of a spell and on enemies under a status effect come from two Roblox places of VFX the owner gave us, "VFX Effects 1" and "VFX Effects 2". Claude reviewed every effect in both and copied the 45 it chose into our place, where `studio/build_vfx.luau` tunes them into a library the game plays from: `ReplicatedStorage.SpellsmithVFX`. Like the [[studded-map-pack]], the copied effects live only in the place, never in this public repo; the repo holds the choices (which emitters, at what size, colour, rate and count).

## Current design

**Where things are**

| What | Where | Made by |
|---|---|---|
| The two source places | "VFX Effects 1" (place 82408213269659: a folder "Particle effects", 100 effects, 235 emitters) and "VFX Effects 2" (place 76432408234165: "THE ULTRA VFX AND PARTICLES PACK", 313 effects, 736 emitters, with meshes and texture boards) | The owner |
| The chosen effects, unchanged | `ServerStorage.Spellsmith.VFXSource`: one Model per effect, named after its place and place in that place's list, then its own name ("V1-37 J - ELECTRIC ORB"); its `Source` attribute is that code | Copied through the Studio MCP on 2026-12-08; scripts are not copied |
| The library the game uses | `ReplicatedStorage.SpellsmithVFX`: `Items`, `Spells`, `Status` (below) | `studio/build_vfx.luau`, run in Edit mode |
| Who plays it | `Main.server.luau` (items in hand and on the shop's rack), `SpellEffectsController.luau` (spells), `EnemyService.luau` (status effects) | `src/` |

A place without the library (a fresh rebuild) shows no item effects and falls back to the plain spell effects and status sparkles of before.

**What it does not have yet** (as of 2026-12-09): sets for the seven elements added on 2026-12-08 (Earth, Wind, Water, Nature, Light, Shadow, Arcane), the `Beam` and `Wave` stages the new behaviors can use, a `Strike` stage for Fire and Frost, and status sets for Crack, Soak, Poison and Daze. Where a stage is missing the game draws the plain shapes and particles in the element's colours ([[effects-and-audio]]). Checkpoint 2 of the Spells Market adds them ([[feedback-2026-12-08-spells-market]]).

**How a library stage works.** A stage is a Folder. Emitters directly in it fill the volume of the part they are put in; its `Volume` attribute is that part's size. Attachments in it emit from a point. An emitter with an `EmitCount` attribute is played once with `Emit` (after `EmitDelay` seconds, if set); one without runs while its part exists. Burst and Ground are drawn for a radius of 10 and Vortex for 12; the client scales sizes, speeds and attachment offsets by the spell's real radius (an Echo burst by 0.85 more).

**Wands and staffs** (`Items.<id>`: attachments placed on the item's Grip, at its floating focus, set stone or star). Every tier adds a layer, in the items' own violet and gold:

| Item | What it shows | From |
|---|---|---|
| Wand I · Set Spark | Nothing | |
| Wand II · Bound Amethyst | A soft violet bloom on the amethyst; a lilac star glint about once a second | V2-79 Core, V1-29 B - TREASURE |
| Wand III · Suspended Focus | A stronger bloom; lilac glitter drifting up off the floating focus; a white glint | V2-79, V2-192 Mage Throwing Pink effect, V1-29 |
| Wand IV · Twin Satellites | Bloom and glitter; lilac arcs sweeping round the focus. Its two comet trails from `build_wands.luau` stay | V2-79, V2-192, V2-92 C - Arcs v2 [A] |
| Wand V · Crowned Star | Bloom, glitter, gold-and-lilac arcs and violet flame licking up from the focus; gold rays and lilac twinkles on the star. Its wisps and star twinkle stay | V2-79, V2-192, V2-92, V2-193 Fire, V1-31 K - HOLINESS, V2-199 BeautifulSparkles |
| Staff I · Walnut Crook | A faint bloom and a few motes on the crook's diamond: the smallest effect of all | V2-79, V2-192 |
| Staff II · Silver Horns | A lilac bloom, silver glitter and slow twinkles | V2-79, V2-192, V2-199 |
| Staff III · Sunwheel | Golden sun rays and a halo turning behind the wheel, a gold glint, golden motes | V2-136 Core, V1-29, V2-192 |
| Staff IV · Jeweled Crescent | A rose-violet bloom, rose arcs round the focus, lilac dust falling | V2-82 Core, V2-97 C - Arcs v2 [C], V2-192 |
| Staff V · Astral Compass | A violet core inside wide gold-and-white astral rings, violet flame, a gold halo ring, twinkles | V2-82, V2-97, V2-193, V1-31, V2-199 |

**Spells** (`Spells.<element>.<stage>`; when each stage plays is on [[effects-and-audio]]):

| Stage | Fire | Frost | Lightning |
|---|---|---|---|
| Cast: a flash at the wand's tip | Spark flash, orange ring, sparks (V1-64 Hit) | Blue star beams and traces (V1-75 HitEffect) | Violet shock flash (V1-73 HitEff) |
| Bolt: the projectile's body | Rolling fire leaving a burning trail, with embers (V2-227 Fire, V1-54 Burn) | An icy wisp trailing twinkles (V2-208 Mage Light, V2-199) | A crackling violet orb with zaps (V1-37 J - ELECTRIC ORB, V2-114 H - Zaps [C]) |
| Impact | Sparks and a bright and a dark shock wave (V1-65 Explosion) | A blue star shatter in cold mist (V1-34 Perfect Block, V2-71 Core) | A violet shock with a crackle ring (V1-73, V1-1 I - ELECTRIC BURST) |
| Burst | A cartoon fireball core, fireballs, flash, smoke and debris, a fire ring on the ground (V1-62 and V1-63 EXPLOSION, V2-94 MeteorExp) | A blue star burst, spark spray, a wave, frost spikes and mist (V1-34, V2-170 D - Multi-Hit 01, V2-71), with the ice shards of before | A violet electric dome with bolts and sparks (V1-44 I - SHOCK BUBBLE, V1-1, V2-170) |
| Strike: a bolt from the sky | | | A violet bolt and a splash of sparks (V1-6 05 - LIGHTNING STRIKE [A]); three per burst and per storm tick |
| Ground: a rune under a burst or a storm | Orange | Ice blue | Violet (all V1-45 Magic Ting6) |
| Vortex: the storm | A burning floor, flames and embers over the disc round a pillar of fire, a rune ring (V1-55 FLOOR FLAMES, V1-53 RAGING PILLAR, V1-45) | A cyan spiral, gusts, snow thrown up and falling back (V2-5 Effect, V1-21 Magic Ting5, V2-250 Snowflakes) | A violet void, a swirl of arcs, crackle over the disc (V1-100 BLACK HOLE [B], V1-48 Slashes, V2-2 zap) |

**Status effects** (`Status.<name>`: emitters put in an enemy's root part, so they fill its box; sizes and rates grow with the enemy, up to 2.6 times for the Guardian):

| Status | What it shows | From |
|---|---|---|
| Burn | Flames and sparks over the body | V1-54 Burn |
| Chill (slow) | Cold mist, frost sparkle, glints | V2-71 Core, V2-35 icey boi, V2-199 |
| Shock (stun) | Violet crackle and white stars | V2-52 stun, V2-49 Particle Block holder |

**Tuning for daylight.** The packs were made for dark showcases: their big sprites have Brightness 6 to 10, and in the lobby's daylight they washed the whole screen out. `build_vfx.luau` lowers those to 1.5 to 4, the lightning sprites are recoloured violet, and the burst's light flash drops from 4 to 1.5 when the library draws the burst.

**Changing an effect.** Edit `studio/build_vfx.luau` and run it in Edit mode (through the Studio MCP's `execute_luau`, or the bridge); it rebuilds the whole library from `VFXSource` and replaces the old one. Players see the change in a new server. To use another effect from the packs, open its place in a second Studio window, copy the effect, paste it into `ServerStorage.Spellsmith.VFXSource` inside a Model, give the Model a `Source` attribute, and name that in the script. Copy no scripts: several pack effects carry them (`TouchDamageScript` and the like), and none is needed.

**What was reviewed and left out.** Every effect group of both places was staged alone over a dark plate and photographed (29 contact sheets, 336 effects: 69 from place 1 and 267 from place 2), except the obviously unrelated ones: blood, water, rain, smoke and fog, sword slashes, poison and venom, hearts and the like. Left out after the review: the 56 flipbooks of `VFX_IStole` (most of their textures do not load in another place, and the name says they were ripped), the character auras (they need a body), glitch and rainbow effects, decorations (torches, a lava floor, a dance floor, a UFO), and the meshes and texture boards of place 2, which are not particle effects.

**Checked in a Studio playtest on 2026-12-08** (one player, desktop, the lobby by day): all ten items on the shop's rack and wall; Staff V in the hand; Fire, Frost and Lightning bolts with their cast flash and impact; the three bursts and an Echo, recorded at real speed and looked at frame by frame; the three storms; a Lightning chain; the three status effects on stand-ins the size of a slime; no script errors; no effect parts left behind. The spells were played by sending the server's `Fx` events straight to the client, so the owner's save (Wand I, level 2) is unchanged; items other than Wand I were put in the hand by a test copy of `hold()`. Not checked: a real cast of each spell, enemies really burning, chilled or stunned, the forest mission's lighting, other players, phones.

## Decisions

- **2026-12-08 — The effects come from the owner's two VFX places, chosen by Claude.** All the effects were reviewed; 45 were copied. *Why:* the owner asked for effects from those places, "nice and fancy", and left the choice to Claude ([[feedback-2026-12-08-vfx-for-items-and-spells]]). *Instead of:* emitters made from scratch, as Wands IV and V first had.
- **2026-12-08 — Pack copies live only in the place; the repo holds the choices.** `VFXSource` keeps the effects as copied; `studio/build_vfx.luau` builds the library from them. *Why:* where the packs came from and under what licence is not recorded, and the repo is public; a script keeps every change reproducible, as `build_map.luau` does with the map pack. *Instead of:* committing the effects as model files, or tuning them by hand in Studio.
- **2026-12-08 — One library in `ReplicatedStorage.SpellsmithVFX`.** *Why:* the clients play the spell effects, so they must see it; it sits beside `ReplicatedStorage.Spellsmith`, which Rojo mirrors from `src/` and would empty of anything else. *Instead of:* a folder inside `ReplicatedStorage.Spellsmith` with `$ignoreUnknownInstances`.
- **2026-12-08 — Item effects are put on at run time.** The server clones `Items.<id>` onto the Grip of the item in hand and of each item on the shop's rack and wall. *Why:* `build_wands.luau` and `build_staffs.luau` rebuild the templates from the GLBs and would erase anything added to them, and the shop then shows exactly what the hand shows. *Instead of:* emitters inside the templates in `ServerStorage.Spellsmith.Wands` and `Staffs`.
- **2026-12-08 — Each tier adds a layer, in violet and gold, and the upper staffs follow their art.** Wand I has none and Staff I the smallest; Staff III has sun rays, IV a crescent's rose glow and V astral rings. *Why:* the owner asked for "each better one" to be nicer, and the items are violet and gold with a sun, a crescent and a compass on their crowns ([[wizard-staffs]]). *Instead of:* auras in an element's colour, which no item is tied to.
- **2026-12-08 — An element supplies every stage of its spells.** Behaviors still decide where and when; Echo replays the burst smaller and Chain plays the impact at each jump. *Why:* the effects keep mirroring the runes ([[effects-and-audio]]): 3 elements × 7 stages, not 27 hand-made spells. *Instead of:* one effect per named spell.
- **2026-12-08 — Lightning in violet.** The packs' lightning is blue. *Why:* Lightning's colour in the game is violet ([[elements]]).
- **2026-12-08 — The plain effects stay as the fallback.** *Why:* the world must still rebuild from the repo alone; a place without the library falls back to the shapes and sparkles of before. *Instead of:* requiring the library.
- **2026-12-08 — The ripped flipbooks are not used.** *Why:* most of their textures fail to load outside their place, and a folder named `VFX_IStole` is not something to ship.
- **2026-12-09 — The Beam and Wave stages, and a ground rune held for a delay, are defined in checkpoint 2.** Until then the beam and wave handlers use such a stage if an element has one and plain parts otherwise; Meteor's falling body and Rain's drops use the element's Strike stage where it has one (Lightning). *Why:* no element has those stages yet, and their format is part of choosing the effects. Claude's ruling during the build (ruling R22). *Instead of:* fixing a format before the effects are chosen.

## Open questions

- Where the two packs came from, under what licence, and whether a credit is owed ([[open-questions]]).
- The owner has not seen the effects yet. Everything was tuned by eye in the lobby by day; the forest mission's light, phones and low graphics settings are unchecked.
- The fire storm's burning floor reads as a flat orange disc from above; Chain's arcs are still the plain neon bolts of before; the ground rune leaves a faint dark disc.

## Related

[[effects-and-audio]] · [[equipment]] · [[wand-upgrades]] · [[wizard-staffs]] · [[status-effects]] · [[elements]] · [[studded-map-pack]] · [[architecture]] · [[feedback-2026-12-08-vfx-for-items-and-spells]]
