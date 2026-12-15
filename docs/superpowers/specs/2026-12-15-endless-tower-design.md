# The endless tower, the new first minute and the lobby move — design

Date: 2026-12-15. Owner: the repo owner (Spellsmith). Approved approach: **A, tag and hide**. Status: approved by the owner on 2026-12-15 ("Approve it"). The owner's words are in `raw/2026-12-15-feedback-endless-tower-coop-gear.md`.

This is the first of three projects agreed on 2026-12-15. The other two (the gear screen with enchanting, and co-op maps with three difficulties) are outlined at the end and get their own designs.

## Intent

A review on 2026-12-15 found that a new player does not fight anything for the first one and a half to three minutes: they must buy a wand, buy a rune, forge a spell, hit a dummy five times, pick a mission and sit through two held loading screens and a cinematic first. Roblox counts the players who leave in the first minute and between minutes one and three, and recommends a game less when many do. The same review found that the game's content is three hand-built solo missions, which players finish faster than maps can be made.

The owner wants a single-player endless mode that starts right in front of the spawn, so a new player is fighting within seconds, always has a next stage in sight, and never runs out of stages. In the owner's words:

- "we could spawn player with first wand in hand and first fireball spell selected and show arrows to go to stage 1"
- "it should be quite easy win for player and right away level 1 or even 2 reached with nice sound effect and visual presentation (not in middle of screen of course to not disturb the player if he still fights, progress line view would be perfect I think)"
- "each player sees only its enemies and its spells, so for me playing I would see other players just running around"

Success, measured with a stopwatch on a phone with a brand new account: casting within about 5 seconds of the game loading, first kill by about 15 seconds, Stage 1 cleared with level 2 and a new rune by about 30 to 40 seconds, the first self-made spell by about 90 seconds, and at minute two a red gate ahead and the stage's progress on screen.

## Decisions taken with the owner (2026-12-15)

- **An endless tower replaces the lobby's north side.** A straight chain of round, clean arenas with walls at the sides. It starts after the river and the bridge, where the mission gate stands now: "after bridge we don't need there wooden paths to sides and anything else it should be clean and show the stage 1 where the gate stand now".
- **Gates between stages are holographic walls**: green when the player has that stage unlocked, red when it is locked.
- **Enemies get stronger stage by stage, with a boss and supporting minions every tenth stage.**
- **Thirty stages at launch**, with the three existing bosses at stages 10, 20 and 30; after stage 30 the stages repeat, stronger. The seven further bosses the owner pictures come as later updates.
- **Private enemies in a shared place.** Every player in the server walks the same arenas, but sees and fights only their own enemies and sees only their own spells. Other wizards are seen running around.
- **Twenty players a server.** The place is set to 60 today; the wiki's decision of 2026-12-07 was "about 20" and was never set.
- **A new player spawns with the first wand in hand and Fireball selected.**
- **Clearing Stage 1 gives a rune**, so the first self-made spell comes without a walk to a shop.
- **The level-up is not shown in the middle of the screen.**
- **Both markets, the missions gate and the leaderboards move behind the spawn**, into a part of the lobby extended south beside the orange tree.
- **Replaying, falling, jumping ahead, themes, a third leaderboard, removing the forced tutorial steps**: proposed by Claude, accepted by the owner ("Nothing missing"). Details below.
- **How private enemies are built: approach A** (below), with a trial at full load before anything is built on it.

## Decisions this reverses

Each gets a "Superseded on 2026-12-15" note on its page when this is built.

| Page | Decision | What replaces it |
|---|---|---|
| `onboarding` | 2026-12-08 "New players buy their first wand"; "After the wand, the training ground"; "The portal is shut until the training is done"; "The tutorial teaches the market and the forge" | A new player holds the first wand at spawn; the steps are Stage 1, the rune, the forge |
| `progression` | 2026-12-08 "The starting purse pays for the first wand and one rune" | The wand is free and the first rune is Stage 1's reward |
| `lobby` | 2026-12-07 "The lobby is safe"; 2026-12-08 "A high wall behind the gate"; 2026-12-14 "Leaderboards by the walk to the bridge" | South of the river stays safe; the tower begins north of it; the boards move south. "First enemies are visible from spawn" (2026-12-07) comes back |
| `missions` | 2026-12-12 "Every loading screen stays at least 5 s, and until the world has streamed in" (the owner's own request) | Only for joining: see "The new first minute". Approved with this design, after the reversal was pointed out |
| `effects-and-audio` | 2026-12-12 "Rewards are celebrated … a level gained bursts" | The burst in the middle of the screen goes; the rest stays |

"Credit every contributing player once" (`progression`, 2026-12-07) stands for shared enemies; a tower enemy can only ever have one contributor.

## Goals

1. A new first minute: fighting within seconds of loading, a first win at about 30 seconds, a first self-made spell soon after.
2. The tower: 30 physical stages that play endlessly, private to each player, with gates, bosses, replays and a jump stone.
3. Private enemies: every tower enemy belongs to one player and exists for nobody else.
4. The lobby rearranged round the tower's entrance.
5. Measurement: the first minute's steps are logged as a funnel, so its effect can be read from real players.

## Non-goals

- The gear screen, enchanting and essence (project 2). The tower pays coins and XP only for now; its rewards come from one function so essence can be added there.
- Co-op missions and difficulty levels (project 3). The three missions and the Battle Arena keep working as they do today, from the portal's Mission Select.
- New enemies, bosses or music; rune sockets; rune levels.
- Any change to capes, rebirths, daily rewards or the Robux shop.
- A lock on saves (missing today, and already a known risk with mission servers: `open-questions`).
- Final balance. Every number is a first guess to tune by play.

## Anti-goals (would make it a failure even if it "works")

- A new player made to wait, read, shop or choose before their first fight, or any window that opens by itself over the game in the first three minutes.
- One player's enemies hurting, slowing, blocking, or being hurt by another player; or a strong player changing anything in another player's stage.
- A mission run or the Battle Arena changed by the tower: a mission's own calls reaching tower enemies, or tower code running on a mission's server.
- The client deciding stage progress, a reward, a kill or a gate. A red gate that a cheating client walks through must gain them nothing.
- The tower slowing the server for everyone: more enemies alive than the trial proved safe.
- Anything sold that skips stages.

## Constraints

- **Where the work happens.** At the owner's word nothing is built on the Mac; the work continues on the other PC, on the branch `endless-tower` (main at `5154d01` plus this design, the plans and the wiki of 2026-12-15).
- **The folder and the place.** Whether `src/` equals the place has not been checked since the Mac pulled: the place was not open there. Before any build step, `python3 tools/push_src.py <studio id> --check` must report no differences.
- **The Mac's set-aside work.** The Mac's uncommitted work of 2026-12-10 is on GitHub as the branch `mac-wip-2026-12-10` (one commit on top of `7bd0110`, not merged). Eleven of its files are already on main; the rest is not: the wiki's entries of that day, and `studio/build_mission1_option_b.luau` and two art tools that exist nowhere else. Its edits to `studio/build_map.luau` and `tools/ui_art/bake_hud_map.py` are not on main either, but main's later versions replace them (the plan's Task 1 says why). It is merged before this project changes the same wiki pages. One file stays on the Mac, `tools/ui_art/build_spellbook.py`, because it holds a personal folder path.
- **The lobby is never rebuilt by re-running `studio/build_map.luau`.** Since 2026-12-11 every lobby change is written into the map script and applied to the live place by a one-off script with the same rules (`studio/lobby_cape_hall.luau` is the pattern), because a re-run would delete maps made in Studio, shuffle the lobby's trees and flowers and undo the owner's hand edits (`lobby`, `open-questions`).
- **Missions run on reserved servers of this same place** (`place = 0` for all three; `MissionService.luau`). So the tower's map and code exist on every mission server too, and in Studio a mission run shares the lobby's server.
- **Streaming is on**, with the world paused outside the loaded area. Moving a player far needs the place there streamed first (`RequestStreamAroundAsync`, up to about 6 s: `architecture`).
- **Performance cannot be measured in Studio**: an unfocused playtest window is throttled to about 15 frames a second. The trial needs a published private test place and a real phone.
- **Never tried**: two players at once, a real phone, streaming on a live server (`open-questions`).
- **The server decides** damage, kills, rewards, stage progress and unlocks.
- `AGENTS.md` holds for all of it: balance numbers in `Config.luau`, the wiki updated in the same change, `src/` equal to the place at every commit.

## Approaches

**A. Tag and hide (chosen).** Enemies stay what they are today: walking characters on the server (`EnemyService.spawn`, a model with a Humanoid in the workspace's `Enemies` folder, an AI step every 0.15 s). Each tower enemy gets an owner. It only chases its owner, only its owner's spells hit it, its attacks only reach its owner, and everything it sends to clients goes to its owner alone. Every other client hides it. All enemy types and the three bosses keep their behaviour, and missions and the arena keep the same enemy code. Its cost is the untested part: the server still runs every enemy as a walking character, up to 160 at once with 20 players and 8 each, and every client receives the ones near it even though it hides them.

**B. Numbers on the server, models on each player's device.** The server keeps only each enemy's position and health and moves it by arithmetic; each client builds and animates its own enemies. Lightest for the server and the network, but walking, hopping, pushes, pulls, leaps and the bosses' attacks all lean on server characters today, so it is a rewrite, and the missions would keep the old system beside it. It is the fallback for the tower only, if the trial of A fails and lowering the enemy cap does not save it.

**Not taken.** A shared corridor where everyone fights the same respawning enemies (Claude's first pick; the owner chose private enemies). A private server for each player (a loading screen before the first fight). Side-by-side lanes, one per player (caps the server and multiplies the map).

## The design

### 1. The trial (first, before anything is built on A)

A throwaway build in a private test place: tower enemies with owners, hidden for others, at the full load of 160 awake enemies, with one real phone connected. Simulated owners are acceptable for the load (the AI's cost is per enemy), as long as each enemy chases a moving target. It passes when the server keeps close to its 60 steps a second and the phone stays playable (first guess: 30 frames a second or better). If it fails: lower the cap of regular enemies per stage (8, then 6, then 5) and try again; if 5 still fails, approach B for the tower.

### 2. Private enemies

Nothing scopes an enemy to one player today (the "own damage numbers" of 2026-12-12 is a filter on the client). The seam to build on: `Targets.list` and `Targets.inRadius` already take the cast.

- **Where it runs.** The tower runs only on a lobby server (`Config.missionHere()` is nil). On a mission's server nothing of it starts.
- **Owner.** An enemy spawned for the tower carries its owner. Its summons inherit the owner.
- **Reaching players.** Everything an enemy does to players considers its owner only: the choice of target, area attacks and telegraphs, shoves, the Frost Slime's chill, an alarm that provokes its neighbours. An enemy heals or calls only allies of the same owner.
- **Being hit.** A spell hits a tower enemy only when its caster is the owner. Kill credit, coins and XP go to the owner.
- **Events.** The enemy's effects, hits, statuses, telegraphs, death and coin events go to the owner's client, not to all.
- **On other clients** the enemy is hidden: invisible, no name plate, not under the cursor and not lockable (the aim and the target lock walk the whole `Enemies` folder today), and never the boss in the HUD's boss bar (it takes the first boss it finds today).
- **Collisions.** Enemies block players today and the game has no collision groups. Tower enemies get server-side collision groups so they collide with the map only. Claude's call: on a lobby server players do not collide with each other, so nobody blocks a gate.
- **Mission-wide calls** (`Enemy.clear`, `banishMinions`, `setPeaceful`, `healBosses`, `awaken`, and `onDeath` pointing at the mission) skip tower enemies, since in Studio a run shares the lobby's server.
- **Spells.** A tower cast's effects are sent to its caster only. Claude's calls: other players still see the wizard's casting pose, and other wizards in the tower are drawn slightly faded, to read as "in their own run".
- **How many.** At most one stage's enemies are alive per player: they appear when the player enters a stage and are removed when the player leaves it, falls, jumps away or leaves the game. One exception inside that limit, Claude's call: for a player who has never cleared Stage 1, Stage 1's enemies stand in the arena from the moment the player spawns, so the first thing a new player sees across the bridge is slimes. They stay in their territory until the player comes.
- Enemies in missions, the Battle Arena and the training grounds stay shared, as today.

The appendix lists the places in today's code that send to every client or assume shared enemies.

### 3. The tower

**The map.** Thirty round arenas in a straight line running north from the bridge, built by a new script with the map builder in the place (`ServerStorage.Spellsmith.MapBuilder`, 8 by 8 stud tiles), so it can be rebuilt. First guesses: an arena about 96 studs across, a neck about 20 wide, side walls high enough that nothing is seen over them. The first arena begins at the north end of the bridge. The strip north of the river is only about 57 studs deep (the river's bank at z 16, the high wall at z −41), so the arena reaches through the wall into the forest backdrop: the backdrop's ground and trees along the tower's line are cleared, and the tower has its own ground. The ground further north is free: the missions sit near z −3,000 at x 3,000, 6,000 and 9,000, the arena at x −3,000. Arenas are clean: floor, walls, gates, at most a few props at the edges. Each ten stages has its own colours: the forest's for 1 to 10, the mire's for 11 to 20, the grotto's for 21 to 30.

**Stages as data.** One table in `Config.luau`: for each ten stages its theme, the enemy types it draws from and its boss; a formula gives the number of enemies and a strength multiplier (health and damage) for any stage number. First guesses: stages 1 to 10 use Mission 1's enemies (Green Slime 35 health, Frost Slime 90, Armored Golem 200; boss Crystal Guardian 1,000), 11 to 20 Mission 2's (Venom Spitter, Spore Shaman, Mire Brute; boss Mycelium Overlord 1,500), 21 to 30 Mission 3's (Crystal Crawler, Spore Stalker, Crystal-Wing Bat; boss Crystalline Spore Behemoth 2,400). Stage 1 is three or four Green Slimes: an easy win. A boss stage is the boss with a few minions. Stage numbers above 30 use arena ((n − 1) mod 30) + 1 with the multiplier still growing.

**Playing a stage.** Walking in through a green gate brings that stage's enemies after a short beat. When the last one falls the stage is cleared: a clear reward the first time, the gate ahead turns green, and the player's highest stage is saved. Entering a cleared stage again, from either side, brings its enemies again, with the gate ahead already green: this is how a stuck player earns coins. Enemies' coins and XP grow with the stage's multiplier.

**Gates.** A translucent wall across each neck, drawn by each client from its own progress: green and passable up to the player's highest cleared stage plus one, red and solid beyond it. A gate shows its stage number, and "Boss" on every tenth. The server never trusts the gate: a player standing in a stage they have not unlocked gets no enemies and no rewards and is put back.

**After stage 30.** The gate at the far end of arena 30 takes the player to arena 1, as stage 31.

**Falling.** The player comes back at the entrance of the stage they fell in, and that stage starts over.

**The jump stone.** At the tower's entrance, by the bridge: it lists the player's highest stage and every boss stage they have beaten, and moves them there. A jump, like the lap after stage 30, covers the view only until the place there has streamed in: no fixed minimum.

**On screen in the tower.** The bar under the minimap that runs and the arena use (`PlaceBar.luau`) shows the stage and how many enemies are left, with Leave, which goes back to the entrance. The goals panel steps out there, as it does on a run; the bar and the gate ahead are the goal on screen.

**Music.** Off a run the music switches to Mission 1's track north of z −1,500 today (`MusicController.luau`), and the tower runs past that. The tower keeps the lobby's track.

**Saved.** The player's highest cleared stage, in their profile (the save stays version 1; the field is optional and a save without it starts at 0). A rebirth keeps it: a rebirth resets only the level and the XP and trims the carried items to the limit (`Progression.rebirth`), so a reborn wizard keeps their wand, their coins and, Claude's call, their tower progress.

**Leaderboard.** A third board, "Highest Stage": a third entry in `LeaderboardService`'s `BOARDS` with its own ordered store, and a third screen placed with the other two.

### 4. The new first minute

- **Joining.** Every loading screen stays up at least 5 seconds today, joining included, at the owner's request of 2026-12-12 ("Make sure loading screen loads at least 5s"), partly so the world has streamed in before it lifts. The video's first rule is the opposite: the first seconds are the ones Roblox counts. This design lifts the join screen as soon as the player's progress has arrived and the ground round the spawn has streamed in, with no fixed minimum, and keeps the 5 seconds for mission trips. The owner approved this with the design on 2026-12-15, after being told it reverses that request.
- **A new player** owns the first wand (Set Spark) with Fireball in its first slot, carried and in hand (the admin menu's "portal" action already builds exactly this). Claude's call: the starting purse is 0, so every coin is earned.
- **The tutorial's steps** become: go to Stage 1; pick a rune; forge a spell; done. The old steps (buy a wand, buy a rune, hit the dummy five times, step into the portal) go, and with them the portal's refusals for them, the step names in the goals panel (`Goals.luau`) and in the daily window's gate, and their checks (`studio/check_casts.luau`'s tutorial section, which also asserts the 250 purse). The pointers keep their rules: one thing at a time, shown only after `Config.HintDelay`, gone the moment the player does it. One exception, the owner's: the arrows to Stage 1 show at once for a player who has never cleared it. Only test saves exist; a save that owns a wand counts as done.
- **The portal** refuses nobody. Entering a mission or the arena before the tutorial is done ends it, as entering the arena does today; the Stage 1 rune stays owed. Mission 1's own first-run guide (`guideM1`) is untouched.
- **Stage 1's first clear** pays enough XP to reach level 2 exactly then, and offers one of the three first runes (Frost, Burst, Chain), free, once. Claude's call, approved with the design: the three runes appear floating in the middle of the cleared arena and the player walks into one. No window opens; the full-screen "RUNE LEARNED" reveal cannot land in a fight, since the runes are in Stage 1, which is clear, and a player has no enemies anywhere else; the arrow points at the runes while gate 2 is already green; a pick not yet taken is saved, and the runes are there again when the player next enters Stage 1. The pick leads into the existing forge step (the Spellbook button glows, the forge starts from the new rune, Create & Equip glows).
- **The level-up** has three parts today: a burst in the middle of the screen (`Rewards.levelUp`), a "LEVEL UP" toast that slides in from the left with what the level brings, and the rebirth notice. The burst goes, everywhere in the game. The XP bar flashes instead, and the toast and the sound stay.
- **Shops** are introduced by the existing contextual hints (Wands & Staffs when the purse first pays for an upgrade, the Spells Market when a rune first comes within reach), pointing at their new places.
- **The daily reward's window** keeps waiting until the tutorial is done, and also waits while the player is in the tower. The Starter Pack notice is a toast and follows the same rule.
- **The funnel.** Each first-time step is logged once per player with Roblox's analytics funnel events: joined, first cast, first kill, Stage 1 cleared, rune picked, spell forged, Stage 2 cleared, Stage 5 cleared, Stage 10 cleared.

### 5. The lobby move

Written into `studio/build_map.luau` and applied to the place by a one-off script, as every lobby change since 2026-12-11.

- **What moves south:** the Spells Market and Wands & Staffs (at (∓43, −8) today) with their two salesmen, who stand outside the lobby's folder in `Workspace.Salesmen`; the mission gate with its stairs, piers, banners, crystals and lanterns (at (0, −32)); the two leaderboards (at (−16, 8) and (20, 8)).
- **Where:** a new plaza behind the spawn. The room is east of the training wing's east wall (x 0) and south of today's south wall (z 96), where a tree line stands; the maple at (54, 84) is the owner's "orange tree"; the Cape Hall fills x 49 to 193, z 37 to 90. Claude's proposal for the arrangement: today's north side turned round, with the gate at the far south facing the spawn, a market at each side of the walk to it, and the boards beside that walk. The owner sees it from above before it is built.
- **What goes, north of the river:** the walks, the two lamps, the gate's place, the markets' places, the tall oaks and the high wall's middle. The bridge stays.
- **Positions written into code** follow: the portal's (`PortalService.luau`, `Main.server.luau` where it is kept loaded for streaming, `MissionService.luau`'s arrival fallback, `PortalEffects.luau`), the arrows' routes and the hints' spots (`GuideArrows.luau`, `Tutorial.luau`), the boards' places (`CapeHall.luau`).
- **The portal** still opens Mission Select with the Battle Arena first. Its sign reads "Missions" until the co-op project, then "Co-op Missions".
- **The no-cast box** (`NoCastMin`/`NoCastMax` on `Map.Lobby`, z −41 to 160 today) ends at the river's north bank, so spells work from the tower's first step, and reaches south over the new plaza.
- **The invisible walls** follow: the north one opens for the tower, the south one moves out.
- **The minimap** is baked again for the new lobby (`tools/ui_art/bake_hud_map.py`). What the minimap shows inside the tower is left to the builder.
- **The server's player limit** becomes 20.

## Order of work

The game is not open to players yet, and the owner plays it in Studio after every step, so every step leaves the game whole: the shops and the missions gate have their new home before the tower takes their old one.

1. On the branch `endless-tower`: merge the Mac's set-aside work from `mac-wip-2026-12-10`; check that the place equals `src/`.
2. The trial of private enemies at full load.
3. The lobby move: the south plaza shown to the owner from above, then built; the markets, the gate and the boards moved; the north side cleared.
4. The tower's map, stages 1 to 10 and the new first minute (which removes the old tutorial steps), with the funnel.
5. Stages 11 to 30, the bosses, the lap after 30, the jump stone, the board.

## Left to the builder

- Every number: arena and neck sizes, enemies per stage, the strength formula, coins and XP per stage, the clear rewards.
- How the tower's code is split into modules, and the names of remotes and attributes.
- The look of the gates, the floating runes and the jump stone, within the game's existing art.
- The exact pass marks of the trial.
- Whether each theme also changes the sky and lighting (`MissionLook.luau` can do it), and what the minimap shows in the tower.
- New checks in `studio/check_casts.luau` for the new steps and the tower.

## Appendix: today's code that private enemies touch

Line numbers are of `5154d01`.

- **Sent to every client today:** `EnemyService.luau` 615, 663, 924, 1103 (the brains' `ctx.fx`), 1112, 1130, 1136, 1151, 1194, 1244, 1268, 1286, 1295, 1300, 1340, 1348, 1530; `SpellService/init.luau` 144 (`send`), 165, 203, 358.
- **Assumes shared enemies:** the target choice walks every live player (`EnemyService.luau` 954 to 965, 1476 to 1488); `playersIn`, `playersNear` and `hurt` (888 to 912, 1073 to 1093) and the charge's shove (1218); `alarm` (973 to 992); the Frost Slime's chill (1535 to 1547); `wounded` and `heal` (1253 to 1275); summons (1279 to 1290, 1383); kill credit (618 to 623); the HUD's boss bar (`HUDController.luau` 617 to 629); the client's aim and target lock (`init.client.luau` 158 to 216).
- **Mission-wide calls:** `MissionService.luau` 495, 622 to 623, 755, 836; `Main.server.luau` 400.
- **Colliders:** `EnemyService.luau` 79 to 81.

## Later projects (agreed in outline on 2026-12-15, designed separately)

**Project 2, the gear screen and enchanting.** One Wizard window that replaces the Stats window: the avatar with ten slots as in the owner's reference (Head, Cape, Wings, Robe, Boots; in hand, carried, Grimoire, Amulet, Ring). Cape and the two weapon slots are live; the other seven say "Coming". The weapon slots keep today's rule: one item in hand and one carried to swap to, either a wand or a staff. Tapping a live slot shows what the player owns for it and an upgrade with before and after numbers. Proposed by Claude and not yet confirmed: the upgrade level belongs to the slot, costs coins and essence (a material dropped only in play), always succeeds, and the screen is called Enchanting, not a forge. Rune sockets come later.

**Project 3, co-op maps.** Five maps (the three missions and two more), each in three difficulties (Apprentice, Adept, Archmage), for one to five players, with more and stronger enemies as players join. Harder levels add attack patterns and element shields that only the matching element breaks, not only health. No two-player minimum: one player may enter, and each extra wizard raises the pay.
