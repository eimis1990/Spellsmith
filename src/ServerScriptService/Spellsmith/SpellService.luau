-- Validates cast requests and executes spells. One executor per behavior and per modifier;
-- elements are pure data. No combination is implemented individually.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Fx = Shared:WaitForChild("Remotes"):WaitForChild("Fx")
local Config = require(Shared.Config)
local Factory = require(Shared.SpellFactory)
local CastZones = require(Shared.CastZones)
local Enemy = require(script.Parent.EnemyService)
local Progression = require(script.Parent.ProgressionService)

local SpellService = {}

local worldParams = RaycastParams.new()
worldParams.FilterType = Enum.RaycastFilterType.Include
worldParams.FilterDescendantsInstances = { workspace:WaitForChild("Map") } -- spells stop on map geometry

-- The map geometry a segment hits first. Parts marked SpellsPass (the training ground's fence, studio/build_map.luau)
-- let spells through: the ray goes on from just inside the part, which it then no longer sees.
local function wallHit(from, delta)
	for _ = 1, 8 do -- a ray across the yard meets at most a rail, a post and a rail at each side
		local hit = workspace:Raycast(from, delta, worldParams)
		if not (hit and hit.Instance:GetAttribute("SpellsPass")) then
			return hit
		end
		local rest = delta.Magnitude - (hit.Position - from).Magnitude - 0.05
		if rest <= 0 then
			return nil
		end
		from = hit.Position + delta.Unit * 0.05
		delta = delta.Unit * rest
	end
	return nil
end

local projectiles = {} -- active server-side projectiles
local vortexes = {} -- [player] = { active vortex records }
local nextId = 0

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function ground(v)
	return Vector3.new(v.X, 0, v.Z)
end

---------------------------------------------------------------- impact + modifiers

local ModifierExec = {}

-- The one damage primitive every behavior funnels through.
-- `secondary` marks modifier-generated impacts so they can never trigger modifiers again.
local function impact(cast, pos, targets, power, secondary)
	if #targets == 0 then
		return
	end
	local spell = cast.spell
	local firstPos = targets[1].root.Position
	local hits = {}
	for _, e in ipairs(targets) do
		local at = e.root.Position
		local dmg, resisted = Enemy.damage(e, spell.damage * power * cast.mult, spell.ElementId, cast.player)
		Enemy.applyStatus(e, spell.element, dmg, cast.player)
		table.insert(hits, { model = (not e.dead) and e.model or nil, pos = at, dmg = dmg, resisted = resisted })
	end
	Fx:FireAllClients("hits", { element = spell.ElementId, hits = hits })
	if cast.trains then -- a real cast, not a Test Spell: its first hit on the training dummy counts for the tutorial
		for _, e in ipairs(targets) do
			if e.def.dummy then
				cast.trains = false
				Progression.trainingHit(cast.player)
				break
			end
		end
	end

	if not secondary then
		local exec = ModifierExec[spell.ModifierId]
		if exec then
			exec(cast, pos, targets, power, firstPos)
		end
	end
end

-- Chain: from the first enemy hit, jump to nearby enemies this impact did not already hit.
ModifierExec.Chain = function(cast, _, targets, power, firstPos)
	local mod = cast.spell.modifier
	local count = math.min(mod.jumps, cast.budget)
	if count <= 0 then
		return
	end
	local exclude = {}
	for _, e in ipairs(targets) do
		exclude[e] = true
	end
	local jumps = Enemy.inRadius(firstPos, mod.range, count, exclude)
	if #jumps == 0 then
		return
	end
	cast.budget -= #jumps
	local points = { firstPos }
	for _, e in ipairs(jumps) do
		table.insert(points, e.root.Position)
	end
	Fx:FireAllClients("chain", { element = cast.spell.ElementId, points = points })
	impact(cast, firstPos, jumps, power * mod.power, true)
end

-- Echo: repeat the impact at the same spot after a short delay.
ModifierExec.Echo = function(cast, pos, _, power)
	if cast.budget <= 0 then
		return
	end
	cast.budget -= 1
	local mod = cast.spell.modifier
	local radius = cast.spell.behavior.radius or mod.radius
	local center = ground(pos)
	task.delay(mod.delay, function()
		Fx:FireAllClients("burst", { pos = center, radius = radius, element = cast.spell.ElementId, echo = true })
		impact(cast, center, Enemy.inRadius(center, radius, Config.MaxBurstTargets), power * mod.power, true)
	end)
end

---------------------------------------------------------------- behaviors

local BehaviorExec = {}

local function targetPoint(origin, aim)
	local offset = flat(aim - origin)
	if offset.Magnitude > Config.MaxCastRange then
		offset = offset.Unit * Config.MaxCastRange
	end
	return Vector3.new(origin.X + offset.X, 0, origin.Z + offset.Z)
end

BehaviorExec.Projectile = function(cast, origin, dir)
	local behavior = cast.spell.behavior
	nextId += 1
	local p = {
		id = nextId,
		cast = cast,
		pos = origin,
		dir = dir,
		speed = behavior.speed * cast.spell.element.speedMult,
		left = behavior.range,
		radius = behavior.hitRadius,
	}
	table.insert(projectiles, p)
	Fx:FireAllClients("projectile", { id = p.id, origin = origin, dir = dir, speed = p.speed, range = p.left, element = cast.spell.ElementId, player = cast.player })
end

BehaviorExec.Burst = function(cast, origin, _, aim)
	local behavior = cast.spell.behavior
	local pos = targetPoint(origin, aim)
	Fx:FireAllClients("burst", { pos = pos, radius = behavior.radius, element = cast.spell.ElementId })
	impact(cast, pos, Enemy.inRadius(pos, behavior.radius, Config.MaxBurstTargets), 1)
end

BehaviorExec.Vortex = function(cast, origin, _, aim)
	local behavior = cast.spell.behavior
	local player = cast.player
	local pos = targetPoint(origin, aim)

	local active = vortexes[player]
	if not active then
		active = {}
		vortexes[player] = active
	end
	if #active >= Config.MaxVortexPerPlayer then
		local oldest = table.remove(active, 1)
		oldest.cancelled = true
		Fx:FireAllClients("vortexEnd", { id = oldest.id })
	end

	nextId += 1
	local vortex = { id = nextId }
	table.insert(active, vortex)
	Fx:FireAllClients("vortex", { id = vortex.id, pos = pos, radius = behavior.radius, duration = behavior.duration, tick = behavior.tick, element = cast.spell.ElementId })

	task.spawn(function()
		for _ = 1, math.floor(behavior.duration / behavior.tick) do
			if vortex.cancelled or not player.Parent then
				break
			end
			local targets = Enemy.inRadius(pos, behavior.radius, Config.MaxVortexTargets)
			for _, e in ipairs(targets) do
				Enemy.pull(e, pos, behavior.tick + 0.25)
			end
			impact(cast, pos, targets, 1)
			task.wait(behavior.tick)
		end
		local index = table.find(active, vortex)
		if index then
			table.remove(active, index)
		end
	end)
end

-- Projectile simulation. The loop body only runs while projectiles exist.
RunService.Heartbeat:Connect(function(dt)
	for i = #projectiles, 1, -1 do
		local p = projectiles[i]
		local step = math.min(p.speed * dt, p.left)
		local elementId = p.cast.spell.ElementId

		-- first enemy whose body the segment passes through (ponytail: 2D test, assumes a flat arena)
		local hitEnemy, hitT = nil, step
		for _, e in ipairs(Enemy.list) do
			local rel = e.root.Position - p.pos
			local t = math.clamp(rel.X * p.dir.X + rel.Z * p.dir.Z, 0, step)
			local dx, dz = rel.X - p.dir.X * t, rel.Z - p.dir.Z * t
			local reach = e.def.radius + p.radius
			if dx * dx + dz * dz <= reach * reach and t <= hitT then
				hitEnemy, hitT = e, t
			end
		end

		local wall = wallHit(p.pos, p.dir * step)
		if wall and (wall.Position - p.pos).Magnitude < hitT then
			table.remove(projectiles, i)
			Fx:FireAllClients("projectileEnd", { id = p.id, pos = wall.Position, element = elementId, hit = true })
		elseif hitEnemy then
			table.remove(projectiles, i)
			Fx:FireAllClients("projectileEnd", { id = p.id, pos = p.pos + p.dir * hitT, element = elementId, hit = true })
			Enemy.knock(hitEnemy, p.dir)
			impact(p.cast, hitEnemy.root.Position, { hitEnemy }, 1)
		else
			p.pos += p.dir * step
			p.left -= step
			if p.left <= 0 then
				table.remove(projectiles, i)
				Fx:FireAllClients("projectileEnd", { id = p.id, pos = p.pos, element = elementId, hit = false })
			end
		end
	end
end)

---------------------------------------------------------------- casting

local function caster(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return char, root
	end
	return nil, nil
end

local function validAim(aim)
	return typeof(aim) == "Vector3" and aim.X == aim.X and aim.Y == aim.Y and aim.Z == aim.Z and aim.Magnitude < 1e5
end

-- mult is the damage multiplier of the wand or staff in hand; trains marks a real cast, whose hit on the training
-- dummy counts for the tutorial.
local function execute(player, spell, char, root, aim, mult, trains)
	local dir = flat(aim - root.Position)
	dir = dir.Magnitude > 0.1 and dir.Unit or flat(root.CFrame.LookVector).Unit
	local origin = root.Position + dir * 2 - Vector3.new(0, 1, 0)

	Fx:FireAllClients("cast", { player = player, element = spell.ElementId, behavior = spell.BehaviorId })
	-- budget caps how many chain jumps / echoes this single cast may generate
	local cast = { player = player, spell = spell, budget = Config.MaxModifierImpacts, mult = mult, trains = trains }
	BehaviorExec[spell.BehaviorId](cast, origin, dir, aim)
end

-- The client only says "slot N, aimed here". Ownership, mana, cooldown and damage are all decided here.
function SpellService.cast(player, slot, aim)
	local data = Progression.get(player)
	if not data or type(slot) ~= "number" or not validAim(aim) then
		return
	end
	local char, root = caster(player)
	local item, record = Progression.item(data) -- the wand or staff in hand holds the spells
	local config = item and record.spells[slot]
	if not char or not config or not Progression.owns(data, config) then
		return
	end
	local now = os.clock()
	if not CastZones.canCast(root.Position) then -- the lobby, outside the training ground
		Progression.syncMana(player, data, now) -- undoes the mana the client spent in advance
		return
	end

	local spell = Factory.build(config)
	local cooldowns = Progression.cooldowns(data, item.id)
	if now < (cooldowns[slot] or 0) - 0.1 then -- small leeway for network jitter
		return
	end
	local mana = Progression.mana(data, now)
	if mana < spell.mana - 2 then
		Progression.syncMana(player, data, now)
		return
	end

	data.mana = math.max(0, mana - spell.mana)
	data.manaT = now
	cooldowns[slot] = now + Config.cooldown(spell, item)
	Progression.syncMana(player, data, now)
	execute(player, spell, char, root, aim, item.damage, true)
end

-- Free cast of an unsaved configuration at the training dummy (spellbook "Test Spell").
function SpellService.test(player, config)
	local data = Progression.get(player)
	local dummy = Enemy.dummy
	if not data or not dummy or not Factory.isValid(config) or not Progression.owns(data, config) then
		return
	end
	local char, root = caster(player)
	local item = Progression.item(data)
	local now = os.clock()
	if not char or not item or now < (data.nextTest or 0) then
		return
	end
	if (root.Position - dummy.root.Position).Magnitude > Config.TestRange then
		return
	end
	data.nextTest = now + 0.6
	execute(player, Factory.build(config), char, root, dummy.root.Position, item.damage)
end

function SpellService.removePlayer(player)
	local active = vortexes[player]
	if active then
		for _, vortex in ipairs(active) do
			vortex.cancelled = true
			Fx:FireAllClients("vortexEnd", { id = vortex.id })
		end
		vortexes[player] = nil
	end
end

return SpellService
