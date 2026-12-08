-- Mission runs (wiki/concepts/missions.md): the trip from the lobby portal into a mission and back, the enemies
-- that spawn once for a run and stay defeated, the goal, and completion.
--
-- A run belongs to the server. Where the mission has a place of its own (Config.Missions[n].place), the lobby
-- teleports the player to a reserved server of that place, so the run is theirs alone, and that server teleports
-- them back. Until then, and always in Studio, where teleports cannot run, the mission's map is part of this place:
-- the player is moved inside it behind the client's loading screen, and players of one server share the run.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Fx = Shared:WaitForChild("Remotes"):WaitForChild("Fx")
local Config = require(Shared.Config)
local Enemy = require(script.Parent.EnemyService)
local Progression = require(script.Parent.ProgressionService)

local Mission = {}

local MISSION = Config.missionHere() or Config.Missions[1] -- one mission so far; a place runs one mission
local HERE = Config.missionHere() ~= nil -- this server is the mission's own place: every player in it is on a run
local SPLIT = MISSION.place ~= 0 and not RunService:IsStudio() -- the mission has its own place and teleports can run
local COVER = 0.8 -- seconds the client's loading screen takes to cover the view before the character moves
local VICTORY = 2.5 -- seconds between the goal falling and the completion view

local run = nil -- { total, defeated, complete, stats = { [player] = { started, defeats, coins, xp } } }
local inRun = {} -- [player] = true while they are on the run
local busy = {} -- [player] = true while a trip is under way

-- Where a run starts: the mission's trail head, named by the lobby portal's trigger (studio/build_map.luau).
local function arrival()
	return workspace.Map.Lobby.MissionPortal.PortalTrigger:GetAttribute("Arrival")
end

local function move(player, cf)
	local char = player.Character
	if char and typeof(cf) == "CFrame" then
		char:PivotTo(cf)
	end
end

local function teleport(player, place, reserve)
	Progression.save(player) -- the next server loads the save the moment the player arrives
	local options = Instance.new("TeleportOptions")
	options.ShouldReserveServer = reserve
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, place, { player }, options)
	if not ok then
		warn("[Spellsmith] teleport failed for " .. player.Name .. ": " .. tostring(err))
		Fx:FireClient(player, "travelFailed", {})
	end
end

-- Spawns the mission's enemies, once: one for every marker but the training dummy's.
local function startRun()
	if run then
		return
	end
	local total = 0
	for _, marker in ipairs(workspace:WaitForChild("EnemySpawns"):GetChildren()) do
		local kind = marker:GetAttribute("EnemyType")
		if kind ~= "Dummy" then
			Enemy.spawn(kind, marker.Position, { yaw = math.rad(marker.Orientation.Y), aggro = marker:GetAttribute("Aggro") })
			total += 1
		end
	end
	run = { total = total, defeated = 0, complete = false, stats = {} }
	workspace:SetAttribute("MissionDefeated", 0)
	workspace:SetAttribute("MissionTotal", total)
end

local function join(player)
	startRun()
	inRun[player] = true
	run.stats[player] = { started = os.clock(), defeats = 0, coins = 0, xp = 0 }
	player:SetAttribute("Mission", MISSION.id) -- the client shows the objective while this is set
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
	end
end

-- The lobby portal let this player through (PortalService).
function Mission.enter(player)
	if inRun[player] or busy[player] then
		return
	end
	if run and run.complete then -- only where players share a run: the last one is still on its way out
		Fx:FireClient(player, "notice", { text = "The mission is being reset. Try again in a moment." })
		return
	end
	busy[player] = true
	Progression.portalUsed(player)
	Fx:FireClient(player, "travel", { to = "mission", mission = MISSION.id, teleport = SPLIT })
	task.wait(COVER)
	if SPLIT then
		teleport(player, MISSION.place, true)
	elseif player.Parent then
		join(player)
		move(player, arrival())
	end
	busy[player] = nil
end

-- Back to the lobby: from the completion view, or the objective panel's Leave button.
function Mission.leave(player)
	if not inRun[player] or busy[player] then
		return
	end
	busy[player] = true
	local away = HERE and SPLIT -- the lobby is another place
	Fx:FireClient(player, "travel", { to = "lobby", teleport = away })
	task.wait(COVER)
	if away then
		teleport(player, Config.LobbyPlace, false)
		busy[player] = nil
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
		stats.coins += enemy.def.coins or 0
		stats.xp += enemy.def.xp or 0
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
	if not enemy.def.boss then
		return
	end
	run.complete = true -- the goal: the boss is down
	local finished = run
	task.delay(VICTORY, function()
		for player in pairs(inRun) do
			local stats = finished.stats[player]
			if stats and player.Parent then
				local bonus, first = Progression.completeMission(player, MISSION.id)
				Fx:FireClient(player, "missionComplete", {
					mission = MISSION.id, seconds = os.clock() - stats.started, defeats = stats.defeats,
					coins = stats.coins, xp = stats.xp, bonus = bonus, first = first,
				})
			end
		end
	end)
end

function Mission.start()
	local function onPlayer(player)
		-- A player on a run who dies comes back at the trail head, not in the lobby, and the boss heals.
		player.CharacterAdded:Connect(function(char)
			if not inRun[player] then
				return
			end
			char:WaitForChild("HumanoidRootPart", 5)
			task.wait(0.1) -- after the engine has placed the new character on the spawn
			if inRun[player] and player.Character == char then
				char:PivotTo(arrival())
				Enemy.healBosses()
			end
		end)
		if HERE then -- the mission's own place: arriving is entering
			join(player)
			move(player, arrival())
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayer, player)
	end
	Players.PlayerRemoving:Connect(part)
end

return Mission
