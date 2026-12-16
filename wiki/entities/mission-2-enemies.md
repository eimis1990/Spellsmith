---
type: entity
tags: [enemies, effects, workflow]
aliases: [Mission 2 enemies, Whispering Mire enemies, Skinned enemies, Mission2EnemyModels, Tripo enemies]
updated: 2026-12-16
reviewed: true
---
# Mission 2 enemies

The four new enemies of the [[mission-2-map|Whispering Mire]], made from the owner's four Tripo models after their lineup image: the [[venom-spitter]], the [[spore-shaman]], the [[mire-brute]] and the boss, the [[mycelium-overlord]]. The [[green-slime]] from Mission 1 joins them. Unlike Mission 1's rigs, each is one skinned mesh bent by bones, its glowing spots lit by an emissive mask drawn from its own texture, and its mind is a "brain" with at least two attack patterns ([[enemy-behavior]]).

## Current design

**From model to game**

| Step | Where | What |
|---|---|---|
| 1. Build | `assets/models/mission2_enemies/build.py` (headless Blender), numbers in `specs.py` | Imports the source GLB; welds the vertices glTF split along every UV seam (without it the mesh fell into 539 pieces, decimation and weights treated each UV island alone and the skin tore when bent); turns it to face −Y; scales it to its height (1 Blender unit = 1 stud) and stands it on z = 0; decimates it to its triangle budget; scales the colour map to 1024; draws the glow mask; builds the armature (a Root bone at the origin that deforms nothing, as Roblox asks); binds with Blender's automatic weights; gives small loose shells the weights of the body under them; pins rigid pieces (a staff, a hat, a cap, shoulder mushrooms) to one bone, chosen by position and by the texture's colour under the vertex; keeps at most 4 influences; exports a GLB with the skin. Also renders a rest pose, a test pose and the glow mask to check |
| 2. Upload | `assets/models/mission2_enemies/upload.py` | The GLB as a Model through Open Cloud (the importer makes the colour map an image of its own), the glow mask through the MCP's `upload_image`. Ids are kept in `build/ids.json` |
| 3. Data | `assets/models/mission2_enemies/write_data.py` → `src/ServerStorage/Spellsmith/Mission2EnemyData.luau` | Model and mask ids, glow strength, height, the lights and particles to hang on bones, positions turned from Blender (x, y, z) into the imported model's space (−x, z, y) |
| 4. Assemble | `studio/build_mission2_enemies.luau` (Studio Edit) → `ServerStorage.Spellsmith.Mission2EnemyModels` | Loads each model; keeps only its MeshPart, renamed `Skin` (the importer's `InitialPoses` folder and `AnimationController` go); a `SurfaceAppearance` with the imported colour map and the mask as `EmissiveMaskContent`; a `PointLight` or a particle emitter on small `Glow…` bones under the bones they follow; the pivot at the feet's centre set as the skin's `PivotOffset` (a `WorldPivot` alone did not reach clones, which then stood half sunk). Kept in the place: `SurfaceAppearance` maps can only be set in Studio |
| 5. Spawn | `EnemyService.luau` (`template`, `buildEnemy`) | Clones the template, welds the skin to the enemy's invisible root, adds the type's colliders |
| 6. Animate | `EnemyAnimation.client.luau` (`registerSkinned`, one function per kind) | Every frame, near the camera: sets each bone's `Transform` from a pose written in the model's own axes (each bone's rest orientation is read once, so how the importer turned it does not matter); hats, caps and shoulder mushrooms trail the body on a spring; lights pulse with breath and attacks |

**The four rigs**

| | Venom Spitter | Spore Shaman | Mire Brute | Mycelium Overlord |
|---|---|---|---|---|
| Source | `venom-spitter.glb` | `spore-shaman.glb` | `mire-brute.glb` | `mycelium-overlord.glb` |
| Turned (degrees about Z) | 0 | 135 (it faced a diagonal) | 0 | 90 |
| Height, studs | 4.2 | 6.8 | 11.0 | 22.0 |
| Triangles (budget) | 6,790 (7,000) | 7,760 (8,000) | 9,700 (10,000) | 17,459 (18,000) |
| Bones (with Root) | 14 | 10 | 16 | 17 |
| Pinned to one bone | – | staff, hat, hat tip | shoulder mushrooms | cap, pauldrons' mushrooms, pauldrons |
| Glowing | the gems on its back (bright green), its belly and throat (softer) | the hat's spots, the gills, the eyes, the staff's orb | the amber eyes, the blue shoulder mushrooms | the cap's and pauldrons' spots, the eyes, the claws and gauntlet crystals, the heart crystal |
| Glowing texels | 13.8 % | 6.9 % | 3.0 % | 17.1 % |
| `EmissiveStrength` | 1.5 | 2.2 | 2.2 | 2.4 |
| Point lights | belly (green) | orb, eyes (cyan) | eyes (amber), both mushrooms (blue) | heart (violet, range 12), eyes, both claws |
| Particles | green motes rising off its back | spores from the hat, sparkles at the orb | spores from both mushrooms | spores drifting from under the cap, sparkles at the heart, spores from the pauldrons |
| Roblox model | 105658450424114 | 92938114913168 | 86323983549540 | 83853516099321 |
| Glow mask image | 110657649231273 | 98212082073095 | 88199206384511 | 122138195342816 |

Imported, 1 Blender unit arrived as exactly 1 stud and the creature faced −Z, the way an enemy's root looks. The glow mask is drawn twice over: from the colour map (texels whose hue, saturation and value fall in the kind's ranges, `glow.colors` in `specs.py`) and from regions of the body (the faces a test picks, rasterised into UV space: the frog's belly, the Overlord's heart crystal), grown 2 texels and softened. Emissive light adds to the light falling on the surface and is multiplied by the colour map, so a spot glows in its own colour; the place's Bloom carries it.

**Rebuild**

```
& "C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe" -b --factory-startup --python assets/models/mission2_enemies/build.py -- VenomSpitter <path to venom-spitter.glb>
python assets/models/mission2_enemies/upload.py <studio id> <creator user id> VenomSpitter
python assets/models/mission2_enemies/write_data.py
```

then `tools/push_src.py` and `studio/build_mission2_enemies.luau` in Edit mode. A build takes about 1.5 minutes. The source GLBs (about 150 MB each) and the `build/` folder are not in the repo.

**Steps the endless tower's enemies added** (since 2026-12-16, [[tower-enemies]]; a spec without them builds as before, and Mission 2's and 3's have none): `cut` (deletes a prop modelled into the mesh, by position, before decimation), `surface` (roughness and metalness maps from the colour map's colours, `roughness.png` and `metalness.png`), `bake` (the full-detail mesh's relief baked onto the light one as a tangent-space normal map on the graphics card, its steep misses softened: `normal.png`). The upload takes each map that exists; the data module gets `normal`, `roughness`, `metalness`, a boss's `staff` (one of the game's staffs, enlarged, in a hand) and `variants` (scaled copies under other names); the Studio step (`MISSION = "Tower"`, folder `TowerEnemyModels`) sets the three maps on the `SurfaceAppearance`, hangs the staff on a Motor6D the client moves with the hand, builds the variants, and has six more particle presets (`embers`, `flames`, `frost`, `snow`, `soulfire`, `wisps`).

## Decisions

- **2026-12-13 — Skinned meshes, not rigid pieces.** Each enemy is one mesh with bones and blended weights, bent on the client. *Why:* the owner asked for them to be "rigged nicely" with "nice unique movements"; organic models (a toad's legs, a robe, a cap on a trunk) show seams when cut into rigid pieces. *Instead of:* Mission 1's method, a MeshPart per moving piece on Motor6Ds ([[animated-forest-path-enemies-2026-12-08]]).
- **2026-12-13 — Glow from an emissive mask drawn from the model's own texture.** *Why:* the owner named the glowing parts (the shoulder mushrooms, the staff, the frog's belly); the texture already paints them, so the mask follows the art exactly, with no extra geometry. *Instead of:* separate Neon pieces cut out of the mesh, which crack against it and cannot carry the painted detail.
- **2026-12-13 — The Overlord's heart light at range 12 and brightness 1.1.** *Why:* at 18 and 2.0 it dyed the whole body pink in a playtest. *Instead of:* a light that outshone the texture.
- **2026-12-13 — Weld the seams before anything else.** *Why:* the first frog's test pose tore at every UV seam. *Instead of:* decimating and weighting the mesh as glTF delivers it, split along its UV islands.

- **2026-12-13 — The pipeline serves Mission 3 too.** `build.py`'s `main` takes the specs and folder, `upload.py` its folder and label, `write_data.py`'s `write` its specs, folder and module, and `studio/build_mission2_enemies.luau` its `MISSION`; Mission 2's data came out the same byte for byte ([[mission-3-enemies]]). *Why:* Mission 3's four enemies are built the same way. *Instead of:* a copy of each script.
- **2026-12-16 — The pipeline serves the endless tower too, with materials, a normal map and staffs.** *Why:* the owner wanted the tower's new enemies "not just shiny"; the steps are options of the same pipeline, so the earlier specs are untouched ([[tower-enemies]]). *Instead of:* a third pipeline.

## Related

[[enemy-behavior]] · [[mission-2-map]] · [[mission-3-enemies]] · [[venom-spitter]] · [[spore-shaman]] · [[mire-brute]] · [[mycelium-overlord]] · [[asset-kit]] · [[feedback-2026-12-13-mission-2-enemies-and-map]]
