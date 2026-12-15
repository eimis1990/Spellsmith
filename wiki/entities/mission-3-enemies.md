---
type: entity
tags: [enemies, effects, workflow]
aliases: [Mission 3 enemies, Crystal Spore Grotto enemies, Mission3EnemyModels, Grotto enemies]
updated: 2026-12-13
reviewed: true
---
# Mission 3 enemies

The four enemies of the [[mission-3-map|Crystal Spore Grotto]], made from the owner's four Tripo models after their lineup image (`raw/2026-12-13-art-mission-3-enemies.jpg`): the [[crystal-crawler]], the [[spore-stalker]], the [[crystal-wing-bat]] and the boss, the [[crystalline-spore-behemoth]]. They are built exactly as [[mission-2-enemies]] are: one skinned mesh bent by bones on the client, its glowing parts lit by an emissive mask drawn from its own texture, and a brain with at least two attack patterns ([[enemy-behavior]]).

## Current design

**From model to game**: Mission 2's pipeline ([[mission-2-enemies]]), with Mission 3's own numbers.

| Step | Where |
|---|---|
| 1. Build | `assets/models/mission3_enemies/build.py` (headless Blender) runs Mission 2's `build.py` with `mission3_enemies/specs.py`; writes `mission3_enemies/build/<Kind>/` (not committed) |
| 2. Upload | `assets/models/mission3_enemies/upload.py` runs Mission 2's upload with this folder's `build/` |
| 3. Data | `assets/models/mission3_enemies/write_data.py` → `src/ServerStorage/Spellsmith/Mission3EnemyData.luau` |
| 4. Assemble | `studio/build_mission2_enemies.luau` with `local MISSION = 3` (Studio Edit) → `ServerStorage.Spellsmith.Mission3EnemyModels`, kept in the place |
| 5. Spawn | `EnemyService.luau` (`template` looks in `Mission3EnemyModels` too) |
| 6. Animate | `EnemyAnimation.client.luau`: `crystalCrawler`, `sporeStalker`, `crystalWingBat`, `behemoth`; since 2026-12-13 a kind can also dim and brighten its painted glow on the client (`paint`: the SurfaceAppearance's `EmissiveStrength`) |

**The four rigs**

| | Crystal Crawler | Spore Stalker | Crystal-Wing Bat | Crystalline Spore Behemoth |
|---|---|---|---|---|
| Source | `crystal-crawler.glb` | `spore-stalker.glb` | `crystal-wing-bat.glb` | `crystalline-spore.glb` |
| Turned (degrees about Z) | 180 (it faced +Y) | 0 | -90 (it faced +X) | -90 |
| Height, studs | 6.5 (7.7 long) | 9.0 | 5.0 (7.8 wingspan) | 26.0 |
| Triangles (budget) | 8,729 (9,000) | 8,730 (9,000) | 6,788 (7,000) | 18,915 (19,500) |
| Bones (with Root) | 13: body, head, jaw, tail, two legs each side | 18: hips, chest, head, cap, back mushrooms, arms, legs (the left a step ahead of the right, each with its own joints) | 13: body, head, three wing bones each side, legs, tail | 14: hips, chest, head, arms with claws, legs |
| Pinned to one bone | the lower jaw | the cap; the mushrooms and pods on its back (by position and by not being bark) | – | the crown of crystals (to the head) |
| Glowing | eyes and mouth bright, the quartz spines softer | the caps' spots and gills, the magenta eyes, the green pods; the violet caps faintly | the eyes bright, the crystal wings softer | every crystal, the eyes, the heart crystal (a region of the chest) |
| Glowing texels | 17.9 % | 18.0 % | 40.0 % | 30.1 % |
| `EmissiveStrength` | 2.0 | 2.0 | 2.2 | 1.4 |
| Point lights | maw, spines (cyan) | eyes (magenta), cap (blue), pods (green) | eyes (cyan), wings (lilac) | heart (range 14), eyes, crown, both claws |
| Particles | glints off the top spine, motes at the mouth | spores from the cap, toxic spores rising off the pods | crystal dust from both wing tips | glints off the crown, sparkles at the heart, spores from the shoulders, dust from both claws |
| Roblox model | 114525346949945 | 116933004396755 | 96391145074228 | 90305584508007 |
| Glow mask image | 77006000250658 | 82502873917035 | 138689215424004 | 88375040285222 |

Joints were read off renders of each model from five sides on a stud grid, and slices of its vertices (the centre of each leg's or wing's cross-section by height). The test pose of each (`pose.png`) bent cleanly, without tearing. New particle presets in `build_mission2_enemies.luau`: `glint`, `toxic`, `dust`.

**Rebuild**

```
& "C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe" -b --factory-startup --python assets/models/mission3_enemies/build.py -- CrystalCrawler <path to crystal-crawler.glb>
python assets/models/mission3_enemies/upload.py <studio id> <creator user id> CrystalCrawler
python assets/models/mission3_enemies/write_data.py
```

then `tools/push_src.py`, and `studio/build_mission2_enemies.luau` with `MISSION = 3` in Edit mode. The upload of a glow mask came back empty once (the Spore Stalker's): run it again.

**Checked in Studio playtests on 2026-12-13** (the Windows PC, saving switched off in the place's copy): all 25 enemies and the boss spawned on their floors; a Spore Stalker's clouds slowed the player ("Spored"); Crawlers, Stalkers and Bats seen moving and attacking; the Bat's wings beating and its Screech pose; the Behemoth's sleeping pose, its awakening, slam, lances and nova poses held and captured; its fight recorded (rain, lances, spore clouds, the roar with bats and crawlers summoned); no errors from the game's scripts.

## Decisions

- **2026-12-13 — Mission 2's pipeline, reused, not copied.** Mission 2's `build.py`, `upload.py` and `write_data.py` take their specs, folder and module as arguments; Mission 3's scripts are thin wrappers. *Why:* the same steps with different numbers; one pipeline to fix. *Instead of:* a second copy of 400 lines.
- **2026-12-13 — The glow masks as Mission 2's, the bat's wings softer.** *Why:* the owner: "make them to glow where it make sense to glow"; the crystal spines, wings, crown and heart, the mushroom spots and the eyes are what glows in their art. The wings and the boss's many crystals glow at a share of full, or the whole creature would read as light.

## Related

[[mission-3-map]] · [[mission-2-enemies]] · [[enemy-behavior]] · [[crystal-crawler]] · [[spore-stalker]] · [[crystal-wing-bat]] · [[crystalline-spore-behemoth]] · [[feedback-2026-12-13-mission-3-crystal-spore-grotto]]
