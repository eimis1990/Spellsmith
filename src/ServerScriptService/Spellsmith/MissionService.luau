-- Mission runs (wiki/concepts/missions.md): the trip from the lobby portal into a mission and back, the enemies
-- that spawn once for a run and stay defeated, the goal, and completion.
--
-- A run belongs to the server, and on a live server every run is one player's alone (since 2026-12-12): the lobby
-- teleports the player to a reserved server of the mission's own place (Config.Missions[n].place) or, while it has
-- none, of this same place, and that mission server teleports them back to the lobby server they came from. Only in
-- Studio, where teleports cannot run, is the player moved inside this place behind the client's loading screen, and
-- players of one Studio server share the run.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Fx = Shared:WaitForChild("Remotes"):WaitForChild("Fx")
local Config = require(Shared.Config)
local Enemy = require(script.Parent.EnemyService)
local Progression = require(script.Parent.ProgressionService)
local Puzzle = require(script.Parent.PrismPuzzle)

local Mission = {}

-- A reserved server (no private-server owner) is one a lobby made for one player's run: TeleportAsync with
-- ShouldReserveServer is the only thing in the game that makes one.
local RESERVED = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
local activeMission = Config.missionHere() or Config.Missions[1]
-- this server is a mission's: its own place, or a reserved server of this one. Every player in it is on a run.
local HERE = Config.missionHere() ~= nil or RESERVED
local cameFrom = {} -- [player] = the JobId of the lobby server that sent them, to go back to
local COVER = 0.8 -- seconds the client's loading screen takes to cover the view before the character moves
local VICTORY = 2.5 -- seconds between the goal falling and the completion view
local VAULT_WAIT = 120 -- with a Reward Vault: seconds after the boss falls before the completion view comes by itself
local AWAKEN_AT = 2.1 -- seconds into the seal cinematic that its camera reaches the boss, which then awakens

local run = nil -- { mission, total, defeated, keys, keysTotal, guards = { [keyIndex] = aliveCount }, gateState, complete, stats = ...,
-- respawn = { [player] = CFrame of their last checkpoint }, finished = { [player] = true once their completion view was
-- sent }, looted = { [player] = true once they opened the vault's chest }, lit = { [checkpoint] = true }, greeted }
local inRun = {} -- [player] = true while they are on the run
local busy = {} -- [player] = true while a trip is under way
local wiredBoxes = {} -- [ProximityPrompt] = true so prompts are connected once
local wiredGates = {} -- [ProximityPrompt] = true so each mission's BossGate prompt is connected once
local barrierBaseY = {} -- [BasePart] = original Y for smooth open/slam animations
local barrierTweens = {} -- active Tweens on barrier parts so rapid state resets never race

-- Whether a trip goes to another server: always on a live server, never in Studio.
local function isSplit()
	return not RunService:IsStudio()
end

local function missionFolder(mission)
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild((mission and mission.folder) or "Mission1B")
end

local function activeMissionFolder()
	return missionFolder(activeMission)
end

local function recordBarrierBases(barrier)
	for _, d in ipairs(barrier:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Wall" and d.Name ~= "PromptAnchor" and not barrierBaseY[d] then
			barrierBaseY[d] = d.Position.Y
		end
	end
end

-- Controls the Boss Arena gate's physical barrier & visual bars: "locked" (need keys, or press E with 2 keys),
-- "opening" (unlock cutscene dissolving the golden barrier), "open" (walk through), or "sealed" (slams shut behind player).
local function setBossGate(state, animate)
	if run then
		run.gateState = state
	end
	workspace:SetAttribute("BossGateState", state)
	local folder = activeMissionFolder()
	local gate = folder and folder:FindFirstChild("BossGate")
	local barrier = gate and gate:FindFirstChild("Barrier")
	if not barrier then
		return
	end
	recordBarrierBases(barrier)
	for _, tw in ipairs(barrierTweens) do
		tw:Cancel()
	end
	table.clear(barrierTweens)
	local solid = state ~= "open"
	local barColor = state == "sealed" and Color3.fromRGB(214, 52, 128) or Color3.fromRGB(236, 178, 62)
	local fieldColor = state == "sealed" and Color3.fromRGB(168, 36, 134) or Color3.fromRGB(242, 178, 60)

	for _, d in ipairs(barrier:GetDescendants()) do
		if d:IsA("BasePart") then
			if d.Name == "Wall" then
				d.CanCollide = solid
				d.CanQuery = solid
			elseif d.Name ~= "PromptAnchor" then
				local baseY = barrierBaseY[d] or d.Position.Y
				local targetTrans = if not solid then 1 elseif d.Name == "Field" then 0.78 else 0
				d.Color = d.Name == "Field" and fieldColor or barColor
				-- since 2026-12-11 the locked bars are solid gold, not glaring neon; the field behind them glows softly; a
				-- sealed gate's bars glow crimson
				d.Material = if d.Name == "Field" or state == "sealed" then Enum.Material.Neon else Enum.Material.SmoothPlastic
				if animate == "open" then
					local tw = TweenService:Create(d, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Transparency = 1,
						Position = Vector3.new(d.Position.X, baseY + 11, d.Position.Z),
					})
					table.insert(barrierTweens, tw)
					tw:Play()
				elseif animate == "seal" then
					-- Slam crimson-violet barrier sharply downward from above the arch!
					d.Position = Vector3.new(d.Position.X, baseY + 13, d.Position.Z)
					d.Transparency = 0.25
					local tw = TweenService:Create(d, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
						Transparency = targetTrans,
						Position = Vector3.new(d.Position.X, baseY, d.Position.Z),
					})
					table.insert(barrierTweens, tw)
					tw:Play()
				else
					d.Position = Vector3.new(d.Position.X, baseY, d.Position.Z)
					d.Transparency = targetTrans
				end
			end
		elseif d:IsA("PointLight") then
			d.Enabled = solid
			d.Color = barColor
		elseif d:IsA("ProximityPrompt") then
			d.Enabled = state == "locked"
			if state == "locked" then
				local have = run and run.keys or 0
				local need = run and run.keysTotal or (activeMission.keys or 2)
				d.ObjectText = string.format("Boss Gate (%d / %d Keys)", have, need)
				d.ActionText = have >= need and "Unlock Boss Gate" or "Locked — Find Golden Keys"
			end
		end
	end
end

-- What guards a key's chest, for its prompt and notice: "Frost Slimes", "guards" when they are of mixed kinds.
local function guardWord(keyIdx, count)
	local kinds = run and run.guardKinds and run.guardKinds[keyIdx]
	if kinds and #kinds == 1 then
		local def = Enemy.types[kinds[1]]
		local name = def and def.name or kinds[1]
		return count == 1 and name or name .. "s"
	end
	return count == 1 and "guard" or "guards"
end

local function refreshBoxVisual(box)
	local isOpen = box:GetAttribute("Opened") == true
	local keyIdx = box:GetAttribute("KeyIndex")
	local guardsLeft = (run and keyIdx and run.guards[keyIdx]) or 0
	local guarded = not isOpen and guardsLeft > 0
	box:SetAttribute("Guarded", guarded)

	local prompt = box:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		prompt.Enabled = not isOpen
		if guarded then
			prompt.ObjectText = string.format("Guarded Chest (%d %s left)", guardsLeft, guardWord(keyIdx, guardsLeft))
			prompt.ActionText = "Defeat Guardians First"
		else
			prompt.ObjectText = "Golden Key Chest"
			prompt.ActionText = "Open Chest"
		end
	end
	local wardColor = keyIdx == 2 and Color3.fromRGB(196, 98, 255) or Color3.fromRGB(96, 210, 255)
	for _, d in ipairs(box:GetDescendants()) do
		if d:IsA("PointLight") then
			d.Enabled = not isOpen
			d.Color = guarded and wardColor or Color3.fromRGB(255, 214, 80)
		elseif d:IsA("ParticleEmitter") then
			d.Enabled = not isOpen
		elseif d.Name == "Ward" and d:IsA("BasePart") then
			d.Transparency = guarded and 0.15 or 1
		elseif d.Name == "WardRing" and d:IsA("BasePart") then
			d.Transparency = guarded and 0.28 or 1
		elseif d.Name == "KeyBeacon" and d:IsA("BasePart") then
			d.Transparency = if isOpen then 1 elseif guarded then 0.65 else 0.12
		elseif d.Name == "KeyGlow" and d:IsA("BasePart") then
			d.Transparency = if isOpen then 1 elseif guarded then 0.85 else 0.5
		end
	end
end

local function setBoxOpen(box, isOpen)
	box:SetAttribute("Opened", isOpen)
	refreshBoxVisual(box)
end

local wiredVault = {} -- [ProximityPrompt] = true so the vault's chest is connected once

-- A mission's beam puzzle, played by PrismPuzzle.luau: Mission 3's Prism Seal (PrismPuzzle), Mission 4's Lava Sluices
-- (SluicePuzzle, since 2026-12-17).
local function puzzleOf(folder)
	return folder and (folder:FindFirstChild("PrismPuzzle") or folder:FindFirstChild("SluicePuzzle"))
end

local function wireMissionInteractables()
	local folder = activeMissionFolder()
	if not folder then
		return
	end
	Puzzle.wire(puzzleOf(folder), function(player)
		return run ~= nil and inRun[player] == true
	end, function(pos)
		Fx:FireAllClients("prismSolved", { pos = pos, mission = activeMission.id })
	end, function(player, text)
		Fx:FireClient(player, "notice", { text = text, sound = "equip" })
	end)
	local vault = folder:FindFirstChild("Vault")
	local chest = vault and vault:FindFirstChild("Chest")
	local chestPrompt = chest and chest:FindFirstChildWhichIsA("ProximityPrompt", true)
	if chestPrompt and not wiredVault[chestPrompt] then
		wiredVault[chestPrompt] = true
		chestPrompt.Triggered:Connect(function(player)
			if not run or not inRun[player] or not run.complete or run.looted[player] then
				return
			end
			run.looted[player] = true
			local coins, essence = activeMission.vaultCoins or 0, activeMission.vaultEssence or 0
			local at = chest:GetPivot().Position
			Progression.treasure(player, coins, at + Vector3.new(0, 3, 0), essence)
			Fx:FireClient(player, "vaultLooted", { coins = coins, essence = essence, pos = at, mission = activeMission.id })
		end)
	end
	local boxes = folder:FindFirstChild("KeyBoxes")
	if boxes then
		for _, box in ipairs(boxes:GetChildren()) do
			local prompt = box:FindFirstChildWhichIsA("ProximityPrompt", true)
			if prompt and not wiredBoxes[prompt] then
				wiredBoxes[prompt] = true
				prompt.Triggered:Connect(function(player)
					if not run or not inRun[player] or box:GetAttribute("Opened") then
						return
					end
					local keyIdx = box:GetAttribute("KeyIndex")
					local guardsLeft = (keyIdx and run.guards[keyIdx]) or 0
					if guardsLeft > 0 then
						Fx:FireClient(player, "notice", {
							text = string.format("Defeat the %s guarding this chest first! (%d left)", guardWord(keyIdx, 2), guardsLeft),
						})
						return
					end
					setBoxOpen(box, true)
					if Progression.onEvent then
						Progression.onEvent(player, "chest", 1) -- the daily quests
					end
					run.keys += 1
					workspace:SetAttribute("MissionKeys", run.keys)
					local pos = box:GetPivot().Position
					Fx:FireAllClients("keyCollected", {
						index = run.keys,
						total = run.keysTotal,
						pos = pos,
						player = player,
					})
					-- Update the Boss Gate prompt (at 2/2 keys it invites the player to walk up and press E to unlock!)
					setBossGate(run.gateState)
				end)
			end
		end
	end
	local gate = folder:FindFirstChild("BossGate")
	local gatePrompt = gate and gate:FindFirstChildWhichIsA("ProximityPrompt", true)
	if gatePrompt and not wiredGates[gatePrompt] then
		wiredGates[gatePrompt] = true
		gatePrompt.Triggered:Connect(function(player)
			if not run or not inRun[player] or run.gateState ~= "locked" then
				return
			end
			if run.keys < run.keysTotal then
				Fx:FireClient(player, "notice", {
					text = string.format("Collect %d Golden Keys from the chests first! (%d / %d)", run.keysTotal, run.keys, run.keysTotal),
				})
				return
			end
			-- Player has all keys and pressed E at the Boss Gate -> play the Gate Opening cutscene & dissolve barrier!
			run.gateState = "opening"
			workspace:SetAttribute("BossGateState", "opening")
			gatePrompt.Enabled = false
			Fx:FireAllClients("bossGate", { state = "opening", mission = activeMission.id })
			local thisRun = run
			task.delay(0.85, function()
				if run == thisRun and run.gateState == "opening" then
					setBossGate("open", "open")
				end
			end)
		end)
	end
end

-- The Reward Vault behind Mission 3's arena (Map.<folder>.Vault): its barrier, the treasure chest and the exit portal.
-- Closed until the boss falls; then the barrier fades, the chest pays activeMission.vaultCoins once to each player, and
-- stepping into the portal brings up the completion view.
local function setVault(open)
	local folder = activeMissionFolder()
	local vault = folder and folder:FindFirstChild("Vault")
	if not vault then
		return
	end
	vault:SetAttribute("Open", open)
	local barrier = vault:FindFirstChild("Barrier")
	for _, d in ipairs(barrier and barrier:GetDescendants() or {}) do
		if d:IsA("BasePart") then
			if d.Name == "Wall" then
				d.CanCollide, d.CanQuery = not open, not open
			else
				if d:GetAttribute("BaseAlpha") == nil then
					d:SetAttribute("BaseAlpha", d.Transparency)
				end
				if open then
					TweenService:Create(d, TweenInfo.new(1.2, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
				else
					d.Transparency = d:GetAttribute("BaseAlpha")
				end
			end
		elseif d:IsA("PointLight") or d:IsA("ParticleEmitter") then
			d.Enabled = not open
		end
	end
	local chest = vault:FindFirstChild("Chest")
	local prompt = chest and chest:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		prompt.Enabled = open
	end
	local portal = vault:FindFirstChild("ExitPortal")
	for _, d in ipairs(portal and portal:GetDescendants() or {}) do
		if d:IsA("ParticleEmitter") or d:IsA("PointLight") then
			d.Enabled = open
		end
	end
end

-- Checkpoint pads (Map.<folder>.Checkpoints): dim until a player on the run reaches one.
local function showCheckpoints()
	local folder = activeMissionFolder()
	local pads = folder and folder:FindFirstChild("Checkpoints")
	for _, pad in ipairs(pads and pads:GetChildren() or {}) do
		local on = run ~= nil and run.lit[pad] == true
		for _, d in ipairs(pad:GetDescendants()) do
			if d.Name == "Glow" and d:IsA("BasePart") then
				d.Transparency = on and 0.05 or 0.6
			elseif d:IsA("PointLight") or d:IsA("ParticleEmitter") then
				d.Enabled = on
			end
		end
	end
end

local function resetInteractables()
	wireMissionInteractables()
	local folder = activeMissionFolder()
	local boxes = folder and folder:FindFirstChild("KeyBoxes")
	if boxes then
		for _, box in ipairs(boxes:GetChildren()) do
			setBoxOpen(box, false)
		end
	end
	setBossGate("locked")
	Puzzle.reset(puzzleOf(folder))
	setVault(false)
	showCheckpoints()
end

local function isInBossArena(pos)
	local folder = activeMissionFolder()
	local gate = folder and folder:FindFirstChild("BossGate")
	if not gate then
		return false
	end
	local mn, mx = gate:GetAttribute("ArenaMin"), gate:GetAttribute("ArenaMax")
	if typeof(mn) ~= "Vector3" or typeof(mx) ~= "Vector3" then
		return false
	end
	return pos.X >= mn.X and pos.X <= mx.X and pos.Z >= mn.Z and pos.Z <= mx.Z
end

local function anyPlayerInArena()
	for p in pairs(inRun) do
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 and isInBossArena(root.Position) then
			return true
		end
	end
	return false
end

local function anyBossAlive()
	for _, e in ipairs(Enemy.shared) do -- a tower stage's boss (owned, on the same server in Studio) is not the mission's
		if e.def and e.def.boss and not e.dead then
			return true
		end
	end
	return false
end

-- Where a run starts (and where a player who fell comes back): their last checkpoint, else the active mission folder's
-- Arrival attribute, falling back to the lobby portal's Arrival.
local function arrival(player)
	local saved = player and run and run.respawn and run.respawn[player]
	if saved then
		return saved
	end
	local folder = activeMissionFolder()
	local cf = folder and folder:GetAttribute("Arrival")
	if typeof(cf) == "CFrame" then
		return cf
	end
	return workspace.Map.Lobby.MissionPortal.PortalTrigger:GetAttribute("Arrival")
end

-- With workspace.StreamingEnabled the client only has the world near its character: the area a player is moved to is
-- streamed to them first (at most 6 s, behind their loading screen), so they do not land on nothing. Outside streaming
-- the call fails and is ignored.
local function streamTo(player, position)
	pcall(player.RequestStreamAroundAsync, player, position, 6)
end

local function move(player, cf)
	local char = player.Character
	if char and typeof(cf) == "CFrame" then
		streamTo(player, cf.Position)
		if player.Character == char then
			char:PivotTo(cf)
		end
	end
end

-- data: the teleport data the player arrives with (the mission, the lobby server to go back to). instance: the JobId
-- of the server to join; if it cannot be joined (closed or full), TeleportInitFailed sends them to any server.
local function teleport(player, place, reserve, data, instance)
	Progression.save(player) -- the next server loads the save the moment the player arrives
	local options = Instance.new("TeleportOptions")
	options.ShouldReserveServer = reserve
	if instance then
		options.ServerInstanceId = instance
	end
	if data then
		options:SetTeleportData(data)
	end
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, place, { player }, options)
	if not ok then
		warn("[Spellsmith] teleport failed for " .. player.Name .. ": " .. tostring(err))
		Fx:FireClient(player, "travelFailed", {})
	end
	return ok
end

-- Spawns the active mission's enemies, once: one for every marker belonging to activeMission.id (default 1).
local function startRun()
	if run then
		return
	end
	Enemy.setPeaceful(false)
	local total, guards, guardKinds = 0, {}, {}
	for _, marker in ipairs(workspace:WaitForChild("EnemySpawns"):GetChildren()) do
		local kind = marker:GetAttribute("EnemyType")
		local mId = marker:GetAttribute("MissionId") or 1
		if kind ~= "Dummy" and mId == activeMission.id then
			local gk = marker:GetAttribute("GuardKey")
			-- a marker's Strength (since 2026-12-17: Mission 4's key guardians) scales the enemy as a tower stage does
			Enemy.spawn(kind, marker.Position, { yaw = math.rad(marker.Orientation.Y), aggro = marker:GetAttribute("Aggro"), guardKey = gk,
				strength = marker:GetAttribute("Strength"), asleep = marker:GetAttribute("Asleep") })
			if gk then
				guards[gk] = (guards[gk] or 0) + 1
				guardKinds[gk] = guardKinds[gk] or {}
				if not table.find(guardKinds[gk], kind) then
					table.insert(guardKinds[gk], kind)
				end
			end
			total += 1
		end
	end
	local keysTotal = activeMission.keys or 0
	run = { mission = activeMission.id, total = total, defeated = 0, keys = 0, keysTotal = keysTotal, guards = guards, guardKinds = guardKinds, gateState = "locked", complete = false, stats = {},
		respawn = {}, finished = {}, looted = {}, lit = {}, greeted = {} }
	workspace:SetAttribute("MissionDefeated", 0)
	workspace:SetAttribute("MissionTotal", total)
	workspace:SetAttribute("MissionKeys", 0)
	workspace:SetAttribute("MissionKeysTotal", keysTotal)
	resetInteractables()
end

local function join(player)
	startRun()
	inRun[player] = true
	run.stats[player] = { started = os.clock(), defeats = 0, coins = 0, xp = 0 }
	player:SetAttribute("Mission", activeMission.id) -- the client shows the objective while this is set
end

-- The run ends when its last player has left: what is still standing goes, and the next entry starts afresh.
local function part(player)
	inRun[player] = nil
	busy[player] = nil
	if player.Parent then
		player:SetAttribute("Mission", nil)
	end
	if run and next(inRun) == nil then
		Enemy.clear()
		run = nil
		workspace:SetAttribute("MissionKeys", 0)
		resetInteractables()
	end
end

-- Whether this player is on a run or on their way to or from one.
function Mission.engaged(player)
	return inRun[player] == true or busy[player] == true
end

-- Whether this server is a mission's (a mission's own place, or a reserved server a lobby sent one player to).
function Mission.isMissionServer()
	return HERE
end

-- Stepping into the lobby portal opens Mission Select when multiple missions exist, or enters immediately when one.
function Mission.portalUsed(player)
	if inRun[player] or busy[player] then
		return
	end
	if not HERE then -- the Battle Arena is a choice there too, so Mission Select opens even for one mission
		Fx:FireClient(player, "chooseMission", {})
	else
		Mission.enter(player, 1)
	end
end

-- Enters the requested mission (from Mission Select or single-mission portal).
function Mission.enter(player, missionId)
	if inRun[player] or busy[player] then
		return
	end
	local chosen = Config.Missions[missionId or 1] or Config.Missions[1]
	if isSplit() then -- live: a reserved server of its own, so nobody else is in this player's run
		busy[player] = true
		Progression.portalUsed(player)
		Fx:FireClient(player, "travel", { to = "mission", mission = chosen.id, teleport = true })
		task.wait(COVER)
		local place = chosen.place ~= 0 and chosen.place or game.PlaceId
		if not (player.Parent and teleport(player, place, true, { mission = chosen.id, lobby = game.JobId })) then
			busy[player] = nil -- else busy until they are gone, or TeleportInitFailed frees them
		end
		return
	end
	if run then
		if run.complete then
			Fx:FireClient(player, "notice", { text = "The mission is being reset. Try again in a moment." })
			return
		elseif run.mission ~= chosen.id then
			Fx:FireClient(player, "notice", { text = "Another mission is currently active on this server." })
			return
		end
	else
		activeMission = chosen
	end
	busy[player] = true
	Progression.portalUsed(player)
	Fx:FireClient(player, "travel", { to = "mission", mission = activeMission.id, teleport = false })
	task.wait(COVER)
	if player.Parent then
		join(player)
		move(player, arrival(player))
	end
	busy[player] = nil
end

-- Back to the lobby: from the completion view, or the objective panel's Leave button.
function Mission.leave(player)
	if not inRun[player] or busy[player] then
		return
	end
	busy[player] = true
	local away = HERE and isSplit() -- the lobby is another server
	Fx:FireClient(player, "travel", { to = "lobby", teleport = away })
	task.wait(COVER)
	if away then
		-- back to the lobby server they came from (friends who came together find each other again), else any
		local lobby = Config.LobbyPlace ~= 0 and Config.LobbyPlace or game.PlaceId
		if not teleport(player, lobby, false, { from = activeMission.id }, cameFrom[player]) then
			busy[player] = nil -- else busy until they are gone, or TeleportInitFailed frees them
		end
	elseif player.Parent then
		part(player)
		move(player, workspace.SpawnLocation.CFrame + Vector3.new(0, 3, 0))
	end
end

-- Called for every player who damaged an enemy that fell: what the run paid them, for the completion view.
function Mission.onDefeat(player, enemy)
	local stats = run and run.stats[player]
	if stats then
		stats.defeats += 1
		stats.coins += math.floor((enemy.def.coins or 0) * (enemy.strength or 1) + 0.5)
		stats.xp += math.floor((enemy.def.xp or 0) * (enemy.strength or 1) + 0.5)
		if not enemy.minion then -- what Progression.onDefeat paid (since 2026-12-17)
			stats.essence = (stats.essence or 0) + Config.enemyEssence(enemy.def, enemy.strength or 1)
		end
	end
end

-- Called once for every enemy that falls. The Guardian's summoned slimes do not count towards the tally.
function Mission.onDeath(enemy)
	if not run or run.complete then
		return
	end
	if not enemy.minion then
		run.defeated += 1
		workspace:SetAttribute("MissionDefeated", run.defeated)
	end
	if enemy.guardKey and run.guards[enemy.guardKey] then
		run.guards[enemy.guardKey] = math.max(0, run.guards[enemy.guardKey] - 1)
		local folder = activeMissionFolder()
		local boxes = folder and folder:FindFirstChild("KeyBoxes")
		if boxes then
			for _, box in ipairs(boxes:GetChildren()) do
				if box:GetAttribute("KeyIndex") == enemy.guardKey then
					refreshBoxVisual(box)
					if run.guards[enemy.guardKey] == 0 and not box:GetAttribute("Opened") then
						Fx:FireAllClients("chestUnlocked", { keyIndex = enemy.guardKey, pos = box:GetPivot().Position })
					end
				end
			end
		end
	end
	-- the goal: the boss is down; in a mission that names its boss (Mission 4, since 2026-12-17), that one, for the
	-- others there guard keys
	if not enemy.def.boss or (activeMission.boss and enemy.typeId ~= activeMission.boss) then
		return
	end
	run.complete = true
	Enemy.banishMinions() -- immediately dissolve any summoned slimes so they cannot attack during victory/completion
	Enemy.setPeaceful(true)
	if run.gateState == "sealed" or run.gateState == "sealing" then
		setBossGate("open")
	end
	local finished = run
	if activeMissionFolder() and activeMissionFolder():FindFirstChild("Vault") then
		-- Mission 3: the Reward Vault opens; each player's completion view comes when they step into its exit portal, or
		-- by itself after VAULT_WAIT
		setVault(true)
		Fx:FireAllClients("vaultOpen", { mission = activeMission.id })
		task.delay(VAULT_WAIT, function()
			for player in pairs(inRun) do
				Mission.finish(player, finished)
			end
		end)
		return
	end
	task.delay(VICTORY, function()
		for player in pairs(inRun) do
			Mission.finish(player, finished)
		end
	end)
end

-- Sends one player the completion view of a finished run and pays its bonus, once.
function Mission.finish(player, finished)
	if not finished or finished ~= run or finished.finished[player] or not player.Parent then
		return
	end
	local stats = finished.stats[player]
	if not stats then
		return
	end
	finished.finished[player] = true
	local bonus, first, essenceBonus = Progression.completeMission(player, activeMission.id)
	Fx:FireClient(player, "missionComplete", {
		mission = activeMission.id, seconds = os.clock() - stats.started, defeats = stats.defeats,
		coins = stats.coins, xp = stats.xp, bonus = bonus, first = first,
		essence = stats.essence or 0, essenceBonus = essenceBonus or 0,
	})
end

-- Each tick of a run, for every player on it: a checkpoint pad within reach becomes where they come back; a chasm's
-- catch box sends whoever falls into it back to its rim, a little hurt; the vault's portal, once open, completes the
-- mission for whoever steps in; and the first visit to the Prism Seal's courtyard tells them what to do.
local function inBox(part, pos)
	local p = part.CFrame:PointToObjectSpace(pos)
	local h = part.Size / 2
	return math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y and math.abs(p.Z) <= h.Z
end

function Mission.watchPlaces()
	local folder = activeMissionFolder()
	if not folder then
		return
	end
	local pads = folder:FindFirstChild("Checkpoints")
	local catches = folder:FindFirstChild("VoidCatches")
	local vault = folder:FindFirstChild("Vault")
	local portal = vault and vault:GetAttribute("Open") and vault:FindFirstChild("ExitPortal")
	local trigger = portal and portal:FindFirstChild("Trigger")
	local puzzle = puzzleOf(folder)
	for player in pairs(inRun) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (root and hum and hum.Health > 0) or busy[player] then
			continue
		end
		local pos = root.Position
		for _, pad in ipairs(pads and pads:GetChildren() or {}) do
			local at = pad:GetPivot()
			local flat = Vector3.new(pos.X - at.X, 0, pos.Z - at.Z)
			if flat.Magnitude <= 7 and math.abs(pos.Y - at.Y) < 8 and run.respawn[player] ~= at + Vector3.new(0, 4, 0) then
				run.respawn[player] = at + Vector3.new(0, 4, 0)
				if not run.lit[pad] then
					run.lit[pad] = true
					showCheckpoints()
				end
				Fx:FireClient(player, "checkpoint", { pos = at.Position, name = pad:GetAttribute("Label") })
			end
		end
		for _, catch in ipairs(catches and catches:GetChildren() or {}) do
			if inBox(catch, pos) then
				local back = catch:GetAttribute("Return")
				if typeof(back) == "Vector3" then
					streamTo(player, back)
					char:PivotTo(CFrame.new(back + Vector3.new(0, 3, 0)) * root.CFrame.Rotation)
					root.AssemblyLinearVelocity = Vector3.zero
					-- a catch's own Damage and Notice (since 2026-12-17: Mission 4's ravine and lava), else the chasm's
					hum:TakeDamage(catch:GetAttribute("Damage") or 12)
					Fx:FireClient(player, "notice", { text = catch:GetAttribute("Notice") or "You tumbled into the crystal chasm!" })
				end
			end
		end
		if trigger and run.complete and inBox(trigger, pos) then
			Mission.finish(player, run)
		end
		local area = puzzle and puzzle:GetAttribute("Area")
		if typeof(area) == "Vector3" and not (run.greeted[player] and run.greeted[player].puzzle)
			and Vector3.new(pos.X - area.X, 0, pos.Z - area.Z).Magnitude < (puzzle:GetAttribute("AreaRadius") or 40)
			and not Puzzle.solved() then
			run.greeted[player] = run.greeted[player] or {}
			run.greeted[player].puzzle = true
			Fx:FireClient(player, "prismIntro", {})
		end
	end
end

function Mission.start()
	local function onPlayer(player)
		-- A player on a run who dies comes back at the trail head, not in the lobby, and the boss heals.
		player.CharacterAdded:Connect(function(char)
			if not inRun[player] then
				return
			end
			-- while they are down, the trail head streams to them, so the new character lands on loaded ground
			local hum = char:WaitForChild("Humanoid", 5)
			if hum then
				hum.Died:Connect(function()
					local at = inRun[player] and arrival(player)
					if typeof(at) == "CFrame" then
						streamTo(player, at.Position)
					end
				end)
			end
			char:WaitForChild("HumanoidRootPart", 5)
			task.wait(0.1) -- after the engine has placed the new character on the spawn
			local at = inRun[player] and arrival(player)
			if typeof(at) == "CFrame" then
				streamTo(player, at.Position) -- at once when it streamed in while they were down
			end
			if inRun[player] and player.Character == char then
				char:PivotTo(at)
				Enemy.healBosses()
				-- If the player fell inside the sealed boss arena and nobody remains inside, reopen the gate (they keep their keys)
				if run and (run.gateState == "sealed" or run.gateState == "sealing") and not run.complete and not anyPlayerInArena() then
					setBossGate("open")
				end
			end
		end)
		if HERE then -- a mission's server: arriving is entering
			local data = player:GetJoinData().TeleportData
			if type(data) == "table" then
				if type(data.lobby) == "string" and data.lobby ~= "" then
					cameFrom[player] = data.lobby
				end
				if RESERVED and not run and Config.missionHere() == nil and Config.Missions[data.mission] then
					activeMission = Config.Missions[data.mission] -- a reserved server of this place: the mission it was made for
				end
			end
			workspace:SetAttribute("MissionServer", activeMission.id)
			join(player)
			move(player, arrival(player))
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		cameFrom[player] = nil
		part(player)
	end)
	-- A trip that could not start: back to the lobby server they came from failed (closed or full), so any lobby
	-- server; anything else, the player is told and stays where they are.
	TeleportService.TeleportInitFailed:Connect(function(player, result, message, placeId, options)
		if options and options.ServerInstanceId ~= "" and player.Parent then
			cameFrom[player] = nil
			teleport(player, placeId, false, { from = activeMission.id })
			return
		end
		warn("[Spellsmith] teleport failed for " .. player.Name .. ": " .. tostring(result) .. " " .. tostring(message))
		busy[player] = nil
		if player.Parent then
			Fx:FireClient(player, "travelFailed", {})
		end
	end)

	-- Monitor Boss Arena entry: once a player steps past the open Boss Gate into the Crystal Guardian Court,
	-- seal the gate behind them so they must stay and fight the boss.
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.15 then
			return
		end
		acc = 0
		if run then
			pcall(Mission.watchPlaces)
		end
		if not run or run.complete or run.gateState ~= "open" then
			return
		end
		if anyBossAlive() and anyPlayerInArena() then
			-- Immediately make the gate collision wall solid so no one steps back out, start the client's closing
			-- cutscene, and slam the crimson-violet bars down 0.45 s in so the player sees it shut on camera.
			run.gateState = "sealing"
			workspace:SetAttribute("BossGateState", "sealing")
			local folder = activeMissionFolder()
			local gate = folder and folder:FindFirstChild("BossGate")
			local wall = gate and gate:FindFirstChild("Barrier") and gate.Barrier:FindFirstChild("Wall")
			if wall then
				wall.CanCollide = true
				wall.CanQuery = true
			end
			Fx:FireAllClients("bossGate", { state = "sealed", mission = activeMission.id })
			local thisRun = run
			task.delay(0.45, function()
				if run == thisRun and run.gateState == "sealing" then
					setBossGate("sealed", "seal")
				end
			end)
			task.delay(AWAKEN_AT, function() -- a sleeping boss (the Behemoth) wakes as the cinematic shows it
				if run == thisRun and not run.complete then
					Enemy.awaken()
				end
			end)
		end
	end)
end

return Mission
