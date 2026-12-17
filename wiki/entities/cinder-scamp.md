---
type: entity
tags: [enemies, balance, combat]
aliases: [Cinder Scamp, CinderScamp, Cinder Brute, CinderBrute, Inferno minions]
updated: 2026-12-17
reviewed: true
---
# Cinder Scamp (and the Cinder Brute)

The endless tower's Inferno minion (stages 31 to 39, and on the 40th beside the [[pyroclastic-djinn]]): a hunched imp 5.5 studs tall of black volcanic rock split by glowing lava seams, a flame crest, flaming ear tips and a flame-tipped tail, in a brown loincloth. Quick and relentless, it throws fire from range and leaps in with its claws. Its hulking kin, the **Cinder Brute**, is the same imp grown 1.65 times (9 studs): slow, heavy, a lava boulder thrower. The Brute is also one of the Crypt's three kinds ([[endless-tower]]).

## Current design

Code: `Types.CinderScamp` and `Types.CinderBrute` in `EnemyService.luau`, `Brains.CinderScamp` and `Brains.CinderBrute` in `EnemyBrains.luau`, `cinderScamp` in `EnemyAnimation.client.luau` (the Brute is posed by it too: its rig's `ArtKind`). The model, rig and materials: [[tower-enemies]]. Shared rules: [[enemy-behavior]]. First guesses, to be tuned ([[open-questions]]).

| Stat | Cinder Scamp | Cinder Brute |
|---|---|---|
| Health | 260 | 640 |
| Speed | 12 | 7.5 |
| Aggro / attack range | 46 / 26 | 46 / 28 |
| Attack cooldown | 1.9 s (its claws 1.52 s) | 2.6 s |
| XP / coins | 50 / 22 | 110 / 46 |
| Crowd control | full | durations × 0.5; cannot be pulled or pushed |
| Resists | Fire (takes 25 %): molten inside | Fire (25 %), Earth (50 %): a hulk of lava rock |
| Its attacks | Fire | Fire |
| Body | radius 2.2, root and collider 3.4 × 5.4 × 3.2 | radius 3.6, root 5.6 × 8.9 × 5.2 |

| Attack | What |
|---|---|
| Ember Claws (Scamp) | A player within 6.5: it coils with both claws raised for 0.45 s, then leaps in and rakes them down: a circle of 4.5 centred 3.5 studs in front, 18 damage, flames bursting |
| Firebolt (Scamp) | Within 26: the right claw back over its shoulder, then an overhand throw: a bolt of fire in a low arc (0.55 s to throw, 0.45 s flight) onto a circle of 4, 16 damage, leaving a patch of flame (radius 4) burning 2.5 s, 3 every 0.5 s |
| Magma Slam (Brute) | Within 10: both fists overhead for 1 s and down into a squat: a circle of 8.5 centred 6 in front, 38, the ground erupting in fire |
| Lava Lob (Brute) | Within 28: both arms heave a molten boulder back over its head, then fling it (0.9 s, a high 0.9 s arc) onto a circle of 6, 30, leaving a pool of lava (radius 6) burning 4 s, 4 a tick |

It closes in until it is 5 studs from its player (the Brute 8). **Motion**: a bouncing trot, its tail flicking from side to side, its chest core and flames brightening as it exerts itself; flames dance on its crest and tail tip and embers rise off its chest.

**In Mission 4** (since 2026-12-17): on the snowfield, in the caldera wing and guarding the second key with the Djinn ([[mission-4-map]]); the Cinder Brute in the hub and the caldera.

## Decisions

- **2026-12-16 — Two attacks each, one at range and one up close.** *Why:* the owner: "smaller enemies can have 2 attacks"; a thrower that also bites keeps a player moving at any distance. *Instead of:* a melee-only swarm.
- **2026-12-16 — The Cinder Brute is the Scamp grown, not a sixth model.** *Why:* the Inferno needed a heavy beside its swarm and the owner sent one minion for it; the same rig at 1.65 times reads as an older, bigger imp with its own slower, heavier attacks. *Instead of:* borrowing a Mission enemy that does not belong among fire imps.

## Related

[[tower-enemies]] · [[pyroclastic-djinn]] · [[endless-tower]] · [[enemy-behavior]] · [[feedback-2026-12-16-tower-to-sixty]] · [[mission-4-map]]
