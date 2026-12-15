---
type: source
tags: [map, enemies, effects, ui, workflow]
aliases: [Arena rework request, Healing pads request, Mission music request]
updated: 2026-12-13
reviewed: true
---
# Owner feedback, 2026-12-13: frogs, flicker, the trail, Mission Select, the arena, music

After Mission 2's rebuild the owner listed five things, with screenshots, and then asked for music of its own for each mission. Saved unchanged as `raw/2026-12-13-feedback-arena-trail-select-music.md`.

## What was done

| Asked | Done |
|---|---|
| Frogs slide after their jumps | The [[venom-spitter]] leaps: it moves only in the air and stops dead where it lands ([[enemy-behavior]]) |
| A wall flickers where surfaces overlap | Every generated map ends with a pass that finds faces lying in one plane and overlapping, and draws the smaller part's face back (`MapBuilder.unflicker`); about 2,450 faces in Mission 2, 2,200 in Mission 3, 2,550 in the arena ([[mission-2-map]], [[architecture]]) |
| A nicer trail than a simple line | The cape trail is a soft ribbon of curling wisps with a bright core, two streamers twisting round each other on the stronger capes, and star dust ([[wizard-capes]]) |
| Mission Select larger, scrolling, the arena first | A larger card whose list scrolls, the Battle Arena at the top, each row with its place's loading picture ([[missions]]) |
| Healing pads in the safe zone | The six spawn pads are green and heal 20% of health a second, under rising plus signs and sparkles ([[battle-arena]], [[battle-arena-map]]) |
| Cover that makes sense, a tower with winding stairs | Two watchtowers with stairs winding to a crenellated top 24 up, two raised terraces, four L walls with windows, four rune obelisks; the map pack's ruins and crystals are gone from the ring ([[battle-arena-map]]) |
| Music of its own for each mission | Three new tracks from sonilo text-to-music (the model the owner linked, which the earlier music came from too), one per mission, matched to its map; each mission plays its own ([[audio]]) |

## Checked

In Studio playtests on the Windows PC with saving switched off in the place's copy, put back by `tools/push_src.py`: see the pages above.

## Related

[[battle-arena-map]] · [[battle-arena]] · [[wizard-capes]] · [[missions]] · [[audio]] · [[venom-spitter]] · [[mission-2-map]]
