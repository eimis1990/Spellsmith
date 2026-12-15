---
type: concept
tags: [spells, effects, combat, ui]
aliases: [Spell tiers, Tiers, Tier 5, Tier 6, Mythic, Mythic tier, Ultimate, Ultimates, Invoke, Spell weight, Impact effects, Camera shake, Ground destruction, Broken ground, Crater, Cinematic, CameraFX, GroundBreak, SpellImpact]
updated: 2026-12-15
reviewed: true
---
# Spell tiers

Every spell has a tier from 1 to 6 that sets how heavy it looks, sounds and feels. The runes still draw a spell's shape ([[effects-and-audio]]); the tier adds the weight on top: physical sound layers under the element's sounds, a camera shake, the screen's reaction and what happens to the ground. Tier 4 adds camera and screen impact effects. Tier 5 is an ultimate: it is invoked with a short cinematic on its caster's camera, and where it lands the ground cracks open and heaves up. The owner asked for it on 2026-12-12 ([[feedback-2026-12-12-spell-impact-and-tiers]]). Tier 6, the mythic spells, came on 2026-12-14: everything an ultimate has, heavier, and a show of its own ([[mythic-effects]]).

## Current design

**A spell's tier** (`SpellFactory.build`, `spell.tier`)

A forged spell takes its behavior's tier, one more with Overcharge, and 4 at most (`Factory.MAX_FORGED_TIER`). A ready spell names its own tier, 4 to 6 (`Factory.MAX_TIER`; 4 or 5 until 2026-12-14). Data: `tier` in `SpellDefinitions/Behaviors.luau` and `Spells.luau`, `tierUp = 1` on Overcharge in `Modifiers.luau`.

| Tier | Forged spells | Ready spells |
|---|---|---|
| 1 | Projectile, Barrage | |
| 2 | Burst, Nova, Wave, Orb; Projectile or Barrage overcharged | |
| 3 | Vortex, Beam, Meteor, Rain; Burst, Nova, Wave or Orb overcharged | |
| 4 | Vortex, Beam, Meteor or Rain overcharged | Boulder Crash, Tidal Barrage, Gale Sphere, Thornstorm, Void Lance |
| 5 | none | Radiant Cannon, Absolute Zero, Meteor Storm, Thunder Judgement, Arcane Cataclysm |
| 6 (since 2026-12-14) | none | the ten mythic spells: Dragon's Breath, Glacial Lance, Thunder Cage, Worldbreaker, Tempest Ascendant, Tsunami, Briarheart Eruption, Astral Barrage, Singularity, Heaven's Verdict ([[ready-spells]]) |

The forge's line over the spell's name reads "FORGED SPELL · TIER III" (and "· TIER V ULTIMATE" for tier 5), and the Spells Market's heading over a ready spell "READY SPELL · TIER V ULTIMATE" or "· TIER VI MYTHIC" (`Factory.TIER_NAMES`, `Factory.TIER_TITLES`; [[hud-and-spellbook]], [[spells-market]]). The server sends the tier with every spell event (`SpellService.send`; `burst`, `vortex`, `chain` and an echo's `burst` go through it since 2026-12-12), so every client draws a spell at its tier.

**What each tier adds** (`SpellImpact.TIERS` in `SpellImpact.luau`; tier 1 is the spell's own look and sounds)

| Tier | Where it lands, heard | The caster's shake (trauma, reach, least) | Ground | The caster's screen |
|---|---|---|---|---|
| 1 | its element's sounds | 0.25, 40 studs, 0.4 | | |
| 2 | + a sub thump | 0.35, 55, 0.5 | a blast mark, a shock ring | |
| 3 | + a sub drop | 0.5, 70, 0.6 | + dust, 6 thrown chips | |
| 4 | + a heavy boom and a blast wave | 0.65, 90, 0.75 | + 9 chips | a dark vignette, a 6 px blur, harder colours, a field-of-view punch of 3.5°, the music ducked to 55% |
| 5 | + a quake, a blast wave, slabs grinding up, the ground cracking, debris falling | 0.9, 130, 0.95 | the ground breaks (below) | the vignette at full strength, a 12 px blur, a 6° punch, one impact frame, a flash, the music to 30%, the caster's ears ring |
| 6 | tier 5's layers, a little louder, heard from 95 studs (70 at tier 5) | 1, 180, 1 | the ground breaks | a 14 px blur, a 7.5° punch, the impact frame, a stronger flash, the music to 25%, the ears ring |

- **Only the caster's camera.** Since 2026-12-12 every camera and screen effect of a spell (the shake, the kick, the screen's reaction, the music duck, the muffle, the invoke's rumble and dimming, the cinematic) plays only for the player who cast it. Everyone else in the server sees and hears the spell (its effects, sounds, broken ground, dust and chips) but their camera stays still. The shake still fades with the caster's distance from the landing, to `reach`, and never below the caster's least.
- **Casting.** The caster's view kicks back with every cast, 0.55° at tier 1 up to 1.5° at tier 5. From tier 4 a deep launch (`cast_heavy`) plays under the element's cast. The element's cast plays at 0.42 + 0.04 × tier volume, its impact at 0.5 + 0.05 × tier and its burst at 0.62 + 0.04 × tier.
- **Scale.** Each landing carries a share of its tier, its scale (`Impact.land(d, pos, radius, scale)`):

  | Landing | Scale |
  |---|---|
  | A projectile's or bolt's hit, a burst, a nova, a meteor's strike | 1 |
  | A beam firing, at its end | 0.8 |
  | An echo or a volatile blast | 0.55 |
  | A vortex opening, an orb's end | 0.45 |
  | A wave starting | 0.4 |
  | One drop of a rain | 0.35 |

  Below 0.5 a landing plays one lighter sound layer instead of the tier's full set (tier 5: a heavy boom; tier 4: a sub drop; tiers 2-3: a sub thump), and leaves no mark, ring or dust.
- **Throttles.** Each layer sound plays at most every 0.12 s (the first) or 0.35 s (the rest), so 24 meteors do not stack 24 quakes. The caster's screen reacts at most once every 0.9 s.
- **Hit-stop.** At tier 4 and 5 a burst's or nova's particles freeze for 0.08 s as it lands, and a hit's for 0.06 s (`Impact.hitstop`; `ParticleEmitter.TimeScale` 0.06). Only the blast holds; the world goes on.
- **Damage numbers** of tier 4 and 5 come in 1.7 times their size and settle (a 0.16 s pop), and are 1.25 times larger.
- **Hearing a landing.** Every spell sound now uses `InverseTapered` roll-off. Its minimum distance (`reachSound`) is 24 studs at tier 1 up to 70 at tier 5, and it fades out by 8 times that. A landing 30-60 studs ahead is no longer quieter than the cast ([[audio]]).

**Tier 5: the ultimate** (tier 6 too: wherever this page says "tier 5" of the invoke, the cinematic and the broken ground, it means tier 5 and up. The server invokes every spell of tier 5 or more, and `SpellImpact` clamps a tier to its last row. A mythic spell adds its own show on top, [[mythic-effects]], and its signature cue, on the fifth sound sheet, plays at half volume with tier 6's reach, [[audio]])

Code: `execute` in `SpellService/init.luau`, `Config.UltimateInvoke`, `Progression.defense`; on the client `Impact.invoke` and `shotsFor` in `SpellImpact.luau`, and `CameraFX`.

- **The invoke.** A tier 5 spell is invoked for `Config.UltimateInvoke` (0.75 s), then cast from where its caster stands. Mana and cooldown are spent at the click, as for any spell.
- **The caster is safe.** For the invoke and 0.15 s more, enemies' hits do nothing to its caster: the `InvokeUntil` attribute, read by `Progression.defense`. A caster who dies or respawns during the invoke loses the spell.
- **The cast event.** It carries `invoke` (the seconds) and `aim`.
- **What everyone sees.** The element's magic circle opens under the caster from 3 to 14 studs across, turning faster as it grows, with a light that brightens. The `invoke` sound rises at the caster, pitched to last the invoke. At the cast the circle flashes and the cast gesture plays again; the caster's view shakes a little.
- **What the caster sees:**
  - They are held still for the invoke: the PlayerModule's controls are off where `PlayerScripts` has them, and the walk speed is 0 either way, given back unless something else changed it.
  - The world dims and greys (brightness −0.13, contrast +0.18, saturation −0.4), the vignette closes in and faint speed lines show, a rumble shakes the view and the music ducks to 40%.
  - Unless cinematics are off or another script already has the camera, their camera plays the spell's cinematic between black bars with the HUD hidden.
- **The cinematic's shots** (`shotsFor`):

  | Shot | Length | Where the camera goes |
  |---|---|---|
  | The invoke | 0.75 s | Low in front of the caster, pushing in on them and their circle |
  | Meteor (Thunder Judgement, Arcane Cataclysm) | delay + 0.6 s | From high behind and to the side of the caster, swinging out over the circle as the strike falls |
  | Beam (Radiant Cannon) | charge + 0.75 s | High over the shoulder, down the beam |
  | Nova (Absolute Zero) | 1.05 s | A crane up and back from the caster |
  | Rain (Meteor Storm) | 1.8 s | High over the marked ground as the strikes begin |

  In all: 1.75 s (Absolute Zero) to 2.9 s (Arcane Cataclysm). Any key, click or tap after 0.3 s skips the rest. At its end the camera script carries on from the view the player had, and the view eases onto it over 0.4 s instead of cutting.
- **A tier 5 beam** breaks the ground down its line (`GroundBreak.trench`), and every beam's caster feels it fire: a rumble of 0.12 + 0.07 × tier trauma for the beam's length.

**The broken ground** (`GroundBreak.luau`, client only; nothing collides, is hit by rays or changes the map)

A tier 5 landing at full scale, of radius R (the landing's × 0.85):

- **Cracks.** Dark fissures are laid on the ground 2.5R across, with their cores glowing in the element's colour. The glow is a `SurfaceGui` with `LightInfluence` 0 and `Brightness` 3.5, so the bloom catches it. It holds 0.9 s and cools over 1.9 s. Under both, a blast mark 2.9R across.
- **The rim.**
  - Slabs of ground heave up round the rim: round(1.15R) of them (4 to 18), each about 0.44R (1.2 to 7.5 studs), at 0.72-0.98R from the centre.
  - Each takes the material and colour of the ground it breaks out of, 22% earthier. Terrain's colour comes through `GetMaterialColor`; water and ground steeper than about 57° are left alone.
  - Each tilts 32-58° with its outer edge up, so the rim stands like a bowl's: from outside, the far slabs show their tops and the near ones their broken undersides.
  - A crater of radius 8 or more has an inner ring of half as many smaller slabs.
  - Slabs rise in 0.14 s, overshooting a little, hold 3.2 + 1.8 × scale seconds (5 s at full scale) and sink over 1.3 s.
- **Thrown chunks.** 4 + 0.4R chunks fly tumbling arcs, land, lie 1.2-2.2 s and shrink away. Dust rolls out in the ground's colour.
- **A smaller break.** A smaller scale (a drop of Meteor Storm at 0.35) makes fewer, smaller slabs and no glow.
- **Round the caster's feet** (a Nova, so Absolute Zero), the break stays low: slabs of at most 3 studs, tilted 16-28°, no inner ring, held 2.4 s, so they never wall in the caster's own camera.
- **The trench.** A tier 5 beam's line gets one to six small breaks spaced down it (cracks, glow and a slab each side) and a crater of 1.8 × its width at its end.
- **Limits.** At most 150 rocks at once on a client, and nothing breaks more than 240 studs from the camera.
- **Tiers 2-4** leave only a blast mark (`GroundBreak.mark`), a shock ring sweeping out over the ground (`GroundBreak.ring`), dust (`GroundBreak.dust`) and the small chips of `GroundImpact` from tier 3.
- **Without the rock library** (a place without `ReplicatedStorage.SpellsmithImpact`), the slabs and chunks are plain blocks.

**The camera and the screen** (`CameraFX.luau`)

- **Shake** follows Squirrel Eiserloh's "Juicing Your Cameras With Math" (GDC 2016):
  - Trauma from 0 to 1, with shake = trauma². Rotation only: up to 3.6° pitch, 3.0° yaw and 2.6° roll at full trauma.
  - Perlin noise (`math.noise`) at speed 17. Trauma falls by 1.2 a second.
  - `shakeAt` fades a shake to nothing at its reach and gives the caster a floor. `rumble` holds a floor under the trauma for a while.
- **Kicks and punches.** A kick jolts the view by degrees and springs back. A punch widens the field of view and springs back. Both are added after the camera script has placed the camera (render priority Camera + 5) and taken off again before it runs the next frame, so the classic camera, which turns from the camera's own look direction, never drifts. Anything another script writes in between is left alone.
- **The impact pulse.** The vignette darkens the edges, a `BlurEffect` and a `ColorCorrectionEffect` on the camera pulse, and the field of view punches. At tier 5, for the caster, one impact frame: the world grey (saturation −1, contrast +0.9) for 0.08 s with anime speed lines rushing in, then easing back.
- **Older shakes** go through it too: `Effects.shake` keeps its old scale (a hit taken 0.35, an enemy slam 0.9, the boss's death 1.2) as trauma × 0.6, and a hit taken flinches the view. The old `Humanoid.CameraOffset` shake is gone.
- **Settings.** `CameraFX.settings`: `shake` (scale of shakes and kicks), `flashes` (off: the impact frame and flash become a darkening), `cinematics` (off: no ultimate cinematic). There is no settings panel yet ([[open-questions]]).

**The ears** (`SpellImpact.luau`, `MusicController.luau`)

- Every spell and interface sound plays through the `SpellsmithSFX` SoundGroup, which has an equaliser. A tier 5 landing of the local player's own muffles it 0.09 s after the blast: high −22 dB, mid −7 dB for 0.35 s, recovering over 1.4 s. Meanwhile a quiet high ring plays outside the group.
- The music plays through the `SpellsmithMusic` SoundGroup. `Music.duck(level, hold, release)` drops it at once and brings it back, without touching the crossfade between the two tracks.

**The assets** (made by scripts; the images and the rocks live on Roblox and in the place)

| What | Made by | Where |
|---|---|---|
| The crack pattern (dark, and its glow), the blast mark, the shock ring, the screen's vignette and speed lines: 1024 px images, white or dark on transparent | `tools/vfx/impact_textures.py` (numpy and Pillow), into the git-ignored `assets/vfx/out/impact/` | ids in `ImpactAssets.luau` |
| Six slabs (a flat irregular top over a tapered underside) and four chunks, convex hulls of seeded points, 228 triangles in all | `tools/vfx/impact_rocks.py`, run in headless Blender. It exports `impact_rocks.fbx` and renders `rocks_preview.png` and `crater_preview.png`, a crater laid out as the client lays it | the Model `rbxassetid://74390427601955`, loaded by `studio/build_impact.luau` into `ReplicatedStorage.SpellsmithImpact.Rocks` (each piece's longest side 1 stud) |

`tools/vfx/upload_impact.py <studio id> <creator id>` uploads the images (the MCP's `upload_image`) and the FBX (Open Cloud, as a Model). Uploaded 2026-12-12 to the owner's account.

**Verified in Studio playtests** (desktop, 2026-12-12, an unsaved test session from `devRestore` with Staff V):

- **Recorded and looked at:**
  - All five tier 5 spells, recorded at real speed and cut into frames: the invoke shot, each spell's second shot, the impact frame, the crater with its glowing cracks and its rim, Radiant Cannon's trench, Meteor Storm's small breaks and Absolute Zero's low break.
  - The camera handed back where it was, with no drift.
  - A tier 4 Overcharged Fire Meteor: the screen pulse and no broken ground. Tidal Barrage at tier 4 cast with no error.
  - Tiers 1-3: Fireball, Frost Burst and Fire Meteor.
- **Measured:** the walk speed 0 for the invoke and back after it; a Space press ending the cinematic at 1.0 s instead of about 2.6 s.
- **Checks:** the new "tier:" section of `studio/check_casts.luau` passes (tiers in the data, on events, the invoke, the ground broken and all of it gone in 9 s). So do the 20 drawn-effects checks ("drawn", every behavior and modifier of Earth and Fire drawing and leaving nothing behind) and the "sound:" section, whose sheet check now covers both sheets. `check_spells.luau` returns "ok: 1010 spells", and the client logged no error.
- **Old failures seen in a full run:**
  - "drain" wants the player hurt first, as documented.
  - The drawn checks count children of the Effects folder, so they also fail while the aim circle shows (a placed spell in the selected slot).
  - The "alone" dead-caster check casts a Burst while looking for a beam's ball.
- **Not verified:**
  - Nobody listened to the sounds.
  - Phones and touch, and two real players (on 2026-12-12 another player's tier 5 burst was faked by sending its event to the one test client: no shake, no blur, no damage number, against 0.77° of shake and a 13.9 px blur for the player's own).
  - Frame rate under Meteor Storm's 24 small breaks.
  - The effects in Mission 1's Terrain areas.

## Decisions

- **2026-12-12 — Spells get tiers 1 to 5, and the tier adds the weight.** The owner's request: tier 5 with broken ground, camera shake and a cutscene; tier 4 with camera impact effects but no broken ground or cutscene ([[feedback-2026-12-12-spell-impact-and-tiers]]). Every spell's look still comes from its runes; the tier adds sound layers, shake, screen and ground on top. *Why:* the owner felt the attacks were weak although the effects looked good, and weight comes from sound, camera and the world reacting, not from more particles. *Instead of:* a hand-made heavy effect per spell.
- **2026-12-12 — Forged spells take their behavior's tier (1-3), one more overcharged, at most 4; ready spells are 4 or 5.** The five ready spells from level 12 up are tier 5. *Why:* a behavior's shape decides how big a spell lands; Overcharge is the modifier that pours in power; ultimates stay something bought, at the top levels. Claude's call. *Instead of:* tiers computed from damage, which change with every balance pass, or a tier chosen for each of the 1,000 combinations.
- **2026-12-12 — A tier 5 spell is invoked for 0.75 s, its caster held still and safe, with the cinematic inside the spell's own time.** See the decision on [[feedback-2026-12-12-spell-impact-and-tiers]]. *Why:* a cinematic that adds 2-3 s to every cast of a spell with a 3.6-7.7 s cooldown would take the fight away from the player; one inside the wind-up costs nothing, and the invoke gives the moment its anticipation. Claude's call on the length and on making the caster safe while held. *Instead of:* a cutscene added before the attack.
- **2026-12-12 — The cinematic plays on every tier 5 cast, only on its caster's camera, and any input skips it.** It hides the HUD and hands the camera back eased, from where the player had it. *Why:* every source on ultimates the research found keeps the world running and the cinematic to the caster; a skip on any input means moving cuts it short. *Instead of:* once in a while (a player would wonder why it did not play), or for everyone near.
- **2026-12-12 — Broken ground is local and cosmetic, built from Blender rocks that take the ground's own material and colour.** Rocks from `tools/vfx/impact_rocks.py` rise round the rim, tilted with their outer edges up, and sink back a few seconds later; cracks are images with a glow. *Why:* the battlegrounds-style crater the research found is the proven look; the owner asked for it to be made in headless Blender; ground material makes it the ground that broke, not rocks dropped on it. *Instead of:* digging Terrain (it does not restore cleanly and is no use on the map's parts) or EditableMesh (memory limits, verification rules).
- **2026-12-12 — A crater's slabs tilt with their outer edges up.** *Why:* tilted the other way (the first try, the tops facing out), the near slabs showed their tops and the far ones their edges, and from the player's camera they read as scattered leaves; facing in, the rim stands like a bowl's. *Instead of:* tops facing out.
- **2026-12-12 — A break round the caster's own feet stays low.** *Why:* Absolute Zero's first crater walled the player's camera in for five seconds. *Instead of:* the same crater as a strike's.
- **2026-12-12 — Camera shake is trauma-squared rotation, added after the camera script and taken off before it.** *Why:* Eiserloh's model (and the research's other sources) makes small hits subtle and big ones violent, and rotation reads far stronger than the old random `CameraOffset` jitter; taking it off before the camera script keeps the classic camera from drifting. *Instead of:* `Humanoid.CameraOffset` jitter.
- **2026-12-12 — Camera and screen effects are the caster's alone.** Superseding the first design of the same day, where a landing shook every player within its reach and pulsed the screen of anyone whose shake passed 0.45. *Why:* the owner, playing with a friend: "my spells was shaking and it was bad experience, only I should see my shakings, but everything else like ground effects etc of course should be visible for all players" ([[feedback-2026-12-12-multiplayer-fixes]]). *Instead of:* a shared shake fading with distance.
- **2026-12-12 — One impact frame per cast at most, and a setting turns flashes into a darkening.** *Why:* the accessibility guidelines the research found ask for no more than three flashes a second and a way to remove them; the screen reacts at most once every 0.9 s. *Instead of:* a white or inverted flash at every heavy hit.
- **2026-12-14 — A sixth tier for the mythic spells.** Its row in `SpellImpact.TIERS` is tier 5's turned up a little (shake 1, reach 180, a 14 px blur); everything else an ultimate has (the invoke, the cinematic, the broken ground) it has unchanged; the forge and the market read "TIER VI MYTHIC". *Why:* the owner asked for ten spells that are "most powerful ones and most epic looking" ([[feedback-2026-12-14-arena-combat-and-mythic-spells]]); they sit above the five ultimates in level, price and size, and the name on the shelf should say so. Their size comes from their shows, not from more shake: tier 5 already fills the screen. *Instead of:* making them tier 5 (ten more ultimates with nothing to tell them apart), or a longer invoke (0.75 s still, so they stay usable in a fight).

## Open questions

- A settings panel for `CameraFX.settings` (shake, flashes, cinematics) and the ear ring does not exist yet ([[open-questions]]).
- Nobody has listened; the volumes, the layers and the muffle are first guesses ([[audio]]).
- Phones: the cost of the craters (Meteor Storm makes up to 24 small ones), the cinematic on touch, and the speed lines' size on a narrow screen are untested.

## Related

[[effects-and-audio]] · [[audio]] · [[spell-system]] · [[ready-spells]] · [[behaviors]] · [[modifiers]] · [[combat-and-controls]] · [[vfx-library]] · [[architecture]] · [[feedback-2026-12-12-spell-impact-and-tiers]] · [[feedback-2026-12-12-multiplayer-fixes]]
