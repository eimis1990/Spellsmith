# The endless tower Implementation Plan

> **Status, 2026-12-15 (Windows PC):** built. Tasks 1, 3 to 5 and 7 to 13 are done and checked in Studio playtests (`check_tower.luau` "ok: tower"; `check_casts.luau`'s "owner:", "first minute:", "tower:", "progression", "tutorial:" and "hud:" sections ALL PASS; `wiki/log.md`). Task 6 was built to the owner's new drawing of the lobby instead of the south plaza below (`wiki/entities/lobby.md`, `wiki/sources/feedback-2026-12-15-new-lobby-layout.md`). Changes from the plan: pitch 104 and necks 16 wide (`wiki/entities/tower-map.md`); `Mission.move` is not exported (TowerService moves players itself, newest move only); the tutorial's pointers also dim the screen (the owner's request mid-build). Left to the owner: Task 2 (the trial at full load on a phone), Task 6's player limit of 20 (the place's settings), Task 14's stopwatch run and two-wizard run.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Put a 30-arena endless tower with private enemies in front of the spawn, so a new player fights within seconds, and move the shops, the missions gate and the leaderboards to a plaza behind the spawn.

**Architecture:** Enemies stay server characters from `EnemyService.spawn`. A tower enemy carries its owner's user id: it fights, is hit by and sends events to that player only, and every other client removes it from its own world. `TowerService`, on lobby servers only, keeps each player's stage from where they stand in `Map.Tower`; stage data is pure (`TowerStages` over `Config.Tower`), and each client paints its own gates.

**Tech Stack:** Luau in Roblox Studio (streaming on); the Roblox Studio MCP through `tools/push_src.py`, `tools/run_checks.py` and `tools/ui_art/studio_mcp.py`; Python 3; git.

**Spec:** docs/superpowers/specs/2026-12-15-endless-tower-design.md

## Global Constraints

- The server decides damage, kills, rewards, stage progress and unlocks.
- Balance numbers live in `Config.luau`.
- The wiki is updated in the same change as the game, and `python3 tools/wiki_lint.py` reports 0 problems (`wiki lint: 0 problem(s)`). Every Wiki step also adds a `wiki/log.md` entry.
- `src/` equals the place at every commit: `python3 tools/push_src.py <id> --check` ends `0 difference(s)` (`<id>`: the MCP's `list_roblox_studios`).
- The lobby is never rebuilt by re-running `studio/build_map.luau`.
- A Studio playtest uses the live saves, so saving is switched off for checks as `AGENTS.md` describes.
- Work happens on the existing branch `endless-tower`. Commit code and wiki together, one commit per change. Push only when the owner asks.
- Never commit place files, bought assets or anything made from them.
- A **Commit** step means `git add <paths> && git commit -m "<message>"`, with the attribution line of whichever tool makes the commit, if it has one.
- **Run** `"<section>"`: with the Studio copy of `ProgressionService`'s `save` returning at its first line and a playtest started, `python3 tools/run_checks.py <id> "<section>"` ends `ALL PASS`, or `N FAILED` under `FAIL <name> -- <why>` lines. Then `studio/check_casts.luau` in the Server datamodel returns `PASS no server errors mention Spellsmith`, and after stopping `python3 tools/push_src.py <id>` ends `0 difference(s)`.
- **Edit run** `<file>`: `python3 tools/ui_art/studio_mcp.py execute_luau --code-file <file> --studio <id> --dm Edit`.
- **Look it up**: before code on collision groups, streaming, removing replicated instances on a client, analytics or the player limit, read the Roblox Studio MCP's `get_best_practices` and search its docs. Not from memory.

## Review Focus

1. **Another wizard's fight in my arena.** Their enemies never come for me, hurt, slow or block me, show on my screen or pay me; my spells pass through them. Tasks 3, 4, 5, with an enemy owned by the made-up id -1.
2. **Leaving a stage without winning** (walking out, falling, Leave, quitting). My enemies are gone at once; coming back starts the stage whole. Task 9, "tower: leaving".
3. **A new player who strays**: to the portal first, away with the rune untaken, or with a save from before the tower. No window opens, the portal lets them in, the slimes wait, the rune stays owed. Task 11.
4. **A mission run on the tower's server** (Studio shares one). Its `clear`, `banishMinions`, `setPeaceful`, `healBosses` and `awaken` leave owned enemies alone. Task 3, "owner: a mission's calls".
5. **Boss stages at the enemy cap.** Summons never lift a player over `maxEnemies`; one left when the boss falls does not block the clear; the Behemoth, asleep until a mission wakes it, fights. Task 13, "tower: boss stages".

---

## File Structure

Files under `src/` go by file name. A new `studio/` script is also named in `AGENTS.md`'s table.

| File | Responsibility |
|---|---|
| `TowerStages.luau` (new, ReplicatedStorage) | Pure stage data over `Config.Tower` |
| `TowerService.luau` (new, ServerScriptService) | Each player's stage, on lobby servers |
| `TowerController.luau` (new, SpellsmithClient) | What one client sees of the tower |
| `studio/trial_private_enemies.luau`, `lobby_south_plaza.luau`, `build_tower.luau`, `check_tower.luau` (new) | The load trial; the lobby move, once; `Map.Tower`; the edit-mode check |
| `Config.luau`, `CastZones.luau` | `Tower`, `StartCoins`, `Funnel`; the tower's marks |
| `EnemyService.luau`, `EnemyBrains.luau`, `SpellService/init.luau`, `SpellService/Targets.luau` | Owners, strength, owner-only targets and events |
| `ProgressionService.luau`, `Main.server.luau`, `MissionService.luau`, `LeaderboardService.luau`, `CapeHall.luau` | Saved `tower` and `funnel`, the new player; wiring; `Mission.move`; the boards |
| Client: `init.client.luau`, `SpellEffectsController.luau`, `GuideArrows.luau`, `Tutorial.luau`, `Goals.luau`, `HUDController.luau`, `HUDArt.luau`, `Rewards.luau`, `LoadingScreen.luau`, `MissionController.luau`, `MusicController.luau` | The pose, places, steps, the XP flash, the minimap, quick loading, the music rule |
| `studio/build_map.luau`, `studio/check_casts.luau`, `default.project.json`, `AGENTS.md`, `wiki/` | The lobby's rules, the checks, the `Tower` remote, the record |

**Check helpers.** New checks go before the runner in `studio/check_casts.luau`, are `alone = true` and end with `unown(ME); unown(STRANGER)`. Task 3 adds `ME = player.UserId`, `STRANGER = -1`, `spawnOwned(kind, owner, pos)`, `owned()` (the server's list), `unown(owner)`, `here()` (my position after `standAt(12)`). Task 9 adds `CastZones` and `Config` (required from `ReplicatedStorage.Spellsmith`), `gates` (`workspace.Map.Tower.Gates`), `arenaAt(i)` (a CFrame 3.5 over arena `i`'s centre), `stage()` (my `TowerStage`), `win()` and `fall()` (`Remotes.Tower` `"devWin"`, `"devFall"`) and `byStone()` (a CFrame 4 studs from the jump stone). In the check code, comment lines say what is done before the assertions.

---

### Task 1: Groundwork: the Mac's work merged, the place equal to `src/`

Needs the owner to have the place open in Studio.

**Files:**
- Create (from `origin/mac-wip-2026-12-10`): `studio/build_mission1_option_b.luau`, `tools/ui_art/build_key_icons.py`, `tools/vfx/build_element_circles.py`
- Modify: `wiki/log.md`, nine wiki pages (Step 4), `wiki/concepts/open-questions.md`, `AGENTS.md`

The branch is one commit on `7bd0110` with 39 files (`git diff --stat 7bd0110 origin/mac-wip-2026-12-10`; `git show origin/mac-wip-2026-12-10:<path>`):
- **Already in the repo, not brought over:** its 19 files under `src/` (three byte-equal to `endless-tower`, sixteen earlier states of scripts main went on from; Step 5 proves `src/` is the place), and `studio/build_mission2.luau`, `studio/build_map.luau`, `studio/check_casts.luau` and `tools/ui_art/bake_hud_map.py`, whose edits main superseded: Mission 2 is generated since 2026-12-13, the first Mission 1 they move was deleted on 2026-12-11, and the bake's `--region` covers the Mac's list of maps.
- **Unique, brought over:** the three under Create.
- **Merged by hand:** 13 wiki files.

- [ ] **Step 1:** `git fetch origin && git switch endless-tower`; `git status --short` prints nothing.
- [ ] **Step 2:** `git checkout origin/mac-wip-2026-12-10 -- studio/build_mission1_option_b.luau tools/ui_art/build_key_icons.py tools/vfx/build_element_circles.py`. Make the Option B script's first statement return `"refused: Map.Mission1B is the map made in Studio since"` when `workspace.Map:FindFirstChild("Mission1B")`: the place holds the only copy of Mission 1. Name the three in `AGENTS.md`.
- [ ] **Step 3: The log.** Copy the branch's eleven `## [2026-12-10]` entries, "Separate Mission 1 map 3,000 studs north of the lobby" to "Polish Spellbook fit …", unchanged into `wiki/log.md`, after "Wands & Staffs market stall mesh asset in headless Blender" and before the first `[2026-12-11]` entry.
- [ ] **Step 4: The pages.** The branch adds 19 `## Decisions` bullets dated 2026-12-10: `combat-and-controls` 1, `effects-and-audio` 1, `gui-art` 2, `hud-and-spellbook` 5, `level-structure` 1, `missions` 4, `mission-1-forest-path` 3, `studded-map-pack` 1, `training-dummy` 1. Insert each in date order unless its title is already there; where today's Current design contradicts one, end it with `Superseded on <date> by …`, naming the page's later entry. Bring nothing else: today's Current design is the truth. Mark the `open-questions` row "The Mac's set-aside work" as merged.
- [ ] **Step 5:** `python3 tools/wiki_lint.py` → `wiki lint: 0 problem(s)`. `python3 tools/push_src.py <id> --check` → `0 difference(s)`. On a difference stop and give the owner the list; never push or export to make it pass.
- [ ] **Step 6: Commit** `studio tools wiki AGENTS.md`: "Merge the Mac's work of 2026-12-10: its wiki entries, Option B's script and two art tools".

### Task 2: The trial of private enemies at full load

A spike: `src/` does not change; the trial's scripts live only in a private copy of the place. *Look it up*: streaming, and removing a replicated model on a client.

**Files:**
- Create: `studio/trial_private_enemies.luau`
- Modify: `wiki/concepts/architecture.md`, `enemy-behavior.md`, `open-questions.md`, `AGENTS.md`

**Interfaces:** consumes `EnemyService.spawn(typeId, position, opts)` and `EnemyService.pull(e, pos, duration)`; produces the value of `Config.Tower.maxEnemies` (8, 6 or 5), or a stop.

- [ ] **Step 1: Write the script.** An Edit run puts two scripts into the open place and returns `"trial installed: 20 owners x 8"`. One knob: `local PER_OWNER = 8`.
  - Server, `TrialPrivateEnemies`: a flat anchored plate at (0, 200, -700) with 20 homes 80 studs apart, one per owner: the first player to join (streamed there, then moved) and the ids -1 to -19. Each owner gets the first `PER_OWNER` of 3 `GreenSlime`, 2 `FrostSlime`, `VenomSpitter`, `SporeStalker`, `CrystalWingBat` from `EnemyService.spawn`, the model's attribute `Owner` set. Every 0.5 s each enemy gets `EnemyService.pull(e, target, 1)`: the player's root for their own, a point circling the home (radius 20, a lap in 20 s) for the rest. `workspace` attributes `TrialHz`, `TrialHzMin` (mean and lowest `Heartbeat` rate over 60 s) and `TrialEnemies`.
  - Client, `TrialHide`: destroys each child of `workspace.Enemies` whose `Owner` is not the local `UserId`; a label shows `server <TrialHz> (min <TrialHzMin>) · client <mean fps> · <children of Enemies> of <TrialEnemies>`.
- [ ] **Step 2 (owner):** publish the place from Studio as a new private experience, "Spellsmith trial"; install there with an Edit run; publish again. Never run the script in the real place.
- [ ] **Step 3 (owner):** join the trial from a phone, walk among the eight enemies for two minutes, send a screenshot of the label and the phone's model.
- [ ] **Step 4: Read it.** Pass: server mean 55 or more, phone mean 30 or more, the label ending `8 of 160`, no error in the client's log. Fail on the numbers: `PER_OWNER` 6, then 5, repeating Steps 2 and 3. If removed models come back or raise errors, repeat the trial with hiding in place of removing: `TrialHide` leaves a stranger's model in place and sets every part's `LocalTransparencyModifier` to 1 and its `CanQuery` and `CanTouch` to false. If that holds, Task 5 hides instead of destroying, and the cursor's ray, the aim assist, `TargetLock`, the HUD's boss bar and the enemy animator each skip a model whose `Owner` is not the local `UserId`. Only if 5 fails on the numbers, or neither removing nor hiding holds, stop: the plan is re-made on the spec's approach B.
- [ ] **Step 5: Wiki.** `architecture`, `enemy-behavior`: a table of every run (cap, enemies, server mean and lowest, phone, its mean) and a Decisions entry with the cap. `open-questions`: "Are tagged enemies light enough for 20 players?" answered.
- [ ] **Step 6: Commit** `studio wiki AGENTS.md`: "Try private enemies at full load on a phone: the tower's enemy cap is <N>".

### Task 3: Enemy ownership on the server

*Look it up*: collision groups.

**Files:**
- Modify: `EnemyService.luau` (spawn 489–605, kill 609–631, the mission-wide calls 642–695, and every place the spec's appendix lists under "Assumes shared enemies" and "Colliders"), `MissionService.luau` (386–393), `Main.server.luau` (171–177, 243–258)
- Test: `studio/check_casts.luau`, "owner:"

**Interfaces (produces):**
- `EnemyService.spawn(typeId, position, opts)`: `opts.ownerId: number?`, any number. The record keeps `e.ownerId`; the model gets the attribute `Owner` before it is parented.
- `EnemyService.shared: { e }` and `EnemyService.owned: { [ownerId]: { e } }`, kept in step with `EnemyService.list` by one add and one drop that every spawn and removal uses. `EnemyService.targets(userId: number?) -> { e }`: the shared enemies and that owner's.
- `EnemyService.inRadius(pos, radius, cap, exclude, userId)` walks `targets(userId)`.
- `EnemyService.removeOwned(ownerId) -> number`: removes that owner's enemies with no reward, event or callback. Called on `PlayerRemoving`.
- `EnemyService.onOwnedDeath: ((e) -> ())?`: called for an owned enemy that falls, in place of `onDeath`.
- `EnemyService.ownedCap: number`, default `math.huge`: a summons is skipped when its owner has that many alive.
- Collision groups `TowerEnemy` (every part of an owned model) and `Wizards` (every part of a player's character, set in `Main`). `TowerEnemy` collides with neither.
- `Remotes.Market`, Studio only, beside `devWhere`: `"devSpawn", { type, owner, pos }`; `"devOwned"`, answered by `Fx "devOwned", { list = { { type, owner, pos, home, hp, dormant } } }`; `"devUnown", owner`.

- [ ] **Step 1: Write the failing checks.**

```lua
-- "owner: a stranger's slimes leave me alone; my own comes for me"
-- STRANGER's Green Slime 10 studs and Frost Slime 8 studs from me; 4 s later:
for _, s in owned() do assert(flatDist(s.pos, s.home) < 2, s.type .. " left its home") end
assert(hum.Health >= before and player:GetAttribute("Chilled") ~= true)
-- my own Green Slime 10 studs away:
assert(waitFor(function() return hum.Health < before end, 6), "my own slime never reached me")

-- "owner: a mission's calls leave owned enemies alone"
-- STRANGER's Guardian 20 studs away, its health hp; Remotes.Mission "enter", 1, then "leave", each awaited on my Mission attribute:
assert(#owned() == 1 and owned()[1].hp == hp)

-- "owner: collision groups" (P: PhysicsService)
-- every BasePart p of my own Green Slime's model:
assert(p.CollisionGroup == "TowerEnemy")
-- every BasePart p of my character:
assert(p.CollisionGroup == "Wizards")
assert(not P:CollisionGroupsAreCollidable("TowerEnemy", "Wizards") and not P:CollisionGroupsAreCollidable("TowerEnemy", "TowerEnemy"))
```

- [ ] **Step 2: Fail.** Run `"owner:"` → `3 FAILED`, each for no `devOwned` answer.
- [ ] **Step 3: Implement.** One rule, `e.ownerId == nil or e.ownerId == userId`, at every place the spec's appendix lists:
  - the target choice in `step`; `playersIn(at, radius, ownerId)` and `playersNear(a, b, half, ownerId)`, which `telegraph`, `ctx.line`, `ctx.shot`, `ctx.hazard`, `ctx.cloud` and `ctx.charge` call with their source's owner; the Frost Slime's chill;
  - `alarm` and `ctx.wounded` reach only enemies whose `ownerId` equals `e`'s;
  - `ctx.summon` and `bossAttack`'s spawn pass `ownerId = e.ownerId` and obey `ownedCap`;
  - `damage` returns `0, false` for an owned enemy unless `player.UserId == e.ownerId`;
  - `kill` credits only the owner, if they damaged it, and calls `onOwnedDeath`, not `onDeath`;
  - `clear`, `banishMinions`, `healBosses`, `awaken` and `MissionService`'s `anyBossAlive` skip owned enemies; `peaceful` stands down only unowned ones.
- [ ] **Step 4: Pass.** Run `"owner:"` → `ALL PASS`; `"mission"` → as before this task.
- [ ] **Step 5: Wiki.** `enemy-behavior` (owners; Decisions: tag and hide, approach B rejected), `architecture` (the groups, the check actions).
- [ ] **Step 6: Commit** `src studio wiki`: "Give enemies an owner: an owned enemy fights, alarms, heals and pays only its owner".

### Task 4: Spells and events for the owner only

**Files:**
- Modify: `EnemyService.luau` (the seventeen sends the spec's appendix lists, 615 to 1530), `EnemyBrains.luau` (181, 402), `SpellService/init.luau` (139–145, 165, 203, 358–362), `SpellService/Targets.luau` (9–52), `Main.server.luau`, `SpellEffectsController.luau` (740)
- Test: `studio/check_casts.luau`, "owner:"

**Interfaces:** consumes `e.ownerId`, `EnemyService.targets(userId)` and `inRadius(…, userId)`; produces:
- `EnemyService`: one local `send(e, name, data)`, to the owner's client when `e` has an owner (to nobody when that player is not in the server), else to all. `ctx.fx(e, name, data)` gains the enemy. A burn's batch is keyed by element, player and the enemy's owner.
- `SpellService`: one local `emit(cast, kind, data)`, to `cast.player` alone when `cast.private`, else to all. `execute` sets `cast.private = player:GetAttribute("TowerStage") ~= nil`.
- A private cast's `Fx "cast"`: whole to the caster; to each other client `{ player, element, behavior, pose = true }`, on which the client only plays `Gestures.play(char, behavior, element)`.
- `Remotes.Market` `"devStage", n | nil`, Studio only: sets the sender's `TowerStage`.

- [ ] **Step 1: Write the failing checks.**

```lua
-- "owner: my spells pass through a stranger's slime, and nothing about it reaches my client"
-- STRANGER's Green Slime at spot, 10 studs off; seen = {}; castAt("Fire", "Burst", "None", spot); 2 s later:
assert(owned()[1].hp == 35 and progress().coins == coins)
for _, kind in { "hits", "death", "telegraph", "coins" } do
	for _, d in seen[kind] or {} do assert(d.pos == nil or flatDist(d.pos, spot) > 6, kind) end
end

-- "owner: my own slime falls to my private casts, and every event reaches me"
-- "devStage", 1; my own Green Slime at spot; two castAt("Fire", "Projectile", "None", spot), 1.5 s apart:
assert(count("cast") == 2 and count("projectile") == 2 and count("projectileEnd") == 2 and directHits() == 2)
assert(count("death") == 1 and count("coins") == 1)
```

- [ ] **Step 2: Fail.** Run `"owner: my"` → `2 FAILED`: the first on `hp`, the second on `cast`.
- [ ] **Step 3: Implement.** `Targets.list` and `Targets.inRadius` ask `EnemyService` with `cast.player.UserId`. The four sends of `SpellService/init.luau` go through `emit`, the seventeen of `EnemyService.luau` through `send`; afterwards `grep -c FireAllClients` prints `1` for each file.
- [ ] **Step 4: Pass.** Run `"owner:"`, `"behavior"`, `"modifier"` → `ALL PASS` each.
- [ ] **Step 5: Wiki.** `enemy-behavior`, `effects-and-audio`: who receives what; other clients see only the pose. One client cannot show that a second receives nothing: say so; Task 14 does.
- [ ] **Step 6: Commit** `src studio wiki`: "Send an owned enemy's events and a tower cast's effects to their one player".

### Task 5: The client side of private enemies

*Look it up*: removing a replicated model on a client under streaming. If Task 2's trial settled on hiding instead of removing, build what its Step 4 describes in place of the destroying below; the check stays the same except its first assertion, which then reads that no stranger's model has a visible or clickable part.

**Files:**
- Create: `TowerController.luau`
- Modify: `init.client.luau` (after `Lock.init`, 676), `Main.server.luau`
- Test: `studio/check_casts.luau`, "owner:"

**Interfaces:** consumes the model attribute `Owner`, the player attribute `TowerStage` and the group `Wizards`; produces `TowerController.start(ctx)`, `ctx = { enemies = workspace.Enemies, state = state }`:
- On this client it destroys each child of `ctx.enemies` whose `Owner` is set and is not the local `UserId`: those there at the start, and each as it arrives. The cursor's ray, the aim assist, `TargetLock`, the HUD's boss bar and the enemy animator therefore never meet one, and do not change.
- It gives every part of another player's character `LocalTransparencyModifier = 0.5` while that player's `TowerStage` is set.
- In `Main`: `Wizards` collides with `Wizards` only when `Mission.isMissionServer()`.

- [ ] **Step 1: Write the failing check.**

```lua
-- "owner: a stranger's boss is not in my world"
-- STRANGER's Guardian 30 studs off, my own Green Slime 10 off; 20 times over 3 s:
for _, m in workspace.Enemies:GetChildren() do assert(m:GetAttribute("Owner") ~= STRANGER) end
assert(not pg.SpellsmithHUD:FindFirstChild("Boss", true).Visible and workspace.Enemies:FindFirstChild("Green Slime"))
-- once:
assert(#owned() == 2 and not game:GetService("PhysicsService"):CollisionGroupsAreCollidable("Wizards", "Wizards"))
```

- [ ] **Step 2: Fail.** Run `"owner: a stranger's boss"` → `FAIL` at the first assertion.
- [ ] **Step 3: Implement** `TowerController.start` and the line in `Main`.
- [ ] **Step 4: Pass.** Run `"owner:"` → `ALL PASS`.
- [ ] **Step 5: Wiki.** `enemy-behavior` (removed on other clients), `combat-and-controls` (wizards pass through each other on a lobby server). The fade needs two clients: Task 14.
- [ ] **Step 6: Commit** `src studio wiki`: "Take other wizards' tower enemies out of each client's world; wizards pass through each other in the lobby".

### Task 6: The south plaza

*Look it up*: how a place's player limit is set.

**Files:**
- Create: `studio/lobby_south_plaza.luau`, `wiki/entities/lobby-south-plaza-plan.svg`
- Modify: `studio/build_map.luau` (86–109, 142–146, 550–612, 918–947), `CapeHall.luau` (52–74), `GuideArrows.luau` (32–53), `Tutorial.luau` (351, 363, 374), `init.client.luau`, `HUDController.luau` (189), `HUDArt.luau`, `studio/check_casts.luau` (914–922, 1562)
- Test: the one-off's report; `studio/check_casts.luau`, "tower: lobby"

**The proposal the owner approves** (x, z; the approved numbers replace these):

| Thing | Today | Proposed |
|---|---|---|
| Plaza, walled | none | x 0 to 64, z 96 to 192; an opening in today's south wall, x 16 to 48 |
| Mission gate and what stands with it | portal (0, -32), facing south | portal (32, 176), facing north |
| Spells Market, Spell Merchant | (-43.4, -8) | (10, 148), facing east |
| Wands & Staffs, Wand Merchant | (43.4, -8) | (54, 148), facing west |
| Boards Power, Rebirths | (-16, 8), (20, 8) | (4, 112) facing east, (60, 112) facing west |

**Interfaces (produces):** `build_map.luau` constants `PLAZA_X0, PLAZA_Z0, PLAZA_X1, PLAZA_Z1`, `PLAZA_GATE_X, PLAZA_GATE_Z`, `MARKETS[i].x, .z`. `CapeHall.BOARDS = { { board, x, z, faceX, faceZ } }`. `GuideArrows.PLACES = { wands, spells, portal }`, each `{ route = { { x, z } }, marker = Vector3 }`, passed to `Tutorial` as `ctx.places`. On `Map.Lobby`: `NoCastMin = Vector3.new(-176, -50, 16)`, `NoCastMax = Vector3.new(192, 200, PLAZA_Z1)`. The gate's sign reads "Missions" (`text = "Missions"`). No name in the place changes (`MissionPortal.PortalTrigger`, `SpellForge`, `WandsMarket`, `Leaderboards`, `workspace.Salesmen`), so `PortalService`, `PortalEffects`, `Main` and `MissionService` need no edit.

- [ ] **Step 1: Draw it.** Write `wiki/entities/lobby-south-plaza-plan.svg` by hand, in the manner of `lobby-layout-plan.svg`: north up; the lobby's outline, the spawn, the Cape Hall, the training wing, the maple at (54, 84); the table's pieces with names and facing arrows; no pack piece. Link it from `lobby-layout-plan.md`.
- [ ] **Step 2 (owner): Approve it.** Show the drawing and the table. Nothing is built before the owner's yes; their numbers become the constants.
- [ ] **Step 3: Write the rules into `build_map.luau`:** the plaza's ground, walls and tree line as the Cape Hall's wing has them; the gate, markets and boards at the approved places; each salesman pivoted to its stall's frame times the offset the place has today; the invisible wall on z 96 kept only outside the opening, new ones round the plaza's other three sides; the no-cast marks.
- [ ] **Step 4: Write `studio/lobby_south_plaza.luau`** with the same rules, in the pattern of `studio/lobby_cape_hall.luau`. It returns `"refused: the south plaza is already built"` when `Map.Lobby:GetAttribute("SouthPlaza")`. Otherwise it fells what stands in the plaza's box, builds the plaza, opens the south wall, moves each group as one rigid body (the gate turned half round, the markets and salesmen slid), rebuilds the boards with `CapeHall.buildBoards`, rewrites the gate's sign, and sets the walls, the marks and `SouthPlaza = true`. Its report counts what moved in each group and prints the three `PLACES`: over each merchant's root at y 8.4, over the portal's trigger at y 15.5.
- [ ] **Step 5: Run it** (Edit run), then `python3 tools/push_src.py <id>`. Expected `south plaza built: …` with no group at 0; a second run answers `refused: …`. Paste the `PLACES` into `GuideArrows.luau`; make `check_casts.luau`'s two portal positions read `PortalTrigger.Position`.
- [ ] **Step 6: The minimap and the limit.** In `tools/ui_art`: `python3 bake_hud_map.py <id> --region -208 -100 224 224 --out minimap_lobby.png`; upload it; its id into `HUDArt.minimapLobby`, `z1 = 224` into `MINIMAPS.lobby`. Set the place's player limit to 20 (the owner's step in the Creator Hub if Studio cannot); an Edit run of `return game:GetService("Players").MaxPlayers` returns `20`.
- [ ] **Step 7: Check.** Run `"tower: lobby"` and `"progression"` → `ALL PASS` each.

```lua
-- "tower: lobby: the shops, the portal and the boards stand in the south plaza, where spells are off"
-- at: each merchant's root, the PortalTrigger, the Power board
assert(at.Z > 96 and at.X > 0 and at.X < 64, "not in the plaza: " .. tostring(at))
assert(lobby:GetAttribute("NoCastMin").Z == 16 and lobby:GetAttribute("NoCastMax").Z >= 192)
assert(string.find(texts(lobby.MissionPortal), "Missions", 1, true), "the gate's sign")
```

- [ ] **Step 8: Wiki.** `lobby` (Decisions: the move; "The lobby is safe" and "Leaderboards by the walk to the bridge" marked `Superseded on 2026-12-15 by …`), `lobby-layout-plan`, `mission-gate`, `spells-market`, `wands-staffs-market-stall`, `player-stats`, `combat-and-controls`, `architecture` (20 players). **Commit** `src studio wiki AGENTS.md`: "Move the markets, the mission gate and the leaderboards to a plaza behind the spawn; 20 players a server".

### Task 7: `Config.Tower`, `TowerStages` and the edit-mode check

**Files:**
- Create: `TowerStages.luau`, `studio/check_tower.luau`
- Modify: `Config.luau` (after `Arena`, 363–399)

**Interfaces (produces):** `Config.Tower`, first guesses:

```lua
Tower = {
	arenas = 30, open = 10, -- open: the highest stage that can be entered; Task 13 sets math.huge
	maxEnemies = 8, -- Task 2's result
	radius = 48, pitch = 120, neck = 20, wall = 40, -- studs: an arena, centre to centre, a neck's width, the walls' height
	beat = 1.2, ring = 16, aggro = 36, bossAggro = 48, bossMinions = 3,
	growth = 0.03, -- strength(n) = 1 + growth * (n - 1): health, damage, coins and XP
	clear = { coins = 20, coinsPerStage = 5, xp = 10, xpPerStage = 5, bossMult = 5 }, -- a stage's first clear
	themes = {
		{ name = "Forest", enemies = { "GreenSlime", "FrostSlime", "Golem" }, boss = "Guardian" },
		{ name = "Mire", enemies = { "VenomSpitter", "SporeShaman", "MireBrute" }, boss = "MyceliumOverlord" },
		{ name = "Grotto", enemies = { "CrystalCrawler", "SporeStalker", "CrystalWingBat" }, boss = "SporeBehemoth" },
	},
	-- stages 1 to 9 of a ten: how many of the theme's first, second and third enemy
	mix = { { 3, 0, 0 }, { 3, 1, 0 }, { 2, 2, 0 }, { 3, 2, 0 }, { 3, 1, 1 }, { 2, 2, 1 }, { 3, 2, 1 }, { 2, 3, 1 }, { 2, 2, 2 } },
	firstRunes = { "Frost", "Burst", "Chain" }, runeSpacing = 10, runeReach = 4, stoneReach = 14, coverBeyond = 200,
},
```

`TowerStages`, functions of a stage number `n >= 1` that read `Config.Tower` when called:
- `arena(n) -> number`: `((n - 1) % arenas) + 1`. `theme(n) -> table`: the theme of that arena's ten.
- `boss(n) -> string?`: the theme's boss when `arena(n) % 10 == 0`.
- `enemies(n) -> { string }`: the mix for the stage's place in its ten; on a boss stage `bossMinions` of the theme's first enemy; cut, first type first, so that the list plus the boss never passes `maxEnemies`.
- `strength(n) -> number`. `clearReward(n) -> { coins, xp }`: `coins + coinsPerStage * n` and likewise XP, both times `bossMult` on a boss stage.
- `unlocked(best, n) -> boolean`: `n <= best + 1 and n <= open`.
- `jumps(best) -> { number }`, ascending: every boss stage up to `best`, and `best + 1` when unlocked.

- [ ] **Step 1: Write `studio/check_tower.luau`** in the pattern of `studio/check_spells.luau` (a clone of the `Spellsmith` folder; returns `"ok: tower"`):

```lua
local T, S = require(copy.Config).Tower, require(copy.TowerStages)
assert(S.arena(1) == 1 and S.arena(30) == 30 and S.arena(31) == 1 and S.arena(61) == 1)
local one = S.enemies(1); assert(#one == 3 or #one == 4)
for _, id in one do assert(id == "GreenSlime") end
assert(S.boss(9) == nil and S.boss(10) == "Guardian" and S.boss(20) == "MyceliumOverlord" and S.boss(30) == "SporeBehemoth")
assert(#S.enemies(10) == T.bossMinions and S.theme(11).name == "Mire" and S.theme(31).name == "Forest")
for _, cap in { 8, 6, 5 } do
	T.maxEnemies = cap
	for n = 1, 90 do
		assert(#S.enemies(n) >= 1 and #S.enemies(n) + (S.boss(n) and 1 or 0) <= cap, "stage " .. n)
		assert(S.strength(n + 1) > S.strength(n))
	end
end
assert(S.strength(1) == 1 and S.strength(11) == 1 + 10 * T.growth and S.strength(31) > S.strength(30))
assert(S.clearReward(1).coins == 25 and S.clearReward(1).xp == 15 and S.clearReward(10).coins == 350)
T.open = 10; assert(S.unlocked(0, 1) and not S.unlocked(0, 2) and not S.unlocked(10, 11))
T.open = math.huge; assert(S.unlocked(10, 11))
assert(table.concat(S.jumps(0), ",") == "1" and table.concat(S.jumps(12), ",") == "10,13" and table.concat(S.jumps(30), ",") == "10,20,30,31")
```

- [ ] **Step 2: Fail.** Edit run of `studio/check_tower.luau` → an error naming `TowerStages`.
- [ ] **Step 3: Implement** `Config.Tower` and `TowerStages.luau`; `python3 tools/push_src.py <id>`.
- [ ] **Step 4: Pass.** Edit runs: `check_tower.luau` → `ok: tower`; `check_spells.luau` → `ok: 1020 spells`.
- [ ] **Step 5: Wiki.** New `wiki/concepts/endless-tower.md` (the tables above; Decisions: thirty stages, bosses at 10, 20 and 30, one strength multiplier for health, damage and pay), in `wiki/index.md`.
- [ ] **Step 6: Commit** `src studio wiki AGENTS.md`: "Describe the tower's stages as data: themes, enemies, bosses, strength and rewards".

### Task 8: The tower's map and the cleared north side

**Files:**
- Create: `studio/build_tower.luau`
- Modify: `studio/build_map.luau` (538–539, 716–721, 831, 932), `CastZones.luau`, `studio/check_tower.luau`

**Interfaces:** consumes `Config.Tower` and `MapBuilder.new(opts)` with its `region`, `setCell`, `land`, `buildGround`, `span`, `bound`, `finish`; produces:
- `Map.Tower`, `Map.Ground.Tower`, and on `Map.Tower` the attributes `Origin = Vector3.new(0, 0, -40)` (arena 1's centre), `Gate1 = Vector3.new(0, 0, 12)`, `Pitch`, `Radius`, `Arenas`, `Entrance = CFrame.lookAt(Vector3.new(0, 3.5, 36), Vector3.new(0, 3.5, 0))`. Arena `i`'s centre is `Origin + Vector3.new(0, 0, -Pitch * (i - 1))`; gate `i` is `Gate1` moved the same way.
- `Map.Tower.Gates.Gate1` to `Gate31`: anchored parts across the necks, 20 wide, 24 high, `Transparency = 0.6`, red, solid, attribute `Arena = i`. Gate 31 closes arena 30's far side; a strip 16 deep lies behind it.
- `Map.Tower.JumpStone` at (10, 0, 36): a standing stone of the builder's making, a model whose part `Stone` holds a `ProximityPrompt` named `JumpPrompt`.
- In `CastZones`: `tower() -> { origin, gate1, pitch, radius, arenas, entrance }?`; `arenaCentre(i) -> Vector3`; `towerArena(position) -> number?`: for a position north of gate 1 within `radius + 8` of the tower's line, the arena whose slot it is in (arena `i`'s runs from gate `i` to gate `i + 1`; the strip behind gate 31 is slot `arenas + 1`); else nil.

- [ ] **Step 1: Extend `studio/check_tower.luau`** (skipped while `Map.Tower` is missing):

```lua
local Z, tower = require(copy.CastZones), workspace.Map.Tower
assert(#tower.Gates:GetChildren() == 31 and tower:GetAttribute("Arenas") == 30 and tower:FindFirstChild("JumpStone"))
assert(Z.towerArena(Vector3.new(0, 3, -40)) == 1 and Z.towerArena(Vector3.new(0, 3, 11)) == 1 and Z.towerArena(Vector3.new(0, 3, 13)) == nil)
assert(Z.towerArena(Vector3.new(0, 3, -109)) == 2 and Z.towerArena(Vector3.new(80, 3, -40)) == nil)
assert(Z.towerArena(Z.arenaCentre(30)) == 30 and Z.towerArena(Z.arenaCentre(30) + Vector3.new(0, 0, -76)) == 31)
-- for every child m of Map.Lobby and Map.Forest, p its pivot's position:
assert(math.abs(p.X) > 60 or p.Z >= 16, m.Name .. " stands in the tower's footprint")
assert(#workspace.EnemySpawns:GetChildren() == MARKERS) -- MARKERS: counted in the place before the first build
```

- [ ] **Step 2: Fail.** With an empty folder `Map.Tower` made by hand, an Edit run errors at the first assertion. Delete the folder.
- [ ] **Step 3: Write `studio/build_tower.luau`.** `MapBuilder.new({ origin = Vector3.new(0, 0, -40), name = "Tower", missionId = 0, seed = 51 })`: `missionId = 0`, because `B.clear()` deletes the markers whose `MissionId` equals it, and nil would match every dummy's and Mission 1's. First it clears its footprint, `|x| <= 60` and z from 16 north to 88 past arena 30's centre, of the loose pieces of `Map.Lobby`, `Map.Forest`, `Map.Ground` and `Map.Bounds`; the bridge lies south of it. Then per arena: a round floor, a neck to the next, side walls `Config.Tower.wall` high with an invisible wall over them, and its gate, in its theme's colours from `MapBuilder.C` (the forest's, the mire's, the grotto's: the builder's pick). It returns `"tower built: 30 arenas, 31 gates, <n> parts"`; a re-run rebuilds `Map.Tower` and `Map.Ground.Tower` alone. `build_map.luau` gets the same footprint rule: no walk, lamp, oak, high wall or invisible wall there.
- [ ] **Step 4: Pass.** Two Edit runs of `build_tower.luau` give the same report; `python3 tools/push_src.py <id>`; Edit run of `check_tower.luau` → `ok: tower`. In a playtest, walk from the spawn over the bridge into arena 1: nothing blocks, and a cast works north of z 16.
- [ ] **Step 5: Wiki.** New `wiki/entities/tower-map.md` (the marks and sizes; Decisions: the minimap keeps the lobby's chart and draws nothing north of it; themes change colours only, not the sky), in `wiki/index.md`. `lobby` ("A high wall behind the gate" superseded; "First enemies are visible from spawn" back), `level-structure`.
- [ ] **Step 6: Commit** `src studio wiki AGENTS.md`: "Build the tower's thirty arenas north of the bridge and clear the lobby's north side".

### Task 9: `TowerService` and the saved progress, stages 1 to 10

*Look it up*: `RequestStreamAroundAsync`.

**Files:**
- Create: `TowerService.luau`
- Modify: `EnemyService.luau` (537–586, 633–637, 905–910, 1215, 1253–1275, 1519), `ProgressionService.luau` (`fresh` 83–115, `push` 301–334, `pack` 352–362, `restore` 380–510, `onDefeat` 681–696), `MissionService.luau` (417–425), `Main.server.luau` (416–420), `init.client.luau` (709), `default.project.json`
- Test: `studio/check_casts.luau`, "tower:"

**Interfaces:** consumes `spawn`'s `ownerId`, `removeOwned`, `onOwnedDeath`, `ownedCap`, `TowerStages`, and `CastZones.towerArena`, `arenaCentre`, `tower`; produces:
- `spawn`'s `opts.strength: number?`, default 1. The record keeps `e.strength` and `e.maxHp = def.hp * strength`, used wherever `def.hp` is shown, healed or compared; every hit the enemy deals is multiplied by it; a summons inherits it. `Progression.onDefeat` pays `def.coins` and `def.xp` times `enemy.strength or 1`.
- Saved `tower = { best: number, rune: "owed" | "taken" | nil }`: `{ best = 0 }` in `fresh`; in `pack`, `restore` (a save without it starts at 0) and `push`. `Progression.towerClear(player, stage, reward) -> boolean`: for a stage above `best` it sets `best`, pays the reward through `Progression.earn` and returns true.
- `Mission.move(player, cf)`: today's local, exported.
- `Tower.start()`: nothing when `Mission.isMissionServer()`; else sets `EnemyService.ownedCap = Config.Tower.maxEnemies` and `onOwnedDeath`.
- Player attributes `TowerStage` (the stage while they stand in an arena whose stage has begun, else nil), `TowerLeft`, `TowerCleared`.
- RemoteEvent `Tower` (added to `default.project.json` and the place), client to server: `"leave"`; in Studio only `"devWin"` (fells the sender's stage enemies as their own hits would) and `"devFall"` (kills the sender's character).

**Rules.** Every 0.2 s the server reads each living player's `CastZones.towerArena(root.Position)`.
- A player has a lap, 0 on walking in over the bridge; their stage is `lap * arenas + arena`.
- Into an arena whose stage is unlocked: their enemies are removed and the attributes set; `beat` seconds later, if they are still there, the stage's enemies spawn for them at `strength(stage)`: regulars on a circle of `ring` round the centre with `aggro`, the boss at the centre with `bossAggro`.
- Into a locked one: nothing spawns; they are put 8 studs south of that gate if they came from the arena before it, else at `Entrance`.
- The last enemy that is not a summons falls: leftover summons go, `TowerCleared` is set, `Progression.towerClear` gets `TowerStages.clearReward(stage)`.
- Out of every arena, on `"leave"` (to `Entrance`), on dying and on leaving the game: `EnemyService.removeOwned`. A fallen player's new character is put 8 studs north of the gate of the arena they fell in, which starts the stage over.
- A move longer than `coverBeyond` is covered: `Fx "travel", { to = "lobby", teleport = false, quick = true }`, then `Mission.move` 0.8 s later.
- While `best == 0` and the player is outside arena 1, Stage 1's enemies stand there for them; walking in adopts them.

- [ ] **Step 1: Write the failing checks.**

```lua
-- "tower: Stage 1 brings three slimes, and clearing it pays once and opens stage 2"
local coins = restored({ tower = { best = 0 } }).coins; moveTo(arenaAt(1))
assert(waitFor(function() return stage() == 1 and player:GetAttribute("TowerLeft") == 3 end, 4))
for _, e in owned() do assert(e.owner == ME and e.type == "GreenSlime" and e.hp == 35) end
win(); assert(waitFor(function() return player:GetAttribute("TowerCleared") == true end, 3))
local s = progress(); local first = s.coins - coins
assert(s.tower.best == 1 and first >= 25 + 12 and #owned() == 0)
moveTo(arenaAt(2)); assert(waitFor(function() return stage() == 2 end, 4))
-- back in arena 1 with its three slimes again; coins = progress().coins; win(); 1 s later:
assert(progress().tower.best == 1 and progress().coins - coins < first, "a second clear paid the clear reward")

-- "tower: leaving any way removes my enemies" (best = 3)
for _, how in { "walk", "leave", "fall" } do
	moveTo(arenaAt(2)); assert(waitFor(function() return #owned() == 4 end, 4), how)
	if how == "walk" then moveTo(CFrame.new(0, 3.5, 36)) elseif how == "leave" then Remotes.Tower:FireServer("leave") else fall() end
	assert(waitFor(function() return #owned() == 0 end, 2), "enemies left after " .. how)
end
char = player.CharacterAdded:Wait()
assert(waitFor(function() return stage() == 2 and #owned() == 4 end, 12), "the stage did not start over where I fell")

-- "tower: a locked stage gives nothing and puts me back" (best = 0, standing in stage 1)
moveTo(arenaAt(2)); task.wait(1.5)
assert(stage() == 1 and CastZones.towerArena(char:GetPivot().Position) == 1 and #owned() == 3)
moveTo(arenaAt(5)); task.wait(1.5)
assert(stage() == nil and flatDist(char:GetPivot().Position, Vector3.new(0, 0, 36)) < 6 and progress().tower.best == 0)

-- "tower: a save without the field starts at 0, and a rebirth keeps it"
assert(restored({}).tower.best == 0)
restored({ tower = { best = 7 }, level = 25 }); Remotes.Meta:FireServer("rebirth"); task.wait(1)
assert(progress().rebirths == 1 and progress().tower.best == 7)
```

- [ ] **Step 2: Fail.** Run `"tower:"` → the four new checks fail, `tower` being nil.
- [ ] **Step 3: Implement.** `Main` calls `Tower.start()` after `Arena.start()`; the client keeps the State's `tower` as `state.tower`.
- [ ] **Step 4: Pass.** Run `"tower:"`, `"owner:"`, `"progression"` → `ALL PASS` each.
- [ ] **Step 5: Wiki.** `endless-tower` (the rules), `progression` (the saved field), `rebirths`, `enemy-behavior` (strength), `architecture` (the remote, the attributes), `open-questions` (tower enemies pass through each other).
- [ ] **Step 6: Commit** `src studio wiki default.project.json`: "Make the tower playable: private stages 1 to 10 with rewards, falls, Leave and saved progress".

### Task 10: Gates, the stage bar and the music rule

**Files:**
- Modify: `TowerController.luau`, `init.client.luau`, `MusicController.luau` (72–90), `HUDController.luau` (639), `MissionController.luau` (852–878), `LoadingScreen.luau` (132–133)
- Test: `studio/check_casts.luau`, "tower:"

**Interfaces:** consumes `state.tower.best`, the attributes `TowerStage`, `TowerLeft`, `TowerCleared`, `Map.Tower.Gates`, `CastZones.towerArena` and `PlaceBar.new(parent, name, onLeave) -> anchor, title`; produces:
- `TowerController.refresh()`, on every State and when a gate streams in. Gate `i` shows stage `lap * 30 + i` (the lap of the player's stage, 0 outside), with "BOSS" under it on a boss stage. Unlocked: green, and `CanCollide = false` on this client. Locked: red and solid.
- A bar from `PlaceBar.new` in a ScreenGui `SpellsmithTower`, shown while `TowerStage` is set: `Stage <n>  ·  <left> left`, then `Stage <n>  ·  Clear`; Leave sends `"leave"`. The goals panel hides meanwhile.
- `Loading.fill(0, ready)`: with a least time of 0 the line is full the moment `ready()` holds, waiting for no image. `handlers.travel` passes 0 when `d.quick`.
- `MusicController`: a position inside the tower (`towerArena` not nil) keeps the lobby's track. Its check, past z -1500, comes with Task 13's jump.

- [ ] **Step 1: Write the failing checks.**

```lua
-- "tower: gates are green up to my best stage plus one and red past it" (best = 1, in arena 1)
local function open(i) local g = gates:FindFirstChild("Gate" .. i); return g and not g.CanCollide and g.Color.G > g.Color.R end
assert(waitFor(function() return open(1) and open(2) and gates:FindFirstChild("Gate3") and not open(3) end, 4))
assert(string.find(texts(gates.Gate2), "2", 1, true)) -- gate 10's "BOSS" is asserted in Task 13, where a jump reaches it

-- "tower: the bar counts my enemies, and the goals panel steps out"
assert(waitFor(function() return string.find(texts(pg.SpellsmithTower), "Stage 1  ·  3 left", 1, true) end, 4) and goalNow() == "")
win(); assert(waitFor(function() return string.find(texts(pg.SpellsmithTower), "Stage 1  ·  Clear", 1, true) end, 3))
```

- [ ] **Step 2: Fail.** Run `"tower: gates"`, `"tower: the bar"` → `FAIL` each.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Pass.** Run `"tower:"` → `ALL PASS`; `"mission"` → as before.
- [ ] **Step 5: Wiki.** `endless-tower` (gates, the bar), `hud-and-spellbook`, `audio`, `missions` (a quick travel has no least time).
- [ ] **Step 6: Commit** `src studio wiki`: "Show each wizard their own gates and a stage bar in the tower, under the lobby's music".

### Task 11: The new first minute

**Files:**
- Modify: `Config.luau` (76–78), `ProgressionService.luau` (83–151, 364–376, 439–450, 664–678, 715–731, 818–825), `SpellService/init.luau` (166–174), `Main.server.luau` (371–392, 409), `TowerService.luau`, `TowerController.luau`, `GuideArrows.luau`, `Tutorial.luau` (206–229), `Goals.luau` (53, 84–105), `init.client.luau` (747–761, 770–776), `Rewards.luau` (174–219), `HUDController.luau`, `MissionController.luau` (1009–1032), `studio/check_casts.luau` (507–515, 547–604, 719–758, 924–1044, 1135–1152)
- Test: `studio/check_casts.luau`, "first minute:", "progression", "tutorial:", "hud:"

**Interfaces:** consumes `Progression.towerClear`, `tower.rune`, `Config.Tower.firstRunes`, `runeSpacing`, `runeReach`, `GuideArrows.PLACES` and `Loading.fill(0, ready)`; produces:
- `Config.StartCoins = 0`. Deleted with their uses: `TrainingHits`, `TrainingHitCoins`, `Progression.trainingHit`, `Progression.portalRefusal`, the State's `trainHits`, a cast's `trains`, the client's `NO_WAND`.
- `fresh`: owns `Wand01` with the starter spell in slot 1, carried and in hand; `tutorial = "stage1"`.
- Steps `"stage1"`, `"rune"`, `"forge"`, `"done"`. `restore` rebuilds `carried` from the save; a save without `tower` that owns an item is `"done"`, and so is a step it does not know.
- `Progression.towerClear`, on Stage 1's first clear, also: at level 1, adds exactly the XP still missing to level 2 (`Progression.gainXp`); sets `tower.rune = "owed"`; moves `"stage1"` to `"rune"`.
- `Progression.takeRune(player, id) -> boolean`, only while `tower.rune == "owed"` and `id` is in `firstRunes`: owns the rune, sets `"taken"`, moves `"rune"` to `"forge"`, sends `Fx "learned", { kind, id }` (kind: the rune's category). `saveSpell` moves `"forge"` to `"done"`.
- `TowerService`: while a player's rune is owed, arena 1 brings them no enemies and shows as clear; the runes are at `arenaCentre(1) + Vector3.new((i - 2) * runeSpacing, 0, 0)` in `firstRunes`' order. The server calls `takeRune` when the player comes within `runeReach` of one after having been out of reach of all three, so a player standing there as they appear must step off and back. `TowerController` floats the three, as their `RuneArt` icons, for that player alone.
- `GuideArrows.PLACES.stage1 = { route = { { 0, -40 } }, marker = Vector3.new(0, 12, -40) }`, "Stage 1", shown at once with its line while `tower.best == 0`; at step `"rune"` the arrow hovers over the middle rune.
- `Goals`: `STEPS = { "stage1", "rune", "forge" }`, titled "Clear Stage 1", "Pick a rune", "Forge a new spell".
- `Rewards.levelUp` is deleted; `HUD.flashXp()` flashes both XP bars; the toast and the sound stay.
- `Mission.arrive` on a lobby server calls `Loading.fill(0, ready)`, ready when `ctx.synced() and groundReady(nil)`.
- The daily window and the Starter Pack toast wait for `tutorial == "done"` and `TowerStage == nil`.

- [ ] **Step 1: Write the failing checks,** and rewrite the old ones: `restored()` loses `trainHits`; the "progression" checks about the 250 purse, the wand step and the training assert the lines below instead; the "tutorial:" checks of the wand and rune steps and of the move on to the training ground go, and the forge-step ones read "STEP 3 OF 3"; "hud: a level-up …" starts from `{ level = 2, xp = 75 }` and levels on a Stage 1 kill.

```lua
-- "first minute: a new player holds the first wand with Fireball, has no coins and is sent to Stage 1"
Remotes.Market:FireServer("devReset"); local s = progress()
assert(s.coins == 0 and s.carried[1] == "Wand01" and slotOf(s, 1).ElementId == "Fire" and s.tutorial == "stage1" and s.tower.best == 0)
expectGoal("STEP 1 OF 3", "Clear Stage 1")
assert(waitFor(function() return arrows() == "Stage 1" end, 1), "the arrows to Stage 1 did not show at once")
assert(waitFor(function() return #owned() == 3 end, 3), "no slimes wait in Stage 1")

-- "first minute: Stage 1's clear brings level 2 and three runes, one of them free, once" (in stage 1; seen = {}; win())
assert(waitFor(function() return progress().level == 2 end, 3) and count("levelUp") == 1)
assert(pg:FindFirstChild("SpellsmithReveal") == nil and not pg.SpellsmithSpellbook.Enabled, "a window opened by itself")
task.wait(2); s = progress() -- I stand on the middle rune's spot: nothing is taken
assert(s.tutorial == "rune" and s.tower.rune == "owed" and not s.unlocked.Burst)
moveTo(arenaAt(1) + Vector3.new(0, 0, 12)); moveTo(arenaAt(1)) -- off, and into the middle rune: Burst
assert(waitFor(function() return progress().unlocked.Burst end, 3))
s = progress(); assert(s.tutorial == "forge" and s.tower.rune == "taken" and not s.unlocked.Frost and s.coins < 150)
moveTo(arenaAt(1) + Vector3.new(-10, 0, 0)); task.wait(1.5); assert(not progress().unlocked.Frost)

-- "first minute: a player who strays keeps the rune, and the portal refuses nobody"
restored({ tower = { best = 1, rune = "owed" }, tutorial = "rune" }); seen = {}
char:PivotTo(CFrame.new(workspace.Map.Lobby.MissionPortal.PortalTrigger.Position))
assert(waitFor(function() return count("chooseMission") > 0 end, 4) and count("notice") == 0)
-- Remotes.Mission "enter", 1, then "leave", each awaited on my Mission attribute:
s = progress(); assert(s.tutorial == "done" and s.tower.rune == "owed")
moveTo(arenaAt(1)) -- no slimes while the rune is owed: straight into the middle rune
assert(waitFor(function() return progress().unlocked.Burst end, 4) and #owned() == 0, "the owed rune was not offered again")

-- "first minute: a save from before the tower that owns a wand counts as done"
s = restored({ tutorial = "train" }); assert(s.tutorial == "done" and s.tower.best == 0 and s.carried[1] == "Wand01")
s = restored({ owned = { Staff01 = { spells = { false, false, false, false } } }, carried = { "Staff01" }, tutorial = "portal" })
assert(s.carried[1] == "Staff01" and #s.carried == 1 and s.tutorial == "done")
```

- [ ] **Step 2: Fail.** Run `"first minute:"` → `4 FAILED`, the first on `s.coins == 0`.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Pass.** Run `"first minute:"`, `"progression"`, `"tutorial:"`, `"forge:"`, `"hud:"`, `"tower:"` → `ALL PASS` each.
- [ ] **Step 5: Wiki.** `onboarding`, `progression`, `missions`, `effects-and-audio`, `daily-rewards`, `equipment`, `endless-tower`: the new truth, a dated Decisions entry each, and `Superseded on 2026-12-15 by …` on every entry the spec's table "Decisions this reverses" names for that page.
- [ ] **Step 6: Commit** `src studio wiki`: "Start new players with a wand at Stage 1: a free rune for clearing it, no forced shopping or training, no level-up burst".

### Task 12: The funnel

Before writing, load the Roblox Studio MCP's skill `rbx-instrument-analytics` and search its docs (`rbx-docs-search`) for the current onboarding funnel call, its limits and what it does in Studio. Do not write it from memory.

**Files:**
- Modify: `Config.luau`, `ProgressionService.luau`, `SpellService/init.luau` (`cast`), `TowerService.luau`
- Test: `studio/check_casts.luau`, "first minute:"

**Interfaces (produces):** `Config.Funnel = { "joined", "firstCast", "firstKill", "stage1", "runePicked", "spellForged", "stage2", "stage5", "stage10" }`. Saved `funnel`: the step names already logged, optional, kept as `hints` is. `Progression.funnel(player, step: string)`: the first time for that player it logs step number `table.find(Config.Funnel, step)` with its name to Roblox's onboarding funnel, saves it, and in Studio also sends `Fx "funnel", { step, index }`. Called: `joined` at the end of `Progression.add`; `firstCast` in `SpellService.cast` when a cast goes through; `firstKill` in `Progression.onDefeat`; `stage1`, `stage2`, `stage5`, `stage10` in `Progression.towerClear`; `runePicked` in `takeRune`; `spellForged` in `saveSpell` for a forged spell with a rune that is not free.

- [ ] **Step 1: Write the failing check.**

```lua
-- "first minute: the funnel logs each step once, in order"
-- after "devReset" and seen = {}: in stage 1 a castAt("Fire", "Projectile", "None", …), win(), off and into the middle rune,
-- SaveSpell(2, Fire | Burst | None), stage 2, win(); steps: the step of each Fx "funnel" seen
assert(table.concat(steps, " ") == "firstCast firstKill stage1 runePicked spellForged stage2", table.concat(steps, " "))
-- stage 1 again, win():
assert(#seen.funnel == 6, "a step was logged twice")
```

- [ ] **Step 2: Fail.** Run `"first minute: the funnel"` → `FAIL`, an empty list.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Pass.** Run `"first minute:"` → `ALL PASS`.
- [ ] **Step 5: Wiki.** `onboarding`: the nine steps, where each is logged, where the funnel is read on the Creator Hub.
- [ ] **Step 6: Commit** `src studio wiki`: "Log the first minute's nine steps as a funnel, once per player".

### Task 13: Stages 11 to 30, the lap, the jump stone, the third board

**Files:**
- Modify: `Config.luau` (`Tower.open = math.huge`), `TowerService.luau`, `TowerController.luau`, `LeaderboardService.luau` (15–22), `CapeHall.luau` (`BOARDS`), `studio/build_map.luau`, `studio/check_tower.luau`, `studio/check_casts.luau`
- Test: `studio/check_tower.luau`; `studio/check_casts.luau`, "tower:"

**Interfaces:** consumes `TowerStages.jumps(best)`, `Config.Tower.stoneReach`, `EnemyService.wake(e, cinematic)` and `Map.Tower.JumpStone`; produces:
- A boss that spawns asleep is woken at once: `EnemyService.wake(e, false)`.
- The lap: a player in slot 31 whose stage 30 of this lap is cleared gets `lap + 1` and a covered move to 8 studs north of gate 1; otherwise they are put back.
- `Remotes.Tower` `"jump", stage`: obeyed when `stage` is in `TowerStages.jumps(best)` and the player is within `stoneReach` of the stone. It sets that stage's lap, removes their enemies and moves them, covered, 8 studs north of that arena's gate.
- `TowerController`: `JumpPrompt` opens a list of `TowerStages.jumps(state.tower.best)`, each row "Stage n" or "Stage n  ·  Boss"; a row sends `"jump", n`.
- `LeaderboardService`'s `BOARDS` gains `{ id = "Stage", title = "HIGHEST STAGE", store = "SpellsmithStage_v1", unit = "Stage" }`, scored by `data.tower.best`, shown as `Stage <v>`. `CapeHall.BOARDS` gains `{ "Stage", 60, 124, 32, 124 }` (beside the other two, as approved), built in the place by an Edit run of `CapeHall.buildBoards`.

- [ ] **Step 1: Write the failing checks.** In `check_tower.luau`: `assert(T.open == math.huge)` before the check changes it. In `check_casts.luau`:

```lua
-- "tower: boss stages: the boss with its minions, never past the cap, cleared when the boss falls"
for _, n in { 10, 20, 30 } do
	restored({ tower = { best = n - 1 }, level = 80 }); moveTo(byStone())
	Remotes.Tower:FireServer("jump", n); assert(waitFor(function() return stage() == n end, 12), "no jump to " .. n)
	assert(waitFor(function() return #owned() == 1 + Config.Tower.bossMinions end, 4))
	for _, e in owned() do assert(e.owner == ME and not e.dormant, e.type .. " sleeps") end
	assert(string.find(texts(gates["Gate" .. n]), "BOSS", 1, true))
	local t = os.clock()
	while n == 10 and os.clock() - t < 12 do -- past the Guardian's first summons
		assert(#owned() <= Config.Tower.maxEnemies, "over the cap"); task.wait(0.5)
	end
	win(); assert(waitFor(function() return player:GetAttribute("TowerCleared") and #owned() == 0 end, 3) and progress().tower.best == n)
end

-- "tower: the lap: past arena 30 comes stage 31 in arena 1, stronger, under the lobby's music"
assert(sounds.Music_lobby.Volume > 0 and sounds.Music_mission1.Volume == 0) -- sounds: SoundService; I stand in arena 30
moveTo(arenaAt(30) + Vector3.new(0, 0, -76))
assert(waitFor(function() return stage() == 31 and CastZones.towerArena(char:GetPivot().Position) == 1 end, 12))
assert(waitFor(function() return #owned() == 3 end, 4) and owned()[1].hp > 35 and string.find(texts(gates.Gate2), "32", 1, true))

-- "tower: the jump stone takes me to my next stage or a boss I beat, and nowhere else" (best = 12)
Remotes.Tower:FireServer("jump", 13); task.wait(2); assert(stage() == nil, "a jump away from the stone worked")
moveTo(byStone()); Remotes.Tower:FireServer("jump", 12); task.wait(2); assert(stage() == nil)
Remotes.Tower:FireServer("jump", 10); assert(waitFor(function() return stage() == 10 end, 12))

-- "tower: the Highest Stage board stands with the other two"
assert(string.find(texts(workspace.Map.Lobby.Leaderboards.Stage), "HIGHEST STAGE", 1, true))
```

- [ ] **Step 2: Fail.** Run `"tower: boss"` → `FAIL … no jump to 10`.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Pass.** Edit run of `check_tower.luau` → `ok: tower`. Run `"tower:"`, `"first minute:"`, `"owner:"` → `ALL PASS` each.
- [ ] **Step 5: Wiki.** `endless-tower` (the lap, the stone, thirty stages open), `player-stats` (the third board), `crystal-guardian`, `mycelium-overlord`, `crystalline-spore-behemoth` (each fights in the tower; the Behemoth wakes at once there), `lobby`.
- [ ] **Step 6: Commit** `src studio wiki`: "Open stages 11 to 30 with their bosses, the lap after stage 30, the jump stone and a Highest Stage board".

### Task 14: Acceptance

**Files:**
- Modify: `wiki/concepts/` `onboarding.md`, `progression.md`, `missions.md`, `effects-and-audio.md`, `open-questions.md`, `endless-tower.md`; `wiki/entities/lobby.md`

- [ ] **Step 1: Every check.** Edit runs of `check_tower.luau` and `check_spells.luau` → `ok: tower`, `ok: 1020 spells`. Run `"owner:"`, `"tower:"`, `"first minute:"`, `"progression"`, `"tutorial:"`, `"behavior"`, `"modifier"`, `"mission"` → `ALL PASS` each. `python3 tools/push_src.py <id> --check` → `0 difference(s)`.
- [ ] **Step 2 (owner): The stopwatch run.** Publish to a private test place; join from a phone with a brand new account; record the screen. From the recording, counted from the loading screen lifting: the first cast (the spec: about 5 s), the first kill (about 15 s), Stage 1 cleared with level 2 and a rune (30 to 40 s), the first self-made spell (about 90 s); at minute two a red gate ahead and the stage's bar on screen; no window that opened by itself in the first three minutes.
- [ ] **Step 3 (owner): Two wizards.** With a second account on a second device in the same server, both in arena 1: neither sees the other's enemies, spell effects or damage numbers; each sees the other faded and casting; neither blocks the other at a gate. Without a second account, record on `open-questions` that it was never tried.
- [ ] **Step 4: The reversed decisions.** `grep -c "Superseded on 2026-12-15" wiki/concepts/onboarding.md wiki/concepts/progression.md wiki/entities/lobby.md wiki/concepts/missions.md wiki/concepts/effects-and-audio.md` prints at least 4, 1, 3, 1 and 1: one for every decision in the spec's table. Add any that is missing.
- [ ] **Step 5: Wiki.** `endless-tower`: Step 2's measured times beside the spec's, the phone's model, what missed. `open-questions`: the rows these runs settle, and new rows for what missed.
- [ ] **Step 6: Commit** `wiki`: "Measure the new first minute on a phone and close the tower's open questions". Tell the owner which wiki pages changed. Push only when the owner asks.
