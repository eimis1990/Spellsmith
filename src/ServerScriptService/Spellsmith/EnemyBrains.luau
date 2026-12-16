-- The minds of Mission 2's and Mission 3's enemies and the endless tower's (wiki/entities/mission-2-enemies.md,
-- wiki/entities/mission-3-enemies.md, wiki/entities/tower-enemies.md): how each one moves and which of its attacks it
-- picks. Every attack is shown before it lands, on the ground under it (a circle or a line that fills), and is
-- decided and dealt here on the server; the clients only draw it. EnemyService calls a brain each AI step while the
-- enemy has a target and is free to act, and passes the helpers it shares (ctx).
--
-- ctx: moveToward(e, pos, speed, now), stop(e), face(e, pos), action(e, name, windup),
--      circle(pos, radius, delay, damage, source, kind, onHit), line(from, to, width, delay, damage, source, kind, onHit),
--      shot(e, kind, to, windup, flight, radius, damage, onLand(at, hit)), hazard(pos, radius, seconds, tick, source, kind),
--      charge(e, to, width, damage, push, actionName, lineKind), blink(e, to), heal(e, ally, share),
--      summon(e, kind, count, ring), wounded(e, range), groundAt(pos), fx(e, name, data) (to its owner alone when it has one), clear(e, to),
--      cloud(pos, radius, delay, seconds, tick, source), slow(players, seconds)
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
		if not e.enraged and e.hp <= e.maxHp * 0.5 then
			e.enraged = true
			ctx.stop(e)
			ctx.action(e, "Roar", 1.6)
			ctx.fx(e, "enemyRoar", { pos = here, model = e.model })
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

	------------------------------------------------------------------ Crystal Crawler (Mission 3)
	-- An armoured tank. Crystal Charge: at middle range it lowers its head and rushes down a line. Shard Volley: it
	-- arches its back and launches three razor shards at and beside the player. Crushing Bite: up close, its jaws snap
	-- shut on a circle in front of it. Crystal Guard: battered (hurt within the last moment, under 80 % health), it
	-- curls behind its spines and takes a third of every hit for 2.4 s, then bursts them outward round itself.
	function Brains.CrystalCrawler(e, target, dist, _targets, now, speed)
		local def = e.def
		local here = e.root.Position
		local dir = unit(target.pos - here)
		if now >= (e.nextGuard or 0) and e.hp < e.maxHp * 0.8 and now - (e.lastHurt or 0) < 0.5 and now >= e.dazeUntil then
			e.nextGuard = now + 11
			ctx.stop(e)
			ctx.action(e, "Guard", 2.4)
			e.guardUntil = now + 2.4
			e.busyUntil = now + 2.9
			e.nextAttack = math.max(e.nextAttack, now + 3.2)
			ctx.circle(here, 10, 2.4, def.spines, e, "spines")
			return
		end
		if dist > 13 and dist <= 30 and now >= (e.nextCharge or 0) and now >= e.dazeUntil then
			e.nextCharge = now + 8
			ctx.stop(e)
			ctx.face(e, target.pos)
			if ctx.charge(e, here + dir * (dist + 6), 7, def.rush, 12) then
				e.nextAttack = math.max(e.nextAttack, now + 2)
				return
			end
		end
		if ready(e, now) then
			if dist <= 8 then
				ctx.stop(e)
				ctx.face(e, target.pos)
				ctx.action(e, "Bite", 0.6)
				ctx.circle(here + dir * 5, 5.5, 0.6, def.bite, e, "slam")
				e.nextAttack = now + def.attackCd * 0.7
				e.busyUntil = now + 1
				return
			elseif dist <= def.attackRange then
				ctx.stop(e)
				ctx.face(e, target.pos)
				ctx.action(e, "Volley", 0.8)
				local side = turn(dir, math.pi / 2)
				for i = -1, 1 do
					ctx.shot(e, "shard", target.pos + side * (i * 6), 0.8 + math.abs(i) * 0.08, 0.45, 4, def.shard)
				end
				e.nextAttack = now + def.attackCd
				e.busyUntil = now + 1.3
				return
			end
		end
		if dist > 7 then
			ctx.moveToward(e, target.pos, speed, now)
		else
			ctx.stop(e)
			ctx.face(e, target.pos)
		end
	end

	------------------------------------------------------------------ Spore Stalker (Mission 3)
	-- A fungal hunter that fills the ground with spores. Spore Spit: a glob lobbed at the player bursts into a cloud
	-- that hurts and slows for 4 s. Root Claw: up close, two swipes, one claw after the other. Toxic Exhale: every
	-- third attack with a player within 14 studs, it breathes out a wide cloud round itself. Root Snare: every fourth
	-- at range, roots burst under the player and hold them (slowed for 2 s).
	function Brains.SporeStalker(e, target, dist, _targets, now, speed)
		local def = e.def
		local here = e.root.Position
		local dir = unit(target.pos - here)
		if ready(e, now) and dist <= def.attackRange then
			ctx.stop(e)
			ctx.face(e, target.pos)
			e.nextAttack = now + def.attackCd
			e.casts = (e.casts or 0) + 1
			if dist <= 8 then
				ctx.action(e, "Claw", 0.55)
				local right = turn(dir, -0.5)
				local left = turn(dir, 0.5)
				ctx.circle(here + right * 5, 5, 0.55, def.claw, e, "slam")
				ctx.circle(here + left * 5, 5, 1.05, def.claw, e, "slam")
				e.busyUntil = now + 1.45
			elseif dist <= 14 and e.casts % 3 == 0 then
				ctx.action(e, "Exhale", 0.9)
				ctx.cloud(here + dir * 3, 11, 0.9, 4.5, def.cloud, e)
				e.busyUntil = now + 1.6
			elseif e.casts % 4 == 0 then
				ctx.action(e, "Snare", 0.8)
				ctx.circle(target.pos, 5, 1.1, def.snare, e, "snare", function(list)
					ctx.slow(list, 2)
				end)
				e.busyUntil = now + 1.3
			else
				ctx.action(e, "Spit", 0.7)
				ctx.shot(e, "sporeglob", target.pos, 0.7, 0.75, 4.5, def.spit, function(landed)
					ctx.cloud(landed, 6, 0, 4, def.cloud, e)
				end)
				e.busyUntil = now + 1.15
			end
			return
		end
		keepBand(e, target, dist, def.keepAway, def.attackRange * 0.7, speed, now)
	end

	------------------------------------------------------------------ Crystal-Wing Bat (Mission 3)
	-- Flies (its art hangs 6.5 studs over its root) and never holds still: it circles the player at 12 to 20 studs.
	-- Sonic Screech: a cone of ultrasound down a line towards the player. Dive Bomb: it climbs, then swoops through the
	-- player down a line. Spore Pods: every third attack it drops three glowing pods in a row across the player.
	function Brains.CrystalWingBat(e, target, dist, _targets, now, speed)
		local def = e.def
		local here = e.root.Position
		local dir = unit(target.pos - here)
		if dist > 10 and dist <= 26 and now >= (e.nextDive or 0) and now >= e.dazeUntil then
			e.nextDive = now + 7
			ctx.stop(e)
			ctx.face(e, target.pos)
			if ctx.charge(e, here + dir * (dist + 8), 5, def.dive, 8, "Dive", "dive") then
				e.nextAttack = math.max(e.nextAttack, now + 1.8)
				return
			end
		end
		if ready(e, now) and dist <= def.attackRange then
			ctx.stop(e)
			ctx.face(e, target.pos)
			e.nextAttack = now + def.attackCd
			e.casts = (e.casts or 0) + 1
			if e.casts % 3 == 0 then
				ctx.action(e, "Drop", 0.4)
				local side = turn(dir, math.pi / 2)
				for i = -1, 1 do
					ctx.circle(target.pos + side * (i * 6), 4.5, 1 + (i + 1) * 0.2, def.pod, e, "sporefall")
				end
				e.busyUntil = now + 0.8
			else
				ctx.action(e, "Screech", 0.55)
				ctx.line(here + dir * 2, here + dir * 28, 6, 0.75, def.screech, e, "sonic")
				e.busyUntil = now + 1
			end
			return
		end
		-- circle the player: aim for a point on a ring round them, a quarter turn ahead of where it is
		e.orbit = e.orbit or (math.random() < 0.5 and 1 or -1)
		if math.random() < 0.02 then
			e.orbit = -e.orbit
		end
		local away = unit(here - target.pos)
		local ring = math.clamp(dist, 12, 20)
		ctx.moveToward(e, target.pos + turn(away, e.orbit * 0.9) * ring, speed, now)
	end

	------------------------------------------------------------------ Crystalline Spore Behemoth (Mission 3's boss)
	-- Asleep in the arena until a player seals the gate behind them (EnemyService.awaken). A cycle of five: Crystal
	-- Rain (shards fall on every player and round them), Shard Lances (five lines of crystal spikes fan out towards the
	-- player), Spore Clouds (spore pods lobbed from its back burst into clouds that hurt and slow), Crystal Slam when a
	-- player is close (both fists, a wide circle in front, crystals bursting up round it), Summon (two Crystal
	-- Crawlers, at most three minions). Below half health it roars, calls two Crystal-Wing Bats, attacks a quarter
	-- faster and adds Prism Beam (three beams from its heart sweep across the player) and Shatter Nova (its crystals
	-- explode outward: 2 s to get clear of a circle of 28).
	function Brains.SporeBehemoth(e, target, dist, targets, now, speed)
		local def = e.def
		local here = e.root.Position
		local dir = unit(target.pos - here)
		if not e.enraged and e.hp <= e.maxHp * 0.5 then
			e.enraged = true
			ctx.stop(e)
			ctx.action(e, "Roar", 1.6)
			ctx.fx(e, "awaken", { step = "roar", pos = here, model = e.model })
			ctx.summon(e, "CrystalWingBat", 2, 16)
			e.busyUntil = now + 2
			e.nextAttack = now + 2.6
			return
		end
		if ready(e, now) then
			ctx.stop(e)
			ctx.face(e, target.pos)
			e.nextAttack = now + def.attackCd * (e.enraged and 0.75 or 1)
			e.phase = e.phase % (e.enraged and 7 or 5) + 1
			local step = e.phase
			if dist <= 16 and step ~= 6 and (step == 1 or math.random() < 0.45) then
				ctx.action(e, "Slam", 1.2)
				ctx.circle(here + dir * 7, 15, 1.2, def.slam, e, "crystalslam")
				e.busyUntil = now + 1.8
			elseif step == 1 or step == 4 then
				ctx.action(e, "Rain", 1.1)
				for _, t in ipairs(targets) do
					ctx.circle(t.pos, 6, 1.4, def.shardRain, e, "shardfall")
					for _ = 1, 3 do
						ctx.circle(t.pos + Vector3.new(math.random(-16, 16), 0, math.random(-16, 16)), 5, 1.5 + math.random() * 0.5,
							def.shardRain, e, "shardfall")
					end
				end
				e.busyUntil = now + 1.3
			elseif step == 2 then
				ctx.action(e, "Lances", 1)
				for i = -2, 2 do
					local d = turn(dir, i * 0.3)
					ctx.line(here + d * 5, here + d * 54, 5, 1.15 + math.abs(i) * 0.12, def.lance, e, "lance")
				end
				e.busyUntil = now + 1.7
			elseif step == 3 then
				ctx.action(e, "Spores", 0.9)
				for _, t in ipairs(targets) do
					for k = 0, 2 do
						local spot = t.pos + (k == 0 and Vector3.zero or Vector3.new(math.random(-12, 12), 0, math.random(-12, 12)))
						ctx.shot(e, "sporeglob", spot, 0.9 + k * 0.15, 0.9, 6, def.cloud * 2, function(landed)
							ctx.cloud(landed, 8, 0, 5, def.cloud, e)
						end)
					end
				end
				e.busyUntil = now + 1.4
			elseif step == 5 and e.minions < 3 then
				ctx.action(e, "Summon", 1)
				ctx.summon(e, "CrystalCrawler", 2, 15)
				e.busyUntil = now + 1.3
			elseif step == 6 then -- below half health only
				ctx.action(e, "Nova", 2)
				ctx.circle(here, 28, 2, def.nova, e, "shatter")
				e.busyUntil = now + 2.5
			elseif step == 7 then -- below half health only
				ctx.action(e, "Beam", 1)
				for i = -1, 1 do
					local d = turn(dir, i * 0.32)
					ctx.line(here + d * 4, here + d * 60, 5, 1 + (i + 1) * 0.35, def.prism, e, "prism")
				end
				e.busyUntil = now + 2.1
			else -- three minions already: shards rain instead
				ctx.action(e, "Rain", 1.1)
				for _, t in ipairs(targets) do
					ctx.circle(t.pos, 6, 1.4, def.shardRain, e, "shardfall")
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

	------------------------------------------------------------------ Cinder Scamp (the tower's Inferno)
	-- A quick imp of lava rock that never stops coming. Firebolt: at range it hurls a bolt of fire that leaves a patch
	-- of flame burning for 2.5 s. Ember Claws: up close it leaps in with both claws.
	function Brains.CinderScamp(e, target, dist, _targets, now, speed)
		local def = e.def
		local here = e.root.Position
		if ready(e, now) then
			if dist <= 6.5 then
				ctx.stop(e)
				ctx.face(e, target.pos)
				ctx.action(e, "Claw", 0.45)
				ctx.circle(here + unit(target.pos - here) * 3.5, 4.5, 0.45, def.claw, e, "scorch")
				e.nextAttack = now + def.attackCd * 0.8
				e.busyUntil = now + 0.8
				return
			elseif dist <= def.attackRange then
				ctx.stop(e)
				ctx.face(e, target.pos)
				ctx.action(e, "Bolt", 0.55)
				ctx.shot(e, "firebolt", target.pos, 0.55, 0.45, 4, def.bolt, function(landed)
					ctx.hazard(landed, 4, 2.5, def.burn, e, "fire")
				end)
				e.nextAttack = now + def.attackCd
				e.busyUntil = now + 0.9
				return
			end
		end
		if dist > 5 then
			ctx.moveToward(e, target.pos, speed, now)
		else
			ctx.stop(e)
			ctx.face(e, target.pos)
		end
	end

	------------------------------------------------------------------ Cinder Brute (the tower's Inferno)
	-- The scamp grown into a hulk. Lava Lob: at range it tears a molten boulder from its back and lobs it; where it lands
	-- a pool of lava burns for 4 s. Magma Slam: up close both fists come down and the ground erupts in front of it.
	function Brains.CinderBrute(e, target, dist, _targets, now, speed)
		local def = e.def
		local here = e.root.Position
		if ready(e, now) then
			if dist <= 10 then
				ctx.stop(e)
				ctx.face(e, target.pos)
				ctx.action(e, "Slam", 1)
				ctx.circle(here + unit(target.pos - here) * 6, 8.5, 1, def.slam, e, "magma")
				e.nextAttack = now + def.attackCd
				e.busyUntil = now + 1.5
				return
			elseif dist <= def.attackRange then
				ctx.stop(e)
				ctx.face(e, target.pos)
				ctx.action(e, "Lob", 0.9)
				ctx.shot(e, "lavaball", target.pos, 0.9, 0.9, 6, def.lob, function(landed)
					ctx.hazard(landed, 6, 4, def.burn, e, "fire")
				end)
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

	------------------------------------------------------------------ Frost Shardling (the tower's Glacier)
	-- A stocky ice troll. Ice Shard: at range it snaps a shard off its arm and throws it; it slows who it hits. Frost
	-- Claws: up close two swipes, the second freezing (it slows).
	function Brains.FrostShardling(e, target, dist, _targets, now, speed)
		local def = e.def
		local here = e.root.Position
		if ready(e, now) then
			if dist <= 7 then
				ctx.stop(e)
				ctx.face(e, target.pos)
				ctx.action(e, "Claws", 0.5)
				local dir = unit(target.pos - here)
				ctx.circle(here + dir * 3.8, 4.5, 0.5, def.claw, e, "chill")
				ctx.circle(here + dir * 3.8, 4.5, 0.85, def.claw, e, "chill", function(list)
					ctx.slow(list, def.chill)
				end)
				e.nextAttack = now + def.attackCd * 0.85
				e.busyUntil = now + 1.2
				return
			elseif dist <= def.attackRange then
				ctx.stop(e)
				ctx.face(e, target.pos)
				ctx.action(e, "Throw", 0.6)
				ctx.shot(e, "iceshard", target.pos, 0.6, 0.4, 4, def.shard, function(_, list)
					ctx.slow(list, def.chill)
				end)
				e.nextAttack = now + def.attackCd
				e.busyUntil = now + 1
				return
			end
		end
		if dist > 6 then
			ctx.moveToward(e, target.pos, speed, now)
		else
			ctx.stop(e)
			ctx.face(e, target.pos)
		end
	end

	------------------------------------------------------------------ Crypt Wraith (the tower's Crypt)
	-- A lesser lich that floats at a distance. Soul Bolt: a bolt of green soulfire. Grave Slash: a player who comes close
	-- is raked by its claws. It drifts back from players inside 11 studs.
	function Brains.CryptWraith(e, target, dist, _targets, now, speed)
		local def = e.def
		local here = e.root.Position
		if ready(e, now) then
			if dist <= 7 then
				ctx.stop(e)
				ctx.face(e, target.pos)
				ctx.action(e, "Slash", 0.5)
				ctx.circle(here + unit(target.pos - here) * 4, 5, 0.5, def.slash, e, "soul")
				e.nextAttack = now + def.attackCd * 0.8
				e.busyUntil = now + 0.9
				return
			elseif dist <= def.attackRange then
				ctx.stop(e)
				ctx.face(e, target.pos)
				ctx.action(e, "Bolt", 0.6)
				ctx.shot(e, "soulbolt", target.pos, 0.6, 0.5, 3.5, def.bolt)
				e.nextAttack = now + def.attackCd
				e.busyUntil = now + 1
				return
			end
		end
		keepBand(e, target, dist, def.keepAway, def.attackRange * 0.7, speed, now)
	end

	------------------------------------------------------------------ Pyroclastic Djinn (the tower's 40th stage)
	-- A cycle of five: Fireball Volley (three fireballs from its staff, at the player and beside them), Meteor Rain
	-- (burning rocks fall on every player and round them), Flame Wave (three waves of fire race out along the ground
	-- towards the player), Lava Slam when a player is close (its fist erupts the ground in front of it), Summon (two Cinder
	-- Scamps, at most three minions). Below half health it roars, calls a Cinder Brute, attacks a quarter faster and adds
	-- Inferno Nova (fire bursts out of it: 2 s to get clear of a circle of 26).
	function Brains.PyroclasticDjinn(e, target, dist, targets, now, speed)
		local def = e.def
		local here = e.root.Position
		local dir = unit(target.pos - here)
		if not e.enraged and e.hp <= e.maxHp * 0.5 then
			e.enraged = true
			ctx.stop(e)
			ctx.action(e, "Roar", 1.6)
			ctx.fx(e, "enemyRoar", { pos = here, model = e.model })
			ctx.summon(e, "CinderBrute", 1, 16)
			e.busyUntil = now + 2
			e.nextAttack = now + 2.6
			return
		end
		if ready(e, now) then
			ctx.stop(e)
			ctx.face(e, target.pos)
			e.nextAttack = now + def.attackCd * (e.enraged and 0.75 or 1)
			e.phase = e.phase % (e.enraged and 6 or 5) + 1
			local step = e.phase
			if dist <= 15 and step ~= 6 and (step == 1 or math.random() < 0.45) then
				ctx.action(e, "Slam", 1.1)
				ctx.circle(here + dir * 8, 12, 1.1, def.slam, e, "magma")
				e.busyUntil = now + 1.7
			elseif step == 1 or step == 4 then
				ctx.action(e, "Volley", 1.2)
				ctx.fx(e, "enemyCharge", { model = e.model, offset = def.muzzle, seconds = 0.8, kind = "fire", size = 3 })
				local side = turn(dir, math.pi / 2)
				for i = 0, 2 do
					local spot = target.pos + side * ((i - 1) * 7)
					ctx.shot(e, "fireball", spot, 0.8 + i * 0.22, 0.55, 6, def.fireball, function(landed)
						ctx.hazard(landed, 4.5, 2.5, def.burn, e, "fire")
					end)
				end
				e.busyUntil = now + 1.7
			elseif step == 2 then
				ctx.action(e, "Meteors", 1.1)
				for _, t in ipairs(targets) do
					ctx.circle(t.pos, 6, 1.6, def.meteor, e, "meteor")
					for _ = 1, 3 do
						ctx.circle(t.pos + Vector3.new(math.random(-16, 16), 0, math.random(-16, 16)), 5.5, 1.7 + math.random() * 0.6,
							def.meteor, e, "meteor")
					end
				end
				e.busyUntil = now + 1.4
			elseif step == 3 then
				ctx.action(e, "Wave", 1)
				for i = -1, 1 do
					local d = turn(dir, i * 0.38)
					ctx.line(here + d * 5, here + d * 52, 6, 1.15 + math.abs(i) * 0.15, def.wave, e, "flamewave")
				end
				e.busyUntil = now + 1.6
			elseif step == 5 and e.minions < 3 then
				ctx.action(e, "Summon", 1)
				ctx.summon(e, "CinderScamp", 2, 14)
				e.busyUntil = now + 1.3
			elseif step == 6 then -- below half health only
				ctx.action(e, "Nova", 2)
				ctx.circle(here, 26, 2, def.nova, e, "inferno")
				e.busyUntil = now + 2.5
			else -- three minions already: meteors instead
				ctx.action(e, "Meteors", 1.1)
				for _, t in ipairs(targets) do
					ctx.circle(t.pos, 6, 1.6, def.meteor, e, "meteor")
				end
				e.busyUntil = now + 1.4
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

	------------------------------------------------------------------ Glacial Titan (the tower's 50th stage)
	-- A cycle of five: Ice Spears (its staff thrusts and five spears of ice fly in a fan at the player), Hail (hailstones
	-- the size of boulders fall on every player and round them, and slow), Frost Lances (three lines of ice burst up
	-- towards the player), Glacial Stomp when a player is close (a ring of ice spikes round its foot that slows), Summon
	-- (two Frost Shardlings, at most three minions). Below half health it roars, calls two more, attacks a quarter
	-- faster and adds Blizzard Nova (2.2 s to get clear of a circle of 28; it slows for longer).
	function Brains.GlacialTitan(e, target, dist, targets, now, speed)
		local def = e.def
		local here = e.root.Position
		local dir = unit(target.pos - here)
		local function chill(list)
			ctx.slow(list, def.chill)
		end
		if not e.enraged and e.hp <= e.maxHp * 0.5 then
			e.enraged = true
			ctx.stop(e)
			ctx.action(e, "Roar", 1.6)
			ctx.fx(e, "enemyRoar", { pos = here, model = e.model })
			ctx.summon(e, "FrostShardling", 2, 16)
			e.busyUntil = now + 2
			e.nextAttack = now + 2.6
			return
		end
		if ready(e, now) then
			ctx.stop(e)
			ctx.face(e, target.pos)
			e.nextAttack = now + def.attackCd * (e.enraged and 0.75 or 1)
			e.phase = e.phase % (e.enraged and 6 or 5) + 1
			local step = e.phase
			if dist <= 15 and step ~= 6 and (step == 1 or math.random() < 0.45) then
				ctx.action(e, "Stomp", 1.15)
				ctx.circle(here + dir * 6, 13, 1.15, def.stomp, e, "frost", chill)
				e.busyUntil = now + 1.7
			elseif step == 1 or step == 4 then
				ctx.action(e, "Spears", 1)
				ctx.fx(e, "enemyCharge", { model = e.model, offset = def.muzzle, seconds = 0.75, kind = "frost", size = 2.6 })
				for i = -2, 2 do
					local spot = here + turn(dir, i * 0.17) * math.clamp(dist + 2, 14, 44)
					ctx.shot(e, "icicle", spot, 0.75 + math.abs(i) * 0.06, 0.3, 4, def.spear, function(_, list)
					ctx.slow(list, def.chill * 0.5)
				end)
				end
				e.busyUntil = now + 1.4
			elseif step == 2 then
				ctx.action(e, "Hail", 1.1)
				for _, t in ipairs(targets) do
					ctx.circle(t.pos, 6, 1.6, def.hail, e, "hail", chill)
					for _ = 1, 3 do
						ctx.circle(t.pos + Vector3.new(math.random(-16, 16), 0, math.random(-16, 16)), 5, 1.7 + math.random() * 0.6,
							def.hail, e, "hail", chill)
					end
				end
				e.busyUntil = now + 1.4
			elseif step == 3 then
				ctx.action(e, "Lances", 1)
				for i = -1, 1 do
					local d = turn(dir, i * 0.35)
					ctx.line(here + d * 5, here + d * 54, 5.5, 1.15 + math.abs(i) * 0.15, def.lance, e, "frostlance")
				end
				e.busyUntil = now + 1.7
			elseif step == 5 and e.minions < 3 then
				ctx.action(e, "Summon", 1)
				ctx.summon(e, "FrostShardling", 2, 14)
				e.busyUntil = now + 1.3
			elseif step == 6 then -- below half health only
				ctx.action(e, "Nova", 2.2)
				ctx.circle(here, 28, 2.2, def.nova, e, "frostnova", function(list)
					ctx.slow(list, def.chill * 1.5)
				end)
				e.busyUntil = now + 2.7
			else -- three minions already: hail instead
				ctx.action(e, "Hail", 1.1)
				for _, t in ipairs(targets) do
					ctx.circle(t.pos, 6, 1.6, def.hail, e, "hail", chill)
				end
				e.busyUntil = now + 1.4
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

	------------------------------------------------------------------ Soulreaver Lich (the tower's 60th stage, the last)
	-- It floats. A cycle of five: Soulfire Orb (it raises its hands and a huge green fireball swells over them, then
	-- falls on the player in a great burst and leaves soulfire burning for 4 s; below half health three at once),
	-- Grasping Graves (bony hands claw up under every player and hold them: they slow), Soul Beam (three beams from its
	-- chest sweep across the player), Reaper's Sweep when a player is close (its claws rake a wide arc in front),
	-- Raise (two Crypt Wraiths, at most three minions). A player who comes within 8 studs sees it vanish in green fire
	-- and reappear further off (every 9 s). Below half health it roars, raises two more, attacks a quarter faster and
	-- adds Requiem (souls burst out of it: 2 s to get clear of a circle of 30).
	function Brains.SoulreaverLich(e, target, dist, targets, now, speed)
		local def = e.def
		local here = e.root.Position
		local dir = unit(target.pos - here)
		if not e.enraged and e.hp <= e.maxHp * 0.5 then
			e.enraged = true
			ctx.stop(e)
			ctx.action(e, "Roar", 1.6)
			ctx.fx(e, "enemyRoar", { pos = here, model = e.model })
			ctx.summon(e, "CryptWraith", 2, 16)
			e.busyUntil = now + 2
			e.nextAttack = now + 2.6
			return
		end
		if dist < 8 and now >= (e.nextBlink or 0) and now >= e.dazeUntil then
			e.nextBlink = now + 9
			local away = here + turn(unit(here - target.pos), (math.random() - 0.5) * 1.6) * 26
			if ctx.clear(e, away) then
				ctx.stop(e)
				ctx.action(e, "Blink", 0.35)
				ctx.blink(e, away)
				e.busyUntil = now + 0.6
				e.nextAttack = math.max(e.nextAttack, now + 1)
				return
			end
		end
		if ready(e, now) then
			ctx.stop(e)
			ctx.face(e, target.pos)
			e.nextAttack = now + def.attackCd * (e.enraged and 0.75 or 1)
			e.phase = e.phase % (e.enraged and 6 or 5) + 1
			local step = e.phase
			if dist <= 14 and step ~= 6 and (step == 2 or math.random() < 0.4) then
				ctx.action(e, "Sweep", 0.9)
				ctx.circle(here + dir * 7, 11, 0.9, def.sweep, e, "soul")
				e.busyUntil = now + 1.4
			elseif step == 1 or step == 4 then
				ctx.action(e, "Orb", 1.4)
				ctx.fx(e, "enemyCharge", { model = e.model, offset = def.muzzle, seconds = 1.4, kind = "soul", size = 6 })
				local spots = { target.pos }
				if e.enraged then
					local side = turn(dir, math.pi / 2)
					table.insert(spots, target.pos + side * 12 + dir * 4)
					table.insert(spots, target.pos - side * 12 + dir * 4)
				end
				for i, spot in spots do
					ctx.shot(e, "greenfire", spot, 1.4 + (i - 1) * 0.25, 1.1, 9, def.fireball, function(landed)
						ctx.hazard(landed, 7, 4, def.soulfire, e, "soulfire")
					end)
				end
				e.busyUntil = now + 2
			elseif step == 2 then
				ctx.action(e, "Graves", 1)
				for _, t in ipairs(targets) do
					ctx.circle(t.pos, 6, 1.3, def.graves, e, "graves", function(list)
						ctx.slow(list, 1.5)
					end)
					for _ = 1, 2 do
						ctx.circle(t.pos + Vector3.new(math.random(-14, 14), 0, math.random(-14, 14)), 5, 1.5 + math.random() * 0.4,
							def.graves, e, "graves")
					end
				end
				e.busyUntil = now + 1.3
			elseif step == 3 then
				ctx.action(e, "Beam", 1)
				for i = -1, 1 do
					local d = turn(dir, i * 0.3)
					ctx.line(here + d * 4, here + d * 58, 5, 1 + (i + 1) * 0.35, def.beam, e, "soulbeam")
				end
				e.busyUntil = now + 2.1
			elseif step == 5 and e.minions < 3 then
				ctx.action(e, "Raise", 1)
				ctx.summon(e, "CryptWraith", 2, 14)
				e.busyUntil = now + 1.3
			elseif step == 6 then -- below half health only
				ctx.action(e, "Nova", 2)
				ctx.circle(here, 30, 2, def.nova, e, "soulnova")
				e.busyUntil = now + 2.5
			else -- three minions already: graves instead
				ctx.action(e, "Graves", 1)
				for _, t in ipairs(targets) do
					ctx.circle(t.pos, 6, 1.3, def.graves, e, "graves")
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
