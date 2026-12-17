---
type: entity
tags: [enemies, effects, workflow]
aliases: [Tower enemies, TowerEnemyModels, TowerEnemyData, stages 31 to 60 enemies, tower_enemies]
updated: 2026-12-17
reviewed: true
---
# Tower enemies

The endless tower's enemies of stages 31 to 60 (since 2026-12-16, [[endless-tower]]), made from the owner's five Tripo models (`raw/2026-12-16-feedback-tower-to-sixty.md`): two minions, the [[cinder-scamp]] and the [[frost-shardling]], and three bosses, the [[pyroclastic-djinn]] (stage 40), the [[glacial-titan]] (stage 50) and the [[soulreaver-lich]] (stage 60). Two more minions are scaled copies of these rigs: the Cinder Brute (the Scamp at 1.65) and the Crypt Wraith (the Lich at 0.34). They are built as [[mission-2-enemies]] and [[mission-3-enemies]] are (one skinned mesh bent by bones on the client, an emissive mask drawn from its own texture, a brain of telegraphed attacks), with three things new: materials, a normal map, and staffs in the bosses' hands.

## Current design

**From model to game**

| Step | Where |
|---|---|
| 1. Build | `assets/models/tower_enemies/build.py` (headless Blender) runs Mission 2's `build.py` with `tower_enemies/specs.py`; writes `tower_enemies/build/<Kind>/` (not committed): the GLB, colour, emissive, roughness, metalness and normal maps, renders, `rig.json` |
| 2. Upload | `assets/models/tower_enemies/upload.py`: the GLB as a Model (Open Cloud), the four maps as images (the MCP's `upload_image`) |
| 3. Data | `assets/models/tower_enemies/write_data.py` → `src/ServerStorage/Spellsmith/TowerEnemyData.luau` (maps, lights, particles, staffs, variants) |
| 4. Assemble | `studio/build_mission2_enemies.luau` with `local MISSION = "Tower"` (Studio Edit) → `ServerStorage.Spellsmith.TowerEnemyModels`, kept in the place: the five rigs and the two variants |
| 5. Spawn | `EnemyService.luau` (`template` looks in `TowerEnemyModels` too) |
| 6. Animate | `EnemyAnimation.client.luau`: `cinderScamp`, `frostShardling`, `pyroDjinn`, `glacialTitan`, `soulLich`; a variant is posed as its original (`ArtKind`), a staff follows its hand (`StaffGrip`) |

**Materials, not shine** (the owner: "not just to be shiny but to have logical texture"). Tripo's own roughness and metal map called the ice metal (60 % on the Titan) and the lava rock half-polished, and had no occlusion: the build ignores it. It reads each texel's material from the colour map instead (`surface` in the specs, `surface_maps` in the pipeline): the first rule by hue, saturation and value that takes the texel gives its roughness and metalness, glowing texels get their own, and the colour's fine detail roughens or smooths it a little.

| Set | Rules (roughness, metalness) |
|---|---|
| Lava (Scamp, Djinn) | charred basalt (dark) 0.94, 0; the crust by the cracks 0.86, 0; anything else 0.9, 0; the glowing lava 0.55, 0 (a soft sheen under its own light) |
| Ice (Shardling, Titan) | fur and snow (bluish white) 0.93, 0; leather straps and fur's shadows 0.8, 0; clear bright ice facets 0.12, 0; the body's blue ice 0.24, 0; glowing ice 0.1, 0 |
| Lich | bone and horn 0.58, 0; chains, shackles and lantern iron 0.38, 0.85; the violet robe 0.96, 0; anything else 0.88, 0; glass, gems and the ghostly hem 0.18, 0 |

**The normal map** (`bake` in the specs): before decimation the full model (about 5 million triangles) is kept, and its surface, with Tripo's own normal map on it, is baked onto the light mesh as a tangent-space normal map (Cycles on the graphics card, OptiX on the Windows PC; cage 1.2 % of the height, rays 4 %). Steep normals, where a ray hit a neighbouring spike, are pulled back towards the surface (`tame_normals`: 6 % of the Scamp's texels, 16 % of the Lich's). Each model builds in under two minutes.

**The rigs**

| | Cinder Scamp | Frost Shardling | Pyroclastic Djinn | Glacial Titan | Soulreaver Lich |
|---|---|---|---|---|---|
| Source | `cinder-scamp.glb` | `frost-shardling.glb` | `pyroclastic-djinn.glb` | `glacial-titan.glb` | `soulreaver-lich.glb` |
| Turned (degrees about Z) | 180 (it faced +Y) | 180 | -90 (it faced +X) | 180 | 180 |
| Height, studs | 5.5 | 6.5 | 24.0 (16.8 wingspan) | 26.0 | 24.0 |
| Triangles (budget) | 8,729 (9,000) | 8,730 (9,000) | 18,914 (19,500) | 18,914 (19,500) | 18,915 (19,500) |
| Bones (with Root) | 18: hips, chest, head, arms with claws, legs with feet, tail and tail tip | 17: as the Scamp's, one tail bone | 18: hips, chest, head, a wing each side, arms with hands, legs with feet | 16: hips, chest, head, arms with hands, legs with feet | 13: hips, the robe, chest, head, arms with hands, a lantern each side |
| Pinned to one bone | – | – | each wing above the shoulder plates (rigid, flapped from its root); the horns and crown | the helm and horns | the horns and hood's peak; each lantern's glass and iron below its pauldron (it swings from its hook) |
| Glowing | the lava seams, flames, eyes | the brightest ice and the eyes, faint along the facets | the lava seams, the flame wings and crown | the brightest ice, eyes and gems | the lanterns, eyes, gems, ribs' glow, the hem's ghost-flame |
| Glowing texels / `EmissiveStrength` | 23.1 % / 2.2 | 25.8 % / 1.2 | 38.3 % / 2.0 | 14.6 % / 1.1 | 9.5 % / 2.4 |
| Point lights | chest core, crest, tail flame | eyes, core | heart (16), eyes, crown, both wings | eyes, belt gem, left fist | eyes, both lanterns, ribs, hem |
| Particles | flames on the crest and tail tip, embers off the chest | frost mist off the shoulders, snow | tall flames on the crown and both wing tips, embers off the body and left hand | frost mist off the shoulders and both fists, snow round its head | soulfire in both lanterns, wisps from the hem and horns |
| Staff | – | – | Jeweled Crescent (Staff04) × 2.6, right hand | Silver Horns (Staff02) × 3.2, right hand | – |
| Variant | Cinder Brute × 1.65 (9.1 studs) | – | – | – | Crypt Wraith × 0.34 (8.2 studs) |
| Roblox model | 138116910263061 | 71088315971753 | 115482497079988 | 104022155451582 | 117835198889464 |
| Glow mask | 125642286493467 | 121050828237537 | 137524783542350 | 111064340875338 | 100419306141220 |
| Normal / roughness / metalness | 137798706859318 / 132515931721444 / 102983220905783 | 117960553501780 / 111582673301679 / 102471509979923 | 102952952167229 / 130698915865120 / 102983220905783 | 99983176633416 / 79212333652525 / 102983220905783 | 95427101983448 / 121127207162301 / 134620468260489 |

The three all-zero metalness maps came back as one image. Joints were read off gridded renders from four sides and slices of each model's vertices in the turned frame; every test pose (`pose.png`) bent without tearing.

**Staffs** (`staff` in the specs, `attachStaff` in `build_mission2_enemies.luau`): a clone of the game's staff from `ServerStorage.Spellsmith.Staffs`, its effects from `SpellsmithVFX.Items` with it, enlarged (`ScaleTo` grows its particles too; the build shrinks them back to scale ^ 0.6, so a 3.2 times larger sparkle does not hide the staff's head), its pieces welded to its grip, upright through the fist. A Motor6D `StaffGrip` joins the skin to the grip and carries the hand bone's name and the grip's place in that bone's frame; the client sets its `Transform` every frame after the pose, so the staff follows the hand through every swing and cast.

**Variants** (`variants`): a copy of the built rig scaled with `ScaleTo` (bones, particles) and its lights' ranges by hand (`ScaleTo` leaves them), its `MeshBottom` and `MeshHeight` measured again, and an `ArtKind` attribute naming the rig it came from, which the client poses it as; its stride and breath are its own kind's (`STRIDE`, `BREATH`).

**Particle presets** added to `build_mission2_enemies.luau`: `embers`, `flames` and `soulfire` (the enchant auras' flame flipbook, upright), `frost` and `wisps` (the soft glow, faint), `snow`; a particle may carry a size scale (a boss's flames are bigger).

**Rebuild**

```
& "C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe" -b --factory-startup --python assets/models/tower_enemies/build.py -- CinderScamp <path to cinder-scamp.glb>
python assets/models/tower_enemies/upload.py <studio id> <creator user id> CinderScamp
python assets/models/tower_enemies/write_data.py
```

then `tools/push_src.py`, and `studio/build_mission2_enemies.luau` with `MISSION = "Tower"` in Edit mode (the bridge is not needed: its text can go straight to the MCP's `execute_luau`).

**Checked on 2026-12-16** (the Windows PC; saving switched off in the place's copy, test saves restored past stages 34 to 59, the owner's save unwritten): the five rigs and two variants built and looked at in Studio, side by side and close up (matte lava rock and glowing seams, glossy ice and matte fur, bone, iron and cloth; both staffs in the right fist, the Silver Horns' head clear once its sparkle was toned down); in playtests every new kind fought in its stages: the Djinn's volley, meteors, flame waves, slam, summons and, below half health, its Inferno Nova; the Titan's spears, hail, lances, stomp and its slowing frost; the Lich floating, its swelling Soulfire Orb (white at first, a deeper green since), graves, beams, sweep, wraiths; Scamps and Brutes at stage 35, Shardlings with Frost Slimes and a Crawler at 45, Wraiths, a Brute and a Shardling at 55; health at the stage's strength (a Scamp 525 at stage 35, a Shardling 1,037 at 50, the Lich 15,512 at 60). `check_casts.luau`'s "tower:" boss stages (all six), the lap past arena 60, Continue, the jump stone, the gates and Stage 1 pass; no errors from the game's scripts on either side. Not verified: a phone, two players, the numbers' balance with a wizard of the stage's level.

**In Mission 4** (since 2026-12-17): all seven kinds are Mission 4's enemies too, from its markers at strength 1 (the Titan and the Djinn at 0.65); the models are the same `TowerEnemyModels` ([[mission-4-map]]).

## Decisions

- **2026-12-16 — Materials from the colour map, not Tripo's map.** *Why:* the owner: lava "should have none shiny lava surface with a glowing lava orange"; Tripo's map made the ice metal and the rock half-polished. Rules by colour give matte rock, glossy ice, dry bone, iron chains and dull cloth. *Instead of:* Tripo's roughness and metal, or one roughness for a whole creature.
- **2026-12-16 — A baked normal map for the tower's enemies.** *Why:* decimating five million triangles to 9,000 or 19,500 flattens the cracks, plates and fur Tripo modelled; the bake keeps that relief for the light. Mission 2's and 3's specs have none and build as before. *Instead of:* Tripo's normal map, which belongs to the full mesh's UVs.
- **2026-12-16 — Staffs on a motor that follows the hand.** *Why:* the owner's idea of the bosses holding the game's staffs; a motor moved each frame keeps the staff in the fist without bones or weights in the staff. *Instead of:* welding the staff to the skin, which would not move with the arm.
- **2026-12-16 — Two minions from scaled copies.** Recorded on [[cinder-scamp]] and [[soulreaver-lich]].

## Related

[[endless-tower]] · [[tower-map]] · [[mission-2-enemies]] · [[mission-3-enemies]] · [[enemy-behavior]] · [[cinder-scamp]] · [[frost-shardling]] · [[pyroclastic-djinn]] · [[glacial-titan]] · [[soulreaver-lich]] · [[feedback-2026-12-16-tower-to-sixty]] · [[mission-4-map]]
