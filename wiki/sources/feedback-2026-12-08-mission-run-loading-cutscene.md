---
type: source
tags: [map, progression, ui, architecture]
aliases: [Mission run, loading screens and cutscene request]
updated: 2026-12-08
reviewed: true
---
# Mission 1 as a run: separation, loading screens, a cinematic, a goal

The owner asked that Mission 1 not be connected to the lobby and be reached by a teleport through the portal, with a loading screen (a wallpaper and a progress line), a cinematic on arriving, enemies that do not respawn forever, a goal, a mission completed view, and a loading screen back to the lobby with its own wallpaper. Their message and their answers to two questions are in `raw/2026-12-08-feedback-mission-run-loading-cutscene.md`.

## Current design

| Request | Outcome | Page |
|---|---|---|
| Not connected to the lobby; teleported through the portal | The "staged real split": the trip works inside one place now, and becomes a real teleport to a solo server when the owner adds a place for the mission | [[missions]], [[level-structure]] |
| A loading screen wallpaper and a progress line while teleporting | Built, for the mission and for the lobby | [[missions]], [[gui-art]] |
| A cinematic on appearing in Mission 1 | Three shots, about 10 s, skippable | [[missions]] |
| Enemies that do not respawn forever; a goal | Enemies spawn once per run; the goal is the Crystal Guardian | [[missions]], [[enemy-behavior]] |
| A mission completed view, and a loading screen back to the lobby | Built, with a completion bonus | [[missions]], [[progression]] |
| What happens on dying (asked by Claude) | Back at the mission's start with progress kept; the Guardian heals | [[missions]] |

Found while checking: Mission 1 is in the lobby's place, behind the gate's wall; the experience has one place; teleports cannot run in a Studio playtest.

## Decisions

- **2026-12-08 — The owner chose the staged real split and respawning at the mission's start.** Both were Claude's recommended options of three each; the ones not chosen are in the raw file.

## Related

[[missions]] · [[level-structure]] · [[mission-1-forest-path]] · [[lobby]]
