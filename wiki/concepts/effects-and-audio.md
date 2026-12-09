---
type: concept
tags: [effects, spells]
aliases: [Effects, VFX, Audio, Sounds, Visual identity]
updated: 2026-12-09
reviewed: true
---
# Effects and audio

Effects are composed the same way spells are, so a player can read a spell's runes from how it looks: the behavior draws the shape, the element supplies color, particles and a flair, and the modifier adds its own layer. Since 2026-12-08 the element's particles for every stage of a spell, the effects on the wands and staffs and the status effects on enemies come from the [[vfx-library]], built from the owner's VFX packs; the plain shapes it replaced remain as the fallback for a place without it.

## Current design

Code: `SpellEffectsController.luau` (client only), one handler per `Fx` event. The server sends one `Fx` event per thing that happens ([[architecture]]). The library's stages per element (Cast, Bolt, Impact, Burst, Strike, Ground, Vortex), and which pack effect each is made of, are on [[vfx-library]]. Only Fire, Frost and Lightning have stages so far; the seven elements of 2026-12-08 are drawn with the plain shapes and particles in their colours until checkpoint 2 brings theirs ([[feedback-2026-12-08-spells-market]]).

**Behavior shapes**

| Behavior | Shape |
|---|---|
| Projectile | The element's body round a small hot core (rolling fire, an icy wisp trailing twinkles, a crackling violet orb), with a trail and a light; the element's impact on a hit. Without the library: a glowing ball with element particles and a pop |
| Burst | The element's explosion (a fireball blast, a blue star burst over the ice shards, a violet electric dome), its rune flashing on the ground, a light flash and the element's flair. Without the library: an expanding sphere and a ground shockwave |
| Vortex | The element's storm over the ground disc (a burning floor round a pillar of fire, a cyan blizzard spiral with snow, a violet void with crackle), its rune when it opens, four flat spiral arms and three upright wisps on a spinning hub, the element's flair on every tick |
| Barrage | Five of the Projectile's balls, one per bolt |
| Nova | Two rings growing over the ground from the caster to the ring's size, and the element's Burst at 0.8 of its size (without the library, puffs round the ring) |
| Wave | A translucent wall in the element's colour, as wide as the wave and 4.5 high, with the element's particles, sliding forward over the wave's length and fading at the end |
| Orb | A pale ball 2.4 across with the element's Bolt stage scaled up and a light, flying like a projectile; every pulse a shell grows to the orb's radius and fades |
| Beam | A ball at the wand's tip grows through the charge; then a Roblox `Beam` as wide as the beam, in the element's two colours, runs from the wand's tip along the cast's direction and follows the caster every frame. It is not cut at walls |
| Meteor | A circle of the meteor's radius with an inner disc filling it over the delay and the element's ground rune; a rock falls from 70 studs up onto it (the element's Strike stage, else its Bolt, else plain particles); then the Burst |
| Rain | A circle held over the area with the ground rune until the rain ends; at each drop the element's Strike stage (else a streak and the Impact stage), a ripple of the drop's radius and a small impact sound |

**Element identity**

| Element | Colors | Particles | Flair on area effects | Vortex spin |
|---|---|---|---|---|
| Fire | Orange to red | Rising flames | Ring of flame bursts | 5.5 rad/s |
| Frost | Blue to white | Falling sparkles | Ice shards rising from the ground, shatter sound | 3.5 rad/s |
| Lightning | Purple to pale | Fast sparks | Three violet bolts from the sky a beat apart, each with a splash of sparks (the library's Strike), zap sound | 9 rad/s |
| Earth | Amber to brown | Falling dust (smoke) | A puff of its particles | 4 rad/s |
| Wind | White to mint | Fast sparkles | A puff of its particles | 8 rad/s |
| Water | Blue to teal | Falling sparkles | A puff of its particles | 4 rad/s |
| Nature | Green to lime | Rising sparkles | A puff of its particles | 4.5 rad/s |
| Light | Gold to white | Rising sparkles | A puff of its particles | 6 rad/s |
| Shadow | Dark violet to black | Rising smoke | A puff of its particles | 3.5 rad/s |
| Arcane | Pink to magenta | Sparkles | A puff of its particles | 7 rad/s |

**Modifier layers**

- Chain: jagged arcs in the element's color from the first target through each jump, and the element's impact, at 0.6 size, where each jump lands.
- Echo: the burst drawn again, 0.85 the size and higher pitched.
- Shards: a ripple where the hit landed, and an arc and the element's impact (at half size) at each enemy a shard strikes.
- Siphon: three small wisps fly from the hit to the caster.
- Gravity: two rings closing in on the point, and a puff there.
- Lingering: a disc of the pool's radius in the element's colour, with its particles and the ground rune, until the pool ends.
- Volatile: each explosion is the element's Burst at the explosion's radius (7), where the enemy fell. Looked at in the checkpoint's playtest on 2026-12-09, recorded at real speed in Mission 1: a Fire Volatile bolt killing a Green Slime set off a fire blast with its ring of flame puffs where the slime died, 0.2 s after the cast, and the blast took 11 from the slime behind it.
- Rapid and Overcharge change only numbers and draw nothing of their own.

**Feedback**

- Damage numbers in the element's color, sized by damage and by screen height; burn ticks are small; resisted hits are grey and say "resist".
- Hit enemies flash white.
- Camera shake on bursts, enemy slams and taking damage, scaled by distance.
- Enemy area attacks show a red warning disc ([[enemy-behavior]]).
- Every cast plays a gesture: the behavior moves the wand arm, and for Burst and Vortex the element the off hand; a Projectile is one-handed ([[combat-and-controls]]).
- A projectile's ball appears at the tip of the caster's wand and eases onto its flight line over 14 studs; the cast's flash, the element's Cast stage, is at the tip too.
- A burning, chilled or stunned enemy shows the library's Burn, Chill or Shock over its whole body; a cracked, soaked, poisoned or dazed one shows plain sparkles in the element's colours until checkpoint 2 ([[status-effects]]).
- Spells placed on the ground (Burst, Vortex, Meteor, Rain) show a magic circle where they will land, and Nova one round the caster; the circle flashes outward on the cast. Spells that fly or reach out (Projectile, Barrage, Wave, Orb, Beam) show a crosshair that turns red on an enemy within reach ([[combat-and-controls]]).

**Wand idle effects**

The [[wizard-staffs]] have one central diamond per staff turning at 45 degrees per second, driven by `WandIdle.client.luau` on the merchant’s wall display. The five outer shards on the Jeweled Crescent stay suspended at fixed angles. The shop copies the current pose of each moving facet into its viewports. Mounted diamonds, crescent fittings and the compass equator hold their rest pose.

The [[wand-upgrades]] have client-side idle motion. `WandIdle.client.luau` turns each suspended focus once every 6 seconds. The diamonds on I and II stay seated. `studio/build_wands.luau` attaches the following emitters to the moving parts.

| Wand | Particles and motion |
|---|---|
| IV | Each of the two opposite satellites emits 18 lilac motes and 5 sparkles per second. Their trails follow a tilted orbit of radius 0.585 studs, once every 6 seconds. |
| V | Two wisps emit 16 motes per second each on opposite sides of the crown, circling once every 12 seconds. The upright star emits 5 twinkles per second and travels 0.09 studs up and back every 3 seconds. |

A wand or staff in a player's hand is the same model, so its crystals turn and its particles trail there too ([[equipment]]).

**Effects by tier.** On top of that, from Wand II up every item carries effects from the [[vfx-library]] on its grip, in hand and on the shop's rack and wall, each tier a layer more than the last: Wand I none, II a violet bloom and a glint, III glitter drifting off the floating focus, IV arcs sweeping round it, V gold arcs, violet flame and a star glint; Staff I the smallest of all, II silver sparkle, III golden sun rays, IV a rose glow with rings, V a violet core in wide astral rings. The server puts them on (`adorn` in `Main.server.luau`).

**Coins, purchases and levels**

A defeat's coins rise from where the enemy fell as a coin and "+N" in gold, with a coin sound, for the player who earned them. Buying a wand or staff shows the [[item-reveal]]: the item turning over a spinning sunburst, with a sound as it appears and another as it is put away. A rune or ready spell bought in the [[spells-market]] shows the same reveal with "RUNE LEARNED" or "SPELL LEARNED" and its picture. Taking another item in hand plays a swap sound, and a level gained a short fanfare ([[audio]], [[progression]]).

**Tutorial arrows**

A line of gold chevrons starts at a new player's waist and floats along the lobby's paths to the place they should go, pointing and flowing away from them, and a gold arrow bobs over that place. They are beams and a billboard on the player's own client ([[onboarding]]).

**Lobby portal**

The [[mission-gate]]'s portal in the [[lobby]] glows, its swirl turns and sparkles drift in from the rim and out towards the stairs, under a breathing violet light. When someone steps through, it flashes for everyone, and the others hear the portal sound at the portal. Code: `PortalEffects.luau`, which runs only while the camera is within 220 studs of the portal; its layers and numbers are on [[mission-gate]].

**Audio**

Sound effects and music are generated with fal.ai and uploaded to Roblox; see [[audio]]. Spell sounds follow the runes too: cast, impact, burst and vortex each have one sound per element, so a Frost Nova sounds icy and a Lightning Vortex buzzes. An element with no sounds of its own borrows Fire's, re-pitched by its style table's pitch over Fire's 0.9 (Frost 1.3 and Lightning 1.7 are in the table but have their own sounds): Earth 0.75, Wind 1.5, Water 1.1, Nature 1.0, Light 1.5, Shadow 0.7, Arcane 1.2. So the seven new elements play Fire's sounds faster or slower until checkpoint 2 gives them their own. The new behaviors use the element's four sounds: Nova the burst sound; Wave, Orb and Gravity the vortex sound; Beam the cast sound as it charges and the burst sound as it fires; Meteor and Rain the cast sound when their circle appears; drops, orb pulses and shards the impact sound, quieter.

Every temporary object is removed automatically after its effect. A playtest confirmed none are left behind.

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
- **2026-12-08 — The new runes first get plain effects and borrowed sounds.** In checkpoint 1 the seven new elements, behaviors and modifiers draw with simple shapes in the element's colours and play Fire's sounds re-pitched; their own effects from the VFX places and their own sounds come in checkpoint 2, the ready spells' in checkpoint 3. *Why:* the systems can be played and checked before the art, which the owner wants to be the best the two VFX places offer ([[feedback-2026-12-08-spells-market]]). *Instead of:* building the systems and the art in one step.
- **2026-12-09 — Beam and Wave stages and a held ground rune wait for checkpoint 2.** The beam and wave handlers use an element's `Beam` or `Wave` stage if it has one (none does yet) and otherwise plain parts; checkpoint 2 defines those stages and how a ground rune is held through a meteor's delay, and adapts the handlers. Meteor's falling body and Rain's drops use the element's Strike stage where it has one (Lightning), else its Bolt stage or plain parts. Volatile's look needed a kill, which a playtest at the dummy cannot give, so it was left to the checkpoint's playtest. Claude's ruling during the build (ruling R22). *Instead of:* guessing the stages' format now.

## Open questions

- The portal effect has no lower setting for phones or low graphics quality yet ([[mission-gate]]); nor have the library's spell and item effects, which are heavier than the plain ones ([[vfx-library]]).
- Nobody has listened to the generated audio yet; volumes are first guesses. See [[audio]] and [[open-questions]].
- The client draws a beam from the wand's tip without cutting it at walls, while the server's ray stops at the first wall; a raycast in the frame update would cut it ([[behaviors]]).
- The new behaviors' plain looks have been checked to draw and to clean up after themselves (the drawn-effects section of `studio/check_casts.luau`), and a few were looked at in screenshots; the final look comes with checkpoint 2.

## Related

[[spell-system]] · [[elements]] · [[behaviors]] · [[modifiers]] · [[combat-and-controls]] · [[audio]] · [[item-reveal]] · [[vfx-library]]
