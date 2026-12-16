-- The enchant aura (wiki/concepts/gear-and-enchanting.md, since 2026-12-16, at the owner's word: "each staff and wand
-- would get upgraded level aura ... smooth and clean ... premium and polished ... stretch nicely to fit the staff").
-- Every client draws it, for every player it sees, on the wand or staff in hand and on the worn cape whose EnchantLevel
-- is set (EnchantGlow on the server sets it, with AuraColor and AuraColor2). One design for every item, in each item's
-- own two colours (Config.Enchant.colors; a cape's color and accent), fitted to the item: measured along its length
-- from its parts, so the light hugs a thin shaft and swells round a big crown, and on a cape covers the cloth. Every
-- level adds to it, and every fifth brings a new layer:
--   +1  a sheath of soft light along the whole item, and slow motes rising off it; both grow to +20
--   +3  a light
--   +5  (Glowing) light ribbons spiralling round it, slowly turning, glows travelling up them: 1, 2 from +7, 3 from +12
--   +10 (Radiant) calm flame tongues licking up its length
--   +15 (Blazing) a slowly turning four-pointed flare and a halo at its crown (on a cape, stars twinkling on the cloth)
--   +20 (Ascended) a column of light rising off it, and white-gold stars
-- Nothing moves fast: lifetimes of one to three seconds, drifts under a stud a second. The ribbons are curved Beams
-- between points on the item (a Trail would leave its path behind a running wizard); particles that leave the item
-- inherit its velocity, so a running wizard does not trail them. An aura farther than CULL from the camera stops
-- drawing. Aura.build also makes the particles alone, still, on a copy of an item for the Wizard Gear window's forge,
-- where PreviewParticles draws them over the 3D view.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Spellsmith")
local Config = require(Shared:WaitForChild("Config"))
local Assets = require(script.Parent.EnchantAssets)
local Mythic = require(script.Parent.MythicAssets)

local Aura = {}

local MAX = Config.Enchant.max
local CULL = 150 -- studs from the camera past which an aura stops drawing
local SLICES = 20 -- heights an item's silhouette is measured at
local SEG = 6 -- curved beams per ribbon, a quarter turn each
local TURNS = 1.5 -- a weapon's ribbon goes round it this often from root to crown
local SPIN = 0.45 -- radians a second the spirals turn
local PULSE = 0.35 -- glows a second travelling up a ribbon
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local TAU = 2 * math.pi
local SIGNS = {}
for _, x in { -1, 1 } do
	for _, y in { -1, 1 } do
		for _, z in { -1, 1 } do
			table.insert(SIGNS, Vector3.new(x, y, z))
		end
	end
end

local function seq(points)
	local keys = {}
	for _, p in points do
		table.insert(keys, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(keys)
end

local function colors(points)
	local keys = {}
	for _, p in points do
		table.insert(keys, ColorSequenceKeypoint.new(p[1], p[2]))
	end
	return ColorSequence.new(keys)
end

local function smoothstep(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- What the aura has at a level: each layer's strength from 0 to 1 within its levels, or nil before it starts.
function Aura.look(level)
	local L = math.clamp(math.floor(level), 1, MAX)
	local t = (L - 1) / (MAX - 1)
	return {
		level = L,
		t = t,
		ribbons = if L >= 12 then 3 elseif L >= 7 then 2 elseif L >= 5 then 1 else 0,
		ribbon = if L >= 5 then (L - 5) / (MAX - 5) else nil,
		flames = if L >= 10 then (L - 10) / (MAX - 10) else nil,
		crown = if L >= 15 then (L - 15) / (MAX - 15) else nil,
		ascended = L >= MAX,
		light = if L >= 3 then t else nil,
	}
end

---------------------------------------------------------------- the item's shape

-- How a wand or staff lies along its length, in its handle's frame (+Y from the grip to the crown): from y0 to y1, how
-- far it reaches from that line at each of SLICES heights, its shaft's thickness and its crown's box. A part as long as
-- half the item (a staff's one-piece body, whose box is as wide as its crook) counts below the crown only as thick as
-- its narrowest side.
local function measureWeapon(model, handle, y0, y1)
	local length = math.max(y1 - y0, 0.3)
	local headFrom = y0 + 0.62 * length
	local r = table.create(SLICES, 0)
	local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	local inv = handle.CFrame:Inverse()
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p ~= handle and p.Transparency < 0.95 and p.Name ~= "Tip" and not p:FindFirstAncestor("EnchantAura") then
			local cf = inv * p.CFrame
			local half = p.Size / 2
			local pLo, pHi, rad = math.huge, -math.huge, 0
			local corners = {}
			for _, s in SIGNS do
				local c = cf:PointToWorldSpace(half * s)
				table.insert(corners, c)
				pLo, pHi = math.min(pLo, c.Y), math.max(pHi, c.Y)
				rad = math.max(rad, math.sqrt(c.X * c.X + c.Z * c.Z))
			end
			local long = pHi - pLo > 0.5 * length
			local narrow = math.min(p.Size.X, p.Size.Y, p.Size.Z) / 2 + 0.02
			for i = 1, SLICES do
				local ya, yb = y0 + (i - 1) / SLICES * length, y0 + i / SLICES * length
				if pHi >= ya and pLo <= yb then
					r[i] = math.max(r[i], if long and yb <= headFrom then math.min(rad, narrow) else rad)
				end
			end
			if pHi >= headFrom then
				for _, c in corners do
					if c.Y >= headFrom - 0.05 and c.Y <= y1 + 0.3 then
						lo, hi = lo:Min(c), hi:Max(c)
					end
				end
			end
		end
	end
	-- the shaft: the thinnest steady thickness below the crown; gaps take it, and the profile is smoothed
	local below = {}
	for i = 1, math.floor(SLICES * 0.6) do
		if r[i] > 0 then
			table.insert(below, r[i])
		end
	end
	table.sort(below)
	local shaft = math.clamp(below[math.max(1, math.floor(#below * 0.4))] or 0.12, 0.06, 0.3)
	for i = 1, SLICES do
		if r[i] <= 0 then
			r[i] = shaft
		end
	end
	local smooth = table.create(SLICES, 0)
	for i = 1, SLICES do
		local a, b = r[math.max(1, i - 1)], r[math.min(SLICES, i + 1)]
		smooth[i] = math.max(shaft, 0.25 * a + 0.5 * r[i] + 0.25 * b)
	end
	local head = nil
	if hi.X > lo.X then
		local size = hi - lo
		if math.max(size.X, size.Z) > shaft * 2.6 then -- a crown wider than the shaft
			head = { centre = Vector3.new((lo.X + hi.X) / 2, (math.max(lo.Y, headFrom) + y1) / 2, (lo.Z + hi.Z) / 2),
				size = Vector3.new(size.X, y1 - math.max(lo.Y, headFrom), size.Z) }
		end
	end
	return { y0 = y0, y1 = y1, length = length, r = smooth, shaft = shaft, head = head }
end

local function radiusAt(shape, y)
	local f = (y - shape.y0) / shape.length * SLICES + 0.5
	local i = math.clamp(math.floor(f), 1, SLICES)
	local j = math.clamp(i + 1, 1, SLICES)
	local a = math.clamp(f - math.floor(f), 0, 1)
	return shape.r[i] + (shape.r[j] - shape.r[i]) * a
end

---------------------------------------------------------------- building

local function emitter(parent, name, props)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Rotation = NumberRange.new(0, 360)
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
	return e
end

-- An invisible box the emitters fill, held on the item (welded) or placed once on a still copy (preview).
local function body(rig, name, cframe, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(math.max(size.X, 0.05), math.max(size.Y, 0.05), math.max(size.Z, 0.05))
	p.Transparency = 1
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Massless = true
	p.CFrame = rig.handle.CFrame * cframe
	if rig.preview then
		p.Anchored = true
	else
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = rig.handle, p
		weld.Parent = p
	end
	p.Parent = rig.folder
	return p
end

-- The particle layers on one box: `extent` is the box's length for rates (studs), `thick` the item's thickness there.
local function layers(rig, box, extent, thick, look, c1, c2, opts)
	local t = look.t
	local core1 = c1:Lerp(WHITE, 0.3)
	local list = rig.emitters
	-- the sheath: soft light held on the item, many overlapping
	local s = (thick * 1.6 + 0.16) * (0.9 + 0.5 * t) * (opts.sheathScale or 1)
	local a = (0.32 + 0.38 * t) * (opts.alphaScale or 1)
	table.insert(list, emitter(box, "Sheath", {
		Texture = Assets.soft, Color = colors({ { 0, core1 }, { 1, c1 } }), LockedToPart = true, Speed = NumberRange.new(0),
		LightEmission = 0.4, Brightness = 1.6 - 0.5 * t, -- denser with the level, so each one dimmer: colour, never white
		Rate = extent * (2.2 + 3.6 * t), Lifetime = NumberRange.new(1.1, 1.7), RotSpeed = NumberRange.new(-10, 10),
		Size = seq({ { 0, s * 0.5 }, { 0.4, s }, { 1, s * 0.8 } }), Transparency = seq({ { 0, 1 }, { 0.35, 1 - a }, { 1, 1 } }),
		ZOffset = 0.05,
	}))
	-- motes: small lights drifting slowly up and away
	local m = 0.07 + 0.08 * t
	table.insert(list, emitter(box, "Motes", {
		Texture = Mythic.spark, Color = ColorSequence.new(c2:Lerp(WHITE, 0.25)), VelocityInheritance = 1, Brightness = 1.8,
		Rate = extent * (0.5 + 3 * t), Lifetime = NumberRange.new(1.6, 2.6), Speed = NumberRange.new(0.05, 0.2),
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.4, 0), Drag = 0.5,
		Size = seq({ { 0, 0 }, { 0.15, m }, { 0.6, m * 0.8 }, { 1, 0 } }), Transparency = seq({ { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } }),
	}))
	-- flames: calm tongues licking up, upright whichever way the item points
	if look.flames then
		local v = look.flames
		local f = (thick * 1.5 + 0.2 + 0.22 * v) * (opts.flameScale or 1)
		table.insert(list, emitter(box, "Flames", {
			Texture = Assets.flame, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, VelocityInheritance = 1,
			Color = colors({ { 0, c1:Lerp(WHITE, 0.3) }, { 0.5, c1 }, { 1, c1:Lerp(BLACK, 0.25) } }), LightEmission = 0.5, Brightness = 1.4,
			Rate = extent * (1.4 + 3.3 * v), Lifetime = NumberRange.new(0.8, 1.2), Speed = NumberRange.new(0.1, 0.25),
			SpreadAngle = Vector2.new(25, 25), Acceleration = Vector3.new(0, 1, 0), Drag = 1, Rotation = NumberRange.new(-6, 6),
			Size = seq({ { 0, f * 0.7 }, { 0.5, f }, { 1, f * 0.85 } }), Transparency = seq({ { 0, 0.25 }, { 1, 0.55 } }),
			ZOffset = 0.1,
		}))
	end
	-- +20: a column of light and white-gold stars
	if look.ascended then
		table.insert(list, emitter(box, "Column", {
			Texture = Assets.streak, Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, VelocityInheritance = 1,
			Color = ColorSequence.new(c1:Lerp(c2, 0.5)), LightEmission = 0.8, Brightness = 1.3, Rate = extent * 1.4, Lifetime = NumberRange.new(1.6, 2.2),
			Speed = NumberRange.new(0.35, 0.7), SpreadAngle = Vector2.new(10, 10), Acceleration = Vector3.new(0, 0.8, 0), Drag = 0.6,
			Rotation = NumberRange.new(0), Squash = seq({ { 0, 1 }, { 1, 1.4 } }),
			Size = seq({ { 0, 0.5 }, { 0.5, 0.85 }, { 1, 0.55 } }), Transparency = seq({ { 0, 1 }, { 0.3, 0.65 }, { 1, 1 } }),
		}))
		table.insert(list, emitter(box, "Stars", {
			Texture = Mythic.flare, Color = ColorSequence.new(Color3.fromRGB(255, 240, 205)), VelocityInheritance = 1,
			Rate = extent * 1.6, Lifetime = NumberRange.new(1.2, 1.8), Speed = NumberRange.new(0.05, 0.15),
			SpreadAngle = Vector2.new(180, 180), RotSpeed = NumberRange.new(40, 80),
			Size = seq({ { 0, 0 }, { 0.4, 0.16 }, { 1, 0 } }), Transparency = seq({ { 0, 0 }, { 1, 0.3 } }),
		}))
	end
end

-- The crown's flare and halo (+15), at an attachment: for a crown `span` studs across on an item `length` long (a
-- wand's small star, a staff's big one).
local function crown(rig, at, span, length, look, c1, c2)
	local w = look.crown
	local F = (0.15 + 0.1 * length + 0.3 * span) * (1 + 0.4 * w)
	table.insert(rig.emitters, emitter(at, "Flare", {
		Texture = Mythic.flare, Color = ColorSequence.new(c2:Lerp(c1, 0.35)), LockedToPart = true, Speed = NumberRange.new(0),
		Brightness = 1.6, Rate = 0.8, Lifetime = NumberRange.new(2.4, 3), RotSpeed = NumberRange.new(6, 14),
		Size = seq({ { 0, 0 }, { 0.3, F }, { 0.7, F * 0.92 }, { 1, 0 } }), Transparency = seq({ { 0, 1 }, { 0.3, 0.25 }, { 0.7, 0.3 }, { 1, 1 } }),
		ZOffset = 0.4,
	}))
	table.insert(rig.emitters, emitter(at, "Halo", {
		Texture = Assets.soft, Color = ColorSequence.new(c1), LockedToPart = true, Speed = NumberRange.new(0),
		LightEmission = 0.5, Brightness = 1, Rate = 0.9, Lifetime = NumberRange.new(2.6, 3.2),
		Size = seq({ { 0, 0 }, { 0.4, F * 1.3 }, { 1, F * 1.4 } }), Transparency = seq({ { 0, 1 }, { 0.4, 0.86 }, { 1, 1 } }),
		ZOffset = 0.35,
	}))
end

-- A ribbon: SEG curved beams between SEG + 1 attachments on the item, moved every frame by `path(s, now)` (s from 0 at
-- the root to 1 at the crown; it returns the point and the way forward, in the handle's frame).
local function ribbon(rig, k, n, look, c1, c2, path)
	local u = look.ribbon
	local width = 0.13 + 0.15 * u
	local points, beams = {}, {}
	for i = 0, SEG do
		local a = Instance.new("Attachment")
		a.Name = "Ribbon" .. k .. "_" .. i
		a.Parent = rig.handle
		points[i] = a
	end
	for i = 1, SEG do
		local s0, s1 = (i - 1) / SEG, i / SEG
		local b = Instance.new("Beam")
		b.Name = "Ribbon" .. k
		b.Attachment0, b.Attachment1 = points[i - 1], points[i]
		b.Texture = Assets.ribbon
		b.TextureMode = Enum.TextureMode.Stretch
		b.FaceCamera = true
		b.LightEmission = 0.8
		b.LightInfluence = 0
		b.Brightness = 1.8
		b.Segments = 8
		b.Color = colors({ { 0, c1:Lerp(c2, 0.45 * (1 - s0)) }, { 1, c1:Lerp(c2, 0.45 * (1 - s1)) } }) -- its own colour, paler at the root
		b.Width0 = width * (0.25 + 0.75 * math.sin(math.pi * s0) ^ 0.6)
		b.Width1 = width * (0.25 + 0.75 * math.sin(math.pi * s1) ^ 0.6)
		b.Parent = rig.folder
		beams[i] = b
	end
	table.insert(rig.ribbons, { k = k, n = n, points = points, beams = beams, path = path,
		base = 0.4 + 0.3 * u, glow = 0.5 })
end

local function placeRibbon(rb, now)
	local frames = {}
	for i = 0, SEG do
		local pos, ahead, out = rb.path(i / SEG, now)
		local up = out - ahead * out:Dot(ahead)
		up = if up.Magnitude > 1e-4 then up.Unit else Vector3.yAxis
		rb.points[i].CFrame = CFrame.fromMatrix(pos, ahead, up)
		frames[i] = pos
	end
	-- each beam bends along the path: its control points a third of the way along each end's way forward
	local phase = (now * PULSE + (rb.k - 1) / rb.n) % 1
	local function alpha(s)
		local d = (s - phase + 0.5) % 1 - 0.5 -- how far behind or ahead of the travelling glow
		return math.clamp(rb.base + rb.glow * math.exp(-(d / 0.11) ^ 2), 0, 1) * smoothstep(0, 0.08, s) * (1 - smoothstep(0.92, 1, s))
	end
	for i = 1, SEG do
		local b = rb.beams[i]
		local chord = (frames[i] - frames[i - 1]).Magnitude
		b.CurveSize0 = chord / 3
		b.CurveSize1 = -chord / 3
		local s0, s1 = (i - 1) / SEG, i / SEG
		b.Transparency = NumberSequence.new(1 - alpha(s0), 1 - alpha(s1))
	end
end

-- Builds the aura of enchant `level` on `model` (the held Wand, a Model or a Part, or the WizardCape) in colours c1 and
-- c2. opts.preview: on a still copy, the particles alone (no ribbons, no light, nothing that moves). Returns the rig.
function Aura.build(model, level, c1, c2, opts)
	opts = opts or {}
	local cape = model.Name == "WizardCape" or opts.cape
	local handle = if model:IsA("BasePart") then model else model.PrimaryPart
	if not handle then
		return nil
	end
	local look = Aura.look(level)
	local folder = Instance.new("Folder")
	folder.Name = "EnchantAura"
	folder:SetAttribute("Level", look.level)
	local rig = { model = model, handle = handle, folder = folder, preview = opts.preview, emitters = {}, ribbons = {},
		look = look, on = true }

	if cape then
		-- a cape: its cloth's box (the skinned mesh hangs down its own -Y, its outside +Z, behind the wearer)
		local size = handle.Size
		local h, w = size.Y, size.X
		local face = size.Z / 2
		local box = body(rig, "Body", CFrame.new(0, 0, face * 0.5), Vector3.new(w * 0.92, h * 0.92, math.max(size.Z * 0.5, 0.15)))
		layers(rig, box, h * 0.8 + w * 0.5, 0.18, look, c1, c2, { sheathScale = 1.6, flameScale = 1.25 })
		if look.crown then -- stars twinkling on the cloth
			local w2 = look.crown
			table.insert(rig.emitters, emitter(box, "Embers", {
				Texture = Mythic.flare, Color = ColorSequence.new(c2:Lerp(WHITE, 0.5)), LockedToPart = true,
				Rate = 2 + 4 * w2, Lifetime = NumberRange.new(1.4, 2), Speed = NumberRange.new(0), RotSpeed = NumberRange.new(20, 40),
				Size = seq({ { 0, 0 }, { 0.5, 0.22 + 0.1 * w2 }, { 1, 0 } }), Transparency = seq({ { 0, 0 }, { 1, 0.2 } }), ZOffset = 0.3,
			}))
		end
		if not rig.preview and look.ribbons > 0 then
			local y0, span = -h * 0.42, h * 0.84
			for k = 1, look.ribbons do
				ribbon(rig, k, look.ribbons, look, c1, c2, function(s, now)
					local phase = (k - 1) / look.ribbons * TAU + now * 0.6
					local ang = TAU * 1.0 * s + phase
					local x = w * 0.4 * math.sin(ang)
					local pos = Vector3.new(x, y0 + s * span, face + 0.08)
					local ahead = Vector3.new(w * 0.4 * math.cos(ang) * TAU, span, 0).Unit
					return pos, ahead, Vector3.zAxis
				end)
			end
		end
		rig.anchorAt = Vector3.zero
	else
		-- a wand or staff: from its base to its crown along the handle's +Y
		local tip = model:FindFirstChild("Tip") -- the crown, which Main's hold marks; a copy for a picture has none
		local grip = model:GetAttribute("GripAboveBase") or 0
		local base = -grip
		local top = if tip then handle.CFrame:PointToObjectSpace(tip.Position).Y
			else (if model:IsA("Model") then model:GetExtentsSize().Y else handle.Size.Y) - grip
		local shape = measureWeapon(model, handle, base, top)
		local L = shape.length
		local thick = shape.shaft
		local box = body(rig, "Body", CFrame.new(0, (shape.y0 + shape.y1) / 2, 0), Vector3.new(thick * 2 + 0.06, L * 0.96, thick * 2 + 0.06))
		layers(rig, box, L, thick, look, c1, c2, {})
		local crownAt = Vector3.new(0, shape.y1 - 0.05 * L, 0)
		local span = thick * 2
		if shape.head then
			local hs = shape.head.size
			local headBox = body(rig, "Head", CFrame.new(shape.head.centre), hs + Vector3.new(0.1, 0.1, 0.1))
			-- the crown often glows already (its own effect): its layers are fainter than the shaft's
			layers(rig, headBox, math.clamp((hs.X + hs.Y + hs.Z) / 2, 0.4, 3), math.min(hs.X, hs.Z) * 0.35, look, c1, c2, { sheathScale = 1.1, alphaScale = 0.7 })
			crownAt = shape.head.centre
			span = math.max(hs.X, hs.Y, hs.Z)
		end
		local at = Instance.new("Attachment")
		at.Name = "AuraCrown"
		at.Position = crownAt
		at.Parent = handle
		rig.crownAttachment = at
		if look.crown then
			crown(rig, at, span, L, look, c1, c2)
		end
		if not rig.preview and look.ribbons > 0 then
			local pad = 0.06 + 0.04 * look.ribbon
			local from, run = shape.y0 + 0.03 * L, 0.94 * L
			for k = 1, look.ribbons do
				ribbon(rig, k, look.ribbons, look, c1, c2, function(s, now)
					local y = from + s * run
					local rho = radiusAt(shape, y) + pad
					local theta = (k - 1) / look.ribbons * TAU + s * TURNS * TAU + now * SPIN
					local out = Vector3.new(math.cos(theta), 0, math.sin(theta))
					local pos = Vector3.new(rho * out.X, y, rho * out.Z)
					local ahead = Vector3.new(-rho * out.Z * TURNS * TAU, run, rho * out.X * TURNS * TAU).Unit
					return pos, ahead, out
				end)
			end
		end
		rig.anchorAt = crownAt
	end

	if not rig.preview and look.light then
		local at = rig.crownAttachment
		if not at then
			at = Instance.new("Attachment")
			at.Name = "AuraCrown"
			at.Parent = handle
			rig.crownAttachment = at
		end
		local light = Instance.new("PointLight")
		light.Name = "AuraLight"
		light.Color = c1
		light.Shadows = false
		light.Range = 4 + 6 * look.light
		light.Brightness = 0.3 + 1.1 * look.light
		light.Parent = at
		rig.light = light
		rig.lightBase = light.Brightness
	end
	folder.Parent = model
	if not rig.preview then
		Aura.place(rig, os.clock())
	end
	return rig
end

-- Moves a rig's ribbons and breathes its light.
function Aura.place(rig, now)
	for _, rb in rig.ribbons do
		placeRibbon(rb, now)
	end
	if rig.light then
		rig.light.Brightness = rig.lightBase * (0.88 + 0.12 * math.sin(now * 1.7))
	end
end

local function setOn(rig, on)
	rig.on = on
	for _, e in rig.emitters do
		e.Enabled = on
	end
	for _, rb in rig.ribbons do
		for _, b in rb.beams do
			b.Enabled = on
		end
	end
	if rig.light then
		rig.light.Enabled = on
	end
end

function Aura.destroy(rig)
	if not rig then
		return
	end
	rig.folder:Destroy()
	for _, rb in rig.ribbons do
		for _, a in rb.points do
			a:Destroy()
		end
	end
	if rig.crownAttachment then
		rig.crownAttachment:Destroy()
	end
end

---------------------------------------------------------------- every player's items

local tracked = {} -- [model] = { conns, rig }

local function untrack(model)
	local entry = tracked[model]
	if not entry then
		return
	end
	tracked[model] = nil
	for _, c in entry.conns do
		c:Disconnect()
	end
	Aura.destroy(entry.rig)
end

local function rebuild(model)
	local entry = tracked[model]
	if not entry then
		return
	end
	Aura.destroy(entry.rig)
	entry.rig = nil
	local level = model:GetAttribute("EnchantLevel") or 0
	local c1 = model:GetAttribute("AuraColor")
	if level < 1 or typeof(c1) ~= "Color3" or not model.Parent then
		return -- not enchanted, or its colours have not come yet (they follow the level by a moment)
	end
	local c2 = model:GetAttribute("AuraColor2")
	if typeof(c2) ~= "Color3" then
		c2 = c1:Lerp(WHITE, 0.5)
	end
	local ok, rig = pcall(Aura.build, model, level, c1, c2)
	if ok then
		entry.rig = rig
	else
		warn("[Spellsmith] enchant aura: " .. tostring(rig))
	end
end

local function track(model)
	if tracked[model] or not model.Parent then
		return
	end
	local entry = { conns = {} }
	tracked[model] = entry
	for _, name in { "EnchantLevel", "AuraColor", "AuraColor2" } do
		table.insert(entry.conns, model:GetAttributeChangedSignal(name):Connect(function()
			rebuild(model)
		end))
	end
	table.insert(entry.conns, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			untrack(model)
		end
	end))
	rebuild(model)
end

local function watchCharacter(char)
	local function consider(child)
		if child.Name == "Wand" or child.Name == "WizardCape" then
			task.defer(track, child) -- its attributes and parts come with it
		end
	end
	for _, child in char:GetChildren() do
		consider(child)
	end
	char.ChildAdded:Connect(consider)
	char.ChildRemoved:Connect(function(child)
		if tracked[child] then
			untrack(child)
		end
	end)
end

-- The rigs in use, for the checks (studio/check_casts.luau) and the Wizard Gear window: [model] = rig.
function Aura.rigs()
	local out = {}
	for model, entry in tracked do
		out[model] = entry.rig
	end
	return out
end

function Aura.start()
	local function onPlayer(p)
		if p.Character then
			watchCharacter(p.Character)
		end
		p.CharacterAdded:Connect(watchCharacter)
	end
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerAdded:Connect(onPlayer)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local camera = workspace.CurrentCamera
		local eye = camera and camera.CFrame.Position
		for _, entry in tracked do
			local rig = entry.rig
			if rig and rig.handle.Parent then
				local near = eye ~= nil and (rig.handle.Position - eye).Magnitude < CULL
				if near ~= rig.on then
					setOn(rig, near)
				end
				if near then
					Aura.place(rig, now)
				end
			end
		end
	end)
end

return Aura
