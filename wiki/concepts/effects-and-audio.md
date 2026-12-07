---
type: concept
tags: [effects, spells]
aliases: [Effects, VFX, Audio, Sounds, Visual identity]
updated: 2026-12-07
reviewed: true
---
# Effects and audio

Effects are composed the same way spells are, so a player can read a spell's runes from how it looks: the behavior draws the shape, the element supplies color, particles and a flair, and the modifier adds its own layer.

## Current design

Code: `SpellEffectsController.luau` (client only). The server sends one `Fx` event per thing that happens ([[architecture]]).

**Behavior shapes**

| Behavior | Shape |
|---|---|
| Projectile | Glowing ball with a trail, a light and element particles; a pop on impact |
| Burst | Expanding sphere and ground shockwave, a light flash, the element's flair |
| Vortex | Ground disc, four flat spiral arms and three upright wisps on a spinning hub, the element's flair on every tick |

**Element identity**

| Element | Colors | Particles | Flair on area effects | Vortex spin |
|---|---|---|---|---|
| Fire | Orange to red | Rising flames | Ring of flame bursts | 5.5 rad/s |
| Frost | Blue to white | Falling sparkles | Ice shards rising from the ground, shatter sound | 3.5 rad/s |
| Lightning | Purple to pale | Fast sparks | Three bolts from the sky, zap sound | 9 rad/s |

**Modifier layers**

- Chain: jagged arcs in the element's color from the first target through each jump.
- Echo: the burst drawn again, slightly smaller and higher pitched.

**Feedback**

- Damage numbers in the element's color, sized by damage and by screen height; burn ticks are small; resisted hits are grey and say "resist".
- Hit enemies flash white.
- Camera shake on bursts, enemy slams and taking damage, scaled by distance.
- Enemy area attacks show a red warning disc ([[enemy-behavior]]).

**Audio**

All sounds are placeholders that ship with the Roblox client, re-pitched per element (Fire 0.9, Frost 1.3, Lightning 1.7): cast, impact, explosion, vortex, zap, shatter, enemy death, slam, unlock, UI click, equip, deny, dash, hurt.

Every temporary object is removed automatically after its effect. A playtest confirmed none are left behind.

## Decisions

- **2026-12-07 — Effects mirror the rune structure.** *Why:* the brief wants players to recognise which runes contribute to a spell. *Instead of:* one hand-made effect per spell.
- **2026-12-07 — Built-in sounds as placeholders.** *Why:* they always load and need no asset permissions. To be replaced with real audio.
- **2026-12-07 — Vortex ribbons reworked.** The first version used six upright trails that merged into a solid, blown-out wall. Now flat spiral arms plus wisps, with trail length tied to spin speed and low glow.
- **2026-12-07 — Hurt flash toned down.** The first version tinted the whole screen pink during sustained damage.
- **2026-12-07 — All effects are client-side.** *Why:* the server stays cheap and each client can render at its own pace.

## Open questions

- Audio could not be judged by ear during the build; only that the files load. See [[open-questions]].

## Related

[[spell-system]] · [[elements]] · [[behaviors]] · [[modifiers]] · [[combat-and-controls]]
