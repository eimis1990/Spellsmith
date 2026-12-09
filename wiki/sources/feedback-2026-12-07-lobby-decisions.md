---
type: source
tags: [map, progression, spells, ui, workflow]
aliases: [Lobby decisions, Owner's lobby calls, Wand design, Spell charges, Mission map request, Stud texture request]
updated: 2026-12-09
reviewed: true
---
# Feedback: the lobby plan's open calls, wands, and "build the lobby", 2026-12-07

The owner's answers to the five calls left open on the [[lobby-layout-plan]] (solo or party, the mission list, the Spells Market, wands, glow), and the go-ahead to build the lobby with the new gate asset and a stud texture. Stored unchanged at `raw/2026-12-07-feedback-lobby-decisions.md`.

## Current design

**What the owner said**

- **Solo for now.** Up to about 20 players share a lobby, but each goes into their own missions to progress. Party maps, to play with friends, may come later.
- **The mission list is a progression map**: a circular web with the lobby in the centre and a spiral of missions going out from it. Each mission is a square image of its map with its number above; a locked mission has a dark overlay and a lock icon in the centre. The mission images will be generated later.
- **Spells Market**: unsure, and asked for an opinion. Their idea: spells are bought or unlocked as missions progress, and the forge is where the player decides how to use them.
- **Wands**, like the wooden wands in Harry Potter, cast the spells. Every player starts with 2 wands; more come later. Each wand has 4 spell slots holding forged spells, and only those four at a time: to use other spells the player forges again. Each spell (for example fireball, or lightning) has a count: 5 fireball means fireball can be forged 5 times. Forging is not infinite; spells are bought to forge again. So wands act as presets of spells.
- **Glow** only in the pink diamonds (the crystals); no other glow.
- **Build the lobby now**, using the new gate asset and as many of the other assets as possible to reach the reference look, and add a stud texture as in the reference image.

**What changed because of it**

| Feedback | Change | Page |
|---|---|---|
| Solo runs | Decided: each player's mission run is a server of their own; the lobby holds up to about 20 | [[level-structure]], [[lobby-layout-plan]] |
| Mission list as a spiral map | Decided, not built: the window the portal opens | [[hud-and-spellbook]] |
| Spells Market | A proposal written up for the owner: the market sells spell charges, mission progress widens what it stocks, and the forge at its counter writes spells into wands. Settled differently on 2026-12-08: it sells runes and ready spells for good, opened by level, and the forge opens from the HUD ([[feedback-2026-12-08-spells-market]]) | [[spells-market]], [[progression]] |
| Wands and spell counts | Decided, not built: 2 wands of 4 slots, forging uses one charge of the spell, charges are bought. The slots were settled on 2026-12-08 by the wands and staffs ([[equipment]]); the charges were dropped on 2026-12-08 for purchases kept for good | [[spell-system]], [[progression]] |
| Glow only in the pink crystals | In the lobby every other Neon part is matt and there are no lights | [[lobby]], [[art-style]] |
| Build the lobby with the gate asset | Built: the gate on a dais at the back, the two market stalls, the spawn circle, the practice ring, new box-kit pieces | [[lobby]], [[mission-gate]], [[asset-kit]] |
| Stud texture | A "Studs" MaterialVariant on every piece, Lantern Court and box kit, in the lobby and Mission 1 | [[art-style]], [[asset-kit]] |

## Decisions

- **2026-12-07 — The feedback is kept verbatim in raw/.** *Why:* it settles four of the lobby plan's five open calls and is the reason for the lobby build and the stud texture.

## Related

[[lobby]] · [[lobby-layout-plan]] · [[level-structure]] · [[hud-and-spellbook]] · [[spell-system]] · [[progression]] · [[art-style]] · [[asset-kit]] · [[mission-gate]] · [[art-reference-lobby-2026-12-07]]
