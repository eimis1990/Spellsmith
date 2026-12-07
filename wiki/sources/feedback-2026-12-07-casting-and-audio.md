---
type: source
tags: [combat, effects, ui, workflow]
aliases: [Casting animations request, Aim markers request, Audio request, fal.ai sound links]
updated: 2026-12-07
reviewed: true
---
# Feedback: casting gestures, aim markers and generated audio, 2026-12-07

The owner asked for hand gestures when casting, a marker showing where each spell will land, and sound effects and music made with fal.ai, with the two fal.ai model links to be kept in the wiki. Stored unchanged at `raw/2026-12-07-feedback-casting-and-audio.md`.

## Current design

**What the owner asked for**

- Spell-casting animations: the character uses its hands to make a different kind of gesture for different spells.
- Magic circles on the ground where each spell is going to land.
- For shooting spells, a crosshair: white, turning red on an enemy.
- Sound effects, plus background music for the lobby and another track for Mission 1, generated with fal.ai's sonilo models, and both model links kept in the wiki for next time.

**What changed because of it**

| Request | Change | Page |
|---|---|---|
| Gestures per spell | Built: the behavior moves the wand arm (flick, raise and slam, stir) and the element the off hand (fist, open palm, raised arm); blended over walking | [[combat-and-controls]] |
| Ground circles | Built for Burst and Vortex: a magic circle in the element's colors, as wide as the area, at the spot the server will use | [[combat-and-controls]] |
| Crosshair | Built for Projectile: replaces the cursor, white, red over an enemy within range | [[combat-and-controls]] |
| Sound effects | Built: 23 generated sounds, spell sounds in one version per element, in one uploaded sheet | [[audio]], [[effects-and-audio]] |
| Music | Built: a lobby track and a Mission 1 track, looped, crossfaded by where the player is | [[audio]] |
| Keep the fal.ai links | On [[audio]], with how to use both models | [[audio]] |

## Decisions

- **2026-12-07 — Ingested.** The resulting decisions are on [[combat-and-controls]], [[effects-and-audio]] and [[audio]].

## Related

[[audio]] · [[combat-and-controls]] · [[effects-and-audio]] · [[open-questions]]
