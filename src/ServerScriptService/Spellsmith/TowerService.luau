-- The endless tower on a lobby server (wiki/concepts/endless-tower.md, since 2026-12-15): each player's stage, from
-- where they stand in Map.Tower (studio/build_tower.luau; CastZones' tower marks). The server decides everything here:
-- which stage a player is in, its enemies, its clear and its reward. A client's gates (TowerController.luau) only
-- show what the player may do; a player found in a stage they have not unlocked gets nothing and is put back.
--
-- Rules, every TICK seconds for each player with a living character, not on a mission run or in the Battle Arena:
--   * stage = lap * arenas + the arena they stand in; lap is 0 again once they are out of the tower's arenas
--   * into an arena whose stage is unlocked (TowerStages.unlocked): their enemies go, TowerStage is set, and the stage's
--     enemies come out of the arena's caves for them (since 2026-12-15, the owner: "make so they would start going out
--     from those whole instead of magically appearing"), at its strength, one cave after another and one enemy of a
--     cave after another, each first to the point out of its mouth, then to its place on a ring round the middle; on a
--     boss stage the boss walks out of its lair, awake at once. Map.Tower.Caves holds the caves (studio/build_tower.luau)
--   * the last of them that is not a summons falls: leftover summons go, TowerCleared is set, and a first clear of a
--     stage above their best pays its reward (Progression.towerClear)
--   * a stage cleared on this run stays clear: walking back into it brings no enemies (the owner, 2026-12-15: "If I pass
--     stage it mean I killed enemies, so if I run back I don't want to get enemies again"). The run ends back in the
--     lobby (south of the stream's far bank), on dying, on the Lobby button and at the jump stone
--   * out of every arena, on the Lobby button, on dying and on leaving the game: their enemies go. A fallen player comes
--     back at the lobby's spawn (since 2026-12-15; until then inside the gate of the arena they fell in)
--   * into a locked stage: nothing spawns; they are put back inside the gate if they came from the arena before it,
--     else at the tower's entrance
--   * the strip behind the last gate: with this lap's last stage cleared, the next lap begins in arena 1 (stage 31...)
--   * the new first minute: while a player's best is 0, Stage 1's enemies stand waiting in arena 1 for them (walking in
--     adopts them); once Stage 1's rune is owed, arena 1 brings them no enemies and the three first runes stand in its
--     middle until they walk into one (after having been out of reach of all three)
-- Remotes.Tower, client to server: "leave" (the Lobby button, anywhere in the tower: to the lobby's spawn); "jump",
-- stage (at the jump stone: every fifth stage cleared, or the next one); "continue" (the Continue hologram past the
-- bridge or the button after a fall: the furthest open stage, from anywhere but a mission or the arena); in Studio
-- "devWin" (fells their stage's enemies as their own hits would, those still to come out of the caves included) and
-- "devFall" (their character dies).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Remotes = Shared:WaitForChild("Remotes")
local Fx = Remotes:WaitForChild("Fx")
local Config = require(Shared.Config)
local Stages = require(Shared.TowerStages)
local Zones = require(Shared.CastZones)
local Enemy = require(script.Parent.EnemyService)
local Progression = require(script.Parent.ProgressionService)
local Mission = require(script.Parent.MissionService)

local Tower = {}
local T = Config.Tower
local TICK = 0.2
local states = {} -- [player] = { lap, stage, phase, regulars, pending, release, cleared, preview, movingUntil, lapping, runeArmed }
local EMERGE = 0.35 -- the first enemy steps out of its cave this long after the player comes in
local STAGGER = 0.35 -- the next cave's first, after that
local QUEUE = 1.4 -- two enemies of one cave, one after the other
local HOME_AFTER = 2.6 -- seconds after it comes out before an enemy's home is its place on the ring
Tower.states = states

local function stateOf(player)
	local s = states[player]
	if not s then
		s = { lap = 0, cleared = {}, pending = 0, release = 0 }
		states[player] = s
	end
	return s
end

local function rootOf(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return root, hum
	end
	return nil
end

-- Gate i's foot on the tower's line, and a place `back` studs inside it (north: into arena i), facing north.
local function gateAt(i)
	local t = Zones.tower()
	return t.gate1 + Vector3.new(0, 0, -t.pitch * (i - 1))
end
local function insideGate(i, back)
	local g = gateAt(i) + Vector3.new(0, 3.5, -back)
	return CFrame.lookAt(g, g + Vector3.new(0, 0, -10))
end

-- Moves a player, behind the travel screen when it is far (Config.Tower.coverBeyond): the place there streams in first.
-- Only the newest move lands: a covered one waits for the screen and for the place to stream in, and a later move
-- (Leave, then a jump at once) must not be undone by it.
local function moveTo(player, s, cf)
	local root = rootOf(player)
	if not root then
		return
	end
	if s.moving and (s.moving.Position - cf.Position).Magnitude < 1 then
		return -- already on the way there
	end
	s.moveToken = (s.moveToken or 0) + 1
	local token = s.moveToken
	s.moving = cf -- the tick leaves a player in transit alone
	s.movingUntil = os.clock() + 3
	local function land()
		if s.moveToken ~= token then
			return
		end
		pcall(player.RequestStreamAroundAsync, player, cf.Position, 6)
		local char = player.Character
		if s.moveToken == token then
			if char then
				char:PivotTo(cf)
			end
			s.moving = nil
			s.movingUntil = os.clock() + 1
		end
	end
	if (root.Position - cf.Position).Magnitude > T.coverBeyond then
		Fx:FireClient(player, "travel", { to = "lobby", teleport = false, quick = true })
		task.delay(0.8, land)
	else
		task.spawn(land)
	end
end

-- The player's stage ends: their enemies go (those still to come out of the caves never do) and the attributes clear.
local function leaveStage(player, s)
	Enemy.removeOwned(player.UserId)
	s.stage, s.phase, s.regulars, s.preview = nil, nil, nil, nil
	s.pending, s.release = 0, s.release + 1
	player:SetAttribute("TowerStage", nil)
	player:SetAttribute("TowerLeft", nil)
	player:SetAttribute("TowerCleared", nil)
end

-- Stage n's enemies for this player, at its strength, standing ready: the regulars on a ring round the arena's middle
-- facing the way in, the boss in the middle. Returns them. Only Stage 1's preview for a new player stands so; a stage
-- walked into sends its enemies out of its caves (release).
local function spawnEnemies(player, n)
	local centre = Zones.arenaCentre(Stages.arena(n))
	local strength = Stages.strength(n)
	local list = Stages.enemies(n)
	local spawned = {}
	for i, kind in ipairs(list) do
		local a = math.pi / 2 + (i - 0.5) / #list * math.pi * 2 -- the first one stands nearest the way in
		local pos = centre + Vector3.new(math.cos(a) * T.ring, 2, math.sin(a) * T.ring)
		local e = Enemy.spawn(kind, pos, { ownerId = player.UserId, strength = strength, aggro = T.aggro, yaw = math.pi })
		if e then
			table.insert(spawned, e)
		end
	end
	local boss = Stages.boss(n)
	if boss then
		local e = Enemy.spawn(boss, centre + Vector3.new(0, 2, 0), { ownerId = player.UserId, strength = strength, aggro = T.bossAggro, yaw = math.pi })
		if e then
			table.insert(spawned, e)
			if e.dormant then
				Enemy.wake(e, false) -- the Behemoth sleeps until a mission's gate seals; in the tower it fights at once
			end
		end
	end
	return spawned
end

local function clearStage(player, s)
	if s.phase == "cleared" then
		return
	end
	s.phase = "cleared"
	s.cleared[s.stage] = true -- for the rest of this run
	Enemy.removeOwned(player.UserId) -- leftover summons go with their boss
	s.regulars = {}
	player:SetAttribute("TowerLeft", 0)
	player:SetAttribute("TowerCleared", true)
	local n = s.stage
	local centre = Zones.arenaCentre(Stages.arena(n))
	Progression.towerClear(player, n, Stages.clearReward(n), centre + Vector3.new(0, 4, 0))
	Fx:FireClient(player, "towerClear", { stage = n })
	local data = Progression.get(player)
	if n == 1 and data and data.tower.rune == "owed" then -- Stage 1's first clear: the three runes appear in the middle
		s.phase = "runes"
		s.runeArmed = false -- one standing where a rune appears must step off it first
	end
end

local function startFight(player, s, enemies)
	s.regulars = enemies
	s.pending = 0
	s.phase = "fighting"
	player:SetAttribute("TowerLeft", #enemies)
	if #enemies == 0 then
		clearStage(player, s)
	end
end

-- The caves of each arena (Map.Tower.Caves, studio/build_tower.luau): [arena] = { { cf (inside, facing out), lair,
-- mouth (a point 10 studs out in the arena) } }, west to east and south to north. Read once.
local caveList = nil
local function cavesOf(arena)
	if not caveList then
		caveList = {}
		local map = workspace:FindFirstChild("Map")
		local tower = map and map:FindFirstChild("Tower")
		local folder = tower and tower:FindFirstChild("Caves")
		for _, m in ipairs(folder and folder:GetChildren() or {}) do
			local i = m:GetAttribute("Arena")
			if type(i) == "number" and m:IsA("BasePart") then
				caveList[i] = caveList[i] or {}
				table.insert(caveList[i], { cf = m.CFrame, lair = m:GetAttribute("Lair") == true, mouth = m:GetAttribute("Mouth") })
			end
		end
		for _, list in caveList do
			table.sort(list, function(a, b)
				if a.cf.Position.X ~= b.cf.Position.X then
					return a.cf.Position.X < b.cf.Position.X
				end
				return a.cf.Position.Z > b.cf.Position.Z
			end)
		end
	end
	return caveList[arena] or {}
end

-- Stage n's enemies come out of its arena's caves for this player: the regulars shared out over the caves in turn, each
-- cave's one after another; the boss out of the lair. Until the last has come out they count as pending (TowerLeft is
-- what has come out and what is still to come). An arena without caves (a map built before 2026-12-15) gets them on
-- the ring at once.
local function release(player, s, n)
	local arena = Stages.arena(n)
	local centre = Zones.arenaCentre(arena)
	local strength = Stages.strength(n)
	local list = Stages.enemies(n)
	local boss = Stages.boss(n)
	local caves, lairs = {}, {}
	for _, cave in ipairs(cavesOf(arena)) do
		table.insert(if cave.lair then lairs else caves, cave)
	end
	s.release += 1
	local token = s.release
	s.regulars = {}
	s.pending = #list + (if boss then 1 else 0)
	s.phase = "fighting"
	player:SetAttribute("TowerLeft", s.pending)
	local plan, queued = {}, {}
	for i, kind in ipairs(list) do
		local a = math.pi / 2 + (i - 0.5) / #list * math.pi * 2 -- the first one's place is nearest the way in
		local ring = centre + Vector3.new(math.cos(a) * T.ring, 0, math.sin(a) * T.ring)
		local c = if #caves > 0 then (i - 1) % #caves + 1 else nil
		local k = if c then (queued[c] or 0) + 1 else 1
		if c then
			queued[c] = k
		end
		table.insert(plan, { kind = kind, cave = c and caves[c], ring = ring, aggro = T.aggro,
			delay = if c then EMERGE + (c - 1) * STAGGER + (k - 1) * QUEUE else 0 })
	end
	if boss then
		table.insert(plan, { kind = boss, cave = lairs[1], ring = centre, aggro = T.bossAggro, delay = if lairs[1] then EMERGE + 0.5 else 0 })
	end
	local function counted()
		local left = #s.regulars + s.pending
		player:SetAttribute("TowerLeft", left)
		if left == 0 and s.phase == "fighting" then
			clearStage(player, s)
		end
	end
	for _, p in ipairs(plan) do
		task.delay(p.delay, function()
			if s.release ~= token or s.stage ~= n then
				return -- they left the stage (or it began again) before this one came out
			end
			local at, yaw = p.ring + Vector3.new(0, 2, 0), math.pi
			if p.cave then
				local look = p.cave.cf.LookVector
				at = p.cave.cf.Position + Vector3.new(0, 2, 0)
				yaw = math.atan2(-look.X, -look.Z)
			end
			local e = Enemy.spawn(p.kind, at, { ownerId = player.UserId, strength = strength, aggro = p.aggro, yaw = yaw })
			s.pending -= 1
			if e then
				if e.dormant then
					Enemy.wake(e, false) -- the Behemoth sleeps until a mission's gate seals; in the tower it fights at once
				end
				table.insert(s.regulars, e)
				local mouth = p.cave and p.cave.mouth
				if typeof(mouth) == "Vector3" then -- out of its cave first, then to its place
					e.home = Vector3.new(mouth.X, e.home.Y, mouth.Z)
					task.delay(HOME_AFTER, function()
						if not e.dead then
							e.home = Vector3.new(p.ring.X, e.home.Y, p.ring.Z)
						end
					end)
				end
			end
			counted()
		end)
	end
end

local function enterStage(player, s, n, data)
	local preview = s.preview
	s.preview = nil
	if not (n == 1 and preview) then
		Enemy.removeOwned(player.UserId)
	end
	s.stage = n
	s.regulars, s.pending = nil, 0
	s.release += 1 -- the stage before's enemies still to come out never do
	player:SetAttribute("TowerStage", n)
	player:SetAttribute("TowerCleared", nil)
	if n == 1 and data.tower.rune == "owed" then -- the three runes wait in the middle: no enemies, the stage stands clear
		s.phase = "runes"
		s.runeArmed = false
		player:SetAttribute("TowerLeft", 0)
		player:SetAttribute("TowerCleared", true)
		return
	end
	if s.cleared[n] then -- cleared on this run: it stays clear
		s.phase = "cleared"
		player:SetAttribute("TowerLeft", 0)
		player:SetAttribute("TowerCleared", true)
		return
	end
	if n == 1 and preview then -- the slimes that stood waiting for a new player are this stage's
		local alive = {}
		for _, e in ipairs(preview) do
			if not e.dead then
				table.insert(alive, e)
			end
		end
		startFight(player, s, alive)
		return
	end
	release(player, s, n)
end

-- A new player's first sight: Stage 1's enemies standing in arena 1, waiting for them.
local function preview(player, s, data)
	if data.tower.best > 0 or data.tower.rune == "owed" or s.preview or T.open < 1 then
		return
	end
	s.preview = spawnEnemies(player, 1)
end

-- Into a locked stage: back inside the gate if they came from the arena before it, else to the tower's entrance.
local function putBack(player, s, slot)
	if s.stage and Stages.arena(s.stage) == slot - 1 then
		moveTo(player, s, CFrame.lookAt(gateAt(slot) + Vector3.new(0, 3.5, 8), gateAt(slot) + Vector3.new(0, 3.5, 20)))
	else
		leaveStage(player, s)
		moveTo(player, s, Zones.tower().entrance)
	end
end

-- The strip behind the last gate: with this lap's last stage cleared, the next lap's first stage, in arena 1.
local function lapTurn(player, s, best)
	if s.lapping then
		return
	end
	local last = (s.lap + 1) * T.arenas
	if best >= last and Stages.unlocked(best, last + 1) then
		s.lapping = true
		leaveStage(player, s)
		s.lap += 1
		moveTo(player, s, insideGate(1, 8))
		task.delay(2, function()
			s.lapping = false
		end)
	else
		moveTo(player, s, CFrame.lookAt(gateAt(T.arenas + 1) + Vector3.new(0, 3.5, 8), gateAt(T.arenas) + Vector3.new(0, 3.5, 0)))
	end
end

-- The runes of Stage 1 (while one is owed): where each stands, in Config.Tower.firstRunes' order.
function Tower.runeSpots()
	local centre = Zones.arenaCentre(1)
	local spots = {}
	for i = 1, #T.firstRunes do
		spots[i] = centre + Vector3.new((i - (#T.firstRunes + 1) / 2) * T.runeSpacing, 0, 0)
	end
	return spots
end

local function runes(player, s, root)
	local spots = Tower.runeSpots()
	local near = nil
	for i, spot in ipairs(spots) do
		if Vector3.new(root.Position.X - spot.X, 0, root.Position.Z - spot.Z).Magnitude <= T.runeReach then
			near = i
		end
	end
	if not near then
		s.runeArmed = true -- out of reach of all three: the next one walked into is taken
	elseif s.runeArmed then
		s.runeArmed = false
		if Progression.takeRune(player, T.firstRunes[near]) then
			s.phase = "cleared"
		end
	end
end

local function tick()
	local now = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		local s = states[player]
		local data = Progression.get(player)
		local root = s and data and rootOf(player)
		if not root then
			continue
		end
		if s.moving then
			continue -- on the way somewhere (moveTo): where they stand now does not count
		end
		if player:GetAttribute("Mission") or player:GetAttribute("Arena") then -- away on a run (Studio) or in the arena
			if s.stage then
				leaveStage(player, s)
			end
			continue
		end
		local slot = Zones.towerArena(root.Position)
		local best = data.tower.best
		if slot == nil then
			if s.stage then
				leaveStage(player, s)
			end
			if now > (s.movingUntil or 0) then
				s.lap = 0
				if next(s.cleared) and not Zones.inTower(root.Position) then
					s.cleared = {} -- back in the lobby: the run is over
				end
			end
			preview(player, s, data)
		elseif slot > T.arenas then
			lapTurn(player, s, best)
		else
			local n = s.lap * T.arenas + slot
			if n ~= s.stage then
				if Stages.unlocked(best, n) then
					enterStage(player, s, n, data)
				else
					putBack(player, s, slot)
				end
			elseif s.phase == "runes" then
				runes(player, s, root)
			end
		end
	end
end

-- An owned enemy fell (EnemyService.onOwnedDeath): a stage's regular counts down; the last one clears the stage.
local function onOwnedDeath(e)
	local player = Players:GetPlayerByUserId(e.ownerId)
	local s = player and states[player]
	if not s then
		return
	end
	for _, list in { s.regulars, s.preview } do
		local i = list and table.find(list, e)
		if i then
			table.remove(list, i)
			if list == s.regulars and s.phase == "fighting" then
				local left = #list + s.pending -- those still to come out of the caves count
				player:SetAttribute("TowerLeft", left)
				if left == 0 then
					clearStage(player, s)
				end
			end
		end
	end
end

local function onPlayer(player)
	local s = stateOf(player)
	player.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid", 10)
		if hum then
			hum.Died:Connect(function()
				-- fell: the run is over, and they come back at the lobby's spawn (since 2026-12-15, the owner: "If I die I
				-- should respawn into lobby")
				if s.stage then
					leaveStage(player, s)
				end
				s.cleared, s.lap = {}, 0
			end)
		end
	end)
end

-- The run ends without a fall (the admin menu's reset, since 2026-12-16, before the character is made again): their
-- enemies go, Stage 1's waiting slimes included, so a player whose best is now 0 gets them anew.
function Tower.endRun(player)
	local s = states[player]
	if s then
		leaveStage(player, s)
		s.cleared, s.lap, s.moving, s.lapping = {}, 0, nil, false
		s.moveToken = (s.moveToken or 0) + 1 -- a move on its way does not land on the new character
	end
end

function Tower.start()
	if Mission.isMissionServer() then
		return -- the tower is the lobby's: a mission's server runs none of it
	end
	Enemy.ownedCap = T.maxEnemies
	Enemy.onOwnedDeath = onOwnedDeath
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		Enemy.removeOwned(player.UserId)
		states[player] = nil
	end)
	Remotes:WaitForChild("Tower").OnServerEvent:Connect(function(player, action, a)
		local s = states[player]
		if not s then
			return
		end
		if action == "leave" then -- the Lobby button: back to the lobby's spawn, the run over
			local root = rootOf(player)
			if not (s.stage or (root and Zones.inTower(root.Position))) then
				return -- not in the tower: nothing to leave (the bar shows only there)
			end
			leaveStage(player, s)
			s.lap, s.cleared = 0, {}
			moveTo(player, s, Zones.tower().lobby)
		elseif action == "jump" then
			local data = Progression.get(player)
			local root = rootOf(player)
			local stone = workspace.Map:FindFirstChild("Tower") and workspace.Map.Tower:FindFirstChild("JumpStone")
			local slab = stone and stone:FindFirstChild("Stone")
			if not (data and root and slab and type(a) == "number" and table.find(Stages.jumps(data.tower.best), a)) then
				return
			end
			if (root.Position - slab.Position).Magnitude > T.stoneReach then
				return
			end
			leaveStage(player, s)
			s.lap, s.cleared = Stages.lap(a), {} -- a new run
			moveTo(player, s, insideGate(Stages.arena(a), 8))
		elseif action == "continue" then -- the Continue hologram past the bridge, or the button after a fall: the
			-- furthest open stage, a new run, from anywhere but a mission or the arena (since 2026-12-15)
			local data = Progression.get(player)
			local n = data and Stages.continueTo(data.tower.best)
			if not (n and rootOf(player)) or player:GetAttribute("Mission") or player:GetAttribute("Arena") then
				return
			end
			leaveStage(player, s)
			s.lap, s.cleared = Stages.lap(n), {}
			moveTo(player, s, insideGate(Stages.arena(n), 8))
		elseif not RunService:IsStudio() then
			return -- the dev actions are ignored on live servers
		elseif action == "devWin" then
			s.release += 1 -- those still to come out of the caves never do
			s.pending = 0
			local list = Enemy.owned[player.UserId]
			for _, e in ipairs(list and table.clone(list) or {}) do
				Enemy.damage(e, e.hp + 1, nil, player)
			end
			if s.phase == "fighting" and s.regulars and #s.regulars == 0 then
				clearStage(player, s)
			end
		elseif action == "devFall" then
			local _, hum = rootOf(player)
			if hum then
				hum.Health = 0
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			local ok, err = pcall(tick)
			if not ok then
				warn("[Spellsmith] tower tick failed:", err)
			end
		end
	end)
end

return Tower
