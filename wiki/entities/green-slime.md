---
type: entity
tags: [enemies, balance]
aliases: [Green Slime, Slime]
updated: 2026-12-08
reviewed: true
---
# Green Slime

The weakest enemy and the first thing a new player fights. Two Fireballs kill it.

## Current design

Code: `Types.GreenSlime` in `src/ServerScriptService/Spellsmith/EnemyService.luau`. Shared rules: [[enemy-behavior]].

`buildSlime` makes a smooth, slightly transparent green oval, 3.2 studs wide, 2.4 tall and 3.2 deep. Two round, near-black eyes sit on the front and a small translucent white sphere supplies a highlight. The whole body hops as one piece.

The editable Blender version has a translucent lime-green dome over a denser centre, an uneven pooled foot and two arching fern fronds with overlapping leaflets on a clipped stem. The body, eyes and fern share a ground-level squash pivot, and the sprout can tilt independently. See [[forest-path-enemy-models-2026-12-08]].

| Stat | Value |
|---|---|
| Health | 35 |
| Speed | 7 (hops while moving) |
| Attack | 3 damage, melee, every 1.5 s, range 5.5 |
| Aggro radius | 26 |
| XP | 10 |
| Coins | 4 ([[progression]]) |
| Respawn | None: it spawns once for a mission run ([[missions]]) |
| Body radius | 1.8 |

- Seven live in [[mission-1-forest-path]]. Five are in the slime clearing just past the trail head: (-12, -72), (6, -76), (-4, -90), (-16, -98), (8, -100); the nearest is about 27 studs from where the lobby portal puts players. Since the lobby rebuild on 2026-12-07 they are no longer seen from the spawn ([[lobby]]). Two are in the fern hollow on the west fork: (-40, -146), (-34, -156).
- The [[crystal-guardian]] summons them as minions; those have an aggro radius of 60 and are not counted in the run's tally of enemies defeated.
- No resistances or immunities.

## Decisions

- **2026-12-07 — Dies to two Fireballs.** *Why:* the brief wants the first kill within about 10 seconds.
- **2026-12-07 — Damage lowered from 6 to 3, attack interval raised from 1.2 s to 1.5 s, speed from 8 to 7.** In playtest an idle new player died too quickly.
- **2026-12-07 — Aggro radius lowered from 45 to 26, with one greeter at 50.** *Why:* keeps the spawn pad and forge safe after the first fight. See [[enemy-behavior]]. The greeter was superseded on 2026-12-07 by the walled lobby.
- **2026-12-07 — Two more in the fern hollow.** *Why:* the pocket on the west fork needs a reason to visit ([[mission-1-forest-path]]).
- **2026-12-08 — Match the fern slime reference.** Build the pooled jelly foot, bent stem and two broad, layered fronds. *Why:* The owner asked for the original slime look. *Instead of:* A rigid dome and narrow sprout. [[feedback-2026-12-08-slime-and-crab-models]]

## Related

[[enemy-behavior]] · [[frost-slime]] · [[crystal-guardian]] · [[progression]]
