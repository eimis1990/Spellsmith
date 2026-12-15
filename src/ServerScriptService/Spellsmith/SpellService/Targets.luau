-- What a spell can hit: the enemies, and in the Battle Arena the other players in its ring (wiki/concepts/battle-arena.md).
-- The behaviors and modifiers ask here, never EnemyService directly, so every spell works on both. A player target is
-- ArenaService's record for them (fighter = true): their root, def.radius, model (the character) and dead, as an
-- enemy record has; its hits, statuses, pushes and pulls go to ArenaService.
return function(Enemy, Arena)
	local Targets = {}

	-- Everything this caster's spell could hit: the enemies they may fight (the shared ones and their own tower enemies:
	-- another wizard's are not there for them), then the players they can fight.
	function Targets.list(cast)
		local fighters = Arena.fighters(cast.player)
		local enemies = Enemy.targets(cast.player.UserId)
		if #fighters == 0 then
			return enemies
		end
		local all = table.clone(enemies)
		table.move(fighters, 1, #fighters, #all + 1, all)
		return all
	end

	-- Targets whose body overlaps the circle, nearest first, at most cap. 2D like EnemyService.inRadius, but a player
	-- more than 10 studs above or below the spot is out of it (the arena has a stage and plateaus).
	function Targets.inRadius(cast, pos, radius, cap, exclude)
		local fighters = Arena.fighters(cast.player)
		if #fighters == 0 then
			return Enemy.inRadius(pos, radius, cap, exclude, cast.player.UserId)
		end
		local found = {}
		local function consider(e)
			local p = e.root.Position
			local dx, dz = p.X - pos.X, p.Z - pos.Z
			local reach = radius + e.def.radius
			local d2 = dx * dx + dz * dz
			if d2 <= reach * reach and not (e.fighter and math.abs(p.Y - pos.Y) > 10 + radius) then
				table.insert(found, { e = e, d2 = d2 })
			end
		end
		for _, e in ipairs(Enemy.inRadius(pos, radius, nil, exclude, cast.player.UserId)) do
			consider(e)
		end
		for _, rec in ipairs(fighters) do
			if not (exclude and exclude[rec]) then
				consider(rec)
			end
		end
		table.sort(found, function(a, b)
			return a.d2 < b.d2
		end)
		local out = {}
		for i = 1, math.min(#found, cap or #found) do
			out[i] = found[i].e
		end
		return out
	end

	-- The middle of a target's body, where a bolt or a beam cast at it goes: its root, raised for a flyer, whose body
	-- hangs over the root that walks the ground (EnemyService's AimLift).
	function Targets.centre(e)
		local fly = e.def.fly
		return if fly then e.root.Position + Vector3.new(0, fly + 1.5, 0) else e.root.Position
	end

	-- Half the height of a target's body for the bolts' and beams' tests: a wizard's, or an enemy's root (sized to its
	-- body) and a little more, so a level bolt still meets a low slime and a tall golem as it always did.
	function Targets.halfHeight(e)
		if e.fighter then
			return 2.6
		end
		local size = e.def.size
		return math.max(size and size.Y / 2 or 0, e.def.radius) + 1.5
	end

	-- The target a cast was aimed at: the enemy or wizard whose model the caster's client named (the one under their
	-- cursor, or locked), if this caster's spells can hit it now.
	function Targets.find(cast, model)
		if typeof(model) ~= "Instance" then
			return nil
		end
		for _, e in ipairs(Targets.list(cast)) do
			if e.model == model and not e.dead then
				return e
			end
		end
		return nil
	end

	-- How far along a straight flight (from `from` along the unit `dir`, `length` studs) a bolt or ray of half-width
	-- `radius`, growing by `flare` a stud (a cone), meets the target's body, or nil. The body is an upright cylinder:
	-- def.radius round its middle, halfHeight up and down. Since 2026-12-14 in three dimensions: a bolt that flies under
	-- a floating wizard, or over a ducking slime's head, misses.
	function Targets.onLine(e, from, dir, length, radius, flare)
		local c = Targets.centre(e)
		local rel = c - from
		local t = math.clamp(rel:Dot(dir), 0, length)
		local reach = radius + (flare or 0) * t
		local dx, dz = rel.X - dir.X * t, rel.Z - dir.Z * t
		local side = e.def.radius + reach
		if dx * dx + dz * dz > side * side then
			return nil
		end
		if math.abs(rel.Y - dir.Y * t) > Targets.halfHeight(e) + reach then
			return nil
		end
		return t
	end

	function Targets.damage(e, amount, elementId, player)
		if e.fighter then
			return Arena.damage(e, amount, elementId, player)
		end
		return Enemy.damage(e, amount, elementId, player)
	end

	function Targets.applyStatus(e, element, hitDamage, player)
		if e.fighter then
			return Arena.applyStatus(e, element, hitDamage, player)
		end
		return Enemy.applyStatus(e, element, hitDamage, player)
	end

	function Targets.knock(e, dir, distance)
		if e.fighter then
			return Arena.knock(e, dir, distance)
		end
		return Enemy.knock(e, dir, distance)
	end

	function Targets.pull(e, pos, duration)
		if e.fighter then
			return Arena.pull(e, pos, duration)
		end
		return Enemy.pull(e, pos, duration)
	end

	return Targets
end
