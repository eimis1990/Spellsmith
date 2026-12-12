---
type: source
tags: [progression, ui, effects, architecture, workflow]
aliases: [Onboarding and goals request, Retention checklist, Loading wallpapers request, Adaptive tutorial request]
updated: 2026-12-12
reviewed: true
---
# Feedback 2026-12-12: new wallpapers, loading time, an adaptive tutorial, rewards and goals

The owner asked for new loading-screen wallpapers made with fal.ai's Nano Banana 3 (the maps and the lobby had changed since the old ones), and then for a checklist of four improvements: loading screens of at least 5 s with instance streaming on, tutorials that show rather than tell and only when needed, an early rewarding experience, and goals always in sight. Saved unchanged in `raw/2026-12-12-feedback-onboarding-and-goals.md`.

## Current design

| The owner asked | Built | Page |
|---|---|---|
| Proper wallpapers for every loading screen, made with Nano Banana 3 | Four new pictures painted by `google/nano-banana-3/edit` over fresh Studio screenshots: the lobby with its training wing, Mission 1 (the Studio-made Forest Path), Mission 2 (Whispering Mire, which had none: its loading screen stopped on "unknown UI image") and the Battle Arena | [[gui-art]], [[missions]] |
| Loading screens of at least 5 s | `Config.LoadingMinSeconds` = 5 for joining and every trip, and longer until the ground under the player has streamed in; the wallpaper drifts slowly closer meanwhile | [[missions]] |
| `Workspace.StreamingEnabled` on, and the scripts checked | On, with a 128-stud minimum and 1024 target radius. A read-only audit of every client script found the arena's moving decor broken under streaming and the portal and chests at risk; all fixed (Persistent and Atomic models, decor that follows parts in and out, the server streaming a place in before moving a player there) | [[architecture]] |
| Arrows, highlights and indicators instead of text; one action at a time | The tutorial's text banner is gone. A pulsing ring, a bouncing arrow and a key cap ("B", "Q", "CLICK", "ELEMENT") point at one button or row at a time; the way to a place is a hovering arrow and the line of chevrons | [[onboarding]] |
| Timed hints, gone at once when done | Each pointer shows only after `Config.HintDelay` (5 s) without the expected action, and the line of arrows only after `Config.LineDelay` (6 s) without getting closer; both go the moment the player acts | [[onboarding]] |
| Features introduced in context (the shop when an upgrade is affordable; companions when received) | Once each, saved: the teleport at the first hit in a mission, the shield at low health, the swap button with a second item, a staff's fourth slot, Wands & Staffs when the purse pays for an upgrade, the Spells Market when new magic is within reach, the next area when Mission 1 is cleared. The game has no companions | [[onboarding]], [[progression]] |
| Do not interrupt players who progress on their own | Nothing stops the game any more: Mission 1's first-run guide and the first forge's walkthrough, which froze the player and dimmed the world, are replaced by the timed pointers | [[onboarding]] |
| Celebrate rewards: animation, sound, particles, number pop-ups | "+10" and "+12 XP" pop where coins and XP are earned, coins fly into the purse with a clink each, the purse bumps and counts up; a level gained bursts "LEVEL UP!" over turning rays and sparkles | [[effects-and-audio]] |
| The first meaningful upgrade affordable within 60 s | It is affordable from the first second: a new player's 250 coins buy the first wand (100) and a first rune (150). The training's five hits now also pay 10 coins each, so the first minute earns coins too | [[progression]], [[onboarding]] |
| The next actionable goal and its progress, always | The goals panel under the minimap: NOW (the tutorial's step with "Step n of 5" or "2 / 5" hits, an upgrade ready to buy, the next mission, the next defeats milestone) | [[hud-and-spellbook]] |
| Short-, medium- and long-term objectives; locked content and upcoming areas on show | NEXT: the next wand or staff against the purse, or the next level and what it unlocks. GOAL: turning every 7 s through the legendary staff, the strongest ready spell not owned, the next area with its wallpaper, the rune collection | [[hud-and-spellbook]] |

**Follow-up the same evening.** With a screenshot of the goals panel (saved as `raw/2026-12-12-screenshot-goals-panel.webp`), the owner asked to regenerate it: "a bit low quality and it could be wider cuz now things inside not fitting nicely". The panel got its own Nano Banana 3 art at 2K and grew from 300 to 400 wide, with the numbers beside the heading ([[hud-and-spellbook]], [[gui-art]]).

## Decisions

- **2026-12-12 — Pointers and arrows that wait, instead of cards that stop the game.** *Why:* the owner's checklist: "show guidance only if the player has not completed the expected action within a defined time", "do not interrupt players who progress independently". It supersedes the owner's own request of 2026-12-11 for a guide that "should stop the action" ([[feedback-2026-12-11-notifications-gate-forge-guide]], [[feedback-2026-12-11-mission-1-guide]]). *Instead of:* keeping the cards for first-timers only.
- **2026-12-12 — No companions.** The game has none, so "companions when they receive one" was applied to the features it does have. Claude's reading.
- **2026-12-12 — The economy stays.** The first wand and a first rune were already affordable from the start; the training's coins were added for the reward the player sees, not for balance. *Instead of:* a smaller starting purse with the rune paid from training, which would have reordered the tutorial the owner chose on 2026-12-08.

## Related

[[onboarding]] · [[hud-and-spellbook]] · [[effects-and-audio]] · [[missions]] · [[gui-art]] · [[architecture]] · [[progression]]
