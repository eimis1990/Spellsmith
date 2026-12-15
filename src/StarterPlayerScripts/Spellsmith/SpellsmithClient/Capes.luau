-- The wizard capes on this client (wiki/entities/wizard-capes.md). Each cape is one skinned mesh with three chains of
-- four bones hanging down the back (assets/models/capes); every client bends the bones of every cape near its camera,
-- since a bone's Transform does not replicate:
--   * a worn cape swings back as its wearer runs and lifts as they fall, lags to the side as they strafe, settles on a
--     spring, and ripples in a wave that runs down it (faster with speed). While its wearer levitates it billows, its
--     runes glow brighter, its particles thicken and it leaves its trail.
--   * a cape in the Cape Hall floats over its stand, bobbing (it does not turn: since 2026-12-14, the owner), billowing
--     in a breeze, over a small magic circle in its colours, under a label with its tier, name (in its rarity's colour)
--     and price or whether the player has it. E at its stand, or a click or tap on it, opens the cape viewer.
-- Every cape gets its particles (ReplicatedStorage.SpellsmithCapeFX, studio/build_cape_fx.luau) and, from tier V, its
-- moving parts (CapeLooks.luau): stars, orbs and shards circling it, gears and clock hands turning on it, lightning
-- forking over it, tendrils of shadow hanging from it. All of it is this client's own and changes no game state.
-- It also greets a cape put on (Capes.onFx).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local MagicCircles = require(script.Parent.MagicCircles)
local Looks = require(script.Parent.CapeLooks)
local UI = require(script.Parent.UIKit)

local Capes = {}

local CAPE_TAG, DISPLAY_TAG = "SpellsmithCape", "SpellsmithCapeDisplay"
local CHAINS = { "L", "M", "R" }
local HEM = { "L4", "M4", "R4" }
local SHARE = { 0.5, 0.22, 0.16, 0.12 } -- how a swing is shared down a chain: most at the shoulders, the rest curls
local RANGE = 160 -- studs from the camera; farther capes are left as they are
local FX_RANGE = 110 -- and farther than this their moving parts and particles rest
local BOOST = 2.5 -- the particles' rate while the wearer levitates
local LABEL_RANGE = 46 -- studs from the camera within which a stand's label shows
local LABEL_NEAR = 17 -- and only while the player stands within this of its stand

local player = Players.LocalPlayer
local ctx = nil -- { state = function() -> the client's progress state (capes, cape, coins, level) }
local worn = {} -- [cape model] = rig
local shown = {} -- [display model] = rig
local holder -- an invisible anchored part carrying the tendrils' attachments

local function clamp(x, a, b)
	return math.max(a, math.min(b, x))
end

local function plain(p)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	return p
end

local function fxFolder()
	return workspace:FindFirstChild("Effects") or workspace
end

---------------------------------------------------------------- moving parts

-- A prop: its parts and how to place it at a frame. Props from SpellsmithCapeFX.Props are 1 stud across, made round
-- the point they turn about (their Center attribute); "Orb" and "VoidOrb" are built here.
local function glowBall(size, color, transparency)
	local ball = plain(Instance.new("Part"))
	ball.Shape, ball.Size, ball.Material = Enum.PartType.Ball, Vector3.one * size, Enum.Material.Neon
	ball.Color, ball.Transparency = color, transparency or 0
	return ball
end

local function makeProp(o, folder, i)
	local fx = ReplicatedStorage:FindFirstChild("SpellsmithCapeFX")
	local s = o.scale or o.size or 1
	local color = (o.colors and o.colors[i]) or o.color or Color3.new(1, 1, 1)
	local prop = { parts = {} }
	if o.prop == "Jelly" then -- a glowing glass bell over a bright core, its rim trailing light as it swims
		local bell = plain(Instance.new("Part"))
		bell.Size, bell.Material, bell.Color, bell.Transparency = Vector3.one * s, Enum.Material.Glass, color, 0.35
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = Vector3.new(1, 0.62, 1)
		mesh.Parent = bell
		local core = glowBall(s * 0.4, color:Lerp(Color3.new(1, 1, 1), 0.5), 0.15)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(-s * 0.35, -s * 0.2, 0), Vector3.new(s * 0.35, -s * 0.2, 0)
		a0.Parent, a1.Parent = bell, bell
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Lifetime, trail.LightEmission, trail.FaceCamera = 0.7, 1, true
		trail.Color = ColorSequence.new(color)
		trail.Transparency = NumberSequence.new(0.35, 1)
		trail.Parent = bell
		prop.parts = { bell, core }
		prop.place = function(cf, t)
			local squish = 1 + 0.12 * math.sin(t * 4)
			mesh.Scale = Vector3.new(squish, 0.62 / squish, squish)
			bell.CFrame = cf
			core.CFrame = cf * CFrame.new(0, -s * 0.05, 0)
		end
	elseif o.prop == "Ember" or o.prop == "Gem" then -- a small glowing ball (the ten elements' orbs, a dragon's embers)
		local ball = glowBall(s, color, if o.prop == "Ember" then 0.1 else 0)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = color, 4, 0.8
		light.Parent = ball
		prop.parts = { ball }
		prop.place = function(cf, t)
			ball.CFrame = cf
			if o.prop == "Ember" then
				ball.Transparency = 0.1 + 0.5 * (0.5 + 0.5 * math.sin(t * 6 + i * 2))
			end
		end
	elseif o.prop == "Wisp" then -- a soul wisp: a glowing ball with a trail fading behind it
		local ball = glowBall(s, color, 0.05)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, s * 0.45, 0), Vector3.new(0, -s * 0.45, 0)
		a0.Parent, a1.Parent = ball, ball
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Lifetime, trail.LightEmission, trail.FaceCamera = 0.9, 1, true
		trail.Color = ColorSequence.new(color, Color3.fromRGB(170, 140, 255))
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		trail.WidthScale = NumberSequence.new(1, 0.1)
		trail.Parent = ball
		prop.parts = { ball }
		prop.place = function(cf)
			ball.CFrame = cf
		end
	elseif o.prop == "Planet" then -- a small planet with a tilted ring
		local ball = plain(Instance.new("Part"))
		ball.Shape, ball.Size, ball.Material, ball.Color = Enum.PartType.Ball, Vector3.one * s, Enum.Material.SmoothPlastic, color
		local glow = glowBall(s * 1.12, color:Lerp(Color3.new(1, 1, 1), 0.3), 0.75)
		local ringTemplate = fx and fx.Props:FindFirstChild("Dial")
		local ring = ringTemplate and plain(ringTemplate:Clone())
		if ring then
			ring.Size = ringTemplate.Size * s * 1.9
			ring.Material, ring.Color, ring.Transparency = Enum.Material.Neon, color:Lerp(Color3.new(1, 1, 1), 0.45), 0.2
		end
		prop.parts = { ball, glow, ring }
		prop.place = function(cf, t)
			ball.CFrame, glow.CFrame = cf, cf
			if ring then
				ring.CFrame = cf * CFrame.Angles(math.rad(70), t * 0.6, math.rad(18))
			end
		end
	elseif o.prop == "Disc" then -- the Solar Eclipse's moon: a black disc facing out
		local disc = plain(Instance.new("Part"))
		disc.Shape, disc.Size, disc.Material, disc.Color = Enum.PartType.Cylinder, Vector3.new(0.05, s, s), Enum.Material.SmoothPlastic, Color3.fromRGB(6, 4, 10)
		prop.parts = { disc }
		prop.place = function(cf)
			disc.CFrame = cf * CFrame.Angles(0, math.rad(90), 0) -- the cylinder's axis (X) out of the back
		end
	elseif o.prop == "Orb" then
		local shell = plain(Instance.new("Part"))
		shell.Shape, shell.Size, shell.Material = Enum.PartType.Ball, Vector3.one * s, Enum.Material.Glass
		shell.Color, shell.Transparency = o.color, 0.35
		local core = plain(Instance.new("Part"))
		core.Shape, core.Size, core.Material = Enum.PartType.Ball, Vector3.one * s * 0.45, Enum.Material.Neon
		core.Color, core.Transparency = Color3.fromRGB(200, 250, 255), 0.35
		prop.parts = { shell, core }
		prop.place = function(cf)
			shell.CFrame, core.CFrame = cf, cf
		end
	elseif o.prop == "VoidOrb" then
		local ball = plain(Instance.new("Part"))
		ball.Shape, ball.Size, ball.Material = Enum.PartType.Ball, Vector3.one * s, Enum.Material.SmoothPlastic
		ball.Color = Color3.fromRGB(8, 0, 16)
		local ringTemplate = fx and fx.Props:FindFirstChild("Dial")
		local ring = ringTemplate and plain(ringTemplate:Clone())
		if ring then
			ring.Size = ringTemplate.Size * s * 1.5
			ring.Material, ring.Color = Enum.Material.Neon, o.color
		end
		prop.parts = { ball, ring }
		prop.place = function(cf, t)
			ball.CFrame = cf
			if ring then
				ring.CFrame = cf * CFrame.Angles(math.rad(70), t * 2, 0)
			end
		end
	else
		local template = fx and fx.Props:FindFirstChild(o.prop)
		if not template then
			return nil
		end
		local part = plain(template:Clone())
		part.Size = template.Size * s
		part.Color = color
		part.Material = o.material or (o.prism and Enum.Material.Glass) or Enum.Material.Metal
		part.Transparency = o.transparency or (o.prism and 0.2 or 0)
		local centre = (template:GetAttribute("Center") or Vector3.zero) * s
		prop.parts = { part }
		prop.place = function(cf)
			part.CFrame = cf * CFrame.new(centre)
		end
		prop.part = part
	end
	for _, p in prop.parts do
		if p then
			p.Parent = folder
		end
	end
	return prop
end

-- The capes' effect library, once it has reached this client: a cape can arrive first (a player's own, as their
-- character spawns), so a cape is decorated when the library is here, not when the cape is (Capes.luau's frame loop).
local function fxLibrary()
	local fx = ReplicatedStorage:FindFirstChild("SpellsmithCapeFX")
	return fx and fx:FindFirstChild("Props") and fx or nil
end

local function decorate(rig)
	local look = Looks[rig.id] or {}
	local fx = fxLibrary()
	local set = fx and fx:FindFirstChild(rig.id)
	rig.emitters = {}
	if set then
		for _, pe in (set:FindFirstChild("Cloth") and set.Cloth:GetChildren() or {}) do
			local e = pe:Clone()
			e.Parent = rig.mesh -- a part's emitter fills its box: the particles come from all over the cape
			table.insert(rig.emitters, e)
		end
		for _, pe in (set:FindFirstChild("Hem") and set.Hem:GetChildren() or {}) do
			for _, name in HEM do
				local e = pe:Clone()
				e.Rate = (e:GetAttribute("BaseRate") or e.Rate) / #HEM
				e:SetAttribute("BaseRate", e.Rate)
				e.Parent = rig.bones[name]
				table.insert(rig.emitters, e)
			end
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "CapeFX_" .. rig.id
	folder.Parent = fxFolder()
	rig.fx = folder
	rig.orbits = {}
	for _, o in look.orbit or {} do
		for i = 1, o.count do
			local prop = makeProp(o, folder, i)
			if prop then
				table.insert(rig.orbits, { o = o, i = i, prop = prop })
			end
		end
	end
	rig.surface = {}
	local k = rig.k
	for _, o in look.surface or {} do
		local bone = rig.bones[o.bone]
		local prop = bone and makeProp(o, folder, 1)
		if prop then
			-- where it lies on the cloth, from its bone's rest: the cape's point stretched to the wearer, in the mesh
			local rest = rig.mesh.PivotOffset * CFrame.new(o.at * k + Vector3.new(0, 0, 0.06))
			table.insert(rig.surface, { o = o, bone = bone, prop = prop, offset = rig.boneRest[o.bone]:Inverse() * rest })
		end
	end
	if look.arcs then
		rig.arcs = {}
		for a = 1, look.arcs.count do
			local segs = {}
			for i = 1, 6 do
				local p = plain(Instance.new("Part"))
				p.Material, p.Color, p.Transparency = Enum.Material.Neon, look.arcs.color, 1
				p.Size = Vector3.new(look.arcs.width, look.arcs.width, 0.2)
				p.Parent = folder
				segs[i] = p
			end
			rig.arcs[a] = segs
		end
		rig.arcAt = 0
	end
	if look.tendrils then
		local wisp = fx and fx:FindFirstChild("Void") and fx.Void:FindFirstChild("Wisp")
		rig.tendrils = {}
		for i, name in look.tendrils.bones do
			if wisp and rig.bones[name] then
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Parent, a1.Parent = holder, holder
				local beam = wisp:Clone()
				beam.Attachment0, beam.Attachment1 = a0, a1
				beam.Parent = holder
				table.insert(rig.tendrils, { bone = rig.bones[name], a0 = a0, a1 = a1, beam = beam, i = i })
			end
		end
	end
	rig.shimmer = look.shimmer
	rig.aurora = look.aurora
	rig.pulse = look.pulse
	if look.halo then -- a magic circle standing upright behind the back (the Archmage Regalia)
		local h = look.halo
		rig.halo = MagicCircles.new(h.design)
		rig.halo:paint(h.color, h.accent, 0.05)
		rig.halo:show(folder)
	end
end

local function undecorate(rig)
	if rig.fx then
		rig.fx:Destroy()
	end
	for _, t in rig.tendrils or {} do
		t.beam:Destroy()
		t.a0:Destroy()
		t.a1:Destroy()
	end
	for _, inst in rig.trailParts or {} do
		inst:Destroy()
	end
	rig.trail, rig.trailParts, rig.trailOn = nil, nil, nil
	if rig.circle then
		rig.circle:destroy()
	end
	if rig.halo then
		rig.halo:destroy()
	end
	if rig.card then
		rig.card:Destroy()
	end
end

local rnd = Random.new()

-- A fork of lightning from a to b over six segments, each bent off the line a little.
local function drawArc(segs, a, b, show)
	local pts = { a }
	local dir = b - a
	local side = dir:Cross(Vector3.yAxis)
	side = side.Magnitude > 1e-3 and side.Unit or Vector3.xAxis
	local up = dir:Cross(side)
	up = up.Magnitude > 1e-3 and up.Unit or Vector3.yAxis
	for i = 1, 5 do
		local f = i / 6
		table.insert(pts, a + dir * f + side * rnd:NextNumber(-0.22, 0.22) + up * rnd:NextNumber(-0.22, 0.22))
	end
	table.insert(pts, b)
	for i, seg in segs do
		local p, q = pts[i], pts[i + 1]
		seg.Size = Vector3.new(seg.Size.X, seg.Size.Y, (q - p).Magnitude + 0.04)
		seg.CFrame = CFrame.lookAt((p + q) / 2, q)
		seg.Transparency = show and 0.05 or 1
	end
end

local function stepLook(rig, dt, t, near, lev)
	if not rig.decorated and fxLibrary() then
		rig.decorated = true
		decorate(rig)
	end
	if rig.fx then
		rig.fx.Parent = if near then fxFolder() else nil
	end
	for _, e in rig.emitters do
		e.Enabled = near
		local base = e:GetAttribute("BaseRate") or e.Rate
		e.Rate = base * (lev and BOOST or 1)
	end
	if not near then
		for _, tdr in rig.tendrils or {} do
			tdr.beam.Enabled = false
		end
		return
	end
	local mesh = rig.mesh
	local pivot = mesh.CFrame * mesh.PivotOffset -- the cape's origin, wherever it is (on a back or over a stand)
	local k = rig.k
	for _, entry in rig.orbits do
		local o, i = entry.o, entry.i
		local theta = 2 * math.pi * (t / o.period + (i - 1) / o.count)
		local r = o.radius * k.X
		local off = if o.plane == "back" then Vector3.new(math.cos(theta) * r, math.sin(theta) * r, 0)
			else Vector3.new(math.cos(theta) * r, 0, math.sin(theta) * r)
		local bob = (o.bob or 0) * math.sin(t * 1.7 + i * 2.1)
		local at = pivot * CFrame.new(o.centre * k + off + Vector3.new(0, bob, 0))
		local turn
		if o.plane == "back" and o.radius == 0 then
			turn = CFrame.Angles(0, 0, theta) -- a dial or gear turning on the spot, facing out
		elseif o.plane == "back" then
			turn = CFrame.Angles(0, 0, t * (o.spin or 0) + i)
		else
			turn = CFrame.Angles(0.35, t * (o.spin or 0) + i * 1.3, 0.2)
		end
		entry.prop.place(at * turn, t)
		if o.twinkle and entry.prop.part then
			entry.prop.part.Transparency = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(t * 3.1 + i * 1.9))
		end
		if o.prism and entry.prop.part then
			entry.prop.part.Color = Color3.fromHSV((t * 0.12 + i * 0.17) % 1, 0.35, 1)
		end
	end
	for _, entry in rig.surface do
		local spin = 2 * math.pi * t / entry.o.period
		entry.prop.place(entry.bone.TransformedWorldCFrame * entry.offset * CFrame.Angles(0, 0, spin))
	end
	if rig.arcs then
		rig.arcAt -= dt
		if rig.arcAt <= 0 then
			rig.arcAt = (Looks[rig.id].arcs.every) * (lev and 0.6 or 1)
			local names = {}
			for _, c in CHAINS do
				for b = 1, 4 do
					table.insert(names, c .. b)
				end
			end
			for _, segs in rig.arcs do
				local a = rig.bones[names[rnd:NextInteger(1, #names)]].TransformedWorldCFrame.Position
				local b = rig.bones[names[rnd:NextInteger(1, #names)]].TransformedWorldCFrame.Position
				local out = pivot:VectorToWorldSpace(Vector3.new(0, 0, 0.12))
				drawArc(segs, a + out, b + out + pivot:VectorToWorldSpace(Vector3.new(rnd:NextNumber(-0.4, 0.4), rnd:NextNumber(-0.4, 0.4), 0)),
					(a - b).Magnitude > 0.5 and rnd:NextNumber() < (lev and 0.95 or 0.7))
			end
		end
	end
	for _, tdr in rig.tendrils or {} do
		local base = tdr.bone.TransformedWorldCFrame.Position
		local len = Looks.Void.tendrils.length * k.Y * (lev and 1.3 or 1)
		local sway = math.sin(t * 1.4 + tdr.i * 1.7) * 0.6
		tdr.a0.WorldPosition = base
		-- streaming out behind, only a little downwards (down into the floor or a stand they would not show)
		tdr.a1.WorldPosition = base + pivot:VectorToWorldSpace(Vector3.new(sway, -len * 0.25, len * 0.9))
		tdr.beam.CurveSize0 = math.sin(t * 2.2 + tdr.i) * 0.9
		tdr.beam.CurveSize1 = math.cos(t * 1.8 + tdr.i * 1.3) * 0.7
		tdr.beam.Enabled = true
	end
	if rig.shimmer and rig.look then
		pcall(function()
			rig.look.EmissiveTint = Color3.fromHSV((t * 0.15) % 1, 0.4, 1)
		end)
	end
	if rig.aurora and rig.look then -- the northern lights drift through their colours
		local list = rig.aurora
		local f = (t * 0.12) % #list
		local a, b = list[math.floor(f) + 1], list[(math.floor(f) + 1) % #list + 1]
		pcall(function()
			rig.look.EmissiveTint = a:Lerp(b, f % 1)
		end)
	end
	if rig.pulse and rig.look then -- a heartbeat in the glow
		local beat = math.max(0, math.sin(t * math.pi * 2 * rig.pulse.speed)) ^ 3
		pcall(function()
			rig.look.EmissiveStrength = rig.glow * (lev and 1.9 or 1) * (1 + rig.pulse.amount * beat)
		end)
	end
	if rig.halo then
		local h = Looks[rig.id].halo
		local at = pivot * CFrame.new(h.centre * k)
		rig.halo:place(at.Position, h.size * k.X)
		rig.halo.part.CFrame = at * CFrame.Angles(math.rad(90), 0, 0) -- upright, its face out of the back
		rig.halo:step(dt)
	end
end

---------------------------------------------------------------- bones

-- The chains' bones and each one's rest in the cape's own space (the mesh's), for turning them about the cape's axes
-- whatever way the importer laid the bones.
local function rigOf(model)
	local mesh = model.PrimaryPart or model:FindFirstChild("Cape")
	if not mesh then
		return nil
	end
	local chains, bones, boneRest = {}, {}, {}
	for ci, c in CHAINS do
		local chain = {}
		for k = 1, 4 do
			local bone = mesh:FindFirstChild(c .. k, true)
			if not (bone and bone:IsA("Bone")) then
				return nil
			end
			bone.Transform = CFrame.identity
			chain[k] = { bone = bone }
			bones[c .. k] = bone
		end
		chains[ci] = chain
	end
	for name, bone in bones do
		boneRest[name] = mesh.CFrame:Inverse() * bone.WorldCFrame
	end
	for _, chain in chains do
		for _, b in chain do
			b.rest = (mesh.CFrame:Inverse() * b.bone.WorldCFrame).Rotation
			b.restInv = b.rest:Inverse()
		end
	end
	local look = mesh:FindFirstChildOfClass("SurfaceAppearance")
	local id = model:GetAttribute("Cape")
	local rig = { mesh = mesh, model = model, id = id, cape = Config.cape(id), chains = chains, bones = bones,
		boneRest = boneRest, k = model:GetAttribute("Fit") or Vector3.one, swing = 0.05, swingV = 0, side = 0, sideV = 0,
		phase = math.random() * 10, look = look, glow = model:GetAttribute("Glow") or (look and look.EmissiveStrength) or 1,
		emitters = {}, orbits = {}, surface = {}, decorated = false } -- decorated on its first frame with the library here
	return rig
end

-- Bends the bones: swing (radians, the hem back), side (radians, the hem to the wearer's right), and a ripple of size
-- flutter at the rig's phase.
local function pose(rig, swing, side, flutter)
	local t = rig.phase
	for ci, chain in rig.chains do
		local edge = ci - 2 -- -1, 0, 1: the left and right chains twist against each other
		for k, b in chain do
			local down = 0.35 + 0.65 * k / 4
			local wave = flutter * math.sin(t - k * 1.1 + ci * 0.8) * down
			local twist = flutter * 0.45 * edge * math.sin(t * 0.8 + ci * 1.7 - k) * down
			local turn = CFrame.Angles(-(swing * SHARE[k] + wave), 0, side * SHARE[k] + twist)
			b.bone.Transform = b.restInv * turn * b.rest
		end
	end
end

local function spring(value, velocity, target, dt, k, c)
	local a = k * (target - value) - c * velocity
	velocity += a * dt
	return value + velocity * dt, velocity
end

local function levitating(char)
	local p = Players:GetPlayerFromCharacter(char)
	local untilTime = p and p:GetAttribute("LevitateUntil")
	return type(untilTime) == "number" and workspace:GetServerTimeNow() < untilTime + 0.6
end

-- The trail a worn cape leaves while its wearer levitates (and the two highest capes also when running). Its strength
-- (Config.Capes' trail, 0 to 1) sets how wide it is, how long it lasts and how strong its head shows, so it grows with
-- the tier; its colours run from the cape's colour to its accent. Since 2026-12-13 (the owner: "improve our trail
-- affect, I want that trails would be not just simple line") it is layered (tools/vfx/cape_trail_textures.py):
--   * the ribbon: a soft band of curling wisps, as wide as the trail is strong (the Void Shroud's is its wisp smoke);
--   * the core: a thin bright line down its middle;
--   * from strength 0.5, two thin streamers whose points circle the back in opposite phase, so they twist round it;
--   * star dust shed along the path, more the stronger the trail.
local TRAIL_RIBBON = "rbxassetid://80177950574107"
local TRAIL_STREAK = "rbxassetid://100606516655773"
local TRAIL_STAR = "rbxassetid://129263943569688"
local TRAIL_Y, TRAIL_Z = -1.4, 0.7 -- low on the back, in the root's space

local function trailFor(rig, root)
	local cape = rig.cape
	if not cape or (cape.trail or 0) <= 0 then
		return
	end
	local s = cape.trail
	local k = rig.k.X
	local half = (0.4 + 0.75 * s) * k
	local life = 0.25 + 0.75 * s
	local head = 0.7 - 0.5 * s
	local white = Color3.new(1, 1, 1)
	local colors = ColorSequence.new(cape.color, cape.accent)
	local made, trails = {}, {}
	local function attach(name, pos)
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = pos
		a.Parent = root
		table.insert(made, a)
		return a
	end
	local function trail(name, a0, a1, props)
		local tr = Instance.new("Trail")
		tr.Name = name
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.FaceCamera = true
		tr.LightInfluence = 0.15
		for key, value in props do
			tr[key] = value
		end
		tr.Enabled = false
		tr.Parent = root
		table.insert(made, tr)
		table.insert(trails, tr)
		return tr
	end
	local void = rig.id == "Void"
	local fx = ReplicatedStorage:FindFirstChild("SpellsmithCapeFX")
	local wisp = void and fx and fx:FindFirstChild("Void") and fx.Void:FindFirstChild("Wisp")

	trail("CapeTrail", attach("CapeTrail0", Vector3.new(-half, TRAIL_Y, TRAIL_Z)), attach("CapeTrail1", Vector3.new(half, TRAIL_Y, TRAIL_Z)), {
		Texture = wisp and wisp.Texture or TRAIL_RIBBON,
		TextureMode = Enum.TextureMode.Wrap,
		TextureLength = 3 + 4 * s,
		Lifetime = life,
		Color = wisp and ColorSequence.new(Color3.fromRGB(160, 80, 255), Color3.fromRGB(20, 0, 40)) or colors,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, head), NumberSequenceKeypoint.new(0.55, head + (1 - head) * 0.45),
			NumberSequenceKeypoint.new(1, 1) }),
		WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 0.15) }),
		LightEmission = 0.35, -- mostly its own colour: fully additive, it washed out over bright ground
	})
	local core = half * 0.28
	trail("CapeTrailCore", attach("CapeCore0", Vector3.new(-core, TRAIL_Y, TRAIL_Z + 0.02)), attach("CapeCore1", Vector3.new(core, TRAIL_Y, TRAIL_Z + 0.02)), {
		Texture = TRAIL_STREAK,
		TextureMode = Enum.TextureMode.Stretch,
		Lifetime = life * 0.6,
		Color = ColorSequence.new((void and Color3.fromRGB(200, 140, 255) or cape.color):Lerp(white, 0.55), void and Color3.fromRGB(120, 40, 220) or cape.accent),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, head * 0.3), NumberSequenceKeypoint.new(1, 1) }),
		WidthScale = NumberSequence.new(1, 0.2),
		LightEmission = 1,
	})
	local streamers = {}
	if s >= 0.5 then
		for i = 1, 2 do
			local a0 = attach("CapeStreamer" .. i .. "a", Vector3.new(0, TRAIL_Y, TRAIL_Z))
			local a1 = attach("CapeStreamer" .. i .. "b", Vector3.new(0, TRAIL_Y, TRAIL_Z))
			trail("CapeStreamer" .. i, a0, a1, {
				Texture = TRAIL_STREAK,
				TextureMode = Enum.TextureMode.Stretch,
				Lifetime = life * 1.15,
				Color = ColorSequence.new(cape.accent:Lerp(white, 0.3), cape.color),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, head * 0.4), NumberSequenceKeypoint.new(0.7, 0.6),
					NumberSequenceKeypoint.new(1, 1) }),
				WidthScale = NumberSequence.new(1, 0),
				LightEmission = 1,
			})
			table.insert(streamers, { a0 = a0, a1 = a1, phase = i * math.pi })
		end
	end
	local dust = Instance.new("ParticleEmitter")
	dust.Name = "CapeDust"
	dust.Texture = TRAIL_STAR
	dust.Color = void and ColorSequence.new(Color3.fromRGB(200, 140, 255), Color3.fromRGB(90, 30, 170)) or colors
	dust.LightEmission = 1
	dust.LightInfluence = 0
	dust.Rate = 4 + 26 * s
	dust.Lifetime = NumberRange.new(0.4 + 0.6 * life, 0.7 + life)
	dust.Speed = NumberRange.new(0.4, 1.8)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Drag = 2.5
	dust.Acceleration = Vector3.new(0, -1.5, 0)
	dust.Rotation = NumberRange.new(0, 360)
	dust.RotSpeed = NumberRange.new(-120, 120)
	local size = (0.25 + 0.3 * s) * k
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.15, size), NumberSequenceKeypoint.new(1, 0) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.7, 0.35), NumberSequenceKeypoint.new(1, 1) })
	dust.Enabled = false
	dust.Parent = attach("CapeDust", Vector3.new(0, TRAIL_Y + 0.2, TRAIL_Z + 0.1))
	table.insert(made, dust)
	rig.trail = trails[1]
	rig.trailParts, rig.trails, rig.streamers, rig.dust = made, trails, streamers, dust
	rig.trailHalf, rig.trailStrength = half, s
end

-- Turns the cape's trail on or off and, while on, twists its streamers round the back.
local function stepTrail(rig, on, t)
	if rig.trailOn ~= on then
		rig.trailOn = on
		for _, tr in rig.trails do
			tr.Enabled = on
		end
		rig.dust.Enabled = on
	end
	if on then
		local r = rig.trailHalf * 0.85
		local w = 0.14 * rig.k.X -- each streamer's half width
		for _, st in rig.streamers do
			local a = t * (5 + 4 * rig.trailStrength) + st.phase
			local c, sn = math.cos(a), math.sin(a)
			local at = Vector3.new(c * r, TRAIL_Y + 0.1 + sn * r * 0.55, TRAIL_Z)
			local out = Vector3.new(c, sn * 0.55, 0).Unit * w
			st.a0.Position, st.a1.Position = at - out, at + out
		end
	end
end

local function stepWorn(model, rig, dt, t, camPos)
	local char = model.Parent
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local far = not root or (root.Position - camPos).Magnitude > RANGE
	local lev = char and levitating(char)
	stepLook(rig, dt, t, root and (root.Position - camPos).Magnitude < FX_RANGE, lev)
	if far then
		return
	end
	if not rig.trail and not rig.noTrail then
		trailFor(rig, root)
		rig.noTrail = rig.trail == nil
	end
	local frame = rig.mesh.CFrame
	local v = root.AssemblyLinearVelocity
	local here = frame:VectorToObjectSpace(v) -- in the cape's space: -Z is the wearer's forward
	local forward, sideways = -here.Z, here.X
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	if rig.trail then
		stepTrail(rig, lev or ((rig.id == "Void" or rig.id == "Chrono") and speed > 12), t)
	end
	local target = 0.04 + 0.62 * clamp(forward / 16, -0.06, 1.4) + 0.5 * clamp(-v.Y / 45, 0, 1)
		- 0.15 * clamp(v.Y / 40, 0, 1) + (lev and 0.3 or 0)
	target = clamp(target, -0.02, 1.35) -- never forward into the legs
	rig.swing, rig.swingV = spring(rig.swing, rig.swingV, target, dt, 55, 8)
	rig.side, rig.sideV = spring(rig.side, rig.sideV, clamp(-sideways / 16, -1, 1) * 0.3, dt, 40, 7)
	local pace = clamp(speed / 16, 0, 1.5)
	local flutter = 0.035 + 0.07 * pace + (lev and 0.09 or 0)
	rig.phase += dt * (3.2 + 3 * pace + (lev and 2.5 or 0))
	pose(rig, math.max(rig.swing, -0.02), rig.side, flutter)
	if rig.look and not rig.pulse then -- the runes brighten while it levitates (a pulsing cape's own beat does it: stepLook)
		local want = rig.glow * (lev and 1.9 or 1)
		rig.lit = (rig.lit or rig.glow) + (want - (rig.lit or rig.glow)) * math.min(1, dt * 4)
		if math.abs(rig.lit - rig.look.EmissiveStrength) > 0.01 then
			pcall(function()
				rig.look.EmissiveStrength = rig.lit
			end)
		end
	end
end

---------------------------------------------------------------- the podium

local function comma(n)
	local text, count = tostring(n), 0
	repeat
		text, count = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return text
end

local function stateOf()
	return ctx and ctx.state and ctx.state() or {}
end

local function owns(id)
	local st = stateOf()
	return table.find(st.capes or {}, id) ~= nil
end


-- The label over a cape on show (since 2026-12-14, one over every stand): its tier and name in its rarity's colour, and
-- its price, what it needs, or whether the player has it or wears it.
local function card(rig, stand)
	local cape = rig.cape
	local T = UI.Theme
	local gui = Instance.new("BillboardGui")
	gui.Name = "CapeLabel"
	gui.Size = UDim2.fromOffset(230, 56)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 9.6, 0) -- over the cape, clear of the halos of the Chrono, Eclipse and Archmage
	gui.MaxDistance = LABEL_RANGE
	gui.LightInfluence = 0
	gui.Adornee = stand
	local rarity = Config.Rarities[cape.rarity] or T.Gold
	local frame = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(26, 16, 46), BackgroundTransparency = 0.22 }, gui)
	UI.new("UICorner", { CornerRadius = UDim.new(0, 10) }, frame)
	UI.new("UIStroke", { Color = rarity, Thickness = 1.6, Transparency = 0.15 }, frame)
	UI.label({ Name = "Title", Size = UDim2.new(1, -10, 0, 24), Position = UDim2.fromOffset(5, 3), FontFace = T.Title, TextSize = 17,
		TextColor3 = rarity, Text = string.format("%s  ·  %s", cape.tier, cape.name), TextTruncate = Enum.TextTruncate.AtEnd }, frame)
	local status = UI.label({ Name = "Status", Size = UDim2.new(1, -10, 0, 22), Position = UDim2.fromOffset(5, 29), FontFace = T.Heavy,
		TextSize = 15, TextColor3 = Color3.new(1, 1, 1) }, frame)
	gui.Parent = stand
	rig.card, rig.status = gui, status
end

local function refreshCard(rig)
	if not rig.status then
		return
	end
	local cape, st = rig.cape, stateOf()
	if player:GetAttribute("Cape") == cape.id then
		rig.status.Text, rig.status.TextColor3 = "WEARING", UI.Theme.Gold
	elseif owns(cape.id) then
		rig.status.Text, rig.status.TextColor3 = "OWNED  ·  E to view", Color3.fromRGB(150, 235, 150)
	elseif (st.rebirths or 0) < (cape.rebirths or 0) then
		rig.status.Text, rig.status.TextColor3 = string.format("Rebirth %d  ·  Lv %d  ·  %s", cape.rebirths, cape.level, comma(cape.price)), Color3.fromRGB(255, 140, 170)
	elseif (st.level or 1) < cape.level then
		rig.status.Text, rig.status.TextColor3 = string.format("Level %d  ·  %s coins", cape.level, comma(cape.price)), Color3.fromRGB(255, 140, 140)
	elseif cape.price == 0 then
		rig.status.Text, rig.status.TextColor3 = "FREE  ·  E to view", Color3.fromRGB(150, 235, 150)
	else
		local afford = (st.coins or 0) >= cape.price
		rig.status.Text = string.format("%s coins", comma(cape.price))
		rig.status.TextColor3 = if afford then Color3.new(1, 1, 1) else Color3.fromRGB(255, 170, 120)
	end
end

-- The hall's capes: the server anchored each at its Home (an attribute); this client bobs it and sways it a touch (it
-- does not turn), and lays a magic circle on the stand under it.
local function setUpDisplay(model)
	local rig = rigOf(model)
	if not rig or not rig.cape then
		return
	end
	local cape = rig.cape
	rig.home = model:GetAttribute("Home") or model:GetPivot()
	rig.offset = math.random() * 6
	local circle = MagicCircles.new(cape.circle)
	circle:paint(cape.color, cape.accent, 0.12)
	circle:place(rig.home.Position - Vector3.new(0, 4.4 - 0.1, 0), 1.7)
	circle:show(model)
	rig.circle = circle
	local stand = model.Parent and model.Parent:FindFirstChild("Stand_" .. cape.id, true)
	if stand then
		card(rig, stand)
		refreshCard(rig)
	end
	shown[model] = rig
end

local function stepDisplay(model, rig, dt, now, camPos)
	local d = (rig.home.Position - camPos).Magnitude
	stepLook(rig, dt, now + rig.offset, d < FX_RANGE, false)
	if d > RANGE then
		return
	end
	local t = now + rig.offset
	local bob = 0.22 * math.sin(t * 1.3)
	-- levitating over its stand, its outside to the aisle: it bobs and sways a touch, it does not turn (the owner)
	model:PivotTo(rig.home * CFrame.new(0, bob, 0) * CFrame.Angles(0, 0.06 * math.sin(t * 0.5), 0))
	rig.phase += dt * 2.6
	pose(rig, 0.22 + 0.08 * math.sin(t * 0.9), 0.07 * math.sin(t * 0.7), 0.06)
	rig.circle:step(dt)
end

-- The cape floating where the player clicked or tapped (screen position, as UserInputService gives the mouse), or nil:
-- the ray from the camera against each cape's box in the hall (no physics: the capes do not catch rays).
function Capes.pick(screen)
	local camera = workspace.CurrentCamera
	local ray = camera:ViewportPointToRay(screen.X, screen.Y)
	local best, bestT = nil, math.huge
	for model, rig in shown do
		if model.Parent then
			local cf, size = model:GetBoundingBox()
			local o = cf:PointToObjectSpace(ray.Origin)
			local dir = cf:VectorToObjectSpace(ray.Direction)
			local half = size / 2 + Vector3.new(0.3, 0.3, 0.6)
			local t0, t1 = 0, 200
			local hit = true
			for _, axis in { "X", "Y", "Z" } do
				local oo, dd, h = o[axis], dir[axis], half[axis]
				if math.abs(dd) < 1e-6 then
					if math.abs(oo) > h then
						hit = false
					end
				else
					local a, b = (-h - oo) / dd, (h - oo) / dd
					if a > b then
						a, b = b, a
					end
					t0, t1 = math.max(t0, a), math.min(t1, b)
				end
			end
			if hit and t0 <= t1 and t0 < bestT then
				best, bestT = rig.cape.id, t0
			end
		end
	end
	return best
end

-- Called when the server's state or the cape worn changes: the prompts' words and the cards' lines.
function Capes.refresh()
	for _, rig in shown do
		refreshCard(rig)
	end
end

function Capes.start(context)
	ctx = context
	holder = plain(Instance.new("Part"))
	holder.Name = "CapeTendrils"
	holder.Transparency = 1
	holder.Size = Vector3.one * 0.1
	holder.CFrame = CFrame.new()
	holder.Parent = fxFolder()
	-- A cape whose mesh or bones have not all arrived yet waits in `pending` and is tried again every half second.
	local pending = {} -- [model] = "worn" | "display"
	local function addWorn(model)
		if model:IsA("Model") and not worn[model] then
			local rig = rigOf(model)
			if rig then
				worn[model] = rig
				pending[model] = nil
			else
				pending[model] = "worn"
			end
		end
	end
	CollectionService:GetInstanceAddedSignal(CAPE_TAG):Connect(addWorn)
	CollectionService:GetInstanceRemovedSignal(CAPE_TAG):Connect(function(model)
		local rig = worn[model]
		if rig then
			undecorate(rig)
		end
		worn[model] = nil
	end)
	for _, model in CollectionService:GetTagged(CAPE_TAG) do
		addWorn(model)
	end
	local function addDisplay(model)
		if model:IsA("Model") and not shown[model] then
			setUpDisplay(model)
			pending[model] = if shown[model] then nil else "display"
		end
	end
	CollectionService:GetInstanceAddedSignal(DISPLAY_TAG):Connect(addDisplay)
	CollectionService:GetInstanceRemovedSignal(DISPLAY_TAG):Connect(function(model)
		local rig = shown[model]
		if rig then
			undecorate(rig)
		end
		shown[model] = nil
	end)
	for _, model in CollectionService:GetTagged(DISPLAY_TAG) do
		addDisplay(model)
	end
	-- E at a stand opens the cape viewer (CapeViewer.luau) on this screen
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt)
		local id = CollectionService:HasTag(prompt, "SpellsmithCapePrompt") and prompt:GetAttribute("Cape")
		if id and ctx.view then
			ctx.view(id)
		end
	end)
	player:GetAttributeChangedSignal("Cape"):Connect(Capes.refresh)
	Capes.refresh()

	local retryAt = 0
	RunService.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 0.05)
		local camPos = workspace.CurrentCamera.CFrame.Position
		local now = os.clock()
		if now >= retryAt and next(pending) then
			retryAt = now + 0.5
			for model, kind in pending do
				if not model:IsDescendantOf(game) then
					pending[model] = nil
				elseif kind == "worn" and CollectionService:HasTag(model, CAPE_TAG) then
					addWorn(model)
				elseif kind == "display" then
					addDisplay(model)
				end
			end
		end
		for model, rig in worn do
			if model.Parent and rig.mesh.Parent then
				stepWorn(model, rig, dt, now, camPos)
			else
				undecorate(rig)
				worn[model] = nil
			end
		end
		-- the labels of the stands near the player only: farther ones would pile up in perspective down the rows
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		for model, rig in shown do
			if model.Parent then
				stepDisplay(model, rig, dt, now, camPos)
				if rig.card then
					rig.card.Enabled = root ~= nil and (rig.card.Adornee.Position - root.Position).Magnitude < LABEL_NEAR
				end
			end
		end
	end)
end

-- A copy of the cape on show at the podium, for the item reveal's view, or nil when it has not streamed in.
function Capes.displayModel(id)
	for model in shown do
		if model:GetAttribute("Cape") == id and model.Parent then
			local copy = model:Clone()
			for _, d in copy:GetDescendants() do
				if d:IsA("Bone") then
					d.Transform = CFrame.identity
				end
			end
			return copy
		end
	end
	return nil
end

-- The server's "cape" event, after E at a stand: { id, on, first }. When a cape has just been bought (or taken, for
-- the free one), the item reveal shows it with how to levitate; otherwise a toast says what changed.
function Capes.onFx(data, ui)
	local cape = Config.cape(data.id)
	if not cape then
		return
	end
	if data.on and data.first then
		ui.reveal({
			heading = "CAPE ACQUIRED",
			name = cape.name,
			detail = string.format("Double-tap Jump to levitate  ·  %gs afloat", cape.float),
			model = Capes.displayModel(cape.id),
		})
	elseif data.on then
		ui.toast(cape.name .. " on  ·  double-tap Jump to levitate", cape.accent)
		ui.sound("equip")
	else
		ui.toast(cape.name .. " taken off", Color3.fromRGB(200, 196, 214))
		ui.sound("swap")
	end
end

return Capes
