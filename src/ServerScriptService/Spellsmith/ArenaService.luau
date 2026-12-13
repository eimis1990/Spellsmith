-- The Battle Arena (wiki/concepts/battle-arena.md): players fight each other inside its ring. It is part of this place
-- (studio/build_arena.luau, Map.Arena), far west of the lobby, so the players of one lobby server meet there; on a live
-- server too, unlike a mission run. The lobby portal's Mission Select offers it; the trip is a move inside the place
-- behind the client's loading screen, as a Studio mission trip is.
--
-- A player in the arena has the Arena attribute, and ArenaKills and ArenaDeaths, which every client reads for the slots
-- at the top of the screen. Spells hit them (SpellService's Targets) while both they and the caster stand inside the
-- ring and are alive; outside it, in the safe zone, nobody is hurt and nobody can cast (CastZones). A hit does
-- Config.Arena.damage of its damage, less the target's defense and shield, and its element's status works on players
-- too: burns and poisons tick, slows and stuns change their walk, a crack or a soak makes later hits hurt more, a daze
-- stops their casting (the Dazed attribute), and a knockback or a pull moves them on their own client ("shove"). The
-- last player to hit someone within Config.Arena.killCredit seconds of their fall gets the kill. A fallen player comes
-- back on one of the safe zone's spawn pads. The portal in the south, or Leave at the top of the screen, goes back to the
-- lobby.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Fx = Shared:WaitForChild("Remotes"):WaitForChild("Fx")
local Config = require(Shared.Config)
local CastZones = require(Shared.CastZones)
local Progression = require(script.Parent.ProgressionService)

local Arena = {}

local SETTINGS = Config.Arena
local COVER = 0.8 -- seconds the client's loading screen takes to cover the view before the character moves

-- Moves a character a long way: with workspace.StreamingEnabled the place it goes to is streamed to its player first
-- (at most 6 s, behind the loading screen), so they do not land on nothing (as MissionService's move).
local function moveFar(player, char, cf)
	if typeof(cf) ~= "CFrame" then
		return
	end
	pcall(player.RequestStreamAroundAsync, player, cf.Position, 6)
	if player.Character == char and char.Parent then
		char:PivotTo(cf)
	end
end
local STEP = 0.15 -- the status loop
local WALK = 16 -- a player's own walk speed (the Humanoid's default)
local RADIUS = 1.6 -- a player's body for the spells' hit tests (an enemy's def.radius)
local DEF = { radius = RADIUS, name = "Wizard" } -- shared by every record: spells read def.radius, def.dummy, def.boss
local EMPTY = table.freeze({})
-- the status sets of the place's effect library (studio/build_vfx.luau), as EnemyService shows them on enemies
local STATUS_SETS = { burn = "Burn", slow = "Chill", stun = "Shock", crack = "Crack", soak = "Soak", poison = "Poison", daze = "Daze" }

local records = {} -- [player] = their record while they are in the arena (the target a spell hits)
local busy = {} -- [player] = true while a trip is under way
local spawns = {} -- the spawn pads' positions
local arrival = nil -- where a player arriving from the lobby stands
local board = nil -- the scoreboard's SurfaceGui

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function count()
	local n = 0
	for _ in pairs(records) do
		n += 1
	end
	return n
end

local function alive(rec)
	return rec.hum ~= nil and rec.root ~= nil and rec.root.Parent ~= nil and rec.hum.Health > 0
end

-- Tells everyone in the arena: the kill feed and the joins and leaves.
local function news(kind, data)
	for player in pairs(records) do
		Fx:FireClient(player, kind, data)
	end
end

local function updateBoard()
	if not board then
		return
	end
	local n = count()
	board.Combatants.Text = string.format("ACTIVE COMBATANTS: %d", n)
	board.Bar.Fill.Size = UDim2.fromScale(n / SETTINGS.maxPlayers, 1)
end

---------------------------------------------------------------- statuses

local function emitters(rec, kind)
	rec.emitters = rec.emitters or {}
	local list = rec.emitters[kind]
	if list then
		return list
	end
	list = {}
	local vfx = ReplicatedStorage:FindFirstChild("SpellsmithVFX")
	local set = vfx and vfx:FindFirstChild("Status") and vfx.Status:FindFirstChild(STATUS_SETS[kind])
	if set and rec.root then
		for _, template in set:GetChildren() do
			local pe = template:Clone()
			pe.Enabled = false
			pe.Parent = rec.root
			table.insert(list, pe)
		end
	end
	rec.emitters[kind] = list
	return list
end

local function clearStatuses(rec)
	rec.burn, rec.poison = nil, nil
	rec.slowUntil, rec.chillUntil, rec.slowFactor = 0, 0, 1
	rec.stunUntil, rec.crackUntil, rec.crackFactor = 0, 0, 1
	rec.soakUntil, rec.soakMult, rec.dazeUntil = 0, 1, 0
	for _, list in pairs(rec.emitters or {}) do
		for _, pe in list do
			pe.Enabled = false
		end
	end
	if rec.player.Parent then
		rec.player:SetAttribute("Dazed", nil)
	end
end

-- The walk and jump a player has outside every status.
local function restoreMovement(rec)
	if rec.hum and rec.hum.Parent then
		rec.hum.WalkSpeed = WALK
		if rec.jump then
			rec.hum.JumpHeight, rec.hum.JumpPower = rec.jump.height, rec.jump.power
		end
	end
end

---------------------------------------------------------------- records

local function onDied(rec, hum)
	if rec.hum ~= hum or rec.fell then
		return
	end
	rec.fell = true
	rec.dead = true
	local victim = rec.player
	rec.deaths += 1
	victim:SetAttribute("ArenaDeaths", rec.deaths)
	local killer = rec.lastHit
	local krec = killer and records[killer]
	if krec and killer ~= victim and os.clock() - rec.lastHitT <= SETTINGS.killCredit then
		krec.kills += 1
		killer:SetAttribute("ArenaKills", krec.kills)
	else
		killer = nil
	end
	rec.lastHit = nil
	clearStatuses(rec)
	news("arenaKill", { killer = killer, victim = victim })
end

-- Points a record at the player's current character.
local function bind(rec, char)
	rec.model = char
	rec.root = char and char:FindFirstChild("HumanoidRootPart")
	rec.hum = char and char:FindFirstChildOfClass("Humanoid")
	rec.emitters = nil -- they were in the old body
	rec.fell = false
	rec.dead = not alive(rec)
	clearStatuses(rec)
	local hum = rec.hum
	if hum then
		rec.jump = rec.jump or { height = hum.JumpHeight, power = hum.JumpPower }
		hum.Died:Connect(function()
			onDied(rec, hum)
		end)
	end
end

local function newRecord(player)
	local rec = {
		fighter = true, -- SpellService's Targets sends hits on it here, not to EnemyService
		player = player,
		def = DEF,
		kills = 0,
		deaths = 0,
		lastHit = nil, -- the last player who hit them, and when
		lastHitT = 0,
	}
	clearStatuses(rec)
	return rec
end

local function remove(player)
	local rec = records[player]
	if not rec then
		return
	end
	records[player] = nil
	clearStatuses(rec)
	restoreMovement(rec)
	if player.Parent then
		player:SetAttribute("Arena", nil)
		player:SetAttribute("ArenaKills", nil)
		player:SetAttribute("ArenaDeaths", nil)
	end
	updateBoard()
	news("arenaNews", { text = player.DisplayName .. " left the arena" })
end

local function spawnPoint()
	if #spawns == 0 then
		return arrival
	end
	local pos = spawns[math.random(#spawns)]
	local centre = CastZones.arena() and CastZones.arena().centre or pos
	return CFrame.lookAt(pos + Vector3.new(0, 3, 0), Vector3.new(centre.X, pos.Y + 3, centre.Z))
end

local function heal(player)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		hum.Health = hum.MaxHealth
	end
end

---------------------------------------------------------------- for SpellService's Targets

-- Whether this player stands in the ring, alive: their spells can hurt the others there.
function Arena.canFight(player)
	local rec = records[player]
	return rec ~= nil and not rec.dead and alive(rec) and CastZones.inRing(rec.root.Position)
end

-- The players a spell of this caster can hit: everyone else in the ring and alive, while the caster is too.
function Arena.fighters(caster)
	if not caster or not Arena.canFight(caster) then
		return EMPTY
	end
	local list = {}
	for player, rec in pairs(records) do
		if player ~= caster and not rec.dead and alive(rec) and CastZones.inRing(rec.root.Position) then
			table.insert(list, rec)
		end
	end
	return list
end

-- A spell's hit on a player. amount comes from the server's spell stats; raw marks a burn's or poison's tick, already
-- worked out from a scaled hit. Returns the damage dealt and false (players resist nothing).
function Arena.damage(rec, amount, elementId, attacker, raw)
	if rec.dead or not alive(rec) then
		return 0, false
	end
	local now = os.clock()
	local mult = raw and 1 or SETTINGS.damage * Progression.defense(rec.player, elementId) -- a cape resists its elements
	if now < rec.crackUntil then
		mult *= rec.crackFactor
	end
	if elementId == "Lightning" and now < rec.soakUntil then
		mult *= rec.soakMult
	end
	local dmg = math.floor(amount * mult + 0.5)
	if dmg <= 0 then
		return 0, false
	end
	if attacker and attacker ~= rec.player then
		rec.lastHit = attacker
		rec.lastHitT = now
	end
	rec.hum:TakeDamage(dmg)
	if rec.hum.Health <= 0 then
		rec.dead = true
	end
	return dmg, false
end

-- An element's status on a player, as EnemyService.applyStatus does on an enemy, with crowd control shortened by
-- Config.Arena.cc. Returns true when its knockback pushed them.
function Arena.applyStatus(rec, element, hitDamage, attacker)
	local status = element.status
	if not status or (rec.dead and status.kind ~= "drain") then
		return false
	end
	local now = os.clock()
	local kind = status.kind
	local ccTime = status.duration and status.duration * SETTINGS.cc
	if kind == "burn" or kind == "poison" then
		local dps = hitDamage * status.dpsFraction
		local dot = rec[kind]
		if dot and dot.dps > dps then
			dot.untilT = now + status.duration
		else
			rec[kind] = { dps = dps, untilT = now + status.duration, nextTick = now + 0.5, elementId = element.id, player = attacker }
		end
	elseif kind == "slow" then
		rec.slowFactor = status.factor
		rec.slowUntil = now + ccTime
		rec.chillUntil = rec.slowUntil
	elseif kind == "stun" then
		rec.stunUntil = math.max(rec.stunUntil, now + ccTime)
	elseif kind == "crack" then
		rec.crackFactor = status.factor
		rec.crackUntil = now + ccTime
	elseif kind == "soak" then
		rec.soakMult = status.lightningMult
		rec.soakUntil = now + ccTime
		rec.slowFactor = now < rec.slowUntil and math.min(rec.slowFactor, status.factor) or status.factor
		rec.slowUntil = math.max(rec.slowUntil, now + ccTime)
	elseif kind == "daze" then
		rec.dazeUntil = math.max(rec.dazeUntil, now + ccTime)
	elseif kind == "knockback" then
		local from = attacker and attacker.Character and attacker.Character:FindFirstChild("HumanoidRootPart")
		if from and rec.root then
			local away = flat(rec.root.Position - from.Position)
			if away.Magnitude > 0.1 then
				return Arena.knock(rec, away.Unit, status.distance)
			end
		end
	elseif kind == "drain" then
		local hum = attacker and attacker.Character and attacker.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			hum.Health = math.min(hum.MaxHealth, hum.Health + hitDamage * status.fraction)
		end
	end
	return false
end

-- Pushes a player `distance` studs along dir. Their own client moves their character (it owns its physics), so the
-- server only asks it. A bolt's small shove (no distance) does not move players.
function Arena.knock(rec, dir, distance)
	if not distance or rec.dead then
		return false
	end
	Fx:FireClient(rec.player, "shove", { dir = dir, distance = distance })
	return true
end

-- Drags a player towards pos for a while (a vortex, a Gravity modifier), shortened by Config.Arena.cc.
function Arena.pull(rec, pos, duration)
	if rec.dead then
		return
	end
	Fx:FireClient(rec.player, "shove", { to = pos, duration = duration * SETTINGS.cc })
end

-- Whether a daze stops this player's casting now.
function Arena.dazed(player)
	local rec = records[player]
	return rec ~= nil and os.clock() < rec.dazeUntil
end

function Arena.has(player)
	return records[player] ~= nil or busy[player] == true
end

---------------------------------------------------------------- the trip

-- Into the arena, from the portal's Mission Select.
function Arena.enter(player)
	if records[player] or busy[player] then
		return
	end
	if count() >= SETTINGS.maxPlayers then
		Fx:FireClient(player, "notice", { text = string.format("The Battle Arena is full (%d / %d). Try again soon.", count(), SETTINGS.maxPlayers) })
		return
	end
	busy[player] = true
	Progression.portalUsed(player) -- the tutorial's last step is stepping into the portal
	Fx:FireClient(player, "travel", { to = "arena", teleport = false })
	task.wait(COVER)
	busy[player] = nil
	if not player.Parent then
		return
	end
	if count() >= SETTINGS.maxPlayers then -- filled up meanwhile
		Fx:FireClient(player, "travelFailed", { text = "The Battle Arena just filled up. Try again soon." })
		return
	end
	local rec = newRecord(player)
	records[player] = rec
	player:SetAttribute("ArenaKills", 0)
	player:SetAttribute("ArenaDeaths", 0)
	player:SetAttribute("Arena", true)
	if player.Character then
		bind(rec, player.Character)
		heal(player)
		moveFar(player, player.Character, arrival or spawnPoint())
	end
	updateBoard()
	news("arenaNews", { text = player.DisplayName .. " entered the arena" })
end

-- Back to the lobby: the return portal, or Leave at the top of the screen.
function Arena.leave(player)
	if not records[player] or busy[player] then
		return
	end
	busy[player] = true
	Fx:FireClient(player, "travel", { to = "lobby", teleport = false })
	task.wait(COVER)
	busy[player] = nil
	remove(player)
	if player.Parent and player.Character then
		heal(player)
		moveFar(player, player.Character, workspace.SpawnLocation.CFrame + Vector3.new(0, 3, 0))
	end
end

---------------------------------------------------------------- the loop

local function step()
	local now = os.clock()
	local dots = {} -- burn and poison ticks this step, one "hits" event per element and attacker
	for player, rec in pairs(records) do
		if rec.dead or not alive(rec) then
			continue
		end
		for _, kind in { "burn", "poison" } do
			local dot = rec[kind]
			if dot then
				if now >= dot.nextTick then
					dot.nextTick += 0.5
					local pos = rec.root.Position
					local dmg = Arena.damage(rec, dot.dps * 0.5, dot.elementId, dot.player, true)
					local key = dot.elementId .. "|" .. (dot.player and dot.player.UserId or 0)
					local batch = dots[key]
					if not batch then
						batch = { element = dot.elementId, player = dot.player, hits = {} }
						dots[key] = batch
					end
					table.insert(batch.hits, { model = rec.model, pos = pos, dmg = dmg })
				end
				if now >= dot.untilT then
					rec[kind] = nil
				end
			end
		end
		if rec.dead then
			continue
		end
		local stunned = now < rec.stunUntil
		local speed = stunned and 0 or (now < rec.slowUntil and WALK * rec.slowFactor or WALK)
		-- set only when it should change: the server's value is not the client's (an ultimate's invoke stills the caster on
		-- their own client), so writing it every step would undo that
		if rec.hum.WalkSpeed ~= speed then
			rec.hum.WalkSpeed = speed
		end
		if stunned ~= (rec.frozen == true) then
			rec.frozen = stunned
			if rec.jump then
				rec.hum.JumpHeight = stunned and 0 or rec.jump.height
				rec.hum.JumpPower = stunned and 0 or rec.jump.power
			end
			rec.hum.WalkSpeed = speed
		end
		local dazed = now < rec.dazeUntil
		if (player:GetAttribute("Dazed") == true) ~= dazed then
			player:SetAttribute("Dazed", dazed or nil)
		end
		local active = {
			burn = rec.burn ~= nil, poison = rec.poison ~= nil, slow = now < rec.chillUntil, stun = stunned,
			crack = now < rec.crackUntil, soak = now < rec.soakUntil, daze = dazed,
		}
		for kind, on in pairs(active) do
			local list = (on or (rec.emitters and rec.emitters[kind])) and emitters(rec, kind)
			for _, pe in list or {} do
				pe.Enabled = on
			end
		end
	end
	for _, batch in pairs(dots) do
		local who = batch.player and batch.player.Parent and batch.player or nil
		Fx:FireAllClients("hits", { element = batch.element, dot = true, hits = batch.hits, player = who })
	end
end

function Arena.start()
	local map = workspace:FindFirstChild("Map")
	local folder = map and map:FindFirstChild("Arena")
	if not folder then
		warn("[Spellsmith] the Battle Arena is missing: run studio/build_arena.luau")
		return
	end
	for _, pad in ipairs(folder:WaitForChild("Spawns"):GetChildren()) do
		if pad:GetAttribute("Spawn") then
			table.insert(spawns, pad.Position)
		end
	end
	arrival = folder:GetAttribute("Arrival")
	local screen = folder:FindFirstChild("Scoreboard")
	board = screen and screen:FindFirstChild("Screen")
	updateBoard()
	local portal = folder:FindFirstChild("ReturnPortal")
	local prompt = portal and portal:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		prompt.Triggered:Connect(function(player)
			Arena.leave(player)
		end)
	end

	local function onPlayer(player)
		-- a player who falls in the arena comes back on a spawn pad there
		player.CharacterAdded:Connect(function(char)
			local rec = records[player]
			if not rec then
				return
			end
			char:WaitForChild("HumanoidRootPart", 5)
			local hum = char:WaitForChild("Humanoid", 5)
			if hum then -- while they are down, the arena streams to them, so the new character lands on loaded ground
				hum.Died:Connect(function()
					local at = records[player] and spawnPoint()
					if typeof(at) == "CFrame" then
						pcall(player.RequestStreamAroundAsync, player, at.Position, 6)
					end
				end)
			end
			task.wait(0.1) -- after the engine has placed the new character on the spawn
			if records[player] == rec and player.Character == char then
				bind(rec, char)
				moveFar(player, char, spawnPoint())
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		busy[player] = nil
		remove(player)
	end)

	task.spawn(function()
		while true do
			task.wait(STEP)
			local ok, err = pcall(step)
			if not ok then
				warn("[Spellsmith] arena step failed:", err)
			end
		end
	end)
end

return Arena
