---
type: source
tags: [spells, progression, ui, balance, effects]
aliases: [Spells Market request, Spell shop request, Ready spells request, 30 runes request]
updated: 2026-12-09
reviewed: true
---
# The Spells Market, 30 runes and ten ready spells

On 2026-12-08 the owner asked for the Spells Market to sell spells instead of opening the forge. They wanted a full-screen shop in the style of Wands & Staffs, with tabs for spells, elements, behaviors and modifiers, so that players can buy ready spells or buy runes and forge spells themselves. They asked for seven more elements, behaviors and modifiers, and ten new ready spells with variety: projectiles of different kinds ("rocks, wind balls etc."), a couple of beams "like from dragon ball there was a kamehame", and area spells with a circle on the ground and a big effect. They wanted the best effects from their two VFX places, modified or made where needed, and real sound effects. Ready spells should cost more than their three runes, and the bigger the effect and damage, the higher the price. Their message and their answers to Claude's questions are in `raw/2026-12-08-feedback-spells-market.md`. The design built from them, approved by the owner, is `docs/superpowers/specs/2026-12-08-spells-market-design.md`.

## Current design

What the owner asked for, and where it is recorded now. Checkpoint 1 of three (the systems) was built by 2026-12-09, and checkpoint 2 (effects and sounds for the new runes) the same day.

| Request | Outcome | Page |
|---|---|---|
| The market's E opens a shop, not the forge | The Spell Merchant's "Browse spells" (E) opens the Spells Market; the counter's forge prompt is gone | [[spells-market]], [[lobby]] |
| A full-screen view like Wands & Staffs, with tabs for spells, elements, behaviors and modifiers | Built on the same view: "Spells Market", four tabs of ten, the purse, a detail panel with one button | [[spells-market]] |
| Seven more elements, behaviors and modifiers | Earth, Wind, Water, Nature, Light, Shadow, Arcane; Barrage, Nova, Wave, Orb, Beam, Meteor, Rain; Rapid, Shards, Siphon, Gravity, Lingering, Overcharge, Volatile. 30 runes, 1,000 combinations, six new status effects | [[elements]], [[behaviors]], [[modifiers]], [[status-effects]] |
| Ten new ready spells: projectiles, beams, area spells with a ground circle | Boulder Crash, Tidal Barrage, Gale Sphere, Thornstorm, Void Lance, Radiant Cannon, Absolute Zero, Meteor Storm, Thunder Judgement, Arcane Cataclysm | [[ready-spells]] |
| Ready spells dearer than their three runes, priced by effect and damage | 1,500 to 7,000 coins, each above its runes' total, which the data checks when it loads | [[ready-spells]] |
| "Maybe 3 free and then other must be bought and unlocked" | Fire, Projectile and None are free; every other rune and every ready spell is bought once, for good | [[progression]] |
| "Forging menu should open from forge button" | The forge opens from the HUD's Spellbook button, B or an empty slot, anywhere | [[hud-and-spellbook]] |
| Limit the combinations to about 100? | Claude advised keeping all 1,000 playable and painting one picture per element and behavior (100), with the modifier as a badge; the owner agreed | [[spell-system]], [[gui-art]] |
| Progress opens the shelves | Each rune and ready spell has a level; below it the shop shows "Level N" | [[progression]], [[spells-market]] |
| The best VFX from the two places, and sound effects | Checkpoint 2 (2026-12-09) gave the seven new elements every stage of their spells, Fire, Frost and Lightning their beams and waves (and Fire and Frost a strike from the sky), and the new modifiers and statuses their own effects, built from the first VFX place's pieces and from parts (the second place was never opened), and gave the new elements and behaviors their own sounds on a third sound sheet. Checkpoint 3 is to come: the ready spells' own look and sound, the rune icons and the paintings | [[effects-and-audio]], [[vfx-library]], [[audio]] |
| The tutorial: after the wand, buy a rune, then forge, then the training ground | The `rune` and `forge` steps | [[onboarding]] |

The owner's words for the tutorial's new steps are quoted in the design, not in the raw file: "extra step after buying wand direct player to buy one spell or element and then next step player should press and open forge and guide him to combine new spell in forge and then guide to training ground".

Claude proposed the seven new runes of each kind, the ten ready spells with their levels and prices, and rune prices of 150 to 1,400; the owner answered "all good". The proposal gave the runes levels 2 to 13. The design puts Frost, Burst and Chain at level 1, so that a new player's purse buys one of them in the tutorial.

## Decisions

- **2026-12-08 — Approach A: the rune system grows, and ready spells are data.** A ready spell is a recipe of three runes with a damage bonus and its own shape numbers, built by the same factory and cast by the same executors. *Why:* the owner, offered two ways: "go with A". Every ready spell then follows the rules already tested for forged spells ([[ready-spells]]). *Instead of:* B, a script for each ready spell.
- **2026-12-08 — Three checkpoints.** First the systems (data, executors, statuses, ownership, saving, the shop, the forge, the HUD, the tutorial), with the new runes in plain tinted effects; then effects and sounds for every new rune; then the ready spells' own look and sound, the 21 rune icons and the 110 paintings. *Why:* each part can be playtested and committed with the wiki on its own, and the art needs the systems to show it.

## Related

[[spells-market]] · [[ready-spells]] · [[elements]] · [[behaviors]] · [[modifiers]] · [[progression]] · [[onboarding]] · [[hud-and-spellbook]] · [[spell-system]]
