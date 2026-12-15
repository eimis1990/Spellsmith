---
type: source
tags: [progression, workflow, open-question]
aliases: [Review of 2026-12-15, Market study, Most played Roblox games of 2026, The video's six rules, First three minutes, 5-second and 30-second test, Five game ideas]
updated: 2026-12-15
reviewed: true
---
# Review 2026-12-15: 2026's most played Roblox games, the first three minutes, and Spellsmith against both

On 2026-12-15 the owner asked Claude for a study of 2026's most played and best earning Roblox games, a prediction of the next viral loop with five game ideas, and for those ideas to follow a video about a player's first seconds. They then asked for a review of Spellsmith in that light. This page records what the study found, what the video asks for, what the review said about the game, and the five ideas that were set aside when the owner chose to rework Spellsmith ([[feedback-2026-12-15-endless-tower-coop-gear]]). The owner's requests are in `raw/2026-12-15-feedback-endless-tower-coop-gear.md`. The review read the place as it stood on 2026-12-14; nobody played it for the review, so its timings are estimates from distances and timers in the code.

## Current design

**The study** (a multi-source search with every claim checked against its source; 24 of 25 checked claims held)

| Finding | Detail |
|---|---|
| Most played, November 2026, by average concurrent players | Steal An Egg about 790,000 (down about 40% from October); Brookhaven RP about 351,000 to 356,000; Blox Fruits 276,000 to 305,000; Adopt Me about 229,000; Throw Food For Animals about 219,000 (a peak near 2.4 million, about 25,000 by mid-December); Murder Mystery 2 about 203,000; 99 Nights in the Forest about 160,000; RIVALS about 145,000. Third-party trackers, not Roblox's own numbers |
| Earnings | No audited figure per game exists. A chart snapshot of January 2026 had RIVALS first on PC and Steal a Brainrot first on phones. Roblox's ten highest paid creators averaged 65.7 million dollars each in the year to June 2026, unnamed |
| Two kinds of hit | Evergreens hold for years on social or mastery loops (Brookhaven, Blox Fruits, RIVALS). Viral hits spike and fade: the median breakout of 2026 kept 26% of its players 30 days later |
| The viral skeleton | A plot of one's own where collected things visibly earn, one simple way to interfere with others (steal, throw, break), and surprises by rarity |
| Roblox's home page since 2026-06-15 | It scores day 1, days 2 to 7 and days 8 to 28, with playing together and spending, beside the first session |
| Genres | Simulation leads (about 35% of players) and is slipping; survival is falling; RPG (5.2%), strategy and sports and racing are gaining |

Sources: rolearn.dev's and bloxodes.com's market reports for November 2026; PCGamesN on the January 2026 revenue chart; IBTimes UK on the creator payouts; Roblox's newsroom post of 2026-06-15 on discovery; Roblox's creator documentation on onboarding; a summary of Newzoo's report on 2025.

**The video**: "Why Players Leave Your Roblox Game in the First 3 Minutes" by Nic devs (youtube.com/watch?v=8px0Q9J9v-4, 2026-12-10). It says Roblox counts the players who leave in the first minute and between minutes one and three, and names six moments where they leave, each with what to add:

| The moment | What it asks for |
|---|---|
| 1. A loading screen that waits for nothing | No minimum time on the loading screen; streaming on, so play starts while the rest loads |
| 2. The game is not what the thumbnail promised | The one thing the thumbnail shows happens in the first minute |
| 3. Something is in front of the fun | Spawn beside the main thing with what it needs already in hand; shops, settings and choices later. On a phone, doing the main thing within about 5 seconds |
| 4. They do not know what to do | Show, do not tell; one step at a time; a hint only for a player who is stuck (after a delay); teach each feature the first time it matters |
| 5. No first win | A win in the first 30 seconds, made loud (a sound, an effect, a number), and a first upgrade cheap enough for the first minute |
| 6. Nothing to aim for next | A next goal always on screen with how close it is, and something in sight that cannot be had yet |

Its test: a new account, a phone and a stopwatch; about 5 seconds to the main thing and about 30 to the first win.

**Spellsmith against the six** (the place of 2026-12-14)

| Moment | The game then | Verdict |
|---|---|---|
| 1 | Every loading screen held at least 5 s, joining included (`Config.LoadingMinSeconds`) | Fails |
| 2 | The first screen is a quiet plaza: no spells, no enemies | At risk |
| 3 | Before the first enemy: buy a wand, buy a rune, forge a spell, hit a dummy five times, pick a mission, a second loading screen, a cinematic of about 11 s, about 550 studs of walking | Fails |
| 4 | Pointers only after 5 s without progress, arrows after 6 s, features introduced when they first matter ([[onboarding]]) | Passes |
| 5 | A first cast after about a minute, a first kill after one and a half to three minutes or more | Fails |
| 6 | The goals panel: NOW, NEXT and GOAL with bars ([[hud-and-spellbook]]) | Passes |

**What the review called strong**: the spell system (1,000 combinations that look different, the mythic spells' shows); the reasons to return that already exist (daily rewards, quests, gifts, twenty capes, rebirths, leaderboards); moments 4 and 6 above.

**What it called missing, in order**

| # | Missing | Why | What became of it |
|---|---|---|---|
| 1 | Co-op missions | Runs are solo, so the friend bonus cannot apply in a mission; Roblox counts playing together | The third project ([[feedback-2026-12-15-endless-tower-coop-gear]]) |
| 2 | A mode that can be replayed | Three missions and a plan of about 100 hand-built maps: players finish them faster than they can be made | The first project: the endless tower |
| 3 | Enemies with weaknesses | Every enemy resists an element and none is weak to one, so most of the 1,000 spells are interchangeable | Not decided ([[open-questions]]); the co-op project's element shields take a step that way |
| 4 | Discovery | Runes are bought from shelves by level; rare runes dropped by bosses and chests would add surprise | In part: clearing the tower's Stage 1 gives a rune. The rest not decided ([[open-questions]]) |
| 5 | Measurement and real devices | No analytics events, never two players, never a phone, the real teleport untried | The tower's design logs the first minute as a funnel and starts with a trial on a real phone |
| 6 | Fairness in the Battle Arena | Robux buy coins, coins buy staffs of up to double damage, and that gear counts against other players | Not decided ([[open-questions]]); the essence proposed for enchanting would not be sold |

On the owner's three thoughts: roles should come from spell builds and a few support runes (heal, ward, buff) once missions are co-op, not from classes; more hand-built missions are not the way to more content; co-op maps are the first thing to add.

**The five ideas for new games**, set aside when the owner chose Spellsmith. The prediction behind them: the next viral loop keeps "collect things that earn on your plot, plus one way to interfere" with a new verb, and the one that lasts adds short rounds or co-op.

| Idea | In one line |
|---|---|
| Race What You Collect | Collected racers earn on your plot; short races where the winner takes a prize. Claude's first pick |
| Feed the Giant | Everyone throws food at one huge shared creature; what it drops fills your plot |
| Catapult Castle | Knock down block castles for loot, build your own, and others lay siege to it |
| Merge Ranch | Merge two creatures for a surprise hybrid that earns; cross-breed with friends |
| Vault Raid | Carry treasure home from a neighbour's vault; defend yours with traps |

## Decisions

- **2026-12-15 — The owner reworks Spellsmith instead of building one of the five.** The owner: "Let's work on this game instead of quick spike ones." What they asked for is on [[feedback-2026-12-15-endless-tower-coop-gear]].
- **2026-12-15 — The video's six moments and its stopwatch test are the measure for the first minutes.** The tower's design names its success by them (casting within about 5 s, a first win at about 30 s), and the last task of its plan is that test on a phone.

## Open questions

- Weaknesses for enemies, rare rune drops, support runes, and bought power in the Battle Arena: recommended by the review and not decided. On [[open-questions]].

## Related

[[feedback-2026-12-15-endless-tower-coop-gear]] · [[onboarding]] · [[missions]] · [[level-structure]] · [[hud-and-spellbook]] · [[enemy-behavior]] · [[battle-arena]] · [[coin-store]] · [[open-questions]]
