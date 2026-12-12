---
type: source
tags: [ui, effects]
aliases: [Mobile HUD request, Phone HUD feedback, Guide arrow over the player]
updated: 2026-12-12
reviewed: true
---
# Feedback 2026-12-12: the HUD on a phone

The owner looked at the lobby on an emulated phone and asked for four fixes: the minimap level with Roblox's own buttons at the top, the Spellbook, Runes and Quests buttons in a row, a much more compact goals panel that the Shield and Teleport buttons no longer cover, and the tutorial's hovering arrow never drawn over the player. Saved unchanged in `raw/2026-12-12-feedback-mobile-hud.md`; the screenshot that came with it is not kept, because it shows the licensed map pack's pieces ([[studded-map-pack]]).

The screenshot showed the desktop layout on a phone-sized screen: the Swap button's "R" key and the labelled Shield and Teleport buttons only show without touch. Studio's device emulator can start a test without touch, so the phone layout now follows the screen's size as well as touch.

## Current design

| The owner asked | Built | Page |
|---|---|---|
| The minimap's top in line with the top of Roblox's dark buttons, the coins with it | On phones the minimap's box starts where Roblox's top-bar buttons start, 12 px from the top of the screen (the bar's height − 46, measured from Roblox's own buttons on an emulated iPhone 16 Pro); the purse under it moves up the same 48 px | [[hud-and-spellbook]] |
| Spellbook and the two other buttons side by side | On phones the three stand in a row under the player panel; the Runes popover and the notification toast open under the row; the tutorial's pointer at the Spellbook points up at it from below | [[hud-and-spellbook]], [[onboarding]] |
| The goals panel much more compact, not hidden under the bottom-right buttons | A compact style: one line a row (a NOW / NEXT / GOAL tag, the title, the numbers) and a slim bar under it, 96 px tall at scale 1 for all three rows against 252. The HUD uses it wherever the full panel would reach the ability buttons, shrinks it to fit (down to half size), and on a phone too short even for that puts it beside the minimap | [[hud-and-spellbook]] |
| The arrow pointing down never above the player | While the hovering arrow is farther from the camera than the player, it is drawn in the world just behind the player, along the camera's line of sight, so the player stands in front of it while trees and walls behind still cannot hide it | [[onboarding]] |

## Decisions

- **2026-12-12 — The phone layout follows the screen's size as well as touch.** Claude's call. Details on [[hud-and-spellbook]].
- **2026-12-12 — The goals panel picks its style from the room it has.** Claude's call on the owner's "much more compact". Details on [[hud-and-spellbook]].
- **2026-12-12 — The hovering arrow is drawn just behind the player.** Claude's call on the owner's "never above the player". Details on [[onboarding]].

## Related

[[hud-and-spellbook]] · [[onboarding]] · [[gui-art]] · [[feedback-2026-12-12-onboarding-and-goals]]
