-- Validates cast requests and executes spells. One executor per behavior (Behaviors.luau) and per modifier
-- (Modifiers.luau); elements are pure data. No combination is implemented individually.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Fx = Shared:WaitForChild("Remotes"):WaitForChild("Fx")
local Config = require(Shared.Config)
local Factory = require(Shared.SpellFactory)
local CastZones = require(Shared.CastZones)
local Enemy = require(script.Parent.EnemyService)
local Progression = require(script.Parent.ProgressionService)
local Arena = require(script.Parent.ArenaService)
-- what a spell can hit: the enemies, and in the Battle Arena the players in its ring (Targets.luau)
local Targets = require(script.Targets)(Enemy, Arena)

local SpellService = {}

local worldParams = RaycastParams.new()
worldParams.FilterType = Enum.RaycastFilterType.Include
worldParams.FilterDescendantsInstances = { workspace:WaitForChild("Map") } -- spells stop on map geometry

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.RespectCanCollide = true
groundParams.FilterDescendantsInstances = { workspace.Terrain, workspace:WaitForChild("Map"):WaitForChild("Ground") }

local function floorY(x, refY, z)
	local hit = workspace:Raycast(Vector3.new(x, math.max(refY or 0, 0) + 28, z), Vector3.new(0, -56, 0), groundParams)
	return (hit and hit.Normal.Y >= 0.7) and hit.Position.Y or 0
end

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
local running = {} -- [player] = { [kind] = { persistent spells still acting, oldest first } }
local lastId = 0

local function nextId()
	lastId += 1
	return lastId
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function ground(v)
	return Vector3.new(v.X, floorY(v.X, v.Y, v.Z), v.Z)
end

---------------------------------------------------------------- impact

local ModifierExec -- built below from Modifiers.luau, with the ctx that holds impact

-- Every spell event carries the element, the ready spell's id (nil for a forged spell), the caster and the spell's
-- tier, which sets how heavy the client draws and plays it (wiki/concepts/spell-tiers.md).
local function send(kind, cast, data)
	data.element = cast.spell.ElementId
	data.spell = cast.spell.SpellId
	data.player = cast.player
	data.tier = cast.spell.tier
	Fx:FireAllClients(kind, data)
end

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
		local dmg, resisted = Targets.damage(e, spell.damage * power * cast.mult, spell.ElementId, cast.player)
		local knocked = Targets.applyStatus(e, spell.element, dmg, cast.player) -- true when its knockback pushed the target
		table.insert(hits, { model = (not e.dead) and e.model or nil, pos = at, dmg = dmg, resisted = resisted, knocked = knocked })
	end
	Fx:FireAllClients("hits", { element = spell.ElementId, hits = hits, player = cast.player, tier = spell.tier }) -- the caster, for a drain's wisp
	if cast.trains then -- a real cast, not a Test Spell: its first hit on the training dummy counts for the tutorial
		for _, e in ipairs(targets) do
			if e.def.dummy then
				cast.trains = false
				Progression.trainingHit(cast.player, e.root.Position)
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

---------------------------------------------------------------- shared by the behaviors and modifiers

local function targetPoint(origin, aim)
	local offset = flat(aim - origin)
	if offset.Magnitude > Config.MaxCastRange then
		offset = offset.Unit * Config.MaxCastRange
	end
	local tx, tz = origin.X + offset.X, origin.Z + offset.Z
	local refY = if math.abs(aim.Y) > 0.05 then aim.Y else origin.Y
	return Vector3.new(tx, floorY(tx, refY, tz), tz)
end

-- A bolt that flies straight and strikes the first target in its path (Projectile, Barrage), simulated below.
local function spawnProjectile(cast, origin, dir, speed, range, hitRadius)
	local p = { id = nextId(), cast = cast, pos = origin, dir = dir, speed = speed, left = range, radius = hitRadius }
	table.insert(projectiles, p)
	Fx:FireAllClients("projectile", { id = p.id, origin = origin, dir = dir, speed = speed, range = range, element = cast.spell.ElementId, spell = cast.spell.SpellId, player = cast.player })
end

-- Projectile simulation. The loop body only runs while projectiles exist.
RunService.Heartbeat:Connect(function(dt)
	for i = #projectiles, 1, -1 do
		local p = projectiles[i]
		local step = math.min(p.speed * dt, p.left)

		-- first target whose body the segment passes through (ponytail: 2D test, assumes a flat arena)
		local hitEnemy, hitT = nil, step
		for _, e in ipairs(Targets.list(p.cast)) do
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
			send("projectileEnd", p.cast, { id = p.id, pos = wall.Position, hit = true })
		elseif hitEnemy then
			table.remove(projectiles, i)
			send("projectileEnd", p.cast, { id = p.id, pos = p.pos + p.dir * hitT, hit = true })
			Targets.knock(hitEnemy, p.dir)
			impact(p.cast, hitEnemy.root.Position, { hitEnemy }, 1)
		else
			p.pos += p.dir * step
			p.left -= step
			if p.left <= 0 then
				table.remove(projectiles, i)
				send("projectileEnd", p.cast, { id = p.id, pos = p.pos, hit = false })
			end
		end
	end
end)

-- Ends a persistent spell once; its loop stops at its next step. `event` tells clients, with its id and, for an orb,
-- where it stopped.
local function finish(r, event)
	if r.done then
		return
	end
	r.done = true
	local index = table.find(r.list, r)
	if index then
		table.remove(r.list, index)
	end
	if event then
		send(event, r.cast, { id = r.id, pos = r.pos })
	end
end

-- Starts a persistent spell (one that keeps acting after the cast, such as a vortex or a beam), first ending the
-- caster's oldest of that kind when `max` already act. endEvent tells clients when one is cut short. Returns nil for
-- a caster who has left: removePlayer ended their spells, and a late impact (a meteor, a bolt in flight) must not
-- start another.
local function begin(cast, kind, max, endEvent)
	if not cast.player.Parent then
		return nil
	end
	local kinds = running[cast.player] or {}
	running[cast.player] = kinds
	local list = kinds[kind] or {}
	kinds[kind] = list
	if #list >= max then
		finish(list[1], list[1].endEvent)
	end
	local r = { id = nextId(), cast = cast, list = list, endEvent = endEvent }
	table.insert(list, r)
	return r
end

-- Runs one step of a persistent spell (a tick, a drop, a pulse, a wave's frame). An error in it is reported with its
-- stack, and the spell still goes on to its end and its end event.
local function guard(step)
	local ok, err = xpcall(step, debug.traceback)
	if not ok then
		warn("[Spellsmith] spell step failed: " .. tostring(err))
	end
end

local ctx = {
	impact = impact,
	targetPoint = targetPoint,
	wallHit = wallHit,
	flat = flat,
	ground = ground,
	nextId = nextId,
	spawnProjectile = spawnProjectile,
	begin = begin,
	finish = finish,
	send = send,
	guard = guard,
	Fx = Fx,
	Config = Config,
	Targets = Targets,
	Progression = Progression,
}
local BehaviorExec = require(script.Behaviors)(ctx)
ModifierExec = require(script.Modifiers)(ctx)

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
-- A tier 5 spell (an ultimate) is invoked first: for Config.UltimateInvoke seconds the caster gathers it, takes no
-- damage from enemies (the InvokeUntil attribute, read by Progression.defense) and their client stands still and plays
-- the spell's cinematic; then it is cast from where they stand. A caster who dies or respawns meanwhile loses it.
local function execute(player, spell, char, root, aim, mult, trains)
	local dir = flat(aim - root.Position)
	dir = dir.Magnitude > 0.1 and dir.Unit or flat(root.CFrame.LookVector).Unit
	local invoke = spell.tier >= 5 and Config.UltimateInvoke or nil

	Fx:FireAllClients("cast", { player = player, element = spell.ElementId, behavior = spell.BehaviorId, spell = spell.SpellId, tier = spell.tier, invoke = invoke, aim = aim })
	-- budget caps the modifier impacts (chain jumps, echoes, shards, pools, explosions) this single cast may generate,
	-- across all of its impacts; siphoned is the mana a Siphon has given back so far; root is the caster's, for the
	-- behaviors centred on them or following them (Nova, Beam)
	local cast = { player = player, root = root, spell = spell, budget = Config.MaxModifierImpacts, siphoned = 0, mult = mult, trains = trains }
	local function release()
		local origin = root.Position + dir * 2 - Vector3.new(0, 1, 0)
		BehaviorExec[spell.BehaviorId](cast, origin, dir, aim)
	end
	if not invoke then
		release()
		return
	end
	player:SetAttribute("InvokeUntil", workspace:GetServerTimeNow() + invoke + 0.15)
	task.delay(invoke, function()
		local _, now = caster(player)
		if now == root then -- the same body, still alive
			release()
		end
	end)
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
	-- the lobby outside the training ground, or the arena's safe zone; or a daze in the arena
	if not CastZones.canCast(root.Position) or Arena.dazed(player) then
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

-- Free cast of an unsaved configuration at the nearest training dummy (spellbook "Test Spell").
function SpellService.test(player, config)
	local data = Progression.get(player)
	if not data or not Factory.isValid(config) or not Progression.owns(data, config) then
		return
	end
	local char, root = caster(player)
	local item = Progression.item(data)
	local now = os.clock()
	if not char or not item or now < (data.nextTest or 0) then
		return
	end
	local dummy, distance = Enemy.nearestDummy(root.Position)
	if not dummy or distance > Config.TestRange then
		return
	end
	data.nextTest = now + 0.6
	execute(player, Factory.build(config), char, root, dummy.root.Position, item.damage)
end

-- A caster's vortexes, orbs, beams, rains and pools end when they leave.
function SpellService.removePlayer(player)
	for _, list in pairs(running[player] or {}) do
		for i = #list, 1, -1 do
			finish(list[i], list[i].endEvent)
		end
	end
	running[player] = nil
end

return SpellService
