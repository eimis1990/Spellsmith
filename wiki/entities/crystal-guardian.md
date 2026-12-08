---
type: entity
tags: [enemies, balance]
aliases: [Crystal Guardian, Boss, Mini boss]
updated: 2026-12-08
reviewed: true
---
# Crystal Guardian

The mini boss. A large crystal in the Guardian clearing at the end of [[mission-1-forest-path]], in front of the end gate, with a fixed three-step attack cycle that players learn and dodge.

## Current design

Code: `Types.Guardian` and `bossAttack` in `EnemyService.luau`. Shared rules: [[enemy-behavior]].

`buildGuardian` stacks a rectangular violet glass core on a dark purple slate cube. A glowing pink sphere sits inside the core, with a cyan block crown above it. Four long cyan bars tilt away from the core, one on each side. All the pieces move together. The Guardian has no face or limbs.

The owner selected the crystal crab for the Blender model. It has six walking legs, a pink heart and three broad blue spines rising from the amethyst shell. The centre spine extends 3.46 design studs from base to tip vertically. Pink gem eyes under carved brows have separate sockets, irises, pupils and catchlights. An oversized pincer is raised in the slam pose. Both pincer jaws and each leg segment have pivots. The Blender library and individual model export are recorded in [[forest-path-enemy-models-2026-12-08]].

| Stat | Value |
|---|---|
| Health | 1500 |
| Speed | 5 |
| Aggro radius | 44 (the clearing, home at (0, -452)) |
| Time between attacks | 3.2 s |
| XP | 200 |
| Coins | 100 ([[progression]]) |
| Respawn | None: it spawns once for a mission run ([[missions]]) |
| Body radius | 5 |
| Crowd control | Durations × 0.25; cannot be pulled |

**Attack cycle** (repeats in this order)

| Step | Attack |
|---|---|
| 1. Slam | Warning circle of radius 16 around itself for 1.2 s, then 30 damage |
| 2. Crystal rain | For each player in the clearing: a circle of radius 7 on the player (1.0 s, 22 damage) and two circles of radius 6 scattered up to 14 studs away (1.3 s, 22 damage) |
| 3. Summon | Two [[green-slime]] minions 11 studs away. With 4 minions already alive it slams instead |

Between attacks it walks toward the nearest player and stops within 9 studs. A boss health bar appears on the HUD within 80 studs ([[hud-and-spellbook]]). Its death shows a large blast and plays the unlock sound.

- **The mission's goal.** Defeating the Guardian completes [[mission-1-forest-path]]: 2.5 s later the completion view opens, with a bonus of 150 coins the first time and 50 after, on top of the Guardian's own 100 coins and 200 XP ([[missions]], [[progression]]).
- If a player on the run dies while it still stands, it is back at full health when they return.

## Decisions

- **2026-12-07 — A fixed, repeating cycle.** *Why:* the brief asks for predictable patterns players can dodge.
- **2026-12-07 — Health 1500.** Raised from an initial 1200 so the fight lasts roughly half a minute against a rotation of spells. First guess.
- **2026-12-07 — Quarter crowd-control duration, cannot be pulled.** *Why:* prevents stun-locking ([[status-effects]]).
- **2026-12-07 — At most four minions alive.** *Why:* keeps the fight readable and the enemy count bounded.
- **2026-12-08 — Give the Guardian a creature silhouette.** Make its attention and ability to strike visible in its resting pose. The exact creature form was left open. Superseded on 2026-12-08 by the crystal crab selection below. *Why:* The first upright crystal concept looked like a standing rock to the owner. *Instead of:* A central gemstone on a pedestal with a floating crown and four orbiting shards. [[feedback-2026-12-08-forest-enemy-silhouettes]]
- **2026-12-08 — Build the crab Guardian.** Use the crab for the Forest Path Blender library. *Why:* the owner picked the crab after reviewing its raised pincer and the owl’s wing pose. *Instead of:* the crouching four-legged beast and the horned owl. [[forest-path-enemy-models-2026-12-08]]
- **2026-12-08 — Strengthen the shell crystals and give the eyes a gaze.** Build thicker blue spines and cut pink lenses with visible pupils. *Why:* The owner wanted stronger back spikes and nicer eyes. *Instead of:* Small cyan crests and plain pink stones. [[feedback-2026-12-08-slime-and-crab-models]]

## Open questions

- A possible reward beyond the coins, XP and mission completion bonus is still open. See [[open-questions]].

## Related

[[enemy-behavior]] · [[mission-1-forest-path]] · [[progression]] · [[armored-golem]]
