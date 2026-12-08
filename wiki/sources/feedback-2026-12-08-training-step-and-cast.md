---
type: source
tags: [progression, combat, effects, ui]
aliases: [Training step and cast animation request]
updated: 2026-12-08
reviewed: true
---
# A training step in the tutorial, and a one-handed cast from the wand's tip

The owner asked for two things; their message is in `raw/2026-12-08-feedback-training-step-and-cast.md`.

## Current design

| Request | Outcome | Page |
|---|---|---|
| After buying the wand, be led to the training ground to learn to shoot: easy, 5 or 10 shots that hit the dummy bring level 2, then the arrows lead to Mission 1 | A `train` step between the wand and the portal: five hits, 12 XP each, level 2 | [[onboarding]], [[progression]], [[training-dummy]] |
| A nice cast animation; the first fireball needs one hand only, a wave of it | Projectile is cast with the wand hand alone: a thrust at the target, then an upward flourish | [[combat-and-controls]] |
| The fireball must leave the wand's front tip, where the diamond is, not from outside the body | The ball appears at the wand's tip and eases onto its flight line | [[combat-and-controls]], [[effects-and-audio]] |

## Decisions

- **2026-12-08 — Projectile casts are one-handed, for every element.** *Why:* the owner: "the first fireball shot doesn't required two hands so it should be a wave of single hand". The off-hand poses stay for Burst and Vortex. *Instead of:* the element's off-hand pose on every cast.
- **2026-12-08 — The thrust comes first, the flourish after.** *Why:* the spell is cast the moment the player clicks, so the wand must already point at the target when the ball appears; a wind-up before the throw would leave the ball appearing behind the shoulder. Claude's call. *Instead of:* the old draw-back-then-flick.
- **2026-12-08 — Only what is drawn leaves the tip.** The server's projectile still flies its flat line from in front of the body; the ball on screen starts at the tip and joins that line within 14 studs. *Why:* hits are decided on the server, where the gesture does not exist. *Instead of:* moving the server's origin to a wand tip it cannot see.

## Related

[[onboarding]] · [[combat-and-controls]] · [[effects-and-audio]] · [[progression]]
