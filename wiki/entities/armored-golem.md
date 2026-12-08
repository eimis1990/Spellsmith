---
type: entity
tags: [enemies, balance]
aliases: [Armored Golem, Golem]
updated: 2026-12-08
reviewed: true
---
# Armored Golem

A slow, heavy enemy whose one attack hurts. It teaches players to move and to try spells beyond the basic bolt.

## Current design

Code: `Types.Golem` in `EnemyService.luau`. Shared rules: [[enemy-behavior]].

The golem has short stone legs, amber eyes, two oversized block fists and a broad silver breastplate. The waist shifts over each planted foot and the arms counter-swing. During the 0.9-second warning both fists lift, then drive down as the chest pitches forward. The elbows and waist ease back into the idle pose. See [[animated-forest-path-enemies-2026-12-08]].

| Stat | Value |
|---|---|
| Health | 200 |
| Speed | 6.5 |
| Attack | Slam: warning circle of radius 10 for 0.9 s, then 28 damage to players inside. Starts when a player is within 8 studs, every 2.8 s |
| Aggro radius | 32 |
| XP | 45 |
| Coins | 20 ([[progression]]) |
| Respawn | None: it spawns once for a mission run ([[missions]]) |
| Body radius | 3.2 |
| Crowd control | Durations × 0.5; cannot be pulled by a Vortex |
| Fire damage taken | 50%, and it never burns ([[enemy-behavior]]) |

Two live in the ruins of [[mission-1-forest-path]], one on each side of the keep wall: (-20, -322), (20, -326). The golem stands still during the windup and for 0.4 s after the slam lands. Its plate says "Resists Fire". Measured in playtest: the slam dealt 28; a Fireball dealt 11, an Ice Bolt 20, a Lightning bolt 29.

## Decisions

- **2026-12-07 — Slow with one powerful, telegraphed attack, from the brief.** *Why:* encourages movement; the dash exists for this ([[combat-and-controls]]).
- **2026-12-07 — Cannot be pulled, half crowd-control duration.** *Why:* a heavy enemy should not be trivialised by Vortex or Lightning ([[status-effects]]).
- **2026-12-07 — One golem on each side of the keep wall.** Moved from (-14, -316) and (14, -324). *Why:* the wall splits the ruins into two paths ([[mission-1-forest-path]]).
- **2026-12-08 — Simplify the golem silhouette.** Give the slam its weight through the size of the forearms. *Why:* The owner found the first concept too detailed. *Instead of:* Layered armor, chipped battlements and moss on the shoulders. [[feedback-2026-12-08-forest-enemy-silhouettes]]

- **2026-12-08 — Pose the fists to the slam timer.** *Why:* players can read the attack from the silhouette and the ground warning. *Instead of:* a welded block figure throughout the slam. [[animated-forest-path-enemies-2026-12-08]]
- **2026-12-08 — Resists Fire, and health 260 → 200.** Half damage from Fire and no burn. *Why:* stone and plate do not burn; and it is where Fireball, which carried the player through the slimes, stops being the answer. Frost, which every player has by then, does full damage and its slow makes the slam easier to walk out of. At 200 it falls to Frost in about as long as it fell to Fireballs at 260. The owner asked for partial immunities and for health that suits a first mission ([[feedback-2026-12-08-enemy-health-and-resistances]]).

## Related

[[enemy-behavior]] · [[crystal-guardian]] · [[status-effects]]
