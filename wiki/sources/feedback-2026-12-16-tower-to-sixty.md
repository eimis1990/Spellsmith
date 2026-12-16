---
type: source
tags: [enemies, map, effects, progression]
aliases: [Tower to sixty request, Three new bosses, Feedback 2026-12-16 tower to sixty]
updated: 2026-12-16
reviewed: true
---
# Feedback 2026-12-16 (night): three new bosses, two new minions, the tower to sixty stages

The night of 2026-12-16 the owner sent five Tripo models (`cinder-scamp.glb`, `frost-shardling.glb`, `pyroclastic-djinn.glb`, `soulreaver-lich.glb`, `glacial-titan.glb`, kept in their Downloads folder, outside the repo) and three concept sheets (a minion reference sheet, the Frost Shardling's turnaround and a lineup of five bosses; kept on the owner's PC only, git-ignored, and described in the raw file): "3 new bosses and 2 new minions (but more powerful ones)" to make the tower longer with more interesting enemies; proper textures and materials, "not just to be shiny", lava matte with glowing orange, flame and ice effects; careful rigs with logical movements; two attacks for a minion, two or three for a boss and not all on the ground ("a blast, or arrow etc."); a boss every ten stages, six in all, sixty stages. A second message: the Djinn could hold the Jeweled Crescent and the Titan the Silver Horns, enlarged, and the last boss "could just shoot epic green fire bals, large ones". Saved unchanged in `raw/2026-12-16-feedback-tower-to-sixty.md`.

## Current design

| Asked | Built the same night |
|---|---|
| Three bosses, two stronger minions | The [[pyroclastic-djinn]] (stage 40), the [[glacial-titan]] (50), the [[soulreaver-lich]] (60, the last); the [[cinder-scamp]] and the [[frost-shardling]]; from the same rigs the Cinder Brute (the Scamp grown 1.65 times) and the Crypt Wraith (the Lich at a third), so each ten has enough kinds ([[tower-enemies]]) |
| Sixty stages, a boss every ten | Thirty new arenas with three looks, the Inferno, the Glacier and the Crypt ([[tower-map]]); `Config.Tower.arenas` 60; the arenas repeat from stage 61 ([[endless-tower]]) |
| "Not just shiny", lava matte with glowing orange, icy for the frost ones | Roughness and metalness read from each model's colours: matte basalt and a crust round glowing seams, glossy ice with matte fur, dry bone, iron chains, dull cloth; a normal map baked from the full-detail model keeps its relief; glow masks for the lava, the brightest ice, the soulfire ([[tower-enemies]]) |
| Orange flame effects, the same for the icy ones | Tall flames on the Djinn's crown and wing tips, flames on the Scamp's crest and tail, embers; frost mist pouring off the frost ones' shoulders and fists, snow; soulfire in the Lich's lanterns, wisps from its hem |
| Careful rigs, logical movement | Bones placed from gridded renders and slices of each model; the Djinn's wings and the Lich's lanterns rigid on their own bones; each enemy its own gait and a pose for every attack; the Lich floats with its robe trailing and its lanterns swinging |
| Minions two attacks, bosses two or three, not all on the ground | Each minion one attack at range and one up close; each boss four besides its summons, with projectiles, falling attacks and ground lines (fireball volleys, meteors, flame waves; ice spears, hail, frost lances; soulfire orbs, grasping graves, soul beams), a close attack and, below half health, a nova |
| The Djinn with the Jeweled Crescent, the Titan with the Silver Horns, enlarged | The game's own staffs, 2.6 and 3.2 times, in their right hands, following the hand through every pose, their own effects with them, toned down |
| The last boss's epic large green fireballs | The Soulreaver Lich's Soulfire Orb: a green fireball 6 studs across swells over its raised hands, falls on the player in the tower's biggest burst and leaves soulfire burning; three at once below half health |

**Claude's calls**: the boss order (fire at 40, ice at 50, the Lich at 60); the two scaled-copy minions and the Glacier's and Crypt's mixes of older kinds; every number (health, hits, ranges, a first guess each, [[open-questions]]); the material rules; the three looks.

## Decisions

- **2026-12-16 — Sixty stages, six bosses.** The owner's request; recorded on [[endless-tower]].
- **2026-12-16 — The bosses hold the game's staffs, the Lich throws huge green fireballs.** The owner's ideas; recorded on [[pyroclastic-djinn]], [[glacial-titan]] and [[soulreaver-lich]].
- **2026-12-16 — Materials from the colour map and a baked normal map.** Claude's way to meet "not just shiny"; recorded on [[tower-enemies]].

## Related

[[tower-enemies]] · [[endless-tower]] · [[tower-map]] · [[cinder-scamp]] · [[frost-shardling]] · [[pyroclastic-djinn]] · [[glacial-titan]] · [[soulreaver-lich]]
