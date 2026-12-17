---
type: concept
tags: [ui, progression, workflow]
aliases: [Admin menu, Admin, Admins, Admin tools, Playtest controls, Give coins, Set level, Reset to new player, Reset player]
updated: 2026-12-16
reviewed: true
---
# Admin menu

The admin menu is the bottom-left Admin button and its panel. With it an admin picks any player in the same server and gives, takes or sets their coins, sets their level or rebirths, unlocks the level gates, every spell and rune, or the mission portal for them, or (since 2026-12-16) resets them to a first-time player. On live servers only the accounts in `Config.Admins` get it, today only the owner's. In Studio everyone playtesting has it, and its edits last for that play session only. The server checks the sender of every request; what a client shows decides nothing.

## Current design

**Who has it**

| Where | Who sees the button | Whom the server obeys | What an edit does to the target's save |
|---|---|---|---|
| Live server | The accounts in `Config.Admins`: `11776523082` (the owner, the place's `CreatorId`) | The same list, checked against the sender's UserId on every request | Saved like any progress: the change marks the save dirty, and it is written every 120 s, on leaving, at shutdown and before a teleport ([[progression]]) |
| Studio playtest | Everyone | Everyone | Not saved: the target's session stops saving for the rest of the playtest (`Unsaved`), as after a failed load, because Studio shares the live saves |

To add an admin, add their Roblox user id to `Config.Admins`, get `src/` into the place and publish it.

**The panel** (`AdminMenu.luau`)

- The Admin button (120 × 44, text 20) sits in the bottom-left safe area and reads Close while the panel is open. Since 2026-12-16 the panel is 700 × 600 (300 × 418 before), stands in the middle of the screen, and shrinks (a `UIScale`) to fit a smaller screen with a 12 px margin. Text is 16 to 22 px, buttons and boxes 40 to 52 px tall.
- **Header**: the gold title "Admin", a line saying where edits last ("Studio playtest: changes last for this play session only." in lilac, "Live server: changes save like normal progress." in gold) and an X that closes it.
- **Left column**: "PLAYERS IN THIS SERVER (n)", a list of rows 48 px tall, the admin first ("(you)") and the rest by name, each with the display name over the @username. The picked row is gold, and every button acts on it. The admin is picked at the start and again when the picked player leaves. Under it the **Selected** card: the picked player's display name and their coins, level and rebirths, fetched when the panel opens, when a player is picked and after every edit, and following the admin's own `State`.
- **Right column**, four cards: **Coins** (a box with Give, Take and Set); **Level** and **Rebirths** side by side (since 2026-12-14), each a box with Set, its placeholder giving the range ("1 - 100", "0 - 10"); **Unlock** (All level gates, All spells and runes, Mission portal); and the red-edged **Danger zone** with "Reset to new player" (since 2026-12-16) and a note on what it does, ending "Lasts for this play session." in Studio and "Saved: it cannot be undone." on a live server. Enter in a box presses its first button. The boxes take whole numbers within the limits below, which only spares a round trip: the server checks and clamps again.
- **The reset asks twice**: the first click turns the button bright red, reading "Click again to reset <name>", for 4 s; a second click within them sends it. Picking another player, closing the panel or the 4 s running out disarms it.
- The server's answer shows in a dark strip along the bottom, such as "LokaraMB: coins 1,616 -> 2,116." A number refused by the client shows there in red. In Studio the answer ends with "Not saved (Studio playtest).", and on a live server whose target's progress did not load, with "Not saved: their progress did not load this session."

**The actions** (`Progression.admin` in `ProgressionService.luau`; limits in `Config.luau`)

| Button | Action | What it does | Limits |
|---|---|---|---|
| Give | `give` | Adds coins | 1 or more per gift, counted up to 1,000,000 (`AdminMaxCoins`); the balance rises at most to 1,000,000, and one already above it is kept |
| Take | `take` | Takes coins | Never below 0 |
| Set (coins) | `coins` | Sets the balance | 0 to 1,000,000 |
| Set (level) | `level` | Sets the level; XP goes to 0 when it changes; a lower carry limit keeps the item in hand and returns the extra carried items to the inventory | 1 to 100 (`AdminMaxLevel`) |
| Set (rebirths) | `rebirths` | Sets the rebirths ([[rebirths]]): the stats, the carry limit and the capes they open follow at once | 0 to 10 (`Config.Rebirth.max`); a fraction or a negative number is refused with "Enter a whole number of rebirths from 0 up." |
| All level gates | `shelves` | Raises the level to the highest shelf or carry threshold (level 20 today), or keeps a higher one | |
| All spells and runes | `spells` | All 30 runes and the 10 ready spells owned | |
| Mission portal | `portal` | The tutorial done, and Wand I in hand if nothing is carried | |
| Reset to new player | `reset` | Since 2026-12-16: the target's progress becomes a new player's (`fresh` in `ProgressionService.luau`, through `Progression.devReset(target, nil, true)`): level 1, 0 coins, Set Spark with Fireball in hand, the free runes only, the tutorial back at Stage 1, the tower's best 0, no rebirths, capes, essence, enchantments, bundles, codes, daily streak, quests, guides or feature hints. Kept: the Robux purchase ids (no purchase is paid twice), the invite records (no invite is paid twice), the first-minute funnel's record (a reset player is never counted as a new one) and game passes, which Roblox holds. Then the server takes them out of a mission run (on a mission's own server, back to the lobby) or the Battle Arena, ends their tower run and makes their character again at the lobby's spawn, where Stage 1's slimes wait as for a first join. The leaderboards follow at their next write | |
| (no button) | `guide` | Mission 1's first-run guide plays again on the next trip, and since 2026-12-12 the tutorial's contextual introductions come again ([[onboarding]]) | |
| (picking, opening) | `look` | Nothing; answers with the coins and level | |

Amounts must be whole numbers: a fraction, NaN, an infinity or a string is refused with "Enter a whole number.", and a gift or take below 1 with "Enter a number of coins from 1 up." Values out of range are clamped, not refused.

**The server** (`Main.server.luau`)

- The `Admin` remote carries an action, the target `Player` and a number. `Main` obeys it only when `isAdmin(sender)`: in Studio always, otherwise when `Config.isAdmin(sender.UserId)`. Anyone else is ignored, with one warning per session in the server output: "[Spellsmith] admin request refused: <name> (<id>) is not an admin".
- A target that is not a `Player` in this server gets the answer "That player is no longer in this server." and nothing changes.
- After a `reset` (since 2026-12-16) `Main` calls `Mission.leave` or `Arena.leave` if the target is on a run or in the arena, then, on a lobby server, `Tower.endRun` (their stage's enemies and Stage 1's waiting slimes go, the run's cleared stages and lap are forgotten) and `LoadCharacter`.
- Every edit is printed to the server output: "[Spellsmith] admin <admin> (<id>) -> <target> (<id>): coins 1,616 -> 2,116." On a live server an admin reads it in the developer console (F9, Server). It is not kept after the server closes.
- The admin's menu gets the `Fx` event `adminResult` (the message, the target, their coins, level and, since 2026-12-16, rebirths; `reset` true after a reset). The target's HUD updates at once through their own `State`. A target other than the admin also gets a `notice` toast with the equip sound, such as "An admin gave you 500 coins."

**Still Studio only**: the shops' DEV buttons ("DEV: reset progress", which keeps the bundles, unlike the admin reset; "DEV: +1,000 coins", "DEV: unlock all"), the `DevUnlockAll` remote, and the Market remote's `devRestore` and `devWhere` ([[progression]], [[spells-market]]). The server ignores them outside Studio.

Code: `Admins`, `AdminMaxCoins`, `AdminMaxLevel` and `Config.isAdmin` in `Config.luau`; `isAdmin` and the `Admin` handler in `Main.server.luau`; `Progression.admin` and `Progression.devReset` in `ProgressionService.luau`; `Tower.endRun` in `TowerService.luau`; `AdminMenu.luau`, built from `init.client.luau`.

**Checked on 2026-12-12** in Studio playtests on desktop (one client, the owner's account; the owner's save read before and after, byte for byte the same):

- The button and panel show for the owner. Typing 500 and pressing Give, then 20 and Enter in Level, changed 1,616 coins to 2,116 and level 16 to 20 on the server, in the menu and on the HUD at once, and marked the session unsaved.
- Through the remote: a gift of 5,000,000 stopped at 1,000,000 and a second gift left it there; take 300 and take 9,000,000,000 (to 0); set -5 (0) and 1,234; level 1,000 (100), 0 (1) and 20; 0, 2.5, NaN, infinity and "100" refused; a missing target, a non-player target and an unknown action changed nothing. The three unlock buttons gave level 20, 30 runes, 10 ready spells and the tutorial done.
- The live gate, with a temporary change to the Studio copy of `Main` only: `isAdmin` checked `Config.isAdmin(workspace:GetAttribute("TestUserId") or player.UserId)`, with no Studio bypass. With no attribute the owner's real id was obeyed. With `TestUserId` 1 five requests got no answer and no `State`, nothing changed, and the server warned once. `tools/push_src.py` then put `src/` back (0 differences).
- The client side of the live gate: a copy of `AdminMenu` with the Studio flag off built no menu for a config that names nobody, and built one for the owner, reading "Changes save like normal progress."

Not verified: the menu on a live server, a second real player as the target (their HUD and the notice), and the DataStore write of an admin edit on a live server. Studio runs one client and its edits never save.

**Checked on 2026-12-16** in a Studio playtest on desktop (one client, the owner's account, a 2554 × 1124 view): the panel opens at 700 × 600 in the middle with the owner's 47,227 coins, level 55 and 4 rebirths. One click on "Reset to new player" read "Click again to reset 3IMIS" and went back after 4.1 s. Two clicks 0.8 s apart answered "LokaraMB: reset to a new player (was level 55, 47,227 coins, 4 rebirths). Not saved (Studio playtest)." Then `State` gave tutorial "stage1", 0 coins, level 1, 0 rebirths; the character was made again at the spawn; the HUD showed level 1, 100 health, Fireball alone on the hotbar, no cape and "Clear Stage 1" in the goals; the server owned three Green Slimes waiting in arena 1; the session was marked `Unsaved`. Setting level 5 through the box and Set still worked, and an empty box was refused in red. No errors in the server output. Not verified: the reset on a live server (where it saves), another player as the target, a reset from inside the tower, a mission or the arena, and the panel shrunk on a small screen or phone.

## Decisions

- **2026-12-12 — Admins get the menu on live servers.** The owner's account gets the admin menu in the real game. The ids are a list in `Config.Admins`, so more can be added, and the server checks the sender's UserId on every request; the client's choice to show the button is never trusted. In Studio everyone playtesting keeps it. *Why:* the owner asked "make so my account would have admin menu in real game too" ([[feedback-2026-12-12-live-admin-menu]]). *Instead of:* `game.CreatorId` alone, which names one account (and a group, if the game moves to a group), or Roblox group ranks, for a game with no group.
- **2026-12-12 — Admin edits act on any player in the server.** A list of the players present picks the target of every button. *Why:* the owner asked to "give money or change level for players in server too". *Instead of:* edits on the admin alone, as in Studio before.
- **2026-12-12 — On live servers admin edits save; in Studio they stay session-only.** *Why:* on a live server the menu exists to change real progress, and a gift lost on leaving would be no gift. Studio shares the live saves, so a test there must never write them, as decided on 2026-12-09 ([[progression]]). *Instead of:* session-only everywhere, or saving in Studio too.
- **2026-12-12 — Admin coins and levels are clamped.** Coins 0 to 1,000,000, levels 1 to 100; a gift never lowers a balance already above 1,000,000. *Why:* the dearest item costs 9,000 coins and nothing opens after level 20, so the limits leave room for any test without numbers that break the HUD. *Instead of:* the Studio menu's ceiling of 2,147,483,647 for both.
- **2026-12-12 — The admin menu has a remote of its own, and its edits are logged.** The `Admin` remote, with the sender checked in one place, replaces the `Market` remote's Studio-only `studioAdmin`. Each edit is printed to the server output, a refused sender is warned once, and a target other than the admin is told by a toast. *Why:* one handler to audit, and a record of who changed whom. *Instead of:* sharing the Market remote with the Studio-only DEV actions, or a silent change.
- **2026-12-12 — Gifts give, take or set.** Coins have Give, Take and Set; the level has Set. *Why:* the owner asked to "give money"; Set stays for exact test balances. *Instead of:* Set alone, as in the Studio menu.
- **2026-12-14 — The admin menu sets rebirths too.** A Rebirths box with Set, 0 to 10. *Why:* the top capes need rebirths, and testing them (or fixing a player's count) should not need climbing to level 70 ten times ([[rebirths]]). *Instead of:* rebirths only through play.
- **2026-12-16 — The admin menu resets a player to a first-time player.** A "Reset to new player" button for any player in the server, the admin included, on live servers too: a new player's progress, then the character made again at the lobby's spawn, out of a run, the arena and the tower, so the first minute plays as on a first join. In Studio it lasts for the play session, like every admin edit; on a live server it saves. It asks for a second click within 4 s. It keeps the Robux purchase ids, the invite records and the funnel's record, and clears the bundles. *Why:* the owner asked to "reset selected player or myself to a state as first time player ... with first time coins amount, wand, tutorial etc." Clearing the bundles lets the shop show them as to a new player; the purchase ids keep any purchase from paying twice, and keeping the funnel's record keeps resets out of the first-minute analytics. *Instead of:* the Studio-only "DEV: reset progress" for the admin alone (which keeps the bundles); a kick and rejoin, which would end a Studio playtest and, since Studio edits do not save, bring the old progress back; a reset without the respawn, which would leave a player mid-run or past the tutorial's start.
- **2026-12-16 — The admin panel is twice as large, in two columns.** 700 × 600 in the middle of the screen, shrunk to fit a smaller one; larger text and buttons; the players and the picked player's numbers on the left, the edits in labelled cards on the right, the reset apart in a red Danger zone, the server's answer in a strip at the bottom. *Why:* the owner asked to "make admin view overall twice larger and more clean and clear UI". *Instead of:* the 300 × 418 column above the Admin button, which would not fit a 720 px screen at twice its height.

## Open questions

- The admin log is only in the server output and is gone when the server closes. Should it be kept (a DataStore log, or a message to the owner)?
- Should the shops' other Studio-only DEV buttons come to the live admin menu too? (The reset came on 2026-12-16, as "Reset to new player".)
- Should the admin see other players' coins and levels change live, rather than when they look again?

## Related

[[progression]] · [[hud-and-spellbook]] · [[architecture]] · [[onboarding]] · [[feedback-2026-12-12-live-admin-menu]] · [[open-questions]]
