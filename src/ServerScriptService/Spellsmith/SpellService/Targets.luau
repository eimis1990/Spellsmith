-- What a spell can hit: the enemies, and in the Battle Arena the other players in its ring (wiki/concepts/battle-arena.md).
-- The behaviors and modifiers ask here, never EnemyService directly, so every spell works on both. A player target is
-- ArenaService's record for them (fighter = true): their root, def.radius, model (the character) and dead, as an
-- enemy record has; its hits, statuses, pushes and pulls go to ArenaService.
return function(Enemy, Arena)
	local Targets = {}

	-- Everything this caster's spell could hit: the enemies, then the players it can fight.
	function Targets.list(cast)
		local fighters = Arena.fighters(cast.player)
		if #fighters == 0 then
			return Enemy.list
		end
		local all = table.clone(Enemy.list)
		table.move(fighters, 1, #fighters, #all + 1, all)
		return all
	end

	-- Targets whose body overlaps the circle, nearest first, at most cap. 2D like EnemyService.inRadius, but a player
	-- more than 10 studs above or below the spot is out of it (the arena has a stage and plateaus).
	function Targets.inRadius(cast, pos, radius, cap, exclude)
		local fighters = Arena.fighters(cast.player)
		if #fighters == 0 then
			return Enemy.inRadius(pos, radius, cap, exclude)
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
		for _, e in ipairs(Enemy.inRadius(pos, radius, nil, exclude)) do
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
