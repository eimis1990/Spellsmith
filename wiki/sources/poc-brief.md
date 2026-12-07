---
type: source
tags: [spells, enemies, map, progression, combat, ui, architecture]
aliases: [POC brief, Original brief, Spellsmith proof of concept brief]
updated: 2026-12-07
reviewed: true
---
# POC brief

The owner's brief for the first proof of concept, received 2026-12-07. Stored unchanged at `raw/2026-12-07-poc-brief.md`. It is the origin of most decisions marked "from the brief".

## Current design

**What it asks for**

- A playable Roblox prototype of a magic action RPG whose differentiator is that players combine discovered runes into their own spells.
- Understandable within 5–10 seconds, with no tutorial, while showing potential for long-term progression.
- Priority on feel, responsiveness and experimentation over environment polish.

**Requirements by area**

| Area | Requirement | Wiki page |
|---|---|---|
| Spells | Spell = Element + Behavior + Modifier; 3 of each; 27 combinations; no per-combination scripts; no recursive modifiers | [[spell-system]], [[elements]], [[behaviors]], [[modifiers]] |
| Mana | 100 mana, 12 per second, cooldowns 0.65 / 2.5 / 5 s; mana encourages switching, not waiting | [[mana-and-cooldowns]] |
| Enemies | Green Slime, Frost Slime, Armored Golem, Crystal Guardian mini boss; respawning | [[enemy-behavior]] and the enemy pages |
| Map | Spawn area, arena, forge, training dummy, stronger area, boss encounter; primitive geometry | [[arena-map]] (retired), now [[lobby]] and [[mission-1-forest-path]] |
| Progression | Guaranteed rune unlocks at 1, 3, 5, 8, 12, 15 defeats; all within 3–5 minutes; dev unlock | [[progression]] |
| Controls | Desktop and mobile control sets; mouse aim; camera aim with assist on mobile | [[combat-and-controls]] |
| UI | Compact HUD; spellbook with live preview, locked runes visible, three saved spells | [[hud-and-spellbook]] |
| Feel | Cast animation, trails, impacts, damage numbers, hit reactions, shake, sounds | [[effects-and-audio]] |
| Architecture | Server-authoritative, data-driven, session-only data, capped effects | [[architecture]] |

**Out of scope by the brief**: open world, pets, trading, PvP, monetization, daily rewards, battle passes, guilds, classes, crafting, advanced inventory, rebirths, procedural dungeons, character customization.

**Where the build departs from the brief**

- Module list: fewer modules than the example list ([[architecture]]).
- "Several slimes directly in front of the player": five are placed in front, but only one approaches unprompted ([[enemy-behavior]]).
- "Demonstrating the potential for long-term progression": not yet met ([[open-questions]]).

## Decisions

- **2026-12-07 — The brief is kept verbatim in `raw/` and never edited.** *Why:* it is the reference for what was originally asked.

## Related

[[poc-build-session-2026-12-07]] · [[open-questions]]
