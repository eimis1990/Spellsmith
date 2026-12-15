---
type: source
tags: [map, enemies, effects, ui, progression, workflow]
aliases: [Tower changes, Owner's tower feedback, Tower feedback 2026-12-15, Brown grid walls, Tower caves]
updated: 2026-12-15
reviewed: true
---
# Feedback 2026-12-15: changes to the endless tower

The owner's first notes after playing the [[endless-tower]] built that day, sent on the evening of 2026-12-15 on the Windows PC with one picture (`raw/2026-12-15-feedback-tower-changes.md`): walls like the picture's, caves the enemies come out of, cleared stages staying clear, a fall and a button back to the lobby, more and better-sounding coins, and gates that show and sound. Everything asked for was built the same evening and checked in Studio playtests.

## Current design

**The picture** (`raw/2026-12-15-screenshot-tower-wall-reference.webp`, kept on the owner's PC only: it is a screenshot of another Roblox game): a sunny stud-style scene; on the left a cliff of brown blocks in two shades laid as checks, every block studded, under a layer of bright green grass blocks, also in two shades, whose lip hangs over the cliff's face; at its foot a black cave mouth with stepped top corners, framed by pale blue studded blocks; an orange path and green checked grass in front.

| The owner asked | What was built | Where it is recorded |
|---|---|---|
| "Make those left and right walls to have this brown grid like pattern (like in this image)" | Every rock cell of the tower's ridge brown below and grass on top, 4-stud checks laid over every face that shows, the studs showing through; the grass's lip over the arena; heights 28, 32 or 36 | [[tower-map]] |
| "Add same whole like in the walls, maybe 2-4 depending on how many enemies we have and make so they would start going out from those whole instead of magically appearing once I come to their stage" | Two to four caves in each arena's side walls by its stage's enemies, a lair for each boss; the enemies come out of them one after another as the player walks in | [[tower-map]], [[endless-tower]] |
| "If I pass stage it mean I killed enemies, so if I run back I don't want to get enemies again" | A stage cleared on a run stays clear; the run ends back in the lobby, on dying, on the Lobby button and at the jump stone | [[endless-tower]] |
| "If I die I should respawn into lobby" | A fall brings the player back at the lobby's spawn, their run over | [[endless-tower]] |
| "We need a way to teleport back into lobby, maybe same button like we have for leaving arena and missions (on right side under coins button)" | The tower's bar, under the coins as a run's, anywhere in the tower, with a Lobby button (two clicks) to the lobby's spawn | [[endless-tower]], [[hud-and-spellbook]] |
| "When I gather coins I need nicer coins sound effects and more coins, I want players to feel good like they each time getting a lot of coins!" | Coins spill out where they are earned, bounce and fly into the wizard, then 8 to 18 (26 for a stage's first clear) stream into the purse, each with a clink; new sounds for a coin, a burst and a jackpot. The amounts stay as they were | [[effects-and-audio]], [[audio]] |
| "Green and red walls should be more green and red, not it's too much transparent, almost not visible... also make sound effects for passing green wall to next stage and for hitting red wall when it's not allow to go further" | Gates a strong green or red, 0.32 and 0.16 see-through, a field of light scrolling up them and a glowing post at each end; a whoosh and chime through a green one, a thud and "Clear Stage n first" at a red one | [[endless-tower]], [[tower-map]], [[audio]] |

**Not changed**: how much anything pays. "More coins" was read as how a reward looks and sounds; bigger amounts would move every price, the Coin Shop's packs and every purse with them. Asked that evening, the owner chose to keep the amounts ([[endless-tower]]).

**Checked** in Studio playtests on the evening of 2026-12-15 (saving off): `check_casts`' tower (13), first minute (5), owner (4), progression (13), tutorial (6) and HUD (2) sections, all passing, and recordings of the caves, a first clear's coins and a boss leaving its lair ([[endless-tower]]). The new sounds have not been heard by anyone.

## Decisions

- **2026-12-15 — The reference picture stays on the owner's PC.** *Why:* it is another game's screenshot, and the repo is public; this page describes it. *Instead of:* committing it to `raw/` as the owner's own drawings are.
- **2026-12-15 — Everything the owner listed, built the same evening, by Claude's own calls where the message left room.** Where a run ends, how many coins, the caves' sizes and places, the sounds' prompts: recorded on [[endless-tower]], [[tower-map]] and [[audio]]. *Why:* the owner asked for these changes after testing, as the next step of the same work. *Instead of:* asking first about each.
- **2026-12-15 — The coin amounts stay as they are.** *Why:* the owner's answer, "Keep amounts", when asked whether the tower should also pay bigger amounts with prices raised to match. *Instead of:* bigger amounts and prices.

## Related

[[endless-tower]] · [[tower-map]] · [[effects-and-audio]] · [[audio]] · [[hud-and-spellbook]] · [[feedback-2026-12-15-endless-tower-coop-gear]] · [[feedback-2026-12-15-new-lobby-layout]] · [[open-questions]]
