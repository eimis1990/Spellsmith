-- One executor per behavior: how the spell travels and where it lands its impacts. SpellService (init.luau) builds
-- them with its shared pieces in ctx; every hit goes through ctx.impact, so every modifier works with every behavior,
-- each impact of a multi-impact behavior spending the cast's one modifier budget. Shape numbers are read from
-- cast.spell.behavior, which already holds a ready spell's params. Each step of a persistent spell runs through
-- ctx.guard, so an error in one cannot stop the spell before its end.
--
-- Since 2026-12-14 a behavior reads a few more numbers, which only ready spells set (Spells.luau's params), so a spell's
-- own shape is still data and no spell has code of its own: a Barrage's `homing`, `loft` and `stagger` (seeking bolts),
-- a Beam's `turn` and `flare` (how fast it swings after the aim; a cone), a Vortex's `finale` (a last blast), a Wave's
-- `push` (it carries what it hits along).
local RunService = game:GetService("RunService")

return function(ctx)
	local Config, Targets, impact, send = ctx.Config, ctx.Targets, ctx.impact, ctx.send
	local Exec = {}
	local UP = Vector3.new(0, 1, 0)

	-- A bolt towards the aim: to the middle of the target the cast was aimed at (led by its speed), else level over the
	-- aimed ground (ctx.aimDir).
	Exec.Projectile = function(cast, origin, dir, aim)
		local behavior = cast.spell.behavior
		local speed = behavior.speed * cast.spell.element.speedMult
		ctx.spawnProjectile(cast, origin, ctx.aimDir(cast, origin, dir, aim, speed), speed, behavior.range, behavior.hitRadius)
	end

	Exec.Burst = function(cast, origin, _, aim)
		local behavior = cast.spell.behavior
		local pos = ctx.targetPoint(origin, aim)
		send("burst", cast, { pos = pos, radius = behavior.radius })
		impact(cast, pos, Targets.inRadius(cast, pos, behavior.radius, Config.MaxBurstTargets), 1)
	end

	Exec.Vortex = function(cast, origin, _, aim)
		local behavior = cast.spell.behavior
		local player = cast.player
		local pos = ctx.targetPoint(origin, aim)
		local vortex = ctx.begin(cast, "Vortex", Config.MaxVortexPerPlayer, "vortexEnd")
		if not vortex then
			return
		end
		send("vortex", cast, { id = vortex.id, pos = pos, radius = behavior.radius, duration = behavior.duration, tick = behavior.tick })

		task.spawn(function()
			local cut = false
			for _ = 1, math.floor(behavior.duration / behavior.tick) do
				if vortex.done or not player.Parent then
					cut = true -- a newer vortex or the caster leaving ended it
					break
				end
				ctx.guard(function()
					local targets = Targets.inRadius(cast, pos, behavior.radius, Config.MaxVortexTargets)
					for _, e in ipairs(targets) do
						Targets.pull(e, pos, behavior.tick + 0.25)
					end
					impact(cast, pos, targets, 1)
				end)
				task.wait(behavior.tick)
			end
			cut = cut or vortex.done == true
			ctx.finish(vortex)
			-- a ready spell's storm can end in a blast (`finale = { radius, power }`, power times a tick's damage): what
			-- it has dragged in is hit once more, hardest. A storm that was cut short has none.
			local finale = behavior.finale
			if finale and not cut then
				ctx.guard(function()
					send("burst", cast, { pos = pos, radius = finale.radius, finale = true })
					impact(cast, pos, Targets.inRadius(cast, pos, finale.radius, Config.MaxBurstTargets), finale.power)
				end)
			end
		end)
	end

	-- `count` bolts fanned evenly over `spread` degrees around the aim, each a Projectile's bolt. A ready spell's own
	-- numbers can make them seekers: `homing` (degrees a second each bolt turns towards the target the cast was aimed
	-- at, or the one nearest the aimed spot), `loft` (degrees they leave above the aim, to arc down onto it) and
	-- `stagger` (seconds from one bolt's launch to the next's).
	Exec.Barrage = function(cast, origin, dir, aim)
		local behavior = cast.spell.behavior
		local speed = behavior.speed * cast.spell.element.speedMult
		local homing = behavior.homing and math.rad(behavior.homing) or nil
		local target = homing and (cast.target or Targets.inRadius(cast, aim, 14, 1)[1]) or nil
		local seek = target and { homing = homing, target = target } or nil
		-- seekers find their own way, so only plain bolts lead a moving target
		local way = ctx.aimDir(target and { target = target } or cast, origin, dir, aim, if homing then nil else speed)
		local level = ctx.flat(way)
		level = level.Magnitude > 0.05 and level.Unit or dir
		local pitch = math.clamp(math.asin(math.clamp(way.Y, -1, 1)) + math.rad(behavior.loft or 0), -1.4, 1.4)
		local ahead = level * math.cos(pitch) + UP * math.sin(pitch)
		local function launch(i)
			local turn = behavior.count > 1 and (i - 1) / (behavior.count - 1) - 0.5 or 0
			local from = origin
			if i > 1 and behavior.stagger then -- a later bolt leaves from where the caster is by then
				local root = cast.root
				if not root.Parent then
					return
				end
				from = root.Position + dir * 2 - UP
			end
			ctx.spawnProjectile(cast, from, CFrame.Angles(0, math.rad(behavior.spread * turn), 0) * ahead, speed, behavior.range, behavior.hitRadius, seek)
		end
		for i = 1, behavior.count do
			if behavior.stagger and i > 1 then
				task.delay((i - 1) * behavior.stagger, ctx.guard, function()
					launch(i)
				end)
			else
				launch(i)
			end
		end
	end

	-- A ring bursts out from the caster: everything in it is hit, then thrown outward.
	Exec.Nova = function(cast, _, dir)
		local behavior = cast.spell.behavior
		local center = cast.root.Position
		local pos = ctx.ground(center)
		send("nova", cast, { pos = pos, radius = behavior.radius })
		local targets = Targets.inRadius(cast, center, behavior.radius, Config.MaxBurstTargets)
		impact(cast, pos, targets, 1)
		for _, e in ipairs(targets) do
			local away = ctx.flat(e.root.Position - center)
			Targets.knock(e, away.Magnitude > 0.1 and away.Unit or dir, behavior.knock)
		end
	end

	-- A wall `width` wide rolls `length` studs from the caster at `speed`, passing through enemies and hitting each once
	-- as its face goes by; with a ready spell's `push`, it throws each that many studs the way it rolls. ponytail: 2D
	-- test that ignores map geometry; add a wall test across its width if levels need walls to stop it.
	Exec.Wave = function(cast, origin, dir)
		local behavior = cast.spell.behavior
		send("wave", cast, { id = ctx.nextId(), origin = origin, dir = dir, width = behavior.width, length = behavior.length, speed = behavior.speed })
		local front, hit, count = 0, {}, 0
		local conn
		conn = RunService.Heartbeat:Connect(function(dt)
			local last = front
			front = math.min(front + behavior.speed * dt, behavior.length)
			if front >= behavior.length then
				conn:Disconnect() -- first, so an error below cannot keep it running
			end
			ctx.guard(function()
				local targets = {}
				for _, e in ipairs(Targets.list(cast)) do
					local rel = e.root.Position - origin
					local along = rel.X * dir.X + rel.Z * dir.Z
					local r = e.def.radius
					-- its body overlaps the strip the face crossed this step, within the wall's width
					if not hit[e] and count < Config.MaxWaveTargets and along + r > last and along - r <= front
						and math.abs(rel.X * dir.Z - rel.Z * dir.X) <= behavior.width / 2 + r then
						hit[e] = true
						count += 1
						table.insert(targets, e)
					end
				end
				if targets[1] then
					impact(cast, ctx.ground(targets[1].root.Position), targets, 1)
					if behavior.push then
						for _, e in ipairs(targets) do
							Targets.knock(e, dir, behavior.push)
						end
					end
				end
			end)
		end)
	end

	-- A slow orb drifts forward through enemies and hits everything within `radius` every `pulse` seconds, until a wall
	-- or its range stops it. It drifts level, whatever the aim's height.
	Exec.Orb = function(cast, origin, dir)
		local behavior = cast.spell.behavior
		local orb = ctx.begin(cast, "Orb", Config.MaxOrbsPerPlayer, "orbEnd")
		if not orb then
			return
		end
		orb.pos = origin -- where an orbEnd says it stopped
		send("orb", cast, { id = orb.id, origin = origin, dir = dir, speed = behavior.speed, range = behavior.range, radius = behavior.radius, pulse = behavior.pulse })
		local left, clock = behavior.range, 0
		local conn
		conn = RunService.Heartbeat:Connect(function(dt)
			if orb.done then -- a newer orb or the caster leaving ended it
				conn:Disconnect()
				return
			end
			local step = math.min(behavior.speed * dt, left)
			local wall = ctx.wallHit(orb.pos, dir * step)
			orb.pos = wall and wall.Position or orb.pos + dir * step
			left -= step
			if wall or left <= 0 then
				conn:Disconnect()
				ctx.finish(orb, "orbEnd")
				return
			end
			clock += dt
			if clock >= behavior.pulse then
				clock -= behavior.pulse
				ctx.guard(function()
					impact(cast, orb.pos, Targets.inRadius(cast, orb.pos, behavior.radius, Config.MaxOrbTargets), 1)
				end)
			end
		end)
	end

	-- After `charge`, a ray from in front of the caster hits everything on it every `tick` for `duration`. It follows
	-- the caster and, since 2026-12-14, their aim: it starts towards the middle of the target the cast was aimed at (else
	-- over the aimed ground: ctx.aimDir) and from then on swings after the caster's aim at `turn` degrees a second
	-- (Config.BeamTurn unless the spell names its own): the aim their client sends while it fires (SpellService.aim), or
	-- the target itself wherever it moves. So a beam can be swept across a fight, and a target can outrun it from
	-- close by or teleport out of it. `flare` widens it by that many studs a stud on each side: a cone. It stops at
	-- the first wall, and ends early if the caster dies, leaves or is stunned (ctx.interrupted).
	Exec.Beam = function(cast, origin, dir, aim)
		local behavior = cast.spell.behavior
		local beam = ctx.begin(cast, "Beam", Config.MaxBeamsPerPlayer, "beamEnd")
		if not beam then
			return
		end
		local root = cast.root
		local turn = math.rad(behavior.turn or Config.BeamTurn)
		local ticks = math.floor(behavior.duration / behavior.tick + 1e-6) -- as SpellFactory counts the ticks
		beam.aim, beam.target = aim, cast.target
		beam.dir = ctx.aimDir(beam, root.Position + dir * 2, dir, aim)
		send("beam", cast, { id = beam.id, dir = beam.dir, length = behavior.length, width = behavior.width, flare = behavior.flare,
			charge = behavior.charge, duration = behavior.duration, tick = behavior.tick, turn = behavior.turn or Config.BeamTurn })

		local clock, fired, told, toldDir = 0, 0, 0, beam.dir
		local conn
		local function stop()
			conn:Disconnect()
			ctx.finish(beam, "beamEnd")
		end
		conn = RunService.Heartbeat:Connect(function(dt)
			local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
			if beam.done or not (hum and hum.Health > 0) or ctx.interrupted(cast.player) then
				stop()
				return
			end
			clock += dt
			ctx.guard(function()
				-- swing after the aim, through the charge too, so the shot can be lined up while it gathers
				local level = ctx.flat(beam.aim - root.Position)
				if level.Magnitude > 0.5 then
					level = level.Unit
					beam.dir = ctx.swing(beam.dir, ctx.aimDir(beam, root.Position + level * 2, level, beam.aim), turn * dt)
				end
				if clock - told >= 0.1 and beam.dir:Dot(toldDir) < 0.99996 then -- half a degree: tell the clients
					told, toldDir = clock, beam.dir
					send("beamDir", cast, { id = beam.id, dir = beam.dir })
				end
				-- a tick: everything whose body the ray touches, nearest first
				if fired < ticks and clock >= behavior.charge + fired * behavior.tick then
					fired += 1
					local from = root.Position + beam.dir * 2
					local wall = ctx.wallHit(from, beam.dir * behavior.length)
					local length = wall and (wall.Position - from).Magnitude or behavior.length
					local found = {}
					for _, e in ipairs(Targets.list(cast)) do
						local t = Targets.onLine(e, from, beam.dir, length, behavior.width / 2, behavior.flare)
						if t then
							table.insert(found, { e = e, t = t })
						end
					end
					table.sort(found, function(a, b)
						return a.t < b.t
					end)
					local targets = {}
					for i = 1, math.min(#found, Config.MaxBeamTargets) do
						targets[i] = found[i].e
					end
					if targets[1] then
						impact(cast, ctx.ground(targets[1].root.Position), targets, 1)
					end
				end
			end)
			if clock >= behavior.charge + ticks * behavior.tick then
				stop()
			end
		end)
	end

	-- A circle marks the aimed spot; `delay` seconds later the meteor lands on it.
	Exec.Meteor = function(cast, origin, _, aim)
		local behavior = cast.spell.behavior
		local pos = ctx.targetPoint(origin, aim)
		send("meteor", cast, { pos = pos, radius = behavior.radius, delay = behavior.delay })
		task.delay(behavior.delay, function()
			send("burst", cast, { pos = pos, radius = behavior.radius, meteor = true })
			impact(cast, pos, Targets.inRadius(cast, pos, behavior.radius, Config.MaxBurstTargets), 1)
		end)
	end

	-- For `duration`, `drops` strikes fall evenly spaced at random points of a circle round the aimed spot, each hitting
	-- what is within `dropRadius` of it. Every rain ends with a rainEnd, whether it ran out or was cut short.
	Exec.Rain = function(cast, origin, _, aim)
		local behavior = cast.spell.behavior
		local center = ctx.targetPoint(origin, aim)
		local rain = ctx.begin(cast, "Rain", Config.MaxRainsPerPlayer, "rainEnd")
		if not rain then
			return
		end
		send("rain", cast, { id = rain.id, pos = center, radius = behavior.radius, duration = behavior.duration, drops = behavior.drops })
		local function drop()
			local angle, r = math.random() * 2 * math.pi, behavior.radius * math.sqrt(math.random()) -- even over the area
			local pos = center + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
			send("drop", cast, { pos = pos, radius = behavior.dropRadius })
			impact(cast, pos, Targets.inRadius(cast, pos, behavior.dropRadius, Config.MaxRainTargets), 1)
		end
		task.spawn(function()
			local start, interval = os.clock(), behavior.duration / behavior.drops
			for i = 1, behavior.drops do
				task.wait(start + i * interval - os.clock()) -- a fixed schedule: late wakes do not add up
				if rain.done then
					return -- cut short: finish already sent its rainEnd
				end
				ctx.guard(drop)
			end
			ctx.finish(rain, "rainEnd")
		end)
	end

	return Exec
end
