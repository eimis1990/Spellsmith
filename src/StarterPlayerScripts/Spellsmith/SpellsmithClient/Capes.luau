-- The wizard capes on this client (wiki/entities/wizard-capes.md). Each cape is one skinned mesh with three chains of
-- four bones hanging down the back (assets/models/capes); every client bends the bones of every cape near its camera,
-- since a bone's Transform does not replicate:
--   * a worn cape swings back as its wearer runs and lifts as they fall, lags to the side as they strafe, settles on a
--     spring, and ripples in a wave that runs down it (faster with speed). While its wearer levitates it billows, its
--     runes glow brighter, its particles thicken and it leaves its trail.
--   * a cape on the podium floats over its stand, turning and bobbing, billowing in a breeze, over a small magic circle
--     in its colours, under a card with its tier, price and powers (only the nearest stand's card shows).
-- Every cape gets its particles (ReplicatedStorage.SpellsmithCapeFX, studio/build_cape_fx.luau) and, from tier V, its
-- moving parts (CapeLooks.luau): stars, orbs and shards circling it, gears and clock hands turning on it, lightning
-- forking over it, tendrils of shadow hanging from it. All of it is this client's own and changes no game state.
-- It also keeps the podium's prompts saying Buy, Wear or Take off, and greets a cape put on (Capes.onFx).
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
local CARD_REACH = 12 -- studs from the player to a stand: the card of the nearest one within it shows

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
local function makeProp(o, folder)
	local fx = ReplicatedStorage:FindFirstChild("SpellsmithCapeFX")
	local s = o.scale or o.size or 1
	local prop = { parts = {} }
	if o.prop == "Orb" then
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
		part.Color = o.color or Color3.new(1, 1, 1)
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
			local prop = makeProp(o, folder)
			if prop then
				table.insert(rig.orbits, { o = o, i = i, prop = prop })
			end
		end
	end
	rig.surface = {}
	local k = rig.k
	for _, o in look.surface or {} do
		local bone = rig.bones[o.bone]
		local prop = bone and makeProp(o, folder)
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
	if rig.trail then
		rig.trail:Destroy()
		rig.ta0:Destroy()
		rig.ta1:Destroy()
	end
	if rig.circle then
		rig.circle:destroy()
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

-- The trail a worn cape leaves while its wearer levitates (and the two highest capes also when running): two points
-- low on the back, as far apart as the trail is strong.
local function trailFor(rig, root)
	local cape = rig.cape
	if not cape or (cape.trail or 0) <= 0 then
		return
	end
	local s = cape.trail
	local half = (0.3 + 0.6 * s) * rig.k.X
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Name, a1.Name = "CapeTrail0", "CapeTrail1"
	a0.Position, a1.Position = Vector3.new(-half, -1.4, 0.7), Vector3.new(half, -1.4, 0.7)
	a0.Parent, a1.Parent = root, root
	local trail = Instance.new("Trail")
	trail.Name = "CapeTrail"
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.25 + 0.75 * s
	trail.Color = ColorSequence.new(cape.color, cape.accent)
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75 - 0.45 * s), NumberSequenceKeypoint.new(1, 1) })
	trail.LightEmission = 0.7
	trail.LightInfluence = 0.2
	trail.FaceCamera = true
	trail.WidthScale = NumberSequence.new(1, 0.1)
	local fx = ReplicatedStorage:FindFirstChild("SpellsmithCapeFX")
	if rig.id == "Void" and fx and fx:FindFirstChild("Void") and fx.Void:FindFirstChild("Wisp") then
		trail.Texture = fx.Void.Wisp.Texture
		trail.Color = ColorSequence.new(Color3.fromRGB(160, 80, 255), Color3.fromRGB(20, 0, 40))
	end
	trail.Enabled = false
	trail.Parent = root
	rig.trail, rig.ta0, rig.ta1 = trail, a0, a1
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
		rig.trail.Enabled = lev or ((rig.id == "Void" or rig.id == "Chrono") and speed > 12)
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
	if rig.look then -- the runes brighten while it levitates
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

-- What a cape gives, in two short lines.
local function powers(cape)
	local float = string.format("Float %gs  ·  speed ×%.2f  ·  every %gs", cape.float, cape.speed, cape.cooldown)
	local parts = {}
	local named = {}
	for element, pct in cape.resist do
		table.insert(named, { element, pct })
	end
	table.sort(named, function(a, b)
		return a[2] > b[2]
	end)
	for _, e in named do
		table.insert(parts, string.format("%s %d%%", e[1], e[2]))
	end
	if cape.resistAll then
		table.insert(parts, string.format(#named > 0 and "all others %d%%" or "all magic %d%%", cape.resistAll))
	end
	local resist = #parts > 0 and ("Resists " .. table.concat(parts, "  ·  ")) or "No resistances"
	return float, resist
end

-- The card over a cape on show: its tier and name, its price or whether the player has it, and what it gives.
local function card(rig, stand)
	local cape = rig.cape
	local T = UI.Theme
	local gui = Instance.new("BillboardGui")
	gui.Name = "CapeCard"
	gui.Size = UDim2.fromOffset(250, 84)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 6.6, 0)
	gui.MaxDistance = 40
	gui.LightInfluence = 0
	gui.Enabled = false -- only the nearest stand's (the render loop)
	gui.Adornee = stand
	local frame = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(28, 18, 48), BackgroundTransparency = 0.18 }, gui)
	UI.new("UICorner", { CornerRadius = UDim.new(0, 10) }, frame)
	UI.new("UIStroke", { Color = T.Gold, Thickness = 1.5, Transparency = 0.2 }, frame)
	UI.label({ Name = "Title", Size = UDim2.new(1, -12, 0, 22), Position = UDim2.fromOffset(6, 3), FontFace = T.Title, TextSize = 17,
		TextColor3 = T.Gold, Text = string.format("%s  ·  %s", cape.tier, cape.name) }, frame)
	local status = UI.label({ Name = "Status", Size = UDim2.new(1, -12, 0, 18), Position = UDim2.fromOffset(6, 25), FontFace = T.Heavy,
		TextSize = 15, TextColor3 = Color3.new(1, 1, 1) }, frame)
	local float, resist = powers(cape)
	UI.label({ Name = "Float", Size = UDim2.new(1, -12, 0, 16), Position = UDim2.fromOffset(6, 44), FontFace = T.Regular, TextSize = 13,
		TextColor3 = Color3.fromRGB(214, 206, 236), Text = float }, frame)
	UI.label({ Name = "Resist", Size = UDim2.new(1, -12, 0, 16), Position = UDim2.fromOffset(6, 62), FontFace = T.Bold, TextSize = 13,
		TextColor3 = cape.accent, Text = resist, TextScaled = false }, frame)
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
		rig.status.Text, rig.status.TextColor3 = "OWNED  ·  E to wear", Color3.fromRGB(150, 235, 150)
	elseif (st.level or 1) < cape.level then
		rig.status.Text, rig.status.TextColor3 = string.format("Level %d  ·  %s coins", cape.level, comma(cape.price)), Color3.fromRGB(255, 140, 140)
	elseif cape.price == 0 then
		rig.status.Text, rig.status.TextColor3 = "FREE  ·  E to take", Color3.fromRGB(150, 235, 150)
	else
		local afford = (st.coins or 0) >= cape.price
		rig.status.Text = string.format("%s coins", comma(cape.price))
		rig.status.TextColor3 = if afford then Color3.new(1, 1, 1) else Color3.fromRGB(255, 170, 120)
	end
end

-- The podium's capes: the server anchored each at its Home (an attribute); this client turns and bobs it about the
-- middle of the cloth, and lays a magic circle on the stand under it.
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
	-- turn about the cloth's middle, a little behind the collar's line
	model:PivotTo(rig.home * CFrame.new(0, bob, 0.18) * CFrame.Angles(0, now * 0.55 + rig.offset, 0) * CFrame.new(0, 0, -0.18))
	rig.phase += dt * 2.6
	pose(rig, 0.22 + 0.08 * math.sin(t * 0.9), 0.07 * math.sin(t * 0.7), 0.06)
	rig.circle:step(dt)
end

-- Buy, Wear or Take off on each stand's prompt, for this player only (a prompt's text set here is not replicated).
local function label(prompt)
	local id = prompt:GetAttribute("Cape")
	local cape = id and Config.cape(id)
	if not cape then
		return
	end
	local st = stateOf()
	if player:GetAttribute("Cape") == id then
		prompt.ActionText = "Take off"
	elseif owns(id) then
		prompt.ActionText = "Wear"
	elseif (st.level or 1) < cape.level then
		prompt.ActionText = "Level " .. cape.level
	elseif cape.price == 0 then
		prompt.ActionText = "Take (free)"
	else
		prompt.ActionText = "Buy · " .. comma(cape.price)
	end
	prompt.ObjectText = string.format("%s  ·  %s", cape.tier, cape.name)
end

-- Called when the server's state or the cape worn changes: the prompts' words and the cards' lines.
function Capes.refresh()
	for _, prompt in CollectionService:GetTagged("SpellsmithCapePrompt") do
		label(prompt)
	end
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
	CollectionService:GetInstanceAddedSignal("SpellsmithCapePrompt"):Connect(label)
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
		-- the card of the stand nearest the player, if they are at the podium
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local nearest, best = nil, CARD_REACH
		for model, rig in shown do
			if model.Parent then
				stepDisplay(model, rig, dt, now, camPos)
				local d = root and rig.card and (rig.card.Adornee.Position - root.Position).Magnitude
				if d and d < best then
					nearest, best = rig, d
				end
			end
		end
		for _, rig in shown do
			if rig.card then
				rig.card.Enabled = rig == nearest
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
