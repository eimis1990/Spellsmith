---
type: concept
tags: [progression, ui, balance]
aliases: [Daily rewards, Daily login, Login streak, Playtime gifts, Gifts, Daily quests, Quests, Codes, Promo codes, Friend bonus, Invites, Referrals, RewardsService, DailyWindow, CodesWindow]
updated: 2026-12-15
reviewed: true
---
# Daily rewards

Since 2026-12-14 the game gives players reasons to come back every day and to bring friends: a **daily login reward** on a seven-day streak, **playtime gifts** that open as a visit goes on, three **daily quests** with a bonus for all three, **codes**, and bonuses for **playing with friends** (more coins and XP for each friend in the server, and coins for an invite that brings a new player in). The server decides every reward (`RewardsService.luau`); the client only names what to claim ([[feedback-2026-12-14-capes-progression-monetization]]).

## Current design

Code: `Config.Daily`, `Config.Gifts`, `Config.Quests`, `Config.QuestsPerDay`, `Config.QuestBonus`, `Config.Codes`, `Config.Social`; `RewardsService.luau` (server, through the `Meta` remote's "daily", "gift", "quest" and "code"); `DailyWindow.luau`, `CodesWindow.luau`, `MetaHUD.luau` (client).

**The daily login reward**: one a day, the day counted in UTC; claimed days in a row make a streak through the seven rewards and round again; a missed day starts over at day 1. VIP doubles the coins ([[shop]]).

| Day | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| Reward | 250 coins | 400 coins | 2x XP, 20 min | 750 coins | 1,000 coins | 2x coins, 20 min | 2,500 coins |

The Daily window opens by itself once a visit, after the loading screen, when today's reward waits (since 2026-12-15 only once the tutorial is done and the player is out of the [[endless-tower]], so no window opens by itself in a new player's first minutes or over a fight; with no other window open). Its "Login" tab (since the evening of 2026-12-14) shows days 1 to 6 as square tiles, three across, and day 7 as one large tile beside them under a "BIG REWARD" ribbon, each with the day, the reward's picture (the Coin Shop's pouch, sack or chest by how many coins, or the potion) and the amount (doubled for VIP). Today's glows with a CLAIM chip, and the whole tile is the button; a claimed day is dimmed under a check with "Claimed"; the rest say "Tomorrow" or "In 3 days". Above them "Day 3 is ready! Log in every day: miss one and the streak starts over." or "Come back tomorrow for day 4! Next reward in 05:12:40", under them what VIP does. Until that evening the seven were tall cards in a row with the window's lower half empty.

**Playtime gifts**: seven gifts that open one after another as a visit's minutes pass, counted again from 0 on every visit (not saved).

| After (minutes) | 2 | 5 | 10 | 15 | 25 | 40 | 60 |
|---|---|---|---|---|---|---|---|
| Gift | 100 coins | 200 coins | 2x XP, 10 min | 400 coins | 600 coins | 2x coins, 15 min | 1,500 coins |

The HUD's Gift button shows the time to the next gift under it and beats with a red dot when one is ready; the Daily window's "Gifts" tab shows them as tiles, four and three ("Gifts open as you play. They start again on every visit!"): "After 5 min", the gift's picture and amount, and its countdown, then a glow and CLAIM, then "Claimed".

**Daily quests**: three a day (UTC), drawn from eight by the day and the player (a rejoin gets the same three), each with one of its goals. A done quest pays its coins and XP when claimed, through the player's multipliers ([[player-stats]]); all three claimed pay a bonus of 600 coins and 300 XP, multiplied too.

| Quest | Goals | Coins | XP | Counted when (server) |
|---|---|---:|---:|---|
| Defeat %d enemies | 15, 25, 40 | 400 | 200 | an enemy dies that the player hit (`Progression.onDefeat`) |
| Complete %d missions | 1, 2 | 600 | 400 | a mission is completed (`completeMission`) |
| Cast %d spells | 50, 100 | 300 | 150 | a cast goes off (SpellService) |
| Earn %d coins | 600, 1,200 | 350 | 150 | coins are earned in play, by the amount (`Progression.earn`) |
| Levitate %d times | 8, 15 | 250 | 120 | a cape lifts the player (CapeService) |
| Defeat %d boss | 1 | 500 | 300 | a boss dies |
| Score %d arena kills | 2, 4 | 500 | 250 | a kill in the [[battle-arena]] (ArenaService) |
| Open %d key chests | 2, 4 | 350 | 150 | a key chest opens in a mission (MissionService) |

The Daily window's "Quests" tab shows each on a plate with the quest's picture, its title and, at the right end of the title's line over the end of the bar, the count ("12 / 25"; since 2026-12-14: it stood right of the bar before, where the claim button covered it), its reward, a progress bar, and a claim button ("IN PROGRESS" dimmed until done, "Claimed" after), and the bonus on a gold-tinted plate under them ("LOCKED" until all three are claimed); the Daily button's red dot shows a quest ready to claim, and a quest's completion says so with a sound ("Quest complete! Claim it in Daily › Quests").

**Codes** (the Codes window, the HUD's Codes button): typed in any case, spaces ignored, each once per player. "That code doesn't exist (or has expired)." / "You've already used that code."

| Code | Gives |
|---|---|
| RELEASE | 500 coins |
| SPELLSMITH | 1,000 coins |
| CAPES | 2x coins for 15 minutes |
| ARCHMAGE | 750 coins and 2x XP for 15 minutes |

**Playing together**

- Each friend in the same server adds 10% coins and XP (up to four: +40%); Roblox Premium adds 10%; being in the group adds 10% coins, once `Config.Social.groupId` names one (0 now: nothing shown). Friends are counted with `IsFriendsWith` when anyone joins or leaves ([[player-stats]]).
- The HUD's Invite button opens Roblox's invite prompt ("Invite friends to Spellsmith! You get 1000 coins for each friend who joins for the first time."), or says invites are not available. A friend who comes in from an invite on their first visit (no save yet) gets 500 coins, and the inviter 1,000: at once if in the server, else on their next join (waiting in the DataStore `SpellsmithReferrals_v1` under `r_<UserId>`, up to 200 names). Roblox fills in who invited (`Player:GetJoinData().ReferredByPlayerId`).

**Not multiplied**: the daily rewards, gifts, codes and invite coins are fixed; quests are multiplied.

**Saved** with the player's progress ([[progression]]): `daily` (the last day claimed and the streak), `quests` (the day, the three with their progress, the bonus), `codes` (the ones used), `referrals` (the players brought in), `invitedBy`.

**Checked in Studio playtests on 2026-12-14** (a throwaway save key): the daily reward paid 250 coins with streak 1 and the window stamped it; code "release" paid 500 coins and refused a second time; gift 1 paid 100 coins after 2 minutes; a levitation moved the levitate quest to 1/8; the Quests and Login tabs seen. Not checked: a streak over real days, a missed day, the quest bonus, invites and referrals (they need live servers and two accounts), friends in the server, Premium.

**Checked in Studio playtests on the evening of 2026-12-14**, on the owner's save with nothing claimed: the three tabs on a desktop screen and the Login tab on an emulated iPhone 16 Pro in landscape; the window opening by itself with day 1 ready and glowing; three gifts ready and glowing, four counting down; the quests' bars. Not checked: a claim through a tile (the request sent is the one the old buttons sent), a claimed day's look, the window in portrait.

## Decisions

- **2026-12-14 — A seven-day login streak that starts over when missed.** *Why:* a reason to come back every day, the strongest retention habit in Roblox games, with the best reward on day 7. *Instead of:* a calendar that waits for missed days (less pull) or rewards that grow forever.
- **2026-12-14 — Playtime gifts each visit, three daily quests with a bonus.** *Why:* gifts keep a visit going for an hour; quests point players at every part of the game (missions, the arena, levitation, chests). Quests pay through the multipliers so passes and friends speed them too. *Instead of:* gifts that save across visits, or a fixed quest list.
- **2026-12-14 — Friends in the server and invites pay.** *Why:* the owner asked what would make players invite friends; the bonus rewards playing together and the invite reward rewards bringing someone new (only a first visit counts, so the same friend cannot be farmed). *Instead of:* rewards for sending invites, which Roblox's rules and abuse make a poor fit.
- **2026-12-14 — Codes for launch and social posts.** *Why:* a cheap way to bring players to the group and socials. *Instead of:* none.

- **2026-12-14 — Days and gifts are tiles; day 7 is the large one.** *Why:* the owner: the new windows "are looking bad visually", with screenshots of seven tall cards over an empty half ([[feedback-2026-12-14-ui-consistency]]). Square tiles fill the window, and a day 7 four times the size of the others says where the streak leads. The reward's picture grows with it (a pouch, a sack, a chest) instead of one coin for every amount. Claude's layout ([[hud-and-spellbook]]). *Instead of:* seven cards in a row.
- **2026-12-14 — A quest's count moves to its title's line.** The text column now ends 24 px short of the claim button (at 704 of the plate's 960, the button from 728), and the count sits right-aligned at that end, above the bar. *Why:* the owner, with a screenshot: "Fix these quests, you see text is hovered by the buttons": the count stood at 716 to 836 and the button covered it ([[feedback-2026-12-14-compact-hud-and-run-speed]]). *Instead of:* a shorter bar with the count beside it, or the count drawn on the bar.
- **2026-12-15 — The daily window waits for the end of the tutorial and the tower.** *Why:* the new first minute's anti-goal: no window over the game in the first three minutes ([[onboarding]]). *Instead of:* opening for a player past the old tutorial's first steps.

## Open questions

- The group: make one, set `Config.Social.groupId`, and point the Codes window's line at it (it names "the Spellsmith group", which does not exist yet) ([[open-questions]]).

## Related

[[player-stats]] · [[shop]] · [[rebirths]] · [[progression]] · [[hud-and-spellbook]] · [[architecture]]
