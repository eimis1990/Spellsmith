---
type: source
tags: [map, effects, ui, workflow]
aliases: [Tower polish, Gate break, Stage unlock animation, Universal studs, Tower feedback night 2026-12-15]
updated: 2026-12-15
reviewed: true
---
# Feedback 2026-12-15 (night): the tower's gates, camera, grass edge, ground and gate break

The owner's second round of notes on the [[endless-tower]], sent late on 2026-12-15 after playing the evening's changes (`raw/2026-12-15-feedback-tower-polish.md`), with two screenshots of the game and the other game's picture again: open gates that hide the view as you walk through, a camera that slides into a cave's dark, the grass's lower edge to be uneven as in the picture, the stage ground to be the training grounds' green grid with the Resurface plugin's Universal studs, and a red gate that breaks into falling squares, with a sound, when its stage unlocks. All of it was built the same night and checked in Studio playtests.

## Current design

**The screenshots** (kept on the owner's PC only, git-ignored; one shows a map pack prop): walking through an open gate, the view all green with the gate's "Stage 19" filling the top of the screen; beside a cave's mouth, the left half of the view black, the camera inside the cave.

| The owner asked | What was built | Where it is recorded |
|---|---|---|
| "make green gates more transparent, it's hard to see anything for some time when I go through them" | Open gates 0.55 see-through (0.32 before), and as the camera comes within 22 studs of one it fades to 0.94, its field, posts and stage number with it; passing through flashes only its posts | [[endless-tower]] |
| "if I close to wall and turn camera I can get into that dark wall's view ... camera should always zoom to me" | The camera stops only at solid parts, and a cave's black veil was not solid: it is now, in the collision group `TowerDoor`, so the camera stops at it while enemies walk through and spells pass | [[tower-map]] |
| "at the top of the wall they have that green pattern not equal line, please do the same" | Under the grass's lip, column by 4-stud column, the grass hangs 0, 4 or 8 studs further down the face | [[tower-map]] |
| "our green ground should be same as in our training grounds, green grid like, also make stud for this ground to be universal" | Every stage floor tile in its theme's colour under 4-stud checks, the forest's the training lawn's two greens, with the Resurface plugin's Universal studs (a `Universal` MaterialVariant) | [[tower-map]], [[art-style]] |
| "red wall would like a crash into square pieces that would drop down revealing our green stage wall (sound effect is also needed)" | A stage's first clear breaks the next red gate into 2-stud squares that tumble to the floor with a crash (`gate_break`, sheet 6) and a spray of sparks, as the green gate fades in | [[endless-tower]], [[audio]] |

**Found on the way**: a trip that came while another was still loading was dropped (a mission check left Mission 1's loading screen up in the lobby); a newer trip now takes the screen over ([[missions]]).

## Decisions

- **2026-12-15 — The screenshots stay on the owner's PC.** *Why:* one shows a map pack prop, and the repo is public ([[studded-map-pack]]). *Instead of:* committing them to `raw/`.
- **2026-12-15 — Built the same night, by Claude's own calls where the message left room.** The fade's distances, the grass's depths, the checks' size, the break's pieces and timing: recorded on [[endless-tower]], [[tower-map]] and [[audio]]. *Why:* the owner's notes continue the evening's work. *Instead of:* asking about each first.

## Related

[[endless-tower]] · [[tower-map]] · [[art-style]] · [[audio]] · [[missions]] · [[feedback-2026-12-15-tower-changes]] · [[feedback-2026-12-15-endless-tower-coop-gear]]
