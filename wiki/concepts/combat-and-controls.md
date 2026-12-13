---
type: concept
tags: [combat, ui]
aliases: [Combat, Controls, Aiming, Shield, Teleport, Blink, Dash, Afterimage, Casting gestures, Aim circle, Crosshair, Target lock, Lock on, Auto target, Levitation, Levitate, Double jump]
updated: 2026-12-13
reviewed: true
---
# Combat and controls

Third-person combat on normal Roblox movement and camera. Casting never locks movement.

## Current design

Code: `SpellsmithClient/init.client.luau` (input), `SpellEffectsController.luau` (feedback), `CastGestures.luau` (casting gestures and held poses), `AimIndicator.luau` (aim circle and crosshair), `Levitation.luau` (levitation, since 2026-12-13), `ReplicatedStorage/Spellsmith/CastZones.luau` (where casting works).

| Action | Desktop | Mobile |
|---|---|---|
| Move / jump | WASD / Space | Joystick / jump button |
| Cast | Left mouse (at the cursor), or F (at the locked target) | Gold cast button (at the locked target) |
| Lock a target (since 2026-12-12) | Click an enemy; a click on anything else lets go | Tap an enemy |
| Switch spell | 1–4, or click a slot; 4 only with a staff in hand (in the Spell Forge, the keys pick the slot Create & Equip saves to) | Tap a slot |
| Swap the item in hand | R, or the Swap button by the hotbar, once two are carried ([[equipment]]) | Swap button |
| Teleport (the dash until 2026-12-11) | Q, or the violet round button | The violet round button, above the jump button |
| Shield | G (F until 2026-12-12), or the blue round button left of Teleport | The blue round button, above and left of Teleport |
| Levitate (with a [[wizard-capes|wizard cape]] on, since 2026-12-13) | Space twice within 0.4 s (a gamepad's A too) | Roblox's jump button twice |
| Put on or take off a cape | E at its stand on the lobby's cape podium | Its prompt's button |
| Spellbook | B, the Spellbook button, or an empty slot, anywhere | Spellbook button, or an empty slot |
| Shops | E at the Wand Merchant (Wands & Staffs) or the Spell Merchant (Spells Market) | Their prompt's button |

**Casting**

- Spells work everywhere except in the [[lobby]], where they work only on the lawns of its four [[training-ground|training grounds]]: within 34.5 studs of a yard's centre in x and 22.5 in z, the yards centred at (−48.5, 64), (−127.5, 64), (−48.5, 128) and (−127.5, 128) (since 2026-12-12; from 2026-12-11 one square lawn, 22.5 either way of (−36.5, 64); before then a circle of 21.7 round (−39.8, 56.2)). Elsewhere in the lobby a click only shows the toast "Spells work only in the training ground" (at most every 1.5 s) with the deny sound, and the server ignores a cast sent from there and sends the mana back. Test Spell from the forge is not limited ([[hud-and-spellbook]]). `CastZones.canCast(position)`, shared by the client and the server, reads the area from attributes `studio/build_map.luau` sets on `Map.Lobby` (`NoCastMin` and `NoCastMax`, the box where casting is off, and each lawn's `CastCentre` and `CastHalf`, then `CastCentre2` and `CastHalf2` and so on); where the map has none, casting works everywhere.
- In the [[battle-arena]] (since 2026-12-12) spells work only inside its ring, within 130 studs of its centre; in the safe zone round it (to 222) a click shows "Spells work only inside the arena's ring" and the server ignores the cast (`CastZones.canCast`, `CastZones.refusal`). There, other wizards are targets: the desktop cursor rests on them and touch aim assist snaps to them as to enemies, and a Light spell's daze stops a player's casting for a moment ("Dazed! You cannot cast for a moment", the `Dazed` attribute, refused by the server too).
- Casting needs a wand or staff in hand. A new player has none until they buy one ([[onboarding]]): a click on the training ground then only says "Buy your first wand at Wands & Staffs".
- While a loading screen or a mission's cinematic has the screen, the game takes no casts, slot keys, teleport or swap, and the character does not move ([[missions]]).
- Holding the cast input re-casts as soon as the cooldown ends.
- With a target locked (below), F, a click on the target and the Cast button aim at it wherever it moves.
- Otherwise desktop aims at the enemy or ground spot under the cursor; trees, leaves and props are ignored by the aim (spells still stop on trunks).
- Otherwise mobile aims along the camera and snaps to the enemy closest to that line, within about 37° and 75 studs; with no enemy it aims 40 studs ahead.

**Target lock** (since 2026-12-12, `TargetLock.luau`; [[feedback-2026-12-12-target-lock]], [[feedback-2026-12-13-target-lock-first-shot]])

| | Desktop | Touch |
|---|---|---|
| Lock on | A click on an enemy (in the Battle Arena also another wizard): it is locked and the spell in hand is cast at it (since 2026-12-13; the first click only locked before); held, it keeps casting | A tap on one: a touch shorter than 0.4 s that moved under 12 px and was not on a button; it is locked and the spell in hand cast at it |
| What counts as on it | Under the cursor (a ray that passes through walls; an aura disc is not hit), or its body's outline on screen within 10 px | Within 36 px |
| Cast at it | F (held, it re-casts as the cooldown allows), or a click on it | The Cast button, or a tap on it |
| Switch | A click on another | A tap on another |
| Let go | A click on anything else, which casts at the cursor as before | Nothing but the rules below: a tap elsewhere changes nothing, so the thumbstick and the camera never drop it |

- It lets go by itself when the target falls (its `HP` attribute reaches 0, or a wizard's health), is removed, or is more than `Config.TargetLockRange` (150 studs) from the player, and when a loading screen covers the game. Only living ones within that range can be picked.
- The locked one has a red reticle, the aim crosshair's ring, turning round its middle at 70° a second: 1.3 times its body (an enemy's root part, which `EnemyService` sizes to the body; a wizard counts as 5 studs) plus 20 px, so a far one stays easy to see (a Frost Slime's is 5.2 studs, a golem's 10.4, the Crystal Guardian's 18.2). It shows through walls but never over the player: while the target is farther from the camera than the player, the reticle hangs on an invisible part of its own placed along the line of sight just behind the player, depth-tested, its studs scaled down to look the same, as the guide's hovering arrow is ([[onboarding]]). Only the player who locked sees it. Until 2026-12-13 it was sized from the whole model, whose aura disc (a slowing enemy's, 24 studs across for a Frost Slime) blew it up to its 48-stud cap, and a gold `Highlight` outlined the model, aura disc included, drawn over the player. The aim indicator follows the lock: its circle lies at the target, and on touch the crosshair sits on it.
- The server is unchanged: the client sends the target's position as the aim point, as a click on it always did.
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
| Burst, Vortex, Meteor, Rain | A magic circle on the ground where the spell will land | As wide as the area (Burst 20 studs, Vortex 24, Meteor 18, Rain 20, or a ready spell's own radius), in the element's colors: the element's own of the ten [[magic-circles]] (since 2026-12-11), its outer rune ring and inner sigil turning against each other, with sparkles and small rune motes rising from its rim. The spot is worked out as the server does it, so past `Config.MaxCastRange` (60) the circle stops at the range limit. It dims while the spell cools down or the cursor is past range, and flashes outward when cast |
| Nova | The magic circle round the caster, on the ground under them | As wide as the ring (24 studs; Absolute Zero 32), following the caster. It dims while the spell cools down and flashes outward round the caster when cast |
| Projectile, Barrage, Wave, Orb, Beam (a behavior with a range or a length) | A crosshair in place of the mouse cursor | White; red and 18% larger over an enemy within the spell's reach plus 2 studs: its range (Projectile 95, Barrage 70, Orb 48) or its length (Wave 42, Beam 45; Thornstorm 50, Void Lance 60). Faded while the spell cools down. 40 px at a 720 px screen height, scaled 0.7–1.6 with the screen. No flash on the cast |

Which marker a spell gets follows from its behavior's data in `AimIndicator.luau`: a range or a length means the crosshair; otherwise the circle, round the caster for Nova. On touch screens both sit where the aim assist points. The crosshair image is made by `tools/vfx/aim_textures.py` (which also made the first circle, generated with fal.ai, on 2026-12-07); the circles since 2026-12-11 are the [[magic-circles]], drawn by `tools/vfx/magic_circles.py` and shown by `MagicCircles.luau`. Their working files are in the git-ignored `assets/vfx/`.

**Teleport** (`Teleport.luau`, since 2026-12-11; numbers in `Config.luau`)

| Step | What happens | Numbers |
|---|---|---|
| Rise | The wizard lifts off the ground, arms hanging down and held a little out from the sides, palms out, leaning back slightly (`CastGestures`' "Teleport" pose), with a violet puff and the old whoosh | rises 1.6 studs (`TeleportLift`) in 0.22 s (`TeleportRise`) |
| Vanish | A dark silhouette of the character in that pose stays where they were: copies of its visible parts without textures, faces or clothes, all near-black violet (28, 16, 44) and 40% see-through | 3 s (`AfterimageTime`), fading over the last 0.8 |
| Appear | The wizard is moved up to 22 studs ahead, the way they face (`TeleportDistance`; the dash went about 12.6), at the same height over the new floor, with a violet puff | held there 0.14 s (`TeleportHover`), then drops |
| The feel (the teleporting player only) | The camera glides from the old spot to the new one instead of cutting: a render step right after the camera script moves it back by the rest of the way, easing out. The view widens and springs back, a blur and a violet wash pulse over the screen and clear, and a higher whoosh plays at the landing | glide 0.24 s; field of view 70 to 86 in 0.07 s and back in 0.4; blur 18 to 0 in 0.32 s; wash 0.4 s |
| Cooldown | | 1.2 s (`TeleportCooldown`), on the button |

The way is checked before anything moves. A sphere cast (radius 1.3) along it stops at anything solid that raycasts see, stepping back 0.5. The invisible walls (parts in folders named `Bounds`: the lobby's, Mission1B's and Mission2's) and a boss gate's parts that block without being seen by raycasts are tested box by box. The landing needs a floor no more than 4 studs above the start's, else the jump is shortened 2 studs at a time. Under 3 studs of room, nothing happens and the toast says "No room to teleport". It moves only the player's own character, whose position Roblox replicates. As it rises the client sends the `Teleport` remote; the server checks it (at most one per 0.9 s, starting within 30 studs of where it sees the character, reaching no further than 26 studs) and passes it on to every other client, which plays the rise pose, both puffs and the afterimage for that player (`Teleport.remote`). The afterimage is laid out from the character's parts relative to its root at the start point, so it stands where the teleport began even when the character has already moved on that screen. It gives no invulnerability; dodging means leaving the warning circle ([[enemy-behavior]]).

**Shield** (since 2026-12-11; numbers in `Config.luau`; [[feedback-2026-12-11-shield-ability]])

| | |
|---|---|
| Effect | Every enemy hit on the player is halved (`ShieldReduction` 0.5), on top of the item's defense: `ProgressionService.defense`, which both of `EnemyService`'s hits on players use |
| Duration | 5 s (`ShieldDuration`) |
| Cooldown | 10 s from raising it (`ShieldCooldown`), so it can be up half the time; the button fades and fills back over it |
| How it is raised | G (F until 2026-12-12) or the button sends the `Shield` remote; the server raises it only if 9.75 s have passed since the last one and the character is alive, and sets the player's `ShieldUntil` attribute (server time). Damage and every client's drawing read that attribute |
| Look (`ShieldEffects.luau`, every client, for every shielded player) | A bubble 9.5 across round the wizard: the `hex_shell` hexagon texture on the six faces of an invisible ball (about 6 hexagons across, light blue, 30% see-through) over a neon blue glow (84% see-through), turning slowly; a disc of hexagons with a bright rim on the ground under it; two blue shield plates floating at its left and right as each camera sees it, bobbing; sparkles on its skin. It grows in with a little overshoot in 0.22 s with a chime, and pops (swells 15% and fades, throwing sparkles) with a pop when it ends |
| HUD (the shielded player) | A rounded blue bar with a white outline at the top of the screen, as on the reference: a shield, "SHIELD" and the seconds left, its fill draining. On phones (since 2026-12-12) a slim line, 240 × 20 px with only the emblem and the fill, level with the top of Roblox's buttons and narrowed to stay clear of them; elsewhere 380 × 42 under the top bar. Below the Battle Arena's slots when they show (until 2026-12-12 also below the tutorial banner, now gone) ([[hud-and-spellbook]]) |

Textures: `tools/vfx/shield_textures.py` draws the hexagon shell, the shield emblem and the hexagon floor into `assets/vfx/out/shield/`; the button was drawn with the Teleport one by `tools/vfx/ability_buttons.py` and replaced the same evening by a generated pair ([[hud-and-spellbook]], [[gui-art]]); uploaded 2026-12-11.

**Checked in Studio playtests on 2026-12-11**: F raised the shield (the server set `ShieldUntil`); a second request straight after was ignored; held for a minute for screenshots (a test-only attribute), seen from behind and the front with the bar and both buttons; the damage share was 0.50 with the shield and 1.00 without; when it ran out it popped and left nothing behind; no errors from the game's scripts. The ForceField material, tried first for the shell, washed out in daylight; plates placed in world space swung in front of the wizard. Not checked: a real enemy hit while shielded, the shield seen by a second player, phones.

**Checked in Studio playtests on 2026-12-11**, after the afterimage was shared and the feel added: the server received the `Teleport` claim with the right start and landing; `Teleport.remote`, run on the client with a start point 10 studs off, laid the see-through silhouette there (captured); the camera, sampled each frame, glided from z 72.3 through 60.8 and 55.8 to 54.6 in 0.2 s while the view widened to 86 and the blur cleared; no errors. A second player's screen was not tried: Studio's playtest through the MCP runs one player. Earlier the same day: from the spawn facing the gate the wizard moved 21.5 studs; facing back, again, leaving the silhouette (captured); facing the south wall from 16 studs away the jump stopped at 2.7 studs from the wall's line; no errors from the game's scripts. Not checked: the rise and pose by eye at full speed, on a phone (the round button), next to the Mission 1 barriers, two players.

**Levitation** (`Levitation.luau`, since 2026-12-13; numbers in `Config.luau`; [[feedback-2026-12-13-wizard-capes-and-levitation]])

| | |
|---|---|
| Who | A player wearing a [[wizard-capes|wizard cape]] (their `Cape` attribute and the cape on their character). Without one, a double press of Jump is only a jump |
| Start | A second press of Jump within 0.4 s of the first (`LevitateDoubleTap`): Space or a gamepad's A on desktop (not while typing), Roblox's own jump button on touch. Not while seated, swimming, climbing, fallen or dead, or while a loading screen, cinematic or item reveal has the screen |
| Rise | To 7.5 studs from the floor they last stood on to their feet (`LevitateHeight`; under the lobby wall's 9.8, a little over a jump's 7.2), never more than that over where they are when it starts (so a fall off a ledge is caught, not reversed); up at no more than 14 studs a second (`LevitateRise`): about 0.3 s from a jump |
| Float | The cape's `float`: 4 s (tier I) to 8 s (tier X) ([[wizard-capes]]), bobbing 0.22 up and down at 0.55 a second. They move the way they steer, at their walking speed times the cape's `speed` (×1.0 to ×1.5; a slow still slows them), turning as they go. Floating onto something higher counts as landing and ends it |
| End | They sink at 10 studs a second (`LevitateSink`) until they touch the floor (at most 3 s): about 0.75 s from full height |
| Again | Once a jump: they must land before the next. The cape's `cooldown` from one lift-off to the next: 9 s (tier I) to 5 s (tier X). Too soon, a toast says "Levitation is recharging" or "Land first to levitate again", at most every 2 s |
| Look (every client, for every levitating wizard) | The held Levitate pose: upright, arms out low to the sides with the palms down, the right knee drawn up, toes pointed, breathing with the bob (`CastGestures`' held pose: a cast plays over it). A magic circle in the cape's design and colours under the feet, 5.5 across, turning fast, sparkles falling from it; a flash of the circle at lift-off. The cape billows and its glow brightens ([[wizard-capes]]) |
| Sound | A low whoosh and a high chime at lift-off; a soft pop on landing |
| Cut short | A teleport ends it (Q starts with that), and so do a loading screen, a death and a new character; the client then tells the server, which ends it for everyone else too |

The wearer's own client moves the character, since Roblox gives each client its character's physics: a `LinearVelocity` on the root sets its whole velocity (its force 6 times the character's weight): upwards towards the float's height, and level the way the Humanoid's `MoveDirection` points at its `WalkSpeed` times the cape's speed (until 2026-12-13 it held only the vertical speed and the Humanoid's own air control walked it about). As it lifts off the client sends the `Levitate` remote; the server sets the player's `LevitateUntil` attribute (server time) to the cape's float if they wear a cape, are alive and its cooldown less 0.3 s has passed since their last one, and every other client draws it from that attribute. A trail in the cape's colours follows the wearer while afloat ([[wizard-capes]]). The server cannot stop a changed client from floating, as with any character movement.

**Checked in Studio playtests on 2026-12-13** (desktop, one player, a throwaway save key): a double press of Space lifted the wearer's feet to 7.5 studs within 0.3 s; they bobbed between 7.32 and 7.67 for 5 s, walked forward in the air with W, sank at 10 studs a second and landed after about 0.75 s; the server set `LevitateUntil` 5 s ahead; recorded, the pose, the circle, the sparkles and the cape billowing back. Without a cape the double press was only a jump; a double press 1.6 s after landing (7.2 s after lift-off) did not lift. Not checked: touch's jump button, a gamepad, another player watching, missions and the Battle Arena, a ceiling over the float, the toasts on screen.

**Feel**

Floating damage numbers (each player sees only their own), a white flash and a small knockback on hit enemies, camera shake on the caster's own spells' landings by their tier, on enemy slams and when hurt, a recoil of the view on the caster's own casts, a red screen flash when hurt. From tier 4 the screen reacts to a landing; a tier 5 spell (an ultimate) holds its caster still for its 0.75 s invoke, protected from enemies, while their camera plays its cinematic, which any key, click or tap skips. See [[spell-tiers]] and [[effects-and-audio]].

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
- **2026-12-12 — Four cast areas in the lobby.** `CastZones` reads any number of lawns (`CastCentre`/`CastHalf`, `CastCentre2`/`CastHalf2`, …) and allows a cast on any of them. *Why:* the lobby has four training grounds since 2026-12-12 ([[training-ground]], [[feedback-2026-12-12-training-wing]]). *Instead of:* one area round all four, which would let players cast on the lane and between the yards.
- **2026-12-08 — The lobby's cast area follows the training ground's size.** Its radius is the lawn's (17.3) times the yard's scale, now 1.256: 21.7 ([[training-ground]]). *Why:* the owner scaled the yard up, and the area where spells work had kept the old size. The map script writes both from the same constants. *Instead of:* a radius typed in by hand, which drifted the first time the yard changed.
- **2026-12-09 — Each behavior gets the marker its data calls for.** A behavior with a range or a length (Projectile, Barrage, Wave, Orb, Beam) shows the crosshair, red over an enemy within that reach plus 2, with no cast flash; Burst, Vortex, Meteor and Rain keep the circle at the landing spot; Nova's circle lies round the caster. *Why:* the aim knew only Projectile and gave every other behavior the circle, sized by a radius that Barrage, Wave and Beam do not have: with one of them selected where spells work, the aim raised an error on every frame, and the frame loop stopped before the music and the tutorial's arrows. Nova's and Orb's circles also showed at the cursor, where neither lands. Claude's ruling (ruling R28). *Instead of:* bespoke markers (a cone for Barrage, a lane for Wave, a line for Beam), which stay an open question ([[open-questions]]).

- **2026-12-10 — Use the casting boundary for the staff stance.** *Why:* stepping into the training circle or a mission is already the point at which the player can fight. Reaching forward on casts from that stance keeps the pommel clear. *Instead of:* another control or waiting until after the first shot.
- **2026-12-11 — A teleport instead of the dash.** Rise with the arms down and out, vanish, reappear 22 studs ahead the way the wizard faces, leaving a dark silhouette for 3 s; the button keeps its picture for now. *Why:* the owner: "dash for wizard seems strange, let's make that to be teleportation ability" with this rise, pose, a longer reach and the afterimage. The way is checked against walls, including the invisible ones raycasts cannot see, so it can never be used to leave the lobby or a boss arena. *Instead of:* the dash (70 studs a second for 0.18 s in the movement direction). The silhouette is client-side only for now; other players do not see it.
- **2026-12-11 — Everyone sees the afterimage, and the teleport is felt.** A `Teleport` remote that the server checks and passes on; the camera glides forward with a blur, a violet wash and a widening of the view; the silhouette is 40% see-through. *Why:* the owner asked for the afterimage to be seen by other players, for the teleporting player to feel the jump, and for a lighter silhouette. The camera glide does not use the Humanoid's CameraOffset: tried first, the camera cut to the new spot and then jumped back a few studs. *Instead of:* a client-only afterimage, a cut, and a Highlight fill, which does not draw over see-through parts.
- **2026-12-11 — A shield: half damage for 5 s, every 10 s.** A second ability beside the teleport, decided by the server through a timestamp attribute that damage and every client's drawing read; the look follows the owner's reference. The 10 s cooldown counts from raising it. *Why:* the owner's request, with these numbers. *Instead of:* a cooldown that starts when the shield ends (a 15 s cycle), or a client-side shield, which a client could fake.
- **2026-12-12 — An ultimate holds its caster still and safe for its invoke.** 0.75 s (`Config.UltimateInvoke`), in which enemies' hits do nothing to them; the camera's cinematic goes on after it until its end or any input ([[spell-tiers]]). *Why:* a cinematic takes the camera away, and a caster who cannot see or move should not be hit; the hold is short enough not to cost the fight. *Instead of:* casting at once with no wind-up, or a longer hold for the whole cinematic.
- **2026-12-12 — No casting in the arena's safe zone; aim finds other wizards there.** *Why:* the safe zone must be safe, and nobody should hit from it ([[battle-arena]]). *Instead of:* casting anywhere in the arena.
- **2026-12-12 — A click or tap locks onto a target.** Casts then follow it until it falls, goes 150 studs away or another is picked; on desktop a click elsewhere lets go and casts at the cursor; on touch only another tap changes it. *Why:* the owner: "Targeting is not clear on mobile, can we make so we tap on our target and we're auto tracking it … once enemy is dead auto track is dismissed … This might be good to have for PC too" ([[feedback-2026-12-12-target-lock]]). A tap elsewhere does not let go on touch, because the thumbstick and camera are touched all the time. The first click on an enemy only locks, so picking a target never wastes mana. Claude's calls. *Instead of:* the touch aim assist alone (kept for casts with no lock). Superseded in part on 2026-12-13 by "Picking a target casts at it" below: the first click no longer only locks.
- **2026-12-12 — F casts at the target, G raises the shield.** *Why:* the owner: "change shield to be letter G and do fire on F, so basically once I have my target I can press F and it will fire currently selected spell". Held, F re-casts like a held click; with no lock it casts at the cursor. *Instead of:* F for the shield (2026-12-11).
- **2026-12-12 — On phones the shield bar is a slim line.** 240 × 20 px, the emblem and the fill only, level with the top of Roblox's buttons. *Why:* the owner: "too large, make it much more compact and top aligned with a roblox dark buttons … twice smaller in height, don't need to show timer, just show progress line". *Instead of:* the 380 × 42 bar with "SHIELD" and the seconds, kept on desktop.
- **2026-12-13 — Picking a target casts at it.** A click or tap on an enemy locks onto it and casts the spell in hand at it, on desktop and touch. *Why:* the owner: "Do a first shoot with a target set" ([[feedback-2026-12-13-target-lock-first-shot]]). *Instead of:* a first click that only locked, so picking never wasted mana (2026-12-12).
- **2026-12-13 — The lock's reticle fits the body and stays behind the player; no outline.** *Why:* the owner, with screenshots of a far Frost Slime locked in Mission 1: "got this scaled up target". The model's bounding box held the slime's 24-stud aura disc, and a `Highlight` cannot leave that disc out, so it went; the reticle is sized from the body, plus a few pixels for far ones, and drawn behind the player like the guide's arrow. *Instead of:* the bounding box, and the gold outline (2026-12-12).

- **2026-12-13 — A wizard cape gives levitation: a double press of Jump, 5 s afloat.** The owner's: "if player is with a cape on it can double click jump button and get in to the air in levitation like state for 5s but also can move in air" ([[feedback-2026-12-13-wizard-capes-and-levitation]]). Claude's numbers for what was left open: 7.5 studs over the floor left (above a jump, below the lobby wall), at most that over where it starts, once a jump and 8 s from one lift-off to the next, a 10 studs a second sink as it ends instead of a drop, and a teleport ends it. The client moves the character and the server only passes the news on through an attribute, as for the teleport and the shield. *Why:* without a landing rule and a cooldown, chained floats would be flight; held at a height, it clears gaps and lifts over enemies' reach but never over a wall. *Instead of:* a float that follows the ground under it (it would climb walls), or a fixed fall at the end (a hard drop from 7.5 studs).

- **2026-12-13 — Each cape floats its own way.** Float time, speed afloat and cooldown are the cape's (`Config.Capes`): 4 to 8 s, ×1.0 to ×1.5, 9 to 5 s. Speed comes from a full-velocity `LinearVelocity` steered by the Humanoid's move direction. *Why:* the owner: "some might allow to have faster floating and some a bit longer floating time" ([[feedback-2026-12-13-ten-capes]]); the Humanoid's air control could not be made faster without changing `WalkSpeed`, which the server sets for slows. *Instead of:* one levitation for every cape (`LevitateDuration` 5 s, `LevitateCooldown` 8 s, removed). Supersedes those numbers in "A wizard cape gives levitation" above.

## Related

[[hud-and-spellbook]] · [[effects-and-audio]] · [[mana-and-cooldowns]] · [[feedback-2026-12-12-target-lock]] · [[feedback-2026-12-13-target-lock-first-shot]] · [[wizard-capes]]
