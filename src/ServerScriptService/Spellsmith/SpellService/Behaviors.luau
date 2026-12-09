-- One executor per behavior: how the spell travels and where it lands its impacts. SpellService (init.luau) builds
-- them with its shared pieces in ctx; every hit goes through ctx.impact, so every modifier works with every behavior,
-- each impact of a multi-impact behavior spending the cast's one modifier budget. Shape numbers are read from
-- cast.spell.behavior, which already holds a ready spell's params. Each step of a persistent spell runs through
-- ctx.guard, so an error in one cannot stop the spell before its end.
local RunService = game:GetService("RunService")

return function(ctx)
	local Fx, Config, Enemy, impact, send = ctx.Fx, ctx.Config, ctx.Enemy, ctx.impact, ctx.send
	local Exec = {}

	Exec.Projectile = function(cast, origin, dir)
		local behavior = cast.spell.behavior
		ctx.spawnProjectile(cast, origin, dir, behavior.speed * cast.spell.element.speedMult, behavior.range, behavior.hitRadius)
	end

	Exec.Burst = function(cast, origin, _, aim)
		local behavior = cast.spell.behavior
		local pos = ctx.targetPoint(origin, aim)
		Fx:FireAllClients("burst", { pos = pos, radius = behavior.radius, element = cast.spell.ElementId })
		impact(cast, pos, Enemy.inRadius(pos, behavior.radius, Config.MaxBurstTargets), 1)
	end

	Exec.Vortex = function(cast, origin, _, aim)
		local behavior = cast.spell.behavior
		local player = cast.player
		local pos = ctx.targetPoint(origin, aim)
		local vortex = ctx.begin(cast, "Vortex", Config.MaxVortexPerPlayer, "vortexEnd")
		if not vortex then
			return
		end
		Fx:FireAllClients("vortex", { id = vortex.id, pos = pos, radius = behavior.radius, duration = behavior.duration, tick = behavior.tick, element = cast.spell.ElementId })

		task.spawn(function()
			for _ = 1, math.floor(behavior.duration / behavior.tick) do
				if vortex.done or not player.Parent then
					break
				end
				ctx.guard(function()
					local targets = Enemy.inRadius(pos, behavior.radius, Config.MaxVortexTargets)
					for _, e in ipairs(targets) do
						Enemy.pull(e, pos, behavior.tick + 0.25)
					end
					impact(cast, pos, targets, 1)
				end)
				task.wait(behavior.tick)
			end
			ctx.finish(vortex)
		end)
	end

	-- `count` bolts fanned evenly over `spread` degrees around the aim, each a Projectile's bolt.
	Exec.Barrage = function(cast, origin, dir)
		local behavior = cast.spell.behavior
		local speed = behavior.speed * cast.spell.element.speedMult
		for i = 1, behavior.count do
			local turn = behavior.count > 1 and (i - 1) / (behavior.count - 1) - 0.5 or 0
			ctx.spawnProjectile(cast, origin, CFrame.Angles(0, math.rad(behavior.spread * turn), 0) * dir, speed, behavior.range, behavior.hitRadius)
		end
	end

	-- A ring bursts out from the caster: everything in it is hit, then thrown outward.
	Exec.Nova = function(cast, _, dir)
		local behavior = cast.spell.behavior
		local center = cast.root.Position
		local pos = ctx.ground(center)
		send("nova", cast, { pos = pos, radius = behavior.radius })
		local targets = Enemy.inRadius(center, behavior.radius, Config.MaxBurstTargets)
		impact(cast, pos, targets, 1)
		for _, e in ipairs(targets) do
			local away = ctx.flat(e.root.Position - center)
			Enemy.knock(e, away.Magnitude > 0.1 and away.Unit or dir, behavior.knock)
		end
	end

	-- A wall `width` wide rolls `length` studs from the caster at `speed`, passing through enemies and hitting each once
	-- as its face goes by. ponytail: 2D test that ignores map geometry; add a wall test across its width if levels
	-- need walls to stop it.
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
				for _, e in ipairs(Enemy.list) do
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
				end
			end)
		end)
	end

	-- A slow orb drifts forward through enemies and hits everything within `radius` every `pulse` seconds, until a wall
	-- or its range stops it.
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
					impact(cast, orb.pos, Enemy.inRadius(orb.pos, behavior.radius, Config.MaxOrbTargets), 1)
				end)
			end
		end)
	end

	-- After `charge`, a ray from in front of the caster along the cast's direction hits everything on it every `tick`
	-- for `duration`. It follows the caster, stops at the first wall, and ends early if the caster dies or leaves.
	Exec.Beam = function(cast, _, dir)
		local behavior = cast.spell.behavior
		local beam = ctx.begin(cast, "Beam", Config.MaxBeamsPerPlayer, "beamEnd")
		if not beam then
			return
		end
		send("beam", cast, { id = beam.id, dir = dir, length = behavior.length, width = behavior.width, charge = behavior.charge, duration = behavior.duration, tick = behavior.tick })
		task.spawn(function()
			task.wait(behavior.charge)
			for _ = 1, math.floor(behavior.duration / behavior.tick + 1e-6) do -- as SpellFactory counts the ticks
				local root = cast.root
				local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
				if beam.done or not (hum and hum.Health > 0) then
					break
				end
				ctx.guard(function()
					local from = root.Position + dir * 2
					local wall = ctx.wallHit(from, dir * behavior.length)
					local length = wall and (wall.Position - from).Magnitude or behavior.length
					-- enemies whose body the ray touches, nearest first (ponytail: 2D test, assumes a flat arena)
					local found = {}
					for _, e in ipairs(Enemy.list) do
						local rel = e.root.Position - from
						local t = math.clamp(rel.X * dir.X + rel.Z * dir.Z, 0, length)
						local dx, dz = rel.X - dir.X * t, rel.Z - dir.Z * t
						local reach = behavior.width / 2 + e.def.radius
						if dx * dx + dz * dz <= reach * reach then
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
				end)
				task.wait(behavior.tick)
			end
			ctx.finish(beam, "beamEnd")
		end)
	end

	-- A circle marks the aimed spot; `delay` seconds later the meteor lands on it.
	Exec.Meteor = function(cast, origin, _, aim)
		local behavior = cast.spell.behavior
		local pos = ctx.targetPoint(origin, aim)
		send("meteor", cast, { pos = pos, radius = behavior.radius, delay = behavior.delay })
		task.delay(behavior.delay, function()
			send("burst", cast, { pos = pos, radius = behavior.radius, meteor = true })
			impact(cast, pos, Enemy.inRadius(pos, behavior.radius, Config.MaxBurstTargets), 1)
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
			impact(cast, pos, Enemy.inRadius(pos, behavior.dropRadius, Config.MaxRainTargets), 1)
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
