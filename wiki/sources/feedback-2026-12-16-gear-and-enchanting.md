---
type: source
tags: [progression, ui, balance]
aliases: [Gear screen request, Enchanting request, Feedback 2026-12-16, Rune Forge reference, Character Equipment reference]
updated: 2026-12-16
reviewed: true
---
# Feedback 2026-12-16: build the gear screen and enchanting

On 2026-12-16 the owner asked what to build next, more enemies and bosses or something else. Claude recommended getting the tower to real players first, then Project 2 of the redesign, the gear screen and enchanting, before new enemies ([[feedback-2026-12-15-endless-tower-coop-gear]]). The owner chose Project 2 and asked for it to be planned and built in one go, with their first two pictures for it as inspiration, and handed Claude the open calls: "Take your own decisions to get the best result". Their one call: the staff, wand and cape slots are live, the others dark with a padlock instead of the word "Coming". Their aim: the best upgrade mechanics, a clear UI that shows how items change and what each upgrade adds, and a playtest with a visual check after each part (no crowding, no cramped or misaligned UI). Saved unchanged in `raw/2026-12-16-feedback-gear-and-enchanting.md`; the two pictures are kept on the owner's PC only (git-ignored) and described there.

## Current design

**What was asked, and what became of it** (built and checked that day: [[gear-and-enchanting]])

| Asked | Built |
|---|---|
| A gear screen after the "Character Equipment" picture: ten slots round the wizard | The Wizard Gear window's Gear tab: Head, Cape, Wings, Robe, Boots on the left, the weapon slots, Grimoire, Amulet, Ring on the right, the wizard's own avatar turning in the middle with Power, health and mana, a pane for the chosen slot |
| "staff, wand and cape" live, "other items ... in dark and with a lockpad icon" | The weapon slots (one per wand or staff carried) and the Cape are live; the seven others are dark silhouettes under a padlock with their name; Weapon II says "Unlocks at level 8" until then |
| Upgrades after the "Rune Forge" picture, which "players should easily understand" | The Enchant tab: the item turning over magic circles, "+7 → +8", every stat before and after with the gain in green, the cost in essence and coins with what the wizard has, one Enchant button; a celebration, bigger when a new look is reached |
| "how items changes and what is added after each upgrade" | A new look every five levels (Glowing, Radiant, Blazing, Ascended) in the window and on the item in the world for every player; the pane's line of what the enchantment adds |
| A playtest and a visual check after each part | Every tab captured on a desktop and an emulated iPhone 16 Pro, the celebration and the essence's flight recorded at real speed, the glow by day; ten "gear:" checks; the progression, HUD, first-minute, owner, tutorial and tower checks again, all passing |

**Claude's calls** (the owner's word to decide): one window with three tabs in the Stats button's place; a level per slot rather than per item; each weapon slot its own level; 4% damage and 3 mana a weapon level, 12 health and 1% defense a Cape level, +20 at most; 40 × L² coins and 10 × L essence a level; no success rate; essence from the tower only, never sold; owned gear equipped from anywhere; no sockets, set bonuses or dragging yet; three new sounds on the sixth sheet. The reasons are on [[gear-and-enchanting]]'s Decisions.

**From the pictures, not taken**: per-item levels ("Crystal Spore Staff +3"), "Success Rate: 85%", two materials (Runestone, Crystal), crit chance and "Magic", rune sockets, a set bonus, drag and drop and an inventory row.

## Decisions

- **2026-12-16 — Project 2 before new enemies and bosses.** The owner: "Let's go with the number 2." *Why:* Claude's recommendation: the tower's enemies grow without end while a wizard's power stops at Staff V, the top cape and ten rebirths; new bosses before real players have tried the tower was the costliest thing to get wrong. *Instead of:* more enemies and bosses now.
- **2026-12-16 — The padlock instead of "Coming" on the slots that open later.** The owner's call.
- The rest are on [[gear-and-enchanting]].

## Related

[[gear-and-enchanting]] · [[feedback-2026-12-15-endless-tower-coop-gear]] · [[equipment]] · [[wizard-capes]] · [[player-stats]] · [[endless-tower]] · [[open-questions]]
