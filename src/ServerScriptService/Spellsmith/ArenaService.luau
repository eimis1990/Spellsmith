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
-- lobby. The pads heal (since 2026-12-13): a player standing on one gets back Config.Arena.heal's share of their health
-- a second, under green plus signs and sparkles that every client sees while it lasts.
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
local WALK = Config.WalkSpeed -- a player's own walk speed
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

-- The healing's look: plus signs (tools/vfx/heal_textures.py) and sparkles rising round the body, and a green light.
local PLUS = "rbxassetid://110879215577107"
local function healEffects(root)
	local list = {}
	local green = ColorSequence.new(Color3.fromRGB(170, 255, 170), Color3.fromRGB(60, 220, 120))
	local plus = Instance.new("ParticleEmitter")
	plus.Name = "HealPlus"
	plus.Texture = PLUS
	plus.Color = green
	plus.LightEmission = 0.7
	plus.LightInfluence = 0
	plus.Rate = 10
	plus.Lifetime = NumberRange.new(1.2, 1.8)
	plus.Speed = NumberRange.new(3, 5)
	plus.Drag = 1.2
	plus.Acceleration = Vector3.new(0, 2, 0)
	plus.SpreadAngle = Vector2.new(55, 55) -- up and out round the body, so they show past it
	plus.EmissionDirection = Enum.NormalId.Top
	plus.Shape = Enum.ParticleEmitterShape.Box
	plus.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	plus.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.18, 1.4), NumberSequenceKeypoint.new(1, 0.8) })
	plus.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.05),
		NumberSequenceKeypoint.new(0.75, 0.2), NumberSequenceKeypoint.new(1, 1) })
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Name = "HealSparkle"
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(Color3.fromRGB(220, 255, 210), Color3.fromRGB(90, 240, 140))
	sparkle.LightEmission = 1
	sparkle.LightInfluence = 0
	sparkle.Rate = 16
	sparkle.Lifetime = NumberRange.new(0.8, 1.4)
	sparkle.Speed = NumberRange.new(3, 6)
	sparkle.Drag = 1.5
	sparkle.SpreadAngle = Vector2.new(35, 35)
	sparkle.EmissionDirection = Enum.NormalId.Top
	sparkle.Shape = Enum.ParticleEmitterShape.Box
	sparkle.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Transparency = NumberSequence.new(0.1, 1)
	local light = Instance.new("PointLight")
	light.Name = "HealGlow"
	light.Color = Color3.fromRGB(110, 255, 150)
	light.Range = 8
	light.Brightness = 0.7
	light.Shadows = false
	for _, item in { plus, sparkle, light } do
		item.Enabled = false
		item.Parent = root
		table.insert(list, item)
	end
	return list
end

local function emitters(rec, kind)
	rec.emitters = rec.emitters or {}
	local list = rec.emitters[kind]
	if list then
		return list
	end
	if kind == "heal" then
		list = rec.root and healEffects(rec.root) or {}
		rec.emitters[kind] = list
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
	rec.stunFreeAt = 0 -- when they can be stunned again (a stun's end plus Config.Arena.stunImmunity)
	rec.soakUntil, rec.soakMult, rec.dazeUntil = 0, 1, 0
	for _, list in pairs(rec.emitters or {}) do
		for _, pe in list do
			pe.Enabled = false
		end
	end
	if rec.player.Parent then
		rec.player:SetAttribute("Dazed", nil)
		rec.player:SetAttribute("Stunned", nil)
	end
end

-- Holds a stunned player still, or lets them go: walk and jump at nothing, and the Stunned attribute, which their own
-- client reads to refuse casting, the teleport and levitation (SpellService refuses a stunned cast too).
local function freeze(rec, stunned, speed)
	rec.frozen = stunned
	if rec.hum and rec.hum.Parent then
		if rec.jump then
			rec.hum.JumpHeight = stunned and 0 or rec.jump.height
			rec.hum.JumpPower = stunned and 0 or rec.jump.power
		end
		rec.hum.WalkSpeed = speed
	end
	if rec.player.Parent and (rec.player:GetAttribute("Stunned") == true) ~= stunned then
		rec.player:SetAttribute("Stunned", stunned or nil)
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
		if Progression.onEvent then
			Progression.onEvent(killer, "arena", 1) -- the daily quests
		end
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
	local mult = 1
	if not raw then
		-- their item's defense, their cape's resistance to the element and their shield, which together take at most
		-- Config.Arena.maxReduction off; 0 is an ultimate's invoke, which nothing gets through
		local share = Progression.defense(rec.player, elementId)
		if share > 0 then
			share = math.max(share, 1 - SETTINGS.maxReduction)
		end
		mult = SETTINGS.damage * share
	end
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
		local arec = records[attacker]
		if arec then
			arec.combatT = now -- they are fighting: the pads do not heal them for a while (healOnPad)
		end
	end
	rec.combatT = now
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
	elseif kind == "root" then -- held nearly still, with none of a chill's frost (a ready spell's thorns)
		rec.slowFactor = now < rec.slowUntil and math.min(rec.slowFactor, status.factor) or status.factor
		rec.slowUntil = math.max(rec.slowUntil, now + ccTime)
	elseif kind == "stun" then
		-- its spell's full time (cc does not shorten it), at most stunMax; a wizard who has just been stunned cannot be
		-- stunned again until stunImmunity seconds after it ended, so stuns cannot be chained
		if now >= rec.stunFreeAt then
			rec.stunUntil = now + math.min(status.duration, SETTINGS.stunMax)
			rec.stunFreeAt = rec.stunUntil + SETTINGS.stunImmunity
			freeze(rec, true, 0) -- at once, not at the loop's next step
		end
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

-- Whether this player is stunned now: no casting, and a beam of theirs ends (SpellService).
function Arena.stunned(player)
	local rec = records[player]
	return rec ~= nil and os.clock() < rec.stunUntil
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

-- Whether a player stands on a healing pad and is hurt: then it heals them by a step's share.
local HEAL = SETTINGS.heal
local function healOnPad(rec)
	local hum, pos = rec.hum, rec.root.Position
	if hum.Health >= hum.MaxHealth or os.clock() - (rec.combatT or -math.huge) < HEAL.after then
		return false -- whole, or fresh from a fight: a pad heals only once a spell's hit is HEAL.after seconds old
	end
	for _, pad in spawns do
		if flat(pos - pad).Magnitude <= HEAL.radius and pos.Y - pad.Y > -2 and pos.Y - pad.Y < 8 then
			hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * HEAL.rate * STEP)
			return true
		end
	end
	return false
end

local function step()
	local now = os.clock()
	local dots = {} -- burn and poison ticks this step, one "hits" event per element and attacker
	for player, rec in pairs(records) do
		if rec.dead or not alive(rec) then
			continue
		end
		local healing = healOnPad(rec)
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
			freeze(rec, stunned, speed)
		end
		local dazed = now < rec.dazeUntil
		if (player:GetAttribute("Dazed") == true) ~= dazed then
			player:SetAttribute("Dazed", dazed or nil)
		end
		local active = {
			burn = rec.burn ~= nil, poison = rec.poison ~= nil, slow = now < rec.chillUntil, stun = stunned,
			crack = now < rec.crackUntil, soak = now < rec.soakUntil, daze = dazed, heal = healing,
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
