---
type: source
tags: [map, ui, enemies, progression]
aliases: [Continue, Continue hologram, Enemy plates, Health bar colours, Stage colours, Feedback late night 2026-12-15]
updated: 2026-12-15
reviewed: true
---
# Feedback 2026-12-15 (late night): stage colours, Continue, enemy plates, the gate break

Four messages from the owner late on 2026-12-15 (`raw/2026-12-15-feedback-continue-and-plates.md`): they liked the later stages' different ground and wanted each band of stages to look its own; asked whether players should be able to go straight back to their furthest stage, and asked to build it; asked for compact enemy plates whose bars turn from green to orange to red; asked for the red gate's break to come 2 s after the clear and for green gates more see-through; and moved Continue past the bridge as a hologram. All of it was built that night and checked in Studio.

## Current design

**The screenshot** (kept on the owner's PC only, git-ignored): a grotto arena, three Crystal Crawlers and a Spore Stalker, their plates (dark name pills, red bars) overlapping.

| The owner asked | What was built | Where it is recorded |
|---|---|---|
| "we should have some different color ground and a bit walls so players would memorize that with a stage number" | Each ten's walls their own (brown under bright grass, dark mud under moss, blue-grey stone under crystal blue), and each ten's last five arenas a second ground | [[tower-map]] |
| "teleport to last open stage ... Maybe player could choose to go to last opened stage or go and farm" | Continue: a hologram past the bridge and a button after a fall take a player to their furthest open stage; the jump stone offers every fifth stage cleared, to farm | [[endless-tower]], [[tower-map]] |
| "name wouldn't have that pill background and lifes bar should be more compact ... green ... orange ... red" | Plates: the name in outlined white, a thin bar, green at half or more, orange under half, red at a fifth or less (20 %, the owner's second word) | [[enemy-behavior]] |
| "make that red wall break to happen after 2s when enemies defeated" | A red gate stays red 2 s after the clear, then breaks | [[endless-tower]] |
| "green wall should be even more transparent" | Green gates 0.72 see-through (0.55 before), their field 0.62 | [[endless-tower]] |
| "the teleportation to last Stage should be behind the brige ... on right side of a path and make it like with a hologram, floating Stage number" | The Continue hologram on the funnel's floor right of the path: a glowing base, a column of light with sparks, a floating, bobbing "CONTINUE · Stage n" | [[tower-map]] |

## Decisions

- **2026-12-15 — The screenshot stays on the owner's PC.** *Why:* the earlier screenshots of the game are kept so; the repo is public. *Instead of:* committing it.
- **2026-12-15 — Claude's calls where the messages left room.** Every fifth stage on the stone, the 30 s Continue bar after a fall, the plate's sizes, the hologram's look: recorded on [[endless-tower]], [[tower-map]] and [[enemy-behavior]]. *Why:* the owner asked for the work to be built. *Instead of:* asking first about each.

## Related

[[endless-tower]] · [[tower-map]] · [[enemy-behavior]] · [[feedback-2026-12-15-tower-polish]] · [[feedback-2026-12-15-tower-changes]] · [[open-questions]]
