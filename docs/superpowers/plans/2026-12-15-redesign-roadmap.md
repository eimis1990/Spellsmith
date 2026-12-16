# The redesign of 2026-12-15 — master plan

Date: 2026-12-15. Owner: the repo owner (Spellsmith). Written on the Mac; **nothing here is built yet, and nothing is to be built on the Mac**. The owner continues on the other PC.

This is the one page that holds everything agreed on 2026-12-15: why the game is being reworked, the three projects and their order, every decision, everything still open, and what to do first. The details of the first project are in its own design and plan.

| Document | What it holds |
|---|---|
| `docs/superpowers/specs/2026-12-15-endless-tower-design.md` | Project 1's design, approved by the owner on 2026-12-15 |
| `docs/superpowers/plans/2026-12-15-endless-tower.md` | Project 1's build plan, task by task |
| `wiki/sources/review-2026-12-15-first-minutes-and-market.md` | The market study, the video's six moments, the review of Spellsmith |
| `wiki/sources/feedback-2026-12-15-endless-tower-coop-gear.md` | Everything the owner asked for and agreed, in tables |
| `raw/2026-12-15-feedback-endless-tower-coop-gear.md` | The owner's messages, unchanged |
| `wiki/concepts/open-questions.md` | What is still undecided |

## Start here, on the other PC

1. `git fetch origin`, then `git switch endless-tower`. That branch is main at `5154d01` plus this plan, the design and the wiki of 2026-12-15.
2. Read `AGENTS.md`, then this page, then the tower's design.
3. Open the place in Studio and run `python3 tools/push_src.py <studio id> --check`. It must report no differences before anything is built. It was not run on the Mac: the place was closed there.
4. Begin the tower's plan at Task 1, which merges the Mac's older work from the branch `mac-wip-2026-12-10`.

Two branches were pushed on 2026-12-15:

- `endless-tower`: where all of this lives and where the building happens.
- `mac-wip-2026-12-10`: the Mac's uncommitted work of 2026-12-10, as it was, one commit on top of `7bd0110`. Not merged. What it holds that main does not: that day's wiki entries (Mission 1 Option B, the Golden Key chests, the Boss Gate, the Spellbook), `studio/build_mission1_option_b.luau` and two art tools. Its other files are earlier states of scripts main went on from, or edits main's later versions replace; the tower plan's Task 1 lists which. One file was left out and is only on the Mac: `tools/ui_art/build_spellbook.py`, which holds a personal folder path.

## Why

A review on 2026-12-15 measured Spellsmith against 2026's most played Roblox games and against a video on why players leave in the first three minutes. Its three main findings:

- A new player fights nothing for one and a half to three minutes: five tutorial steps, two loading screens held 5 s and a cinematic come first. Roblox counts who leaves in the first minute and between minutes one and three.
- Missions are solo, so friends cannot play one together, and Roblox's home page counts playing together.
- The content is three hand-built maps with about a hundred planned: players finish maps faster than they can be made.

The owner chose to rework Spellsmith ("Let's work on this game instead of quick spike ones") rather than build one of the five new game ideas the study ended with.

## The order

Agreed by the owner ("Yes!"): one project at a time, each with its own design, then its own plan, then the build.

| # | Project | State |
|---|---|---|
| 1 | The endless tower, the new first minute and the lobby move | Built on 2026-12-15 on the Windows PC (the lobby to the owner's new drawing); the trial on a phone, 20 players a server and the stopwatch run are the owner's steps |
| 2 | The gear screen and enchanting | Built on 2026-12-16 on the Windows PC: `docs/superpowers/specs/2026-12-16-gear-and-enchanting-design.md`, `wiki/concepts/gear-and-enchanting.md`. The owner handed Claude the open calls |
| 3 | Co-op maps in three difficulties | Agreed in outline. Needs its design |

Why this order: the tower fixes the first session, which everything else depends on, and carries the one technical risk; enchanting's material has no source until the tower exists; co-op reuses the tower's way of making enemies stronger.

## Project 1: the endless tower, the new first minute, the lobby move

Everything is in the design. In short:

- **The tower.** A straight chain of 30 round, clean arenas north of the bridge, starting where the mission gate stands now. Holographic gates: green when unlocked, red when locked. Enemies get stronger each stage; the three bosses the game has stand at stages 10, 20 and 30 with minions; after 30 the arenas repeat, stronger. The owner's aim of ten bosses and 100 stages comes as later updates.
- **Private enemies.** Each player sees and fights only their own enemies and sees only their own spells; other wizards are seen running, slightly faded. Built by giving every tower enemy an owner and hiding it for everyone else (the owner's choice, "A: tag and hide"). A trial at full load, on a real phone in a published private copy, comes first.
- **Twenty players a server**, not 60.
- **Playing.** A stage's enemies appear when the player enters; clearing it turns the next gate green; a cleared stage can be replayed for coins; falling puts the player back at the stage's entrance; a stone at the entrance jumps to the highest stage or a beaten boss stage; a slim bar shows the stage, the enemies left and Leave; a third leaderboard shows the highest stage.
- **The first minute.** A new player spawns with the first wand and Fireball in hand, sees slimes across the bridge and arrows to Stage 1 at once. Clearing Stage 1 brings level 2 and three floating runes to choose one from, then the forge. The forced steps (buy a wand, buy a rune, hit the dummy, enter the portal) go. The join screen has no fixed minimum. The level-up no longer bursts in the middle of the screen. The first minute's steps are logged as a funnel.
- **The lobby.** Both markets with their salesmen, the missions gate and the leaderboards move to a new plaza behind the spawn; north of the river only the bridge stays. The owner sees the plaza from above before it is built.
- **Success.** On a phone with a new account: casting within about 5 s of loading, a first kill by about 15 s, Stage 1 cleared by 30 to 40 s, the first self-made spell by about 90 s.

The order of work inside it: merge the Mac's older work and check the place; the trial; the lobby move; the tower's map with stages 1 to 10 and the new first minute; then stages 11 to 30, the bosses, the lap, the jump stone and the board.

## Project 2: the gear screen and enchanting

**Decided by the owner**

- A gear view "where player sees what it has equipped and can use runes or smth to increase stats of items".
- Ten slots, as in the owner's picture: Head, Cape, Wings, Robe, Boots; two weapon slots, Grimoire, Amulet, Ring.
- For now only the Cape and the two weapon slots are live; the other seven say "Coming".
- The weapon slots keep today's rule: one wand or staff in hand and one carried to swap to. Not a staff and a wand worn together.

**Proposed by Claude, to confirm in the design**

- One Wizard window that takes the Stats window's place, since the menu already has ten buttons.
- It shows the game's real stats (Power, health, mana, damage, defense, resistances). No set bonus yet.
- Tapping a slot shows what the player owns for it, with Equip and Upgrade. No dragging, because of phones.
- The upgrade panel shows before and after numbers, as in the owner's second picture.
- The upgrade level belongs to the slot ("Wand slot +5") and survives buying a better item.
- An upgrade costs coins and essence. Essence drops only in the tower and in co-op and is never sold, so Robux alone cannot buy levels.
- An upgrade always succeeds. The owner's picture showed "Success Rate: 85%"; failing feels bad for young players, and a paid chance may fall under Roblox's rules on paid random items (not checked).
- The screen is called Enchanting: "forge" and "runes" already mean spell-making.
- Rune sockets come later, perhaps as attuning an item to an element rune the player already owns.
- Wings and capes both sit on the back and capes already levitate: to decide when Wings stops being "Coming".

**What it needs from project 1:** the tower's rewards come from one function, where essence is added.

**Next step:** done. On 2026-12-16 the owner asked for it to be built at once ("Take your own decisions to get the best result"); what was decided and built is in `docs/superpowers/specs/2026-12-16-gear-and-enchanting-design.md` and `wiki/concepts/gear-and-enchanting.md`. Essence drops in the tower (`Progression.addEssence`).

## Project 3: co-op maps in three difficulties

**Decided by the owner**

- Five maps at first, each in three difficulties, in place of a hand-built map for every mission.
- The fights change with the number of players: "more enemies, enemies are stronger, enemies has more HP, maybe introduces more attack patterns so same enemies might start attacking in different ways".
- At most five players.
- The missions gate is called "Co-op Missions".

**Accepted from Claude ("I agree with your suggestions")**

- No two-player minimum (the owner's first thought was two): one player may enter, and each extra wizard raises the pay. A new game's servers are often nearly empty, and a hard minimum would shut the gate for most players.
- The difficulties are named Apprentice, Adept and Archmage.
- Harder levels add attack patterns and element shields that only the matching element breaks, not only health.
- The five maps are the three missions the game has and two more.

**Not designed yet**

- How a party forms, above all when a server is nearly empty.
- What co-op pays that the tower does not.
- The numbers for scaling by players and by difficulty.
- The two new maps.
- Whether support runes (heal, ward, buff) come with it, so that roles grow out of spell builds.

**Next step:** its own design conversation (project 2 was built on 2026-12-16). Essence is to drop in co-op too.

## Recommended by the review, not decided

These are on `wiki/concepts/open-questions.md`. None is part of the three projects unless the owner says so.

- **Enemies with weaknesses.** Every enemy resists an element and none is weak to one, so most of the 1,000 spells are interchangeable.
- **Rare runes from bosses and chests.** Runes are bought from shelves by level; drops by rarity would add surprise.
- **Support runes instead of classes.** The owner asked about more roles than a wizard who grinds.
- **Bought power in the Battle Arena.** Coins bought with Robux buy gear that counts against other players.
- **Real devices and two players.** Nothing has run on a real phone or with two players. The tower's trial and its last task cover the first part.

## Set aside

The five ideas for new games (Race What You Collect, Feed the Giant, Catapult Castle, Merge Ranch, Vault Raid) are recorded on the review's wiki page and are not being built.

## Every decision of 2026-12-15, in one list

| Decision | Whose |
|---|---|
| Rework Spellsmith instead of a new viral game | The owner |
| Three projects in the order tower, gear, co-op | The owner |
| An endless single-player tower in front of the spawn, clean round arenas, green and red gates, a boss every tenth stage | The owner |
| Each player sees only their own enemies and spells | The owner |
| Twenty players a server | The owner |
| A new player spawns with the first wand and Fireball; arrows to Stage 1 at once | The owner |
| The level-up is not shown in the middle of the screen | The owner |
| Markets, missions gate and leaderboards behind the spawn; only the bridge north of the river | The owner |
| Private enemies by tagging and hiding the server's enemies (approach A), with a trial first | The owner, from two ways laid out |
| Thirty stages at launch with the three existing bosses, repeating stronger; more bosses later | Claude's proposal, accepted |
| A rune for clearing Stage 1 | Claude's proposal, accepted |
| Replaying a stage, falling, the jump stone, themes, the third leaderboard, removing the forced tutorial steps | Claude's proposals, accepted ("Nothing missing") |
| The join screen without a fixed minimum; three floating runes; a purse of 0; a portal that refuses nobody; no collisions between players on lobby servers; the lobby's music in the tower; a rebirth keeps tower progress | Claude's calls, approved with the design |
| Ten gear slots, three live, seven "Coming" | The owner |
| The weapon slots keep today's rule | The owner |
| Co-op: five maps, three difficulties, fights that change with the number of players | The owner |
| Co-op: no two-player minimum; Apprentice, Adept, Archmage; element shields | Claude's proposals, accepted |
| Enchanting's rules (level per slot, coins and essence, always succeeds, the name, sockets later) | Proposed, not confirmed |
| Nothing is built on the Mac; continue on the other PC | The owner |
