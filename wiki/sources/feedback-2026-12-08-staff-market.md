---
type: source
tags: [map, ui, effects]
aliases: [Staff market import]
updated: 2026-12-08
reviewed: true
---
# Staffs at the Wands Market

The owner requested all five [[wizard-staffs]] in Roblox Studio with their Blender motion. The original request is in `raw/2026-12-08-feedback-staff-market.md`.

## Current design

The [[lobby|Wand Merchant]] displays the full-length staffs on wall mounts behind the seller, following the [[feedback-2026-12-08-staff-wall-display|placement revision]]. The Staffs tab opens the same five models for inspection. Each staff’s central diamond turns around its own vertical axis once every eight seconds. Prices, equipment bonuses and ownership for staffs are still open under [[progression]].

## Decisions

- **2026-12-08 — Show the corrected Blender staffs at the existing merchant.** Use the grip-relative origins from the five GLBs to drive the physical display and shop previews. *Why:* the owner asked for the same floating-stone motion in both tools. *Instead of:* rotating whole crowns or assigning the shorter wands’ six-second idle to staffs.

## Related

[[wizard-staffs]] · [[lobby]] · [[hud-and-spellbook]] · [[effects-and-audio]]
