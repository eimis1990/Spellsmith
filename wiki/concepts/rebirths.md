---
type: concept
tags: [progression, balance, ui, map]
aliases: [Rebirths, Rebirth, Reborn, Rebirth Altar, RebirthWindow, Ascension]
updated: 2026-12-15
reviewed: true
---
# Rebirths

Since 2026-12-14 a wizard who reaches level 25 can be reborn: their level goes back to 1, and they keep everything else (coins, wands and staffs, runes and spells, capes, passes, potions, quests) and gain, for good, more spell damage, coins, XP, health and mana. Each rebirth wants five levels more than the last, up to ten. The top capes (tiers XIV to XX) need rebirths, so the climb to the best capes runs through them. Rebirths are made in the Rebirth window, opened from the HUD or at the Rebirth Altar at the end of the [[lobby]]'s Cape Hall ([[feedback-2026-12-14-capes-progression-monetization]]).

## Current design

Code: `Config.Rebirth`, `Config.rebirthLevel`, `Config.carryLimit`; `ProgressionService.rebirth` (server, through the `Meta` remote's "rebirth"); `RebirthWindow.luau` (client); the altar is the box kit's `rebirth_altar` placed by `CapeHall.luau`, its sigil and prompt `ShopDisplays.luau`.

| | Rule (`Config.Rebirth`) |
|---|---|
| Needs | level 25 + 5 × the rebirths so far (25, 30, 35 … 70); at most 10 rebirths |
| Resets | the level to 1 and XP to 0; with them the health and mana levels gave ([[player-stats]]) |
| Keeps | coins, every wand and staff and the spells in them, runes and ready spells, capes, passes, potions, the daily streak and quests, the tutorial and missions done, the endless tower's highest stage (since 2026-12-15) |
| Gives, each time, for good | +10% spell damage, +25% coins, +20% XP (added, so 10 rebirths give +100%, +250%, +200%), +25 health, +10 mana |
| Carrying | a reborn wizard keeps carrying two wands or staffs (level 8's second place would otherwise go) |
| Capes | tier XIV needs 1 rebirth, XV 1, XVI 2, XVII 2, XVIII 3, XIX 4, XX 5 ([[wizard-capes]]) |

- **The window** (`RebirthWindow.luau`, the "Rebirth" lettering and the phoenix sigil, [[gui-art]]; laid out anew on the evening of 2026-12-14): on the left the sigil, upright and breathing over slowly turning rays (it turned like a wheel until then, the phoenix lying on its side half the time), "Rebirth III" and how many times, and a plate with the level against the one needed and a bar. On the right "Be reborn stronger"; five tiles for what every rebirth gives, each a picture, the gain ("+10%", "+25"), its name (Spell damage, Coins, XP, Health, Mana) and in green what the wizard will have in all once reborn ("+20% in all"); two plates side by side, "You keep" with four checked lines and "Back to the start" with three; a line about the top capes and the level the rebirth after this one opens at; and the button: "REACH LEVEL 30" (dim) until the level is reached, then "REBIRTH", which asks once more ("TAP AGAIN TO BE REBORN", 4 s) before it sends; "MAX REBIRTH" after the tenth. A cape already owned stays wearable at any level; the level and rebirths a cape wants only gate buying it.
- **The rebirth** (the server's "reborn" event): the screen flares gold, the sigil swells and turns over it, "REBIRTH IV" and the bonuses in all, with the level-up and unlock sounds, for about 5 s; every player in the server reads "<name> has been reborn! Rebirth 4" as a banner and in the chat. Reaching the level a rebirth needs shows a "REBIRTH READY" notification, and the HUD's Rebirth button beats with a red dot until it is done.
- **The Rebirth Altar** at the hall's east side since 2026-12-15, at (212, 96), facing the arch across the cross aisle (seen from the spawn through the arch): a round dais of three gold-rimmed steps with four crystal clusters, a pedestal with a gold bowl over which the phoenix sigil stands as a medallion 4.4 studs across: a thin gold disc carrying the sigil on both faces, a quarter stud clear of the bowl, turning once every 4 s about its upright axis like a coin spun on a table and bobbing a little, in a golden glow with rising sparks, above a turning magic circle on the dais. "Level 12 / 30" or "READY! Press E" hangs in front of the bowl (the sign behind already says "Rebirth Altar"); E there (14 studs) opens the window. The medallion is the client's own, two parts and two billboards in `workspace.AltarSigil`. Until the evening of 2026-12-14 the sigil was a flat picture that turned like a clock's hand and hung 4.6 studs to one side of the pedestal. Behind it two piers carry a purple sign "Rebirth Altar".
- The [[admin-menu]] can set a player's rebirths (0 to 10) since 2026-12-14.

**Saved**: `rebirths` in the player's save ([[progression]]); an old save without it has none.

**Checked in Studio playtests on 2026-12-14** (a throwaway save key): at level 30 a rebirth took the level to 1 and gave Rebirth 1 with the bonuses above, the announcement went out, the Abyssal Leviathan (tier XIV) was refused before it ("needs 1 rebirth") and offered after; the window, the altar's prompt and sigil seen. Not checked: the celebration's look in a capture, ten rebirths in play, a rebirth's pace with real play.

**Checked in Studio playtests on the evening of 2026-12-14**, on the owner's save with no rebirth made: the medallion over the bowl in three captures a few seconds apart (face on, turned, edge on), its glow and the line in front of the bowl; the window on a desktop screen and an emulated iPhone 16 Pro. Not checked: the button's two presses after the new layout (their code is unchanged), the window at the highest rebirth.

## Decisions

- **2026-12-14 — Rebirths reset only the level.** Coins and everything bought stay; the bonuses are permanent; each rebirth wants 5 more levels. *Why:* the owner asked for rebirths; in an RPG where purchases are permanent, wiping coins or items would feel like a loss, so the cost is the climb back (made faster by the XP bonus), the health and mana the levels gave, and the levels the next capes want before they can be bought (capes already owned stay wearable). *Instead of:* the simulator rule that resets coins too.
- **2026-12-14 — The top capes need rebirths.** *Why:* gives rebirths a goal everyone can see in the hall, and keeps the most magical capes for the most committed. *Instead of:* rebirths that only multiply.
- **2026-12-14 — A confirm step and a celebration.** *Why:* a rebirth cannot be undone; making it a moment (and telling the server) is part of its pull. *Instead of:* a single press.

- **2026-12-14 — The altar's emblem is a medallion that spins like a coin.** *Why:* the owner, with a screenshot: the "spinning item is broken … put it on podium and spin like a coin … not like a clock as now" ([[feedback-2026-12-14-ui-consistency]]). It was a BillboardGui, which always faces the camera and so can only turn like a wheel, and its `StudsOffsetWorldSpace` is measured in its adornee's own axes: the bowl is a cylinder lying on its side, so "up" pointed sideways and the sigil hung beside the pedestal. Parts in the world can turn about the upright axis and stand where they are put. *Instead of:* correcting the offset and keeping the wheel.
- **2026-12-14 — What a rebirth gives is five tiles, not lines of text.** *Why:* the owner counted the Rebirth window among the views "looking bad visually": four headings over lines of small text with wide gaps ([[feedback-2026-12-14-ui-consistency]]). The five gains are the reason to press the button, so each gets a picture and a number, with what it comes to in all; the two lists sit side by side. Claude's layout ([[hud-and-spellbook]]). *Instead of:* the text blocks.
- **2026-12-15 — A rebirth keeps the tower's progress.** *Why:* a rebirth resets only the level and XP (and trims the carried items); the stage is earned like coins. Claude's call, approved with the tower's design ([[endless-tower]]).

## Related

[[player-stats]] · [[progression]] · [[wizard-capes]] · [[lobby]] · [[shop]] · [[admin-menu]] · [[hud-and-spellbook]] · [[feedback-2026-12-14-ui-consistency]]
