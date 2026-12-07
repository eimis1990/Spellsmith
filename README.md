# Spellsmith

A Roblox magic action RPG where players discover runes and combine them into their own spells: **Spell = Element + Behavior + Modifier**.

This repo holds the game's code, a stud-style asset kit made in headless Blender, the script that generates the world, and a wiki of every design decision. It holds no large binary assets; the Roblox place file lives outside the repo.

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
| `assets/kit/` | Asset kit definitions (`kit.py`, run in Blender) and preview sheets |
| `studio/` | Scripts run inside Roblox Studio (world generator, script import and export) |
| `tools/` | Studio bridge and wiki linter |

```bash
python3 tools/wiki_lint.py
```

On Windows, use `python` instead of `python3`.

## Asset kit

Reusable stud-style pieces, defined in [`assets/kit/kit.py`](assets/kit/kit.py) and rendered by headless Blender. Details in [`wiki/concepts/asset-kit.md`](wiki/concepts/asset-kit.md).

![Ground tiles](assets/kit/previews/tiles.jpg)
![Trees](assets/kit/previews/trees.jpg)
![Wooden border](assets/kit/previews/fences.jpg)
![Props](assets/kit/previews/props.jpg)
![Structures](assets/kit/previews/structures.jpg)
