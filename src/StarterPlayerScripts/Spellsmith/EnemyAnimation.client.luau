-- Only the artwork is posed locally. Movement, range checks and impact times belong to EnemyService.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local rigs, pending = {}, {}
local TAG = "SpellsmithEnemyRig"
local angle = CFrame.Angles

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function pulse(t, up, hold, down)
	return smooth(t / up) * (1 - smooth((t - hold) / down))
end

---------------------------------------------------------------- Mission 2: skinned rigs (wiki/entities/mission-2-enemies.md)
-- One mesh bent by bones. Each bone's rest orientation is taken in the mesh's own frame (the creature faces -Z, +X is
-- its right, +Y up), so a pose below is written in those axes whatever way the importer turned the bone:
-- set(r, bone, rotation[, offset]). Positive X turns raise a limb hanging down forwards and tip an upright bone back;
-- positive Y turns to the creature's left; positive Z tips an upright bone to its left. Its left side is -X.

local function registerSkinned(model, art, kind, root)
	local mesh = art.PrimaryPart
	if not mesh then return end
	local bones, lights = {}, {}
	for _, b in mesh:GetDescendants() do
		if b:IsA("Bone") then
			if b.Name:sub(1, 4) == "Glow" then
				local light = b:FindFirstChildWhichIsA("PointLight")
				if light then
					table.insert(lights, {light = light, base = light.Brightness, name = b.Name})
				end
			else
				bones[b.Name] = {bone = b, rest = mesh.CFrame:ToObjectSpace(b.WorldCFrame).Rotation}
			end
		end
	end
	local seed = (root.Position.X * .83 + root.Position.Z * .17) % (2 * math.pi)
	local look = mesh:FindFirstChildWhichIsA("SurfaceAppearance")
	-- a scaled copy of another kind's rig (the tower's Cinder Brute and Crypt Wraith) is posed as that kind (ArtKind);
	-- unit is its own kind, for its stride and breath
	local r = {kind = art:GetAttribute("ArtKind") or kind, unit = kind, skinned = true, root = root, bones = bones,
		lights = lights, phase = seed, seed = seed, pos = root.Position, moving = 0, vy = 0, land = 0, vel = Vector3.zero,
		sway = {x = 0, z = 0, vx = 0, vz = 0}, look = look, glowBase = look and look.EmissiveStrength or 1}
	-- a tower boss's staff (studio/build_mission2_enemies.luau): its grip on a motor from the skin, moved every frame to
	-- where the hand bone holds it
	local grip = mesh:FindFirstChild("StaffGrip")
	local hand = grip and grip:IsA("Motor6D") and bones[grip:GetAttribute("Bone")]
	if hand and typeof(grip:GetAttribute("Offset")) == "CFrame" then
		r.staff = {motor = grip, bone = hand.bone, offset = grip:GetAttribute("Offset"), base = grip.C0:Inverse(), mesh = mesh}
	end
	rigs[model] = r
	pending[model] = nil
end

local function set(r, name, rot, offset)
	local b = r.bones[name]
	if not b then return end
	local inverse = b.rest:Inverse()
	local t = inverse * rot * b.rest
	if offset then
		t = CFrame.new(inverse * offset) * t
	end
	b.bone.Transform = t
end

local function glow(r, scale)
	for _, l in r.lights do
		l.light.Brightness = l.base * (scale[l.name] or scale.all or 1)
	end
end

-- Hats, caps and shoulder mushrooms trail the body: a spring pulled by the root's velocity in its own frame.
local function swayStep(r, dt, velocity)
	local v = r.root.CFrame:VectorToObjectSpace(velocity)
	local sway = r.sway
	local tx = math.clamp(-v.Z * .022, -.3, .3) -- moving forwards tips it back
	local tz = math.clamp(v.X * .022, -.3, .3) -- moving right tips it left
	for _ = 1, 2 do
		local h = dt / 2
		sway.vx += ((tx - sway.x) * 70 - sway.vx * 6) * h
		sway.vz += ((tz - sway.z) * 70 - sway.vz * 6) * h
		sway.x += sway.vx * h
		sway.z += sway.vz * h
	end
end

-- Hops like the slimes (the server makes it jump); the legs kick back as it rises and reach as it falls, it squats on
-- landing, its throat swells as it breathes. Spit: head back and throat swollen, then a lunge. Spray: a lunge that
-- sweeps its head from right to left.
local function venomSpitter(r, dt, now, breath, vy, action, t, windup)
	if r.vy < -4 and vy > r.vy + 3 then
		r.land = math.max(r.land, math.clamp(-r.vy / 22, 0, 1))
	end
	r.vy = vy
	r.land *= math.exp(-dt * 9)
	local up, down = math.clamp(vy / 16, 0, 1), math.clamp(-vy / 16, 0, 1)
	local air = math.max(up, down)
	local charge, lunge, sweep = 0, 0, 0
	if action == "Spit" then
		charge = pulse(t, windup * .8, windup, .2)
		lunge = pulse(t - windup, .06, .14, .3)
	elseif action == "Spray" then
		charge = pulse(t, windup * .7, windup, .2)
		lunge = pulse(t - windup, .05, .32, .25)
		sweep = math.clamp((t - windup) / .32, 0, 1)
	end
	set(r, "Body", CFrame.Angles(.3 * up - .16 * down + .14 * charge - .12 * lunge, 0, 0),
		Vector3.new(0, -.32 * r.land - .14 * charge + .03 * breath, -.2 * lunge))
	local look = if action == "Spray" then (.5 - sweep) * .9 * math.max(lunge, .3) else .16 * math.sin(now * .6 + r.seed)
	set(r, "Head", CFrame.Angles(.45 * charge - .4 * lunge + .04 * breath, look, 0))
	set(r, "Throat", CFrame.identity, Vector3.new(0, -.04 * (1 + breath), -.08 * (1 + breath) - .45 * charge))
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		set(r, "Thigh" .. side, CFrame.Angles(-.85 * up + .3 * down - .25 * r.land, 0, 0))
		set(r, "Shin" .. side, CFrame.Angles(-.6 * up + .2 * down + .15 * r.land, 0, 0))
		set(r, "Foot" .. side, CFrame.Angles(.75 * up - .2 * down, 0, 0))
		set(r, "Arm" .. side, CFrame.Angles(.5 * air + .25 * r.land - .2 * charge, 0, sign * .05 * breath))
		set(r, "Hand" .. side, CFrame.Angles(-.4 * air, 0, 0))
	end
	glow(r, {all = 1 + .3 * breath + 1.6 * charge})
end

-- Waddles on short legs with its hat trailing, floats a little as it breathes. Burst: raises the staff and thrusts it.
-- Bloom: lifts the staff overhead and drives it down. Mend: holds the staff and its other hand high. Blink: a spin.
local function sporeShaman(r, now, breath, action, t, windup)
	local m, s = r.moving, math.sin(r.phase)
	local raise, thrust, high, slam, mend, spin = 0, 0, 0, 0, 0, 0
	if action == "Burst" then
		raise = pulse(t, windup * .85, windup, .25)
		thrust = pulse(t - windup, .06, .22, .3)
	elseif action == "Bloom" then
		high = pulse(t, windup * .8, windup, .15)
		slam = pulse(t - windup, .06, .3, .35)
	elseif action == "Mend" then
		mend = pulse(t, .3, windup + .25, .3)
	elseif action == "Blink" then
		spin = math.clamp(t / .35, 0, 1)
	end
	local gait = m * (1 - math.max(raise, high, mend))
	local sway = r.sway
	set(r, "Body", CFrame.Angles(.1 * raise - .16 * thrust + .08 * high - .14 * slam, spin * 2 * math.pi, .11 * s * gait),
		Vector3.new(0, .07 * breath + .1 * math.abs(s) * gait - .35 * slam - .5 * math.sin(spin * math.pi), 0))
	set(r, "Head", CFrame.Angles(.28 * mend + .05 * breath - .1 * slam, .15 * math.sin(now * .5 + r.seed) * (1 - mend), 0))
	set(r, "Hat", CFrame.Angles(sway.x + .05 * slam, 0, sway.z - .07 * s * gait))
	set(r, "HatTip", CFrame.Angles(.6 * sway.x + .12 * math.sin(now * 2.1 + r.seed) + .3 * slam, 0,
		.6 * sway.z + .15 * math.sin(now * 1.7 + r.seed)))
	set(r, "StaffArm", CFrame.Angles(.12 * s * gait + 1.25 * raise + .45 * thrust + 2.1 * high + .35 * slam + 1.8 * mend, 0, 0),
		Vector3.new(0, 0, -.25 * thrust))
	set(r, "OffArm", CFrame.Angles(-.2 * s * gait - .3 * raise + 1.4 * mend, 0, -.5 * mend))
	set(r, "LegL", CFrame.Angles(.45 * s * gait, 0, 0))
	set(r, "LegR", CFrame.Angles(-.45 * s * gait, 0, 0))
	glow(r, {GlowOrb = 1 + .2 * breath + 1.6 * raise + 1.2 * thrust + 1.2 * high + 1.4 * mend, GlowEyes = 1 + .5 * mend})
end

-- Heavy strides with its arms swinging against its legs. Slam: both fists raised overhead and brought down, a squat.
-- Toss: its right arm swings back and over, the chest twisting. Charge: a crouch, head down, then the rush.
local function mireBrute(r, now, breath, action, t, windup)
	local m, s, c = r.moving, math.sin(r.phase), math.cos(r.phase)
	local lift, strike, back, throw, crouch = 0, 0, 0, 0, 0
	if action == "Slam" then
		lift = pulse(t, windup * .7, windup * .85, windup * .15)
		strike = pulse(t - windup * .85, windup * .15, windup * .15 + .12, .4)
	elseif action == "Toss" then
		back = pulse(t, windup * .75, windup * .85, windup * .15)
		throw = pulse(t - windup * .85, .12, .25, .35)
	elseif action == "Charge" then
		crouch = pulse(t, windup * .7, windup + .9, .25)
	end
	local gait = m * (1 - math.max(lift, strike, back))
	local stride = s * gait
	local sway = r.sway
	set(r, "Hips", CFrame.Angles(0, .08 * stride, .04 * stride),
		Vector3.new(0, -.2 * math.abs(s) * gait - .6 * strike - .55 * crouch + .04 * breath, 0))
	set(r, "Chest", CFrame.Angles(.2 * lift - .4 * strike + .12 * back - .25 * throw - .5 * crouch + .03 * breath,
		-.1 * stride - .55 * back + .5 * throw, .03 * stride))
	set(r, "Head", CFrame.Angles(-.1 * lift + .15 * strike + .4 * crouch, .12 * math.sin(now * .5 + r.seed) * (1 - crouch), 0))
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		local right = side == "R"
		local toss = if right then -2.2 * back + 2.5 * throw else .3 * back - .2 * throw
		set(r, "UpperArm" .. side, CFrame.Angles(-sign * stride * .4 + 2.5 * lift + .5 * strike + toss - .7 * crouch, 0,
			-sign * .12 * lift))
		set(r, "Forearm" .. side, CFrame.Angles(.15 + .5 * lift - .2 * strike + .15 * gait + (if right then .6 * back else 0), 0, 0))
		set(r, "Fist" .. side, CFrame.Angles(.15 * lift, 0, 0))
		set(r, "Thigh" .. side, CFrame.Angles(sign * stride * .5 + .45 * crouch + .2 * strike, 0, 0))
		set(r, "Shin" .. side, CFrame.Angles(-.55 * math.max(0, -sign * c) * gait - .7 * crouch - .25 * strike, 0, 0))
		set(r, "Shroom" .. side, CFrame.Angles(1.5 * sway.x + .05 * breath + .2 * strike, 0,
			1.5 * sway.z + sign * .05 * math.sin(now * 2.3 + r.seed)))
	end
	glow(r, {GlowEyes = 1 + .15 * breath + 1.5 * math.max(lift, back, crouch), all = 1 + .2 * breath})
end

-- The boss. Slow, heavy strides, its cap trailing; its heart crystal beats. Sweep: the right claw winds back and swings
-- across. Rain: arms raised, head back, the cap shakes out spores. Roots: claws raised, then driven into the ground in a
-- squat. Summon: arms spread. Nova: a deep crouch with arms crossed, then flung wide. Roar: head and cap thrown back.
local function overlord(r, now, breath, action, t, windup)
	local m, s, c = r.moving, math.sin(r.phase), math.cos(r.phase)
	local wind, sweep, rain, shake, raise, plunge, summon, gather, burst, roar = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	if action == "Sweep" then
		wind = pulse(t, windup * .75, windup * .88, windup * .12)
		sweep = pulse(t - windup * .88, .12, .25, .45)
	elseif action == "Rain" then
		rain = pulse(t, windup * .8, windup + .15, .4)
		shake = pulse(t - windup, .08, .3, .4)
	elseif action == "Roots" then
		raise = pulse(t, windup * .7, windup * .85, windup * .15)
		plunge = pulse(t - windup * .85, windup * .15, windup * .15 + .4, .5)
	elseif action == "Summon" then
		summon = pulse(t, .35, windup + .2, .4)
	elseif action == "Nova" then
		gather = pulse(t, windup * .85, windup, .1)
		burst = pulse(t - windup, .08, .35, .6)
	elseif action == "Roar" then
		roar = pulse(t, .3, windup, .4)
	end
	local busy = math.max(wind, sweep, rain, raise, plunge, summon, gather, burst, roar)
	local gait = m * (1 - busy)
	local stride = s * gait
	local sway = r.sway
	local beat = math.max(0, math.sin(now * 2.6 + r.seed)) ^ 6 -- a heartbeat: two quick pulses a second or so
	set(r, "Hips", CFrame.Angles(0, .06 * stride, .03 * stride),
		Vector3.new(0, -.35 * math.abs(s) * gait - 1.3 * plunge - 1.7 * gather + .05 * breath, 0))
	set(r, "Spine", CFrame.Angles(.04 * breath + .25 * rain + .35 * roar - .45 * raise - .3 * plunge - .45 * gather + .35 * burst,
		-.5 * wind + .65 * sweep - .07 * stride, .03 * stride), Vector3.new(0, .08 * breath, 0))
	set(r, "Head", CFrame.Angles(.35 * roar + .2 * rain - .15 * plunge + .05 * breath, .1 * math.sin(now * .4 + r.seed) * (1 - busy), 0))
	set(r, "Cap", CFrame.Angles(sway.x + .15 * roar + .07 * math.sin(now * 28) * shake, 0, sway.z + .05 * math.sin(now * 23) * shake))
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		local right = side == "R"
		local out = -sign * (1.1 * summon + .7 * roar + 1.3 * burst + .4 * shake) + sign * .5 * gather
		local pitch = -sign * stride * .3 + 2.3 * rain + 1.1 * roar + 1.5 * raise + .2 * plunge + .6 * summon + .9 * gather
		if right then
			pitch += -.8 * wind + 1.1 * sweep
			out += .9 * wind - .7 * sweep
		end
		set(r, "UpperArm" .. side, CFrame.Angles(pitch, 0, out))
		set(r, "Forearm" .. side, CFrame.Angles(.2 + .6 * rain + .4 * raise + .3 * gait * math.abs(s) + .5 * gather, 0, 0))
		set(r, "Claw" .. side, CFrame.Angles(-.3 * plunge + (if right then .25 * sweep else 0), 0, -sign * .3 * summon))
		set(r, "Thigh" .. side, CFrame.Angles(sign * stride * .4 + .55 * gather + .45 * plunge, 0, 0))
		set(r, "Shin" .. side, CFrame.Angles(-.5 * math.max(0, -sign * c) * gait - .75 * gather - .55 * plunge, 0, 0))
		set(r, "Shroom" .. side, CFrame.Angles(1.3 * sway.x + .05 * breath + .25 * shake * math.sin(now * 25), 0,
			1.3 * sway.z + sign * .05 * math.sin(now * 2 + r.seed)))
	end
	glow(r, {GlowCore = 1 + .7 * beat + 2.2 * gather + 1.3 * roar + .8 * summon,
		GlowEyes = 1 + 1.5 * roar + .8 * rain, all = 1 + .5 * math.max(raise, plunge, sweep)})
end

---------------------------------------------------------------- Mission 3 (wiki/entities/mission-3-enemies.md)

-- The painted glow (the SurfaceAppearance's emissive mask) brightened or dimmed on this client, as a share of its own.
local function paint(r, scale)
	if r.look then
		r.look.EmissiveStrength = r.glowBase * scale
	end
end

-- A trotting tortoise of granite: legs in diagonal pairs, shell rocking, tail swaying. Charge: a low crouch, then a
-- gallop. Volley: the back arches and the spines blaze, then a jolt as the shards fly. Bite: head drawn back with the jaw
-- open, then a lunge and a snap. Guard: it curls into its shell, legs and head drawn in, spines blazing brighter, then
-- bursts open.
local function crystalCrawler(r, now, breath, action, t, windup)
	local m, s, c = r.moving, math.sin(r.phase), math.cos(r.phase)
	local crouch, rush, arch, fire, draw, snap, curl, burst = 0, 0, 0, 0, 0, 0, 0, 0
	if action == "Charge" then
		crouch = pulse(t, windup * .7, windup + .9, .25)
		rush = pulse(t - windup, .05, .8, .2)
	elseif action == "Volley" then
		arch = pulse(t, windup * .8, windup, .2)
		fire = pulse(t - windup, .04, .12, .3)
	elseif action == "Bite" then
		draw = pulse(t, windup * .8, windup, .08)
		snap = pulse(t - windup, .05, .14, .3)
	elseif action == "Guard" then
		curl = pulse(t, .35, windup - .1, .12)
		burst = pulse(t - windup + .05, .06, .2, .35)
	end
	local gait = math.max(m, rush) * (1 - math.max(arch, draw, curl))
	if rush > .1 then -- a gallop: the legs churn faster than the walk's phase
		s, c = math.sin(now * 17), math.cos(now * 17)
	end
	local stride = s * gait
	set(r, "Body", CFrame.Angles(-.14 * crouch + .16 * arch - .1 * fire + .03 * breath, .05 * stride, .05 * stride),
		Vector3.new(0, -.12 * math.abs(s) * gait - .45 * crouch - 1.1 * curl + .4 * burst + .03 * breath, 0))
	set(r, "Head", CFrame.Angles(-.3 * crouch + .25 * arch + .2 * draw - .3 * snap - .35 * curl,
		.15 * math.sin(now * .5 + r.seed) * (1 - math.max(crouch, curl)), 0),
		Vector3.new(0, 0, .25 * draw - .45 * snap + .7 * curl))
	set(r, "Jaw", CFrame.Angles(.05 + .03 * breath + .45 * draw + .2 * arch - .05 * snap + .35 * burst, 0, 0))
	set(r, "Tail", CFrame.Angles(.25 * curl, .3 * math.sin(r.phase * .5 + now * 1.3) * (.4 + .6 * gait), 0))
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		local front = sign * stride * .5 -- the diagonal pairs: front left with back right
		local lift = math.max(0, sign * c) * gait
		set(r, "FrontLeg" .. side, CFrame.Angles(front - .35 * crouch - .4 * curl, 0, sign * (.25 * curl + .12 * crouch)))
		set(r, "FrontFoot" .. side, CFrame.Angles(-.45 * lift + .3 * crouch + .5 * curl, 0, 0))
		set(r, "BackLeg" .. side, CFrame.Angles(-front + .35 * crouch + .4 * curl, 0, sign * (.2 * curl + .1 * crouch)))
		set(r, "BackFoot" .. side, CFrame.Angles(.45 * math.max(0, -sign * c) * gait - .3 * crouch - .5 * curl, 0, 0))
	end
	local blaze = 1 + .15 * breath + 1.2 * arch + 2 * fire + 1.4 * curl + 2.5 * burst + .8 * crouch
	glow(r, {all = blaze})
	paint(r, .85 + .15 * breath + .6 * arch + 1 * fire + .9 * curl + 1.4 * burst)
end

-- A hunched treant that lurches, claws dangling, its cap and back garden swaying. Spit: chest and head thrown back,
-- then a heave forward. Claw: the right claw swings across, then the left. Exhale: its chest swells and its arms spread,
-- then it heaves out a cloud, pods blazing. Snare: both claws raised high, then driven into the ground in a squat.
local function sporeStalker(r, now, breath, action, t, windup)
	local m, s, c = r.moving, math.sin(r.phase), math.cos(r.phase)
	local rear, heave, wind1, swipe1, wind2, swipe2, swell, blow, raise, plunge = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	if action == "Spit" then
		rear = pulse(t, windup * .8, windup, .1)
		heave = pulse(t - windup, .06, .2, .35)
	elseif action == "Claw" then
		wind1 = pulse(t, windup * .8, windup, .08)
		swipe1 = pulse(t - windup, .08, .15, .3)
		wind2 = pulse(t - windup - .05, .3, .45, .08)
		swipe2 = pulse(t - windup - .5, .08, .15, .35)
	elseif action == "Exhale" then
		swell = pulse(t, windup * .85, windup, .15)
		blow = pulse(t - windup, .1, .5, .5)
	elseif action == "Snare" then
		raise = pulse(t, windup * .7, windup * .85, windup * .15)
		plunge = pulse(t - windup * .85, windup * .15, windup * .15 + .35, .4)
	end
	local busy = math.max(rear, heave, wind1, swipe1, wind2, swipe2, swell, blow, raise, plunge)
	local gait = m * (1 - busy)
	local stride = s * gait
	local sway = r.sway
	set(r, "Hips", CFrame.Angles(0, .1 * stride, .05 * stride),
		Vector3.new(0, -.18 * math.abs(s) * gait + .03 * breath + .2 * swell - .8 * plunge, 0))
	set(r, "Chest", CFrame.Angles(.04 * breath + .3 * rear - .35 * heave + .25 * swell - .3 * blow + .15 * raise - .4 * plunge,
		-.12 * stride + .5 * wind1 - .55 * swipe1 - .45 * wind2 + .5 * swipe2, .04 * stride))
	set(r, "Head", CFrame.Angles(.35 * rear - .3 * heave + .2 * swell - .25 * blow + .05 * breath,
		.2 * math.sin(now * .55 + r.seed) * (1 - busy), 0))
	set(r, "Cap", CFrame.Angles(sway.x + .2 * heave + .15 * blow + .06 * math.sin(now * 1.7 + r.seed), 0,
		sway.z + .05 * math.sin(now * 1.3 + r.seed)))
	set(r, "Shrooms", CFrame.Angles(.8 * sway.x + .04 * breath + .15 * blow * math.sin(now * 30), 0,
		.8 * sway.z + .08 * swell * math.sin(now * 24)))
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		local right = side == "R"
		local wind = if right then wind1 else wind2
		local swipe = if right then swipe1 else swipe2
		set(r, "UpperArm" .. side, CFrame.Angles(-sign * stride * .45 + 1.6 * wind - .2 * swipe + .4 * rear + 2.4 * raise
			+ .3 * plunge + .3 * swell, sign * (.6 * swipe), -sign * (.5 * swell + .6 * blow) + sign * .4 * wind))
		set(r, "Forearm" .. side, CFrame.Angles(.25 + .1 * gait * math.abs(s) + .5 * wind - .3 * swipe + .4 * raise, 0, 0))
		set(r, "Claw" .. side, CFrame.Angles(.15 * math.sin(now * 1.1 + r.seed + index) + .3 * wind - .4 * plunge, 0, 0))
		set(r, "Thigh" .. side, CFrame.Angles(sign * stride * .5 + .4 * plunge, 0, 0))
		set(r, "Shin" .. side, CFrame.Angles(-.5 * math.max(0, -sign * c) * gait - .6 * plunge, 0, 0))
		set(r, "Foot" .. side, CFrame.Angles(.2 * math.max(0, -sign * c) * gait, 0, 0))
	end
	glow(r, {GlowEyes = 1 + .3 * breath + 1.5 * math.max(rear, wind1, raise), GlowPods = 1 + .4 * breath + 2.5 * math.max(swell, blow),
		GlowCap = 1 + .25 * breath + .8 * heave})
	paint(r, .9 + .1 * breath + .7 * math.max(swell, blow, heave))
end

-- Flies: the wings beat (the inner bones lead, the tips follow), the body rises as they come down, and the whole bat
-- drifts on the air; it leans into its flight. Screech: wings spread and held, head thrust out. Dive: it climbs with its
-- wings high, then swoops down through the player with its wings swept back, and climbs again. Drop: a hard pump of
-- the wings.
local function crystalWingBat(r, now, breath, action, t, windup)
	local m = r.moving
	local spread, shout, climb, swoop, pump = 0, 0, 0, 0, 0
	if action == "Screech" then
		spread = pulse(t, windup * .6, windup + .3, .25)
		shout = pulse(t - windup, .05, .3, .2)
	elseif action == "Dive" then
		climb = pulse(t, windup * .9, windup, .15)
		swoop = pulse(t - windup + .1, .15, .55, .5)
	elseif action == "Drop" then
		pump = pulse(t, .15, .3, .3)
	end
	local beat = now * (9.5 + 3 * m + 6 * pump) + r.seed
	local flap = math.sin(beat) * (1 - .85 * spread) * (1 - .7 * swoop)
	local lag = math.sin(beat - .7) * (1 - .85 * spread) * (1 - .7 * swoop)
	local tip = math.sin(beat - 1.3) * (1 - .85 * spread) * (1 - .7 * swoop)
	set(r, "Body", CFrame.Angles(-.3 * m - .15 * shout + .2 * climb - .9 * swoop + .05 * breath, .1 * math.sin(now * .7 + r.seed),
		.06 * math.sin(now * 1.1 + r.seed)),
		Vector3.new(0, .3 * flap + .45 * math.sin(now * 1.4 + r.seed) + 2.2 * climb - 4.6 * swoop + .5 * pump, 0))
	set(r, "Head", CFrame.Angles(.25 * spread - .35 * shout + .3 * swoop + .05 * breath, .3 * math.sin(now * .9 + r.seed) * (1 - spread), 0),
		Vector3.new(0, 0, -.2 * shout))
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		-- positive: the wing beats down (its tip falls)
		set(r, "Wing" .. side, CFrame.Angles(0, sign * (.25 * swoop), sign * (.55 * flap - .25 * spread + .5 * swoop - .3 * climb)))
		set(r, "ForeWing" .. side, CFrame.Angles(0, sign * .3 * swoop, sign * (.35 * lag + .15 * spread + .3 * swoop)))
		set(r, "WingTip" .. side, CFrame.Angles(0, 0, sign * (.3 * tip + .1 * spread)))
		set(r, "Leg" .. side, CFrame.Angles(.4 * m + .5 * swoop + .1 * math.sin(now * 2 + index), 0, 0))
	end
	set(r, "Tail", CFrame.Angles(-.3 * m - .4 * swoop, .3 * math.sin(now * 2.3 + r.seed), 0))
	set(r, "TailTip", CFrame.Angles(0, .4 * math.sin(now * 2.3 + r.seed - 1), 0))
	glow(r, {GlowEyes = 1 + 1.6 * math.max(spread, climb) + .2 * breath, GlowWings = 1 + .35 * math.abs(flap) + 1.5 * shout + .8 * swoop})
	paint(r, .9 + .2 * math.abs(flap) + .8 * shout + .5 * swoop)
end

-- The boss. Heavy strides, its heart beating light. Asleep (Dormant): kneeling, head bowed, arms hanging, its crystals
-- dark. Awaken (EnemyService.wake): the eyes and heart ignite, it rises, roars with its chest out, raises its fists and
-- slams the arena. Slam: both fists overhead, then down in a squat. Rain: arms to the sky, head back, a shudder.
-- Lances: the right fist raised and punched into the ground. Spores: hunched, shoulders shaking out spores. Summon: arms
-- spread. Nova: a deep crouch, arms crossed, the heart blazing, then flung wide. Beam: chest thrust out, heart blazing,
-- sweeping from its left to its right. Roar: head back, arms out.
local function behemoth(r, now, breath, action, t, windup, dormant)
	local m, s, c = r.moving, math.sin(r.phase), math.cos(r.phase)
	local kneel, ignite, rise, roar, lift, strike, rain, shake, punchUp, punch, hunch, summon, gather, burst, beam = 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	local sweepYaw = 0
	if dormant then
		kneel = 1
	elseif action == "Awaken" then
		-- the timeline EnemyService.wake times its effects to: ignite at 0.8, roar at 3.0, slam at 5.8 (windup 7.2)
		kneel = 1 - smooth((t - 1.4) / 1.6)
		ignite = smooth((t - .6) / .8)
		roar = pulse(t - 2.8, .3, 1.2, .5)
		lift = pulse(t - 4.2, 1.2, 1.4, .15)
		strike = pulse(t - 5.6, .2, .6, .8)
	elseif action == "Slam" then
		lift = pulse(t, windup * .75, windup * .85, windup * .15)
		strike = pulse(t - windup * .85, windup * .15, windup * .15 + .3, .5)
	elseif action == "Rain" then
		rain = pulse(t, windup * .8, windup + .2, .4)
		shake = pulse(t - windup, .08, .35, .4)
	elseif action == "Lances" then
		punchUp = pulse(t, windup * .75, windup * .85, windup * .15)
		punch = pulse(t - windup * .85, windup * .15, windup * .15 + .45, .5)
	elseif action == "Spores" then
		hunch = pulse(t, windup * .6, windup + .5, .4)
		shake = pulse(t - windup * .5, .1, .6, .3)
	elseif action == "Summon" then
		summon = pulse(t, .35, windup + .2, .4)
	elseif action == "Nova" then
		gather = pulse(t, windup * .85, windup, .1)
		burst = pulse(t - windup, .08, .35, .6)
	elseif action == "Beam" then
		beam = pulse(t, .4, windup + 1, .4)
		sweepYaw = .35 - .7 * smooth((t - windup + .1) / .9)
	elseif action == "Roar" then
		roar = pulse(t, .3, windup, .4)
	end
	local busy = math.max(kneel, rise, roar, lift, strike, rain, punchUp, punch, hunch, summon, gather, burst, beam)
	local gait = m * (1 - busy)
	local stride = s * gait
	local sway = r.sway
	local beat = math.max(0, math.sin(now * 2.2 + r.seed)) ^ 6
	set(r, "Hips", CFrame.Angles(0, .06 * stride + sweepYaw * beam, .03 * stride),
		Vector3.new(0, -.4 * math.abs(s) * gait - 4.2 * kneel - 1.8 * strike - 1.4 * punch - 2 * gather + .06 * breath, 0))
	set(r, "Chest", CFrame.Angles(.04 * breath - .5 * kneel + .4 * roar + .2 * lift - .5 * strike + .3 * rain - .45 * punch
		- .35 * hunch - .5 * gather + .35 * burst + .3 * beam, -.07 * stride + .3 * punchUp - .2 * punch, .03 * stride
		+ .04 * shake * math.sin(now * 26)), Vector3.new(0, .08 * breath, 0))
	set(r, "Head", CFrame.Angles(-.55 * kneel + .45 * roar + .25 * rain - .2 * strike + .05 * breath - .15 * hunch,
		.1 * math.sin(now * .4 + r.seed) * (1 - busy), 0))
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		local right = side == "R"
		local out = -sign * (.8 * roar + 1.1 * summon + 1.3 * burst + .4 * shake + .6 * beam) + sign * (.5 * gather + .15 * kneel)
		local pitch = -sign * stride * .3 + 2.7 * lift + .3 * strike + 2.4 * rain + .9 * roar + .6 * summon + .9 * gather
			- .3 * kneel - .4 * beam
		if right then
			pitch += 2.4 * punchUp - .2 * punch
		else
			pitch += .3 * punch
		end
		set(r, "UpperArm" .. side, CFrame.Angles(pitch, 0, out))
		set(r, "Forearm" .. side, CFrame.Angles(.2 + .6 * lift - .2 * strike + .5 * rain + .3 * gait * math.abs(s) + .5 * gather
			+ .4 * kneel, 0, 0))
		set(r, "Claw" .. side, CFrame.Angles(.2 * lift - .3 * strike + (if right then -.3 * punch else 0), 0, -sign * .3 * summon))
		set(r, "Thigh" .. side, CFrame.Angles(sign * stride * .4 + 1.3 * kneel + .5 * strike + .4 * punch + .55 * gather, 0, 0))
		set(r, "Shin" .. side, CFrame.Angles(-.5 * math.max(0, -sign * c) * gait - 1.5 * kneel - .6 * strike - .5 * punch
			- .75 * gather, 0, 0))
	end
	local awake = if dormant then 0 elseif action == "Awaken" then ignite else 1
	local flare = 2.4 * gather + 1.6 * roar + 1.2 * beam + .8 * math.max(lift, punchUp, rain)
	glow(r, {GlowHeart = .1 + awake * (1 + .8 * beat) + flare + 1.5 * beam, GlowEyes = .05 + awake * (1 + 1.2 * roar + .5 * rain),
		all = .1 + awake * (1 + .6 * math.max(lift, punch, burst, strike))})
	paint(r, .12 + awake * (.88 + .25 * beat + .6 * flare + .8 * strike))
end

---------------------------------------------------------------- the endless tower (wiki/entities/tower-enemies.md, since 2026-12-16)

-- The Cinder Scamp: a hunched imp on a bouncing trot, its tail flicking, its flames brightening as it exerts itself.
-- Claw: it coils with both claws raised, then leaps in and rakes them down. Bolt: the right claw goes back over its
-- shoulder, then hurls the firebolt overhand. Its grown kin the Cinder Brute: Slam, both fists overhead and down into a
-- squat; Lob, both arms heave a boulder back over its head, then fling it.
local function cinderScamp(r, now, breath, action, t, windup)
	local m, s, c = r.moving, math.sin(r.phase), math.cos(r.phase)
	local coil, swipe, back, throw, lift, strike, heave, toss = 0, 0, 0, 0, 0, 0, 0, 0
	if action == "Claw" then
		coil = pulse(t, windup * .8, windup, .1)
		swipe = pulse(t - windup, .06, .16, .3)
	elseif action == "Bolt" then
		back = pulse(t, windup * .75, windup * .9, windup * .1)
		throw = pulse(t - windup * .9, .08, .2, .35)
	elseif action == "Slam" then
		lift = pulse(t, windup * .7, windup * .85, windup * .15)
		strike = pulse(t - windup * .85, windup * .15, windup * .15 + .15, .45)
	elseif action == "Lob" then
		heave = pulse(t, windup * .75, windup * .85, windup * .15)
		toss = pulse(t - windup * .85, .12, .25, .35)
	end
	local busy = math.max(coil, swipe, back, throw, lift, strike, heave, toss)
	local gait = m * (1 - busy)
	local stride = s * gait
	local hop = math.abs(c) * gait
	set(r, "Hips", CFrame.Angles(.1 * gait, .1 * stride, .05 * stride),
		Vector3.new(0, .14 * hop - .35 * coil + .1 * swipe - .5 * strike - .2 * heave + .03 * breath, -.3 * swipe))
	set(r, "Chest", CFrame.Angles(-.22 * gait - .3 * coil - .45 * swipe + .15 * back - .3 * throw + .35 * lift - .55 * strike
		+ .3 * heave - .45 * toss + .04 * breath, -.12 * stride - .5 * back + .55 * throw, .05 * stride))
	set(r, "Head", CFrame.Angles(.15 * gait + .25 * coil + .2 * swipe - .1 * back + .2 * strike + .03 * breath,
		.22 * math.sin(now * .9 + r.seed) * (1 - busy), 0))
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		local right = side == "R"
		local pitch = -sign * stride * .55 + 2.4 * coil + .5 * swipe + 2.7 * lift + .4 * strike + 2.9 * heave + 1.4 * toss
		if right then
			pitch += 2.8 * back + 1.2 * throw
		else
			pitch += .6 * back - .2 * throw
		end
		local out = -sign * (.5 * coil - .25 * swipe + .15 * lift + .2 * heave)
		set(r, "UpperArm" .. side, CFrame.Angles(pitch, 0, out))
		set(r, "Forearm" .. side, CFrame.Angles(.3 + .25 * gait + .5 * coil - .2 * swipe + .4 * lift - .2 * strike + .5 * heave
			+ (if right then .6 * back - .3 * throw else 0), 0, 0))
		set(r, "Claw" .. side, CFrame.Angles(.25 * swipe + .2 * strike + (if right then -.3 * back + .3 * throw else 0), 0, 0))
		set(r, "Thigh" .. side, CFrame.Angles(sign * stride * .6 + .5 * coil + .35 * strike + .25 * heave, 0, 0))
		set(r, "Shin" .. side, CFrame.Angles(-.7 * math.max(0, -sign * c) * gait - .6 * coil - .4 * strike - .25 * heave, 0, 0))
		set(r, "Foot" .. side, CFrame.Angles(.25 * math.max(0, sign * c) * gait + .1 * coil, 0, 0))
	end
	set(r, "Tail", CFrame.Angles(-.2 * gait + .08 * breath + .3 * coil, .35 * math.sin(now * 2.4 + r.seed), 0))
	set(r, "TailTip", CFrame.Angles(.2 * coil, .45 * math.sin(now * 2.4 + r.seed - 1), 0))
	local effort = math.max(coil, back, lift, heave)
	glow(r, {GlowCore = 1 + .3 * breath + 1.3 * effort + .8 * math.max(throw, strike, toss),
		GlowTailFlame = 1 + .25 * math.sin(now * 7 + r.seed), all = 1 + .15 * breath})
	paint(r, 1 + .12 * breath + .6 * effort + .4 * math.max(swipe, throw, strike, toss))
end

-- The Frost Shardling: a heavy, rolling stride, its breath steaming. Claws: the right claw winds back and rakes across,
-- then the left. Throw: it snaps a shard off and hurls it with the right arm.
local function frostShardling(r, now, breath, action, t, windup)
	local m, s, c = r.moving, math.sin(r.phase), math.cos(r.phase)
	local wind, rakeR, rakeL, snap, fling = 0, 0, 0, 0, 0
	if action == "Claws" then
		wind = pulse(t, windup * .8, windup, .1)
		rakeR = pulse(t - windup, .07, .16, .25)
		rakeL = pulse(t - .85, .07, .16, .3)
	elseif action == "Throw" then
		snap = pulse(t, windup * .75, windup * .9, windup * .1)
		fling = pulse(t - windup * .9, .08, .2, .35)
	end
	local busy = math.max(wind, rakeR, rakeL, snap, fling)
	local gait = m * (1 - busy)
	local stride = s * gait
	set(r, "Hips", CFrame.Angles(0, .1 * stride, .06 * stride),
		Vector3.new(0, -.12 * math.abs(s) * gait - .15 * wind - .1 * snap + .03 * breath, -.15 * (rakeR + rakeL)))
	set(r, "Chest", CFrame.Angles(-.12 * gait - .2 * wind - .3 * (rakeR + rakeL) + .15 * snap - .3 * fling + .05 * breath,
		-.1 * stride - .5 * wind + .6 * rakeR - .5 * rakeL - .5 * snap + .55 * fling, .04 * stride))
	set(r, "Head", CFrame.Angles(.1 * gait + .15 * wind + .1 * fling + .04 * breath, .18 * math.sin(now * .7 + r.seed) * (1 - busy), 0))
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		local right = side == "R"
		local pitch = -sign * stride * .45
		local out = 0
		if right then
			pitch += .6 * wind + 1.3 * rakeR + 2.8 * snap + 1.2 * fling
			out = .9 * wind - .5 * rakeR
		else
			pitch += .4 * wind + 1.3 * rakeL + .5 * snap
			out = -(.3 * wind + .8 * rakeR - .5 * rakeL)
		end
		set(r, "UpperArm" .. side, CFrame.Angles(pitch, 0, out))
		set(r, "Forearm" .. side, CFrame.Angles(.25 + .2 * gait + .4 * wind + (if right then .6 * snap - .3 * fling else 0), 0, 0))
		set(r, "Claw" .. side, CFrame.Angles(.3 * (if right then rakeR else rakeL), 0, 0))
		set(r, "Thigh" .. side, CFrame.Angles(sign * stride * .5 + .25 * wind, 0, 0))
		set(r, "Shin" .. side, CFrame.Angles(-.6 * math.max(0, -sign * c) * gait - .3 * wind, 0, 0))
		set(r, "Foot" .. side, CFrame.Angles(.2 * math.max(0, sign * c) * gait, 0, 0))
	end
	set(r, "Tail", CFrame.Angles(-.15 * gait, .3 * math.sin(now * 1.8 + r.seed), 0))
	glow(r, {GlowEyes = 1 + .2 * breath + 1.4 * math.max(wind, snap), all = 1 + .15 * breath})
	paint(r, 1 + .1 * breath + .5 * math.max(wind, snap))
end

-- The Pyroclastic Djinn: slow, heavy strides, its flame wings beating slowly, the Jeweled Crescent upright in its right
-- hand. Volley: the staff levelled at the player, jolting with each fireball. Meteors: staff and claw raised to the sky,
-- head back, wings spread. Wave: the staff drawn back to its right and swept low across. Slam: the left fist raised and
-- driven into the ground in a crouch. Summon: arms spread. Nova: a deep crouch, wings folded, then everything flung wide.
-- Roar: head back, wings and arms spread.
local function pyroDjinn(r, now, breath, action, t, windup)
	local m, s, c = r.moving, math.sin(r.phase), math.cos(r.phase)
	local aim, jolt, rain, wind, sweep, lift, strike, summon, gather, burst, roar = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	if action == "Volley" then
		aim = pulse(t, .45, windup + .7, .45)
		for k = 0, 2 do
			jolt = math.max(jolt, pulse(t - (windup - .4 + k * .22), .04, .08, .16))
		end
	elseif action == "Meteors" then
		rain = pulse(t, windup * .8, windup + .25, .45)
	elseif action == "Wave" then
		wind = pulse(t, windup * .8, windup, .15)
		sweep = pulse(t - windup, .1, .4, .45)
	elseif action == "Slam" then
		lift = pulse(t, windup * .7, windup * .85, windup * .15)
		strike = pulse(t - windup * .85, windup * .15, windup * .15 + .3, .5)
	elseif action == "Summon" then
		summon = pulse(t, .35, windup + .2, .4)
	elseif action == "Nova" then
		gather = pulse(t, windup * .85, windup, .1)
		burst = pulse(t - windup, .08, .4, .6)
	elseif action == "Roar" then
		roar = pulse(t, .3, windup, .4)
	end
	local busy = math.max(aim, rain, wind, sweep, lift, strike, summon, gather, burst, roar)
	local gait = m * (1 - busy)
	local stride = s * gait
	local spread = math.max(rain, roar, burst, summon * .6)
	set(r, "Hips", CFrame.Angles(0, .06 * stride, .03 * stride),
		Vector3.new(0, -.35 * math.abs(s) * gait - 1.6 * strike - 1.8 * gather + .06 * breath, 0))
	set(r, "Chest", CFrame.Angles(.04 * breath + .3 * rain - .3 * wind * 0 - .5 * strike + .2 * lift - .5 * gather + .35 * burst
		+ .4 * roar - .15 * jolt, -.07 * stride + .5 * wind - .6 * sweep + .2 * aim, .03 * stride))
	set(r, "Head", CFrame.Angles(.4 * rain + .45 * roar - .2 * strike - .15 * gather + .04 * breath,
		.12 * math.sin(now * .4 + r.seed) * (1 - busy), 0))
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		local right = side == "R"
		local out = -sign * (.9 * roar + 1.1 * summon + 1.3 * burst + .35 * rain) + sign * .5 * gather
		local pitch = -sign * stride * (if right then .12 else .3) + 2.7 * rain + .6 * summon + .9 * gather + .5 * roar
		local fore = .2 + .3 * gait * math.abs(s) + .5 * gather + .3 * rain
		if right then -- the staff arm
			pitch += .15 + 1.45 * aim + .25 * jolt + .9 * wind + .7 * sweep
			out += .55 * wind - .9 * sweep
			fore += .25 - .3 * aim + .3 * wind
		else
			pitch += 2.6 * lift + .35 * strike
			fore += .5 * lift - .2 * strike
		end
		set(r, "UpperArm" .. side, CFrame.Angles(pitch, 0, out))
		set(r, "Forearm" .. side, CFrame.Angles(fore, 0, 0))
		set(r, "Hand" .. side, CFrame.Angles((if right then -.15 * aim else .2 * lift - .3 * strike), 0, 0))
		set(r, "Thigh" .. side, CFrame.Angles(sign * stride * .4 + .5 * strike + .55 * gather, 0, 0))
		set(r, "Shin" .. side, CFrame.Angles(-.5 * math.max(0, -sign * c) * gait - .6 * strike - .75 * gather, 0, 0))
		set(r, "Foot" .. side, CFrame.Angles(.2 * math.max(0, sign * c) * gait + .2 * gather, 0, 0))
		-- the wings beat slowly, spread wide for its big moments and fold in its crouch
		local flap = math.sin(now * 1.5 + r.seed) * (1 - spread) * (1 - gather)
		set(r, "Wing" .. side, CFrame.Angles(0, -sign * (.25 * spread - .2 * gather), sign * (.12 * flap + .45 * spread - .35 * gather + .1 * gait)))
	end
	local beat = math.max(0, math.sin(now * 2 + r.seed)) ^ 4
	local flare = 2 * gather + 1.4 * roar + .9 * math.max(aim, rain, lift, sweep)
	glow(r, {GlowHeart = 1 + .6 * beat + flare, GlowEyes = 1 + 1.2 * roar + .6 * math.max(aim, rain), all = 1 + .4 * math.max(burst, strike)})
	paint(r, 1 + .2 * beat + .5 * flare + .8 * math.max(strike, burst))
end

-- The Glacial Titan: ponderous strides, the Silver Horns upright in its right hand. Spears: the staff drawn back, then
-- thrust at the player. Hail: staff and hand raised to the sky. Lances: the staff lifted in both hands and driven down
-- into the ice in a crouch. Stomp: the right foot raised high and stamped. Summon: arms spread. Nova: a crouch, arms
-- crossed, then flung wide. Roar: head back, arms out.
local function glacialTitan(r, now, breath, action, t, windup)
	local m, s, c = r.moving, math.sin(r.phase), math.cos(r.phase)
	local draw, thrust, rain, raise, plunge, lift, stamp, summon, gather, burst, roar = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	if action == "Spears" then
		draw = pulse(t, windup * .7, windup * .85, windup * .15)
		thrust = pulse(t - windup * .85, .08, .3, .4)
	elseif action == "Hail" then
		rain = pulse(t, windup * .8, windup + .25, .45)
	elseif action == "Lances" then
		raise = pulse(t, windup * .7, windup * .85, windup * .15)
		plunge = pulse(t - windup * .85, windup * .15, windup * .15 + .4, .5)
	elseif action == "Stomp" then
		lift = pulse(t, windup * .7, windup * .85, windup * .15)
		stamp = pulse(t - windup * .85, windup * .15, windup * .15 + .2, .45)
	elseif action == "Summon" then
		summon = pulse(t, .35, windup + .2, .4)
	elseif action == "Nova" then
		gather = pulse(t, windup * .85, windup, .1)
		burst = pulse(t - windup, .08, .4, .6)
	elseif action == "Roar" then
		roar = pulse(t, .3, windup, .4)
	end
	local busy = math.max(draw, thrust, rain, raise, plunge, lift, stamp, summon, gather, burst, roar)
	local gait = m * (1 - busy)
	local stride = s * gait
	set(r, "Hips", CFrame.Angles(0, .06 * stride - .25 * draw + .2 * thrust, .03 * stride - .08 * lift),
		Vector3.new(0, -.4 * math.abs(s) * gait - 1.4 * plunge - 1.2 * stamp - 1.8 * gather + .3 * lift + .06 * breath, 0))
	set(r, "Chest", CFrame.Angles(.05 * breath + .3 * rain + .25 * raise - .5 * plunge - .3 * stamp - .5 * gather + .35 * burst
		+ .4 * roar + .1 * draw - .25 * thrust, -.07 * stride - .45 * draw + .45 * thrust, .03 * stride + .06 * lift))
	set(r, "Head", CFrame.Angles(.4 * rain + .45 * roar - .2 * plunge - .1 * stamp + .04 * breath,
		.1 * math.sin(now * .35 + r.seed) * (1 - busy), 0))
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		local right = side == "R"
		local out = -sign * (.9 * roar + 1.1 * summon + 1.3 * burst + .35 * rain + .4 * lift) + sign * .5 * gather
		local pitch = -sign * stride * (if right then .12 else .3) + 2.6 * rain + 2.3 * raise + .3 * plunge + .6 * summon
			+ .9 * gather + .5 * roar
		local fore = .2 + .3 * gait * math.abs(s) + .5 * gather + .3 * rain + .4 * raise
		if right then -- the staff arm
			pitch += .15 - .5 * draw + 1.5 * thrust
			fore += .25 + .5 * draw - .2 * thrust
		else
			pitch += .3 * draw
		end
		set(r, "UpperArm" .. side, CFrame.Angles(pitch, 0, out))
		set(r, "Forearm" .. side, CFrame.Angles(fore, 0, 0))
		set(r, "Hand" .. side, CFrame.Angles(.1 * plunge, 0, 0))
		local step = if right then 1.2 * lift - .1 * stamp else -.15 * lift + .3 * stamp
		set(r, "Thigh" .. side, CFrame.Angles(sign * stride * .4 + step + .4 * plunge + .55 * gather, 0, 0))
		set(r, "Shin" .. side, CFrame.Angles(-.5 * math.max(0, -sign * c) * gait - (if right then 1.1 * lift else .2 * stamp)
			- .5 * plunge - .75 * gather, 0, 0))
		set(r, "Foot" .. side, CFrame.Angles(.2 * math.max(0, sign * c) * gait + (if right then .3 * lift else 0), 0, 0))
	end
	local flare = 1.8 * gather + 1.2 * roar + .8 * math.max(rain, draw, raise)
	glow(r, {GlowEyes = 1 + 1.2 * roar + .6 * math.max(draw, rain), GlowBuckle = 1 + .3 * breath + flare,
		all = 1 + .4 * math.max(burst, stamp, plunge)})
	paint(r, 1 + .15 * breath + .4 * flare + .6 * math.max(stamp, burst, thrust))
end

-- The Soulreaver Lich: it floats, bobbing, its robe trailing and its lanterns swinging as it drifts. Orb: both hands
-- raised as the soulfire orb swells over them, then flung forward. Graves: hands raised, then driven down, claws open.
-- Beam: chest thrust out, arms back, sweeping from its left to its right. Sweep: the right claw drawn back, then raked
-- across. Raise: arms lifted palms up. Nova: hunched, arms crossed, then flung wide. Roar: head back, arms out. Blink: a
-- quick crouch as it vanishes. Its lesser kin the Crypt Wraith: Slash, a quick rake of the right claw; Bolt, the right
-- hand thrust out.
local function soulLich(r, now, breath, action, t, windup)
	local m = r.moving
	local hold, fling, up, down, beam, wind, sweep, raise, gather, burst, roar, duck, slash, cast = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	local sweepYaw = 0
	if action == "Orb" then
		hold = pulse(t, windup * .7, windup + .05, .25)
		fling = pulse(t - windup, .1, .3, .45)
	elseif action == "Graves" then
		up = pulse(t, windup * .7, windup * .85, windup * .15)
		down = pulse(t - windup * .85, windup * .15, windup * .15 + .35, .45)
	elseif action == "Beam" then
		beam = pulse(t, .4, windup + 1, .4)
		sweepYaw = .35 - .7 * smooth((t - windup + .1) / .9)
	elseif action == "Sweep" then
		wind = pulse(t, windup * .8, windup, .12)
		sweep = pulse(t - windup, .1, .3, .4)
	elseif action == "Raise" then
		raise = pulse(t, .35, windup + .2, .4)
	elseif action == "Nova" then
		gather = pulse(t, windup * .85, windup, .1)
		burst = pulse(t - windup, .08, .4, .6)
	elseif action == "Roar" then
		roar = pulse(t, .3, windup, .4)
	elseif action == "Blink" then
		duck = pulse(t, windup * .6, windup, .3)
	elseif action == "Slash" then
		wind = pulse(t, windup * .8, windup, .1)
		slash = pulse(t - windup, .07, .2, .3)
	elseif action == "Bolt" then
		cast = pulse(t, windup * .7, windup + .1, .3)
	end
	local busy = math.max(hold, fling, up, down, beam, wind, sweep, raise, gather, burst, roar, duck, slash, cast)
	local sway = r.sway
	local bob = .35 * math.sin(now * 1.3 + r.seed)
	set(r, "Hips", CFrame.Angles(.15 * m + 1.2 * sway.x * .3, sweepYaw * beam, 1.2 * sway.z * .3),
		Vector3.new(0, .25 + bob - .8 * gather - .6 * down - .5 * duck + .04 * breath, 0))
	set(r, "Robe", CFrame.Angles(-1.3 * sway.x + .06 * math.sin(now * 2.1 + r.seed) + .15 * m, 0,
		-1.3 * sway.z + .05 * math.sin(now * 1.7 + r.seed)))
	set(r, "Chest", CFrame.Angles(.04 * breath + .25 * hold - .35 * fling + .2 * up - .45 * down + .3 * beam - .45 * gather
		+ .35 * burst + .4 * roar - .3 * duck + .1 * wind - .25 * (sweep + slash), -.45 * wind + .55 * (sweep + slash) - .2 * cast, 0))
	set(r, "Head", CFrame.Angles(.35 * hold - .2 * fling + .45 * roar - .15 * down - .2 * gather + .04 * breath,
		.14 * math.sin(now * .5 + r.seed) * (1 - busy), 0))
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		local right = side == "R"
		local out = -sign * (.3 * hold + .6 * up + .9 * beam + 1 * raise + 1.3 * burst + .9 * roar) + sign * (.6 * gather + .2 * down)
		local pitch = .12 * m + 2.6 * hold + 1.2 * fling + 1.7 * up - .3 * down - .5 * beam + 1.5 * raise + .9 * gather + .5 * roar
			- .3 * duck
		if right then
			pitch += .7 * wind + .6 * sweep + .6 * slash + 1.4 * cast
			out += .9 * wind - 1.1 * (sweep + slash)
		end
		set(r, "UpperArm" .. side, CFrame.Angles(pitch, 0, out))
		set(r, "Forearm" .. side, CFrame.Angles(.25 + .4 * hold - .3 * fling + .3 * up + .5 * gather + (if right then .3 * wind - .3 * cast else 0), 0, 0))
		set(r, "Hand" .. side, CFrame.Angles(-.4 * hold + .5 * down - .3 * raise, 0, 0))
		-- each lantern swings from its hook as the lich drifts, and a little on its own
		set(r, "Lantern" .. side, CFrame.Angles(-1.4 * sway.x + .07 * math.sin(now * 1.6 + r.seed + index), 0,
			-1.4 * sway.z + .06 * math.sin(now * 1.2 + r.seed + index * 2)))
	end
	local flicker = .85 + .15 * math.sin(now * 9 + r.seed) + .1 * math.sin(now * 13.7 + r.seed * 2)
	local flare = 2 * gather + 1.4 * roar + 1.2 * beam + .9 * math.max(hold, up, raise, cast)
	glow(r, {GlowEyes = 1 + 1.4 * roar + .8 * math.max(hold, beam, cast), GlowLanternGlowL = flicker, GlowLanternGlowR = flicker,
		GlowRibs = 1 + flare, GlowHem = .9 + .2 * math.sin(now * 2.2 + r.seed), all = 1})
	paint(r, 1 + .12 * math.sin(now * 2.2 + r.seed) + .4 * flare)
end

local SKINNED = {VenomSpitter = true, SporeShaman = true, MireBrute = true, MyceliumOverlord = true,
	CrystalCrawler = true, SporeStalker = true, CrystalWingBat = true, SporeBehemoth = true,
	CinderScamp = true, FrostShardling = true, PyroclasticDjinn = true, GlacialTitan = true, SoulreaverLich = true}
local STRIDE = {SporeShaman = 1.6, MireBrute = .75, MyceliumOverlord = .5, -- gait radians per stud walked
	CrystalCrawler = .95, SporeStalker = 1.05, SporeBehemoth = .42,
	CinderScamp = 1.9, CinderBrute = 1.15, FrostShardling = 1.35, PyroclasticDjinn = .45, GlacialTitan = .42}
local BREATH = {VenomSpitter = 3.1, SporeShaman = 1.9, MireBrute = 1.5, MyceliumOverlord = 1.2, -- radians a second
	CrystalCrawler = 1.6, SporeStalker = 1.4, CrystalWingBat = 2.2, SporeBehemoth = 1,
	CinderScamp = 2.6, CinderBrute = 1.6, FrostShardling = 1.7, CryptWraith = 1.6, PyroclasticDjinn = 1.1, GlacialTitan = .95,
	SoulreaverLich = 1}

local function register(model)
	local art, root = model:FindFirstChild("Art"), model.PrimaryPart
	local kind = model:GetAttribute("EnemyKind")
	if not art or not root or not kind then return end
	if art:GetAttribute("Skinned") then
		registerSkinned(model, art, kind, root)
		return
	end
	local joints, soft, motorCount = {}, {}, 0
	for _, item in art:GetDescendants() do
		if item:IsA("JointInstance") and not (item.Part0 and item.Part1) then return end
		if item:IsA("Motor6D") then
			joints[item.Name] = item
			motorCount += 1
		elseif item:IsA("Weld") and item.Part0.Name == "Squash and stretch" then
			table.insert(soft, {part = item.Part1, size = item.Part1.Size, weld = item, rest = item.C0})
		end
	end
	if motorCount ~= art:GetAttribute("MotorCount") or #soft ~= art:GetAttribute("SoftCount") then return end
	local seed = (root.Position.X * .83 + root.Position.Z * .17) % (2 * math.pi)
	rigs[model] = {kind = kind, root = root, joints = joints,
		soft = soft, phase = seed, seed = seed, pos = root.Position, moving = 0, stretch = 0, vy = 0, land = 0}
	pending[model] = nil
end

local function slime(r, dt, breath, vy, action, t)
	if r.vy < -4 and vy > r.vy + 3 then
		r.land = math.max(r.land, math.clamp(-r.vy / 19, 0, 1))
	end
	r.vy = vy
	r.land *= math.exp(-dt * 10)
	local bump = if action == "Bump" then pulse(t, .055, .065, .24) else 0
	local air = math.clamp(vy / 23, -.45, 1)
	local target = .034 * breath + air * .24 - r.land * .32 - bump * .16
	r.stretch += (target - r.stretch) * (1 - math.exp(-dt * 21))
	local height = 1 + r.stretch
	local width = 1 / math.sqrt(height)
	local scale = Vector3.new(width, height, width)
	for _, shape in r.soft do
		shape.part.Size = shape.size * scale
		shape.weld.C0 = CFrame.new(shape.rest.Position * scale) * shape.rest.Rotation
	end
	r.joints["Squash and stretch"].Transform = CFrame.new(0, 0, -.34 * bump)
		* angle(-.15 * bump - .03 * air, 0, .023 * math.sin(r.phase) * r.moving)
	local top = r.joints.Sprout or r.joints.Crest
	local sway = if r.joints.Sprout then .21 else .075
	top.Transform = CFrame.new(0, top.C0.Y * r.stretch, 0)
		* angle(-air * sway + r.land * sway + bump * .10, 0, sway * (.25 * breath + .3 * math.sin(r.phase) * r.moving))
end

local function golem(r, breath, action, t, windup)
	local lift, strike = 0, 0
	if action == "Slam" then
		lift = pulse(t, windup * .62, windup * .82, windup * .18)
		strike = pulse(t - windup * .82, windup * .18, windup * .18 + .09, .31)
	end
	breath *= 1 - strike
	local stride = math.sin(r.phase) * r.moving * (1 - math.max(lift, strike))
	local bounce = math.abs(stride) * .10
	local joints = r.joints
	joints.Waist.Transform = CFrame.new(stride * .11, .045 * breath + bounce + .16 * lift - .46 * strike, 0)
		* angle(.12 * lift - .42 * strike, -.085 * stride, .045 * stride + .10 * strike)
	joints.Neck.Transform = angle(.08 * strike - .06 * lift, .055 * breath + .10 * stride, -.035 * stride)
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		joints["Hip " .. side].Transform = CFrame.new(0, math.max(0, sign * math.cos(r.phase)) * .14 * r.moving, 0)
			* angle(sign * stride * .39, 0, .03 * stride)
		joints["Shoulder " .. side].Transform = angle(-sign * stride * .34 + lift * 1.65 + strike * .24 + breath * .028,
			sign * lift * .10, sign * (lift * -.14 + strike * .06))
		joints["Elbow " .. side].Transform = angle(.10 + .09 * sign * stride + lift * .53 - strike * .12, 0, 0)
	end
end

local function guardian(r, breath, action, t, windup)
	local raise, hit, rain, summon = 0, 0, 0, 0
	if action == "Slam" then
		raise = pulse(t, windup * .58, windup * .80, windup * .20)
		hit = pulse(t - windup * .80, windup * .20, windup * .20 + .08, .39)
	elseif action == "Rain" then
		rain = pulse(t, .68, windup, .47)
	elseif action == "Summon" then
		summon = pulse(t, .12, .53, .43)
	end
	local joints = r.joints
	breath *= 1 - hit
	local gait = r.moving * (1 - math.max(raise, hit))
	local rock = math.sin(r.phase) * gait
	joints.Shell.Transform = CFrame.new(.095 * rock, .045 * breath + .06 * math.abs(rock) + .13 * raise - .18 * hit, 0)
		* angle(.065 * rain - .04 * hit, .065 * rock + .10 * raise, .03 * rock + .035 * hit)
	for index, side in {"L", "R"} do
		local sign = if index == 1 then -1 else 1
		local high = index == 1
		joints["Claw shoulder " .. side].Transform = angle(.032 * breath + rain * .16, -.09 * rock - sign * summon * .19,
			sign * (.05 * breath + (if high then .50 * raise - .75 * hit else .18 * raise - .08 * hit)))
		joints["Claw elbow " .. side].Transform = angle(rain * .15, sign * (.11 * summon + .035 * breath),
			sign * (if high then .20 * raise - .225 * hit else .09 * raise))
		joints["Pincer wrist " .. side].Transform = angle(-.10 * rain, .045 * breath,
			sign * (.11 * raise - .165 * hit - .10 * summon))
		joints["Moveable pincer " .. side].Transform = angle(0, 0, -.11 - .06 * breath + .16 * raise - .35 * hit - .23 * summon)
		joints["Gaze " .. side].Transform = angle(.028 * breath - .11 * raise, .08 * math.sin(r.phase * .5 + r.seed) - .08 * rock, 0)
		for leg = 1, 3 do
			local key = side .. leg
			local phase = r.phase + (leg - 1 + index - 1) * math.pi
			local sweep = math.sin(phase) * gait
			local lift = math.max(0, math.cos(phase)) * gait
			joints["Hip " .. key].Transform = angle(.05 * lift, sign * sweep * .24, sign * lift * .17)
			joints["Knee " .. key].Transform = angle(0, 0, sign * (.17 * lift + hit * .14))
			joints["Ankle " .. key].Transform = angle(-.13 * sweep, 0, -sign * lift * .12)
		end
	end
	for i = 1, 3 do
		joints["Dorsal spine " .. i].Transform = angle(.028 * breath - rain * .19 + hit * .12,
			0, (i - 2) * (.034 * breath + rain * .28 + summon * .13))
	end
end

local function queue(model)
	pending[model] = true
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(queue)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
	pending[model], rigs[model] = nil, nil
end)
for _, model in CollectionService:GetTagged(TAG) do queue(model) end

RunService.PreSimulation:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera or dt <= 0 then return end
	for model in pending do register(model) end
	local now = workspace:GetServerTimeNow()
	for model, r in rigs do
		local pos = r.root.Position
		local delta = pos - r.pos
		r.pos = pos
		if (pos - camera.CFrame.Position).Magnitude > 190 then continue end
		local distance = math.min(Vector2.new(delta.X, delta.Z).Magnitude, dt * (if r.skinned then 45 else 16))
		local speed = distance / dt
		r.moving += (math.clamp(speed / 5, 0, 1) - r.moving) * (1 - math.exp(-dt * 9))
		local action = model:GetAttribute("Action")
		local t = now - (model:GetAttribute("ActionStart") or 0)
		local windup = model:GetAttribute("Windup") or 1
		if r.skinned then
			r.phase = (r.phase + distance * (STRIDE[r.unit] or STRIDE[r.kind] or 1)) % (4 * math.pi)
			local breath = math.sin(now * (BREATH[r.unit] or BREATH[r.kind] or 2) + r.seed)
			local step = math.min(dt, 1 / 20)
			local velocity = Vector3.new(delta.X, 0, delta.Z) / dt
			swayStep(r, step, if velocity.Magnitude > 60 then Vector3.zero else velocity)
			if r.kind == "VenomSpitter" then
				venomSpitter(r, step, now, breath, math.clamp(delta.Y / dt, -30, 30), action, t, windup)
			elseif r.kind == "SporeShaman" then
				sporeShaman(r, now, breath, action, t, windup)
			elseif r.kind == "MireBrute" then
				mireBrute(r, now, breath, action, t, windup)
			elseif r.kind == "CrystalCrawler" then
				crystalCrawler(r, now, breath, action, t, windup)
			elseif r.kind == "SporeStalker" then
				sporeStalker(r, now, breath, action, t, windup)
			elseif r.kind == "CrystalWingBat" then
				crystalWingBat(r, now, breath, action, t, windup)
			elseif r.kind == "SporeBehemoth" then
				behemoth(r, now, breath, action, t, windup, model:GetAttribute("Dormant") == true)
			elseif r.kind == "CinderScamp" then
				cinderScamp(r, now, breath, action, t, windup)
			elseif r.kind == "FrostShardling" then
				frostShardling(r, now, breath, action, t, windup)
			elseif r.kind == "PyroclasticDjinn" then
				pyroDjinn(r, now, breath, action, t, windup)
			elseif r.kind == "GlacialTitan" then
				glacialTitan(r, now, breath, action, t, windup)
			elseif r.kind == "SoulreaverLich" then
				soulLich(r, now, breath, action, t, windup)
			elseif SKINNED[r.kind] then
				overlord(r, now, breath, action, t, windup)
			end
			local staff = r.staff
			if staff then -- after the pose: the grip where the posed hand holds it
				staff.motor.Transform = staff.base * staff.mesh.CFrame:Inverse() * staff.bone.TransformedWorldCFrame * staff.offset
			end
			continue
		end
		r.phase = (r.phase + distance * (if r.kind == "Golem" then .97 else 1.36)) % (4 * math.pi)
		local breath = math.sin(now * (if r.kind == "Guardian" then 1.65 else 2.45) + r.seed)
		if r.kind == "Golem" then
			golem(r, breath, action, t, windup)
		elseif r.kind == "Guardian" then
			guardian(r, breath, action, t, windup)
		else
			slime(r, dt, breath, math.clamp(delta.Y / dt, -30, 30), action, t)
		end
	end
end)
