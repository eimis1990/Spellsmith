-- Validates cast requests and executes spells. One executor per behavior (Behaviors.luau) and per modifier
-- (Modifiers.luau); elements are pure data. No combination is implemented individually.
local Players = game:GetService("Players")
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

---------------------------------------------------------------- aiming in three dimensions (since 2026-12-14)

local UP = Vector3.new(0, 1, 0)

-- The floor under an aimed spot (from 6 studs over it to 40 under), or nil.
local function floorUnder(pos)
	local hit = workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -46, 0), groundParams)
	return hit and hit.Normal.Y >= 0.5 and hit.Position.Y or nil
end

-- Where a target will be when a bolt of `speed` from `origin` reaches it, if it keeps going as it goes now: its middle,
-- moved on by its level speed for the flight's time (Config.AimLead seconds at most). Rising and falling are not led,
-- so a jump, a lift-off, a turn or a teleport after the cast still dodges. Without a speed (a beam): its middle.
local function lead(e, origin, speed)
	local c = Targets.centre(e)
	local v = flat(e.root.AssemblyLinearVelocity)
	if not speed or v.Magnitude < 2 then
		return c
	end
	local t = (c - origin).Magnitude / speed
	t = math.min((c + v * t - origin).Magnitude / speed, Config.AimLead)
	return c + v * t
end

-- The way a bolt or a beam leaves `origin`. Cast at a target (aimed.target: the enemy or wizard the caster's aim rested
-- on, a record of Targets'), it goes to the middle of its body, up or down to Config.AimPitch degrees, led for a bolt
-- of `speed`. Cast at the ground, it keeps its height over the ground (about Config.AimChest studs): level over flat
-- ground, and along a slope of up to Config.AimSlope degrees. `level` is the cast's level direction, kept where there
-- is nothing to pitch to (no floor under the aim, or an aim at the caster's feet).
local function aimDir(aimed, origin, level, aim, speed)
	local target = aimed.target
	local spot, steepest
	if target and not target.dead and target.root.Parent then
		spot, steepest = lead(target, origin, speed), math.rad(Config.AimPitch)
	else
		local floor = flat(aim - origin).Magnitude >= 6 and floorUnder(aim)
		if not floor then
			return level
		end
		-- as high over the aimed ground as it leaves over the caster's own (a bolt 2 studs, a beam 3), so over flat ground
		-- it flies level, however near the aim, and on a slope along it; from a caster in the air it comes down to about
		-- chest height over the aimed spot
		local under = workspace:Raycast(origin, Vector3.new(0, -40, 0), groundParams)
		local rise = math.clamp(under and origin.Y - under.Position.Y or Config.AimChest, 1, Config.AimChest + 1.2)
		spot, steepest = Vector3.new(aim.X, floor + rise, aim.Z), math.rad(Config.AimSlope)
	end
	local d = spot - origin
	local along = flat(d)
	if along.Magnitude < 1 then
		return level
	end
	local pitch = math.clamp(math.atan2(d.Y, along.Magnitude), -steepest, steepest)
	return along.Unit * math.cos(pitch) + UP * math.sin(pitch)
end

-- `dir` turned towards `want` (both unit) by at most `most` radians: a seeking bolt's and a swinging beam's turn.
local function swing(dir, want, most)
	local angle = math.acos(math.clamp(dir:Dot(want), -1, 1))
	if angle < 1e-3 then
		return want
	end
	local turned = dir:Lerp(want, math.min(1, most / angle))
	return turned.Magnitude > 1e-3 and turned.Unit or dir
end

---------------------------------------------------------------- impact

local ModifierExec -- built below from Modifiers.luau, with the ctx that holds impact

-- A spell's event goes to every client, or, for a private cast (one made in the endless tower, where each wizard fights
-- their own enemies: wiki/concepts/endless-tower.md), to its caster's client alone.
local function emit(cast, kind, data)
	if cast.private then
		if cast.player.Parent then
			Fx:FireClient(cast.player, kind, data)
		end
	else
		Fx:FireAllClients(kind, data)
	end
end

-- Every spell event carries the element, the ready spell's id (nil for a forged spell), the caster and the spell's
-- tier, which sets how heavy the client draws and plays it (wiki/concepts/spell-tiers.md).
local function send(kind, cast, data)
	data.element = cast.spell.ElementId
	data.spell = cast.spell.SpellId
	data.player = cast.player
	data.tier = cast.spell.tier
	emit(cast, kind, data)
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
		if spell.also then -- a ready spell's second status (SpellFactory, from Spells.luau's `also`)
			Targets.applyStatus(e, spell.also, dmg, cast.player)
		end
		table.insert(hits, { model = (not e.dead) and e.model or nil, pos = at, dmg = dmg, resisted = resisted, knocked = knocked })
	end
	emit(cast, "hits", { element = spell.ElementId, hits = hits, player = cast.player, tier = spell.tier }) -- the caster, for a drain's wisp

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

-- A bolt that flies straight (in three dimensions since 2026-12-14) and strikes the first target in its path
-- (Projectile, Barrage), simulated below. seek (optional): { homing = radians a second it turns towards the middle of
-- `target` (a record of Targets') while it flies }: a seeking bolt, which clients steer the same way.
local function spawnProjectile(cast, origin, dir, speed, range, hitRadius, seek)
	local p = { id = nextId(), cast = cast, pos = origin, dir = dir, speed = speed, left = range, radius = hitRadius,
		homing = seek and seek.homing, target = seek and seek.target }
	table.insert(projectiles, p)
	emit(cast, "projectile", { id = p.id, origin = origin, dir = dir, speed = speed, range = range, element = cast.spell.ElementId,
		spell = cast.spell.SpellId, player = cast.player, tier = cast.spell.tier,
		homing = p.target and p.homing or nil, target = p.target and p.homing and p.target.model or nil })
end

-- Projectile simulation. The loop body only runs while projectiles exist.
RunService.Heartbeat:Connect(function(dt)
	for i = #projectiles, 1, -1 do
		local p = projectiles[i]
		local step = math.min(p.speed * dt, p.left)

		if p.homing and p.target then -- a seeking bolt turns towards its target's middle
			local e = p.target
			if e.dead or not e.root.Parent then
				p.target = nil -- it flies on straight
			else
				local want = Targets.centre(e) - p.pos
				if want.Magnitude > 0.5 then
					p.dir = swing(p.dir, want.Unit, p.homing * dt)
				end
			end
		end

		-- the first target whose body the segment passes through
		local hitEnemy, hitT = nil, step
		for _, e in ipairs(Targets.list(p.cast)) do
			local t = Targets.onLine(e, p.pos, p.dir, step, p.radius)
			if t and t <= hitT then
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
			local push = flat(p.dir) -- the shove is along the ground, however steeply the bolt came
			if push.Magnitude > 0.05 then
				Targets.knock(hitEnemy, push.Unit)
			end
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
	aimDir = aimDir,
	swing = swing,
	-- whether something stops this caster's channelled spell now: a stun in the Battle Arena ends a firing beam
	interrupted = function(player)
		return Arena.stunned(player)
	end,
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

-- mult is the damage multiplier of the wand or staff in hand. (Until 2026-12-15 a real cast's hit on the training dummy
-- counted for the tutorial.)
-- A tier 5 spell (an ultimate) is invoked first: for Config.UltimateInvoke seconds the caster gathers it, takes no
-- damage from enemies (the InvokeUntil attribute, read by Progression.defense) and their client stands still and plays
-- the spell's cinematic; then it is cast from where they stand. A caster who dies or respawns meanwhile loses it.
-- model (optional): the enemy's model or the wizard's character the caster's aim rested on (under their cursor, or
-- locked): a bolt or a beam then goes to the middle of its body, wherever it stands or floats (aimDir). fixed: the
-- cast keeps the aim it was given (a Test Spell at the dummy): its beam does not swing after the caster's cursor.
local function execute(player, spell, char, root, aim, mult, model, fixed)
	local dir = flat(aim - root.Position)
	dir = dir.Magnitude > 0.1 and dir.Unit or flat(root.CFrame.LookVector).Unit
	local invoke = spell.tier >= 5 and Config.UltimateInvoke or nil

	-- A cast in the endless tower is private (since 2026-12-15): its effects go to its caster alone, and every other
	-- client gets only enough to play the wizard's casting pose (pose = true), not the spell.
	local private = player:GetAttribute("TowerStage") ~= nil
	local event = { player = player, element = spell.ElementId, behavior = spell.BehaviorId, spell = spell.SpellId, tier = spell.tier, invoke = invoke, aim = aim }
	if private then
		Fx:FireClient(player, "cast", event)
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player then
				Fx:FireClient(other, "cast", { player = player, element = spell.ElementId, behavior = spell.BehaviorId, pose = true })
			end
		end
	else
		Fx:FireAllClients("cast", event)
	end
	-- budget caps the modifier impacts (chain jumps, echoes, shards, pools, explosions) this single cast may generate,
	-- across all of its impacts; siphoned is the mana a Siphon has given back so far; root is the caster's, for the
	-- behaviors centred on them or following them (Nova, Beam); target is the one the cast was aimed at, if any
	local cast = { player = player, root = root, spell = spell, budget = Config.MaxModifierImpacts, siphoned = 0, mult = mult,
		private = private }
	cast.target = Targets.find(cast, model)
	cast.fixed = fixed == true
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

-- The client only says "slot N, aimed here" and, since 2026-12-14, which enemy or wizard its aim rested on (model, or
-- nil for the ground). Ownership, mana, cooldown and damage are all decided here.
function SpellService.cast(player, slot, aim, model)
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
	-- the lobby outside the training ground, or the arena's safe zone; or a daze or a stun in the arena
	if not CastZones.canCast(root.Position) or Arena.dazed(player) or Arena.stunned(player) then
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
	-- the item's damage, the cape's and the rebirths' (wiki/concepts/player-stats.md)
	execute(player, spell, char, root, aim, Progression.damageMult(data), model)
	Progression.funnel(player, "firstCast")
	if Progression.onEvent then
		Progression.onEvent(player, "cast", 1) -- the daily quests
	end
end

-- Where a caster aims now, sent by their client every Config.AimRate seconds while a beam of theirs fires (the Aim
-- remote, since 2026-12-14): the beam swings after it (Exec.Beam). model: the enemy or wizard the aim rests on, or nil.
function SpellService.aim(player, aim, model)
	local beams = running[player] and running[player].Beam
	if not beams or not validAim(aim) then
		return
	end
	for _, beam in ipairs(beams) do
		if not beam.cast.fixed then -- a Test Spell's beam stays on the dummy, wherever the cursor is (on the forge's button)
			beam.aim = aim
			beam.target = Targets.find(beam.cast, model)
		end
	end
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
	execute(player, Factory.build(config), char, root, dummy.root.Position, Progression.damageMult(data), dummy.model, true)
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
