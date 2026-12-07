---
type: concept
tags: [open-question]
aliases: [Open questions, Undecided, Not verified, Known limitations]
updated: 2026-12-07
reviewed: true
---
# Open questions

Everything raised but not decided, and everything built but not verified. When one is settled, move the outcome to the relevant page's Decisions section and delete it here.

## Current design

**Undecided design**

| Question | Raised | Notes |
|---|---|---|
| What should levels do? | 2026-12-07 | Levels fill up but grant nothing and show no level-up message ([[progression]]). Proposed, not decided: a level-up banner and sound, with a small spell-damage bonus per level |
| What does defeating the boss give? | 2026-12-07 | Currently 200 XP only ([[crystal-guardian]]). Proposed, not decided: a visible reward such as a title or wand glow |
| What follows the 15th defeat? | 2026-12-07 | All runes are unlocked and no goal remains. Proposed, not decided: a fourth, sealed rune in each spellbook row to show the system goes deeper |
| How is enemy difficulty signposted? | 2026-12-07 | Nothing tells a player the golems or boss are a step up before they walk in |
| Should progress be saved? | 2026-12-07 | Session-only today, by the brief |
| Final balance | 2026-12-07 | Every number is a first guess |
| What does reaching an end gate do? | 2026-12-07 | Mission 1's end gate is sealed. Undecided: mission complete screen, reward, unlocking Mission 2, teleport ([[level-structure]]) |
| Checkpoints and mission reset | 2026-12-07 | Dying respawns the player in the lobby, about 470 studs from the boss; enemies never reset as a group |
| More lobby gates? | 2026-12-07 | The lobby has one gate. Whether later missions get their own gates in the ring, or are reached only through end gates, is open ([[lobby]]) |
| Water, waterfalls and bridges | 2026-12-07 | In the scene reference, not yet in the kit ([[asset-kit]]) |

**Not verified**

| Item | Status as of 2026-12-07 |
|---|---|
| Multiplayer | Only one client was ever run. Shared enemies and per-player kill credit are untested with two players |
| Audio | Sound files load; nobody has listened to them |
| Real touch device | Tested only in Studio's iPhone emulation, and there only the cast button was pressed. Dash, slot taps and spellbook taps on a phone are untested |
| Fire and Lightning vortex visuals | Not looked at again after the vortex rework; Frost was |
| Pacing | "First kill within 10 seconds" and "all runes in 3–5 minutes" were not timed with a human player |
| Rojo sync and rebuild on a new machine | `rojo build` passes; live sync and a fresh rebuild were not tried. The repo-to-Studio import (`studio/import_scripts.luau`) was used successfully |
| Moving the place to another PC | The place is saved to a local file, not to Roblox. Studio-made assets such as Lantern Court travel only with the place, so it must be published or saved to Roblox (or the file copied) before work moves to another PC |
| Performance of the world | About 16,300 parts (undergrowth 7,500, forest 5,800) and 17 lights. Frame rate could not be measured: Studio throttled the unfocused playtest window to 15 fps even with the map removed. Untested on phones. Thinning undergrowth is the first lever |

**Known limitations**

- Sounds, icons and enemy models are placeholders; enemies have no animation beyond the slime hop.
- The projectile appears on server confirmation; only the cast flash and sound are instant.
- Hit detection is 2D and assumes a flat map ([[mission-1-forest-path]]).
- A boss warning disc stays visible if the boss dies mid-windup (it deals no damage).
- On a phone the spellbook covers the hotbar and its rune buttons are small.

## Decisions

- **2026-12-07 — Open items are tracked on this one page.** *Why:* so nothing raised in a session is lost, and the owner has one place to see what is still undecided.

## Related

[[progression]] · [[architecture]] · [[poc-build-session-2026-12-07]]
