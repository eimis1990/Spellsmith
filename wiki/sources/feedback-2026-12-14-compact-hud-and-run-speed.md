---
type: source
tags: [ui, balance]
aliases: [Compact HUD request, Quest count under the button, Smaller level-up toast, Mission name bar, Run 50% faster]
updated: 2026-12-14
reviewed: true
---
# Feedback 2026-12-14: a compact HUD on a computer, the quests' text, faster running

Late on 2026-12-14 the owner sent three screenshots from a big screen (the HUD at its largest scale, 1.7) and five requests: the quests' counts were half under their CLAIM buttons; the level-up toast should be "maybe twice smaller (on pc)"; the goals panel "smaller and more compact"; the panel on a run "should be just mission's name and leave button, same in battle arena"; and players should run "maybe not twice but 50% faster". Saved unchanged in `raw/2026-12-14-feedback-compact-hud-and-run-speed.md`; the screenshots are not kept, because they show the licensed map pack's pieces ([[studded-map-pack]]).

## Current design

| The owner asked | Built | Page |
|---|---|---|
| The quests' text not under the buttons | Each quest's count sits right-aligned at the end of its title's line, over the end of the bar; the text column ends 24 px short of the CLAIM button | [[daily-rewards]] |
| The level-up toast about half the size on a computer | On a computer the toast is drawn at 0.9 of its 380 × 111 design whatever the header's scale (it followed the header up to 1.7: 646 × 189 px; now 342 × 100 on the test screen); phones unchanged | [[hud-and-spellbook]] |
| The goals panel smaller and more compact | 330 wide, rows of 46, margins of 11 (360, 54 and 14 that evening), at most scale 1.1 on a computer: 363 × 176 px on the test screen where it was about 562 × 297 | [[hud-and-spellbook]] |
| On a run and in the arena, only the name and Leave | A slim parchment bar under the minimap (`PlaceBar.luau`): the place's name and a two-click Leave, as wide as the name needs, 42 tall at scale 1, at most 1.1 on a computer. A run keeps its Golden Key slots under it, at 40 px instead of 56. The objectives, the defeat tally, the arena's zone line and the kills and falls leave the screen | [[missions]], [[battle-arena]] |
| Run 50% faster | Walking speed 24 instead of 16 (`Config.WalkSpeed`), set on every character by the server. Slows keep their share: the chill and the spores 13.5 instead of 9, an arena slow 24 times its factor. Floating is half again as fast too | [[combat-and-controls]], [[status-effects]], [[frost-slime]], [[wizard-capes]] |

**Checked in a Studio playtest the same night** (desktop, 2554 × 1124, the HUD at 1.56; the owner's save, nothing bought or claimed): the goals panel and the level-up toast (fired from the server) by eye and by size; the Quests tab with the CLAIM buttons shown on the client, nothing under them; Mission 3's bar ("Crystal Spore Grotto", Leave, three key slots) and the Battle Arena's ("Battle Arena", Leave); Leave's first click "Confirm?", the second back to the lobby, in both; walking speed 24 on the character, and 24 studs a second measured holding W; no errors from the game's scripts on the client or the server. Not checked: a phone, a key flying into the smaller slot, a chill or a spore slow in play.

## Decisions

- **2026-12-14 — Smaller on a computer: the toast, the goals panel, the run's panel.** Details on [[hud-and-spellbook]].
- **2026-12-14 — The run's panel becomes a bar.** Details on [[missions]] and [[battle-arena]]. The Golden Key slots stay under it: asked, since they go beyond "just mission's name and leave button", the owner answered "Keep them".
- **2026-12-14 — A quest's count moves to its title's line.** Details on [[daily-rewards]].
- **2026-12-14 — Players walk at 24.** Details on [[combat-and-controls]].

## Related

[[hud-and-spellbook]] · [[daily-rewards]] · [[missions]] · [[battle-arena]] · [[combat-and-controls]] · [[status-effects]] · [[frost-slime]] · [[wizard-capes]] · [[feedback-2026-12-14-ui-consistency]]
