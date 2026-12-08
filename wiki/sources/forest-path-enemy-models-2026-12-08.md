---
type: source
tags: [enemies, workflow]
aliases: [Forest Path enemy models, Crystal crab selection]
updated: 2026-12-08
reviewed: true
---
# Forest Path enemy models

The owner selected the crab Guardian and requested Blender models of the four enemies in [[mission-1-forest-path]]. Their message is preserved in `raw/2026-12-08-forest-enemy-crab-selection.md`. The earlier golem and Guardian feedback is in [[feedback-2026-12-08-forest-enemy-silhouettes]].

## Current design

Open `assets/kit/spellsmith_enemies.blend` for the four editable collections at a common scale. Each faces −Y, stands on the XY plane and has a ground pivot. The Studio rigs use these four models throughout the mission. [[animated-forest-path-enemies-2026-12-08]] records the import, motion and playtest. The later slime and crab revisions are recorded in [[feedback-2026-12-08-slime-and-crab-models]]. The Blender models use object pivots for posing. Their GLBs contain static poses.

| Model | Editable features |
|---|---|
| [[green-slime]] | Faceted jelly dome, bead eyes and two folded fern fronds on a bent stem |
| [[frost-slime]] | Enlarged shared jelly profile and three swept ice blades |
| [[armored-golem]] | Broad silver breastplate and separate shoulders, elbows and hammer fists |
| [[crystal-guardian]] | Six jointed legs, two independently opening pincers, three large blue shell crystals, pink gem eyes with pupils and a pink heart |

Rebuild from the repo root on macOS with:

```sh
/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python-exit-code 1 --python assets/kit/kit.py -- --only enemies
```

The modeling definitions are in `assets/kit/enemies/`. The target saves the library, then renders a lineup and two sheets in `assets/kit/enemies/build/`, alongside a GLB per model exported at the origin. The source scripts are tracked. The Blender file, exports and review renders can be regenerated locally.

The following measurements come from reopening the finished library in Blender 5.2.3. Width, depth and height are the visible mesh bounds in design studs, at half a Blender unit per stud. Each export was reimported into an empty Blender scene and matched the original triangle count and bounds. Each source mesh was closed and had outward-facing normals.

| Model | Width × depth × height | Triangles |
|---|---|---:|
| Green Slime | 3.90 × 2.68 × 2.95 | 2,728 |
| Frost Slime | 4.17 × 3.35 × 3.53 | 1,906 |
| Armored Golem | 9.13 × 3.55 × 7.20 | 730 |
| Crystal Guardian | 13.26 × 7.80 × 8.09 | 2,188 |

## Decisions

- **2026-12-08 — Model the four Forest Path enemies and use the crystal crab for the boss.** The slime pair use the fern and ice designs, and the golem follows the simplified block-fist concept. *Why:* the owner selected the crab and asked to build the set. *Instead of:* the upright gem, crouching beast and owl Guardian concepts.

## Related

[[asset-kit]] · [[mission-1-forest-path]] · [[open-questions]]
