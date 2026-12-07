# Spellsmith

A Roblox magic action RPG where players discover runes and combine them into their own spells: **Spell = Element + Behavior + Modifier**.

This repo holds the game's code, the script that generates the map, and a wiki of every design decision. It holds no binary assets; the Roblox place file lives outside the repo.

## Looking something up

Open [`wiki/index.md`](wiki/index.md). Each page states the current design first and the dated decisions behind it second. [`wiki/log.md`](wiki/log.md) is the history of changes.

To browse it as a linked wiki, open this folder as a vault in [Obsidian](https://obsidian.md). The folder layout matches the "Karpathy LLM Wiki" community plugin (`karpathywiki`), so its graph view, Query and Lint commands can be pointed at the `wiki/` folder. Pages are marked `reviewed: true` so the plugin leaves them alone. The plugin's own Ingest and Query need an LLM API key or a local model, configured in Obsidian; `.obsidian/` is not committed.

## Working on the game

Rules for people and AI agents are in [`AGENTS.md`](AGENTS.md). The short version: every change to the game updates the wiki in the same commit.

| Path | Contents |
|---|---|
| `wiki/` | Design wiki: concepts, entities, sources, index, log |
| `raw/` | Source documents as received |
| `src/` | Luau scripts (Rojo layout) |
| `studio/` | Scripts run inside Roblox Studio (map generator, script export) |
| `tools/` | Export receiver and wiki linter |

```bash
python3 tools/wiki_lint.py
```
