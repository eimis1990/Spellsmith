---
type: source
tags: [enemies, map, effects, workflow]
aliases: [Mission 2 enemies and map request, Whispering Mire request]
updated: 2026-12-13
reviewed: true
---
# Owner request, 2026-12-13: Mission 2's enemies, map and boss cutscene

The owner sent a lineup image of five enemies (`raw/2026-12-13-art-mission-2-enemies.jpg`) and four 3D models made from it (Tripo GLBs, about 150 MB and 5 million triangles each, not kept), and asked for Mission 2: the models in its map, rigged with their own movements, their glowing parts glowing, attacks with at least two patterns each; a review of the map with fixes (fewer random objects, nothing overlapping, no gaps between wall and map to fall or stick in); and a boss cinematic like Mission 1's. Saved unchanged as `raw/2026-12-13-feedback-mission-2-enemies-and-map.md`.

## What was built

| Asked | Built |
|---|---|
| The models in the map, rigged | Four skinned enemies, one mesh and 10 to 17 bones each, from a Blender pipeline in `assets/models/mission2_enemies/`; uploaded and assembled in the place ([[mission-2-enemies]]); 20 markers ([[mission-2-map]]) |
| Unique movements | Each has its own procedural animation: the toad's hops and swelling throat, the shaman's waddle and trailing hat, the brute's heavy stride and swinging arms, the Overlord's slow stride, trailing cap and beating heart; a pose for every attack's windup and release |
| Glowing parts | An emissive mask from each model's texture: the toad's gems and belly, the shaman's hat spots, eyes and staff orb, the brute's eyes and shoulder mushrooms, the Overlord's spots, eyes, claws and heart; point lights and drifting spores on bones |
| At least two attack patterns | [[venom-spitter]]: Venom Glob with a lingering puddle, Toxic Spray, retreating hops. [[spore-shaman]]: Spore Burst, Fungal Bloom, Mend, Blink. [[mire-brute]]: Ground Slam, Mire Charge, Boulder Toss. [[mycelium-overlord]]: Claw Sweep, Spore Rain, Root Eruption, Summon, and below half health a roar and Mycelium Nova |
| Map review and fixes | A collision scan and an overlap check; path debris, ten props, two ruin walls and five trees removed; the trench along the hub terrace's lip filled ([[mission-2-map]]) |
| A boss cinematic | The seal cinematic now ends on the Overlord roaring, "Lord of the Whispering Mire" ([[missions]]) |

## Checked

In Studio playtests on the Windows PC with saving switched off in the place's copy (put back afterwards): all 20 enemies spawned on their floors; a frog's glob hit and left its puddle; two shamans alternated Burst and Bloom; a brute walked in and slammed (recorded, both fists overhead); the Overlord used Root Eruption, Spore Rain and Summon (two toads appeared) and its boss bar showed; the seal cinematic with the reveal and the roar (recorded); bones driven on all four kinds; no errors from the game's scripts on the server, and none on the client after an error hook went in (one earlier client line, "value of type boolean cannot be converted to a number", names no script and did not come back). Mission 1 checked after the change to spawning: its 15 enemies on their floors.

Not checked: a full run (guards down, three keys, the gate's cinematics fired by the server, the boss fought to the end and the completion), the brute's charge and toss and the shaman's Mend and Blink seen on screen, the Overlord below half health, phones, balance against a real player.

## Related

[[mission-2-enemies]] · [[mission-2-map]] · [[missions]] · [[enemy-behavior]]
