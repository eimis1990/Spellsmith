---
type: source
tags: [enemies, combat, workflow]
aliases: [Forest Path Studio rigs, Mission 1 enemy animation]
updated: 2026-12-08
reviewed: true
---
# Animated Forest Path enemies in Studio

The owner asked to replace the four Mission 1 enemy models and make their motion feel dynamic and smooth. The request is preserved in `raw/2026-12-08-animated-forest-path-enemies.md`. The Blender designs are in [[forest-path-enemy-models-2026-12-08]].

## Current design

The mission takes its rigs from `ServerStorage.Spellsmith.EnemyModels`. These counts come from the installed Studio templates. MeshParts that share a joint and a finish are combined during export.

| Enemy | Roblox model ID | MeshParts | Moving joints | Motion in combat |
|---|---:|---:|---:|---|
| [[green-slime]] | 134463740176376 | 10 | 2 | Hops stretch the jelly and the fern trails the landing. A short forward bump marks contact. |
| [[frost-slime]] | 82009040114724 | 10 | 2 | The heavier ice crest tilts less than the fern. The slowing aura follows the physics root. |
| [[armored-golem]] | 82598419922036 | 14 | 8 | Opposing strides and a rolling waist give way to a two-fisted lift, a ground strike and recovery. |
| [[crystal-guardian]] | 111392302459572 | 72 | 32 | Six legs step in alternating groups of three. The high pincer strikes, the blue spines fan for crystal rain, and the claws open to summon. |

Run the Blender enemies target to regenerate the four Studio GLBs and `EnemyImportData.luau`. The mesh finish, centre and joint origins are recorded in the manifest. After syncing scripts, run `studio/build_enemies.luau` in Edit mode to rebuild the library from the model IDs. The installer checks the pieces, their centres and the assembled height before swapping the library. A server starting without the folder also builds it from the IDs.

One desktop player entered the mission through the lobby portal. The run spawned seven green slimes, four frost slimes, two golems and one Guardian. All 106 distinct mesh pieces loaded on the client. The slimes hopped, changed shape and made melee contact. The golem chased and slammed. The Guardian scuttled 13 studs with alternating knee movement and used slam, rain and summon in sequence. The raised pincer was retuned after its first test strike passed below the court. Two starter-wand casts defeated a green slime and advanced the objective to 1/14. Leaving cleared the encounter, and entering again produced 14 fresh rigs with the tally at zero. The playtest used a temporary in-memory progression session, waived the tutorial entry check and increased the test character’s health to observe repeated attacks. Enemy stats were the normal mission values. Studio returned to Edit with normal progression restored. Team Create version 81 contains the rigs, and all 45 scripts matched the working tree.

## Decisions

- **2026-12-08 — Use the Blender rigs throughout Forest Path.** Animate the artwork on each client from replicated movement and server attack timestamps. *Why:* a hop can settle across multiple frames and a fist can land with the warning disc. *Instead of:* rigid placeholder bodies or sending joint transforms every AI tick.

## Related

[[mission-1-forest-path]] · [[enemy-behavior]] · [[asset-kit]] · [[open-questions]]
