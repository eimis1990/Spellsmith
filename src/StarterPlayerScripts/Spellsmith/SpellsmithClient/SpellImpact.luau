-- How heavy a spell feels, by its tier (wiki/concepts/spell-tiers.md). SpellEffectsController draws each spell's shape
-- from its runes; this module adds the weight on top: the physical sound layers, the shake, the screen, the ground.
--
--   Tier 1  light: its own sounds, a light shake and a recoil on the caster's view
--   Tier 2  + a sub thump, a blast mark and a shock ring on the ground
--   Tier 3  + a sub drop, dust and thrown chips, a harder shake
--   Tier 4  + a boom and a blast wave, and the screen: dark vignette, blur, harder colours, a field-of-view punch,
--           the music ducks. No broken ground, no cinematic
--   Tier 5  an ultimate: invoked first (the caster held still, the world dims, a cinematic on their camera), then the
--           ground breaks (cracks glowing in the element's colour, slabs heaving up, chunks thrown, dust), a quake, one
--           impact frame, the ears ring
--
-- The server sends every spell event with its tier (SpellService.send). Everything here is local to this client.
-- The camera and screen effects (shake, kick, screen pulse, music duck, muffle, cinematic) play only on the
-- caster's own client; the sounds and the ground are for everyone who sees the spell.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local CameraFX = require(script.Parent:WaitForChild("CameraFX"))
local GroundBreak = require(script.Parent:WaitForChild("GroundBreak"))
local GroundImpact = require(script.Parent:WaitForChild("GroundImpact"))
local GroundSurface = require(script.Parent:WaitForChild("GroundSurface"))
local MagicCircles = require(script.Parent:WaitForChild("MagicCircles"))
local Music = require(script.Parent:WaitForChild("MusicController"))

local player = Players.LocalPlayer
local Impact = {}

-- layers: { sound, volume, delay } played over the element's own sound where the spell lands in full; light: the one
-- layer of a small landing (an echo, a drop of a rain). shake: trauma added (CameraFX: shake = trauma squared, so 0.25
-- is a tremor and 0.9 a jolt), fading to nothing `reach` studs away; the caster feels at least `own` of it.
-- reachSound: the distance a landing is heard at full loudness. The rest is what the ground and the screen do.
Impact.TIERS = {
	[1] = { shake = 0.25, reach = 40, own = 0.4, kick = 0.55, layers = {}, reachSound = 24 },
	[2] = { shake = 0.35, reach = 55, own = 0.5, kick = 0.75, layers = { { "sub_thump", 0.55 } }, light = { "sub_thump", 0.35 },
		reachSound = 32, mark = 0.32, ring = 0.45 },
	[3] = { shake = 0.5, reach = 70, own = 0.6, kick = 0.95, layers = { { "sub_drop", 0.6 } }, light = { "sub_thump", 0.45 },
		reachSound = 40, mark = 0.22, ring = 0.35, dust = 12, chips = 6 },
	[4] = { shake = 0.65, reach = 90, own = 0.75, kick = 1.2, layers = { { "heavy_boom", 0.7 }, { "shock_wave", 0.4, 0.03 } },
		light = { "sub_drop", 0.5 }, reachSound = 52, mark = 0.15, ring = 0.25, dust = 16, chips = 9,
		screen = 0.55, blur = 6, punch = 3.5, duck = 0.55, castLayer = 0.45 },
	[5] = { shake = 0.9, reach = 130, own = 0.95, kick = 1.5, reachSound = 70,
		layers = { { "quake", 0.95 }, { "shock_wave", 0.5, 0.03 }, { "rock_rise", 0.5, 0.02 }, { "ground_crack", 0.55, 0.06 }, { "debris", 0.55, 0.4 } },
		light = { "heavy_boom", 0.45 }, crater = true, ring = 0.2, screen = 1, blur = 12, punch = 6, duck = 0.3, frame = true,
		flash = 0.5, muffle = true, castLayer = 0.6 },
	-- tier 6, the mythic spells (since 2026-12-14): an ultimate's weight and more of it, felt and heard from farther;
	-- their own look is Spectacle's (Spectacles.luau)
	[6] = { shake = 1, reach = 180, own = 1, kick = 1.8, reachSound = 95,
		layers = { { "quake", 1 }, { "shock_wave", 0.6, 0.03 }, { "rock_rise", 0.55, 0.02 }, { "ground_crack", 0.6, 0.06 }, { "debris", 0.6, 0.4 } },
		light = { "heavy_boom", 0.5 }, crater = true, ring = 0.15, screen = 1, blur = 14, punch = 7.5, duck = 0.25, frame = true,
		flash = 0.6, muffle = true, castLayer = 0.7 },
}
local TOP = #Impact.TIERS

local ctx -- from SpellEffectsController: sfx, fit, elementOf, folder

function Impact.init(context)
	ctx = context
end

local function tierOf(d)
	return Impact.TIERS[math.clamp(d.tier or 1, 1, TOP)], math.clamp(d.tier or 1, 1, TOP)
end

-- each named layer at most once per `gap` seconds on this client: 24 meteors must not stack 24 quakes
local lastPlayed = {}
local function throttled(key, gap)
	local now = os.clock()
	if now - (lastPlayed[key] or -math.huge) < gap then
		return true
	end
	lastPlayed[key] = now
	return false
end

---------------------------------------------------------------- the ears

-- Every spell sound plays through one SoundGroup with an equaliser, so a tier 5 landing can muffle the world for a
-- moment (the blast in the caster's ears), with a high ring fading over it.
local group = Instance.new("SoundGroup")
group.Name = "SpellsmithSFX"
group.Volume = 1
group.Parent = SoundService
local eq = Instance.new("EqualizerSoundEffect")
eq.HighGain, eq.MidGain, eq.LowGain = 0, 0, 0
eq.Parent = group
Impact.group = group

local function muffle()
	task.delay(0.09, function() -- the blast itself is heard whole; what follows is muffled
		eq.HighGain, eq.MidGain = -22, -7
		task.wait(0.35)
		TweenService:Create(eq, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { HighGain = 0, MidGain = 0 }):Play()
	end)
	local ring = ctx.sfx("ring", nil, 1, 0.16)
	if ring then
		ring.SoundGroup = nil -- the ring is in the ears, not muffled
	end
end

---------------------------------------------------------------- hit-stop

-- The burst's own particles freeze for a beat as it lands (local hit-stop: the world goes on, the blast holds).
function Impact.hitstop(host, seconds)
	if not host then
		return
	end
	local frozen = {}
	for _, e in host:GetDescendants() do
		if e:IsA("ParticleEmitter") then
			frozen[e] = e.TimeScale
			e.TimeScale = 0.06
		end
	end
	task.delay(seconds, function()
		for e, scale in frozen do
			if e.Parent then
				e.TimeScale = scale
			end
		end
	end)
end

---------------------------------------------------------------- casting

-- Every cast, for its caster and everyone who sees it: a heavier spell adds a deep launch under the element's cast,
-- and the caster's own view kicks back with it.
function Impact.cast(tier, at, own)
	local T = Impact.TIERS[math.clamp(tier or 1, 1, TOP)]
	if T.castLayer then
		ctx.sfx("cast_heavy", at, 0.95 + math.random() * 0.1, T.castLayer, nil, 30)
	end
	if own then
		CameraFX.kick(T.kick, (math.random() - 0.5) * T.kick * 0.6, 0.035, 0.16 + 0.03 * tier)
		if tier >= 4 then
			CameraFX.punch(-1.5, 0.05, 0.3) -- a breath in before the release
		end
	end
end

---------------------------------------------------------------- landing

-- Where a spell lands: pos and radius are the landing's, scale (0-1) how much of the tier's weight it carries (an
-- echo, a volatile blast or one drop of a rain carries less than the strike itself). around: the landing is round its
-- caster's own feet (a Nova), so the ground it breaks stays low. Returns nothing.
function Impact.land(d, pos, radius, scale, around)
	local T, tier = tierOf(d)
	scale = math.clamp(scale or 1, 0, 1)
	local own = d.player == player
	local element = ctx.elementOf(d.element)

	-- the physical sound layers: all of them for a full landing, the light one for a small one (each name at most every
	-- 0.12 s, the later layers every 0.35 s)
	local layers = scale >= 0.5 and T.layers or { T.light }
	for i, layer in layers do
		local name, volume, delay = layer[1], layer[2], layer[3] or 0
		if not throttled(name, i == 1 and 0.12 or 0.35) then
			local play = function()
				ctx.sfx(name, pos, 0.95 + math.random() * 0.1, volume * (0.5 + 0.5 * scale), nil, T.reachSound)
			end
			if delay > 0 then
				task.delay(delay, play)
			else
				play()
			end
		end
	end

	-- the shake: the caster's alone (since 2026-12-12; another player's spells shook everyone near them), strongest
	-- where it lands and at least T.own of it wherever the caster stands
	if own then
		CameraFX.shakeAt(T.shake * (0.4 + 0.6 * scale), pos, T.reach, T.own * scale)
	end

	-- the ground
	if T.crater and scale >= 0.3 then
		GroundBreak.crater(pos, radius * 0.85, element.color, scale, around)
		GroundBreak.ring(pos, radius, element.color:Lerp(Color3.new(1, 1, 1), 0.4), T.ring)
	else
		if T.mark and scale >= 0.5 then
			GroundBreak.mark(pos, radius * 0.75, T.mark, 3 + tier)
		end
		if T.ring and scale >= 0.5 then
			GroundBreak.ring(pos, radius, Color3.fromRGB(235, 225, 210), T.ring)
		end
	end
	if T.dust and scale >= 0.5 then
		GroundBreak.dust(pos, radius, T.dust)
	end
	if T.chips and scale >= 0.4 then
		GroundImpact.emit(ctx.folder, pos, math.max(radius * 0.55, 1.5), math.floor(T.chips * scale + 0.5))
	end

	-- the screen, the caster's alone like the shake; one pulse a second at most
	if T.screen and own and not throttled("screen", 0.9) then
		CameraFX.impact({
			strength = T.screen * scale, blur = (T.blur or 0) * scale, color = element.color,
			frame = T.frame and scale >= 0.8, flash = T.flash and scale >= 0.8 and T.flash or 0,
		})
		CameraFX.punch((T.punch or 0) * scale, 0.05, 0.4)
		Music.duck(T.duck or 1, 0.3, 1.6)
		if T.muffle and scale >= 0.8 then
			muffle()
		end
	end
end

-- A heavy landing whose moment is known in advance (a meteor): a breath of air sucked in just before it.
function Impact.before(d, pos, seconds)
	local _, tier = tierOf(d)
	if tier >= 4 and seconds > 0.4 then
		task.delay(seconds - 0.38, function()
			ctx.sfx("suck", pos, 1, tier >= 5 and 0.6 or 0.4, nil, Impact.TIERS[tier].reachSound)
		end)
	end
end

---------------------------------------------------------------- the ultimate's invoke

-- The shots of a tier 5 spell's cinematic on its caster's camera, after the invoke: what the spell does decides where
-- the camera goes. root is the caster's HumanoidRootPart (held still), target where the spell is aimed.
local function shotsFor(d, root, target, invoke)
	local base = root.CFrame
	local look = (target - base.Position) * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.5 and look.Unit or base.LookVector * Vector3.new(1, 0, 1)
	local right = look:Cross(Vector3.yAxis)
	local at = base.Position
	local function ease(t)
		return TweenService:GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end
	local function move(fromPos, fromLook, toPos, toLook)
		return function(t)
			local e = ease(t)
			return CFrame.lookAt(fromPos:Lerp(toPos, e), fromLook:Lerp(toLook, e))
		end
	end
	local shots = {
		-- the invoke: low in front of the caster, looking up at them and their circle, pushing in as the power gathers
		{ time = invoke, cf = move(at + look * 12 + right * 7.5 + Vector3.yAxis * 0.4, at - Vector3.yAxis * 0.2,
			at + look * 8.5 + right * 5 + Vector3.yAxis * 0.9, at + Vector3.yAxis * 0.6), fov = function(t) return 58 - 8 * t end },
	}
	local spell = d.behavior
	local dist = (target - at).Magnitude
	if spell == "Meteor" then
		-- from high behind and well to the side of the caster (clear of their staff), swinging out over the circle as
		-- the strike falls on it
		local delay = d.delay or 1.2
		local radius = d.radius or 10
		table.insert(shots, { time = delay + 0.6, onStart = function() ctx.sfx("cine_whoosh", nil, 1, 0.35) end,
			cf = move(at - look * 6 + right * 9 + Vector3.yAxis * 9, target + Vector3.yAxis * 2,
				target - look * (radius * 1.3 + 8) + right * (radius * 1.1 + 6) + Vector3.yAxis * (radius * 0.8 + 8), target), fov = 62 })
	elseif spell == "Beam" then
		-- high over the caster's shoulder and well to the side, down the beam, drawing back as it fires
		table.insert(shots, { time = (d.charge or 0.5) + 0.75,
			cf = move(at - look * 8 + right * 6 + Vector3.yAxis * 4.5, at + look * 22,
				at - look * 11 + right * 8 + Vector3.yAxis * 6.5, at + look * 28), fov = function(t) return 60 + 8 * t end })
	elseif spell == "Nova" then
		-- a crane up and back from the caster, to see the ring blow out round them
		table.insert(shots, { time = 1.05, onStart = function() ctx.sfx("cine_whoosh", nil, 0.9, 0.3) end,
			cf = move(at - look * 12 + right * 4 + Vector3.yAxis * 8, at + Vector3.yAxis * 1, at - look * 14 + right * 5 + Vector3.yAxis * 22, at), fov = 66 })
	elseif spell == "Rain" then
		-- high over the marked ground as the strikes begin to fall
		table.insert(shots, { time = 1.8, onStart = function() ctx.sfx("cine_whoosh", nil, 1.1, 0.3) end,
			cf = move(at - look * 6 + right * 4 + Vector3.yAxis * 8, target + Vector3.yAxis * 8,
				target - look * (math.max(dist, 12) * 0.6 + 8) + right * 8 + Vector3.yAxis * 18, target), fov = 64 })
	else
		table.insert(shots, { time = 1, cf = move(at - look * 6 + right * 3 + Vector3.yAxis * 3, target, at - look * 8 + right * 3 + Vector3.yAxis * 4, target), fov = 62 })
	end
	return shots
end

-- The invoke of a tier 5 spell, from the server's cast event (d.invoke seconds before the spell is cast). Everyone sees
-- its circle open under the caster, a light gather and hears it rise; its caster is held still, the world dims, and
-- (unless cinematics are off) their camera plays the spell's cinematic.
function Impact.invoke(d, char, shape)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not d.invoke then
		return
	end
	local element = ctx.elementOf(d.element)
	local invoke = d.invoke
	local feet = GroundSurface.at(root.Position, 4, 0.12)
	local design = MagicCircles.forElement(d.element)
	local rig = MagicCircles.new(design)
	rig:paint(element.color, element.color2, 0.1)
	rig:place(feet, 3)
	rig:show(ctx.folder)
	local light = Instance.new("PointLight")
	light.Color = element.color
	light.Range = 4
	light.Brightness = 1
	light.Parent = rig.part
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = math.clamp((os.clock() - start) / invoke, 0, 1)
		if not rig.part.Parent or t >= 1 then
			conn:Disconnect()
			return
		end
		rig:step(dt * (1 + 3 * t)) -- it turns faster as the power gathers
		rig:place(feet, 3 + 11 * TweenService:GetValue(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
		light.Range = 4 + 18 * t
		light.Brightness = 1 + 3 * t
	end)
	task.delay(invoke, function()
		conn:Disconnect()
		MagicCircles.flash(design, feet, 16, element.color, ctx.folder)
		rig:destroy()
		if d.player == player then -- the caster's alone, like every spell's shake
			CameraFX.shakeAt(0.3, feet, 60, 0.6)
		end
	end)
	ctx.sfx("invoke", root, ctx.fit("invoke", invoke), 0.75, nil, 40)

	if d.player ~= player then
		return
	end
	-- the caster: held still through the invoke, the world dimmed, and the cinematic (not over another one: a market's
	-- view or a mission's cinematic already has the camera)
	CameraFX.hold(invoke)
	CameraFX.rumble(0.3, invoke)
	CameraFX.mood({ brightness = -0.13, contrast = 0.18, saturation = -0.4, vignette = 0.65, lines = 0.55, color = element.color:Lerp(Color3.new(1, 1, 1), 0.5) }, invoke)
	Music.duck(0.4, invoke, 1.2)
	local target = typeof(d.aim) == "Vector3" and d.aim or (root.Position + root.CFrame.LookVector * 30)
	local flat = (target - root.Position) * Vector3.new(1, 0, 1)
	if flat.Magnitude > 60 then -- Config.MaxCastRange: where the server will put it
		target = root.Position + flat.Unit * 60
	end
	if workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
		CameraFX.cinematic(shotsFor(shape or d, root, target, invoke), { grace = 0.3, out = 0.4 })
	end
end

return Impact
