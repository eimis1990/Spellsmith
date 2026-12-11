---
type: source
tags: [combat, effects, ui]
aliases: [Shield feedback, Shield reference, Shield ability request]
updated: 2026-12-11
reviewed: true
---
# Feedback 2026-12-11: a shield ability

The owner's request for a second ability button beside the teleport, stored in `raw/2026-12-11-feedback-shield-ability.md`, with one reference image, `raw/2026-12-11-art-shield-reference.webp`, which is kept on the owner's PC only (git-ignored, as web art, following the owner's ruling on [[feedback-2026-12-11-magic-circles-and-portal]]).

## Current design

**What was asked**: a shield "as close to this look as possible", which takes 50% off all damage for 5 s, with a 10 s cooldown.

**What the reference shows**: a Roblox character inside a translucent light-blue bubble patterned with large hexagons, a glowing blue rim, a hexagon pattern on the floor under it, two flat blue shield plates floating at the bubble's left and right, and at the top of the screen a rounded blue bar with a white outline reading "SHIELD" and a number on its right. Green and yellow projectiles fly at it.

**What came of it**: the shield on [[combat-and-controls]]: a hexagon bubble with a glow core, a hexagon floor disc and two shield plates at the sides, a "SHIELD" bar at the top counting down its seconds, and a blue button beside Teleport. Its own textures are drawn by `tools/vfx/shield_textures.py`.

## Decisions

- **2026-12-11 — The reference stays out of the repo.** It is listed in `.gitignore`. *Why:* it looks like a video thumbnail found on the web, and the owner ruled the same day that such references stay off the public repo. *Instead of:* committing it with the other raw sources.

## Related

[[combat-and-controls]] · [[hud-and-spellbook]] · [[architecture]]
