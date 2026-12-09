---
type: source
tags: [ui, progression]
aliases: [Illustrated gameplay HUD reference]
updated: 2026-12-09
reviewed: true
---
# Gameplay HUD reference

The owner supplied a gameplay layout and two sprite sheets for the [[hud-and-spellbook|HUD]]. The original request is in `raw/2026-12-09-gameplay-hud-reference.md`. The three source images are in the local `assets/ui/hud/source/` folder.

## Current design

The layout places the portrait, vitals and experience at top left, instructions on a parchment banner, the compass and wallet at top right, and spell slots at bottom centre. One sheet provides a three-socket wand tray and a four-socket staff tray. The other supplies the portrait bezel, scrolls, resource bars, compass, wallet and sign. Studio Admin goes in the lower-left corner.

## Decisions

- **2026-12-09 — Match the equipped item.** Use the three- and four-socket illustrations and bind their contents to the selected equipment. *Why:* both equipment types have their own loadout and artwork. *Instead of:* a permanent fourth socket on wands.

## Related

[[hud-and-spellbook]] · [[gui-art]] · [[equipment]] · [[training-dummy]]
