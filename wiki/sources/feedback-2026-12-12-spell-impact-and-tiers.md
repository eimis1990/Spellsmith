---
type: source
tags: [spells, effects, combat]
aliases: [Spell impact feedback, Spell tiers request, Weak spells feedback, Ground destruction request]
updated: 2026-12-12
reviewed: true
---
# Feedback 2026-12-12: heavier spells and spell tiers

The owner's request that spells feel strong, stored unchanged in `raw/2026-12-12-feedback-spell-impact-and-tiers.md`. The effects looked good but the attacks felt weak. It asks for deeper sounds, broken ground, camera impact effects and five tiers of spells, and for research before building.

## Current design

**What was asked**

- New sound effects that are "deep and epic", the magic "mixed with real physics".
- For the strongest spells, ground that cracks or is destroyed, not only a mark projected on it. The owner suggested making it in headless Blender first.
- Camera shake at the impact, and a blur or a darker overlay round the screen for the moment of impact.
- Tiers 1 to 5. Tier 5 gets broken ground, camera shake and a short cutscene before the attack (2-3 s, "unless you think it's a bad idea"). Tier 4 gets the camera impact effects, but no broken ground and no cutscene.
- Research for the best results, and satisfaction in casting, not only in killing.

**Research done** (two research passes on 2026-12-12, sources in the session's reports):

- **Why impacts feel weak.** A weighty impact is layered: a transient, a body, a low end and a tail. The low end carries the weight, but phones and laptops cannot play a sub, so it needs harmonics at 150-400 Hz. The payoff should be louder than the wind-up.
- **What was wrong here.** All three sound sheets levelled every sound alike (−14 dBFS). The default Inverse roll-off with a 14-stud minimum also played a landing 30-60 studs from the camera 10-15 dB under the cast at the wand.
- **Sound models.** Sonilo v1.1, ElevenLabs sound effects v3 and Mirelo SFX 2.0 on fal.ai were tried on two prompts. ElevenLabs v3's impacts peaked in the first 0.15 s and decayed; sonilo's swelled in late.
- **Broken ground in Roblox.** Battlegrounds-style crater modules ring the impact with rocks that copy the hit surface's material and colour (Terrain's through `GetMaterialColor`). The rocks rise in 0.1-0.2 s, hold for a few seconds and sink. Debris does not collide with players, crack decals fade, and everything stays on each client. Terrain digging and EditableMesh are not worth it for short effects.
- **Camera.** Trauma shake follows Eiserloh's GDC 2016 talk: shake = trauma², Perlin noise, and in 3D rotation only. It adds field-of-view punches, local hit-stop on particles, and one impact frame at most per cast. Shake and flashes should have settings.
- **Ultimates in action games.** The cinematic plays only on the caster's camera, inside the attack's own wind-up. The caster is held and invulnerable, any input skips it, and the world is not paused.

**What came of it**: the spell tiers on [[spell-tiers]], the fourth sound sheet on [[audio]], and the client's new `CameraFX`, `GroundBreak` and `SpellImpact` modules ([[architecture]], [[effects-and-audio]]).

## Decisions

- **2026-12-12 — The cutscene is kept short and inside the spell's own time.** A tier 5 spell is invoked for 0.75 s and then cast. The cinematic covers the invoke and the spell's own wind-up (a meteor's fall, a beam's charge), from 1.75 s (Absolute Zero) to 2.9 s (Arcane Cataclysm). Any key or click skips it, and the caster is held and safe for the invoke only. *Why:* the owner asked for 2-3 s "unless you think it's a bad idea". The research found that cinematics which add time to every cast hurt combat flow, while a cinematic inside the attack's own wind-up costs nothing. Tier 5 cooldowns are 3.6-7.7 s. Claude's call. *Instead of:* a 2-3 s cutscene added before every tier 5 cast, or a cinematic only once in a while.

## Related

[[spell-tiers]] · [[audio]] · [[effects-and-audio]] · [[ready-spells]] · [[combat-and-controls]]
