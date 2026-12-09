-- One executor per modifier that acts after an impact. SpellService (init.luau) builds them with its shared pieces in
-- ctx and runs the spell's after each primary impact, with the impact's spot, its targets, its power and where the
-- first target stood. What a modifier hits is a secondary impact, which never triggers a modifier again, and each such
-- impact spends one of the cast's budget (Config.MaxModifierImpacts). Numbers are read from cast.spell.modifier, which
-- already holds a ready spell's overrides. Rapid and Overcharge are data only (SpellFactory).
return function(ctx)
	local Fx, Config, Enemy, Progression, impact, send = ctx.Fx, ctx.Config, ctx.Enemy, ctx.Progression, ctx.impact, ctx.send
	local Exec = {}

	-- Chain: from the first enemy hit, jump to nearby enemies this impact did not already hit.
	Exec.Chain = function(cast, _, targets, power, firstPos)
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

	-- Echo: repeat the impact at the same spot after a short delay, over the behavior's own area: a rain's one drop.
	Exec.Echo = function(cast, pos, _, power)
		if cast.budget <= 0 then
			return
		end
		cast.budget -= 1
		local mod = cast.spell.modifier
		local behavior = cast.spell.behavior
		local radius = behavior.dropRadius or behavior.radius or mod.radius
		local center = ctx.ground(pos)
		task.delay(mod.delay, function()
			Fx:FireAllClients("burst", { pos = center, radius = radius, element = cast.spell.ElementId, echo = true })
			impact(cast, center, Enemy.inRadius(center, radius, Config.MaxBurstTargets), power * mod.power, true)
		end)
	end

	-- Shards: the hit sprays shards along the ground, each striking a nearby enemy the impact did not hit. The spray is
	-- sent even when no enemy is near, so it can be drawn; points are the enemies struck.
	Exec.Shards = function(cast, pos, targets, power)
		local mod = cast.spell.modifier
		local count = math.min(mod.count, cast.budget)
		if count <= 0 then
			return
		end
		local exclude = {}
		for _, e in ipairs(targets) do
			exclude[e] = true
		end
		local struck = Enemy.inRadius(pos, mod.range, count, exclude)
		cast.budget -= #struck
		local points = {}
		for i, e in ipairs(struck) do
			points[i] = e.root.Position
		end
		send("shards", cast, { from = ctx.ground(pos), points = points })
		impact(cast, pos, struck, power * mod.power, true)
	end

	-- Siphon: every enemy a primary impact hits gives the caster mana back, up to maxMana a cast.
	Exec.Siphon = function(cast, pos, targets)
		local mod = cast.spell.modifier
		local amount = math.min(mod.mana * #targets, mod.maxMana - cast.siphoned)
		if amount <= 0 then
			return
		end
		cast.siphoned += amount
		Progression.gainMana(cast.player, amount)
		send("siphon", cast, { from = pos, amount = amount })
	end

	-- Gravity: the enemies around the impact that can be moved are dragged to it.
	Exec.Gravity = function(cast, pos)
		local mod = cast.spell.modifier
		local center = ctx.ground(pos)
		send("gravity", cast, { pos = center, radius = mod.radius })
		for _, e in ipairs(Enemy.inRadius(center, mod.radius)) do
			Enemy.pull(e, center, mod.time)
		end
	end

	-- Lingering: a pool of the element stays where the impact landed and hurts what stands in it every tick. A pool
	-- spends one of the budget, however many ticks it lands; a caster keeps Config.MaxPoolsPerPlayer at most.
	Exec.Lingering = function(cast, pos, _, power)
		if cast.budget <= 0 then
			return
		end
		local mod = cast.spell.modifier
		local pool = ctx.begin(cast, "Pool", Config.MaxPoolsPerPlayer, "poolEnd")
		if not pool then
			return -- the caster has left
		end
		cast.budget -= 1
		local center = ctx.ground(pos)
		send("pool", cast, { id = pool.id, pos = center, radius = mod.radius, duration = mod.duration })
		task.spawn(function()
			local start = os.clock()
			for i = 1, math.floor(mod.duration / mod.tick + 1e-6) do
				task.wait(start + i * mod.tick - os.clock())
				if pool.done then
					return -- a newer pool or the caster leaving ended it, with its poolEnd
				end
				ctx.guard(function()
					impact(cast, center, Enemy.inRadius(center, mod.radius, Config.MaxBurstTargets), power * mod.power, true)
				end)
			end
			ctx.finish(pool, "poolEnd")
		end)
	end

	-- Volatile: every enemy this impact killed explodes where it fell. The explosions' own kills do not explode.
	Exec.Volatile = function(cast, _, targets, power)
		local mod = cast.spell.modifier
		local killed = {} -- first, so an explosion that kills another target cannot make it explode too
		for _, e in ipairs(targets) do
			if e.dead then
				table.insert(killed, e)
			end
		end
		for _, e in ipairs(killed) do
			if cast.budget <= 0 then
				return
			end
			cast.budget -= 1
			local center = ctx.ground(e.root.Position)
			send("burst", cast, { pos = center, radius = mod.radius, volatile = true })
			impact(cast, center, Enemy.inRadius(center, mod.radius, Config.MaxBurstTargets), power * mod.power, true)
		end
	end

	return Exec
end
