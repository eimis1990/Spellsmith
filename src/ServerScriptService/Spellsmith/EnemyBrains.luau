-- The minds of Mission 2's enemies (wiki/entities/mission-2-enemies.md): how each one moves and which of its attacks
-- it picks. Every attack is shown before it lands, on the ground under it (a circle or a line that fills), and is
-- decided and dealt here on the server; the clients only draw it. EnemyService calls a brain each AI step while the
-- enemy has a target and is free to act, and passes the helpers it shares (ctx).
--
-- ctx: moveToward(e, pos, speed, now), stop(e), face(e, pos), action(e, name, windup),
--      circle(pos, radius, delay, damage, source), line(from, to, width, delay, damage, source, kind),
--      shot(e, kind, to, windup, flight, radius, damage, onLand), hazard(pos, radius, seconds, tick, source, kind),
--      charge(e, to, width, damage, push), blink(e, to), heal(e, ally, share), summon(e, kind, count, ring),
--      wounded(e, range), groundAt(pos), fx(name, data), clear(e, to)
return function(ctx)
	local Brains = {}

	local function flat(v)
		return Vector3.new(v.X, 0, v.Z)
	end

	local function unit(v)
		v = flat(v)
		return v.Magnitude > 1e-3 and v.Unit or Vector3.new(0, 0, -1)
	end

	local function turn(v, angle)
		local c, s = math.cos(angle), math.sin(angle)
		return Vector3.new(v.X * c - v.Z * s, 0, v.X * s + v.Z * c)
	end

	local function ready(e, now)
		return now >= e.nextAttack and now >= e.dazeUntil
	end

	-- Holds a distance band: closes in beyond far, backs off inside near (not out of its territory), else waits.
	local function keepBand(e, target, dist, near, far, speed, now)
		local here = e.root.Position
		if dist > far then
			ctx.moveToward(e, target.pos, speed, now)
		elseif dist < near and flat(here - e.home).Magnitude < e.aggro * 0.8 then
			ctx.moveToward(e, here + unit(here - target.pos) * 8, speed, now)
		else
			ctx.stop(e)
			ctx.face(e, target.pos)
		end
	end

	------------------------------------------------------------------ Venom Spitter
	-- Hops about at range. Venom Glob: lobs a glob at the player's feet that leaves a poison puddle (4 s). Toxic
	-- Spray: up close, three quicker globs in a fan. It hops back from a player who comes too near.
	function Brains.VenomSpitter(e, target, dist, _targets, now, speed)
		local def = e.def
		if ready(e, now) and dist <= def.attackRange then
			ctx.stop(e)
			ctx.face(e, target.pos)
			e.nextAttack = now + def.attackCd
			if dist < 12 then
				ctx.action(e, "Spray", 0.5)
				local dir = unit(target.pos - e.root.Position)
				for i = -1, 1 do
					local at = e.root.Position + turn(dir, i * 0.45) * math.clamp(dist + 1, 7, 11)
					ctx.shot(e, "venomSmall", at, 0.5, 0.35, 4, def.spray)
				end
				e.busyUntil = now + 1
			else
				ctx.action(e, "Spit", 0.65)
				local spot = target.pos
				ctx.shot(e, "venom", spot, 0.65, 0.7, 5, def.glob, function(landed)
					ctx.hazard(landed, 5, 4, def.puddle, e, "venom")
				end)
				e.busyUntil = now + 1.1
			end
			return
		end
		keepBand(e, target, dist, def.keepAway, def.attackRange * 0.75, speed, now)
	end

	------------------------------------------------------------------ Spore Shaman
	-- Keeps its distance and supports. Spore Burst: three spore orbs from its staff onto the player and beside them.
	-- Fungal Bloom: every third cast, a wide ring under the player that bursts after 1.5 s. Mend: heals a hurt ally
	-- nearby by a third. Blink: a player who comes within 7 studs sees it vanish in spores and reappear further off.
	function Brains.SporeShaman(e, target, dist, _targets, now, speed)
		local def = e.def
		local here = e.root.Position
		if dist < 7 and now >= (e.nextBlink or 0) then
			e.nextBlink = now + 7
			local away = unit(here - target.pos)
			for _, a in { 0, 0.7, -0.7, 1.4, -1.4 } do
				local to = here + turn(away, a) * 15
				if flat(to - e.home).Magnitude <= e.aggro and ctx.clear(e, to) then
					ctx.action(e, "Blink", 0.35)
					ctx.blink(e, to)
					e.busyUntil = now + 0.6
					return
				end
			end
		end
		if ready(e, now) and dist <= def.attackRange then
			ctx.stop(e)
			ctx.face(e, target.pos)
			e.nextAttack = now + def.attackCd
			e.casts = (e.casts or 0) + 1
			local ally = now >= (e.nextMend or 0) and ctx.wounded(e, 34)
			if ally then
				e.nextMend = now + 9
				ctx.action(e, "Mend", 0.8)
				ctx.heal(e, ally, def.mend, 0.8)
				e.busyUntil = now + 1.1
			elseif e.casts % 3 == 0 then
				ctx.action(e, "Bloom", 1)
				ctx.circle(target.pos, 8, 1.5, def.bloom, e, "bloom")
				e.busyUntil = now + 1.3
			else
				ctx.action(e, "Burst", 0.7)
				local side = turn(unit(target.pos - here), math.pi / 2)
				ctx.shot(e, "spore", target.pos, 0.7, 0.8, 5, def.burst)
				ctx.shot(e, "spore", target.pos + side * 6, 0.8, 0.8, 4, def.burst)
				ctx.shot(e, "spore", target.pos - side * 6, 0.9, 0.8, 4, def.burst)
				e.busyUntil = now + 1.1
			end
			return
		end
		keepBand(e, target, dist, def.keepAway, def.attackRange * 0.8, speed, now)
	end

	------------------------------------------------------------------ Mire Brute
	-- Heavy and slow. Ground Slam: both fists raised and brought down, a wide circle round itself. Mire Charge: at
	-- middle range it lowers its head and rushes down a line, knocking players aside. Boulder Toss: far off, it tears up
	-- a rock and throws it at the player.
	function Brains.MireBrute(e, target, dist, _targets, now, speed)
		local def = e.def
		local here = e.root.Position
		-- the charge keeps its own cooldown, so a player keeping their distance meets it between the other attacks
		if dist > 12 and dist <= 28 and now >= (e.nextCharge or 0) and now >= e.dazeUntil then
			e.nextCharge = now + 8 -- tried again in 8 s even when there was no room to run
			ctx.stop(e)
			ctx.face(e, target.pos)
			if ctx.charge(e, here + unit(target.pos - here) * (dist + 6), 7, def.rush, 12) then
				e.nextAttack = math.max(e.nextAttack, now + 2)
				return
			end
		end
		if ready(e, now) then
			if dist <= 9.5 then
				ctx.stop(e)
				ctx.face(e, target.pos)
				ctx.action(e, "Slam", 1)
				ctx.circle(here, 11, 1, def.smash, e, "slam")
				e.nextAttack = now + def.attackCd
				e.busyUntil = now + 1.5
				return
			end
			if dist > 16 and dist <= 46 then -- nearer than that it walks in to slam
				ctx.stop(e)
				ctx.face(e, target.pos)
				ctx.action(e, "Toss", 0.9)
				ctx.shot(e, "boulder", target.pos, 0.9, 0.85, 6, def.boulder)
				e.nextAttack = now + def.attackCd
				e.busyUntil = now + 1.4
				return
			end
		end
		if dist > 8 then
			ctx.moveToward(e, target.pos, speed, now)
		else
			ctx.stop(e)
			ctx.face(e, target.pos)
		end
	end

	------------------------------------------------------------------ Mycelium Overlord
	-- The boss of the sanctum. A cycle of four: Spore Rain (pods fall on every player and around them), Root Eruption
	-- (three lines of roots burst from the ground towards the player), Claw Sweep when a player is close (a wide arc in
	-- front of it), Summon (two Venom Spitters, at most four at once). Below half health it roars, calls two Spore
	-- Shamans, attacks a quarter faster and adds Mycelium Nova: a huge ring round itself, 1.8 s to get clear.
	function Brains.MyceliumOverlord(e, target, dist, targets, now, speed)
		local def = e.def
		local here = e.root.Position
		if not e.enraged and e.hp <= def.hp * 0.5 then
			e.enraged = true
			ctx.stop(e)
			ctx.action(e, "Roar", 1.6)
			ctx.fx("enemyRoar", { pos = here, model = e.model })
			ctx.summon(e, "SporeShaman", 2, 16)
			e.busyUntil = now + 2
			e.nextAttack = now + 2.6
			return
		end
		if ready(e, now) then
			ctx.stop(e)
			ctx.face(e, target.pos)
			e.nextAttack = now + def.attackCd * (e.enraged and 0.75 or 1)
			e.phase = e.phase % (e.enraged and 5 or 4) + 1
			local step = e.phase
			if dist <= 13 and step ~= 5 and (step == 1 or math.random() < 0.5) then
				ctx.action(e, "Sweep", 1.1)
				ctx.circle(here + unit(target.pos - here) * 8, 12, 1.1, def.sweep, e, "slam")
				e.busyUntil = now + 1.6
			elseif step == 1 or step == 3 then
				ctx.action(e, "Rain", 1.2)
				for _, t in ipairs(targets) do
					ctx.circle(t.pos, 7, 1.4, def.rain, e, "sporefall")
					for _ = 1, 2 do
						ctx.circle(t.pos + Vector3.new(math.random(-15, 15), 0, math.random(-15, 15)), 6, 1.7, def.rain, e, "sporefall")
					end
				end
				e.busyUntil = now + 1.3
			elseif step == 2 then
				ctx.action(e, "Roots", 1)
				local dir = unit(target.pos - here)
				for i = -1, 1 do
					local d = turn(dir, i * 0.42)
					ctx.line(here + d * 4, here + d * 50, 6, 1.3 + math.abs(i) * 0.15, def.roots, e, "roots")
				end
				e.busyUntil = now + 1.6
			elseif step == 4 and e.minions < 4 then
				ctx.action(e, "Summon", 1)
				ctx.summon(e, "VenomSpitter", 2, 13)
				e.busyUntil = now + 1.2
			elseif step == 5 then -- below half health only
				ctx.action(e, "Nova", 1.8)
				ctx.circle(here, 26, 1.8, def.nova, e, "nova")
				e.busyUntil = now + 2.3
			else -- four minions already: rain instead
				ctx.action(e, "Rain", 1.2)
				for _, t in ipairs(targets) do
					ctx.circle(t.pos, 7, 1.4, def.rain, e, "sporefall")
				end
				e.busyUntil = now + 1.3
			end
			return
		end
		if dist > def.attackRange then
			ctx.moveToward(e, target.pos, speed, now)
		else
			ctx.stop(e)
			ctx.face(e, target.pos)
		end
	end

	return Brains
end
