---
type: log
tags: [log]
aliases: [Log, Change log, History]
updated: 2026-12-07
reviewed: true
---
# Log

Append-only, oldest first. One entry per change, decision or source. Heading format: `## [YYYY-MM-DD] kind | title`, where kind is build, change, decision, ingest or lint.

## [2026-12-07] ingest | POC brief

- Saved the owner's brief unchanged as `raw/2026-12-07-poc-brief.md`.
- Summary and requirement map: [[poc-brief]].

## [2026-12-07] build | Proof of concept built and playtested

- Built the whole POC in Roblox Studio: spell system, four enemy types and the training dummy, the arena, progression, HUD, spellbook, effects, desktop and mobile controls.
- Record of what was verified and what was not: [[poc-build-session-2026-12-07]], [[open-questions]].
- Design recorded in [[spell-system]], [[elements]], [[behaviors]], [[modifiers]], [[mana-and-cooldowns]], [[status-effects]], [[progression]], [[combat-and-controls]], [[hud-and-spellbook]], [[effects-and-audio]], [[architecture]], [[arena-map]] and the enemy pages.

## [2026-12-07] change | Playtest tuning

- One greeter slime, short slime aggro radius, weaker slimes, enemies provoked when hit: [[enemy-behavior]], [[green-slime]].
- Vortex visual reworked; hurt flash toned down: [[effects-and-audio]].
- HUD scales with screen height; boss bar and notification stacked under the XP bar; mobile cast button shows the element icon: [[hud-and-spellbook]].

## [2026-12-07] decision | Levels and long-term progression flagged as open

- The owner asked whether the POC communicates levels and progression. It does not yet: levels do nothing, the boss gives no reward, nothing follows the 15th defeat.
- Three additions proposed, none decided: [[open-questions]], [[progression]].

## [2026-12-07] decision | Repo, wiki and agent rules set up

- Code exported from Studio to `src/` in Rojo layout; map generator saved as `studio/build_arena.luau`; no binary assets in the repo: [[architecture]], [[arena-map]].
- This wiki created in the Karpathy LLM-wiki pattern, laid out for the Obsidian "Karpathy LLM Wiki" plugin.
- `AGENTS.md` added as the single rules file for every AI agent and machine: the wiki is updated in the same change as the game.
