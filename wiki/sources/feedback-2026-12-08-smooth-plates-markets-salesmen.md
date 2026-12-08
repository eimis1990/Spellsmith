---
type: source
tags: [map, ui]
aliases: [Smooth plate and banners request, Market fixes request, Salesmen request]
updated: 2026-12-08
reviewed: true
---
# Feedback: a smooth gate plate and banners, tidier markets, salesmen, 2026-12-08

The owner's requests with a screenshot of the lobby. Before sending them, the owner had moved and removed a few pieces by hand in Studio, and asked that those changes stay. Stored unchanged at `raw/2026-12-08-feedback-smooth-plates-markets-salesmen.md`.

## Current design

**What the owner asked for**

- Take the stud texture off the "Mission 1" plate ("table") and off every flag: some banners on the walls had it.
- On each market's sign the stars sat beside the gold diamonds at both ends instead of in them. Fix that.
- Make the counter front, three plain panels and one star, look nicer.
- Put a salesman NPC in each market.
- Do not revert the owner's hand edits in Studio.

**What changed because of it**

| Request | Change | Page |
|---|---|---|
| Smooth plate | The gate plate's gold frame, its ends and its purple panel (part `Sign`) are built without studs (`gate_sign_arch` in `kit.py`) | [[mission-gate]], [[asset-kit]], [[art-style]] |
| Smooth flags | `lc_banner_north_star` is in `Kit`'s `NO_STUDS`: the 14 banners (2 in the lobby, 12 in Mission 1's stonework) are smooth cloth | [[asset-kit]], [[art-style]] |
| Stars in the diamonds | The sign's two stars moved to x ±6.25, the centres of its end diamonds, and grew a little | [[asset-kit]] |
| Nicer counter front | Three framed wooden panels over a dark kickboard under a gold band: plank panels with gold rivets at the sides, and in the middle a purple panel with a gold diamond medallion and a star. The stall went from 100 to 130 parts | [[asset-kit]], [[lobby]] |
| Salesmen | Two avatars made with Roblox's avatar generator, one behind each counter on a hidden step: the Spell Merchant (a white-bearded wizard) and the Wand Merchant (an apron and cap). They loop the standard idle (`Salesmen.server.luau`) | [[lobby]], [[architecture]] |
| Keep the hand edits | Every fix was applied to the placed models in Studio, part by part, and to the kit source for the next build. `studio/build_map.luau` was not run: it would rebuild the world and undo the hand edits | [[lobby]], [[open-questions]] |

## Decisions

- **2026-12-08 — Ingested.** The resulting decisions are on [[lobby]], [[asset-kit]], [[mission-gate]] and [[art-style]].

## Related

[[lobby]] · [[mission-gate]] · [[asset-kit]] · [[art-style]] · [[architecture]] · [[open-questions]]
