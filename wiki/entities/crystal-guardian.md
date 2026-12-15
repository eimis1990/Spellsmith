---
type: entity
tags: [enemies, balance]
aliases: [Crystal Guardian, Boss, Mini boss]
updated: 2026-12-15
reviewed: true
---
# Crystal Guardian

The mini boss. A large crystal in the Guardian clearing at the end of [[mission-1-forest-path]], in front of the end gate, with a fixed three-step attack cycle that players learn and dodge.

## Current design

Code: `Types.Guardian` and `bossAttack` in `EnemyService.luau`. Shared rules: [[enemy-behavior]].

The Guardian is a six-legged amethyst crab with a pink heart, cut pink eyes under brows, two pincers of unequal size and three blue spines. The centre spine rises 3.46 studs above its base. Each eye has a separate socket, iris, pupil and catchlight. It scuttles on alternating groups of three legs. The high claw rises and strikes on the slam, the spines fan for crystal rain, and the claws open to summon moving fern slimes. See [[animated-forest-path-enemies-2026-12-08]].

| Stat | Value |
|---|---|
| Health | 1000 |
| Speed | 5 |
| Aggro radius | 44 (the clearing, home at (0, -452)) |
| Time between attacks | 3.2 s |
| XP | 200 |
| Coins | 100 ([[progression]]) |
| Respawn | None: it spawns once for a mission run ([[missions]]) |
| Body radius | 5 |
| Crowd control | Durations × 0.25; cannot be pulled |
| Frost damage taken | 50%, and it is never slowed ([[enemy-behavior]]) |

**Attack cycle** (repeats in this order)

| Step | Attack |
|---|---|
| 1. Slam | Warning circle of radius 16 around itself for 1.2 s, then 30 damage |
| 2. Crystal rain | For each player in the clearing: a circle of radius 7 on the player (1.0 s, 22 damage) and two circles of radius 6 scattered up to 14 studs away (1.3 s, 22 damage) |
| 3. Summon | Two [[green-slime]] minions 11 studs away. With 4 minions already alive it slams instead |

Between attacks it walks toward the nearest player and stops within 9 studs. A boss health bar appears on the HUD within 80 studs, with "Resists Frost" under it ([[hud-and-spellbook]]). Its death shows a large blast and plays the unlock sound.

- **The mission's goal.** Defeating the Guardian completes [[mission-1-forest-path]]: 2.5 s later the completion view opens, with a bonus of 150 coins the first time and 50 after, on top of the Guardian's own 100 coins and 200 XP ([[missions]], [[progression]]).
- If a player on the run dies while it still stands, it is back at full health when they return.

**In the endless tower** (since 2026-12-15): the boss of stage 10 of each lap; since the evening of 2026-12-15 it walks out of its lair, a big cave in its arena's west wall (mouth 18 × 30), as its three minions, the theme's first enemy, come out of the two caves on the east side, then makes for the middle; at the stage's strength (×1.27 at stage 10, ×1.57 at 20, ×1.87 at 30), owned by the player who entered; its summons are theirs and never take them past 8 enemies ([[endless-tower]]).

## Decisions

- **2026-12-07 — A fixed, repeating cycle.** *Why:* the brief asks for predictable patterns players can dodge.
- **2026-12-07 — Health 1500.** Raised from an initial 1200 so the fight lasts roughly half a minute against a rotation of spells. First guess. Superseded on 2026-12-08 by "Health 1000" below.
- **2026-12-07 — Quarter crowd-control duration, cannot be pulled.** *Why:* prevents stun-locking ([[status-effects]]).
- **2026-12-07 — At most four minions alive.** *Why:* keeps the fight readable and the enemy count bounded.
- **2026-12-08 — Give the Guardian a creature silhouette.** Make its attention and ability to strike visible in its resting pose. The exact creature form was left open. Superseded on 2026-12-08 by the crystal crab selection below. *Why:* The first upright crystal concept looked like a standing rock to the owner. *Instead of:* A central gemstone on a pedestal with a floating crown and four orbiting shards. [[feedback-2026-12-08-forest-enemy-silhouettes]]
- **2026-12-08 — Build the crab Guardian.** Use the crab for the Forest Path Blender library. *Why:* the owner picked the crab after reviewing its raised pincer and the owl’s wing pose. *Instead of:* the crouching four-legged beast and the horned owl. [[forest-path-enemy-models-2026-12-08]]
- **2026-12-08 — Strengthen the shell crystals and give the eyes a gaze.** Build thicker blue spines and cut pink lenses with visible pupils. *Why:* The owner wanted stronger back spikes and nicer eyes. *Instead of:* Small cyan crests and plain pink stones. [[feedback-2026-12-08-slime-and-crab-models]]
- **2026-12-08 — Health 1000.** *Why:* the owner asked whether the health suits a first mission, which "shouldn't be too hard to pass" ([[feedback-2026-12-08-enemy-health-and-resistances]]). Mana caps what a player deals at about 40 a second whatever they cast, so 1500 was 39 s of unbroken Fireballs, about a minute once the player dodges and clears the summoned slimes, and a death starts it again. 1000 is 26 s unbroken ([[enemy-behavior]]). *Instead of:* 1500, whose "half a minute" assumed more damage than mana allows.
- **2026-12-08 — Resists Frost.** Half damage and no slow. *Why:* crystal is as cold and hard as ice already, and its three spines are ice blue. It leaves Fire, which every player has, and Lightning, unlocked just before the fight, at full damage. *Instead of:* resisting Lightning, its own colour, which would have left the newest rune useless in the fight it arrives for.
- **2026-12-15 — It is the tower's boss of stage 10 of each lap.** *Why:* the three bosses the game has cover stages 10, 20 and 30 at launch ([[endless-tower]]). *Instead of:* seven new bosses first.
- **2026-12-15 — In the tower it walks out of a lair.** *Why:* the owner wants the enemies to come out of holes in the walls, not appear ([[feedback-2026-12-15-tower-changes]]). *Instead of:* standing in the middle of its arena as the player came in.

## Open questions

- A possible reward beyond the coins, XP and mission completion bonus is still open. See [[open-questions]].

- **2026-12-08 — Give the crab a distinct pose for each attack.** *Why:* the claw, shell and spines let players recognise the three-step cycle. *Instead of:* the faceless tower and orbiting bars. [[animated-forest-path-enemies-2026-12-08]]

## Related

[[enemy-behavior]] · [[mission-1-forest-path]] · [[progression]] · [[armored-golem]]
