# Spellsmith — rules for every AI agent and person working in this repo

Read this file at the start of every session. It is the single set of rules for all tools (Claude Code, Codex, Cursor, Gemini, Copilot and others) and all machines. `CLAUDE.md` and `GEMINI.md` only point here.

## What this repo is

Spellsmith is a Roblox magic action RPG where players combine runes (Element + Behavior + Modifier) into their own spells. This repo holds the code, the script that generates the map, and the wiki of design decisions. It holds no binary assets: the Roblox place file is not here.

| Path | What it is |
|---|---|
| `wiki/` | The design wiki. The record of what the game is and why. Start at `wiki/index.md`. |
| `raw/` | Source documents exactly as received (briefs, playtest notes, feedback). Never edit them. |
| `src/` | The game's Luau scripts, laid out for Rojo. Must always equal the scripts in the Studio place. |
| `studio/` | Scripts to run inside Roblox Studio: `build_arena.luau` generates the map, `export_scripts.luau` exports scripts to `src/`. |
| `tools/` | `export_server.py` (receives the export) and `wiki_lint.py` (checks the wiki). |
| `default.project.json` | Rojo project mapping `src/` into the place. |

## Rule 1: the wiki is updated in the same change as the game

The owner uses the wiki to look up the current decision on anything: spells, enemies, the map, progression, UI, architecture. It is only useful if it is never behind. A task is not finished until all of these are true:

1. Every wiki page the change touches states the new truth in its "Current design" section. Numbers in the wiki match the code.
2. If a decision was made, changed or reversed, the page's `## Decisions` section has a new dated entry saying what was decided, why, and what was rejected.
3. `wiki/log.md` has a new entry at the bottom.
4. `wiki/index.md` lists any new page.
5. `python3 tools/wiki_lint.py` reports 0 problems.
6. `src/` matches the scripts in Studio (see "Keeping Studio and src in sync").

This applies to any of the following, however small: gameplay logic, a balance number, a spell, enemy, status effect or rune, the map or a spawn position, controls, HUD or spellbook, effects or audio, architecture, the workflow itself, and anything the owner decides in conversation even when no code changes. If a session ends with a design question raised but unresolved, add it to `wiki/concepts/open-questions.md`.

Before changing or proposing a design, read the wiki page for that area first, so the change builds on earlier decisions and does not silently contradict them. When a new decision replaces an old one, keep the old entry and mark it `Superseded on <date> by …`. Never delete history.

At the end of a session, tell the owner which wiki pages changed. If you were unable to update the wiki, say so plainly.

## Wiki format

The wiki follows Andrej Karpathy's LLM-wiki pattern and the folder layout of the Obsidian plugin "Karpathy LLM Wiki" (`karpathywiki`), so the repo can be opened as an Obsidian vault.

- `wiki/index.md`: catalog of every page with a one-line summary, grouped by kind.
- `wiki/log.md`: append-only history, oldest first. Entry heading: `## [YYYY-MM-DD] kind | title`, where kind is `build`, `change`, `decision`, `ingest` or `lint`. Under it, bullets naming what changed and linking the pages touched.
- `wiki/concepts/`: systems and rules (how spells work, progression, enemy behavior, architecture).
- `wiki/entities/`: concrete things in the game (a rune group, an enemy, the map).
- `wiki/sources/`: one summary page per document in `raw/` or per build session.

Every page:

- File name in kebab-case, unique across the whole wiki. Links are Obsidian wikilinks by file name: `[[spell-system]]` or `[[spell-system|the spell system]]`.
- Frontmatter with `type` (`concept`, `entity`, `source`, `index` or `log`), `tags` (from: spells, enemies, map, progression, combat, ui, effects, architecture, balance, workflow, open-question), `aliases`, `updated` (date of last edit) and `reviewed: true` (stops the Obsidian plugin overwriting hand-maintained pages).
- Body in this order: one-paragraph summary; `## Current design` (the truth today, with tables for numbers and the code file they come from); `## Decisions` (dated entries, newest last); `## Open questions` when there are any; `## Related` (links).

Decision entry format:

```
- **2026-12-07 — Short title.** What was decided. *Why:* the reason. *Instead of:* what was rejected.
```

## Wiki operations

- **Ingest** (a new brief, playtest notes, owner feedback): save it unchanged in `raw/` as `YYYY-MM-DD-title.md`, write a summary page in `wiki/sources/`, update every page it affects, add a log entry.
- **Query** ("what did we decide about X?"): answer from the wiki, starting at `wiki/index.md`, and name the pages used. If the answer is not in the wiki but is in the code, answer from the code and then add it to the wiki.
- **Lint**: run `python3 tools/wiki_lint.py`. Also read for pages that contradict each other or the code, and fix the wiki to match the code unless the code is the bug.

## Keeping Studio and src in sync

The game runs from a Roblox Studio place. `src/` is the code of record and must equal the scripts in that place whenever you commit.

- **You edited scripts in Studio** (for example through the Roblox Studio MCP): run `python3 tools/export_server.py`, then run `studio/export_scripts.luau` inside Studio in Edit mode. It rewrites `src/` to match Studio exactly.
- **You edited files in `src/`**: sync them into Studio with Rojo (`rojo serve`, then Connect in the Studio Rojo plugin) before playtesting. `rojo build` passes on this project; live sync had not been tried as of 2026-12-07.
- **New machine or new place**: open an empty Baseplate, sync `src/` in with Rojo, then run `studio/build_arena.luau` once in Studio to generate the map, lighting and enemy spawn markers. This path had not been tried end to end as of 2026-12-07.
- **Map changes** are made in `studio/build_arena.luau` and re-run, never by hand-moving parts, so the map stays reproducible from the repo.

## Working conventions

- Balance numbers live in `src/ReplicatedStorage/Spellsmith/Config.luau`, `SpellDefinitions.luau` and the `Types` table in `EnemyService.luau`. Change them there, not inline.
- The server decides damage, unlocks, mana and cooldowns. The client only predicts them for feel. Never trust a value sent by a client.
- No spell combination is implemented individually. A new element is data; a new behavior or modifier is data plus one executor. See `wiki/concepts/spell-system.md`.
- Playtest after gameplay changes and say what was and was not verified.

Notes for agents driving Studio through the Roblox Studio MCP:

- Scripts can only be edited in Edit mode: stop the playtest first.
- Code run with `execute_luau` during a playtest cannot share module state with the running game (a `require` there is a separate copy). Drive the game through its RemoteEvents from the Client datamodel instead.
- Under device emulation, simulated mouse input lands off-target; log `UserInputService.InputBegan` positions to calibrate.

## Git

- Commit code and wiki together, in one commit per change, with a message that says what changed in the game.
- Never commit place files or other binary assets (`.gitignore` blocks them).
- The remote is public. Do not commit secrets, API keys or personal data.
- Push only when the owner has asked for it.
