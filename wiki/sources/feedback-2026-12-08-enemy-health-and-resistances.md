---
type: source
tags: [enemies, balance, spells]
aliases: [Enemy health and resistances request, Partial immunity request]
updated: 2026-12-08
reviewed: true
---
# Enemy health for a first mission, and a partial immunity for every enemy

The owner asked for two things about the enemies of [[mission-1-forest-path]]; their message is in `raw/2026-12-08-feedback-enemy-health-and-resistances.md`. They left the choice of each enemy's immunity to Claude: "look at enemy, what kind of type it is and decide".

## Current design

| Request | Outcome | Page |
|---|---|---|
| Check whether the enemies' health suits a first mission, which "shouldn't be too hard to pass" | The slimes stay at 35 and 90. The Armored Golem goes from 260 to 200 and the Crystal Guardian from 1500 to 1000 | [[enemy-behavior]], [[armored-golem]], [[crystal-guardian]] |
| Every enemy partly immune to some kind of spell, by what it is, "not full immunity but partly" | Each enemy resists one element: it takes a share of that element's damage and none of its status effect | [[enemy-behavior]], [[elements]] |
| An icy enemy resists spells that use ice | The Frost Slime takes a quarter of Frost damage, as before, and the Crystal Guardian half | [[frost-slime]], [[crystal-guardian]] |
| "so players wouldn't just shoot spells randomly" | Each enemy's plate says what it resists, in the element's colour; a resisted hit shows grey with "resist"; the boss bar says it too | [[enemy-behavior]], [[hud-and-spellbook]] |

## Decisions

The decisions, with the numbers behind them, are on [[enemy-behavior]] and the four enemy pages.

## Related

[[enemy-behavior]] · [[elements]] · [[status-effects]] · [[green-slime]] · [[frost-slime]] · [[armored-golem]] · [[crystal-guardian]]
