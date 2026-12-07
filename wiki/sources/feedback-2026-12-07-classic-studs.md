---
type: source
tags: [workflow]
aliases: [Classic studs request, Resurface plugin request, Small studs request]
updated: 2026-12-07
reviewed: true
---
# Feedback: small classic studs with the Resurface plugin, 2026-12-07

The owner disliked the round stud texture and asked for small, real-looking studs on the assets. They had installed the Studio plugin Resurface for it and asked whether Claude can use plugins. Stored unchanged at `raw/2026-12-07-feedback-classic-studs.md`.

## Current design

**What the owner asked for**

- Studs that look like real small studs, instead of the drawn circles.
- To use the Resurface plugin (by cxmeel) for it.

**What changed because of it**

| Request | Change | Page |
|---|---|---|
| Small real studs | The "Studs" MaterialVariant now uses the classic Studs surface maps that Resurface uses, one stud per stud of surface; the drawn images are no longer used | [[art-style]] |
| Use the plugin | The Studio MCP cannot press the plugin's buttons: Resurface is not in its list of plugin actions. Its code was read instead. It makes a MaterialVariant from two images, so `studio/build_map.luau` now gives the game's own variant the same images, and every rebuild keeps them | [[art-style]], [[asset-kit]] |

## Decisions

- **2026-12-07 — Ingested.** The resulting decision is on [[art-style]].

## Related

[[art-style]] · [[asset-kit]] · [[open-questions]]
