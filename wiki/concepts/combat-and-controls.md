---
type: concept
tags: [combat, ui]
aliases: [Combat, Controls, Aiming, Dash]
updated: 2026-12-07
reviewed: true
---
# Combat and controls

Third-person combat on normal Roblox movement and camera. Casting never locks movement.

## Current design

Code: `SpellsmithClient/init.client.luau` (input), `SpellEffectsController.luau` (feedback).

| Action | Desktop | Mobile |
|---|---|---|
| Move / jump | WASD / Space | Joystick / jump button |
| Cast | Left mouse | Gold cast button |
| Switch spell | 1–3, or click a slot | Tap a slot |
| Dash | Q | Dash button |
| Spellbook | B, the Spellbook button, or E at the forge | Spellbook button or forge prompt |

**Casting**

- Holding the cast input re-casts as soon as the cooldown ends.
- Desktop aims at the enemy or ground spot under the cursor; trees, leaves and props are ignored by the aim (spells still stop on trunks).
- Mobile aims along the camera and snaps to the enemy closest to that line, within about 37° and 75 studs; with no enemy it aims 40 studs ahead.
- The character turns to face the aim direction on each cast.
- Feedback is instant and local: arm thrust, flare at the wand tip, cast sound, hotbar cooldown. The spell itself appears when the server confirms.
- The wand is a cosmetic part welded to the hand. Its tip takes the color of the equipped element.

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

## Related

[[hud-and-spellbook]] · [[effects-and-audio]] · [[mana-and-cooldowns]]
