-- The shows of the ten mythic spells (wiki/entities/mythic-effects.md, since 2026-12-14): for each spell, what
-- Spectacle.luau adds at each of its moments, as a short recipe of that module's pieces. A recipe gets its show S
-- (S.unit is the moment's size in studs: a radius or a width; S.duration, S.length, S.speed and the like are whatever
-- else the moment knows) and the spell's palette P. Positions are studs in the show's own frame: x right, y up, z ahead.
--
-- The moments, and who starts them (SpellEffectsController): invoke (the 0.75 s before a tier 5 or 6 spell is cast, at
-- the caster), cast (at the caster, as it is cast), bolt (riding a projectile), impact (where one hits), charge and
-- beam (a beam gathering at the wand, then firing: the show looks down the beam), omen (a meteor's warning, for its
-- delay), burst (a burst or a meteor landing), finale (a storm's last blast), echo (an Echo's repeat), nova (round the
-- caster), wave (a wall rolling: the show looks the way it rolls), vortex (a storm, held until it ends).
local V = Vector3.new
local C = Color3.fromRGB
local TAU = math.pi * 2
local rng = Random.new()

local function rnd(a, b)
	return rng:NextNumber(a or 0, b or 1)
end

-- The degrees to turn a piece standing at (x, z) so that its own ahead points away from the show's middle.
local function outward(x, z)
	return math.deg(math.atan2(-x, z))
end

-- A shock over the ground: a thick ring with a wake, and a thin one running ahead of it.
local function shock(S, pos, r, color, hot, delay)
	S:image({ delay = delay, image = "ring_soft", pos = pos + V(0, 0.3, 0), size = { r * 0.5, r * 3.1 }, color = color, alpha = 0.1, life = 0.8, brightness = 2 })
	S:image({ delay = delay, image = "ring_sharp", pos = pos + V(0, 0.38, 0), size = { r * 0.3, r * 4.2 }, color = hot, alpha = 0, life = 0.6, brightness = 2.6 })
end

-- A blast: a dome of force, a white-hot heart, a drawn burst and rays facing the camera, and a light.
local function blast(S, pos, r, P, life)
	life = life or 0.8
	S:ball({ pos = pos, size = { r * 0.7, r * 2.3 }, material = "force", color = P.main, alpha = 0, life = life })
	S:ball({ pos = pos, size = { r * 0.5, r * 2.0 }, material = "neon", color = P.main, alpha = 0.55, life = life * 0.55 })
	S:ball({ pos = pos, size = { r * 0.25, r * 0.95 }, material = "neon", color = P.hot, alpha = 0.3, life = life * 0.3 })
	S:sign({ image = "burst", pos = pos + V(0, 5, 0), size = { r * 0.8, r * 2.3 }, color = P.hot, color2 = P.main, alpha = 0.1, life = 0.2, brightness = 2.6 })
	S:sign({ image = "rays", pos = pos + V(0, 5, 0), size = { r * 1.4, r * 3.4 }, color = P.accent, alpha = 0.35, life = life, spin = 35, brightness = 2 })
	S:sign({ image = "flare", pos = pos + V(0, 6, 0), size = { r * 1.2, r * 3 }, color = P.accent, alpha = 0.3, life = life * 0.7, brightness = 2.2 })
	S:light({ pos = pos + V(0, 9, 0), range = 60, brightness = { 5, 0 }, color = P.accent, life = life, alpha = { 0, 0 } })
end

-- Every mythic spell's invoke: rings close in on the caster and a thread of light climbs from them.
local function invoke(S, P)
	local T = S.duration or 0.75
	for i = 1, 3 do
		S:image({ delay = (i - 1) * T * 0.25, image = "ring_sharp", pos = V(0, 0.4 + i * 0.03, 0), size = { 24 - i * 3, 2 }, ease = "in",
			color = P.main, alpha = { 0.8, 0.1 }, life = T * 0.5, brightness = 2.4 })
	end
	S:beam({ from = V(0, 0, 0), to = V(0, 70, 0), width = { { 0.3, 2.6 }, { 0.3, 1.2 } }, texture = "flow_light", tile = 24, speed = 50,
		color = P.hot, colorEnd = P.main, life = T + 0.2, ease = "in", alpha = { 0.65, 0.1 }, brightness = 3 })
	S:sign({ image = "flare", pos = V(0, 3.2, 0), size = { 2, 17 }, ease = "in", color = P.hot, alpha = { 0.6, 0 }, life = T, brightness = 3 })
end

local Shows = {}

---------------------------------------------------------------- Heaven's Verdict (Light): a sigil in the sky, then the pillar
Shows.HeavensVerdict = {
	palette = { main = C(255, 210, 92), accent = C(255, 236, 170), hot = C(255, 252, 232) },
	invoke = invoke,
	omen = function(S, P)
		local r, T, sky = S.unit, S.duration, 38
		S:image({ image = "circle:dawn:outer", pos = V(0, 0.35, 0), size = { r * 0.3, r * 2.1 }, growBy = 0.3, life = T + 0.25, color = P.main,
			alpha = 0.1, fadeAt = 0.85, spin = 40, brightness = 2.4 })
		S:image({ image = "circle:dawn:inner", pos = V(0, 0.42, 0), size = { r * 0.2, r * 1.3 }, growBy = 0.3, life = T + 0.25, color = P.accent,
			alpha = 0.1, fadeAt = 0.85, spin = -70, brightness = 2.6 })
		S:image({ image = "ring_sharp", pos = V(0, 0.5, 0), size = { r * 3.8, r * 2.05 }, ease = "in", life = T, color = P.hot, alpha = { 0.7, 0 }, brightness = 3 })
		-- the sigil over it, facing whoever looks
		S:sign({ image = "rays", pos = V(0, sky, 0), size = { 10, 78 }, growBy = 0.5, life = T + 0.4, color = P.main, alpha = 0.45, fadeAt = 0.7, spin = 12 })
		S:sign({ image = "glow", pos = V(0, sky, 0), size = { 8, 44 }, growBy = 0.4, life = T + 0.4, color = P.accent, alpha = 0.35, fadeAt = 0.7 })
		S:sign({ image = "circle:dawn:outer", pos = V(0, sky, 0), size = { 4, 48 }, growBy = 0.35, ease = "back", life = T + 0.5, color = P.main,
			alpha = 0.05, fadeAt = 0.8, spin = 25, brightness = 3.2 })
		S:sign({ image = "circle:dawn:inner", pos = V(0, sky, 0), size = { 2, 29 }, growBy = 0.35, ease = "back", life = T + 0.5, color = P.hot,
			alpha = 0.05, fadeAt = 0.8, spin = -45, brightness = 3.4 })
		-- rays come down from it onto the circle, one after another
		for i = 1, 8 do
			local a, wait = i / 8 * TAU, 0.12 + i * 0.07
			S:beam({ delay = wait, from = V(math.cos(a) * 10, sky, math.sin(a) * 10), to = V(math.cos(a) * r * 0.93, 0.5, math.sin(a) * r * 0.93),
				width = { { 0.2, 1.4 }, { 0.2, 2.4 } }, texture = "flow_light", tile = 14, speed = 30, color = P.hot, colorEnd = P.main,
				life = T - wait + 0.15, alpha = 0.15, fadeAt = 0.85, fadeIn = 0.12 })
		end
		S:column({ delay = T - 0.45, pos = V(0, 0, 0), radius = { 0.1, 1.5 }, height = sky, ease = "in", color = P.hot, alpha = { 0.5, 0.2 }, life = 0.5 })
		S:light({ pos = V(0, 8, 0), range = { 10, 50 }, brightness = { 0, 3 }, ease = "in", color = P.main, life = T, alpha = { 0, 0 } })
	end,
	burst = function(S, P)
		local r = S.unit
		S:beam({ from = V(0, 0, 0), to = V(0, 96, 0), width = { { r * 1.6, r * 0.2 }, { r * 2.0, r * 0.4 } }, texture = "flow_light", tile = 64, speed = 110,
			color = P.hot, colorEnd = P.main, life = 1.3, alpha = 0, fadeAt = 0.45, brightness = 3.4 })
		S:beam({ from = V(0, 0, 0), to = V(0, 96, 0), width = { { r * 2.5, r * 0.6 }, { r * 2.9, r * 0.9 } }, texture = "flow_soft", tile = 70, speed = 70,
			color = P.main, colorEnd = P.main, life = 1.5, alpha = 0.35 })
		S:column({ pos = V(0, 0, 0), radius = { r * 0.5, r * 0.06 }, height = 96, color = P.hot, alpha = 0.15, life = 0.85 })
		for i = 1, 4 do -- rings of light climb it
			S:hoop({ delay = 0.04 + i * 0.09, move = { V(0, 1, 0), V(0, 40 + i * 7, 0) }, radius = { r * 0.95, r * 0.3 }, width = { 4.5, 1.5 }, texture = "flow_light",
				tile = 16, speed = 60, color = P.hot, colorEnd = P.main, brightness = 3, alpha = { 0.1, 1 }, life = 0.8, extra = true })
		end
		blast(S, V(0, 0, 0), r, P, 0.95)
		shock(S, V(0, 0, 0), r, P.main, P.hot)
		shock(S, V(0, 0, 0), r * 1.3, P.accent, P.hot, 0.14)
		S:image({ image = "circle:dawn:outer", pos = V(0, 0.45, 0), size = { r * 2.1, r * 2.6 }, color = P.hot, alpha = 0, life = 0.9, brightness = 3.4 })
		S:image({ image = "crack_glow", pos = V(0, 0.4, 0), size = r * 2.6, color = P.main, alpha = 0.15, fadeAt = 0.4, life = 2.4, brightness = 2.6 })
		-- shafts of light keep falling round it for a moment
		for i = 1, 10 do
			local a, d, wait = rnd(0, TAU), r * rnd(0.35, 0.95), 0.1 + i * 0.05
			local x, z = math.cos(a) * d, math.sin(a) * d
			S:beam({ delay = wait, from = V(x, 0, z), to = V(x, 64, z), width = { { 2.8, 0.2 }, { 3.6, 0.3 } }, texture = "flow_light", tile = 20, speed = 70,
				color = P.hot, colorEnd = P.main, life = 0.55, alpha = 0.1, extra = true })
			S:after(wait, function(s)
				s:stage("Strike", V(x, 0, z), 1.5)
			end)
		end
	end,
}

---------------------------------------------------------------- Singularity (Shadow): a black hole, then its collapse
local HOLE = 7.5 -- how high the hole hangs
Shows.Singularity = {
	palette = { main = C(140, 70, 250), accent = C(214, 160, 255), hot = C(246, 230, 255), dark = C(8, 4, 14) },
	invoke = invoke,
	vortex = function(S, P)
		local r = S.unit
		local heart = V(0, HOLE, 0)
		S:sign({ image = "glow", pos = heart, size = { 4, 34 }, color = P.main, alpha = 0.35, hold = true, grow = 0.6, brightness = 2.2 })
		S:ball({ pos = heart, size = { 0.5, 9.5 }, material = "plain", color = P.dark, hold = true, grow = 0.55, ease = "back", pulse = 0.05, pulseRate = 7, out = 0.14 })
		S:image({ image = "swirl", pos = V(0, HOLE - 0.5, 0), size = { 2, r * 2.4 }, color = P.main, alpha = 0.35, spin = -150, hold = true, grow = 0.9, brightness = 2 })
		S:image({ image = "swirl", pos = heart, size = { 2, r * 1.5 }, color = P.accent, alpha = 0.1, spin = -270, hold = true, grow = 0.7, brightness = 2.8 })
		S:mesh({ mesh = "Torus", centred = true, pos = heart, height = { 2, 15 }, lean = 18, spin = 220, color = P.accent, alpha = 0.1, hold = true, grow = 0.6 })
		S:mesh({ mesh = "Torus", centred = true, pos = heart, height = { 2, 21 }, lean = -32, roll = 20, spin = -160, color = P.main, alpha = 0.3, hold = true, grow = 0.7 })
		-- its disc: streaks of light circling the hole, tipped a little
		S:hoop({ pos = heart, radius = { 2, 9 }, width = 5.5, flare = 90, tilt = 14, texture = "flow_soft", tile = 12, speed = 46, color = P.accent, colorEnd = P.main,
			brightness = 2.4, alpha = 0.15, hold = true, grow = 0.6 })
		S:hoop({ pos = heart, radius = { 2, 13.5 }, width = 4, flare = 90, tilt = 14, texture = "flow_wind", tile = 14, speed = -64, color = P.hot, colorEnd = P.accent,
			brightness = 2.6, alpha = 0.2, hold = true, grow = 0.75 })
		-- on the ground: the field that drags, and a ring closing in with every tick
		S:image({ image = "swirl", pos = V(0, 0.35, 0), size = { r * 0.5, r * 2.1 }, color = P.main, alpha = 0.55, spin = -90, hold = true, grow = 0.6 })
		S:every(0.5, function(s)
			s:image({ image = "ring_sharp", pos = V(0, 0.46, 0), size = { r * 2.3, r * 0.2 }, ease = "in", color = P.accent, alpha = { 0.75, 0.05 }, life = 0.5, brightness = 2.4 })
		end)
		-- streaks falling into it from the rim
		S:every(0.11, function(s)
			local a = rnd(0, TAU)
			local from = V(math.cos(a) * r, rnd(1, 6), math.sin(a) * r)
			s:beam({ from = { from, from:Lerp(heart, 0.85) }, to = { from:Lerp(heart, 0.25), heart }, ease = "in", width = { { 0.9, 0.2 }, { 0.3, 0.05 } },
				texture = "flow_soft", tile = 9, color = P.accent, colorEnd = P.main, life = 0.38, alpha = { 0.2, 0.6 }, extra = true })
		end)
		S:light({ pos = heart, range = { 8, 46 }, brightness = { 0, 2.6 }, color = P.main, hold = true, grow = 0.6 })
	end,
	finale = function(S, P)
		local r = S.unit
		-- it falls in on itself for a blink, then goes
		S:image({ image = "ring_sharp", pos = V(0, 0.5, 0), size = { r * 2.4, 0.5 }, ease = "in", color = P.hot, alpha = { 0.3, 0 }, life = 0.14, brightness = 3 })
		S:ball({ pos = V(0, HOLE, 0), size = { 9.5, 0.5 }, ease = "in", material = "plain", color = P.dark, alpha = { 0, 0 }, life = 0.14 })
		S:after(0.14, function(s)
			s:ball({ pos = V(0, 3, 0), size = { 1, r * 1.9 }, material = "plain", color = P.dark, alpha = 0, fadeAt = 0.3, life = 0.5 })
			blast(s, V(0, 2, 0), r, P, 1)
			shock(s, V(0, 0, 0), r, P.main, P.hot)
			shock(s, V(0, 0, 0), r * 1.35, P.accent, P.hot, 0.13)
			s:image({ image = "swirl", pos = V(0, 0.5, 0), size = { r * 0.6, r * 3.2 }, color = P.main, alpha = 0.2, life = 1.1, spin = 300, brightness = 2.2 })
			s:image({ image = "crack_glow", pos = V(0, 0.42, 0), size = r * 2.6, color = P.accent, alpha = 0.15, fadeAt = 0.4, life = 2.4, brightness = 2.6 })
			for i = 1, 6 do -- rings thrown off as it goes
				s:mesh({ delay = i * 0.03, mesh = "Torus", centred = true, pos = V(0, 4, 0), height = { 6, r * (1.2 + i * 0.25) }, lean = rnd(-50, 50), roll = rnd(-50, 50),
					spin = 200, color = P.accent, alpha = 0.2, life = 0.7, extra = true })
			end
			s:chips(V(0, 0, 0), r * 0.5, 22)
		end)
	end,
}

---------------------------------------------------------------- Thunder Cage (Lightning): bars rise, then it slams shut
Shows.ThunderCage = {
	palette = { main = C(176, 104, 255), accent = C(226, 204, 255), hot = C(250, 244, 255) },
	invoke = invoke,
	omen = function(S, P)
		local r, T = S.unit, S.duration
		local bars, tall = 12, 17
		S:image({ image = "circle:storm:outer", pos = V(0, 0.35, 0), size = { r * 0.4, r * 2.1 }, growBy = 0.5, life = T + 0.3, color = P.main, alpha = 0.1,
			fadeAt = 0.8, spin = 80, brightness = 2.6 })
		S:image({ image = "ring_sharp", pos = V(0, tall, 0), size = { r * 0.5, r * 2.05 }, growBy = 0.5, life = T + 0.3, color = P.hot, alpha = 0.2, fadeAt = 0.85, brightness = 3 })
		for i = 1, bars do
			local a, wait = i / bars * TAU, (i - 1) * 0.02
			local x, z = math.cos(a) * r, math.sin(a) * r
			local b = (i % bars + 1) / bars * TAU
			local x2, z2 = math.cos(b) * r, math.sin(b) * r
			S:mesh({ delay = wait, mesh = "Spike", pos = V(x, 0, z), height = tall, wide = 0.36, yaw = rnd(0, 360), rise = 0.16, sink = 0.25,
				life = T + 0.5 - wait, color = P.main, alpha = { 0.25, 0.5 } })
			-- the cage's chains: lightning from each bar to the next, at two heights
			for level, speed in { [0.3] = -34, [0.62] = 44 } do
				S:beam({ delay = 0.12 + wait, from = V(x, tall * level, z), to = V(x2, tall * level, z2), width = { { 2.2, 2.8 }, { 2.2, 2.8 } }, texture = "flow_bolt",
					tile = 9, speed = speed, color = P.accent, colorEnd = P.main, emission = 0.7, life = T + 0.3 - wait, alpha = 0.2, fadeAt = 0.8, brightness = 1.5 })
			end
		end
		S:light({ pos = V(0, 6, 0), range = { 10, 42 }, brightness = { 0, 3 }, ease = "in", color = P.main, life = T, alpha = { 0, 0 } })
	end,
	burst = function(S, P)
		local r = S.unit
		S:beam({ from = V(0, 0, 0), to = V(5, 84, -4), width = { { 10, 1 }, { 7, 0.5 } }, texture = "flow_bolt", tile = 28, speed = 90, color = P.hot,
			colorEnd = P.accent, life = 0.42, alpha = 0, brightness = 4 })
		S:beam({ from = V(0, 0, 0), to = V(5, 84, -4), width = { { 16, 2 }, { 11, 1 } }, texture = "flow_soft", tile = 30, color = P.main, colorEnd = P.main,
			life = 0.55, alpha = 0.3 })
		for i = 1, 6 do
			local a = i / 6 * TAU + rnd(0, 0.5)
			S:after(0.04 * i, function(s)
				s:stage("Strike", V(math.cos(a) * r * 0.55, 0, math.sin(a) * r * 0.55), 1.3)
			end)
		end
		blast(S, V(0, 0, 0), r, P, 0.6)
		shock(S, V(0, 0, 0), r, P.main, P.hot)
		S:image({ image = "crack_glow", pos = V(0, 0.4, 0), size = r * 2.4, color = P.accent, alpha = 0.1, fadeAt = 0.3, life = 1.7, brightness = 2.6 })
	end,
}

---------------------------------------------------------------- Worldbreaker (Earth): a fissure and a line of spires
Shows.Worldbreaker = {
	palette = { main = C(255, 158, 52), accent = C(255, 218, 140), hot = C(255, 244, 214), rock = C(150, 122, 96), dark = C(30, 18, 12), ember = C(230, 70, 20) },
	invoke = invoke,
	wave = function(S, P)
		local w, L, speed = S.unit, S.length, S.speed
		local T = L / speed
		local stay = T + 2.6
		-- the crack runs out with the wall and stays a while: scorched ground, magma in it, its edge white-hot
		S:beam({ from = V(0, 0.32, 0), to = { V(0, 0.32, 2), V(0, 0.32, L) }, ease = "linear", growBy = T / stay, width = { { w * 0.95, w * 0.95 }, { w * 0.95, w * 0.95 } },
			texture = "flow_dark", tile = 34, color = P.dark, colorEnd = P.dark, emission = 0, brightness = 1, axis = V(1, 0, 0), life = stay, alpha = 0.3, fadeAt = 0.6 })
		S:beam({ from = V(0, 0.36, 0), to = { V(0, 0.36, 2), V(0, 0.36, L) }, ease = "linear", growBy = T / stay, width = { { w * 0.42, w * 0.42 }, { w * 0.42, w * 0.42 } },
			texture = "flow_fire", tile = 26, speed = 5, color = P.main, colorEnd = P.ember, emission = 0.8, axis = V(1, 0, 0), life = stay, alpha = 0.3, fadeAt = 0.45,
			brightness = 2 })
		S:beam({ from = V(0, 0.4, 0), to = { V(0, 0.4, 2), V(0, 0.4, L) }, ease = "linear", growBy = T / stay, width = { { w * 0.7, w * 0.7 }, { w * 0.7, w * 0.7 } },
			texture = "fissure", tile = 24, color = P.main, colorEnd = P.accent, axis = V(1, 0, 0), life = stay, alpha = 0, fadeAt = 0.5, brightness = 3.2 })
		S:image({ image = "ring_soft", pos = V(0, 0.45, 3), size = { 4, w * 2.6 }, color = P.accent, alpha = 0.1, life = 0.6 })
		S:light({ pos = V(0, 6, 8), range = 44, brightness = { 3.5, 0 }, color = P.main, life = stay * 0.6, alpha = { 0, 0 } })
		-- spires burst up along it as the wall passes, left and right in turn
		local n = math.floor(L / 6.5)
		for i = 1, n do
			local d = i * 6.5 - 2
			local side = if i % 2 == 0 then 1 else -1
			local x, tall, wait = side * rnd(1.4, 1.4 + w * 0.26), rnd(9, 17), d / speed
			S:mesh({ delay = wait, mesh = "Spire", pos = V(x, 0, d), height = tall, wide = rnd(0.7, 1), roll = side * rnd(6, 20), lean = rnd(4, 16), rise = 0.13,
				sink = 0.45, life = rnd(1.5, 2.2), material = "rock", color = P.rock, alpha = { 0, 0 } })
			S:mesh({ delay = wait + 0.03, mesh = "Spike", pos = V(x - side * 1.6, 0, d + 1.2), height = tall * 0.7, wide = 0.8, roll = -side * rnd(6, 16), rise = 0.1,
				sink = 0.3, life = 1.2, color = P.main, color2 = P.accent, alpha = { 0.05, 0.4 }, extra = i % 2 == 0 })
			S:after(wait, function(s)
				s:stage("Impact", V(x, 1, d), 1.5)
				if i % 3 == 0 then
					s:chips(V(x, 0, d), 3, 4)
				end
			end)
		end
	end,
}

---------------------------------------------------------------- Tempest Ascendant (Wind): a tornado round the caster
Shows.TempestAscendant = {
	palette = { main = C(236, 255, 246), accent = C(150, 235, 192), hot = C(255, 255, 255) },
	invoke = invoke,
	nova = function(S, P)
		local r = S.unit
		-- the funnel: hoops of wind racing round it, wider as they climb, each circling a little off the one under it
		for i = 0, 10 do
			local y = 1.5 + i * 5
			local radius = 3.5 + y * 0.4
			S:hoop({ delay = i * 0.03, pos = V(0, y, 0), orbit = { 0.4 + i * 0.2, 240, i * 74 }, radius = { radius * 0.4, radius }, width = 3 + y * 0.1, flare = 22,
				texture = "flow_wind", tile = 12 + y * 0.3, speed = 70 + i * 6, color = P.main, colorEnd = P.accent, emission = 0.9, brightness = 2.4,
				alpha = 0.05, fadeAt = 0.55, life = 1.75 })
			if i % 2 == 0 then -- its body, between them
				S:hoop({ delay = i * 0.03, pos = V(0, y + 2.5, 0), radius = { radius * 0.4, radius + 1 }, width = 7 + y * 0.12, flare = 22, texture = "flow_soft",
					tile = 20 + y * 0.4, speed = 50, color = P.accent, colorEnd = P.accent, emission = 0.6, brightness = 1.6, alpha = 0.45, fadeAt = 0.5,
					life = 1.65, extra = true })
			end
		end
		S:mesh({ mesh = "Funnel", pos = V(0, 0, 0), height = { 6, 48 }, wide = 0.4, spin = -560, material = "force", color = P.main, alpha = 0.55, fadeAt = 0.5, life = 1.5 }) -- its heart
		S:image({ image = "swirl", pos = V(0, 0.45, 0), size = { r * 0.3, r * 1.5 }, spin = 320, color = P.main, alpha = 0.2, fadeAt = 0.5, life = 1.5, brightness = 2.4 })
		S:chips(V(0, 0, 0), r * 0.35, 16)
		for i = 1, 10 do -- streaks racing up its side
			local a = i / 10 * TAU
			local c, s = math.cos(a), math.sin(a)
			S:beam({ delay = i * 0.02, from = V(c * 4, 0.5, s * 4), to = V(c * 22, 52, s * 22), width = { { 1.5, 3 }, { 4, 7 } }, texture = "flow_wind", tile = 18,
				speed = 70, color = P.main, colorEnd = P.accent, life = 1.2, alpha = 0.25, fadeAt = 0.4, emission = 0.8, extra = i % 2 == 0 })
		end
		for i = 1, 8 do -- arcs of wind circling up it
			S:mesh({ mesh = "Blade", centred = true, pos = V(0, 3 + i * 3.2, 0), orbit = { r * 0.3 + i * 1.3, 300 + i * 18, i * 45 }, height = { 6, 13 }, color = P.hot,
				alpha = 0.1, life = 1.3 })
		end
		shock(S, V(0, 0, 0), r * 0.8, P.accent, P.hot)
		shock(S, V(0, 0, 0), r, P.main, P.hot, 0.15)
		for i = 1, 14 do -- gusts racing out over the ground
			local a = i / 14 * TAU
			local c, s = math.cos(a), math.sin(a)
			S:beam({ from = V(c * 3, 0.5, s * 3), to = V(c * r, 0.5, s * r), width = { { 1, 1 }, { 5, 5 } }, texture = "flow_wind", tile = 16, speed = 60, axis = V(-s, 0, c),
				color = P.main, colorEnd = P.accent, life = 0.7, alpha = 0.2, emission = 0.6 })
		end
		S:sign({ image = "burst", pos = V(0, 6, 0), size = { r, r * 2.6 }, color = P.hot, alpha = 0.2, life = 0.22, brightness = 3 })
		S:light({ pos = V(0, 8, 0), range = 50, brightness = { 4, 0 }, color = P.accent, life = 0.8, alpha = { 0, 0 } })
	end,
	echo = function(S, P) -- the tornado's second blast
		local r = S.unit
		shock(S, V(0, 0, 0), r, P.accent, P.hot)
		S:image({ image = "swirl", pos = V(0, 0.5, 0), size = { r * 0.5, r * 2.4 }, spin = -400, color = P.main, alpha = 0.2, life = 0.8, brightness = 2.2 })
		for i = 0, 4 do -- a second, lower funnel, turning the other way
			local y = 2 + i * 5
			S:hoop({ delay = i * 0.03, pos = V(0, y, 0), radius = { 3, 5 + y * 0.55 }, width = 3.5, flare = 28, texture = "flow_wind", tile = 14, speed = -90,
				color = P.main, colorEnd = P.accent, emission = 0.9, brightness = 2.2, alpha = 0.1, fadeAt = 0.4, life = 0.85 })
		end
	end,
}

---------------------------------------------------------------- Tsunami (Water): a wall of water that rolls with the wave
Shows.Tsunami = {
	palette = { main = C(36, 120, 232), accent = C(70, 226, 216), hot = C(236, 252, 255) },
	rides = { wave = true }, -- its wave show moves with the wave's front
	invoke = invoke,
	wave = function(S, P) -- the show rides the wave's front; SpellEffectsController stops it when the wave has run
		local w, L, speed = S.unit, S.length, S.speed
		local T = L / speed
		local panels, tall = 13, 22
		local wide = w / panels * 2 -- each overlaps its neighbours by half: a flow image fades at its sides
		for i = 1, panels do
			local u = (i - 0.5) / panels * 2 - 1 -- -1 at its left end, 1 at its right
			local x, z = u * w / 2, 5 * (1 - u * u) - 3 -- its middle runs ahead: a crescent
			local h = tall * (0.6 + 0.4 * (1 - u * u))
			S:beam({ from = V(x, 0, z), to = V(x, h, z + 1.4), width = { { wide, wide }, { wide, wide } }, texture = "flow_water", tile = 12, speed = 15, axis = V(1, 0, 0),
				color = P.main, colorEnd = P.accent, shape = { 0.05, 0.1, 0.4 }, emission = 0.35, brightness = 1.7, alpha = 0.05, hold = true, follow = true, grow = 0.35 })
			-- the crest: foam curling over its top, ahead of it
			S:beam({ from = V(x, h - 1.6, z + 0.9), to = V(x, h + 1.4, z + 4.6), width = { { wide, wide }, { wide, wide } }, texture = "flow_soft", tile = 6, speed = 10,
				axis = V(1, 0, 0), color = P.hot, colorEnd = P.hot, shape = { 0.25, 0, 0.75 }, emission = 0.6, alpha = 0.05, hold = true, follow = true, grow = 0.4 })
		end
		-- foam at its foot, and the water it leaves behind it
		S:beam({ from = V(-w / 2, 0.6, 0.5), to = V(w / 2, 0.6, 0.5), width = { { 6, 6 }, { 6, 6 } }, texture = "flow_soft", tile = 10, speed = 8, axis = V(0, 0, 1),
			color = P.hot, colorEnd = P.hot, emission = 0.6, alpha = 0.2, hold = true, follow = true })
		S:beam({ from = V(0, 0.35, 0), to = { V(0, 0.35, 1), V(0, 0.35, L) }, ease = "linear", growBy = T / (T + 1.2), width = { { w, w }, { w, w } }, texture = "flow_water",
			tile = 22, speed = 12, axis = V(1, 0, 0), color = P.main, colorEnd = P.accent, emission = 0.2, life = T + 1.2, alpha = 0.45, fadeAt = 0.6 })
		S:light({ pos = V(0, 8, 2), range = 46, brightness = { 0, 2.2 }, color = P.accent, hold = true, follow = true, grow = 0.3 })
		S:every(0.16, function(s) -- spray thrown up along it
			s:stage("Impact", V(rnd(-0.5, 0.5) * w, 2, 2.5), 1.7)
		end)
		S.onStop = function(s) -- it breaks where its run ends
			shock(s, V(0, 0, 2), w * 0.45, P.accent, P.hot)
			for i = -1, 1 do
				s:stage("Burst", V(i * w * 0.3, 1, 3), 1.6)
			end
			s:ball({ pos = V(0, 0, 2), size = { w * 0.3, w * 0.9 }, material = "glass", color = P.accent, alpha = 0.3, life = 0.6 })
		end
	end,
}

---------------------------------------------------------------- Briarheart Eruption (Nature): a crown of thorns
Shows.BriarheartEruption = {
	palette = { main = C(70, 190, 70), accent = C(190, 240, 80), hot = C(240, 255, 204), dark = C(24, 74, 30), deep = C(32, 104, 42), vine = C(16, 46, 20),
		rose = C(255, 70, 112) },
	invoke = invoke,
	omen = function(S, P)
		local r, T = S.unit, S.duration
		S:image({ image = "circle:grove:outer", pos = V(0, 0.35, 0), size = { r * 0.4, r * 2.1 }, growBy = 0.5, life = T + 0.3, color = P.accent, alpha = 0.1,
			fadeAt = 0.8, spin = 60, brightness = 2.4 })
		S:image({ image = "circle:grove:inner", pos = V(0, 0.42, 0), size = { r * 0.2, r * 1.2 }, growBy = 0.5, life = T + 0.3, color = P.main, alpha = 0.1,
			fadeAt = 0.8, spin = -90, brightness = 2.4 })
		S:image({ image = "crack_glow", pos = V(0, 0.48, 0), size = { r * 0.5, r * 2.2 }, ease = "in", color = P.accent, alpha = { 0.6, 0.1 }, life = T, brightness = 2.6 })
		S:hoop({ pos = V(0, 0.6, 0), radius = { r * 0.3, r * 0.97 }, width = 6, flare = 90, texture = "flow_briar", tile = 12, speed = 6, color = P.vine, colorEnd = P.vine,
			emission = 0, brightness = 1, alpha = 0.05, fadeAt = 0.85, life = T + 0.3, growBy = 0.7 }) -- briars creep out along the ground
		for _ = 1, 16 do -- the first thorns break the ground
			local a, d = rnd(0, TAU), r * rnd(0.3, 0.95)
			S:mesh({ delay = T * rnd(0.4, 0.65), mesh = "Thorn", pos = V(math.cos(a) * d, 0, math.sin(a) * d), height = rnd(1.4, 3), yaw = rnd(0, 360), rise = 0.15,
				life = T * 0.6, material = "plain", color = P.dark, alpha = { 0, 0 }, extra = true })
		end
		S:light({ pos = V(0, 5, 0), range = { 10, 40 }, brightness = { 0, 2.4 }, ease = "in", color = P.accent, life = T, alpha = { 0, 0 } })
	end,
	burst = function(S, P)
		local r = S.unit
		local function crown(count, radius, low, high, lean, wait)
			for i = 1, count do
				local a = (i + rnd(-0.2, 0.2)) / count * TAU
				local x, z, tall = math.cos(a) * radius, math.sin(a) * radius, rnd(low, high)
				local after = wait + rnd(0, 0.06)
				S:mesh({ delay = after, mesh = "Thorn", pos = V(x, 0, z), height = tall, wide = 1.2, yaw = outward(x, z), lean = lean + rnd(0, 8), rise = 0.2,
					sink = 0.5, life = rnd(2.9, 3.4), material = "plain", color = P.dark, color2 = P.deep, alpha = { 0, 0 } })
				-- a bloom opens near each thorn's tip
				local reach = 1 + tall * 0.36 / math.max(radius, 1)
				S:sign({ delay = after + 0.28, image = "flare", pos = V(x * reach, tall * 0.9, z * reach), size = { 1, 5.5 }, color = P.rose, alpha = 0.1,
					fadeAt = 0.6, life = 2.3, pulse = 0.15, extra = true })
			end
		end
		crown(13, r * 0.82, 15, 20, 16, 0)
		crown(8, r * 0.45, 20, 26, 8, 0.06)
		S:mesh({ mesh = "Thorn", pos = V(0, 0, 0), height = 31, wide = 1.35, rise = 0.25, sink = 0.5, life = 3.3, material = "plain", color = P.dark, color2 = P.deep, alpha = { 0, 0 } })
		-- briars wind round the crown, and its sap glows between the thorns
		for i, y in { 3, 8, 14 } do
			S:hoop({ delay = 0.1 + i * 0.05, pos = V(0, y, 0), radius = { r * 0.3, r * (0.98 - i * 0.09) }, width = 9, flare = 10, tilt = rnd(-8, 8), roll = rnd(-8, 8),
				texture = "flow_briar", tile = 15, speed = if i % 2 == 0 then -4 else 4, color = P.vine, colorEnd = P.vine, emission = 0, brightness = 1, alpha = 0,
				fadeAt = 0.82, life = 3.1, ease = "back" })
		end
		S:hoop({ delay = 0.12, pos = V(0, 1.2, 0), radius = { r * 0.3, r * 1.02 }, width = 5, flare = 78, texture = "flow_briar", tile = 12, speed = 9, color = P.accent,
			colorEnd = P.accent, brightness = 2.6, alpha = 0.1, fadeAt = 0.6, life = 2.6 })
		for i = 1, 7 do
			local a = (i + rnd(-0.3, 0.3)) / 7 * TAU
			S:mesh({ delay = 0.05 + rnd(0, 0.1), mesh = "Spike", pos = V(math.cos(a) * r * 0.62, 0, math.sin(a) * r * 0.62), height = rnd(9, 15), wide = 0.75, yaw = rnd(0, 360),
				lean = rnd(0, 10), rise = 0.16, sink = 0.4, life = rnd(1.4, 2), color = P.accent, color2 = P.main, alpha = { 0.2, 0.55 }, extra = true })
		end
		blast(S, V(0, 0, 0), r, P, 0.6)
		shock(S, V(0, 0, 0), r, P.accent, P.hot)
		S:image({ image = "crack_glow", pos = V(0, 0.4, 0), size = r * 2.5, color = P.accent, alpha = 0.05, fadeAt = 0.5, life = 3, brightness = 2.6 })
	end,
}

---------------------------------------------------------------- Astral Barrage (Arcane): star comets
Shows.AstralBarrage = {
	palette = { main = C(255, 100, 200), accent = C(190, 120, 255), hot = C(255, 236, 250) },
	invoke = invoke,
	cast = function(S, P)
		S:sign({ image = "circle:astral:outer", pos = V(0, 4.5, -1.5), size = { 2, 16 }, ease = "back", life = 0.95, color = P.main, alpha = 0.1, fadeAt = 0.6,
			spin = 90, brightness = 3 })
		S:sign({ image = "circle:astral:inner", pos = V(0, 4.5, -1.5), size = { 1, 9.5 }, ease = "back", life = 0.95, color = P.hot, alpha = 0.1, fadeAt = 0.6,
			spin = -140, brightness = 3.2 })
		for i = 1, 9 do -- the stars gather round the caster before they fly
			S:mesh({ mesh = "Star", centred = true, pos = V(0, 3.5 + i % 3, 0), orbit = { 3.2 + (i % 3) * 0.9, 520, i * 40 }, height = { 0.3, 1.8 }, spin = 300,
				color = P.hot, alpha = 0, fadeAt = 0.75, life = 0.45 + i * 0.07 })
		end
		S:light({ pos = V(0, 4, 0), range = 22, brightness = { 3, 0 }, color = P.main, life = 0.8, alpha = { 0, 0 } })
	end,
	bolt = function(S, P) -- rides each comet until it lands
		S:sign({ image = "glow", size = { 1, 5.5 }, color = P.accent, alpha = 0.4, hold = true, follow = true, grow = 0.15 })
		S:sign({ image = "flare", size = { 1, 7.5 }, color = P.main, alpha = 0.15, hold = true, follow = true, grow = 0.15, pulse = 0.2, pulseRate = 22, brightness = 3 })
		S:mesh({ mesh = "Star", centred = true, height = { 0.4, 2.7 }, spin = 540, color = P.hot, hold = true, follow = true, grow = 0.15, out = 0.1 })
		S:trail({ host = S.host, width = 2.4, seconds = 0.75, color = P.hot, colorEnd = P.accent, texture = "flow_soft" })
	end,
	impact = function(S, P)
		S:sign({ image = "burst", size = { 2, 12 }, color = P.hot, color2 = P.main, alpha = 0, life = 0.22, brightness = 4 })
		S:sign({ image = "flare", size = { 4, 17 }, color = P.main, alpha = 0.1, life = 0.4, brightness = 3 })
		S:sign({ image = "ring_sharp", size = { 1, 14 }, color = P.accent, alpha = 0.1, life = 0.4 })
		for i = 1, 4 do -- stars thrown off
			local a = i / 4 * TAU + rnd(0, 1)
			S:mesh({ mesh = "Star", centred = true, move = { V(0, 0, 0), V(math.cos(a) * 6, rnd(1, 5), math.sin(a) * 6) }, height = { 1.6, 0.3 }, spin = 600,
				color = P.hot, alpha = 0, fadeAt = 0.5, life = 0.45, extra = true })
		end
		S:light({ range = 20, brightness = { 4, 0 }, color = P.main, life = 0.35, alpha = { 0, 0 } })
	end,
}

---------------------------------------------------------------- Dragon's Breath (Fire): a cone of fire down the beam
Shows.DragonsBreath = {
	palette = { main = C(255, 92, 22), accent = C(255, 172, 52), hot = C(255, 240, 200), dark = C(110, 24, 10), ember = C(214, 40, 12) },
	invoke = invoke,
	beam = function(S, P) -- the show looks down the beam and follows it; S.reach is how far it gets this frame
		local w, flare = S.unit, S.flare or 0
		local wideEnd = w + 2 * flare * S.length
		local function far(s)
			return V(0, 0, s.reach or s.length)
		end
		-- the fire: deep red at its edge, orange inside it, a white-hot heart. Each thins out to nothing at its far end:
		-- seen from there, a camera-facing beam's wide end would stand up like a curtain
		S:beam({ from = V(0, 0, 0.5), to = far, width = { { w * 1.15, w * 1.15 }, { wideEnd * 1.25, wideEnd * 1.25 } }, texture = "flow_fire", tile = 50, speed = 34,
			color = P.main, colorEnd = P.ember, emission = 0.45, shape = { 0.3, 0.1, 1 }, alpha = 0.1, hold = true, follow = true, grow = 0.2, brightness = 1.8 })
		S:beam({ from = V(0, 0, 0.5), to = far, width = { { w * 0.9, w * 0.9 }, { wideEnd, wideEnd } }, texture = "flow_fire", tile = 38, speed = 46,
			color = P.accent, colorEnd = P.main, emission = 0.8, shape = { 0.25, 0, 0.92 }, alpha = 0.05, hold = true, follow = true, grow = 0.2, brightness = 2.2 })
		S:beam({ from = V(0, 0, 0.5), to = far, width = { { w * 0.4, w * 0.4 }, { wideEnd * 0.4, wideEnd * 0.4 } }, texture = "flow_soft", tile = 30, speed = 60,
			color = P.hot, colorEnd = P.accent, shape = { 0.1, 0.2, 1 }, alpha = 0.2, hold = true, follow = true, grow = 0.2, brightness = 2.4 })
		S:every(0.2, function(s) -- rings of flame run down it, widening with it
			local reach = s.reach or s.length
			s:hoop({ move = { V(0, 0, 2), V(0, 0, reach * 0.92) }, tilt = 90, radius = { w * 0.6, (w / 2 + flare * reach) * 1.05 }, width = { 1.6, 3.6 }, texture = "flow_fire",
				tile = 9, speed = 30, color = P.accent, colorEnd = P.main, emission = 0.8, brightness = 2.2, alpha = { 0.15, 1 }, ease = "linear", life = 0.5,
				follow = true, extra = true })
		end)
		S:sign({ image = "flare", pos = V(0, 0, 1), size = { 3, 12 }, color = P.accent, alpha = 0.1, hold = true, follow = true, pulse = 0.2, pulseRate = 30 })
		S:light({ pos = V(0, 2, 10), range = 34, brightness = { 0, 2.2 }, color = P.main, hold = true, follow = true, grow = 0.2 })
		S:every(0.15, function(s) -- gouts of flame inside the cone
			local d = rnd(0.35, 0.95) * (s.reach or s.length)
			local half = (w / 2 + flare * d) * 0.8
			s:stage("Impact", V(rnd(-1, 1) * half, rnd(-1, 2), d), rnd(1.4, 2.2))
		end)
	end,
}

---------------------------------------------------------------- Glacial Lance (Frost): one strike the length of the arena
Shows.GlacialLance = {
	palette = { main = C(110, 200, 255), accent = C(200, 240, 255), hot = C(245, 252, 255) },
	invoke = invoke,
	charge = function(S, P) -- at the wand, while it gathers
		local T = S.duration
		for i = 1, 3 do
			S:sign({ delay = (i - 1) * T * 0.28, image = "ring_sharp", size = { 17 - i * 2, 1 }, ease = "in", color = P.accent, alpha = { 0.7, 0 }, life = T * 0.42, follow = true })
		end
		S:sign({ image = "flare", size = { 1, 10 }, ease = "in", color = P.hot, alpha = { 0.4, 0 }, life = T, follow = true, brightness = 3 })
	end,
	beam = function(S, P) -- as it fires: the show looks down the line it was fired along
		local L = S.reach or S.length
		S:mesh({ mesh = "Lance", centred = true, move = { V(0, 0, 8), V(0, 0, math.max(L - 10, 9)) }, lean = 90, height = 28, wide = 0.6, color = P.hot, color2 = P.main,
			alpha = { 0, 0.3 }, life = 0.16 })
		S:beam({ from = V(0, 0, 0), to = V(0, 0, L), width = { { 5, 0.4 }, { 4, 0.3 } }, texture = "flow_light", tile = 40, speed = 200, color = P.hot, colorEnd = P.accent,
			life = 0.6, alpha = 0, brightness = 3.2 })
		S:beam({ from = V(0, 0, 0), to = V(0, 0, L), width = { { 11, 1 }, { 9, 1 } }, texture = "flow_soft", tile = 60, color = P.main, colorEnd = P.main, life = 0.85, alpha = 0.3 })
		S:sign({ image = "flare", pos = V(0, 0, 1), size = { 6, 26 }, color = P.hot, alpha = 0.1, life = 0.32, brightness = 3 })
		for _, d in { 14, 40, 75, 115 } do -- rings blown open along its way
			if d < L then
				S:image({ delay = d / 1100, image = "ring_sharp", pos = V(0, 0, d), tilt = 90, size = { 2, 16 }, color = P.accent, alpha = 0, life = 0.42, brightness = 2.6 })
			end
		end
		if S.level then -- over level ground, ice bursts up under its whole length
			local drop = S.drop or 2.6 -- how far the ground is under the line
			for i = 1, math.floor(L / 8) do
				local d = i * 8 - 3
				local side = if i % 2 == 0 then 1 else -1
				S:mesh({ delay = d / 1100 + 0.02, mesh = "Spike", pos = V(side * rnd(1, 3.2), -drop, d), height = rnd(5, 10), wide = 0.8, roll = side * rnd(10, 24),
					lean = 22, rise = 0.09, sink = 0.3, life = rnd(1.3, 1.8), material = "ice", color = P.accent, alpha = { 0.15, 0.15 }, extra = i % 2 == 0 })
			end
		end
		-- where it ends
		S:sign({ image = "burst", pos = V(0, 0, L), size = { 3, 17 }, color = P.hot, alpha = 0, life = 0.25, brightness = 4 })
		S:image({ image = "ring_soft", pos = V(0, 0, L - 0.5), tilt = 90, size = { 2, 24 }, color = P.accent, alpha = 0.1, life = 0.5 })
		S:after(L / 1100 + 0.02, function(s)
			s:stage("Burst", V(0, -1, L), 1.3)
		end)
		S:light({ pos = V(0, 1, 6), range = 40, brightness = { 5, 0 }, color = P.main, life = 0.5, alpha = { 0, 0 } })
	end,
}

return Shows
