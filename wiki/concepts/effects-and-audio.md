---
type: concept
tags: [effects, spells]
aliases: [Effects, VFX, Audio, Sounds, Visual identity]
updated: 2026-12-15
reviewed: true
---
# Effects and audio

Effects are composed the same way spells are, so a player can read a spell's runes from how it looks: the behavior draws the shape, the element supplies color, particles and a flair, and the modifier adds its own layer. Since 2026-12-12 the spell's tier adds its weight on top: physical sound layers, the camera's shake, the screen's reaction and, for tier 5 ultimates, broken ground and a cinematic ([[spell-tiers]]). Since 2026-12-08 the element's particles for every stage of a spell, the effects on the wands and staffs and the status effects on enemies come from the [[vfx-library]], built from the owner's VFX packs; the plain shapes it replaced remain as the fallback for a place without it.

## Current design

Since 2026-12-14 the ten mythic spells also play a show of their own on top of all this: sigils in the sky, pillars of light, hoops of wind, walls of water, eruptions of spires, from `Spectacle.luau` and the recipes in `Spectacles.luau` ([[mythic-effects]]). `SpellEffectsController` starts a show at the moment each spell event marks and stops a held one (a storm's, a beam's, a bolt's) when its spell ends. A beam's effect now turns with the server's `beamDir` events as the beam swings, widens to a cone with the spell's `flare`, and turns its caster's body with it ([[behaviors]]).

For the twenty [[ready-spells]], a confirmed cast plays one positional signature cue. Behavior stages select a spell-specific override where available. Since 2026-12-12 which spells throw local surface fragments is set by tier, not by spell: `GroundImpact.luau` (up to 80 noncolliding chips per client within 175 studs, each in the colour and material of the surface it came from, gone within 0.9 s) throws 6 at a tier 3 landing and 9 at a tier 4, and a tier 5 landing breaks the ground with `GroundBreak.luau` ([[spell-tiers]]).

Code: `SpellEffectsController.luau` (client only), one handler per `Fx` event. The server sends one `Fx` event per thing that happens ([[architecture]]). The library's stages per element (Cast, Bolt, Impact, Burst, Ground, Vortex, Strike, Beam, Wave), its Modifiers and Status sets, the stage format the client plays them by, and which pack effect each is made of, are on [[vfx-library]]. All ten elements have stages since 2026-12-09, Earth and Nature last ([[feedback-2026-12-08-spells-market]]). Every handler keeps its plain look where a stage is missing.

**Behavior shapes**

| Behavior | Shape |
|---|---|
| Projectile | The element's body round a small hot core (rolling fire, an icy wisp trailing twinkles, a crackling violet orb), with a trail and a light; the element's impact on a hit. Without the library: a glowing ball with element particles and a pop |
| Burst | The element's explosion (a fireball blast, a blue star burst over the ice shards, a violet electric dome), its rune flashing on the ground, a light flash, and Fire's, Frost's or Lightning's flair; the other seven elements add no flair over the library's burst. Without the library: an expanding sphere, a ground shockwave and the element's flair |
| Vortex | The element's storm over the ground disc (a burning floor round a pillar of fire, a cyan blizzard spiral with snow, a violet void with crackle), its rune when it opens, four flat spiral arms and three upright wisps on a spinning hub, and Fire's, Frost's or Lightning's flair on every tick. Over the library's storm the disc and the ribbons are faint (0.95, 0.85 and 0.9 transparent at their brightest) and the other seven elements add no flair; without the library the disc is 0.8, the arms 0.35 and the wisps 0.5, with every element's flair |
| Barrage | Five of the Projectile's balls, one per bolt |
| Nova | Two rings growing over the ground from the caster to the ring's size, and the element's Burst at 0.8 of its size (without the library, puffs round the ring) |
| Wave | A wall slides forward over the wave's length and fades at the end. The element's Wave stage rides it (a wall of flame, of ice spikes in mist and snow, of crackling violet arcs), drawn for a wall 12 wide and scaled to the wave's width; its `Wall` attribute is the wall part's own transparency. Without the stage: a translucent wall in the element's colour, as wide as the wave and 4.5 high, with the element's particles |
| Orb | A pale ball 2.4 across with the element's Bolt stage scaled up and a light, flying like a projectile; every pulse a shell grows to the orb's radius and fades |
| Beam | A ball at the wand's tip grows through the charge; then a Roblox `Beam` as wide as the beam runs from the wand's tip to where the server's ray ends, every frame: the first wall, or the beam's length. The element's Beam set gives the beam's look (`Body`), a glow on the charge ball (`Muzzle`), particles along the visible beam (`Line`, rates following its length) and a flare at its end (`End`): a stream of rolling fire with embers, an ice ray in frost mist, a crackling violet arc, a thick golden band, a black void beam with purple edges, a thin pink laser, a gale stream of white streaks, a jet of water in spray, a stream of sand and grit, a vine of curling tendrils streaming leaves. Inside a `Muzzle` the ball stays a small hot core (0.35 of the beam's width across, half transparent); without the set it grows to 1.1 times the width, and the beam is drawn in the element's two colours |
| Meteor | A circle of the meteor's radius with an inner disc filling it over the delay and the element's ground rune; a rock falls from 70 studs up onto it: the element's Bolt, sized to the rock (k = rock size ÷ 2.4), round a hot core, else plain particles. Where it lands, the element's Strike (k = radius ÷ 4) and the server's Burst |
| Rain | A circle held over the area with the ground rune until the rain ends; at each drop the element's Strike (k = drop radius ÷ 4: a fireball, an ice shard, a violet bolt from the sky; else a falling streak), its Impact at k = drop radius ÷ 5, a ripple of the drop's radius and a small impact sound |

**Element identity**

| Element | Colors | Particles | Flair on area effects | Vortex spin |
|---|---|---|---|---|
| Fire | Orange to red | Rising flames | Ring of flame bursts | 5.5 rad/s |
| Frost | Blue to white | Falling sparkles | Ice shards rising from the ground, shatter sound | 3.5 rad/s |
| Lightning | Purple to pale | Fast sparks | Three violet bolts from the sky a beat apart, each with a splash of sparks (the library's Strike), zap sound | 9 rad/s |
| Earth | Amber to brown | Falling dust (smoke) | A puff of its particles, only where no library stage draws the burst or storm | 4 rad/s |
| Wind | White to mint | Fast sparkles | The same | 8 rad/s |
| Water | Blue to teal | Falling sparkles | The same | 4 rad/s |
| Nature | Green to lime | Rising sparkles | The same | 4.5 rad/s |
| Light | Gold to white | Rising sparkles | The same | 6 rad/s |
| Shadow | Dark violet to black | Rising smoke | The same | 3.5 rad/s |
| Arcane | Pink to magenta | Sparkles | The same | 7 rad/s |

**Modifier layers**

- Chain: jagged arcs in the element's color from the first target through each jump, and the element's impact, at 0.6 size, where each jump lands.
- Echo: the burst drawn again, 0.85 the size and higher pitched.
- Shards: the library's spray of shards in the element's colours where the hit landed (drawn for 4 studs, scaled to the modifier's 10-stud reach), and an arc and the element's impact (at half size) at each enemy a shard strikes. Without the library: a ripple instead of the spray, and one at each enemy struck.
- Siphon: three mana-blue wisps (the library's Siphon, whatever the element) fly from the hit to the caster and fade there. Without the library: three small balls in the element's colour.
- Gravity: the library's inward swirl in the element's colours, motes rushing in from a ring onto the point under a swirl closing on it (drawn for a radius of 6, scaled to the modifier's 10). Without the library: two rings closing in on the point, and a puff there.
- Lingering: a disc of the pool's radius in the element's colour and the ground rune, with the element's Vortex floor (the stage's children marked `Floor`, at radius ÷ 12: Fire's burning floor, Frost's snow and cold swirl, Lightning's crackle and arcs, and the seven new elements' floors on [[vfx-library]]) until the pool ends. Over the library's floor the disc is faint (0.93 transparent), its edge marking where the pool hurts. Without a Vortex stage: the element's plain particles, on a disc 0.7 transparent.
- Volatile: each explosion is the element's Burst at the explosion's radius (7), where the enemy fell. Looked at in the checkpoint's playtest on 2026-12-09, recorded at real speed in Mission 1: a Fire Volatile bolt killing a Green Slime set off a fire blast with its ring of flame puffs where the slime died, 0.2 s after the cast, and the blast took 11 from the slime behind it.
- Rapid and Overcharge change only numbers and draw nothing of their own.

**Feedback**

- Damage numbers in the element's color, sized by damage and by screen height; burn ticks are small; resisted hits are grey and say "resist". Since 2026-12-12 each player sees only the numbers of their own hits and burns (the `hits` event names its player, burn ticks included); another player's hits still flash the enemy ([[feedback-2026-12-12-multiplayer-fixes]]).
- Hit enemies flash white.
- Camera shake on every spell's landing by its tier, on enemy slams, the boss's death and taking damage, fading with distance: trauma-squared rotation with smooth noise (`CameraFX.luau`), a recoil on the caster's own casts, and from tier 4 a screen pulse ([[spell-tiers]]). Until 2026-12-12 a random `Humanoid.CameraOffset` jitter on bursts, novas, slams and hits taken.
- Damage numbers of tier 4 and 5 spells pop in larger.
- Enemy area attacks show a red warning disc ([[enemy-behavior]]).
- Every cast plays a gesture: the behavior moves the wand arm, and for Burst and Vortex the element the off hand; a Projectile is one-handed ([[combat-and-controls]]).
- A projectile's ball appears at the tip of the caster's wand and eases onto its flight line over 14 studs; the cast's flash, the element's Cast stage, is at the tip too.
- A burning, chilled or stunned enemy shows the library's Burn, Chill or Shock over its whole body, and a dazed one its Daze, gold stars and a halo turning over its head; a soaked one drips water (drops falling off it, wet spray on it), and Chill shows only for Frost's slow; a cracked one sheds chips of rock and sandy dust, and a poisoned one green gas and bubbles ([[status-effects]]).
- A Shadow hit sends the library's `Status.DrainWisp`, a green-gold wisp, from the enemy to the caster's chest (the `hits` event names the caster). A Wind hit that pushed its enemy puffs the library's `Status.Knock` where it lands, facing away from the caster, the way the enemy is thrown: white gust streaks, a swirl and a puff of mist blowing away (without the set nothing is drawn). The server marks such a hit `knocked`; the dummy, golems, the Guardian and a pulled enemy are not pushed, so they show no puff ([[status-effects]]).
- Spells placed on the ground (Burst, Vortex, Meteor, Rain) show a magic circle where they will land, and Nova one round the caster: the element's own of the ten [[magic-circles]], with rising sparkles and runes. On the cast it flashes outward and throws up a burst of them. Spells that fly or reach out (Projectile, Barrage, Wave, Orb, Beam) show a crosshair that turns red on an enemy within reach ([[combat-and-controls]]).

**Wand idle effects**

The [[wizard-staffs]] have one central diamond per staff turning at 45 degrees per second, driven by `WandIdle.client.luau` on the merchant’s wall display. The five outer shards on the Jeweled Crescent stay suspended at fixed angles. The shop copies the current pose of each moving facet into its viewports. Mounted diamonds, crescent fittings and the compass equator hold their rest pose.

The [[wand-upgrades]] have client-side idle motion. `WandIdle.client.luau` turns each suspended focus once every 6 seconds. The diamonds on I and II stay seated. `studio/build_wands.luau` attaches the following emitters to the moving parts.

| Wand | Particles and motion |
|---|---|
| IV | Each of the two opposite satellites emits 18 orange motes and 5 sparkles per second (lilac until 2026-12-12). Their trails follow a tilted orbit of radius 0.585 studs, once every 6 seconds. |
| V | Two white-to-gold wisps emit 16 motes per second each on opposite sides of the crown, circling once every 12 seconds. The upright star emits 5 twinkles per second and travels 0.09 studs up and back every 3 seconds. |

A wand or staff in a player's hand is the same model, so its crystals turn and its particles trail there too ([[equipment]]).

**Effects by tier.** On top of that, from Wand II up every item carries effects from the [[vfx-library]] on its grip, in hand and on the shop's rack and wall, each tier a layer more than the last, and since 2026-12-12 in its tier's colour (II sky blue, III green, IV orange, V white and gold): Wand I none, II a blue bloom and a glint, III green glitter drifting off the floating focus, IV orange arcs and small flames round it, V a white bloom, gold arcs, a gold halo and a star glint; Staff I the smallest of all (lilac), II ice sparkle, III golden sun rays with green glitter, IV an ember glow with rings, rising embers and flames, V a white core in wide astral rings. The server puts them on (`adorn` in `Main.server.luau`). The Wands & Staffs shop and the item reveal draw them over their 3D views as UI images (`PreviewParticles.luau`, [[vfx-library]]).

**Coins, purchases and levels**

Since 2026-12-12 rewards are celebrated (`Rewards.luau`; [[feedback-2026-12-12-onboarding-and-goals]]): where a defeat's coins and XP, or a tower stage's clear reward, were earned, "+N" in gold beside a coin and "+N XP" in lilac under it pop up (from 40 % of their size, with a little overshoot) and rise as they fade, for the player who earned them; then three to nine coins (one for every 5) burst out from just over that point and fly along a curve into the purse, one after another, each landing with a coin clink a little higher than the last and a pop of the purse, whose number counts up to the new balance ([[hud-and-spellbook]]). A level gained flashes both XP bars gold and pops them (since 2026-12-15, `HUD.flashXp`), with the level-up sound and the "LEVEL UP" toast on the left; until then a burst of "LEVEL UP!" over turning rays filled the upper middle of the screen for two and a half seconds, which the owner did not want in the middle of a fight. Until 2026-12-12 a defeat showed only the coin and "+N" rising, from `SpellEffectsController`. Buying a wand or staff shows the [[item-reveal]]: the item turning over a spinning sunburst, with a sound as it appears and another as it is put away. A rune or ready spell bought in the [[spells-market]] shows the same reveal with "RUNE LEARNED" or "SPELL LEARNED" and its picture. Taking another item in hand plays a swap sound, and a level gained a short fanfare ([[audio]], [[progression]]).

**Tutorial arrows**

A line of gold chevrons starts at a new player's waist and floats along the lobby's paths to the place they should go, pointing and flowing away from them, and a gold arrow bobs over that place. They are beams and a billboard on the player's own client ([[onboarding]]).

**Lobby portal**

The [[mission-gate]]'s portal in the [[lobby]] glows, its swirl turns and sparkles drift in from the rim and out towards the stairs, under a breathing violet light. When someone steps through, it flashes for everyone, and the others hear the portal sound at the portal. Code: `PortalEffects.luau`, which runs only while the camera is within 220 studs of the portal; its layers and numbers are on [[mission-gate]].

**Audio**

Sound effects and music are generated with fal.ai and uploaded to Roblox; see [[audio]]. Since 2026-12-12 the cast, impact and burst of every element are the fourth sheet's heavier versions, generated magic with numpy-made physics under it (a sub, an air blast, a tail), and the tier adds layers where a spell lands ([[spell-tiers]]). Spell sounds follow the runes too: cast, impact, burst and vortex each have one sound per element, for all ten elements since 2026-12-09, so a Frost Burst sounds icy and an Earth Vortex grinds stone. The new behaviors have one sound each, whatever the element, and the element is heard with it: in its cast sound at the wand, its impacts and its bursts. Who plays what:

| Behavior | Its own sound | The element's, with it |
|---|---|---|
| Barrage | `barrage`, the volley, as its bolts appear (the server's cast event, for the caster too) | cast at the wand; an impact for each bolt that hits |
| Nova | `nova`, the ring | cast |
| Wave | `wave`, the rushing wall, where it starts | cast |
| Orb | `orb`, a hum on the orb, looped until it ends | cast; an impact at each pulse, quieter |
| Beam | `beam_charge` on the charge ball, pitched to last the charge (0.7–1.5×); then `beam_loop`, looped from firing to the beam's end | cast |
| Meteor | `meteor_fall` where it will land, pitched to last the delay | cast; burst as it lands |
| Rain | `rain`, a patter on its circle, looped until it ends | cast; an impact at each drop, quieter |

Gravity keeps the element's vortex sound and Shards its impact sound, quieter. A loop ends with its spell, fading out over 0.15 s: at its end event, which also comes when the next one cuts it short; for a beam also when the client sees its caster die; for an orb also when its flight ends on the client. A sound a sheet lacks falls back to what played before 2026-12-09: for an element, Fire's sound re-pitched by its style table's pitch over Fire's 0.9 (Earth 0.75, Wind 1.5, Water 1.1, Nature 1.0, Light 1.5, Shadow 0.7, Arcane 1.2); for a behavior, the element's sound it used to borrow (Nova the burst; Wave and Orb the vortex; Beam the cast as it charges and the burst as it fires; Meteor and Rain the cast when their circle appears).

Every temporary object is removed automatically after its effect. A playtest confirmed none are left behind.

**Enemy attacks of Mission 2** (since 2026-12-13; `SpellEffectsController.luau`): telegraphs tinted by kind (a shot's landing orange, a bloom violet, falling spores cyan with a pod dropping onto the circle, a nova pink with a ring sweeping out); line telegraphs that fill from their start, a root eruption bursting up along them (wooden spikes, the rock-rise sound, a shake); lobbed shots arcing to their circle (a glowing venom glob, a spore orb with a sparkle trail, a spinning boulder with a heavy boom); a venom puddle that bubbles for its time; a stream of green motes for a shaman's mend; spore puffs for a blink and for summoned minions; the Overlord's roar (a deep drop, a shockwave ring, a heavy shake). Glowing parts of the enemies themselves: [[mission-2-enemies]].

**Private spells in the tower** (since 2026-12-15, [[endless-tower]]): a cast made in a tower stage sends its effects (the cast, bolts, hits, every behavior's event) to its caster alone; every other client gets only `pose = true` and plays the wizard's casting gesture. An owned enemy's events (death, telegraphs, shots, hazards, heals, summons, roars) go to its owner alone.

## Decisions

- **2026-12-07 — Effects mirror the rune structure.** *Why:* the brief wants players to recognise which runes contribute to a spell. *Instead of:* one hand-made effect per spell.
- **2026-12-07 — Built-in sounds as placeholders.** *Why:* they always load and need no asset permissions. To be replaced with real audio. Superseded on 2026-12-07 by generated audio ([[audio]]).
- **2026-12-07 — Vortex ribbons reworked.** The first version used six upright trails that merged into a solid, blown-out wall. Now flat spiral arms plus wisps, with trail length tied to spin speed and low glow.
- **2026-12-07 — Hurt flash toned down.** The first version tinted the whole screen pink during sustained damage.
- **2026-12-07 — All effects are client-side.** *Why:* the server stays cheap and each client can render at its own pace.
- **2026-12-07 — Generated sounds, one per element for spell sounds.** Owner's request: nice sound effects made with fal.ai. *Why:* the element should be heard as well as seen. *Instead of:* one sound per kind re-pitched per element, which is the same sound played at three speeds ([[audio]]).
- **2026-12-08 — The lobby portal glows and moves.** A client module turns the gate's own swirl parts and adds a light, a spiral haze, an aura, sparkles and a flash ([[mission-gate]]). *Why:* the owner asked for a "fancy" portal "with particle effects" ([[feedback-2026-12-08-training-ground-portal-wall]]). *Instead of:* a flipbook laid over the swirl, which would hide the modelled swirl.

- **2026-12-08 — Author the surrounding wand effects in Studio.** Reserve the white trails in the wand reference for particles. *Why:* the owner identified those strokes as motion cues in the illustration ([[feedback-2026-12-08-wand-mounts]]). *Instead of:* solid Blender curves around the crown.

- **2026-12-08 — Give IV and V distinct particle motion.** IV’s wakes follow the satellite diamonds. V’s wisps circle the main stone independently of the star. *Why:* the trails reveal the orbit on IV while the straight vertical hover is still readable on V. *Instead of:* applying one orbit or particle pattern to both models.

- **2026-12-08 — Spells, items and status effects drawn with the owner's VFX packs.** Each element gets a pack effect for every stage of a spell; each item from Wand II up gets effects that grow with its tier; enemies show the packs' burn, chill and shock. The choices and the reasons are on [[vfx-library]]. *Why:* the owner asked for "nice and fancy" spells with "the most epic look", and for nicer effects on every better wand and staff ([[feedback-2026-12-08-vfx-for-items-and-spells]]). *Instead of:* the plain neon balls, rings and sparkle textures, which stay only as the fallback.
- **2026-12-08 — The new runes first get plain effects and borrowed sounds.** In checkpoint 1 the seven new elements, behaviors and modifiers draw with simple shapes in the element's colours and play Fire's sounds re-pitched; their own effects from the VFX places and their own sounds come in checkpoint 2, the ready spells' in checkpoint 3. *Why:* the systems can be played and checked before the art, which the owner wants to be the best the two VFX places offer ([[feedback-2026-12-08-spells-market]]). *Instead of:* building the systems and the art in one step. Partly superseded on 2026-12-09: the seven elements and the new behaviors have their own sounds (the entry on the new behaviors' sounds below); their own effects came the same day ([[vfx-library]]).
- **2026-12-09 — Beam and Wave stages and a held ground rune wait for checkpoint 2.** The beam and wave handlers use an element's `Beam` or `Wave` stage if it has one (none does yet) and otherwise plain parts; checkpoint 2 defines those stages and how a ground rune is held through a meteor's delay, and adapts the handlers. Meteor's falling body and Rain's drops use the element's Strike stage where it has one (Lightning), else its Bolt stage or plain parts. Volatile's look needed a kill, which a playtest at the dummy cannot give, so it was left to the checkpoint's playtest. Claude's ruling during the build (ruling R22). *Instead of:* guessing the stages' format now. Partly superseded on 2026-12-09: the Beam and Wave stages are defined (the stage format on [[vfx-library]]), and Meteor's falling body is the element's Bolt (the entry below); a ground rune held through a meteor's delay is still to come.
- **2026-12-09 — The client cuts a beam at the first wall, as the server does.** Every frame the client casts the server's ray: from 2 studs in front of the caster's body, along the cast's direction, through the map only, past parts marked `SpellsPass`, for the beam's length; the beam is drawn from the wand's tip to where that ray ends. *Why:* the beam passed through walls the server's ray stopped at (37 studs past a wall in the check); mirroring `Exec.Beam`'s ray makes what is seen end where the damage ends. The ray is the same few lines as `SpellService`'s `wallHit`, copied, since a client cannot require a server module. *Instead of:* a ray from the wand's tip, which would end where the server's does not.
- **2026-12-09 — Meteor's falling body is the element's Bolt.** It is sized to the rock (k = its size ÷ 2.4) round a hot core, as a projectile's is, and the element's Strike plays where it lands. *Why:* a Strike is a moment of something hitting the ground, not a body that can fall for a second; every element has a Bolt. From the plan of checkpoint 2. *Instead of:* the Strike stage as the falling body, which this supersedes (ruling R22, the entry above).
- **2026-12-09 — Strike is a one-shot from the sky onto a point.** It is drawn for a radius of 4: Rain plays it at each drop at k = drop radius ÷ 4 with the element's Impact at k = drop radius ÷ 5, and Meteor plays it where it lands at k = radius ÷ 4. Fire's and Frost's fall 12 studs in 0.2 s and land then. *Why:* one stage serves both behaviors at their own sizes, and the spec asks for "Strikes at the drops + small Impacts". *Instead of:* a stage per behavior.
- **2026-12-09 — The `hits` event names the caster.** It carries `player` (nil for burn and poison ticks), so a client can fly a drain's wisp from each hit to the caster and turn a knockback's puff away from them. *Why:* the drain and knockback looks need to know who cast. *Instead of:* a separate event for drains and knockbacks.
- **2026-12-09 — The new behaviors' sounds are their own, heard with the element's.** One sound per behavior, whatever the element, on the third sound sheet; it takes the place of the element's sound the behavior borrowed, while the element's cast, impacts and bursts still play. The borrowed sound stays as the fallback for a sound a sheet lacks. *Why:* a behavior's shape (a ring, a wall, a hum that follows an orb) is the same for every element, and the element is already heard in its own sounds; the plan of checkpoint 2 lists one sound per behavior. *Instead of:* a sound per behavior and element (70), or the element's burst and vortex sounds on shapes they were not made for. Their volumes and how they layer are first guesses, to be set by ear ([[audio]]).
- **2026-12-09 — A beam's charge ball is a small hot core inside the library's muzzle.** Where the element's Beam set has a `Muzzle`, the ball grows only to 0.35 of the beam's width (at least 0.5 studs) at 0.5 transparency; without one it still grows to 1.1 times the width. *Why:* the 3.3-stud pale ball hid most of every muzzle, Light's sun flare above all, the look of Radiant Cannon (checkpoint 2's ruling R15). *Instead of:* removing the ball, which would leave a charge with no core where a muzzle is faint.
- **2026-12-09 — The client's plain layers yield to the library.** Where the element's library stage draws a burst or a storm, an element without a flair of its own (all but Fire, Frost and Lightning) adds no puff of its particles there, on the burst or on any storm tick; and under the library's storm the plain disc and its ribbons draw fainter: the disc 0.95 transparent instead of 0.8, the flat arms 0.85 instead of 0.35, the upright wisps 0.9 instead of 0.5. Fire's, Frost's and Lightning's flairs stay, and so do a meteor's and a rain's ground circles, which show where damage lands. A place without the library draws as before. *Why:* the puff (24 particles at LightEmission 0.9) and the bright disc and arms were made for elements without stages; over the library's looks they put a white-yellow core in Earth's bursts and storms, a lime pool under Nature's storm and white wedges in Wind's (the reviews of checkpoint 2's element tasks). The first values tried, 0.9, 0.7 and 0.8, still left Nature's storm in a lime pool, side by side with 0.95, 0.85 and 0.9 in the training ground by day. Checkpoint 2's ruling R20. *Instead of:* removing the disc and arms, which still show the storm's edge and its spin, or leaving the plain layers as they were.
- **2026-12-10 — Dynamic floor sampling for all ground spell circles and runes.** Added `GroundSurface.luau` to sample walkable `Map.Ground` + `Terrain` height across a circle's centre and 12 ring points (ignoring vertical surfaces and steps > 1.6 studs above centre), used by both `AimIndicator.luau` (10 unique element magic-circle designs) and `SpellEffectsController.luau` (`Burst`/`Vortex`/`Meteor`/`Rain`/`Pool` ground runes and discs, ripples, and enemy telegraphs). *Why:* solid dirt/cobble paths (`y ≈ 0.34`) and stone plazas (`y ≈ 0.14..0.26`) sit above grass (`y = 0`), clipping fixed-height ground circles underneath. *Instead of:* placing every ground effect at hardcoded `y = 0.09..0.32`.
- **2026-12-12 — The spell's tier adds weight over its runes' look.** Sound layers, shake, screen and ground by tier, on [[spell-tiers]]; the debris that six ready spells threw by name (Boulder Crash, Radiant Cannon, Absolute Zero, Meteor Storm, Thunder Judgement, Arcane Cataclysm) is now their tier's. *Why:* the owner found the attacks weak although the effects looked good ([[feedback-2026-12-12-spell-impact-and-tiers]]). *Instead of:* special cases per ready spell in the handlers, which this supersedes.
- **2026-12-09 — A pool's disc yields to the library's floor too.** Where the element's Vortex has `Floor` children to dress, a Lingering pool's plain disc draws 0.93 transparent instead of 0.7, as a storm's disc does over the library's storm; it still marks where the pool hurts. A rain's circle stays 0.7, and a place without the library draws as before. *Why:* recorded side by side by day, Earth's, Nature's and Wind's pools were three bright discs (amber, lime, white) under which their floors (Earth's dust, Nature's haze and bubbles, Wind's swirl) showed only faintly or at the rim. Laid out live at 0.7, 0.85 and 0.93, then 0.9, 0.93 and 0.95, the floors read at 0.93 and the disc's edge still shows; a pool is smaller and sparser than a storm, so its disc stays a touch stronger than the storm's 0.95. Checkpoint 2's ruling R22. *Instead of:* leaving the disc at 0.7, or removing it, which would leave a pool's damaging area unmarked.

- **2026-12-12 — Damage numbers are their caster's alone.** *Why:* the owner, in the lobby, saw a friend's damage numbers in Mission 1 floating over the lobby wall: the numbers are drawn on top of everything, for every player in the server. *Instead of:* everyone's numbers for everyone, or hiding them behind walls (a hit behind cover would lose its number for the one who made it).

- **2026-12-12 — Rewards are celebrated: numbers pop, coins fly to the purse, a level gained bursts.** *Why:* the owner: "Celebrate rewards with animations, sound effects, particles and visible number pop-ups". The coins fly to where they are kept, so the reward and the purse are one picture. Claude's design, in the HUD's gold and the item reveal's rays. *Instead of:* the rising "+N" alone. *The burst superseded on 2026-12-15 by "A level gained flashes the XP bars" below; the numbers and the flying coins stay.*
- **2026-12-15 — A level gained flashes the XP bars.** The burst in the middle of the screen goes; the XP bars flash and pop, the toast and the sound stay. *Why:* the owner: "not in middle of screen of course to not disturb the player if he still fights, progress line view would be perfect I think" ([[feedback-2026-12-15-endless-tower-coop-gear]]). *Instead of:* the burst of 2026-12-12.
- **2026-12-15 — A tower cast is its caster's alone.** Others see the wizard's casting pose, not the spell. *Why:* the owner: "each player sees only its enemies and its spells". *Instead of:* every client drawing every spell.

## Open questions

- The mythic shows have no lower setting either, and were not measured on a phone or with several casters ([[mythic-effects]]).
- The portal effect has no lower setting for phones or low graphics quality yet ([[mission-gate]]); nor have the library's spell and item effects, which are heavier than the plain ones ([[vfx-library]]).
- Nobody has listened to the generated audio yet; volumes are first guesses. See [[audio]] and [[open-questions]].
- The new behaviors' plain looks, and the library looks of all ten elements, are checked to draw and to clean up after themselves (the drawn-effects and "vfx:" sections of `studio/check_casts.luau`).

## Related

[[spell-system]] · [[spell-tiers]] · [[elements]] · [[behaviors]] · [[modifiers]] · [[combat-and-controls]] · [[audio]] · [[item-reveal]] · [[vfx-library]] · [[mythic-effects]]
