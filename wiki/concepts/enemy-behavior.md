---
type: concept
tags: [enemies, combat]
aliases: [Enemy behavior, Enemy AI, Aggro, Telegraphs, Safe lobby]
updated: 2026-12-08
reviewed: true
---
# Enemy behavior

The rules every enemy shares. Each type's numbers and special moves are on its own page: [[green-slime]], [[frost-slime]], [[armored-golem]], [[crystal-guardian]], [[training-dummy]].

## Current design

Code: `EnemyService.luau`. The AI runs every 0.15 s on the server.

The server moves invisible collision bodies and timestamps melee, slam, rain and summon. A client poses each nearby rig every simulation frame, blending strides with actual travel and jelly deformation with vertical motion. The existing hit radii, health, cooldowns and server damage drive combat. [[animated-forest-path-enemies-2026-12-08]]

**Territory and targeting**

- Every enemy has a home (its spawn marker) and an aggro radius around it.
- It targets the nearest living player who is inside that territory. With no target it walks home.
- An enemy hit by a player is provoked for 6 s and chases that player even outside its territory, up to 2.5 × its aggro radius from home.
- The [[lobby]] has no enemies and is walled, so nothing can chase a player into it.
- A spawn marker may carry an `Aggro` attribute that overrides the radius for its first spawn only. No marker uses it since the lobby replaced the POC arena.

**Attacks**

- Melee enemies hit when in range, on a per-type cooldown.
- Area attacks are telegraphed: a red disc on the ground with an inner disc that fills during the windup. Players still inside when it fills take the damage. If the attacker dies first, no damage is dealt.

**Life cycle**

- Enemies do not respawn. A mission's enemies spawn at their homes when a run of it begins, one for each marker, and one that falls is gone until the next run ([[missions]]). Until 2026-12-08 they came back at home after a per-type delay (4 to 30 s).
- When a player on a run dies and comes back, a boss that is still standing is at full health again.
- The training dummy stands from the moment the server starts and cannot fall ([[training-dummy]]).
- A kill credits every player who damaged the enemy ([[progression]]).
- Enemies move with a Roblox Humanoid owned by the server. Slow and stun are applied through walk speed ([[status-effects]]).
- A plate floats above each enemy: its name on a dark rounded pill, and under it a rounded bar (red; purple for the boss) with "hp / max". It scales with the enemy's size and hides beyond 110 studs (`healthBar` in `EnemyService.luau`). Enemies have no levels, so the concept's "Lv. 1" is not shown ([[gui-concepts-2026-12-07]]).

## Decisions

- **2026-12-07 — Humanoid-based enemies.** *Why:* smooth replicated movement and speed-based slow and stun for free. *Instead of:* moving anchored parts from the server, which looks choppy.
- **2026-12-07 — Territory-based aggro.** *Why:* enemies should not chase a player across the map.
- **2026-12-07 — One greeter slime and a short aggro radius for the rest.** In playtest three slimes rushed the spawn pad, an idle player died in about 20 seconds, and players were attacked while using the spellbook. *Instead of:* all starting slimes rushing. Greeter superseded on 2026-12-07: players now spawn in the walled [[lobby]] and the first slimes are visible through its gate; the short aggro radius stays.
- **2026-12-07 — The lobby replaces safe zones.** *Why:* one walled hub is simpler and safer than keeping spots outside every territory ([[level-structure]]).
- **2026-12-07 — Being hit provokes.** *Why:* with short aggro radii, shooting enemies from outside their territory would otherwise be free.
- **2026-12-07 — Enemy plates in the GUI's style.** Name pill plus a rounded bar with hit points as numbers, in the HUD's fonts. *Why:* the owner's HUD concept shows plates like this. *Instead of:* a bare bar.
- **2026-12-07 — Telegraphed area attacks.** *Why:* the brief asks for clear ground indicators and dodgeable patterns.

## Related

[[status-effects]] · [[mission-1-forest-path]] · [[lobby]] · [[combat-and-controls]]
