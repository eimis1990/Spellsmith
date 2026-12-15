---
type: source
tags: [ui, map, progression]
aliases: [Compact notification feedback, Boss gate tidy feedback, Spellbook tutorial request, Guide card look feedback, Generated UI art request]
updated: 2026-12-15
reviewed: true
---
# Feedback 2026-12-11: compact notifications, Mission 1's path and gate, a Spellbook tutorial, generated UI art

Two owner messages, stored unchanged in `raw/2026-12-11-feedback-notification-gate-spellbook-tutorial.md` (with three screenshots) and `raw/2026-12-11-feedback-guide-card-generated-ui.md`. The three screenshots (the level-up panel under the guide card; the path, river and low walls in front of the Boss Gate; the Boss Gate) show Mission 1's map, which is built with the licensed map pack, so since 2026-12-15 they are kept on the owner's PC only: they are git-ignored and are in none of the commits on GitHub ([[studded-map-pack]]).

## Current design

**What was asked**

- The level-up panel covered the middle of the screen under the guide card: a compact toast instead, top middle or beside the Spellbook button.
- Mission 1: the rocks and loose pieces off the path; the low walls either side of the Rune Bridge joined to it.
- The Boss Gate nicer and cleaner, joined to the walls on both sides.
- A first-time Spellbook tutorial that stops the action and guides the player to open the book, choose an Element, a Behavior and a Modifier, and a slot, and forge the spell.
- Then: the guide cards did not look like the game (a purple panel, the key chip covering the text, its letter unclear); after a parchment-scroll version, "poor quality": generate the missing UI art with fal.ai's Nano Banana 3, and generate the Teleport and Shield buttons properly too.

**What came of it**

- The notification is a toast on the HUD's parchment nameplate beside the Spellbook button ([[hud-and-spellbook]]).
- Mission 1's paths cleaned, the bridge walls and cliffs joined, the Boss Gate's joints and calmer bars ([[missions]]).
- The first-forge walkthrough ([[onboarding]]).
- Generated guide card, key chip, "Got it" button and ability buttons ([[gui-art]], [[hud-and-spellbook]]).

## Related

[[hud-and-spellbook]] · [[onboarding]] · [[missions]] · [[gui-art]] · [[combat-and-controls]]
