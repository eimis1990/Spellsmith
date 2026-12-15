---
type: concept
tags: [combat, ui]
aliases: [Combat, Controls, Aiming, Dash, Casting gestures, Aim circle, Crosshair]
updated: 2026-12-10
reviewed: true
---
# Combat and controls

Third-person combat on normal Roblox movement and camera. Casting never locks movement.

## Current design

Code: `SpellsmithClient/init.client.luau` (input), `SpellEffectsController.luau` (feedback), `CastGestures.luau` (casting gestures), `AimIndicator.luau` (element ground ornaments, crosshair and pointing-hand UI cursor), `GroundSurface.luau` (floor-height sampling above paths and plazas), `ReplicatedStorage/Spellsmith/CastZones.luau` (where casting works).

| Action | Desktop | Mobile |
|---|---|---|
| Move / jump | WASD / Space | Joystick / jump button |
| Cast | Left mouse | Gold cast button |
| Switch spell | 1–4, or click a slot; 4 only with a staff in hand (in the Spellbook, the keys pick the target hotbar slot) | Tap a slot |
| Swap the item in hand | R, or the Swap button by the hotbar, once two are carried ([[equipment]]) | Swap button |
| Dash | Q | Dash button |
| Spellbook | B, the Spellbook button, or an empty slot, anywhere | Spellbook button, or an empty slot |
| Shops | E at the Wand Merchant (Wands & Staffs) or the Spell Merchant (Spells Market) | Their prompt's button |

**Casting**

- Spells work everywhere except in the [[lobby]], where they work only on the [[training-ground]]'s lawn, within 21.7 studs of its centre (−39.8, 56.2). Elsewhere in the lobby a click only shows the toast "Spells work only in the training ground" (at most every 1.5 s) with the deny sound, and the server ignores a cast sent from there and sends the mana back. `CastZones.canCast(position)`, shared by the client and the server, reads the area from attributes `studio/build_map.luau` sets on `Map.Lobby`; where the map has none, casting works everywhere.
- Casting needs a wand or staff in hand. A new player has none until they buy one ([[onboarding]]): a click on the training ground then only says "Buy your first wand at Wands & Staffs".
- While a loading screen or a mission's cinematic has the screen, the game takes no casts, slot keys, dash or swap, and the character does not move ([[missions]]).
- Holding the cast input re-casts as soon as the cooldown ends.
- Desktop aims at the enemy or ground spot under the cursor; trees, leaves and props are ignored by the aim (spells still stop on trunks). When hovering over any visible UI panel or button on desktop, `AimIndicator.luau` hides the crosshair/aim circle and shows a custom illustrated pointing-hand cursor (`rbxassetid://120052275501641`) instead.
- Mobile aims along the camera and snaps to the enemy closest to that line, within about 37° and 75 studs; with no enemy it aims 40 studs ahead.
- The character turns to face the aim direction on each cast.
- Feedback is instant and local: the casting gesture, the cast sound, the hotbar cooldown, and a flare at the wand's tip (for a Projectile 0.06 s into the gesture, when the wand points at the target). The spell itself appears when the server confirms.
- A projectile is seen to leave the tip of the caster's wand, where its crystal is, and eases onto the server's flight line over its first 14 studs. The server's line itself still starts 2 studs in front of the caster's body and 1 below its centre; only what is drawn changed ([[effects-and-audio]]).
- The wand or staff in hand is the equipped model. A wand points out of the fist. A staff lifts from beside the right hip into an upright guard in front of the right shoulder wherever casting works ([[equipment]]). The cast's flare and sound come from its crown.

**Casting gestures**

Every cast plays a gesture made in code: the behavior moves the wand arm, and for Burst and Vortex the element moves the off hand. A Projectile is cast with the wand hand alone.

| Behavior | Wand arm | Length |
|---|---|---|
| Projectile | One hand. Thrust straight out to the right of the body, the wand pointing at the target, by 0.07 s; then the wand sweeps up and out in a flourish (0.1–0.26 s) and drops back. The off hand keeps its own animation | 0.6 s |
| Burst | Both arms raised overhead, then slammed down towards the ground at 0.17–0.29 s | 0.8 s |
| Vortex | The wand stirs two circles in front of the body, 0.1–0.8 s | 1.15 s |

| Element | Off hand (Burst and Vortex) |
|---|---|
| Fire | A fist drawn back at the hip, punched forward with the strike |
| Frost | An open palm held out in front, warding |
| Lightning | Raised to the sky, calling the storm down |

- Poses are blended over Roblox's own animations through each joint's `Transform`, every frame after the Animator, so walking and jumping play on underneath and casting never locks movement.
- Current avatars use `AnimationConstraint` joints and older rigs use `Motor6D`. For staffs, R15 turns the shoulder, elbow and wrist. R6 raises its single right arm and rotates the staff at the palm. Wands use the R15 gestures. During a staff cast the right arm reaches farther to the side so the pommel clears the head on the overhead swing.
- `Transform` does not replicate, so every client animates every caster: its own at once, other players' from the server's `cast` event, which carries the element and behavior.

**Where a spell will land**

While a spell is equipped, the Spell Forge is closed and spells work where the player stands, the game shows where it will go. In the lobby outside the training ground neither marker shows and the mouse cursor stays. The client only shows the aim; the server still decides where spells land.

| Spell | Shows | Details |
|---|---|---|
| Burst, Vortex, Meteor, Rain | An element-specific geometric magic circle on the ground where the spell will land | As wide as the area (Burst 20 studs, Vortex 24, Meteor 18, Rain 20, or a ready spell's own radius), using each element's own unique geometric & runic motif (`Fire` solar flame crown, `Frost` hexagonal snowflake astrolabe, `Lightning` jagged hex-arc circuit & bolt, `Earth` octagonal stone monolith, `Wind` cyclone compass spiral, `Water` scalloped wave lattice, `Nature` botanical lotus wreath, `Light` celestial sunburst & crescent, `Shadow` void eclipse all-seeing eye, `Arcane` alchemical orbital pentagram) framed by a delicate counter-rotating orbital halo (`SurfaceGui`, `LightInfluence = 0`). `GroundSurface.luau` samples walkable floor height across the circle's footprint so it renders cleanly above grass, raised solid paths, stone plazas, bridges and dais tiles without clipping underneath. Past `Config.MaxCastRange` (60) it stops at range; it dims on cooldown or out of range and flashes outward on cast |
| Nova | The element's magic circle round the caster, on the ground under them | As wide as the ring (24 studs; Absolute Zero 32), following the caster cleanly across paths and plazas. It dims while the spell cools down and flashes outward round the caster when cast |
| Projectile, Barrage, Wave, Orb, Beam (a behavior with a range or a length) | A crosshair in place of the mouse cursor | White; red and 18% larger over an enemy within the spell's reach plus 2 studs: its range (Projectile 95, Barrage 70, Orb 48) or its length (Wave 42, Beam 45; Thornstorm 50, Void Lance 60). Faded while the spell cools down. 40 px at a 720 px screen height, scaled 0.7–1.6 with the screen. No flash on the cast |

Which marker a spell gets follows from its behavior's data in `AimIndicator.luau`: a range or a length means the crosshair; otherwise the element's ground circle (preloaded at startup via `ContentProvider:PreloadAsync`), round the caster for Nova. On touch screens both sit where the aim assist points. The 10 element circle ornaments and orbital halo are generated by `tools/vfx/build_element_circles.py` (supersampled `2048→1024` RGBA) and the crosshair by `tools/vfx/aim_textures.py`; their working files live in the git-ignored `assets/vfx/`.

**Dash**

| Setting | Value |
|---|---|
| Speed | 70 studs per second |
| Duration | 0.18 s |
| Cooldown | 1.2 s |

Dash goes in the movement direction, or forward when standing still. It is client-side and gives no invulnerability; dodging means leaving the warning circle ([[enemy-behavior]]).

**Feel**

Floating damage numbers, a white flash and a small knockback on hit enemies, camera shake on bursts and enemy slams, a red screen flash when hurt. See [[effects-and-audio]].

## Decisions

- **2026-12-07 — The wand is not a Roblox Tool.** *Why:* Tools take the 1–3 keys and add equip behavior; a welded part does neither.
- **2026-12-07 — Hold to cast.** *Why:* smoother than clicking every 0.65 s, and one input works for mouse and touch.
- **2026-12-07 — Local feedback first, spell on server confirmation.** *Why:* responsive feel without trusting the client. *Instead of:* fully predicted projectiles, which is more work than a POC needs.
- **2026-12-07 — Dash has no invulnerability.** *Why:* enemy attacks are telegraphed ground circles, so movement alone is enough to dodge.
- **2026-12-07 — Camera-direction aim with assist on mobile.** *Why:* the brief; there is no cursor on touch.
- **2026-12-07 — The cursor only hits enemies and the ground.** *Why:* under a forest canopy the cursor otherwise lands on leaves high above, which put Bursts and Vortexes in the wrong place. *Instead of:* hitting anything under the cursor.
- **2026-12-07 — Casting gestures in code, per behavior and element.** Owner's request: the character should use its hands to make a different gesture for each kind of spell. The behavior moves the wand arm and the element the off hand, so the 27 spells get 9 combinations from 6 poses, and a new element or behavior needs one pose. *Why:* the same rune-composition rule as the effects ([[effects-and-audio]]); poses in code blend over walking with no animation assets to upload. *Instead of:* animations made in the Animation Editor, one per spell. Supersedes the shoulder thrust.
- **2026-12-07 — The Projectile strike points out to the right.** Seen from behind, a strike straight ahead was hidden by the torso and hat; aimed 23° to the right and a little up, the arm and wand show. *Instead of:* straight ahead, which only read from the side.
- **2026-12-07 — A magic circle where area spells land, a crosshair for projectiles.** Owner's request: ground circles where each spell will land, and for shooting spells a crosshair that is white and turns red on an enemy. The circle uses the server's own landing rule, so it never promises a spot the server will not use. *Instead of:* a circle at the raw cursor position, which is wrong past 60 studs.
- **2026-12-07 — No casting in the lobby outside the training ground.** The owner: "Make so we won't have a target and can't shoot spells inside lobby except once we are inside training circle" ([[feedback-2026-12-07-lobby-wall-and-casting]]). *Why:* the owner's request. The client hides the aim and refuses the click, and the server, which decides casts, checks the same area, so a changed client cannot cast there. *Instead of:* a check only in the client; or an invisible no-cast part, which the spells' raycasts and the aim would have to skip.
- **2026-12-08 — The lobby's cast area follows the training ground's size.** Its radius is the lawn's (17.3) times the yard's scale, now 1.256: 21.7 ([[training-ground]]). *Why:* the owner scaled the yard up, and the area where spells work had kept the old size. The map script writes both from the same constants. *Instead of:* a radius typed in by hand, which drifted the first time the yard changed.
- **2026-12-09 — Each behavior gets the marker its data calls for.** A behavior with a range or a length (Projectile, Barrage, Wave, Orb, Beam) shows the crosshair, red over an enemy within that reach plus 2, with no cast flash; Burst, Vortex, Meteor and Rain keep the circle at the landing spot; Nova's circle lies round the caster. *Why:* the aim knew only Projectile and gave every other behavior the circle, sized by a radius that Barrage, Wave and Beam do not have: with one of them selected where spells work, the aim raised an error on every frame, and the frame loop stopped before the music and the tutorial's arrows. Nova's and Orb's circles also showed at the cursor, where neither lands. Claude's ruling (ruling R28). *Instead of:* bespoke markers (a cone for Barrage, a lane for Wave, a line for Beam), which stay an open question ([[open-questions]]).

- **2026-12-10 — Use the casting boundary for the staff stance.** *Why:* stepping into the training circle or a mission is already the point at which the player can fight. Reaching forward on casts from that stance keeps the pommel clear. *Instead of:* another control or waiting until after the first shot.
- **2026-12-10 — Ten distinct element ground ornaments rendered cleanly above all floor heights.** Replaced the single recoloured ground circle decal at hardcoded `y = 0.09` with 10 bespoke geometric & runic element ornaments (`tools/vfx/build_element_circles.py`, `Fire` through `Arcane`) + a counter-rotating orbital halo rendered as self-luminous `SurfaceGui`s (`AlwaysOnTop = false`, `LightInfluence = 0`), positioned dynamically via `GroundSurface.luau` (multi-point raycast over `Map.Ground` + `Terrain`, capped at `+1.6` studs above centre). *Why:* owner asked for distinct ground ornament patterns per element (not just recolours) and reported circles clipping under solid paths and stone plazas that sit slightly above grass (`y = 0.14..0.38`). *Instead of:* reusing one generic rune circle or raising a fixed `GROUND_Y` that would float awkwardly over flat grass.

## Related

[[hud-and-spellbook]] · [[effects-and-audio]] · [[mana-and-cooldowns]]
