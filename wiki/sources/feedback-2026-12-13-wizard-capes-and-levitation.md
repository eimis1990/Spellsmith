---
type: source
tags: [combat, progression, map, effects]
aliases: [Wizard capes request, Levitation request, Capes and levitation]
updated: 2026-12-13
reviewed: true
---
# Feedback 2026-12-13: wizard capes and levitation

The owner asked for a wizard cape that lets its wearer levitate: a double press of Jump lifts them into the air for 5 s, where they can still move; three cape designs, floating on a podium near the lobby's spawn, put on with E, free for now; and the cape fitted to the player perfectly. Saved unchanged in `raw/2026-12-13-feedback-wizard-capes-and-levitation.md`.

## Current design

| The owner asked | Built | Page |
|---|---|---|
| Three nice cape designs | The Ember Cloak (crimson, flames up from a flame-cut hem, a draped hood), the Astral Mantle (midnight blue starfield, a gold eight-point star, a stand-up collar, gold clasps) and the Frostweave Cape (white to deep blue, snowflakes, frost ferns, an icicle hem, a fur mantle): skinned meshes from headless Blender with painted textures and glowing thread | [[wizard-capes]] |
| Floating on a podium close to the spawn | The box kit's new `cape_podium` on the loam 15 studs east of the spawn, between the willow and the maple, its front to the spawn: an octagonal dais, three pedestals with name plates, a "Wizard Capes" sign; each cape floats over its stand, turning, bobbing and fluttering over a magic circle | [[wizard-capes]], [[lobby]] |
| E picks one and puts it on, free for now | E at a stand ("Wear") puts that cape on, saved; E at the one worn ("Take off") takes it off. The first time, the item reveal shows "CAPE ACQUIRED" and "Double-tap Jump to levitate" | [[wizard-capes]], [[item-reveal]] |
| Double press of Jump: levitate 5 s, moving in the air | With a cape on, a second press of Jump within 0.4 s lifts the wearer to 7.5 studs over the floor they left; they float for 5 s, bobbing, walking about at their normal speed, then sink softly down. Once a jump, 8 s from one lift-off to the next. Everyone sees the pose, a magic circle of the cape's colours under the feet, and falling sparkles | [[combat-and-controls]] |
| The cape put on the player perfectly | Stretched to each avatar on its own axes (torso width, height to the shoulders, torso depth), seated on the top-back edge of the torso by the avatar's own attachments, welded on; bones swing it back as they run and lift it as they fall; back accessories hidden while it is on | [[wizard-capes]] |

Checked in Studio playtests on the Windows PC, on a throwaway save key (deleted after; the owner's save only read): see the log entry of 2026-12-13 and [[wizard-capes]].

## Decisions

- **2026-12-13 — Skinned capes, bent on the client.** Claude's call. Details on [[wizard-capes]].
- **2026-12-13 — A cape is stretched to the avatar on each axis.** Claude's call, after the first, uniform fit came out too short on the owner's slender avatar. Details on [[wizard-capes]].
- **2026-12-13 — Levitation: 7.5 studs up, once a jump, 8 s apart, a soft landing.** Claude's numbers for what the owner left open. Details on [[combat-and-controls]].
- **2026-12-13 — Back accessories hide while a cape is on.** Claude's call. Details on [[wizard-capes]].

## Related

[[wizard-capes]] · [[combat-and-controls]] · [[lobby]] · [[item-reveal]] · [[progression]]
