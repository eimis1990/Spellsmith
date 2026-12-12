-- Run in Studio Edit mode. Builds ReplicatedStorage.SpellsmithVFX, the particle effects of the wands and staffs, the
-- spells and the status effects, out of the owner's VFX packs (wiki/entities/vfx-library.md).
--
-- The packs are not in this repo: copies of the chosen pieces live only in the place, in
-- ServerStorage.Spellsmith.VFXSource, each named after the pack place and piece it came from ("V1-37 J - ELECTRIC ORB").
-- This script holds only the choices: which emitters, at what size, colour, rate and count.
--
-- What the library holds, and who uses it:
--   Items.<Wand02..Staff05>  attachments placed on the item's Grip (Main.server.luau, in hand and on the shop's rack)
--   Spells.<element>.<stage> what SpellEffectsController plays: Cast, Bolt, Impact, Burst, Ground, Vortex, Strike,
--                            Beam (Body, Muzzle, Line, End) and Wave
--   Modifiers.<Shards|Gravity|Siphon> what it plays for those modifiers
--   Status.<name>            emitters EnemyService hangs on an enemy under a status (Burn, Chill, Shock, ...), and the
--                            Knock puff and DrainWisp body the client plays at a hit
-- A stage folder holds emitters that use the volume of the part they are put in, attachments that emit from a point,
-- meshes and lights. Its Volume attribute is the size of that part. An emitter with an EmitCount attribute is played
-- once with Emit (after EmitDelay seconds); one without it runs while its part exists. The whole format (Tint, Wall,
-- Floor, a mesh's attributes, a beam's parts) is on wiki/entities/vfx-library.md; studio/check_vfx.luau checks it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local storage = game:GetService("ServerStorage"):WaitForChild("Spellsmith")
local source = assert(storage:FindFirstChild("VFXSource"), "ServerStorage.Spellsmith.VFXSource is missing: the pack copies live only in the place")

---------------------------------------------------------------- picking and tuning

-- The descendants of a source that pass `test`, in its order.
local function piecesOf(id, test)
	for _, model in source:GetChildren() do
		if model:GetAttribute("Source") == id then
			local list = {}
			for _, d in model:GetDescendants() do
				if test(d) then
					table.insert(list, d)
				end
			end
			return list
		end
	end
	error("VFXSource has no " .. id)
end

local function emittersOf(id)
	return piecesOf(id, function(d)
		return d:IsA("ParticleEmitter")
	end)
end

-- One of a list, by its name or by its place in the list.
local function pick(list, which)
	if type(which) == "number" then
		return list[which]
	end
	for _, item in list do
		if item.Name == which then
			return item
		end
	end
	return nil
end

local function scaled(seq, k)
	local points = {}
	for _, p in seq.Keypoints do
		table.insert(points, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
	end
	return NumberSequence.new(points)
end

-- Transparency pushed towards invisible by `amount` (0..1).
local function faded(seq, amount)
	local points = {}
	for _, p in seq.Keypoints do
		table.insert(points, NumberSequenceKeypoint.new(p.Time, p.Value + (1 - p.Value) * amount, p.Envelope))
	end
	return NumberSequence.new(points)
end

local function colors(a, b, c)
	if c then
		return ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.5, b), ColorSequenceKeypoint.new(1, c) })
	end
	return ColorSequence.new(a, b or a)
end

-- A NumberSequence from time, value pairs: seq(0, 1, 0.3, 0.4, 1, 1).
local function seq(...)
	local v, points = { ... }, {}
	for i = 1, #v, 2 do
		table.insert(points, NumberSequenceKeypoint.new(v[i], v[i + 1]))
	end
	return NumberSequence.new(points)
end

-- take's options for a sprite lying flat on the ground: moving up at a crawl, it is drawn perpendicular to its motion.
local function flat(o)
	o.Orientation, o.EmissionDirection = Enum.ParticleOrientation.VelocityPerpendicular, Enum.NormalId.Top
	o.SpreadAngle, o.Speed = Vector2.zero, NumberRange.new(0.01)
	return o
end

-- A copy of one emitter of a source, tuned. `which` is the emitter's name or its place in the source's list.
-- o.scale scales size, speed and acceleration together; o.color replaces the colours; o.fade makes it fainter;
-- o.count makes it a one-shot emitter (EmitCount) and o.delay delays that; any other key sets that property.
local function take(id, which, o)
	o = o or {}
	local e = assert(pick(emittersOf(id), which), id .. " has no emitter " .. tostring(which)):Clone()
	for _, child in e:GetChildren() do
		child:Destroy() -- a few pack emitters hold nested emitters; each is taken on its own
	end
	for key in e:GetAttributes() do
		e:SetAttribute(key, nil)
	end
	if o.scale then
		e.Size = scaled(e.Size, o.scale)
		e.Speed = NumberRange.new(e.Speed.Min * o.scale, e.Speed.Max * o.scale)
		e.Acceleration *= o.scale
	end
	if o.color then
		e.Color = o.color
	end
	for key, value in o do
		if key ~= "scale" and key ~= "color" and key ~= "fade" and key ~= "count" and key ~= "delay" and key ~= "name" then
			e[key] = value
		end
	end
	if o.fade then
		e.Transparency = faded(e.Transparency, o.fade)
	end
	if o.count then
		e:SetAttribute("EmitCount", o.count)
		if o.delay then
			e:SetAttribute("EmitDelay", o.delay)
		end
		e.Enabled = false
	else
		e.Enabled = true
	end
	e.Name = o.name or e.Name
	return e
end

local function point(name, position, list)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = position or Vector3.zero
	for _, e in list do
		e.Parent = a
	end
	return a
end

local function folder(name, parent, volume)
	local f = Instance.new("Folder")
	f.Name = name
	if volume then
		f:SetAttribute("Volume", volume)
	end
	f.Parent = parent
	return f
end

local function put(parent, list)
	for _, item in list do
		item.Parent = parent
	end
end

-- A folder's list, and attributes set on the folder (Tint, Wall).
local function fill(f, list, attrs)
	put(f, list)
	for key, value in attrs or {} do
		f:SetAttribute(key, value)
	end
	return f
end

-- A Vortex child that is also its floor: a Lingering pool draws its element's Vortex floor alone.
local function floored(item)
	item:SetAttribute("Floor", true)
	return item
end

local MESH_ATTRIBUTES = { offset = "Offset", life = "Life", grow = "Grow", spin = "Spin", rise = "Rise", fadeIn = "FadeIn", fadeTo = "FadeTo" }

-- A copy of one mesh of a source, tuned: a MeshPart, or a Part with a SpecialMesh. `which` is its name or its place
-- among the source's meshes. o.scale sizes it, o.color and o.transparency set those; o.offset, life, grow, spin, rise,
-- fadeIn and fadeTo become the attributes the client places and animates it by. It keeps its turn in the pack.
local function mesh(id, which, o)
	o = o or {}
	local found = pick(piecesOf(id, function(d)
		return d:IsA("MeshPart") or (d:IsA("BasePart") and d:FindFirstChildOfClass("SpecialMesh") ~= nil)
	end), which)
	local m = assert(found, id .. " has no mesh " .. tostring(which)):Clone()
	for _, child in m:GetChildren() do
		if not (child:IsA("SpecialMesh") or child:IsA("Decal") or child:IsA("SurfaceAppearance")) then
			child:Destroy() -- its emitters are taken on their own
		end
	end
	for key in m:GetAttributes() do
		m:SetAttribute(key, nil)
	end
	m.Anchored, m.CanCollide, m.CanQuery, m.CanTouch, m.CastShadow = true, false, false, false, false
	m.CFrame = m.CFrame.Rotation
	local special = m:FindFirstChildOfClass("SpecialMesh")
	if o.scale and special and special.MeshType == Enum.MeshType.FileMesh then
		special.Scale *= o.scale -- a file mesh takes its size from Scale, not from the part
	elseif o.scale then
		m.Size *= o.scale
	end
	m.Color = o.color or m.Color
	m.Transparency = o.transparency or m.Transparency
	for key, attribute in MESH_ATTRIBUTES do
		if o[key] ~= nil then
			m:SetAttribute(attribute, o[key])
		end
	end
	m.Name = o.name or m.Name
	return m
end

-- A Roblox Beam for a Beam stage's Body: a copy of the source's beam `which`, or, from a source with none (no pack
-- piece in the place has a beam yet), a new beam drawn with the texture of its emitter `which`. o.texture and o.color
-- set those, o.width both ends (the width it is drawn for), o.speed the TextureSpeed, o.length the TextureLength and
-- o.light the LightEmission; any other key sets that property.
local BEAM_KEYS = { texture = "Texture", color = "Color", speed = "TextureSpeed", length = "TextureLength", light = "LightEmission" }
local function beamBody(id, which, o)
	local b = pick(piecesOf(id, function(d)
		return d:IsA("Beam")
	end), which)
	if b then
		b = b:Clone()
		for key in b:GetAttributes() do
			b:SetAttribute(key, nil)
		end
	else
		local e = assert(pick(emittersOf(id), which), id .. " has no beam or emitter " .. tostring(which))
		b = Instance.new("Beam")
		b.Texture = e.Texture
		b.TextureMode = Enum.TextureMode.Wrap -- a new beam stretches TextureLength copies over its length otherwise
		b.FaceCamera = true
		b.LightInfluence = 0
		b.Transparency = NumberSequence.new(0)
	end
	b.Attachment0, b.Attachment1 = nil, nil
	for key, value in o do
		if key == "width" then
			b.Width0, b.Width1 = value, value
		else
			b[BEAM_KEYS[key] or key] = value
		end
	end
	b.Name = "Body"
	return b
end

local function light(color, range, brightness)
	local l = Instance.new("PointLight")
	l.Name = "Light"
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	return l
end

-- take() with a set's own colours, LightEmission and Brightness (each can still be given; no brightness keeps the
-- pack's), unlit: the sun greys a lit sprite.
local function sprite(id, which, color, emission, brightness)
	return function(o)
		o.color, o.LightEmission, o.LightInfluence = o.color or color, o.LightEmission or emission, o.LightInfluence or 0
		o.Brightness = o.Brightness or brightness
		return take(id, which, o)
	end
end

-- A plain shape the script builds where no pack piece has one: a Part with a SpecialMesh of `kind` (Sphere, Cylinder,
-- Brick, CornerWedge), a mesh in the stage format, whose attributes (Life, Offset, Grow, ...) are `attrs` and whose
-- own turn is `turn` (the client keeps a mesh's turn as it sits in the library).
local function shape(kind, name, size, color, material, transparency, attrs, turn)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material, p.Transparency = name, size, color, material, transparency
	p.CFrame = turn or CFrame.identity
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local m = Instance.new("SpecialMesh")
	m.MeshType = kind
	m.Parent = p
	for key, value in attrs do
		p:SetAttribute(key, value)
	end
	return p
end

local library = Instance.new("Folder")
library.Name = "SpellsmithVFX"
library:SetAttribute("Note", "Built by studio/build_vfx.luau from ServerStorage.Spellsmith.VFXSource; see wiki/entities/vfx-library.md")

---------------------------------------------------------------- wands and staffs

-- Where an item's effects sit, from its Grip: the floating focus (or the set stone of the first two wands), or the
-- hovering star of Crowned Star.
local function anchor(itemId, what)
	local model = storage:FindFirstChild(itemId:find("Staff") and "Staffs" or "Wands")[itemId]
	local grip, rig = model.PrimaryPart, model:FindFirstChild("Rig")
	local part = rig and (if what == "star" then rig:FindFirstChild("Star") else rig:FindFirstChild("Focus") or rig:FindFirstChild("Suspended diamond") or rig:FindFirstChild("Suspended rose diamond"))
	if part then
		return grip.CFrame:PointToObjectSpace(part.Position)
	end
	local gem = model.Pieces:FindFirstChild("Set amethyst") or model.Pieces:FindFirstChild("Set seed diamond")
	return grip.CFrame:PointToObjectSpace((gem:GetBoundingBox()).Position)
end

local LILAC, VIOLET = Color3.fromRGB(231, 198, 255), Color3.fromRGB(170, 110, 255)
local GOLD, AMBER = Color3.fromRGB(255, 226, 150), Color3.fromRGB(255, 181, 71)
local ROSE = Color3.fromRGB(255, 160, 232)
local WHITE = Color3.fromRGB(255, 255, 255)
-- Tier colours (2026-12-12): the effects take their item's crystal colour (wiki/entities/wand-upgrades.md and
-- wizard-staffs.md): II sky blue, III green, IV orange, V white and gold. Wand I has none; Staff I keeps lilac.
local ICE, SKY = Color3.fromRGB(205, 240, 255), Color3.fromRGB(105, 195, 255)
local MINT, EMERALD = Color3.fromRGB(195, 255, 205), Color3.fromRGB(50, 215, 105)
local EMBER, ORANGE = Color3.fromRGB(255, 214, 140), Color3.fromRGB(255, 120, 25)
local PEARL = Color3.fromRGB(226, 236, 255)

-- The pieces the items are made of (each a function, so every use gets its own copies):
local glow = function(k, rate, fade, c1, c2) -- a soft bloom: V2 "Core" shadow sprite
	return take("V2-79", "Shadow", { name = "Glow", scale = k, Rate = rate, color = colors(c1 or LILAC, c2 or VIOLET), fade = fade or 0.35 })
end
local dust = function(k, rate, c1, c2, fall) -- glittering motes drifting off the stone: V2 "Mage Throwing Pink effect"
	local e = take("V2-192", 1, { name = "Dust", scale = k, Rate = rate, color = colors(c1 or LILAC, c2 or VIOLET), LightEmission = 1, Acceleration = Vector3.new(0, fall or 0.6, 0), Lifetime = NumberRange.new(0.8, 1.3) })
	if c1 then
		-- its sprite is pink, which no tint turns blue, green, orange or white: Roblox's white sparkle instead (2026-12-12)
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Size = scaled(e.Size, 0.75)
	end
	return e
end
local glint = function(k, rate, c) -- a turning star glint: V1 "B - TREASURE" rays
	return take("V1-29", "Singular Rays", { name = "Glint", scale = k, Rate = rate, color = colors(c or WHITE) })
end
local rings = function(id, k, rate, c1, c2) -- fast arcs sweeping round the stone: V2 "C - Arcs v2"
	return take(id, "Arcs", { name = "Rings", scale = k, Rate = rate, color = colors(c1, c2), fade = 0.15 })
end
local twinkles = function(k, rate, c) -- slow twinkling stars: V2 "BeautifulSparkles"
	return take("V2-199", 1, { name = "Twinkles", scale = k, Rate = rate, color = colors(c or WHITE), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(1.2, 1.8) })
end
local fire = function(k, rate) -- small orange flames licking upwards: V2 "Fire" (the Fire spell's; orange in its sprite)
	return take("V2-227", 1, { name = "Flame", scale = k, Rate = rate, Lifetime = NumberRange.new(0.35, 0.55), SpreadAngle = Vector2.new(12, 12) })
end
local halo = function(k, rate, c) -- a shining ring opening round the stone: V1 "Shining Circle"
	return take("V1-31", "Shining Circle", { name = "Halo", scale = k, Rate = rate, color = colors(c or GOLD) })
end

local items = folder("Items", library)
local function item(itemId, parts)
	local f = folder(itemId, items)
	for _, part in parts do
		point(part[1], anchor(itemId, part.at) + (part.offset or Vector3.zero), part[2]).Parent = f
	end
end

-- Wand I has none. Each later wand adds a layer; the staffs start small again and end with the most.
item("Wand02", { { "Amethyst", { glow(0.2, 8, nil, ICE, SKY), glint(0.1, 0.8, ICE) } } })
item("Wand03", { { "Focus", { glow(0.26, 12, nil, MINT, EMERALD), dust(0.11, 12, MINT, EMERALD), glint(0.12, 1, MINT) } } })
item("Wand04", { { "Focus", { glow(0.3, 14, nil, EMBER, ORANGE), dust(0.12, 16, EMBER, ORANGE), rings("V2-92", 0.42, 14, EMBER, ORANGE), fire(0.035, 10) } } })
item("Wand05", {
	{ "Focus", { glow(0.33, 16, nil, WHITE, PEARL), dust(0.13, 18, WHITE, GOLD), rings("V2-92", 0.46, 16, GOLD, WHITE), halo(0.3, 4), twinkles(0.14, 5) } },
	{ "Star", { take("V1-31", "Singular Rays", { name = "StarRays", scale = 0.22, color = colors(GOLD) }), twinkles(0.16, 5) }, at = "star" },
})
item("Staff01", { { "Diamond", { dust(0.13, 9), glow(0.26, 7, 0.4) } } })
item("Staff02", { { "Diamond", { glow(0.36, 14, nil, ICE, SKY), dust(0.14, 14, WHITE, ICE), twinkles(0.22, 5, ICE) } } })
item("Staff03", {
	{ "Sun", {
		take("V2-136", 1, { name = "SunRays", scale = 0.42, color = colors(GOLD, AMBER) }),
		take("V2-136", 2, { name = "SunHalo", scale = 0.42, color = colors(GOLD, AMBER) }),
		glint(0.2, 1.4, GOLD),
		dust(0.14, 14, MINT, EMERALD),
	} },
})
item("Staff04", {
	{ "Crescent", {
		take("V2-82", 1, { name = "Glow", scale = 0.3, Rate = 9, color = colors(EMBER, ORANGE), fade = 0.55 }),
		rings("V2-97", 0.2, 45, EMBER, AMBER),
		dust(0.15, 18, EMBER, ORANGE, 0.9), -- embers rising (2026-12-12; rose dust falling before)
		fire(0.06, 16),
	} },
})
item("Staff05", {
	{ "Compass", {
		take("V2-82", 1, { name = "Glow", scale = 0.34, Rate = 10, color = colors(WHITE, PEARL), fade = 0.5 }),
		rings("V2-97", 0.28, 55, GOLD, WHITE),
		take("V1-31", "Shining Circle", { name = "Halo", scale = 0.4, color = colors(GOLD) }),
		twinkles(0.28, 8),
		dust(0.16, 16, WHITE, GOLD),
	} },
})

---------------------------------------------------------------- spells

local spells = folder("Spells", library)
local stage = function(element, name, volume, list, attrs)
	return fill(folder(name, spells:FindFirstChild(element) or folder(element, spells), volume), list, attrs)
end

-- Spells.<element>.Beam: a Body from beamBody, and the lists of its Muzzle (on the charge ball), its Line (filling the
-- visible beam, at rates for a beam `length` long) and its End (at the far end). All are drawn for the body's width.
local function beamStage(element, body, muzzle, line, ending, length)
	local width = body.Width0
	body:SetAttribute("Width", width)
	local f = stage(element, "Beam", nil, { body })
	put(folder("Muzzle", f, Vector3.one * width), muzzle)
	local stretch = folder("Line", f, Vector3.new(width, width, length or 45))
	stretch:SetAttribute("Length", length or 45)
	put(stretch, line)
	put(folder("End", f, Vector3.one * width), ending)
	return f
end

-- Fire: orange flame, a cartoon explosion, a burning floor round a pillar of fire.
local FIRE1, FIRE2 = Color3.fromRGB(255, 196, 90), Color3.fromRGB(255, 80, 20)
stage("Fire", "Cast", nil, { point("Flash", nil, {
	take("V1-64", 1, { scale = 0.3, count = 1 }),
	take("V1-64", 2, { scale = 0.3, count = 1 }),
	take("V1-64", 5, { scale = 0.3, count = 10 }),
}) })
local CORE = Vector3.one -- a Bolt rides the projectile's core, about a stud across
stage("Fire", "Bolt", CORE, {
	take("V2-227", 1, { name = "Flames", scale = 0.75, Rate = 140, Speed = NumberRange.new(1, 3) }),
	take("V1-54", "Sparks", { name = "Embers", scale = 1.4, Rate = 30 }),
})
stage("Fire", "Impact", nil, { point("Blast", nil, {
	take("V1-65", "Sparks (30)", { scale = 0.5, count = 18 }),
	take("V1-65", "BrightWave (5)", { scale = 0.5, count = 3 }),
	take("V1-65", "DarkWave (5)", { scale = 0.5, count = 2 }),
}) })
stage("Fire", "Burst", nil, { point("Explosion", nil, {
	take("V1-62", "EXPLOSION01", { name = "Core", scale = 0.3, count = 2, Brightness = 2 }),
	take("V1-63", "EXPLOSION01", { name = "Fireballs", scale = 0.45, count = 22 }),
	take("V1-63", "EXPLOSION02", { name = "Flash", scale = 0.45, count = 6 }),
	take("V1-63", "EXPLOSION03", { name = "Smoke", scale = 0.4, count = 8, Lifetime = NumberRange.new(0.8, 1.6) }),
	take("V1-63", "EXPLOSION04", { name = "Debris", scale = 0.45, count = 18 }),
	take("V2-94", 1, { name = "Ring", scale = 0.26, count = 1, color = colors(FIRE1, FIRE2), Brightness = 1.5, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.zero }),
}) })
stage("Fire", "Ground", nil, { point("Rune", nil, {
	take("V1-45", "Circle", { scale = 2.2, count = 1, color = colors(FIRE1, FIRE2), Lifetime = NumberRange.new(0.7, 0.7), fade = 0.35 }),
	take("V1-45", "MagicCenter", { scale = 2.2, count = 1, color = colors(FIRE1, FIRE2), fade = 0.35 }),
}) })
stage("Fire", "Vortex", Vector3.new(20, 0.2, 20), {
	floored(take("V1-55", "BURNING FLOOR", { Rate = 45, Shape = Enum.ParticleEmitterShape.Disc, fade = 0.3 })),
	floored(take("V1-55", "FLAMES", { scale = 1.3, Rate = 60, Shape = Enum.ParticleEmitterShape.Disc })),
	floored(take("V1-55", "SPECKS", { Rate = 30, Shape = Enum.ParticleEmitterShape.Disc })),
	point("Pillar", Vector3.new(0, 0.2, 0), {
		take("V1-53", "FLAMEPILLAR", { scale = 0.7, Rate = 80 }),
		take("V1-53", "SPIKES", { scale = 0.6, Rate = 40 }),
		take("V1-53", "GLOW", { scale = 0.8, Rate = 20 }),
	}),
	point("Rune", nil, { take("V1-45", "Circle", { scale = 2.4, Rate = 1.2, Lifetime = NumberRange.new(1.2, 1.2), color = colors(FIRE1, FIRE2) }) }),
})
-- a fireball falls 12 studs onto the point in 0.2 s and bursts into a ring of fire
local DOWN, LAND = Enum.NormalId.Bottom, 0.2
stage("Fire", "Strike", nil, {
	point("Fall", Vector3.new(0, 12, 0), {
		take("V2-210", 1, { name = "Fireball", count = 1, Size = NumberSequence.new(3.4), Speed = NumberRange.new(60), Lifetime = NumberRange.new(LAND), EmissionDirection = DOWN, SpreadAngle = Vector2.zero, Transparency = NumberSequence.new(0), color = colors(FIRE1, FIRE2) }),
		take("V1-36", "middleBeams", { name = "Streak", count = 2, Size = NumberSequence.new(4), Squash = NumberSequence.new(0), Speed = NumberRange.new(60), Lifetime = NumberRange.new(LAND), EmissionDirection = DOWN, Drag = 0, LockedToPart = false, Shape = Enum.ParticleEmitterShape.Box, Transparency = NumberSequence.new(0.3), color = colors(FIRE1, FIRE2) }),
	}),
	point("Landing", nil, {
		take("V1-62", "EXPLOSION01", { name = "Core", scale = 0.13, count = 1, delay = LAND, Brightness = 2.5 }),
		take("V2-94", 1, { name = "Ring", scale = 0.11, count = 1, delay = LAND, color = colors(FIRE1, FIRE2), Brightness = 1.5, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.zero }),
		take("V1-63", "EXPLOSION01", { name = "Fireballs", scale = 0.22, count = 8, delay = LAND, Speed = NumberRange.new(10, 18), Drag = 5, Brightness = 2.5 }),
		take("V1-65", "Sparks (30)", { scale = 0.35, count = 14, delay = LAND, Brightness = 3 }),
	}),
})
-- a stream of rolling fire with embers; the body is drawn with the rolling fire's own texture
beamStage("Fire",
	beamBody("V2-227", 1, { width = 3, speed = 3, length = 9, light = 0.6, color = colors(WHITE, FIRE1) }),
	{
		take("V2-227", 1, { name = "Flames", scale = 0.6, Rate = 70, Speed = NumberRange.new(1, 2) }),
		take("V1-54", "Sparks", { name = "Embers", Rate = 20 }),
	},
	{
		take("V2-227", 1, { name = "Flames", scale = 0.7, Rate = 140, Speed = NumberRange.new(0.5, 2) }),
		take("V1-54", "Sparks", { name = "Embers", scale = 1.2, Rate = 40 }),
	},
	{ point("Splash", nil, {
		take("V1-53", "GLOW", { scale = 0.45, Rate = 14 }),
		take("V2-227", 1, { name = "Flames", scale = 0.9, Rate = 60, Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Back }),
		take("V1-65", "Sparks (30)", { scale = 0.3, Rate = 30, Brightness = 3, EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(70, 70) }),
	}) })
-- a wall of flame: tongues of fire and embers that ride the wall
stage("Fire", "Wave", Vector3.new(12, 4.5, 0.8), {
	take("V1-55", "FLAMES", { scale = 1.1, Rate = 60, LockedToPart = true }),
	take("V1-53", "FLAMEPILLAR", { name = "Tongues", scale = 0.55, Rate = 60, Speed = NumberRange.new(5, 9), LockedToPart = true }),
	take("V2-227", 1, { name = "Flames", scale = 0.9, Rate = 160, Speed = NumberRange.new(1, 3), LockedToPart = true }),
	take("V1-54", "Sparks", { name = "Embers", Rate = 40 }),
}, { Wall = 1 })

-- Frost: an icy wisp with a trail of twinkles, a blue star burst, a cyan spiral in a snowfall.
local ICE1, ICE2 = Color3.fromRGB(220, 246, 255), Color3.fromRGB(90, 190, 255)
stage("Frost", "Cast", nil, { point("Flash", nil, {
	take("V1-75", "Beams", { scale = 0.3, count = 1, Brightness = 4 }),
	take("V1-75", "Circle", { scale = 0.3, count = 1, Brightness = 4 }),
	take("V1-75", "Traces", { scale = 0.3, count = 4 }),
}) })
stage("Frost", "Bolt", CORE, {
	take("V2-208", 1, { name = "Wisp", scale = 0.8, Rate = 120, color = colors(ICE1, ICE2) }),
	take("V2-199", 1, { name = "Twinkles", scale = 0.35, Rate = 26, color = colors(ICE1), Lifetime = NumberRange.new(0.6, 0.9), SpreadAngle = Vector2.new(180, 180) }),
})
stage("Frost", "Impact", nil, { point("Shatter", nil, {
	take("V1-34", "CenterStar (30)", { scale = 0.6, count = 8, color = colors(ICE1, ICE2), Brightness = 2.5 }),
	take("V1-34", "Saprks (30)", { scale = 0.6, count = 16, color = colors(ICE1, ICE2) }),
	take("V1-34", "Radial(1)", { scale = 0.6, count = 1, color = colors(ICE1, ICE2), Brightness = 2 }),
	take("V2-71", 1, { name = "Mist", scale = 0.7, count = 4, Lifetime = NumberRange.new(0.5, 0.8), color = colors(ICE1, ICE2) }),
}) })
stage("Frost", "Burst", nil, { point("Nova", nil, {
	take("V1-34", "CenterStar (30)", { scale = 1.6, count = 14, color = colors(ICE1, ICE2), Brightness = 2 }),
	take("V1-34", "Saprks (30)", { scale = 1.5, count = 30, color = colors(ICE1, ICE2) }),
	take("V1-34", "Radial(1)", { scale = 1.7, count = 1, color = colors(ICE1, ICE2), Brightness = 1.6 }),
	take("V1-34", "CenterWave (10)", { scale = 1.6, count = 6, color = colors(ICE1, ICE2), Brightness = 2.5 }),
	take("V2-170", 1, { name = "Frostbite", scale = 3, count = 6, color = colors(ICE1) }),
	take("V2-71", 1, { name = "Mist", scale = 1.6, count = 10, Lifetime = NumberRange.new(0.8, 1.2), color = colors(ICE1, ICE2) }),
}) })
stage("Frost", "Ground", nil, { point("Rune", nil, {
	take("V1-45", "Circle", { scale = 2.2, count = 1, color = colors(ICE1, ICE2), Lifetime = NumberRange.new(0.7, 0.7), fade = 0.35 }),
	take("V1-45", "MagicCenter", { scale = 2.2, count = 1, color = colors(ICE1, ICE2), fade = 0.35 }),
}) })
do
	local vortex = {}
	for i, e in emittersOf("V2-5") do
		table.insert(vortex, take("V2-5", i, { scale = 1.05, Rate = e.Rate * 0.8 }))
	end
	stage("Frost", "Vortex", Vector3.new(22, 0.2, 22), {
		point("Spiral", Vector3.new(0, 1.2, 0), vortex),
		floored(point("Gusts", Vector3.new(0, 0.6, 0), { take("V1-21", "Swirl", { scale = 1.25, Rate = 4 }) })),
		-- snow thrown up off the ground and falling back
		floored(take("V2-250", 1, { name = "Snow", Rate = 80, Size = NumberSequence.new(0.22), Speed = NumberRange.new(4, 9), Acceleration = Vector3.new(0, -3, 0), Lifetime = NumberRange.new(2.5, 3.5), SpreadAngle = Vector2.new(25, 25), Shape = Enum.ParticleEmitterShape.Disc })),
	})
end
-- an ice shard falls 12 studs onto the point and shatters in cold mist
stage("Frost", "Strike", nil, {
	point("Fall", Vector3.new(0, 12, 0), {
		take("V1-53", "SPIKES", { name = "Shard", count = 1, Size = NumberSequence.new(4.5), Speed = NumberRange.new(60), Lifetime = NumberRange.new(LAND), EmissionDirection = DOWN, SpreadAngle = Vector2.zero, Acceleration = Vector3.zero, Drag = 0, Transparency = NumberSequence.new(0), color = colors(ICE2), Brightness = 1 }),
		take("V2-199", 1, { name = "Glints", scale = 0.4, count = 6, Speed = NumberRange.new(50, 60), Lifetime = NumberRange.new(LAND), EmissionDirection = DOWN, SpreadAngle = Vector2.new(4, 4), color = colors(ICE1) }),
	}),
	point("Shatter", nil, {
		take("V1-34", "CenterStar (30)", { scale = 0.7, count = 3, delay = LAND, color = colors(ICE1, ICE2), Brightness = 2.5 }),
		take("V1-34", "Saprks (30)", { scale = 0.7, count = 18, delay = LAND, color = colors(ICE1, ICE2), Brightness = 3 }),
		take("V1-34", "Radial(1)", { scale = 0.6, count = 1, delay = LAND, color = colors(ICE1, ICE2), Brightness = 2 }),
		take("V2-71", 1, { name = "Mist", scale = 0.7, count = 4, delay = LAND, Lifetime = NumberRange.new(0.5, 0.8), color = colors(ICE1, ICE2) }),
	}),
})
-- an ice ray in frost mist: the icy wisp of Frost's bolt streaming along it (its texture is the body), ice crystals
-- and glints
beamStage("Frost",
	beamBody("V2-208", 1, { width = 3, speed = 2, length = 3, light = 0.7, Brightness = 2, color = colors(ICE1, ICE2) }),
	{
		take("V2-208", 1, { name = "Wisp", scale = 0.6, Rate = 80, color = colors(ICE1, ICE2) }),
		take("V2-199", 1, { name = "Twinkles", scale = 0.3, Rate = 15, color = colors(ICE1), Lifetime = NumberRange.new(0.5, 0.8), SpreadAngle = Vector2.new(180, 180) }),
	},
	{
		take("V2-71", 1, { name = "Mist", scale = 0.6, Rate = 24, Lifetime = NumberRange.new(0.6, 0.9), color = colors(ICE1, ICE2) }),
		take("V2-199", 1, { name = "Glints", scale = 0.35, Rate = 40, color = colors(ICE1), Lifetime = NumberRange.new(0.5, 0.8), SpreadAngle = Vector2.new(180, 180) }),
		take("V1-38", 1, { name = "Crystals", scale = 0.6, Rate = 60, Lifetime = NumberRange.new(0.5, 0.7), color = colors(ICE1, ICE2) }),
	},
	{ point("Shatter", nil, {
		take("V1-34", "CenterStar (30)", { scale = 0.5, Rate = 8, color = colors(ICE1, ICE2), Brightness = 2.5 }),
		take("V1-34", "Saprks (30)", { scale = 0.5, Rate = 30, color = colors(ICE1, ICE2), Brightness = 3 }),
		take("V2-71", 1, { name = "Mist", scale = 0.6, Rate = 6, Lifetime = NumberRange.new(0.5, 0.8), color = colors(ICE1, ICE2) }),
	}) })
-- a wall of ice spikes thrusting up, in cold mist and snow, on a faint sheet of ice
stage("Frost", "Wave", Vector3.new(12, 4.5, 0.8), {
	take("V1-53", "SPIKES", { name = "Spikes", Rate = 70, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 3.2), NumberSequenceKeypoint.new(1, 0) }), Speed = NumberRange.new(6, 10), Lifetime = NumberRange.new(0.4, 0.6), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(8, 8), Acceleration = Vector3.zero, Drag = 6, LockedToPart = true, color = colors(ICE1, ICE2), Brightness = 2 }),
	take("V2-71", 1, { name = "Mist", scale = 0.9, Rate = 18, Lifetime = NumberRange.new(0.8, 1.1), LockedToPart = true, color = colors(ICE1, ICE2) }),
	take("V2-250", 1, { name = "Snow", Rate = 60, Size = NumberSequence.new(0.25), Speed = NumberRange.new(3, 6), Lifetime = NumberRange.new(0.8, 1.2), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -4, 0) }),
	take("V2-199", 1, { name = "Glints", scale = 0.4, Rate = 20, color = colors(ICE1), Lifetime = NumberRange.new(0.5, 0.8), SpreadAngle = Vector2.new(180, 180), LockedToPart = true }),
}, { Wall = 0.85 })

-- Lightning: a crackling violet orb, a shock dome under bolts from the sky, a violet void ringed with arcs.
local VOLT1, VOLT2 = Color3.fromRGB(240, 220, 255), Color3.fromRGB(165, 95, 255)
local shock = function(k, counts)
	local list = {}
	for i, e in emittersOf("V1-73") do
		table.insert(list, take("V1-73", i, { scale = k, count = counts[i], color = colors(VOLT1, VOLT2) }))
	end
	return list
end
stage("Lightning", "Cast", nil, { point("Flash", nil, shock(0.32, { 1, 1, 1, 1, 2 })) })
stage("Lightning", "Bolt", CORE, {
	point("Orb", nil, {
		take("V1-37", "Main Core", { scale = 1.4, color = colors(VOLT2) }),
		take("V1-37", "Sparks", { scale = 1.8, color = colors(Color3.fromRGB(205, 150, 255), VOLT2), Brightness = 3 }),
	}),
	take("V2-114", "Zaps", { scale = 1.3, Rate = 50, color = colors(Color3.fromRGB(200, 140, 255), VOLT2) }),
})
local impact = shock(0.55, { 1, 1, 1, 1, 3 })
table.insert(impact, take("V1-1", "ELECTRIC", { scale = 1.4, count = 2, color = colors(VOLT1, VOLT2) }))
stage("Lightning", "Impact", nil, { point("Shock", nil, impact) })
stage("Lightning", "Burst", nil, { point("Dome", Vector3.new(0, 1, 0), {
	take("V1-44", "Bubble", { scale = 3.6, count = 2, color = colors(VOLT1, VOLT2, VOLT1), Lifetime = NumberRange.new(0.5, 0.5), fade = 0.3 }),
	take("V1-44", "Bolts", { scale = 2.6, count = 3, color = colors(VOLT1, VOLT2, VOLT1), fade = 0.35 }),
	take("V1-1", "ELECTRIC", { scale = 4, count = 2, color = colors(VOLT1, VOLT2) }),
	take("V2-170", 1, { name = "Sparks", scale = 3, count = 5, color = colors(VOLT1) }),
}) })
stage("Lightning", "Strike", nil, {
	point("Bolt", Vector3.new(0, 11, 0), { take("V1-6", "ELECTRIC", { count = 1, color = colors(Color3.fromRGB(215, 170, 255), VOLT2), Lifetime = NumberRange.new(0.35, 0.5) }) }),
	point("Splash", nil, { take("V1-6", "RESIDUE", { scale = 0.7, count = 18, color = colors(VOLT1, VOLT2) }) }),
})
stage("Lightning", "Ground", nil, { point("Rune", nil, {
	take("V1-45", "Circle", { scale = 2.2, count = 1, color = colors(VOLT1, VOLT2), Lifetime = NumberRange.new(0.7, 0.7), fade = 0.35 }),
	take("V1-45", "MagicCenter", { scale = 2.2, count = 1, color = colors(VOLT1, VOLT2), fade = 0.35 }),
}) })
stage("Lightning", "Vortex", Vector3.new(22, 0.2, 22), {
	point("Void", Vector3.new(0, 1.6, 0), {
		take("V1-100", "VOID", { scale = 0.42, Rate = 40 }),
		take("V1-100", "CORE RING", { scale = 0.55, Rate = 18 }),
		take("V1-100", "ABYSS", { scale = 0.5, Rate = 18 }),
		take("V1-100", "CORE", { scale = 0.4, Rate = 14 }),
	}),
	floored(point("Swirl", Vector3.new(0, 0.8, 0), { take("V1-48", "Swirl", { scale = 1.8, Rate = 7 }) })),
	floored(take("V2-2", "TrailElectricity", { name = "Crackle", Rate = 24, Shape = Enum.ParticleEmitterShape.Disc, Size = NumberSequence.new(3), color = colors(VOLT1, VOLT2) })),
})
-- a crackling violet arc: the body is the zaps' own squiggle, scrolling fast; zaps crackle along it and at its end
beamStage("Lightning",
	beamBody("V2-114", "Zaps", { width = 3, speed = 10, length = 4, light = 0.6, Brightness = 3, color = colors(VOLT2) }),
	{ point("Orb", nil, {
		take("V1-37", "Main Core", { scale = 1.2, color = colors(VOLT2) }),
		take("V1-37", "Sparks", { scale = 1.4, color = colors(Color3.fromRGB(205, 150, 255), VOLT2), Brightness = 3 }),
	}) },
	{
		take("V2-114", "Zaps", { scale = 2.2, Rate = 260, color = colors(VOLT2), LightEmission = 0.6, Brightness = 3 }),
		take("V2-2", "TrailElectricity", { name = "Crackle", Rate = 30, Lifetime = NumberRange.new(0.25, 0.4), Size = NumberSequence.new(2.5), color = colors(VOLT1, VOLT2) }),
		take("V2-2", "TrailElectricityBlur", { name = "Glow", Rate = 24, Lifetime = NumberRange.new(0.3, 0.5), Size = NumberSequence.new(3.5), color = colors(VOLT2) }),
	},
	{ point("Shock", nil, {
		take("V1-73", 3, { name = "Flash", scale = 0.5, Rate = 20, color = colors(VOLT1, VOLT2) }),
		take("V1-73", "HITPE", { name = "Ring", scale = 0.5, Rate = 12, color = colors(VOLT1, VOLT2) }),
		take("V2-114", "Zaps", { scale = 1.8, Rate = 60, color = colors(Color3.fromRGB(200, 140, 255), VOLT2) }),
	}) })
-- a wall of crackling violet arcs
stage("Lightning", "Wave", Vector3.new(12, 4.5, 0.8), {
	take("V2-114", "Zaps", { scale = 2.6, Rate = 300, LockedToPart = true, color = colors(VOLT2), LightEmission = 0.6, Brightness = 3 }),
	take("V2-2", "TrailElectricity", { name = "Crackle", Rate = 40, Lifetime = NumberRange.new(0.3, 0.5), Size = NumberSequence.new(3), LockedToPart = true, color = colors(VOLT2), LightEmission = 0.6, Brightness = 3 }),
	take("V1-48", "Swirl", { name = "Arcs", scale = 0.5, Rate = 12, Brightness = 2.5, LockedToPart = true, color = colors(VOLT1, VOLT2) }),
	take("V2-2", "TrailElectricityBlur", { name = "Glow", Rate = 14, Lifetime = NumberRange.new(0.5, 0.8), Size = NumberSequence.new(4), LockedToPart = true, color = colors(VOLT2) }),
}, { Wall = 1 })

-- Light: a radiant star, holy flashes with rays and halo rings, a sun on the ground, a pillar of light, a sunbeam, a
-- wall of light. By day gold stays gold where a sprite has its own alpha and a low LightEmission (at 1 a pale colour
-- adds up to white); the sunburst (V2-136) has a black ground, so it is drawn at 1, in a deep amber. The rays are the
-- radiant star's: it starts opaque, stands clear of the ground (half of a star at a ground point is under it) and is
-- drawn in front of the glows (ZOffset), which otherwise wash its thin rays out.
local SUN1, SUN2, AMBER2 = Color3.fromRGB(255, 240, 190), Color3.fromRGB(255, 190, 40), Color3.fromRGB(230, 140, 20)
local radiant = function(o) -- a star with long rays: V2-5's sparkle, from a box (an attachment draws no sphere)
	o.Shape, o.Speed, o.LightInfluence = Enum.ParticleEmitterShape.Box, o.Speed or NumberRange.new(0), 0
	return take("V2-5", "Sparks big", o)
end
local halo = function(o) -- a thin ring: V1-73's
	o.RotSpeed, o.Drag = NumberRange.new(0), 0
	return take("V1-73", "HITPE", o)
end
local shine = function(o) -- a soft round glow: V1-39's core
	o.Speed = o.Speed or NumberRange.new(0)
	return take("V1-39", "Main Core", o)
end
stage("Light", "Cast", nil, { point("Flash", nil, {
	radiant({ name = "Star", count = 1, Size = NumberSequence.new(2, 4.5), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.35), RotSpeed = NumberRange.new(-60, 60), ZOffset = 1, color = colors(SUN2), LightEmission = 0.4, Brightness = 2.5 }),
	halo({ name = "Ring", count = 1, Size = NumberSequence.new(0.5, 3.5), Transparency = NumberSequence.new(0, 1), Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.3), Orientation = Enum.ParticleOrientation.FacingCamera, color = colors(SUN2), LightEmission = 0.3, Brightness = 1.5 }),
	shine({ name = "Glow", count = 1, Size = NumberSequence.new(2.5, 1), Transparency = NumberSequence.new(0.2, 1), Lifetime = NumberRange.new(0.25), color = colors(SUN1, SUN2), LightEmission = 0.4 }),
	take("V2-199", 1, { name = "Glints", count = 6, Size = NumberSequence.new(0.7, 0.2), Speed = NumberRange.new(4, 8), Drag = 4, Acceleration = Vector3.zero, SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.3, 0.5), color = colors(SUN1, SUN2), LightEmission = 0.5 }),
}) })
stage("Light", "Bolt", CORE, {
	radiant({ name = "Star", Size = NumberSequence.new(3.4), Transparency = NumberSequence.new(0), Rate = 12, Lifetime = NumberRange.new(0.2, 0.3), LockedToPart = true, RotSpeed = NumberRange.new(-40, 40), color = colors(SUN2), LightEmission = 0.4, Brightness = 2.5 }),
	shine({ name = "Glow", Size = NumberSequence.new(1.5), Transparency = NumberSequence.new(0.3, 1), Rate = 20, Lifetime = NumberRange.new(0.25), LockedToPart = true, color = colors(SUN1), LightEmission = 0.4 }),
	take("V2-199", 1, { name = "Sparkles", Size = NumberSequence.new(0.8, 0.2), Rate = 30, Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.zero, color = colors(SUN1, SUN2), LightEmission = 0.5 }),
})
stage("Light", "Impact", nil, { point("Flash", nil, {
	shine({ name = "Flash", count = 2, Size = NumberSequence.new(2, 6), Transparency = NumberSequence.new(0.15, 1), Lifetime = NumberRange.new(0.25), color = colors(SUN1, SUN2), LightEmission = 0.4 }),
	radiant({ name = "Star", count = 1, Size = NumberSequence.new(3, 9), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.35), RotSpeed = NumberRange.new(-60, 60), ZOffset = 1.5, color = colors(SUN2), LightEmission = 0.4, Brightness = 2.5 }),
	halo({ name = "Ring", count = 1, Size = NumberSequence.new(1, 7), Transparency = NumberSequence.new(0, 1), Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.35), Orientation = Enum.ParticleOrientation.FacingCamera, color = colors(SUN2), LightEmission = 0.3, Brightness = 1.5 }),
	take("V1-42", "Star Sparks", { name = "Stars", count = 10, Size = NumberSequence.new(1, 0), Speed = NumberRange.new(8, 14), Drag = 4, Acceleration = Vector3.zero, SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.4, 0.6), color = colors(SUN1, SUN2), LightEmission = 0.4, Brightness = 2 }),
}) })
stage("Light", "Burst", nil, {
	point("Rays", Vector3.new(0, 3, 0), {
		radiant({ name = "Star", count = 2, Size = NumberSequence.new(4, 16), Transparency = seq(0, 0, 0.6, 0.2, 1, 1), Lifetime = NumberRange.new(0.5), Rotation = NumberRange.new(0, 45), RotSpeed = NumberRange.new(-30, 30), ZOffset = 2, color = colors(SUN2), LightEmission = 0.4, Brightness = 2.5 }),
		take("V2-136", 2, { name = "Sunburst", count = 1, Size = NumberSequence.new(2, 20), Transparency = seq(0, 0.3, 0.6, 0.5, 1, 1), Lifetime = NumberRange.new(0.6), color = colors(AMBER2) }),
	}),
	point("Holy", nil, {
		shine({ name = "Flash", count = 2, Size = NumberSequence.new(3, 8), Transparency = NumberSequence.new(0.45, 1), Lifetime = NumberRange.new(0.3), color = colors(SUN1, SUN2), LightEmission = 0.4 }),
		halo(flat({ name = "Halo", count = 1, Size = NumberSequence.new(4, 22), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.5), color = colors(SUN2), LightEmission = 0.3, Brightness = 1.5 })),
		take("V2-199", 1, { name = "Motes", count = 30, Size = NumberSequence.new(1.2, 0.3), Speed = NumberRange.new(8, 18), Drag = 2.5, Acceleration = Vector3.new(0, 3, 0), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.8, 1.3), color = colors(SUN1, SUN2), LightEmission = 0.5 }),
		take("V1-42", "Star Sparks", { name = "Stars", count = 16, Size = NumberSequence.new(1.6, 0), Speed = NumberRange.new(16, 26), Drag = 4, Acceleration = Vector3.zero, SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.5, 0.8), color = colors(SUN1, SUN2), LightEmission = 0.4, Brightness = 2 }),
	}),
})
-- a sun on the ground: a radiant star lying flat round a bright disc, in a thin gold ring (V1-19's ground rings, laid
-- over it, wash its rays out, so they are not used here). Like Shadow's and Arcane's, it lies 0.5 studs up, over the
-- discs a meteor's circle draws on the ground (0.4 up at their top), so it shows through the meteor's delay too.
local OVER = Vector3.new(0, 0.3, 0) -- the stage plays 0.2 up
stage("Light", "Ground", nil, { point("Sun", OVER, {
	radiant(flat({ name = "Rays", count = 1, Size = NumberSequence.new(18, 22), Transparency = seq(0, 0, 0.6, 0.15, 1, 1), Lifetime = NumberRange.new(0.8), RotSpeed = NumberRange.new(20), color = colors(SUN2), LightEmission = 0.4, Brightness = 2.5 })),
	shine(flat({ name = "Disc", count = 1, Size = NumberSequence.new(5, 6), Transparency = seq(0, 0.45, 0.6, 0.6, 1, 1), Lifetime = NumberRange.new(0.8), color = colors(SUN1, SUN2), LightEmission = 0.3 })),
	halo(flat({ name = "Ring", count = 1, Size = NumberSequence.new(17, 19), Transparency = seq(0, 0.1, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.8), color = colors(SUN2), LightEmission = 0.3, Brightness = 1.5 })),
}) })
-- a pillar of light over a glowing disc, motes rising off it
stage("Light", "Vortex", Vector3.new(22, 0.2, 22), {
	point("Pillar", Vector3.new(0, 8, 0), {
		take("V1-36", "LowerBeams", { name = "Shafts", Rate = 20, Size = NumberSequence.new(16), Squash = NumberSequence.new(0), Transparency = seq(0, 1, 0.3, 0.3, 1, 1), Speed = NumberRange.new(0.5, 1), Drag = 0, Lifetime = NumberRange.new(0.6, 0.9), color = colors(SUN1, SUN2), LightEmission = 0.4, Brightness = 1.5 }),
		shine({ name = "Column", Rate = 8, Size = NumberSequence.new(6), Squash = NumberSequence.new(2.5), Transparency = seq(0, 1, 0.3, 0.6, 0.7, 0.6, 1, 1), Lifetime = NumberRange.new(1), LockedToPart = true, color = colors(SUN2), LightEmission = 0.4 }),
	}),
	point("Fountain", Vector3.new(0, 0.5, 0), {
		take("V2-199", 1, { name = "Motes", Rate = 20, Size = NumberSequence.new(1, 0.2), Speed = NumberRange.new(4, 8), SpreadAngle = Vector2.new(35, 35), Drag = 0.6, Acceleration = Vector3.new(0, 1, 0), Lifetime = NumberRange.new(1.8, 2.6), color = colors(SUN1, SUN2), LightEmission = 0.5 }),
	}),
	floored(take("V2-199", 1, { name = "Rising", Rate = 25, Shape = Enum.ParticleEmitterShape.Disc, Size = NumberSequence.new(0.8, 0.2), Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(10, 10), Acceleration = Vector3.new(0, 1.5, 0), Lifetime = NumberRange.new(2, 3), color = colors(SUN1, SUN2), LightEmission = 0.5 })),
	floored(point("Disc", Vector3.new(0, 0.15, 0), {
		take("V1-50", "backdrop", flat({ name = "Glow", Rate = 2, Size = NumberSequence.new(23), Transparency = seq(0, 1, 0.3, 0.6, 0.7, 0.6, 1, 1), Lifetime = NumberRange.new(1.5), LockedToPart = true, color = colors(SUN2), LightEmission = 0.3 })),
		take("V1-19", "Ground Radial Effect", flat({ name = "Rings", Rate = 1, Size = NumberSequence.new(22), Transparency = seq(0, 1, 0.3, 0.5, 0.7, 0.5, 1, 1), Lifetime = NumberRange.new(2), RotSpeed = NumberRange.new(30), color = colors(SUN2), LightEmission = 0.3, Brightness = 1.5 })),
	})),
})
-- a sunbeam: a shaft of light slams down onto the point, and a halo and a radiant flash flare where it lands
stage("Light", "Strike", nil, {
	point("Sky", Vector3.new(0, 16, 0), {
		take("V1-36", "middleBeams", { name = "Ray", count = 2, Size = NumberSequence.new(8), Squash = NumberSequence.new(0), Speed = NumberRange.new(80), Lifetime = NumberRange.new(LAND), EmissionDirection = DOWN, Drag = 0, LockedToPart = false, Shape = Enum.ParticleEmitterShape.Box, Transparency = NumberSequence.new(0.1), color = colors(SUN1, SUN2), LightEmission = 0.5, Brightness = 2 }),
	}),
	point("Shaft", Vector3.new(0, 9, 0), {
		take("V1-36", "LowerBeams", { name = "Shaft", count = 1, delay = 0.1, Size = NumberSequence.new(17), Squash = NumberSequence.new(0), Speed = NumberRange.new(0.01), EmissionDirection = DOWN, Drag = 0, Lifetime = NumberRange.new(0.45), Transparency = NumberSequence.new(0.1, 1), LockedToPart = true, color = colors(SUN1, SUN2), LightEmission = 0.4, Brightness = 1.5 }),
		shine({ name = "Column", count = 1, delay = 0.1, Size = NumberSequence.new(4), Squash = NumberSequence.new(3), Transparency = NumberSequence.new(0.45, 1), Lifetime = NumberRange.new(0.5), color = colors(SUN2), LightEmission = 0.4 }),
	}),
	point("Landing", nil, {
		shine({ name = "Flash", count = 1, delay = LAND, Size = NumberSequence.new(2, 7), Transparency = NumberSequence.new(0.15, 1), Lifetime = NumberRange.new(0.3), color = colors(SUN1, SUN2), LightEmission = 0.4 }),
		halo(flat({ name = "Ring", count = 1, delay = LAND, Size = NumberSequence.new(1, 9), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.4), color = colors(SUN2), LightEmission = 0.3, Brightness = 1.5 })),
		take("V2-199", 1, { name = "Motes", count = 8, delay = LAND, Size = NumberSequence.new(0.9, 0.2), Speed = NumberRange.new(4, 9), Drag = 2, SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, 2, 0), Lifetime = NumberRange.new(0.6, 1), color = colors(SUN1, SUN2), LightEmission = 0.5 }),
	}),
	point("Flare", Vector3.new(0, 2, 0), {
		radiant({ name = "Star", count = 1, delay = LAND, Size = NumberSequence.new(2, 9), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.4), ZOffset = 1.5, color = colors(SUN2), LightEmission = 0.4, Brightness = 2.5 }),
	}),
})
-- a thick golden beam: a solid golden band (any texture's repeats read as beads) drawn in front of a golden haze that
-- softens its edges, light streaming along it, a sun flare at the wand and at the end
beamStage("Light",
	beamBody("V1-36", "LowerBeams", { width = 3, texture = "", light = 0.3, Brightness = 1.5, color = colors(SUN1, SUN2), Transparency = NumberSequence.new(0.15, 0.3), ZOffset = 1 }),
	{
		take("V1-35", "Glow", { name = "Glow", Size = NumberSequence.new(3), Transparency = NumberSequence.new(0.3, 1), Rate = 20, Lifetime = NumberRange.new(0.3, 0.4), LockedToPart = true, color = colors(SUN1, SUN2), LightEmission = 0.4 }),
		radiant({ name = "Star", Size = NumberSequence.new(4.5), Transparency = NumberSequence.new(0, 1), Rate = 10, Lifetime = NumberRange.new(0.3), LockedToPart = true, RotSpeed = NumberRange.new(-60, 60), color = colors(SUN2), LightEmission = 0.4, Brightness = 2.5 }),
	},
	{
		shine({ name = "Haze", Size = NumberSequence.new(4.5), Transparency = NumberSequence.new(0.55, 1), Rate = 90, Lifetime = NumberRange.new(0.2, 0.3), color = colors(SUN2), LightEmission = 0.3 }),
		take("V1-36", "LowerBeams", { name = "Streaks", Size = NumberSequence.new(3), Squash = NumberSequence.new(0), Transparency = NumberSequence.new(0.2, 1), Rate = 40, Lifetime = NumberRange.new(0.3), Speed = NumberRange.new(18, 26), Drag = 0, EmissionDirection = Enum.NormalId.Front, color = colors(SUN1, SUN2), LightEmission = 0.5, Brightness = 1.5 }),
		take("V2-199", 1, { name = "Sparkles", Size = NumberSequence.new(0.8, 0.2), Rate = 40, Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.zero, color = colors(SUN1, SUN2), LightEmission = 0.5 }),
	},
	{ point("Flare", nil, {
		shine({ name = "Flare", Size = NumberSequence.new(5), Transparency = NumberSequence.new(0.25, 1), Rate = 16, Lifetime = NumberRange.new(0.25), color = colors(SUN1, SUN2), LightEmission = 0.4 }),
		radiant({ name = "Star", Size = NumberSequence.new(3, 8), Transparency = NumberSequence.new(0, 1), Rate = 6, Lifetime = NumberRange.new(0.4), RotSpeed = NumberRange.new(-60, 60), color = colors(SUN2), LightEmission = 0.4, Brightness = 2.5 }),
		take("V1-42", "Star Sparks", { name = "Stars", Size = NumberSequence.new(1.2, 0), Rate = 30, Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(8, 14), Drag = 3, Acceleration = Vector3.zero, EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(70, 70), color = colors(SUN1, SUN2), LightEmission = 0.4, Brightness = 2 }),
	}) })
-- a wall of light: the wall itself glows gold, shafts of light rise up it and motes are left in its wake
stage("Light", "Wave", Vector3.new(12, 4.5, 0.8), {
	take("V1-36", "LowerBeams", { name = "Shafts", Rate = 40, Size = NumberSequence.new(5), Squash = NumberSequence.new(0), Transparency = NumberSequence.new(0.25, 1), Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(2, 4), Drag = 0, LockedToPart = true, color = colors(SUN1, SUN2), LightEmission = 0.4, Brightness = 1.5 }),
	shine({ name = "Glow", Rate = 40, Size = NumberSequence.new(4), Transparency = NumberSequence.new(0.55, 1), Lifetime = NumberRange.new(0.3, 0.5), LockedToPart = true, color = colors(SUN2), LightEmission = 0.3 }),
	take("V2-199", 1, { name = "Motes", Rate = 50, Size = NumberSequence.new(0.9, 0.2), Lifetime = NumberRange.new(0.8, 1.2), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(0, 2, 0), color = colors(SUN1, SUN2), LightEmission = 0.5 }),
}, { Wall = 0.55 })

-- Shadow: black smoke and a void, with deep purple at the edges: a shadow orb, a dark splash, an implosion and a
-- smoke blast, a black hole on creeping dark, a shadow spear, a void beam, a creeping wall of darkness.
local VOID1, VOID2 = Color3.fromRGB(125, 50, 200), Color3.fromRGB(16, 8, 28)
local SPARK = Color3.fromRGB(190, 120, 255)
-- dark smoke: V1-88's smoke in black and deep purple, unlit, so the sun does not grey it
local smoke = function(o)
	o.color = o.color or colors(VOID2, Color3.fromRGB(45, 20, 70))
	o.LightInfluence = 0
	return take("V1-88", "SMOKE", o)
end
stage("Shadow", "Cast", nil, { point("Puff", nil, {
	smoke({ name = "Smoke", count = 7, Size = NumberSequence.new(1, 3.5), Transparency = NumberSequence.new(0.15, 1), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(180, 180), Drag = 5, Acceleration = Vector3.new(0, 2, 0), Lifetime = NumberRange.new(0.5, 0.8) }),
	take("V1-67", "FWOOSH", { name = "Wisps", count = 8, Size = NumberSequence.new(1.6), Lifetime = NumberRange.new(0.15, 0.25), Speed = NumberRange.new(4, 8), SpreadAngle = Vector2.new(180, 180), color = colors(VOID2), LightInfluence = 0 }),
	halo({ name = "Ring", count = 1, Size = NumberSequence.new(0.5, 3), Transparency = NumberSequence.new(0, 1), Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.25), Orientation = Enum.ParticleOrientation.FacingCamera, color = colors(VOID1), LightEmission = 0.6, Brightness = 2 }),
}) })
-- A black ball rides the bolt over the solid ball inside it (at most 1.71 times k across: an orb's 2.4 at k 1.4). It is
-- a mesh, so the client sets it on the bolt each frame; a moving bolt's particles are drawn a frame behind it (6 studs
-- at Studio's 15 frames a second) and fade in, so on their own they leave a fast bolt's pale ball bare.
stage("Shadow", "Bolt", CORE, {
	shape(Enum.MeshType.Sphere, "Void", Vector3.one * 1.8, VOID2, Enum.Material.Neon, 0, { Life = 0 }),
	-- the black core and its purple rim come from the centre and are drawn in front of the solid ball they hide (ZOffset,
	-- which k does not scale): a meteor's ball is up to 3.85 across, and filling its box, half of them were behind it
	point("Core", nil, {
		take("V1-41", "Dark Core", { name = "Core", Size = NumberSequence.new(1.6), Rate = 25, Lifetime = NumberRange.new(0.25, 0.35), LockedToPart = true, ZOffset = 2.2, color = colors(VOID2), LightInfluence = 0 }),
		take("V1-41", "Glowing Core", { name = "Rim", Size = NumberSequence.new(2.4, 0.6), Rate = 40, Lifetime = NumberRange.new(0.25, 0.35), Speed = NumberRange.new(0.5, 1.5), LockedToPart = true, ZOffset = 2, color = colors(VOID1), LightEmission = 0.7, Brightness = 2 }),
	}),
	smoke({ name = "Trail", Size = NumberSequence.new(1.2, 2.6), Transparency = NumberSequence.new(0.3, 1), Rate = 35, Lifetime = NumberRange.new(0.5, 0.7), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.zero, Drag = 1 }),
})
stage("Shadow", "Impact", nil, { point("Splash", nil, {
	take("V1-77", 3, { name = "Spikes", count = 12, scale = 0.55, Lifetime = NumberRange.new(0.2, 0.35), color = colors(VOID2), LightInfluence = 0 }),
	take("V1-77", 1, { name = "Dome", count = 1, Size = NumberSequence.new(0, 6), Lifetime = NumberRange.new(0.35), color = colors(Color3.fromRGB(100, 30, 170)), Brightness = 1.5 }), -- its ring has a black ground: drawn at LightEmission 1, as in the pack
	take("V1-34", "Saprks (30)", { name = "Sparks", count = 14, scale = 0.7, color = colors(SPARK, VOID1), Brightness = 3 }),
	smoke({ name = "Smoke", count = 4, Size = NumberSequence.new(1.5, 4), Transparency = NumberSequence.new(0.2, 1), Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = Vector3.new(0, 1.5, 0), Lifetime = NumberRange.new(0.5, 0.8) }),
}) })
-- a dark implosion: streaks rush in from the rim and a ring collapses onto a void, which then bursts in a blast of smoke
local IMPLODE = 0.25
stage("Shadow", "Burst", Vector3.new(20, 0.2, 20), {
	take("V1-34", "Saprks (30)", { name = "Inflow", count = 26, Size = NumberSequence.new(0.8, 0.2), Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, Speed = NumberRange.new(36), Drag = 0, Acceleration = Vector3.zero, Lifetime = NumberRange.new(IMPLODE), LockedToPart = false, color = colors(SPARK, VOID1), Brightness = 3 }),
	point("Void", Vector3.new(0, 1, 0), {
		take("V1-99", "CORE RING", { name = "Collapse", count = 2, Size = NumberSequence.new(14, 0), Transparency = NumberSequence.new(0.2), Lifetime = NumberRange.new(IMPLODE), color = colors(VOID1), LightEmission = 0.6, Brightness = 2 }),
		take("V1-99", "CORE", { name = "Core", count = 1, Size = seq(0, 1, 0.7, 4, 1, 0), Transparency = NumberSequence.new(0), Lifetime = NumberRange.new(IMPLODE + 0.1), color = colors(VOID2), LightInfluence = 0 }),
		smoke({ name = "Blast", count = 18, delay = IMPLODE, Size = NumberSequence.new(3, 8), Transparency = seq(0, 0.1, 0.6, 0.4, 1, 1), Speed = NumberRange.new(16, 26), SpreadAngle = Vector2.new(180, 180), Drag = 3.5, Acceleration = Vector3.new(0, 2, 0), Lifetime = NumberRange.new(0.9, 1.3) }),
		take("V1-77", 3, { name = "Spikes", count = 18, delay = IMPLODE, scale = 1.3, Lifetime = NumberRange.new(0.25, 0.45), color = colors(VOID2), LightInfluence = 0 }),
		take("V1-34", "Saprks (30)", { name = "Sparks", count = 24, delay = IMPLODE, scale = 1.4, color = colors(SPARK, VOID1), Brightness = 3 }),
	}),
	point("Ring", Vector3.new(0, 0.3, 0), {
		halo(flat({ name = "Shock", count = 1, delay = IMPLODE, Size = NumberSequence.new(3, 22), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.45), color = colors(VOID1), LightEmission = 0.6, Brightness = 2.5 })),
	}),
})
-- a dark glyph: a black ring round black spikes and streaks (sprites with their own alpha, so they can be dark), on a
-- faint purple glow
stage("Shadow", "Ground", nil, { point("Rune", OVER, {
	halo(flat({ name = "Ring", count = 1, Size = NumberSequence.new(19, 20), Transparency = seq(0, 0.1, 0.7, 0.2, 1, 1), Lifetime = NumberRange.new(0.8), color = colors(VOID2), LightEmission = 0, LightInfluence = 0 })),
	take("V2-170", 1, flat({ name = "Spikes", count = 1, Size = NumberSequence.new(13, 15), Transparency = seq(0, 0.1, 0.7, 0.25, 1, 1), Lifetime = NumberRange.new(0.8), RotSpeed = NumberRange.new(-30), color = colors(VOID2), LightEmission = 0, LightInfluence = 0 })),
	take("V1-30", "Hit", flat({ name = "Streaks", count = 1, Size = NumberSequence.new(16, 18), Transparency = seq(0, 0.2, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.8), RotSpeed = NumberRange.new(25), color = colors(VOID2), LightEmission = 0, LightInfluence = 0 })),
	take("V1-41", "Glowing Core", flat({ name = "Glow", count = 1, Size = NumberSequence.new(21), Transparency = seq(0, 0.6, 0.7, 0.7, 1, 1), Lifetime = NumberRange.new(0.8), color = colors(VOID1), LightEmission = 0.5 })),
}) })
-- a black hole with a deep purple glow round it, wisps spiralling in, dark creeping over the ground; its glow is kept
-- deep and dim, so that it is not Lightning's bright violet void
local DEEP = Color3.fromRGB(90, 30, 150)
stage("Shadow", "Vortex", Vector3.new(22, 0.2, 22), {
	point("Hole", Vector3.new(0, 3.2, 0), {
		take("V1-99", "CORE", { name = "Core", scale = 0.7, Rate = 20, color = colors(VOID2), LightInfluence = 0 }),
		take("V1-99", "EVENT HORIZON 01", { name = "Disc", scale = 0.6, Rate = 16, color = colors(DEEP), LightEmission = 0.5 }),
		take("V1-99", "EVENT HORIZON 02", { name = "Flare", scale = 0.6, Rate = 16, color = colors(DEEP), LightEmission = 0.5 }),
		take("V1-99", "CORE RING", { name = "Ring", scale = 0.7, Rate = 20, color = colors(DEEP), LightEmission = 0.5, Brightness = 1.5 }),
		take("V1-99", "OUTER RING", { name = "Halo", scale = 0.7, Rate = 15, color = colors(DEEP), LightEmission = 0.4 }),
	}),
	take("V1-34", "Saprks (30)", { name = "Inflow", Rate = 30, Size = NumberSequence.new(0.7, 0.2), Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, Speed = NumberRange.new(9), Drag = 0, Acceleration = Vector3.zero, Lifetime = NumberRange.new(1.2), LockedToPart = false, color = colors(SPARK, VOID1), Brightness = 3 }),
	floored(smoke({ name = "Creep", Rate = 18, Shape = Enum.ParticleEmitterShape.Disc, Size = NumberSequence.new(4, 7), Transparency = seq(0, 1, 0.3, 0.35, 1, 1), Speed = NumberRange.new(0.5, 1), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, 0.3, 0), Drag = 1, Lifetime = NumberRange.new(2, 3) })),
	floored(take("V1-100", "CREEPING DARK", flat({ name = "Dark", Rate = 10, Shape = Enum.ParticleEmitterShape.Disc, Size = NumberSequence.new(6, 9), Transparency = seq(0, 1, 0.3, 0.3, 1, 1), Lifetime = NumberRange.new(1.5, 2.5), color = colors(VOID2), LightInfluence = 0 }))),
})
-- a shadow spear: a black spike falls 12 studs onto the point in 0.2 s and splashes darkness
stage("Shadow", "Strike", nil, {
	point("Fall", Vector3.new(0, 12, 0), {
		take("V1-77", 3, { name = "Spear", count = 1, Size = NumberSequence.new(7), Speed = NumberRange.new(60), Lifetime = NumberRange.new(LAND), EmissionDirection = DOWN, SpreadAngle = Vector2.zero, Drag = 0, Transparency = NumberSequence.new(0), LockedToPart = false, color = colors(VOID2), LightInfluence = 0 }),
		take("V1-36", "middleBeams", { name = "Streak", count = 2, Size = NumberSequence.new(5), Squash = NumberSequence.new(0), Speed = NumberRange.new(60), Lifetime = NumberRange.new(LAND), EmissionDirection = DOWN, Drag = 0, LockedToPart = false, Shape = Enum.ParticleEmitterShape.Box, Transparency = NumberSequence.new(0.3), color = colors(Color3.fromRGB(90, 30, 150)), LightEmission = 0.4, Brightness = 2 }),
	}),
	point("Landing", nil, {
		take("V1-77", 3, { name = "Spikes", count = 10, delay = LAND, scale = 0.6, Lifetime = NumberRange.new(0.2, 0.35), color = colors(VOID2), LightInfluence = 0 }),
		take("V1-77", 1, { name = "Dome", count = 1, delay = LAND, Size = NumberSequence.new(0, 5), Lifetime = NumberRange.new(0.35), color = colors(Color3.fromRGB(100, 30, 170)), Brightness = 1.5 }),
		smoke({ name = "Smoke", count = 5, delay = LAND, Size = NumberSequence.new(1.5, 4), Transparency = NumberSequence.new(0.15, 1), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(70, 70), Drag = 3, Lifetime = NumberRange.new(0.6, 0.9) }),
		take("V1-34", "Saprks (30)", { name = "Sparks", count = 10, delay = LAND, scale = 0.6, color = colors(SPARK, VOID1), Brightness = 3 }),
	}),
})
-- a void beam: a black core drawn in front of a purple glow, dark smoke peeling off it
beamStage("Shadow",
	beamBody("V1-41", "Dark Core", { width = 3, texture = "", light = 0, color = colors(VOID2), Transparency = NumberSequence.new(0.05), ZOffset = 1 }),
	{
		take("V1-99", "CORE", { name = "Core", scale = 0.4, Rate = 20, color = colors(VOID2), LightInfluence = 0, ZOffset = 0.5 }),
		take("V1-99", "CORE RING", { name = "Ring", scale = 0.45, Rate = 20, color = colors(VOID1), LightEmission = 0.6 }),
		take("V1-41", "Glowing Core", { name = "Glow", Size = NumberSequence.new(3, 0.5), Rate = 30, Lifetime = NumberRange.new(0.25, 0.4), color = colors(VOID1), LightEmission = 0.7 }),
	},
	{
		take("V1-41", "Glowing Core", { name = "Edge", Size = NumberSequence.new(4.6), Transparency = NumberSequence.new(0.4, 1), Speed = NumberRange.new(0), Rate = 110, Lifetime = NumberRange.new(0.15, 0.25), color = colors(VOID1), LightEmission = 0.8, Brightness = 2 }),
		smoke({ name = "Smoke", Size = NumberSequence.new(1.5, 3.5), Transparency = NumberSequence.new(0.3, 1), Rate = 30, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(1, 2), SpreadAngle = Vector2.new(180, 180) }),
		take("V1-34", "Saprks (30)", { name = "Sparks", Rate = 30, scale = 0.6, color = colors(SPARK, VOID1), Brightness = 3 }),
	},
	{ point("Splash", nil, {
		take("V1-77", 3, { name = "Spikes", Rate = 30, scale = 0.5, color = colors(VOID2), LightInfluence = 0 }),
		take("V1-41", "Glowing Core", { name = "Glow", Size = NumberSequence.new(4), Rate = 20, Lifetime = NumberRange.new(0.25), color = colors(VOID1), LightEmission = 0.7 }),
		smoke({ name = "Smoke", Rate = 12, Size = NumberSequence.new(2, 4), Speed = NumberRange.new(2, 5), EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(60, 60), Lifetime = NumberRange.new(0.4, 0.7) }),
	}) })
-- a creeping wall of darkness: churning black smoke and void riding the wall, smoke left behind it
stage("Shadow", "Wave", Vector3.new(12, 4.5, 0.8), {
	smoke({ name = "Dark", Rate = 90, Size = NumberSequence.new(3.5, 6), Transparency = seq(0, 1, 0.2, 0.25, 0.7, 0.45, 1, 1), Speed = NumberRange.new(0.5, 1.5), Acceleration = Vector3.new(0, 1, 0), Drag = 1, Lifetime = NumberRange.new(0.8, 1.1), LockedToPart = true }),
	take("V1-100", "CREEPING DARK", { name = "Void", Rate = 30, Size = NumberSequence.new(5, 7), Lifetime = NumberRange.new(0.5, 0.8), LockedToPart = true, color = colors(VOID2), LightInfluence = 0 }),
	take("V1-41", "Glowing Core", { name = "Glow", Rate = 30, Size = NumberSequence.new(3, 1), Lifetime = NumberRange.new(0.4), LockedToPart = true, color = colors(VOID1), LightEmission = 0.6 }),
	smoke({ name = "Trail", Rate = 25, Size = NumberSequence.new(3, 6), Transparency = NumberSequence.new(0.35, 1), Speed = NumberRange.new(0.2, 0.6), Lifetime = NumberRange.new(1.2, 1.8) }),
}, { Wall = 1 })

-- Arcane: rune circles (V1-32's magic circle) and power motes in pink and magenta: an orb shedding runes, rune bursts,
-- turning circles on the ground and stacked over it, an arcane pillar, a laser, a wall of upright runes. The magic
-- circle and its bold ring have a black ground, so they are drawn additive (LightEmission 1), and additive pink only
-- whitens bright grass: a soft magenta disc with its own alpha (underlay) under each big circle gives it the colour.
-- The thin rings are V1-73's (halo above), which has alpha too.
local ARC1, ARC2, RUNE1, RUNE2 = Color3.fromRGB(255, 120, 210), Color3.fromRGB(215, 30, 165), Color3.fromRGB(210, 30, 150), Color3.fromRGB(140, 10, 110)
local rune = function(o) -- the magic circle, additive
	o.LightEmission, o.Brightness, o.color = 1, o.Brightness or 1, o.color or colors(RUNE1, RUNE2)
	return take("V1-32", "MagicCenter", o)
end
local underlay = function(o) -- a soft magenta disc for a rune circle to glow on
	o.color, o.LightEmission = colors(ARC2), 0.2
	return shine(o)
end
local glitter = function(o) -- pink power motes: V2-192
	o.color = o.color or colors(ARC1, ARC2)
	return take("V2-192", 1, o)
end
stage("Arcane", "Cast", nil, { point("Rune", nil, {
	rune({ name = "Rune", count = 1, Size = NumberSequence.new(2.5, 4), Transparency = seq(0, 0, 0.6, 0.15, 1, 1), Lifetime = NumberRange.new(0.4), Orientation = Enum.ParticleOrientation.FacingCamera, Speed = NumberRange.new(0), RotSpeed = NumberRange.new(360) }),
	halo({ name = "Ring", count = 1, Size = NumberSequence.new(1, 4.5), Transparency = NumberSequence.new(0, 1), Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.35), Orientation = Enum.ParticleOrientation.FacingCamera, color = colors(ARC1), LightEmission = 0.4, Brightness = 1.5 }),
	glitter({ name = "Glitter", count = 10, Size = NumberSequence.new(0.6, 0.2), Speed = NumberRange.new(3, 7), Drag = 3, SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.3, 0.5) }),
}) })
stage("Arcane", "Bolt", CORE, {
	take("V2-82", 1, { name = "Orb", Size = NumberSequence.new(2.4, 0.8), Rate = 30, Lifetime = NumberRange.new(0.3), LockedToPart = true, color = colors(ARC1, ARC2), LightEmission = 0.5, LightInfluence = 0 }),
	take("V1-33", "Primary Arcs", { name = "Arcs", scale = 1.2, Rate = 20, LockedToPart = true, color = colors(ARC1), LightEmission = 0.6 }),
	rune({ name = "Runes", Size = NumberSequence.new(0.9, 0.3), Transparency = NumberSequence.new(0, 1), Rate = 10, Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Orientation = Enum.ParticleOrientation.FacingCamera, RotSpeed = NumberRange.new(-200, 200), Brightness = 1.5 }),
	glitter({ name = "Glitter", Size = NumberSequence.new(0.7, 0.2), Rate = 25, Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180) }),
})
stage("Arcane", "Impact", nil, { point("Burst", nil, {
	rune({ name = "Rune", count = 1, Size = NumberSequence.new(2, 7), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.4), Orientation = Enum.ParticleOrientation.FacingCamera, Speed = NumberRange.new(0), RotSpeed = NumberRange.new(300) }),
	halo({ name = "Ring", count = 1, Size = NumberSequence.new(1, 7.5), Transparency = NumberSequence.new(0, 1), Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.35), Orientation = Enum.ParticleOrientation.FacingCamera, color = colors(ARC1), LightEmission = 0.4, Brightness = 1.5 }),
	take("V1-58", "Fire", { name = "Puff", count = 6, Size = NumberSequence.new(3, 0), Speed = NumberRange.new(3, 6), Lifetime = NumberRange.new(0.3, 0.5), color = colors(RUNE1, RUNE2) }),
	glitter({ name = "Glitter", count = 14, Size = NumberSequence.new(0.8, 0.2), Speed = NumberRange.new(6, 12), Drag = 3, SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.4, 0.7) }),
}) })
-- a magic circle flashing up, arcs whirling and power motes thrown out
stage("Arcane", "Burst", nil, { point("Circle", Vector3.new(0, 1.5, 0), {
	underlay({ name = "Underlay", count = 1, Size = NumberSequence.new(6, 14), Transparency = seq(0, 0.4, 0.6, 0.55, 1, 1), Lifetime = NumberRange.new(0.55), ZOffset = -0.5 }),
	rune({ name = "Rune", count = 1, Size = NumberSequence.new(6, 16), Transparency = seq(0, 0, 0.6, 0.2, 1, 1), Lifetime = NumberRange.new(0.55), Orientation = Enum.ParticleOrientation.FacingCamera, Speed = NumberRange.new(0), RotSpeed = NumberRange.new(240), Brightness = 2 }),
	halo({ name = "Ring", count = 1, Size = NumberSequence.new(4, 20), Transparency = NumberSequence.new(0, 1), Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.45), Orientation = Enum.ParticleOrientation.FacingCamera, color = colors(ARC1), LightEmission = 0.4, Brightness = 1.5 }),
	take("V2-82", 1, { name = "Flash", count = 2, Size = NumberSequence.new(6, 12), Lifetime = NumberRange.new(0.3), color = colors(ARC1, ARC2), LightEmission = 0.5 }),
	take("V1-33", "Primary Arcs", { name = "Arcs", count = 6, scale = 4, Lifetime = NumberRange.new(0.5), color = colors(ARC1), LightEmission = 0.6 }),
	glitter({ name = "Motes", count = 40, Size = NumberSequence.new(1.1, 0.3), Speed = NumberRange.new(10, 22), Drag = 2.5, Acceleration = Vector3.new(0, 3, 0), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.8, 1.3) }),
}) })
-- a turning rune circle on a magenta glow, a smaller one turning the other way inside it, a bold rim round both
stage("Arcane", "Ground", nil, { point("Rune", OVER, {
	underlay(flat({ name = "Underlay", count = 1, Size = NumberSequence.new(20), Transparency = seq(0, 0.45, 0.7, 0.55, 1, 1), Lifetime = NumberRange.new(0.9) })),
	rune(flat({ name = "Rune", count = 2, Size = NumberSequence.new(19), Transparency = seq(0, 0, 0.7, 0.15, 1, 1), Lifetime = NumberRange.new(0.9), Rotation = NumberRange.new(0), RotSpeed = NumberRange.new(120), Brightness = 2.5 })), -- two at once: its thin lines are faint added once to daylight
	rune(flat({ name = "Inner", count = 1, Size = NumberSequence.new(8), Transparency = seq(0, 0, 0.7, 0.15, 1, 1), Lifetime = NumberRange.new(0.9), RotSpeed = NumberRange.new(-220), Brightness = 2 })),
	take("V1-32", "Circle", flat({ name = "Rim", count = 1, Size = NumberSequence.new(20, 21), Transparency = seq(0, 0.1, 0.7, 0.25, 1, 1), Lifetime = NumberRange.new(0.9), color = colors(RUNE1, RUNE2), Brightness = 1 })),
}) })
-- rune circles: the big one on the ground (its floor, still, so that the copies alive at once line up and add up) and
-- two smaller ones standing over it, facing the camera wherever it is (flat ones up there are seen edge-on) and turning
-- opposite ways; power motes rising
local arcaneCircle = function(size, spin, rate, standing) -- a rune circle on its own underlay, flat or facing the camera
	local function face(o)
		if standing then
			o.Orientation, o.Speed = Enum.ParticleOrientation.FacingCamera, NumberRange.new(0)
			return o
		end
		return flat(o)
	end
	-- a standing circle is seen against the pink floor, so its lines are pale and its underlay faint
	local glow = standing and seq(0, 1, 0.25, 0.8, 0.75, 0.8, 1, 1) or seq(0, 1, 0.25, 0.6, 0.75, 0.6, 1, 1)
	return underlay(face({ name = "Underlay", Rate = math.min(rate, 1.4), Size = NumberSequence.new(size), Transparency = glow, Lifetime = NumberRange.new(1.5), LockedToPart = true })),
		rune(face({ name = "Rune", Rate = rate, Size = NumberSequence.new(size), Transparency = seq(0, 1, 0.25, 0.15, 0.75, 0.15, 1, 1), Lifetime = NumberRange.new(1.5), Rotation = NumberRange.new(0), RotSpeed = NumberRange.new(spin), LockedToPart = true, Brightness = 2.5, color = standing and colors(Color3.fromRGB(255, 200, 240), ARC1) or nil }))
end
stage("Arcane", "Vortex", Vector3.new(22, 0.2, 22), {
	floored(point("Circle", Vector3.new(0, 0.15, 0), {
		take("V1-32", "Circle", flat({ name = "Rim", Rate = 1.4, Size = NumberSequence.new(23), Transparency = seq(0, 1, 0.25, 0.2, 0.75, 0.2, 1, 1), Lifetime = NumberRange.new(1.5), LockedToPart = true, color = colors(RUNE1, RUNE2), Brightness = 1 })),
		arcaneCircle(22, 0, 2.8), -- last in the list, so both its parts are taken
	})),
	-- one standing circle at a time (0.7 a second for 1.5 s lives), so a turning one does not overlap itself askew
	point("Low", Vector3.new(0, 4, 0), { arcaneCircle(8, -120, 0.7, true) }),
	point("High", Vector3.new(0, 8.5, 0), { arcaneCircle(5, 180, 0.7, true) }),
	point("Core", Vector3.new(0, 4, 0), {
		take("V2-82", 1, { name = "Glow", Rate = 10, Size = NumberSequence.new(5, 2), Lifetime = NumberRange.new(0.5), color = colors(ARC1, ARC2), LightEmission = 0.5 }),
	}),
	floored(glitter({ name = "Motes", Rate = 40, Shape = Enum.ParticleEmitterShape.Disc, Size = NumberSequence.new(0.9, 0.2), Speed = NumberRange.new(2, 5), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(10, 10), Acceleration = Vector3.new(0, 2, 0), Lifetime = NumberRange.new(1.5, 2.2) })),
})
-- an arcane pillar: a shaft of magenta light with a bright core slams down, a rune circle turns at its foot and power
-- motes stream up it
stage("Arcane", "Strike", nil, {
	point("Sky", Vector3.new(0, 16, 0), {
		take("V1-36", "middleBeams", { name = "Ray", count = 2, Size = NumberSequence.new(8), Squash = NumberSequence.new(0), Speed = NumberRange.new(80), Lifetime = NumberRange.new(LAND), EmissionDirection = DOWN, Drag = 0, LockedToPart = false, Shape = Enum.ParticleEmitterShape.Box, Transparency = NumberSequence.new(0.1), color = colors(ARC1, ARC2), LightEmission = 0.5, Brightness = 2 }),
	}),
	point("Pillar", Vector3.new(0, 9, 0), {
		take("V1-36", "LowerBeams", { name = "Pillar", count = 1, delay = 0.1, Size = NumberSequence.new(18), Squash = NumberSequence.new(0), Speed = NumberRange.new(0.01), EmissionDirection = DOWN, Drag = 0, Lifetime = NumberRange.new(0.5), Transparency = NumberSequence.new(0.1, 1), LockedToPart = true, color = colors(ARC1, ARC2), LightEmission = 0.5, Brightness = 1.5 }),
		take("V1-36", "middleBeams", { name = "Core", count = 1, delay = 0.1, Size = NumberSequence.new(18), Squash = NumberSequence.new(0), Speed = NumberRange.new(0.01), EmissionDirection = DOWN, Drag = 0, Lifetime = NumberRange.new(0.4), Transparency = NumberSequence.new(0, 1), LockedToPart = true, color = colors(Color3.fromRGB(255, 215, 245)), LightEmission = 0.6, Brightness = 1.5 }),
	}),
	point("Landing", nil, {
		underlay(flat({ name = "Underlay", count = 1, delay = LAND, Size = NumberSequence.new(5, 9), Transparency = NumberSequence.new(0.45, 1), Lifetime = NumberRange.new(0.5) })),
		rune(flat({ name = "Rune", count = 1, delay = LAND, Size = NumberSequence.new(4, 9), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.5), RotSpeed = NumberRange.new(300), Brightness = 2 })),
		take("V2-82", 1, { name = "Flash", count = 1, delay = LAND, Size = NumberSequence.new(3, 6), Lifetime = NumberRange.new(0.25), color = colors(ARC1, ARC2), LightEmission = 0.5 }),
		glitter({ name = "Motes", count = 14, delay = LAND, Size = NumberSequence.new(0.9, 0.2), Speed = NumberRange.new(8, 16), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(15, 15), Drag = 2, Lifetime = NumberRange.new(0.5, 0.9) }),
	}),
})
-- an arcane laser: a thin bright core (one lens of V1-36's beams stretched over the whole beam, so it fits any length)
-- in a pink glow, glitter and tiny runes peeling off it, a rune burst at its end
beamStage("Arcane",
	beamBody("V1-36", "LowerBeams", { width = 3, speed = 0, length = 1, TextureMode = Enum.TextureMode.Stretch, light = 0.5, Brightness = 2.5, color = colors(Color3.fromRGB(255, 225, 245), ARC1), ZOffset = 1 }),
	{
		take("V1-33", "Primary Arcs", { name = "Arcs", scale = 1.4, Rate = 25, color = colors(ARC1), LightEmission = 0.6 }),
		take("V1-33", "Secondary Arcs", { name = "Arcs2", scale = 1.4, Rate = 25, color = colors(ARC2), LightEmission = 0.6 }),
		take("V2-82", 1, { name = "Glow", Size = NumberSequence.new(2.4, 0.6), Rate = 30, Lifetime = NumberRange.new(0.3), color = colors(ARC1, ARC2), LightEmission = 0.5 }),
	},
	{
		take("V2-82", 1, { name = "Glow", Size = NumberSequence.new(3.6), Transparency = NumberSequence.new(0.5, 1), Rate = 80, Lifetime = NumberRange.new(0.15, 0.25), color = colors(ARC1, ARC2), LightEmission = 0.4 }),
		glitter({ name = "Glitter", Size = NumberSequence.new(0.8, 0.2), Rate = 50, Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180) }),
		rune({ name = "Runes", Size = NumberSequence.new(1.2, 0.4), Transparency = NumberSequence.new(0, 1), Rate = 12, Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(1, 2), SpreadAngle = Vector2.new(180, 180), Orientation = Enum.ParticleOrientation.FacingCamera, RotSpeed = NumberRange.new(-200, 200), Brightness = 1.5 }),
	},
	{ point("Burst", nil, {
		take("V1-58", "Fire", { name = "Puff", Rate = 20, Size = NumberSequence.new(3, 0), Speed = NumberRange.new(3, 6), Lifetime = NumberRange.new(0.3, 0.5), color = colors(RUNE1, RUNE2) }),
		rune({ name = "Rune", Rate = 4, Size = NumberSequence.new(3, 5), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.4), Orientation = Enum.ParticleOrientation.FacingCamera, Speed = NumberRange.new(0), RotSpeed = NumberRange.new(300) }),
		glitter({ name = "Glitter", Rate = 40, Size = NumberSequence.new(0.8, 0.2), Speed = NumberRange.new(6, 10), EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(70, 70), Lifetime = NumberRange.new(0.3, 0.5) }),
	}) })
-- a wall of runes: rune circles and rings stood upright on the wall (facing the way it rolls), glitter in its wake
stage("Arcane", "Wave", Vector3.new(12, 4.5, 0.8), {
	rune({ name = "Runes", Rate = 10, Size = NumberSequence.new(3.5, 4.5), Transparency = seq(0, 1, 0.2, 0, 0.7, 0.15, 1, 1), Lifetime = NumberRange.new(0.5, 0.7), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(0.01), SpreadAngle = Vector2.zero, RotSpeed = NumberRange.new(-200, 200), LockedToPart = true }),
	halo({ name = "Rings", Rate = 8, Size = NumberSequence.new(4, 5), Transparency = seq(0, 1, 0.2, 0.15, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.5, 0.7), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(0.01), SpreadAngle = Vector2.zero, LockedToPart = true, color = colors(ARC1), LightEmission = 0.4, Brightness = 1.5 }),
	take("V2-82", 1, { name = "Glow", Rate = 30, Size = NumberSequence.new(3), Lifetime = NumberRange.new(0.3), LockedToPart = true, color = colors(ARC1, ARC2), LightEmission = 0.4 }),
	glitter({ name = "Glitter", Rate = 60, Size = NumberSequence.new(0.9, 0.2), Speed = NumberRange.new(1, 3), Lifetime = NumberRange.new(0.6, 1) }),
}, { Wall = 0.9 })

-- Wind: white gusts with mint edges: swooshes, speed streaks and thin arcs whirling. A gust swirl, a whirling ball of
-- wind, a gust of streaks, a ring of streaks round a white flash, a swirl glyph, a tornado over a dust swirl, a
-- downdraft, a gale stream, a crescent of wind. Its sprites all have their own alpha, so white and mint hold at a low
-- LightEmission by day; it is motion lines and swirls, where Light is gold glows and rays and Frost blue glints.
local GALE1, GALE2 = Color3.fromRGB(245, 255, 250), Color3.fromRGB(150, 235, 190)
local GALE = colors(GALE1, GALE2)
local swoosh = sprite("V1-73", 1, GALE, 0.3) -- a ring of wind with a tail
local gusts = sprite("V1-74", "FWOOSH", GALE, 0.3) -- speed streaks, drawn along their flight
local whirl = sprite("V2-97", "Arcs", GALE, 0.3) -- thin arcs, each in a plane of its own
local crescent = sprite("V1-19", "Wave1", GALE, 0.3, 1.5) -- a crescent (the pack draws it at Brightness 10)
local spiral = sprite("V1-39", "Vortex", GALE, 0.3) -- a soft swirl ring
local streaks = sprite("V1-30", "Hit", GALE, 0.3) -- streaks bursting out of a point
local haze = sprite("V1-90", "SMOKE", colors(Color3.fromRGB(240, 248, 244), Color3.fromRGB(205, 228, 215)), 0) -- pale dust
local DISC, OUT, IN = Enum.ParticleEmitterShape.Disc, Enum.ParticleEmitterShapeInOut.Outward, Enum.ParticleEmitterShapeInOut.Inward
local UPWARD = Enum.NormalId.Top
stage("Wind", "Cast", nil, { point("Gust", nil, {
	swoosh({ name = "Swirl", count = 2, Size = NumberSequence.new(0.5, 3.5), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.3), RotSpeed = NumberRange.new(-400), ZOffset = 1 }),
	whirl({ name = "Arcs", count = 6, Size = NumberSequence.new(1.2, 2.6), Lifetime = NumberRange.new(0.3) }),
	gusts({ name = "Streaks", count = 8, Size = NumberSequence.new(0.8), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.15, 0.25) }),
	haze({ name = "Puff", count = 2, Size = NumberSequence.new(1, 2.5), Transparency = NumberSequence.new(0.5, 1), Speed = NumberRange.new(1, 2), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.4, 0.6) }),
}) })
-- a whirling ball of wind: arcs whirl round the bolt in every plane inside a swirl; arcs and mist are left behind
stage("Wind", "Bolt", CORE, {
	whirl({ name = "Whirl", Size = NumberSequence.new(2.6, 3.2), Transparency = seq(0, 0.6, 0.25, 0, 0.75, 0.2, 1, 1), Rate = 60, Lifetime = NumberRange.new(0.22), LockedToPart = true, LightEmission = 0.5 }),
	swoosh({ name = "Swirl", Size = NumberSequence.new(3.4), Transparency = seq(0, 0.2, 0.6, 0.4, 1, 1), Rate = 10, Lifetime = NumberRange.new(0.25), RotSpeed = NumberRange.new(-500), LockedToPart = true }),
	whirl({ name = "Trail", Size = NumberSequence.new(1.2, 0.5), Transparency = NumberSequence.new(0.2, 1), Rate = 25, Lifetime = NumberRange.new(0.3) }),
	haze({ name = "Mist", Size = NumberSequence.new(0.8, 2), Transparency = NumberSequence.new(0.65, 1), Rate = 10, Lifetime = NumberRange.new(0.4, 0.5), Speed = NumberRange.new(0.3, 1), SpreadAngle = Vector2.new(180, 180), Drag = 0 }),
})
stage("Wind", "Impact", nil, { point("Gust", nil, {
	streaks({ name = "Streaks", count = 1, Size = NumberSequence.new(1, 7), Transparency = seq(0, 0, 0.5, 0.2, 1, 1), Lifetime = NumberRange.new(0.3), Rotation = NumberRange.new(0, 360), ZOffset = 1 }),
	swoosh({ name = "Swirl", count = 1, Size = NumberSequence.new(1, 5.5), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.3), RotSpeed = NumberRange.new(-400) }),
	gusts({ name = "Gusts", count = 12, Size = NumberSequence.new(1.2), Speed = NumberRange.new(14, 22), SpreadAngle = Vector2.new(180, 180), Drag = 4, Lifetime = NumberRange.new(0.2, 0.3) }),
	whirl({ name = "Arcs", count = 4, Size = NumberSequence.new(2, 4), Lifetime = NumberRange.new(0.3) }),
}) })
-- a ring of wind: streaks and dust fly out along the ground from a white flash, a shock ring and a ring of streaks run
-- over the ground, arcs whirl at the heart
stage("Wind", "Burst", Vector3.new(2, 0.2, 2), {
	gusts({ name = "Ring", count = 40, Size = NumberSequence.new(1.8, 1.2), Shape = DISC, ShapeInOut = OUT, EmissionDirection = UPWARD, Speed = NumberRange.new(40, 55), Drag = 3, Lifetime = NumberRange.new(0.3, 0.4) }),
	haze({ name = "Dust", count = 12, Shape = DISC, ShapeInOut = OUT, EmissionDirection = UPWARD, Size = NumberSequence.new(2, 5), Transparency = NumberSequence.new(0.45, 1), Speed = NumberRange.new(16, 24), Drag = 3, Lifetime = NumberRange.new(0.6, 0.9) }),
	point("Flash", Vector3.new(0, 1.5, 0), {
		shine({ name = "Flash", count = 1, Size = NumberSequence.new(3, 10), Transparency = NumberSequence.new(0.15, 1), Lifetime = NumberRange.new(0.25), color = colors(GALE1), LightEmission = 0.5, LightInfluence = 0 }),
		whirl({ name = "Arcs", count = 10, Size = NumberSequence.new(4, 8), Lifetime = NumberRange.new(0.4) }),
		swoosh({ name = "Swirl", count = 2, Size = NumberSequence.new(3, 12), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.4), RotSpeed = NumberRange.new(-300) }),
	}),
	point("Ground", Vector3.new(0, -0.6, 0), {
		halo(flat({ name = "Shock", count = 1, Size = NumberSequence.new(3, 22), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.4), color = colors(GALE1), LightEmission = 0.3, LightInfluence = 0, Brightness = 1.5 })),
		take("V2-170", 1, flat({ name = "Streaks", count = 1, Size = NumberSequence.new(4, 21), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.4), color = GALE, LightEmission = 0.3, LightInfluence = 0 })),
	}),
})
-- a swirl glyph: three crescents of a spiral turning together round a soft swirl, in a thin white ring
local glyph = {}
for i, size in { 19, 14, 9 } do
	table.insert(glyph, crescent(flat({ name = "Arc" .. i, count = 1, Size = NumberSequence.new(size), Transparency = seq(0, 0.1, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.8), Rotation = NumberRange.new(i * 120), RotSpeed = NumberRange.new(-150), Brightness = 1.5 })))
end
table.insert(glyph, spiral(flat({ name = "Swirl", count = 1, Size = NumberSequence.new(6, 7), Transparency = seq(0, 0.2, 0.7, 0.4, 1, 1), Lifetime = NumberRange.new(0.8), RotSpeed = NumberRange.new(-250) })))
table.insert(glyph, halo(flat({ name = "Ring", count = 1, Size = NumberSequence.new(19.5, 20.5), Transparency = seq(0, 0.2, 0.7, 0.4, 1, 1), Lifetime = NumberRange.new(0.8), color = colors(GALE1), LightEmission = 0.3, LightInfluence = 0, Brightness = 1.5 })))
stage("Wind", "Ground", nil, { point("Glyph", OVER, glyph) })
-- a tornado: soft swirls and crescents spinning flat in a funnel that widens upward, streaks and arcs rising through
-- it, dust at its foot; its floor a dust swirl: pale dust drifting low, a swirl turning on the ground, grit drawn in
local tornado = {}
for i, ring in { { 1, 4 }, { 3, 6 }, { 5.5, 8 }, { 8, 10.5 }, { 11, 13 }, { 14, 15.5 } } do
	table.insert(tornado, point("Funnel" .. i, Vector3.new(0, ring[1], 0), {
		spiral(flat({ name = "Spin", Rate = 5, Size = NumberSequence.new(ring[2] * 0.85, ring[2]), Transparency = seq(0, 1, 0.3, 0.3, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.5), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-500) })),
		crescent(flat({ name = "Arc", Rate = 4, Size = NumberSequence.new(ring[2]), Transparency = seq(0, 1, 0.3, 0.4, 0.7, 0.4, 1, 1), Lifetime = NumberRange.new(0.4), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-600) })),
	}))
end
table.insert(tornado, point("Updraft", Vector3.new(0, 0.5, 0), {
	gusts({ name = "Streaks", Rate = 40, Size = NumberSequence.new(1.6), Speed = NumberRange.new(16, 22), EmissionDirection = UPWARD, SpreadAngle = Vector2.new(22, 22), Lifetime = NumberRange.new(0.6, 0.8) }),
	whirl({ name = "Arcs", Rate = 20, Size = NumberSequence.new(3, 5), Speed = NumberRange.new(8, 14), EmissionDirection = UPWARD, SpreadAngle = Vector2.new(20, 20), Lifetime = NumberRange.new(0.6, 0.9) }),
	haze({ name = "Foot", Rate = 14, Size = NumberSequence.new(3, 6), Transparency = seq(0, 1, 0.3, 0.5, 1, 1), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, 2, 0), Lifetime = NumberRange.new(1.2, 1.8) }),
	haze({ name = "Column", Rate = 16, Size = NumberSequence.new(3, 10), Transparency = seq(0, 1, 0.2, 0.55, 0.8, 0.65, 1, 1), Speed = NumberRange.new(7, 10), EmissionDirection = UPWARD, SpreadAngle = Vector2.new(12, 12), Drag = 0, Lifetime = NumberRange.new(1.6, 2), RotSpeed = NumberRange.new(-90, 90) }),
}))
table.insert(tornado, floored(haze({ name = "Dust", Rate = 16, Shape = DISC, EmissionDirection = UPWARD, Size = NumberSequence.new(4, 7), Transparency = seq(0, 1, 0.3, 0.55, 1, 1), Speed = NumberRange.new(0.5, 1), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, 0.3, 0), Drag = 1, Lifetime = NumberRange.new(2, 3) })))
table.insert(tornado, floored(point("Swirl", Vector3.new(0, 0.15, 0), {
	spiral(flat({ name = "Swirl", Rate = 1.2, Size = NumberSequence.new(22), Transparency = seq(0, 1, 0.3, 0.5, 0.7, 0.5, 1, 1), Lifetime = NumberRange.new(1.6), RotSpeed = NumberRange.new(-120) })),
	crescent(flat({ name = "Arcs", Rate = 2, Size = NumberSequence.new(16, 18), Transparency = seq(0, 1, 0.3, 0.4, 0.7, 0.4, 1, 1), Lifetime = NumberRange.new(1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200) })),
})))
table.insert(tornado, floored(take("V1-43", "SPECKS", { name = "Grit", Rate = 30, Shape = DISC, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = IN, EmissionDirection = UPWARD, Size = NumberSequence.new(0.3, 0.1), Speed = NumberRange.new(7), Drag = 0, Acceleration = Vector3.zero, Lifetime = NumberRange.new(1.4), color = colors(Color3.fromRGB(225, 240, 230)), LightEmission = 0.3, LightInfluence = 0 })))
stage("Wind", "Vortex", Vector3.new(22, 0.2, 22), tornado)
-- a downdraft: a bundle of streaks and a ring of wind slam down onto the point, and a gust bursts out over the ground
stage("Wind", "Strike", nil, {
	point("Sky", Vector3.new(0, 12, 0), {
		gusts({ name = "Downdraft", count = 10, Size = NumberSequence.new(2.4), Speed = NumberRange.new(55, 65), Lifetime = NumberRange.new(LAND), EmissionDirection = DOWN, SpreadAngle = Vector2.new(6, 6), Drag = 0, Acceleration = Vector3.zero }),
		halo({ name = "Ring", count = 1, Size = NumberSequence.new(6, 3), Transparency = NumberSequence.new(0.2), Lifetime = NumberRange.new(LAND), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = DOWN, Speed = NumberRange.new(60), SpreadAngle = Vector2.zero, color = colors(GALE1), LightEmission = 0.3, LightInfluence = 0, Brightness = 1.5 }),
	}),
	point("Slam", Vector3.new(0, 0.4, 0), {
		halo(flat({ name = "Shock", count = 1, delay = LAND, Size = NumberSequence.new(1, 10), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.35), color = colors(GALE1), LightEmission = 0.3, LightInfluence = 0, Brightness = 1.5 })),
		take("V2-170", 1, flat({ name = "Streaks", count = 1, delay = LAND, Size = NumberSequence.new(2, 10), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.35), color = GALE, LightEmission = 0.3, LightInfluence = 0 })),
		haze({ name = "Dust", count = 6, delay = LAND, Size = NumberSequence.new(1.5, 4), Transparency = NumberSequence.new(0.4, 1), Speed = NumberRange.new(8, 14), SpreadAngle = Vector2.new(80, 80), Drag = 4, Lifetime = NumberRange.new(0.5, 0.8) }),
	}),
	point("Gust", Vector3.new(0, 1.5, 0), {
		swoosh({ name = "Swirl", count = 1, delay = LAND, Size = NumberSequence.new(2, 7), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.3), RotSpeed = NumberRange.new(-400) }),
	}),
})
-- a gale stream: a faint tube of air (no texture: any repeat along it reads as beads or rungs) that streaks race along
-- and arcs whirl round, a swirl at the wand and a gust bursting at the end
beamStage("Wind",
	beamBody("V1-74", "FWOOSH", { width = 3, texture = "", light = 0.4, color = GALE, Transparency = NumberSequence.new(0.5), ZOffset = -1 }),
	{
		whirl({ name = "Arcs", Size = NumberSequence.new(2.4, 3.2), Rate = 40, Lifetime = NumberRange.new(0.25), LockedToPart = true }),
		swoosh({ name = "Swirl", Size = NumberSequence.new(3.2), Transparency = seq(0, 0.3, 0.6, 0.5, 1, 1), Rate = 10, Lifetime = NumberRange.new(0.25), RotSpeed = NumberRange.new(-500), LockedToPart = true }),
	},
	{
		gusts({ name = "Streaks", Size = NumberSequence.new(1.6), Rate = 80, Speed = NumberRange.new(30, 45), EmissionDirection = Enum.NormalId.Front, Lifetime = NumberRange.new(0.25, 0.35) }),
		take("V1-74", "LINES", { name = "Lines", Size = NumberSequence.new(0.45, 0.15), Rate = 160, Speed = NumberRange.new(45, 60), EmissionDirection = Enum.NormalId.Front, Drag = 0, Lifetime = NumberRange.new(0.2, 0.3), color = colors(GALE1), LightEmission = 0.5, LightInfluence = 0, ZOffset = 1 }),
		whirl({ name = "Arcs", Size = NumberSequence.new(2, 3), Rate = 50, Lifetime = NumberRange.new(0.3) }),
		haze({ name = "Mist", Size = NumberSequence.new(2, 4), Transparency = NumberSequence.new(0.7, 1), Rate = 20, Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.5, 0.7) }),
	},
	{ point("Gust", nil, {
		streaks({ name = "Streaks", Rate = 8, Size = NumberSequence.new(2, 6), Transparency = seq(0, 0, 0.5, 0.2, 1, 1), Lifetime = NumberRange.new(0.3), Rotation = NumberRange.new(0, 360) }),
		gusts({ name = "Gusts", Rate = 40, Size = NumberSequence.new(1.4), Speed = NumberRange.new(12, 20), EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(70, 70), Drag = 3, Lifetime = NumberRange.new(0.2, 0.3) }),
		swoosh({ name = "Swirl", Rate = 6, Size = NumberSequence.new(2, 5), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.3), RotSpeed = NumberRange.new(-400) }),
	}) })
-- a crescent of wind: crescents lying flat ride the wall low over the ground, bulging the way it rolls (the wall itself
-- unseen), streaks rushing forward through them, arcs whirling, dust swept up behind
local BULGE = -90 -- the crescent's turn on the wall that bulges it forward
stage("Wind", "Wave", Vector3.new(12, 4.5, 0.8), {
	point("Low", Vector3.new(0, -1.5, 0), {
		crescent(flat({ name = "Crescent", Rate = 14, Size = NumberSequence.new(13, 14), Transparency = seq(0, 1, 0.2, 0.1, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.3), Rotation = NumberRange.new(BULGE), RotSpeed = NumberRange.new(0), LockedToPart = true, Brightness = 1.5 })),
	}),
	point("High", Vector3.new(0, 0.5, 0), {
		crescent(flat({ name = "Crescent", Rate = 10, Size = NumberSequence.new(10, 11), Transparency = seq(0, 1, 0.2, 0.2, 0.7, 0.4, 1, 1), Lifetime = NumberRange.new(0.3), Rotation = NumberRange.new(BULGE), RotSpeed = NumberRange.new(0), LockedToPart = true })),
	}),
	gusts({ name = "Streaks", Rate = 70, Size = NumberSequence.new(1.6), Speed = NumberRange.new(15, 25), EmissionDirection = Enum.NormalId.Front, Lifetime = NumberRange.new(0.2, 0.3), LockedToPart = true }),
	whirl({ name = "Arcs", Rate = 25, Size = NumberSequence.new(2.5, 4), Lifetime = NumberRange.new(0.3), LockedToPart = true }),
	haze({ name = "Dust", Rate = 25, Size = NumberSequence.new(2.5, 5), Transparency = NumberSequence.new(0.55, 1), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(60, 60), Lifetime = NumberRange.new(0.8, 1.2) }),
}, { Wall = 1 })

-- Water: blue and teal water with pale foam: a splash of droplets, a water orb trailing droplets, splashes, a dome of
-- water, a ripple rune, a whirlpool, a pouring column, a jet, a tidal wall. Its sprites have their own alpha, so blue
-- and teal hold at a low LightEmission by day; it splashes and drips (its droplets fall), where Frost glints and
-- shatters, and it is teal-blue water, where Siphon's mana is a deep royal blue wisp. The orb and the dome are shapes
-- the script builds: no pack piece is a body of water.
local WATER1, WATER2, FOAM = Color3.fromRGB(60, 140, 235), Color3.fromRGB(60, 215, 205), Color3.fromRGB(205, 245, 245)
local droplets = sprite("V1-92", "MAIN SPRAY", colors(FOAM, WATER1), 0.2) -- droplets, drawn along their flight
local spray = sprite("V1-92", "WATER SPRAY", colors(WATER2, WATER1), 0.2) -- a cloud of fine spray
local splash = sprite("V1-73", 4, colors(FOAM, WATER2), 0.3) -- a splash bursting out
local ripple = sprite("V1-94", "RIPPLE", colors(WATER2, WATER1), 0.3) -- a thin ripple ring
local ripples = sprite("V1-19", "Ground Radial Effect", colors(WATER2, WATER1), 0.3) -- rings within rings
local eddy = sprite("V1-39", "Vortex", colors(WATER2, WATER1), 0.3) -- a soft swirl ring
local WATERY = Enum.Material.Glass
stage("Water", "Cast", nil, { point("Splash", nil, {
	splash({ name = "Splash", count = 1, Size = NumberSequence.new(1, 4), Transparency = seq(0, 0, 0.6, 0.3, 1, 1), Lifetime = NumberRange.new(0.3), ZOffset = 1 }),
	droplets({ name = "Droplets", count = 14, Size = NumberSequence.new(0.55, 0.3), Speed = NumberRange.new(7, 13), SpreadAngle = Vector2.new(55, 55), Acceleration = Vector3.new(0, -35, 0), Drag = 1, Lifetime = NumberRange.new(0.35, 0.55) }),
	spray({ name = "Spray", count = 3, Size = NumberSequence.new(1, 2.4), Transparency = NumberSequence.new(0.3, 1), Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -6, 0), Lifetime = NumberRange.new(0.4, 0.6) }),
	ripple({ name = "Ring", count = 1, Size = NumberSequence.new(0.5, 3.5), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.3), Orientation = Enum.ParticleOrientation.FacingCamera, Speed = NumberRange.new(0), Brightness = 1.5 }),
}) })
-- a water orb: a ball of water rides the bolt over the pale ball inside it (a mesh, set on the bolt each frame, so it
-- keeps up with the bolt where particles lag), ringed by a ripple, droplets and spray falling away behind it
stage("Water", "Bolt", CORE, {
	shape(Enum.MeshType.Sphere, "Orb", Vector3.one * 1.8, WATER1, WATERY, 0.3, { Life = 0 }),
	point("Rim", nil, {
		ripple({ name = "Rim", Size = NumberSequence.new(2.2), Transparency = seq(0, 1, 0.3, 0.3, 1, 1), Rate = 10, Lifetime = NumberRange.new(0.3), Orientation = Enum.ParticleOrientation.FacingCamera, Speed = NumberRange.new(0), LockedToPart = true, ZOffset = 0.5 }),
	}),
	droplets({ name = "Droplets", Size = NumberSequence.new(0.45, 0.25), Rate = 30, Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -25, 0), Drag = 0, Lifetime = NumberRange.new(0.35, 0.5) }),
	spray({ name = "Spray", Size = NumberSequence.new(0.8, 1.8), Transparency = NumberSequence.new(0.4, 1), Rate = 14, Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -4, 0), Lifetime = NumberRange.new(0.35, 0.5) }),
})
stage("Water", "Impact", nil, { point("Splash", nil, {
	splash({ name = "Splash", count = 1, Size = NumberSequence.new(1.5, 6.5), Transparency = seq(0, 0, 0.6, 0.3, 1, 1), Lifetime = NumberRange.new(0.35), ZOffset = 1 }),
	droplets({ name = "Droplets", count = 18, Size = NumberSequence.new(0.7, 0.35), Speed = NumberRange.new(10, 18), SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -40, 0), Drag = 1, Lifetime = NumberRange.new(0.4, 0.7) }),
	spray({ name = "Spray", count = 4, Size = NumberSequence.new(1.5, 3.5), Transparency = NumberSequence.new(0.3, 1), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(180, 180), Drag = 2, Acceleration = Vector3.new(0, -8, 0), Lifetime = NumberRange.new(0.4, 0.6) }),
	ripple({ name = "Ring", count = 1, Size = NumberSequence.new(1, 6), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.35), Orientation = Enum.ParticleOrientation.FacingCamera, Speed = NumberRange.new(0), Brightness = 1.5 }),
}) })
-- a splash dome: a dome of water (a sphere, its lower half under the ground) swells and fades, splashes and spray burst
-- off it, droplets are thrown high and fall back, ripples run out over the ground
stage("Water", "Burst", nil, {
	shape(Enum.MeshType.Sphere, "Dome", Vector3.new(7, 6, 7), WATER1, WATERY, 0.35, { Offset = Vector3.new(0, -1, 0), Life = 0.45, Grow = 2.7 }),
	point("Splash", Vector3.new(0, 1.5, 0), {
		splash({ name = "Splash", count = 2, Size = NumberSequence.new(6, 16), Transparency = seq(0, 0, 0.6, 0.3, 1, 1), Lifetime = NumberRange.new(0.45), ZOffset = 1 }),
		droplets({ name = "Droplets", count = 40, Size = NumberSequence.new(1.4, 0.6), Speed = NumberRange.new(22, 38), SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -55, 0), Drag = 1, Lifetime = NumberRange.new(0.8, 1.2) }),
		spray({ name = "Spray", count = 12, Size = NumberSequence.new(4, 9), Transparency = seq(0, 0.2, 0.6, 0.5, 1, 1), Speed = NumberRange.new(8, 16), SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = Vector3.new(0, -6, 0), Lifetime = NumberRange.new(0.7, 1) }),
	}),
	point("Ripples", Vector3.new(0, -0.6, 0), {
		ripple(flat({ name = "Ripple1", count = 1, Size = NumberSequence.new(4, 22), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.6), Brightness = 1.5 })),
		ripple(flat({ name = "Ripple2", count = 1, delay = 0.15, Size = NumberSequence.new(2, 18), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.6), Brightness = 1.5 })),
		ripple(flat({ name = "Ripple3", count = 1, delay = 0.3, Size = NumberSequence.new(2, 14), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.6), Brightness = 1.5 })),
	}),
})
-- a ripple rune: rings in rings on a pool of blue inside a pale rim, ripples running out from the middle
stage("Water", "Ground", nil, { point("Rune", OVER, {
	ripple(flat({ name = "Ring1", count = 1, Size = NumberSequence.new(13, 14), Transparency = seq(0, 0.1, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.9), Brightness = 1.5 })),
	ripple(flat({ name = "Ring2", count = 1, Size = NumberSequence.new(7, 8), Transparency = seq(0, 0.1, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.9), Brightness = 1.5 })),
	shine(flat({ name = "Pool", count = 1, Size = NumberSequence.new(20), Transparency = seq(0, 0.6, 0.7, 0.7, 1, 1), Lifetime = NumberRange.new(0.9), color = colors(WATER1), LightEmission = 0.2, LightInfluence = 0 })),
	halo(flat({ name = "Rim", count = 1, Size = NumberSequence.new(19.5, 20.5), Transparency = seq(0, 0.1, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.9), color = colors(FOAM, WATER2), LightEmission = 0.3, LightInfluence = 0, Brightness = 1.5 })),
	ripple(flat({ name = "Ripple1", count = 1, Size = NumberSequence.new(2, 18), Transparency = NumberSequence.new(0.1, 1), Lifetime = NumberRange.new(0.8) })),
	ripple(flat({ name = "Ripple2", count = 1, delay = 0.25, Size = NumberSequence.new(2, 18), Transparency = NumberSequence.new(0.1, 1), Lifetime = NumberRange.new(0.65) })),
}) })
-- a whirlpool: a pool of deep blue water, spirals of foam and soft swirls spinning faster towards a dark eye, foam
-- drawn in from the rim (all its floor), spray rising from the middle and droplets thrown off
stage("Water", "Vortex", Vector3.new(22, 0.2, 22), {
	floored(point("Pool", Vector3.new(0, 0.15, 0), {
		shine(flat({ name = "Water", Rate = 2, Size = NumberSequence.new(23), Transparency = seq(0, 1, 0.25, 0.45, 0.75, 0.45, 1, 1), Lifetime = NumberRange.new(1.5), LockedToPart = true, color = colors(Color3.fromRGB(35, 105, 210)), LightEmission = 0.1, LightInfluence = 0 })),
		ripples(flat({ name = "Spiral", Rate = 1.4, Size = NumberSequence.new(21), Transparency = seq(0, 1, 0.3, 0.4, 0.7, 0.4, 1, 1), Lifetime = NumberRange.new(1.5), RotSpeed = NumberRange.new(-90), LockedToPart = true, color = colors(FOAM, WATER2) })),
		eddy(flat({ name = "Swirl", Rate = 2, Size = NumberSequence.new(18), Transparency = seq(0, 1, 0.25, 0.35, 0.75, 0.35, 1, 1), Lifetime = NumberRange.new(1.2), RotSpeed = NumberRange.new(-170), LockedToPart = true })),
		eddy(flat({ name = "Inner", Rate = 2.5, Size = NumberSequence.new(9), Transparency = seq(0, 1, 0.25, 0.3, 0.75, 0.3, 1, 1), Lifetime = NumberRange.new(1), RotSpeed = NumberRange.new(-320), LockedToPart = true })),
		shine(flat({ name = "Eye", Rate = 2, Size = NumberSequence.new(8, 3), Transparency = seq(0, 1, 0.3, 0.4, 1, 1), Lifetime = NumberRange.new(1), color = colors(Color3.fromRGB(20, 70, 170)), LightEmission = 0, LightInfluence = 0 })),
	})),
	floored(spray({ name = "Foam", Rate = 30, Shape = DISC, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = IN, EmissionDirection = UPWARD, Size = NumberSequence.new(1.5, 0.5), Transparency = NumberSequence.new(0.3, 1), Speed = NumberRange.new(8), Drag = 0, Acceleration = Vector3.zero, Lifetime = NumberRange.new(1.2), color = colors(FOAM) })),
	point("Spout", Vector3.new(0, 0.6, 0), {
		spray({ name = "Spout", Rate = 24, Size = NumberSequence.new(2, 5), Transparency = seq(0, 0.3, 0.7, 0.6, 1, 1), Speed = NumberRange.new(5, 9), SpreadAngle = Vector2.new(15, 15), Acceleration = Vector3.new(0, -5, 0), Lifetime = NumberRange.new(1, 1.4) }),
		droplets({ name = "Droplets", Rate = 40, Size = NumberSequence.new(0.8, 0.4), Speed = NumberRange.new(10, 16), SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0, -35, 0), Drag = 0, Lifetime = NumberRange.new(0.6, 0.9) }),
	}),
})
-- a column of water pours onto the point: soft blobs of water stretched tall (V1-95's rain, wide) fall in a stream from
-- 14 studs up for a quarter of a second, droplets streaking down with them, and it splashes where it lands
local pour = {}
for i = 0, 5 do
	table.insert(pour, take("V1-95", "RAIN", { name = "Water" .. i, count = 4, delay = i * 0.05, Size = NumberSequence.new(2), Squash = NumberSequence.new(2.5), Transparency = NumberSequence.new(0.35), Speed = NumberRange.new(65, 72), Lifetime = NumberRange.new(LAND), EmissionDirection = DOWN, SpreadAngle = Vector2.new(2, 2), Acceleration = Vector3.zero, color = colors(Color3.fromRGB(120, 190, 245), WATER1), LightEmission = 0.25, LightInfluence = 0 }))
	table.insert(pour, droplets({ name = "Streaks" .. i, count = 3, delay = i * 0.05, Size = NumberSequence.new(1.4), Speed = NumberRange.new(68, 75), Lifetime = NumberRange.new(LAND), EmissionDirection = DOWN, SpreadAngle = Vector2.new(4, 4), Acceleration = Vector3.zero, Drag = 0, color = colors(FOAM) }))
end
stage("Water", "Strike", nil, {
	point("Pour", Vector3.new(0, 14, 0), pour),
	point("Landing", Vector3.new(0, 1.2, 0), {
		splash({ name = "Splash", count = 1, delay = LAND, Size = NumberSequence.new(2, 7), Transparency = seq(0, 0, 0.6, 0.3, 1, 1), Lifetime = NumberRange.new(0.35), ZOffset = 1 }),
		droplets({ name = "Droplets", count = 16, delay = LAND, Size = NumberSequence.new(0.8, 0.4), Speed = NumberRange.new(10, 16), SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -40, 0), Drag = 1, Lifetime = NumberRange.new(0.4, 0.6) }),
		spray({ name = "Spray", count = 4, delay = LAND, Size = NumberSequence.new(2, 4), Transparency = NumberSequence.new(0.3, 1), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(180, 180), Drag = 2, Lifetime = NumberRange.new(0.4, 0.6) }),
	}),
	point("Ripple", Vector3.new(0, 0.3, 0), {
		ripple(flat({ name = "Ripple", count = 1, delay = LAND, Size = NumberSequence.new(1, 9), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.45), Brightness = 1.5 })),
	}),
})
-- a pressurised jet: a solid band of water (no texture: any repeat along it reads as beads or rungs), streaks of white
-- water racing down it, spray and droplets peeling off it; a swirl of water at the wand, a splash spraying back at the
-- end
beamStage("Water",
	beamBody("V1-92", "MAIN SPRAY", { width = 3, texture = "", light = 0.3, color = colors(WATER2, WATER1), Transparency = NumberSequence.new(0.45), ZOffset = -1 }),
	{
		ripple({ name = "Ring", Size = NumberSequence.new(2, 3), Transparency = NumberSequence.new(0.2, 1), Rate = 10, Lifetime = NumberRange.new(0.3), Orientation = Enum.ParticleOrientation.FacingCamera, Speed = NumberRange.new(0), LockedToPart = true }),
		spray({ name = "Spray", Size = NumberSequence.new(1, 2), Transparency = NumberSequence.new(0.3, 1), Rate = 20, Speed = NumberRange.new(1, 2), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.3, 0.4) }),
		droplets({ name = "Droplets", Size = NumberSequence.new(0.5, 0.3), Rate = 30, Speed = NumberRange.new(4, 8), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -30, 0), Lifetime = NumberRange.new(0.3, 0.5) }),
	},
	{
		spray({ name = "Mist", Size = NumberSequence.new(2.5, 4.5), Transparency = NumberSequence.new(0.15, 1), Rate = 90, Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -8, 0), Lifetime = NumberRange.new(0.3, 0.5), color = colors(FOAM, WATER2) }),
		droplets({ name = "Drips", Size = NumberSequence.new(0.5, 0.3), Rate = 80, Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -30, 0), Lifetime = NumberRange.new(0.4, 0.6) }),
		droplets({ name = "Streaks", Size = NumberSequence.new(2.4, 1.6), Rate = 160, Speed = NumberRange.new(40, 55), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.zero, Acceleration = Vector3.zero, Drag = 0, Lifetime = NumberRange.new(0.2, 0.3), ZOffset = 1, color = colors(FOAM), LightEmission = 0.4 }),
	},
	{ point("Splash", nil, {
		splash({ name = "Splash", Rate = 8, Size = NumberSequence.new(3, 6), Transparency = seq(0, 0, 0.6, 0.3, 1, 1), Lifetime = NumberRange.new(0.25) }),
		droplets({ name = "Droplets", Rate = 50, Size = NumberSequence.new(0.7, 0.4), Speed = NumberRange.new(10, 16), EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -30, 0), Lifetime = NumberRange.new(0.3, 0.5) }),
		spray({ name = "Spray", Rate = 15, Size = NumberSequence.new(2, 4), Transparency = NumberSequence.new(0.3, 1), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.3, 0.5) }),
	}) })
-- a tidal wall: the wall itself is water (`Wall` 0.45: the wall part, in Water's blue), spray sheeting down its face,
-- foam rolling forward over its crest and splashing, droplets thrown ahead and falling, ripples left on the ground in
-- its wake: its crest rolls over and falls, where Frost's wall of ice thrusts sharp spikes up
local wall = {
	spray({ name = "Sheet", Rate = 70, Size = NumberSequence.new(3, 4), Transparency = NumberSequence.new(0.3, 1), Speed = NumberRange.new(1.5, 3), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(15, 15), Lifetime = NumberRange.new(0.3, 0.45), LockedToPart = true }),
	droplets({ name = "Droplets", Rate = 50, Size = NumberSequence.new(0.6, 0.3), Speed = NumberRange.new(5, 9), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -30, 0), Lifetime = NumberRange.new(0.4, 0.6) }),
}
for i = -2, 2 do
	table.insert(wall, point("Crest" .. i + 3, Vector3.new(i * 2.6, 2.1, 0), {
		spray({ name = "Foam", Rate = 16, Size = NumberSequence.new(2.5, 4), Transparency = NumberSequence.new(0.05, 1), Speed = NumberRange.new(4, 7), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(25, 25), Acceleration = Vector3.new(0, -14, 0), Lifetime = NumberRange.new(0.4, 0.6), LockedToPart = true, color = colors(FOAM) }),
		splash({ name = "Break", Rate = 5, Size = NumberSequence.new(2.5, 4), Transparency = seq(0, 0.1, 0.6, 0.4, 1, 1), Lifetime = NumberRange.new(0.3), LockedToPart = true }),
	}))
	table.insert(wall, point("Wake" .. i + 3, Vector3.new(i * 2.6, -1.6, 0), {
		ripple(flat({ name = "Ripple", Rate = 3, Size = NumberSequence.new(2, 6), Transparency = NumberSequence.new(0.2, 1), Lifetime = NumberRange.new(0.6) })),
	}))
end
stage("Water", "Wave", Vector3.new(12, 4.5, 0.8), wall, { Wall = 0.45 })

-- Earth: brown rock and sandy dust, matte (no glow, where Fire is glowing orange flame) and sandy (where Shadow is
-- black smoke): dust and grit, a tumbling rock trailing dust, rock chips and a dust ring, spikes of rock erupting
-- round a burst, a cracked-earth rune, a sandstorm with rocks orbiting in it, a boulder smashing down, a stream of
-- sand, a rolling wall of rock spikes. No pack piece is a rock or a spike, so those are parts the script builds (rock()
-- and spike() below, of Rock, lit by the sun like the ground they come out of); the dust, grit and chips are the
-- packs' light smoke, spray and pebbles, unlit at LightEmission 0, in the palette's amber and brown greyed (unlit,
-- saturated browns read as orange by day).
local SAND, DUST = Color3.fromRGB(205, 183, 145), Color3.fromRGB(150, 128, 98)
local ROCK1, ROCK2, CRACK = Color3.fromRGB(116, 80, 46), Color3.fromRGB(150, 108, 64), Color3.fromRGB(82, 58, 36)
local CHIP1, CHIP2 = Color3.fromRGB(100, 84, 66), Color3.fromRGB(70, 58, 46)
local cloud = sprite("V1-90", "SMOKE", colors(SAND, DUST), 0) -- a billowing cloud of dust
local grit = sprite("V1-92", "WATER SPRAY", colors(SAND, DUST), 0) -- a spray of sand grains
local grains = sprite("V1-92", "MAIN SPRAY", colors(SAND, DUST), 0) -- grains of sand, drawn along their flight
local chips = sprite("V1-36", "Residues", colors(CHIP1, CHIP2), 0, 1) -- a chip of rock: a dark pebble
local STONE, BRICK, POINTED = Enum.Material.Rock, Enum.MeshType.Brick, Enum.MeshType.CornerWedge
local turns = Random.new(4) -- the turns and places of the rocks, spikes, thorns and leaves: the same every build
local function tumble()
	return CFrame.Angles(turns:NextNumber() * 6.28, turns:NextNumber() * 6.28, turns:NextNumber() * 6.28)
end
-- A rock `size` across at `offset`, added to `list`: a lumpy ellipsoid of rock and two chunks breaking its outline,
-- moving as one (they share `attrs`: Spin turns them together about the host's up axis, so a rock off the middle
-- orbits it). Its ellipsoid is 0.86 of `size` at its narrowest.
local function rock(list, name, size, offset, attrs)
	for i, piece in { { Enum.MeshType.Sphere, Vector3.new(1, 0.86, 0.94), Vector3.zero, ROCK1 }, { BRICK, Vector3.new(0.52, 0.44, 0.48), Vector3.new(0.3, 0.16, 0.08), ROCK2 }, { BRICK, Vector3.new(0.46, 0.4, 0.42), Vector3.new(-0.26, -0.18, -0.14), ROCK1 } } do
		local a = table.clone(attrs)
		a.Offset = offset + piece[3] * size
		table.insert(list, shape(piece[1], name .. i, piece[2] * size, piece[4], STONE, 0, a, tumble()))
	end
	return list
end
-- A spike of rock (or a thorn): a corner wedge, point up, `size` (width, height, depth), standing on `base` (the middle
-- of its foot), its top leaning `lean` radians away from the stage's middle.
local function spike(name, size, base, lean, color, material, attrs)
	local away = Vector3.new(base.X, 0, base.Z)
	local turn = (away.Magnitude > 0.01 and CFrame.lookAt(Vector3.zero, away) or CFrame.identity) * CFrame.Angles(-lean, 0, 0)
	local a = table.clone(attrs)
	a.Offset = base + turn.UpVector * size.Y / 2
	return shape(POINTED, name, size, color, material, 0, a, turn)
end
stage("Earth", "Cast", nil, { point("Dust", nil, {
	cloud({ name = "Puff", count = 6, Size = NumberSequence.new(0.8, 2.8), Transparency = seq(0, 0.2, 0.5, 0.5, 1, 1), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(180, 180), Drag = 4, Acceleration = Vector3.new(0, -1, 0), Lifetime = NumberRange.new(0.5, 0.8) }),
	chips({ name = "Grit", count = 10, Size = NumberSequence.new(0.3, 0.15), Speed = NumberRange.new(6, 10), SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = Vector3.new(0, -30, 0), Lifetime = NumberRange.new(0.4, 0.6), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), LockedToPart = false }),
	grit({ name = "Sand", count = 2, Size = NumberSequence.new(1, 2.5), Transparency = NumberSequence.new(0.3, 1), Speed = NumberRange.new(1, 2), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -6, 0), Lifetime = NumberRange.new(0.4, 0.5) }),
}) })
-- a tumbling rock: a lump of rock rides the bolt over the pale ball inside it (meshes, set on the bolt each frame, so
-- they keep up with it; 1.76 times k across at its narrowest, over an orb's 1.71), turning as it flies, dust and grit
-- falling away behind it
local tumbling = rock({}, "Rock", 2.05, Vector3.zero, { Life = 0, Spin = 260 })
table.insert(tumbling, cloud({ name = "Trail", Size = NumberSequence.new(1, 2.6), Transparency = seq(0, 0.3, 0.5, 0.55, 1, 1), Rate = 30, Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = Vector3.new(0, -1, 0) }))
table.insert(tumbling, chips({ name = "Grit", Size = NumberSequence.new(0.35, 0.2), Rate = 15, Lifetime = NumberRange.new(0.5, 0.7), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -25, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), LockedToPart = false }))
stage("Earth", "Bolt", CORE, tumbling)
-- rock chips thrown up and falling, a ring of dust rolling out, a puff and a dust shock ring
stage("Earth", "Impact", Vector3.new(1.5, 0.2, 1.5), {
	cloud({ name = "Ring", count = 10, Shape = DISC, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = OUT, EmissionDirection = UPWARD, Size = NumberSequence.new(1.5, 3.5), Transparency = seq(0, 0.25, 0.5, 0.5, 1, 1), Speed = NumberRange.new(10, 14), Drag = 5, Lifetime = NumberRange.new(0.5, 0.8) }),
	point("Chips", nil, {
		chips({ name = "Chips", count = 14, Size = NumberSequence.new(0.45, 0.25), Speed = NumberRange.new(10, 16), EmissionDirection = UPWARD, SpreadAngle = Vector2.new(70, 70), Drag = 1, Acceleration = Vector3.new(0, -40, 0), Lifetime = NumberRange.new(0.5, 0.7), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-400, 400), LockedToPart = false }),
		cloud({ name = "Puff", count = 3, Size = NumberSequence.new(1.5, 3.5), Transparency = seq(0, 0.2, 0.5, 0.5, 1, 1), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Drag = 3, Lifetime = NumberRange.new(0.5, 0.7) }),
		halo(flat({ name = "Shock", count = 1, Size = NumberSequence.new(1, 6), Transparency = NumberSequence.new(0.2, 1), Lifetime = NumberRange.new(0.3), color = colors(DUST), LightEmission = 0, LightInfluence = 0 })),
	}),
})
-- spikes of rock erupt round the burst from its crack ring (the Ground stage's), rocks and grit are flung up and fall
-- back, dust billows up and rolls out over the ground. The spikes stand at full height at once, in the burst's first
-- dust, and sink back into the ground over 0.8 s, opaque, so the ground hides them as they go (their feet are 2 studs
-- under the burst's middle, a stud underground: at k 0.5 they still stand on it)
local erupt = {}
for i = 1, 9 do
	local angle, r, h = i / 9 * math.pi * 2 + turns:NextNumber() * 0.3, i % 3 == 0 and 3 or 5.5 + turns:NextNumber() * 1.5, 5 + turns:NextNumber() * 2.5
	table.insert(erupt, spike("Spike" .. i, Vector3.new(1.7 + turns:NextNumber() * 0.6, h, 1.7 + turns:NextNumber() * 0.6), Vector3.new(math.cos(angle) * r, -2, math.sin(angle) * r), 0.25 + turns:NextNumber() * 0.2, i % 2 == 0 and ROCK2 or ROCK1, STONE, { Life = 0.8, Rise = -(h + 1), FadeTo = 0 }))
end
table.insert(erupt, cloud({ name = "Roll", count = 16, Shape = DISC, ShapeInOut = OUT, EmissionDirection = UPWARD, Size = NumberSequence.new(2, 5), Transparency = seq(0, 0.2, 0.5, 0.45, 1, 1), Speed = NumberRange.new(30, 40), Drag = 4, Lifetime = NumberRange.new(0.7, 1) }))
table.insert(erupt, point("Blast", nil, {
	chips({ name = "Rocks", count = 12, Size = NumberSequence.new(1.1, 0.7), Speed = NumberRange.new(20, 34), EmissionDirection = UPWARD, SpreadAngle = Vector2.new(50, 50), Drag = 0.5, Acceleration = Vector3.new(0, -55, 0), Lifetime = NumberRange.new(0.9, 1.2), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), LockedToPart = false }),
	chips({ name = "Grit", count = 24, Size = NumberSequence.new(0.4, 0.2), Speed = NumberRange.new(14, 26), EmissionDirection = UPWARD, SpreadAngle = Vector2.new(70, 70), Drag = 1, Acceleration = Vector3.new(0, -45, 0), Lifetime = NumberRange.new(0.6, 0.9), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-400, 400), LockedToPart = false }),
	cloud({ name = "Dust", count = 14, Size = NumberSequence.new(3, 9), Transparency = seq(0, 0.15, 0.5, 0.45, 1, 1), Speed = NumberRange.new(10, 18), SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = Vector3.new(0, 1.5, 0), Lifetime = NumberRange.new(1, 1.4) }),
	grit({ name = "Sand", count = 6, Size = NumberSequence.new(3, 7), Transparency = NumberSequence.new(0.25, 1), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = Vector3.new(0, -8, 0), Lifetime = NumberRange.new(0.7, 1) }),
}))
stage("Earth", "Burst", Vector3.new(2, 0.2, 2), erupt)
-- a cracked-earth rune: dark cracks branching out over the ground from the middle in a dark ring, dust rising off it.
-- The cracks are V2-201's branching line lying flat in dark brown, which reads as cracks in the ground (thin dark slabs
-- built from parts read as black sticks); 0.5 up like the other grounds, over a meteor's discs
local split = sprite("V2-201", 1, colors(CRACK), 0, 1) -- a branching line: a crack, lying flat
local cracked = {}
for i, turn in { 0, 60, 120 } do
	table.insert(cracked, split(flat({ name = "Crack" .. i, count = 1, Size = NumberSequence.new(15, 16), Transparency = seq(0, 0, 0.7, 0.1, 1, 1), Lifetime = NumberRange.new(0.9), Rotation = NumberRange.new(turn), RotSpeed = NumberRange.new(0) })))
end
table.insert(cracked, split(flat({ name = "Fine", count = 2, Size = NumberSequence.new(9, 10), Transparency = seq(0, 0.1, 0.7, 0.2, 1, 1), Lifetime = NumberRange.new(0.9), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(0) })))
table.insert(cracked, halo(flat({ name = "Ring", count = 1, Size = NumberSequence.new(19, 20), Transparency = seq(0, 0.15, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.9), color = colors(CRACK), LightEmission = 0, LightInfluence = 0 })))
table.insert(cracked, cloud({ name = "Dust", count = 8, Size = NumberSequence.new(2, 4.5), Transparency = seq(0, 1, 0.3, 0.5, 1, 1), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(180, 10), Drag = 2, Acceleration = Vector3.new(0, 1.5, 0), Lifetime = NumberRange.new(0.8, 1) }))
stage("Earth", "Ground", nil, { point("Rune", OVER, cracked) })
-- a sandstorm: dust churning up in a wide column, rocks orbiting through it at different heights and speeds (meshes:
-- Spin turns each about the storm's middle), grit thrown off; its floor churning sand: dust rolling low over the
-- ground, a swirl of sand turning on it, grains drawn in from the rim (no sandy disc under it: with the client's own
-- amber disc it read as Light's gold)
local storm = {}
for i, o in { { 6, 1.6, 100 }, { 8.5, 3.2, 80 }, { 4.5, 4.6, 140 }, { 7.5, 6.2, 90 }, { 5.5, 2.4, 120 }, { 3.5, 7.4, 160 }, { 9, 5, 70 }, { 6.5, 8.4, 110 } } do
	rock(storm, "Rock" .. i, 1.5 + (i % 3) * 0.35, Vector3.new(math.cos(i * 0.8) * o[1], o[2], math.sin(i * 0.8) * o[1]), { Life = 0, Spin = o[3] })
end
table.insert(storm, point("Column", Vector3.new(0, 0.5, 0), {
	cloud({ name = "Dust", Rate = 16, Size = NumberSequence.new(4, 11), Transparency = seq(0, 1, 0.25, 0.35, 0.8, 0.55, 1, 1), Speed = NumberRange.new(3, 6), EmissionDirection = UPWARD, SpreadAngle = Vector2.new(40, 40), Drag = 0.3, Lifetime = NumberRange.new(2, 2.6), RotSpeed = NumberRange.new(-60, 60) }),
	chips({ name = "Grit", Rate = 20, Size = NumberSequence.new(0.35, 0.2), Speed = NumberRange.new(8, 14), EmissionDirection = UPWARD, SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -20, 0), Lifetime = NumberRange.new(1, 1.4), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), LockedToPart = false }),
}))
table.insert(storm, floored(cloud({ name = "Rolling", Rate = 18, Shape = DISC, EmissionDirection = UPWARD, Size = NumberSequence.new(4, 8), Transparency = seq(0, 1, 0.3, 0.35, 1, 1), Speed = NumberRange.new(0.5, 1), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, 0.3, 0), Drag = 1, Lifetime = NumberRange.new(2, 3) })))
table.insert(storm, cloud({ name = "Storm", Rate = 16, Shape = DISC, EmissionDirection = UPWARD, Size = NumberSequence.new(6, 12), Transparency = seq(0, 1, 0.3, 0.35, 1, 1), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(25, 25), Drag = 0.3, Lifetime = NumberRange.new(2, 2.6), RotSpeed = NumberRange.new(-60, 60), color = colors(DUST, Color3.fromRGB(120, 98, 72)) })) -- browner than the sand: the client's amber disc under a storm is bright
table.insert(storm, floored(point("Swirl", Vector3.new(0, 0.15, 0), {
	take("V1-39", "Vortex", flat({ name = "Swirl", Rate = 1.2, Size = NumberSequence.new(21), Transparency = seq(0, 1, 0.3, 0.4, 0.7, 0.4, 1, 1), Lifetime = NumberRange.new(1.6), RotSpeed = NumberRange.new(-150), LockedToPart = true, color = colors(DUST, ROCK1), LightEmission = 0, LightInfluence = 0 })),
})))
table.insert(storm, floored(grains({ name = "Grains", Rate = 40, Shape = DISC, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = IN, EmissionDirection = UPWARD, Size = NumberSequence.new(0.5, 0.3), Speed = NumberRange.new(7), Drag = 0, Acceleration = Vector3.zero, Lifetime = NumberRange.new(1.4) })))
stage("Earth", "Vortex", Vector3.new(22, 0.2, 22), storm)
-- a boulder smashing down: a big rock falls 11 studs onto the point in 0.2 s (meshes: Rise brings it down, and it goes
-- as it lands), a streak of dust behind it; where it lands a burst of dust, chips and rubble thrown out, a dust ring
local boulder = rock({}, "Boulder", 2.8, Vector3.new(0, 12.4, 0), { Life = LAND, Rise = -11, FadeTo = 0, Spin = 200 })
table.insert(boulder, point("Fall", Vector3.new(0, 12, 0), {
	take("V1-36", "middleBeams", { name = "Streak", count = 2, Size = NumberSequence.new(5), Squash = NumberSequence.new(0), Speed = NumberRange.new(55), Lifetime = NumberRange.new(LAND), EmissionDirection = DOWN, Drag = 0, LockedToPart = false, Shape = Enum.ParticleEmitterShape.Box, Transparency = NumberSequence.new(0.3), color = colors(SAND, DUST), LightEmission = 0, LightInfluence = 0, Brightness = 1 }),
}))
table.insert(boulder, point("Landing", Vector3.new(0, 0.8, 0), {
	cloud({ name = "Dust", count = 10, delay = LAND, Size = NumberSequence.new(2, 6), Transparency = seq(0, 0.15, 0.5, 0.45, 1, 1), Speed = NumberRange.new(8, 14), SpreadAngle = Vector2.new(180, 30), Drag = 3, Acceleration = Vector3.new(0, 1, 0), Lifetime = NumberRange.new(0.7, 1) }),
	chips({ name = "Chips", count = 16, delay = LAND, Size = NumberSequence.new(0.5, 0.3), Speed = NumberRange.new(12, 20), EmissionDirection = UPWARD, SpreadAngle = Vector2.new(70, 70), Drag = 1, Acceleration = Vector3.new(0, -45, 0), Lifetime = NumberRange.new(0.5, 0.8), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-400, 400), LockedToPart = false }),
	chips({ name = "Rubble", count = 6, delay = LAND, Size = NumberSequence.new(1.1, 0.8), Speed = NumberRange.new(8, 12), EmissionDirection = UPWARD, SpreadAngle = Vector2.new(80, 80), Drag = 1, Acceleration = Vector3.new(0, -45, 0), Lifetime = NumberRange.new(0.5, 0.7), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), LockedToPart = false }),
}))
table.insert(boulder, point("Ring", Vector3.new(0, 0.3, 0), {
	halo(flat({ name = "Shock", count = 1, delay = LAND, Size = NumberSequence.new(1, 10), Transparency = NumberSequence.new(0.15, 1), Lifetime = NumberRange.new(0.35), color = colors(DUST), LightEmission = 0, LightInfluence = 0 })),
}))
stage("Earth", "Strike", nil, boulder)
-- a stream of sand: a band of sand (no texture: V1-92's speckled spray repeated along it is too faint to see, and the
-- smokes are flipbooks, whose whole grid shows on a beam), grains of sand racing down it in front, dust and chips
-- peeling off; a swirl of dust at the wand, sand and chips spraying back at the end
beamStage("Earth",
	beamBody("V1-92", "WATER SPRAY", { width = 3, texture = "", light = 0, color = colors(SAND, DUST), Transparency = NumberSequence.new(0.35), ZOffset = -1 }),
	{
		cloud({ name = "Swirl", Size = NumberSequence.new(1, 2.5), Transparency = seq(0, 0.3, 0.5, 0.5, 1, 1), Rate = 20, Lifetime = NumberRange.new(0.3, 0.4), Speed = NumberRange.new(1, 2), SpreadAngle = Vector2.new(180, 180) }),
		chips({ name = "Grit", Size = NumberSequence.new(0.3, 0.15), Rate = 15, Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -20, 0), LockedToPart = false }),
	},
	{
		grains({ name = "Grains", Size = NumberSequence.new(1.2, 0.7), Rate = 180, Speed = NumberRange.new(40, 55), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.zero, Acceleration = Vector3.zero, Drag = 0, Lifetime = NumberRange.new(0.2, 0.3), ZOffset = 1 }),
		cloud({ name = "Dust", Size = NumberSequence.new(2.5, 4.5), Transparency = seq(0, 0.25, 0.5, 0.5, 1, 1), Rate = 70, Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.4, 0.6) }),
		chips({ name = "Chips", Size = NumberSequence.new(0.45, 0.3), Rate = 40, Speed = NumberRange.new(25, 35), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(10, 10), Drag = 0, Acceleration = Vector3.new(0, -10, 0), Lifetime = NumberRange.new(0.3, 0.4), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), LockedToPart = false }),
	},
	{ point("Spray", nil, {
		cloud({ name = "Dust", Rate = 14, Size = NumberSequence.new(2, 5), Transparency = seq(0, 0.2, 0.5, 0.5, 1, 1), Speed = NumberRange.new(4, 8), EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(60, 60), Drag = 2, Lifetime = NumberRange.new(0.4, 0.6) }),
		chips({ name = "Chips", Rate = 30, Size = NumberSequence.new(0.45, 0.25), Speed = NumberRange.new(10, 16), EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -35, 0), Lifetime = NumberRange.new(0.4, 0.6), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), LockedToPart = false }),
		grit({ name = "Sand", Rate = 10, Size = NumberSequence.new(2, 4), Transparency = NumberSequence.new(0.3, 1), Speed = NumberRange.new(3, 6), EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(60, 60), Lifetime = NumberRange.new(0.3, 0.5) }),
	}) })
-- a rolling wall of rock spikes: spikes of rock ride the wall from the ground (its foot is 2 studs under the wall's
-- middle), fanning out, dust churning at their feet and billowing up behind, chips tumbling ahead; the wall unseen
local rolling = {}
for i = -3, 3 do
	local h = 3.6 + turns:NextNumber() * 1.6
	table.insert(rolling, spike("Spike" .. i + 4, Vector3.new(1.4 + turns:NextNumber() * 0.4, h, 1.2 + turns:NextNumber() * 0.4), Vector3.new(i * 1.75 + turns:NextNumber() * 0.4, -2.4, turns:NextNumber() * 0.4 - 0.2), 0.1 + turns:NextNumber() * 0.15, i % 2 == 0 and ROCK2 or ROCK1, STONE, { Life = 0 }))
	table.insert(rolling, point("Foot" .. i + 4, Vector3.new(i * 1.75, -1.7, 0), {
		cloud({ name = "Churn", Rate = 6, Size = NumberSequence.new(2.5, 5), Transparency = seq(0, 0.3, 0.5, 0.5, 1, 1), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, 1, 0), Lifetime = NumberRange.new(0.6, 0.9), LockedToPart = true }),
	}))
end
table.insert(rolling, cloud({ name = "Trail", Rate = 25, Size = NumberSequence.new(3, 7), Transparency = seq(0, 0.35, 0.5, 0.55, 1, 1), Speed = NumberRange.new(0.2, 0.6), SpreadAngle = Vector2.new(60, 60), Lifetime = NumberRange.new(1.2, 1.6) }))
table.insert(rolling, chips({ name = "Chips", Rate = 25, Size = NumberSequence.new(0.5, 0.3), Speed = NumberRange.new(6, 10), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -30, 0), Lifetime = NumberRange.new(0.5, 0.7), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), LockedToPart = false }))
stage("Earth", "Wave", Vector3.new(12, 4.5, 0.8), rolling, { Wall = 1 })

-- Nature: leaves and thorns in leaf green and lime, with dark green thorns and vines and yellow pollen: leaves and
-- pollen, a thorn seed trailing leaves, leaves and green sparks, thorns erupting, a vine and leaf rune, a whirl of
-- leaves over a toxic haze, a thorn falling like a lash, a vine beam streaming leaves, a wall of thorns and leaves.
-- Its leaves in the air are V1-42's leaf-shaped sparks, tumbling; the seed, the thorns and the leaves of the rune, the
-- whirl and the wall are parts the script builds (no pack piece is a thorn or a leaf). It is plant shapes, where Wind
-- is white swirls of air, and its only gas is its storm's floor (the Poison status is green gas and bubbles).
local LEAF1, LEAF2, LIME, POLLEN = Color3.fromRGB(125, 215, 60), Color3.fromRGB(45, 140, 40), Color3.fromRGB(190, 240, 80), Color3.fromRGB(250, 230, 100)
local THORN, VINE, POD = Color3.fromRGB(62, 82, 30), Color3.fromRGB(35, 100, 32), Color3.fromRGB(95, 120, 40)
local leaves = sprite("V1-42", "Sparks", colors(LIME, LEAF2), 0.1, 1) -- a leaf: the pack's healing spark, leaf-shaped
local pollen = sprite("V1-50", "poison specks", colors(POLLEN, LIME), 0.3, 1.5) -- a mote of pollen
local sparks = sprite("V1-34", "Saprks (30)", colors(LIME, LEAF1), 0.4, 2) -- green sparks
local vine = sprite("V1-37", "Sparks", colors(VINE), 0, 1) -- a thin twisting line: a vine
local PLANT = Enum.Material.SmoothPlastic
-- take's options for leaves fluttering: facing the camera at every turn, spinning
local function flutter(o)
	o.Orientation, o.Rotation, o.RotSpeed = Enum.ParticleOrientation.FacingCamera, NumberRange.new(0, 360), o.RotSpeed or NumberRange.new(-300, 300)
	o.LockedToPart = o.LockedToPart or false
	return o
end
-- A leaf `size` long at `offset`, in its own turn: a flattened ellipsoid.
local function leaf(name, size, offset, turn, color, attrs)
	local a = table.clone(attrs)
	a.Offset = offset
	return shape(Enum.MeshType.Sphere, name, Vector3.new(size * 0.4, size * 0.06, size), color, PLANT, 0, a, turn)
end
stage("Nature", "Cast", nil, { point("Leaves", nil, {
	leaves(flutter({ name = "Leaves", count = 8, Size = NumberSequence.new(0.8, 0.6), Speed = NumberRange.new(5, 9), SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = Vector3.new(0, -4, 0), Lifetime = NumberRange.new(0.5, 0.8), Transparency = seq(0, 0, 0.7, 0, 1, 1) })),
	pollen({ name = "Pollen", count = 10, Size = NumberSequence.new(0.3, 0.15), Squash = NumberSequence.new(0), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(180, 180), Drag = 2, Acceleration = Vector3.new(0, 1, 0), Lifetime = NumberRange.new(0.6, 0.9), Transparency = seq(0, 0, 0.7, 0.2, 1, 1) }),
	shine({ name = "Glow", count = 1, Size = NumberSequence.new(1.5, 3), Transparency = NumberSequence.new(0.4, 1), Lifetime = NumberRange.new(0.25), color = colors(LIME, LEAF1), LightEmission = 0.3, LightInfluence = 0 }),
}) })
-- a thorn seed: a seed pod bristling with five thorns rides the bolt (parts, 1.8 times k across, over the pale ball
-- inside it), turning, leaves and pollen trailing behind it
local seed = { shape(Enum.MeshType.Sphere, "Pod", Vector3.new(1.8, 2.1, 1.8), POD, PLANT, 0, { Life = 0, Spin = 300 }, CFrame.Angles(0.5, 0, 0.3)) }
for i, d in { Vector3.new(1, 0.35, 0), Vector3.new(-1, 0.35, 0.2), Vector3.new(0.2, -0.3, 1), Vector3.new(-0.1, -0.3, -1), Vector3.new(0.15, 1, 0.1) } do
	local u = d.Unit
	table.insert(seed, shape(POINTED, "Thorn" .. i, Vector3.new(0.4, 1, 0.4), THORN, PLANT, 0, { Life = 0, Spin = 300, Offset = u * 1.15 }, CFrame.lookAt(Vector3.zero, u) * CFrame.Angles(-math.pi / 2, 0, 0)))
end
table.insert(seed, leaves(flutter({ name = "Leaves", Size = NumberSequence.new(0.7, 0.5), Rate = 14, Lifetime = NumberRange.new(0.6, 0.9), Speed = NumberRange.new(1, 2), SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = Vector3.new(0, -3, 0) })))
table.insert(seed, pollen({ name = "Pollen", Size = NumberSequence.new(0.25, 0.1), Squash = NumberSequence.new(0), Rate = 20, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = Vector3.new(0, 0.5, 0), Transparency = seq(0, 0, 0.7, 0.2, 1, 1) }))
stage("Nature", "Bolt", CORE, seed)
-- leaves burst out and flutter down, green sparks, pollen, a green flash
stage("Nature", "Impact", nil, { point("Burst", nil, {
	leaves(flutter({ name = "Leaves", count = 12, Size = NumberSequence.new(0.9, 0.7), Speed = NumberRange.new(8, 14), SpreadAngle = Vector2.new(180, 180), Drag = 3.5, Acceleration = Vector3.new(0, -5, 0), Lifetime = NumberRange.new(0.6, 0.9), Transparency = seq(0, 0, 0.7, 0, 1, 1) })),
	sparks({ name = "Sparks", count = 12, Size = NumberSequence.new(0.7, 0.1), Speed = NumberRange.new(10, 16), SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = Vector3.zero, Lifetime = NumberRange.new(0.3, 0.5) }),
	pollen({ name = "Pollen", count = 8, Size = NumberSequence.new(0.3, 0.15), Squash = NumberSequence.new(0), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(180, 180), Drag = 2, Acceleration = Vector3.new(0, 1, 0), Lifetime = NumberRange.new(0.6, 0.9), Transparency = seq(0, 0, 0.7, 0.2, 1, 1) }),
	shine({ name = "Glow", count = 1, Size = NumberSequence.new(2, 5), Transparency = NumberSequence.new(0.35, 1), Lifetime = NumberRange.new(0.25), color = colors(LIME, LEAF1), LightEmission = 0.3, LightInfluence = 0 }),
}) })
-- thorns erupt round the burst, leaves are thrown up and flutter down, pollen drifts, a green flash and a ring run out
-- over the ground. The thorns stand at once and sink back into the ground like Earth's spikes (feet a stud underground)
local thorns = {}
for i = 1, 12 do
	local angle, r, h = i / 12 * math.pi * 2 + turns:NextNumber() * 0.3, i % 3 == 0 and 2.5 or 5 + turns:NextNumber() * 2, 4.5 + turns:NextNumber() * 2
	table.insert(thorns, spike("Thorn" .. i, Vector3.new(0.6, h, 0.6), Vector3.new(math.cos(angle) * r, -2, math.sin(angle) * r), 0.3 + turns:NextNumber() * 0.25, i % 2 == 0 and THORN or VINE, PLANT, { Life = 0.8, Rise = -(h + 1), FadeTo = 0 }))
end
table.insert(thorns, leaves(flutter({ name = "Roll", count = 14, Shape = DISC, ShapeInOut = OUT, EmissionDirection = UPWARD, Size = NumberSequence.new(1, 0.8), Speed = NumberRange.new(24, 32), Drag = 3, Acceleration = Vector3.new(0, -4, 0), Lifetime = NumberRange.new(0.8, 1.1), Transparency = seq(0, 0, 0.7, 0, 1, 1) })))
table.insert(thorns, point("Bloom", Vector3.new(0, 1.5, 0), {
	leaves(flutter({ name = "Leaves", count = 30, Size = NumberSequence.new(1.1, 0.8), Speed = NumberRange.new(14, 26), SpreadAngle = Vector2.new(180, 180), Drag = 2.5, Acceleration = Vector3.new(0, -6, 0), Lifetime = NumberRange.new(1, 1.5), Transparency = seq(0, 0, 0.75, 0, 1, 1) })),
	pollen({ name = "Pollen", count = 30, Size = NumberSequence.new(0.35, 0.15), Squash = NumberSequence.new(0), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(180, 180), Drag = 2, Acceleration = Vector3.new(0, 1, 0), Lifetime = NumberRange.new(1, 1.5), Transparency = seq(0, 0, 0.7, 0.2, 1, 1) }),
	shine({ name = "Flash", count = 1, Size = NumberSequence.new(3, 9), Transparency = NumberSequence.new(0.4, 1), Lifetime = NumberRange.new(0.3), color = colors(LIME, LEAF1), LightEmission = 0.3, LightInfluence = 0 }),
}))
table.insert(thorns, point("Ring", Vector3.new(0, -0.6, 0), {
	halo(flat({ name = "Ring", count = 1, Size = NumberSequence.new(3, 20), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.45), color = colors(LEAF1, LEAF2), LightEmission = 0.2, LightInfluence = 0 })),
}))
stage("Nature", "Burst", Vector3.new(2, 0.2, 2), thorns)
-- a vine and leaf rune: a wreath of leaves (parts lying on the ground) on a ring of vine, a smaller wreath inside it,
-- vines twisting across between them, on a soft green glow
local wreath = {}
local FLOOR = OVER.Y -- the leaves lie with the rune's sprites, 0.5 up
for i = 0, 9 do
	local a = i / 10 * math.pi * 2
	table.insert(wreath, leaf("Leaf" .. i, 2.4, Vector3.new(math.cos(a) * 8.7, FLOOR, math.sin(a) * 8.7), CFrame.Angles(0, -a + (i % 2 == 0 and 0.5 or -0.5), 0), i % 2 == 0 and LIME or LEAF1, { Life = 0.9 }))
end
for i = 0, 5 do
	local a = (i + 0.5) / 6 * math.pi * 2
	table.insert(wreath, leaf("Inner" .. i, 1.8, Vector3.new(math.cos(a) * 4, FLOOR, math.sin(a) * 4), CFrame.Angles(0, math.pi / 2 - a, 0), LEAF1, { Life = 0.9 }))
end
table.insert(wreath, point("Rune", OVER, {
	halo(flat({ name = "Vine", count = 1, Size = NumberSequence.new(17.5, 18), Transparency = seq(0, 0.1, 0.7, 0.25, 1, 1), Lifetime = NumberRange.new(0.9), color = colors(VINE), LightEmission = 0, LightInfluence = 0 })),
	halo(flat({ name = "Inner", count = 1, Size = NumberSequence.new(8, 8.3), Transparency = seq(0, 0.1, 0.7, 0.25, 1, 1), Lifetime = NumberRange.new(0.9), color = colors(VINE), LightEmission = 0, LightInfluence = 0 })),
	vine(flat({ name = "Tendrils", count = 3, Size = NumberSequence.new(15), Transparency = seq(0, 0.1, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.9), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(0) })),
	shine(flat({ name = "Glow", count = 1, Size = NumberSequence.new(20), Transparency = seq(0, 0.65, 0.7, 0.75, 1, 1), Lifetime = NumberRange.new(0.9), color = colors(LEAF2), LightEmission = 0, LightInfluence = 0 })),
}))
stage("Nature", "Ground", nil, wreath)
-- a whirl of leaves and vines: leaves (parts) circling the storm's middle in a funnel at many heights and speeds,
-- faster inside, leaves and pollen rising, vines lashing round the middle; its floor a toxic haze: dark green wisps
-- creeping over the ground, a thin sickly gas, bubbles popping. No glowing disc under it: the client's own green disc
-- and light make any one a lime pool that hides the leaves
local swirling = {}
for i = 1, 16 do
	local h = 0.8 + (i - 1) * 0.6
	local r = 2.5 + h * 0.6 + turns:NextNumber()
	local a = i * 2.4
	table.insert(swirling, leaf("Leaf" .. i, 2 + turns:NextNumber() * 0.6, Vector3.new(math.cos(a) * r, h, math.sin(a) * r), CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, 0.7), ({ LEAF1, VINE, LEAF2, POD })[i % 4 + 1], { Life = 0, Spin = 280 - r * 16 }))
end
table.insert(swirling, leaves(flutter({ name = "Rising", Rate = 24, Shape = DISC, EmissionDirection = UPWARD, Size = NumberSequence.new(1.2, 0.9), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(20, 20), Drag = 0.3, Acceleration = Vector3.new(0, 0.5, 0), Lifetime = NumberRange.new(1.5, 2.2) })))
for i, h in { 2.5, 6 } do
	table.insert(swirling, point("Vines" .. i, Vector3.new(0, h, 0), {
		vine({ name = "Vines", Rate = 6, Size = NumberSequence.new(9, 12), Transparency = seq(0, 1, 0.2, 0.1, 0.7, 0.2, 1, 1), Lifetime = NumberRange.new(0.6, 0.8), Speed = NumberRange.new(0.5, 1), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-80, 80), LockedToPart = true }),
	}))
end
table.insert(swirling, point("Middle", Vector3.new(0, 4, 0), {
	pollen({ name = "Pollen", Rate = 20, Size = NumberSequence.new(0.3, 0.15), Squash = NumberSequence.new(0), Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(180, 180), Drag = 0.5, Acceleration = Vector3.new(0, 1, 0), Lifetime = NumberRange.new(1.5, 2), Transparency = seq(0, 0, 0.7, 0.2, 1, 1) }),
}))
local SICK = colors(Color3.fromRGB(100, 145, 50), Color3.fromRGB(40, 85, 28))
table.insert(swirling, floored(take("V1-47", "POISON", { name = "Haze", Rate = 10, Shape = DISC, EmissionDirection = UPWARD, Size = NumberSequence.new(4, 8), Transparency = seq(0, 1, 0.3, 0.7, 1, 1), Speed = NumberRange.new(0.3, 0.8), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, 0.3, 0), Drag = 1, Lifetime = NumberRange.new(2.5, 3.5), color = SICK, LightEmission = 0, LightInfluence = 0 })))
table.insert(swirling, floored(take("V1-50", "poison dark", flat({ name = "Wisps", Rate = 8, Shape = DISC, Size = NumberSequence.new(5, 9), Transparency = seq(0, 1, 0.3, 0.35, 1, 1), Lifetime = NumberRange.new(1.5, 2), RotSpeed = NumberRange.new(-60), LockedToPart = false, color = colors(Color3.fromRGB(35, 80, 28)), LightEmission = 0, LightInfluence = 0 }))))
table.insert(swirling, floored(take("V1-34", "CenterPiece (10)", { name = "Bubbles", Rate = 8, Shape = DISC, EmissionDirection = UPWARD, Size = NumberSequence.new(0.5, 1.5), Transparency = seq(0, 0.2, 0.8, 0.3, 1, 1), Speed = NumberRange.new(0.5, 1), SpreadAngle = Vector2.zero, Lifetime = NumberRange.new(0.5, 0.7), Orientation = Enum.ParticleOrientation.FacingCamera, LockedToPart = false, color = colors(LIME, LEAF1), LightEmission = 0.3, LightInfluence = 0, Brightness = 1.5 })))
stage("Nature", "Vortex", Vector3.new(22, 0.2, 22), swirling)
-- a thorn lash: a long thorn (a part, point down) falls 11.5 studs onto the point in 0.2 s behind a lash of vine, and
-- leaves, green sparks and pollen burst where it lands, a green ring running out
local lash = { shape(POINTED, "Thorn", Vector3.new(0.9, 6, 0.9), THORN, PLANT, 0, { Life = LAND, Offset = Vector3.new(0, 15, 0), Rise = -11.5, FadeTo = 0 }, CFrame.Angles(math.pi, 0, 0)) }
table.insert(lash, point("Lash", Vector3.new(0, 9, 0), {
	vine({ name = "Lash", count = 1, Size = NumberSequence.new(14), Squash = NumberSequence.new(1.5), Transparency = seq(0, 0, 0.6, 0.2, 1, 1), Lifetime = NumberRange.new(0.25), Speed = NumberRange.new(0), Rotation = NumberRange.new(-10, 10), RotSpeed = NumberRange.new(0) }),
}))
table.insert(lash, point("Landing", Vector3.new(0, 1, 0), {
	leaves(flutter({ name = "Leaves", count = 14, delay = LAND, Size = NumberSequence.new(0.9, 0.7), Speed = NumberRange.new(8, 14), EmissionDirection = UPWARD, SpreadAngle = Vector2.new(80, 80), Drag = 3, Acceleration = Vector3.new(0, -5, 0), Lifetime = NumberRange.new(0.6, 0.9), Transparency = seq(0, 0, 0.7, 0, 1, 1) })),
	sparks({ name = "Sparks", count = 10, delay = LAND, Size = NumberSequence.new(0.7, 0.1), Speed = NumberRange.new(10, 16), SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = Vector3.zero, Lifetime = NumberRange.new(0.3, 0.5) }),
	pollen({ name = "Pollen", count = 8, delay = LAND, Size = NumberSequence.new(0.3, 0.15), Squash = NumberSequence.new(0), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(180, 180), Drag = 2, Acceleration = Vector3.new(0, 1, 0), Lifetime = NumberRange.new(0.6, 0.9), Transparency = seq(0, 0, 0.7, 0.2, 1, 1) }),
}))
table.insert(lash, point("Ring", Vector3.new(0, 0.3, 0), {
	halo(flat({ name = "Ring", count = 1, delay = LAND, Size = NumberSequence.new(1, 9), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.4), color = colors(LEAF1, LEAF2), LightEmission = 0.2, LightInfluence = 0 })),
}))
stage("Nature", "Strike", nil, lash)
-- a vine beam streaming leaves: a vine of dark green tendrils curling along it (V1-73's swoosh repeated: a plain band
-- reads as a green plank), leaves and pollen racing along it, green sparks; leaves swirling at the wand, leaves
-- bursting back at the end
beamStage("Nature",
	beamBody("V1-73", 1, { width = 3, speed = 2, length = 2, light = 0, color = colors(LEAF2, VINE), Transparency = NumberSequence.new(0) }),
	{
		leaves(flutter({ name = "Leaves", Size = NumberSequence.new(0.8, 0.6), Rate = 20, Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = Vector3.zero })),
		shine({ name = "Glow", Size = NumberSequence.new(2.5, 1), Transparency = NumberSequence.new(0.4, 1), Rate = 15, Lifetime = NumberRange.new(0.3), LockedToPart = true, color = colors(LIME, LEAF1), LightEmission = 0.3, LightInfluence = 0 }),
	},
	{
		shine({ name = "Stem", Size = NumberSequence.new(2.4), Transparency = NumberSequence.new(0.45, 1), Speed = NumberRange.new(0), Rate = 110, Lifetime = NumberRange.new(0.15, 0.25), color = colors(LEAF2, VINE), LightEmission = 0, LightInfluence = 0, ZOffset = -1 }), -- a soft stem under the curls
		leaves(flutter({ name = "Leaves", Size = NumberSequence.new(1, 0.8), Rate = 70, Speed = NumberRange.new(25, 40), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(8, 8), Drag = 0, Acceleration = Vector3.zero, Lifetime = NumberRange.new(0.35, 0.5), Transparency = seq(0, 0, 0.7, 0, 1, 1), ZOffset = 1 })),
		pollen({ name = "Pollen", Size = NumberSequence.new(0.3, 0.15), Squash = NumberSequence.new(0), Rate = 40, Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = Vector3.new(0, 1, 0), Lifetime = NumberRange.new(0.5, 0.8), Transparency = seq(0, 0, 0.7, 0.2, 1, 1) }),
		sparks({ name = "Sparks", Size = NumberSequence.new(0.6, 0.1), Rate = 20, Speed = NumberRange.new(20, 30), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(15, 15), Drag = 0, Acceleration = Vector3.zero, Lifetime = NumberRange.new(0.25, 0.4) }),
	},
	{ point("Burst", nil, {
		leaves(flutter({ name = "Leaves", Rate = 30, Size = NumberSequence.new(0.9, 0.7), Speed = NumberRange.new(8, 14), EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(70, 70), Drag = 3, Acceleration = Vector3.new(0, -4, 0), Lifetime = NumberRange.new(0.4, 0.7), Transparency = seq(0, 0, 0.7, 0, 1, 1) })),
		sparks({ name = "Sparks", Rate = 20, Size = NumberSequence.new(0.7, 0.1), Speed = NumberRange.new(10, 16), EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(70, 70), Drag = 3, Acceleration = Vector3.zero, Lifetime = NumberRange.new(0.3, 0.5) }),
		shine({ name = "Glow", Rate = 12, Size = NumberSequence.new(3), Transparency = NumberSequence.new(0.45, 1), Lifetime = NumberRange.new(0.25), color = colors(LIME, LEAF1), LightEmission = 0.3, LightInfluence = 0 }),
	}) })
-- a wall of thorns and leaves: thorns (parts) ride the wall from the ground, fanning out, leaves caught among them,
-- leaves whirling over it and falling behind it, pollen drifting; the wall itself a faint green sheet
local hedge = {}
for i = -4, 4 do
	local h = 3.4 + turns:NextNumber() * 1.8
	table.insert(hedge, spike("Thorn" .. i + 5, Vector3.new(0.6, h, 0.6), Vector3.new(i * 1.35 + turns:NextNumber() * 0.3, -2.4, turns:NextNumber() * 0.4 - 0.2), 0.15 + turns:NextNumber() * 0.2, i % 2 == 0 and THORN or VINE, PLANT, { Life = 0 }))
end
for i = -2, 3 do
	table.insert(hedge, leaf("Leaf" .. i + 3, 1.8, Vector3.new(i * 2.1 - 1, -0.4 + (i % 2) * 1.2, -0.3), CFrame.Angles(0.4 + i * 0.3, i * 0.9, 1.2), i % 2 == 0 and LIME or LEAF1, { Life = 0 }))
end
table.insert(hedge, leaves(flutter({ name = "Whirl", Rate = 30, Size = NumberSequence.new(0.9, 0.7), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = Vector3.zero, Lifetime = NumberRange.new(0.5, 0.8), LockedToPart = true })))
table.insert(hedge, leaves(flutter({ name = "Fall", Rate = 20, Size = NumberSequence.new(0.9, 0.7), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = Vector3.new(0, -3, 0), Lifetime = NumberRange.new(1, 1.5), Transparency = seq(0, 0, 0.7, 0, 1, 1) })))
table.insert(hedge, pollen({ name = "Pollen", Rate = 30, Size = NumberSequence.new(0.3, 0.15), Squash = NumberSequence.new(0), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = Vector3.new(0, 1, 0), Lifetime = NumberRange.new(0.8, 1.2), Transparency = seq(0, 0, 0.7, 0.2, 1, 1) }))
stage("Nature", "Wave", Vector3.new(12, 4.5, 0.8), hedge, { Wall = 0.9 })

---------------------------------------------------------------- status effects on enemies (sized for the enemy's box)

local status = folder("Status", library)
local SLIME = Vector3.new(3.2, 2.4, 3.2) -- the box they are drawn for: a Green Slime's (EnemyService sizes them up)
put(folder("Burn", status, SLIME), {
	take("V1-54", "Fire", { Rate = 18 }),
	take("V1-54", "Sparks", { Rate = 22 }),
})
put(folder("Chill", status, SLIME), {
	take("V2-71", 1, { name = "Mist", Rate = 7, Size = NumberSequence.new(0, 2.4), Lifetime = NumberRange.new(0.8, 1.2), color = colors(ICE1, ICE2) }),
	take("V2-35", 1, { name = "Frost", scale = 0.5, Rate = 16, color = colors(ICE1, ICE2) }),
	take("V2-199", 1, { name = "Glints", scale = 0.4, Rate = 6, color = colors(ICE1), Lifetime = NumberRange.new(0.8, 1.2), SpreadAngle = Vector2.new(180, 180) }),
})
put(folder("Shock", status, SLIME), {
	take("V2-52", 1, { name = "Crackle", scale = 0.35, Rate = 14, color = colors(Color3.fromRGB(200, 140, 255), VOLT2) }),
	take("V2-49", 1, { name = "Stars", scale = 0.9, Rate = 6 }),
})
-- gold stars and a spinning halo over a dazed enemy's head: both start on the top of its box (a sphere's cap, facing
-- up), and stay with it
local function onCap(o)
	o.Shape, o.ShapeStyle, o.ShapePartial = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface, 0.35
	o.EmissionDirection, o.LockedToPart = Enum.NormalId.Top, true
	return o
end
local DAZE = Color3.fromRGB(255, 205, 50)
put(folder("Daze", status, SLIME), {
	take("V2-49", 1, onCap({ name = "Stars", Size = NumberSequence.new(0.6), Rate = 8, Lifetime = NumberRange.new(0.8, 1.2), Speed = NumberRange.new(0.3, 0.6), RotSpeed = NumberRange.new(-200, -150), color = colors(DAZE), LightEmission = 0.3, Brightness = 2 })),
	take("V1-33", "Primary Arcs", onCap({ name = "Halo", Size = NumberSequence.new(3), Rate = 4, Lifetime = NumberRange.new(0.6), Speed = NumberRange.new(0.01), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, SpreadAngle = Vector2.zero, color = colors(DAZE), LightEmission = 0.3, Brightness = 2 })),
})
-- a green-gold wisp of life flying from a drained enemy to the caster (a wisp body, like Modifiers.Siphon)
local LIFE1, LIFE2 = Color3.fromRGB(205, 255, 90), Color3.fromRGB(60, 190, 40)
put(folder("DrainWisp", status, CORE), {
	take("V2-208", 1, { name = "Wisp", scale = 0.7, Rate = 50, color = colors(LIFE1, LIFE2), LightEmission = 0.4 }),
	take("V1-42", "Star Sparks", { name = "Sparks", Size = NumberSequence.new(0.9, 0), Rate = 20, Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 2, Acceleration = Vector3.zero, color = colors(LIFE1, LIFE2), Brightness = 3 }),
})
-- water dripping off a soaked enemy and wet spray on it: both start on the surface of its box (a sphere's, the
-- emitters' shape), outside the body that fills it, and the drops fall away
local function onSurface(o)
	o.Shape, o.ShapeStyle, o.ShapeInOut = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface, OUT
	return o
end
put(folder("Soak", status, SLIME), {
	droplets(onSurface({ name = "Drips", Rate = 36, Size = NumberSequence.new(1, 0.7), Transparency = seq(0, 0.1, 0.7, 0.3, 1, 1), Speed = NumberRange.new(1, 2), Acceleration = Vector3.new(0, -20, 0), Drag = 0, Lifetime = NumberRange.new(0.4, 0.55), color = colors(Color3.fromRGB(180, 235, 255), WATER1), LightEmission = 0.3 })),
	spray(onSurface({ name = "Wet", Rate = 8, Size = NumberSequence.new(2.4, 3), Transparency = NumberSequence.new(0.35, 1), Speed = NumberRange.new(0.2, 0.5), Acceleration = Vector3.new(0, -2, 0), Lifetime = NumberRange.new(0.5, 0.7) })),
})
-- chips of rock and sandy dust falling off a cracked enemy, starting on the surface of its box like Soak's drops
put(folder("Crack", status, SLIME), {
	chips(onSurface({ name = "Chips", Rate = 18, Size = NumberSequence.new(0.55, 0.35), Speed = NumberRange.new(1, 2.5), Acceleration = Vector3.new(0, -25, 0), Drag = 0, Lifetime = NumberRange.new(0.5, 0.8), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), LockedToPart = false })),
	cloud(onSurface({ name = "Dust", Rate = 10, Size = NumberSequence.new(1.6, 3.4), Transparency = seq(0, 0.3, 0.5, 0.5, 1, 1), Speed = NumberRange.new(0.2, 0.5), Acceleration = Vector3.new(0, -3, 0), Drag = 0, Lifetime = NumberRange.new(0.8, 1.2) })),
})
-- green gas round a poisoned enemy and bubbles rising off it and popping, starting on the surface of its box
put(folder("Poison", status, SLIME), {
	take("V1-47", "POISON", onSurface({ name = "Gas", Rate = 6, Size = NumberSequence.new(1.6, 3.2), Transparency = seq(0, 0.45, 0.5, 0.6, 1, 1), Speed = NumberRange.new(0.3, 0.6), Acceleration = Vector3.new(0, 1, 0), Drag = 0, Lifetime = NumberRange.new(1, 1.4), color = SICK, LightEmission = 0, LightInfluence = 0 })),
	take("V1-34", "CenterPiece (10)", onSurface({ name = "Bubbles", Rate = 8, Size = NumberSequence.new(0.3, 0.8), Transparency = seq(0, 0.1, 0.85, 0.2, 1, 1), Speed = NumberRange.new(1, 2), Acceleration = Vector3.new(0, 1, 0), Lifetime = NumberRange.new(0.6, 0.9), Orientation = Enum.ParticleOrientation.FacingCamera, Rotation = NumberRange.new(0, 360), LockedToPart = false, color = colors(LIME, LEAF1), LightEmission = 0.3, LightInfluence = 0, Brightness = 1.5 })),
})
-- a gust puffing off a knocked-back enemy, away from the caster (the client turns it so: its front is away), drawn for
-- a slime
put(folder("Knock", status), { point("Gust", nil, {
	gusts({ name = "Gusts", count = 10, Size = NumberSequence.new(1.6), Speed = NumberRange.new(14, 22), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(35, 35), Drag = 3, Lifetime = NumberRange.new(0.2, 0.3) }),
	swoosh({ name = "Swirl", count = 1, Size = NumberSequence.new(1, 5), Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.3), RotSpeed = NumberRange.new(-400) }),
	haze({ name = "Puff", count = 4, Size = NumberSequence.new(1.5, 4), Transparency = NumberSequence.new(0.4, 1), Speed = NumberRange.new(4, 8), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(45, 45), Drag = 3, Lifetime = NumberRange.new(0.4, 0.6) }),
	whirl({ name = "Arcs", count = 4, Size = NumberSequence.new(1.5, 3), Lifetime = NumberRange.new(0.3) }),
}) })

---------------------------------------------------------------- modifiers (Tint: recoloured to the spell's element)

local modifiers = folder("Modifiers", library)
-- shards bursting out of the hit and falling back, drawn for 4 studs
fill(folder("Shards", modifiers), { point("Spray", nil, {
	take("V1-34", "Saprks (30)", { name = "Shards", count = 18, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.2) }), Speed = NumberRange.new(10, 16), Drag = 3, Acceleration = Vector3.new(0, -14, 0), Lifetime = NumberRange.new(0.4, 0.6), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(80, 80), LockedToPart = false, Brightness = 3 }),
	take("V1-38", 1, { name = "Crystals", scale = 0.5, count = 8, Speed = NumberRange.new(5, 8), Drag = 3, Lifetime = NumberRange.new(0.4, 0.6) }),
	take("V2-170", 1, { name = "Burst", scale = 1.6, count = 2 }),
}) }, { Tint = true })
-- motes rushing in from a ring onto the point, under a swirl closing on it, drawn for a radius of 6
fill(folder("Gravity", modifiers, Vector3.new(12, 0.2, 12)), {
	take("V1-34", "Saprks (30)", { name = "Inflow", count = 30, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0.1) }), Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, Speed = NumberRange.new(10), Drag = 0, Acceleration = Vector3.zero, Lifetime = NumberRange.new(0.55, 0.6), LockedToPart = false, Brightness = 3 }),
	point("Swirl", Vector3.new(0, 0.3, 0), {
		take("V1-21", "Swirl", { count = 1, Size = NumberSequence.new(12, 0), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.zero, Speed = NumberRange.new(0.01), Lifetime = NumberRange.new(0.6), RotSpeed = NumberRange.new(-400, -400), Brightness = 2.5 }), -- flat on the ground
	}),
}, { Tint = true })
-- a mana-blue wisp flying back to the caster (not tinted: mana is blue whatever the element)
local MANA1, MANA2 = Color3.fromRGB(150, 205, 255), Color3.fromRGB(36, 84, 214)
fill(folder("Siphon", modifiers, CORE), {
	take("V2-208", 1, { name = "Wisp", scale = 0.45, Rate = 90, color = colors(MANA1, MANA2) }),
	take("V2-199", 1, { name = "Twinkles", scale = 0.25, Rate = 20, color = colors(MANA1), Lifetime = NumberRange.new(0.4, 0.6), SpreadAngle = Vector2.new(180, 180) }),
})

-- Ready spells inherit their recipe stage and add a distinct moving silhouette or impact.
do
	local signatures = folder("Signatures", library)
	local function stage(id, element, name)
		local group = signatures:FindFirstChild(id) or folder(id, signatures)
		local result = spells[element][name]:Clone()
		result:SetAttribute("SignatureId", id)
		result.Parent = group
		return result
	end
	local function accent(parent, pack, emitter, color, rate, count, size)
		if parent:IsA("Folder") and not parent:GetAttribute("Volume") then
			parent:SetAttribute("Volume", Vector3.one)
		end
		take(pack, emitter, { name = "SignatureAccent", color = colors(color), Rate = rate,
			count = count, Size = NumberSequence.new(size, 0), Lifetime = NumberRange.new(0.25, 0.55),
			Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(150, 150) }).Parent = parent
	end

	local boulder = stage("BoulderCrash", "Earth", "Bolt")
	put(boulder, rock({}, "Faultstone", 3.6, Vector3.zero, { Life = 0, Spin = 220 }))
	accent(boulder, "V2-148", "Earth", SAND, 12, nil, 1)
	local tidal = stage("TidalBarrage", "Water", "Bolt")
	for _, side in { -1, 1 } do
		local wake = point("FoamCrest", Vector3.new(side * 0.48, 0.35, 0), {})
		wake.Parent = tidal
		accent(wake, "V2-25", "Droplets", Color3.fromRGB(177, 251, 255), 8, nil, 0.8)
	end
	local gale = stage("GaleSphere", "Wind", "Bolt")
	for i = 1, 4 do
		local angle = i * math.pi / 2
		put(gale, rock({}, "OrbitStone" .. i, 0.67, Vector3.new(math.cos(angle)*1.9, (i%2)-0.5, math.sin(angle)*1.9), { Life = 0, Spin = 185 }))
	end
	accent(gale, "V2-81", "Singular Rays", Color3.fromRGB(181, 255, 227), 7, nil, 2.4)
	local hedge = stage("Thornstorm", "Nature", "Wave")
	for i = -2, 2 do
		spike("BriarSpire", Vector3.new(0.95, 4.9 - math.abs(i)*0.45, 1), Vector3.new(i*2, -1.7, 0), 0.32, THORN, PLANT, { Life = 0 }).Parent = hedge
	end
	accent(hedge, "V2-148", "Glow", LIME, 12, nil, 1.1)

	local texture = assert(piecesOf("V2-96", function(d) return d:IsA("Beam") and d.Texture ~= "" end)[1]).Texture
	for _, beam in { { "VoidLance", "Shadow", Color3.fromRGB(159, 78, 255), -4, 3 },
		{ "RadiantCannon", "Light", Color3.fromRGB(255, 222, 127), 2, 8 } } do
		local set = stage(beam[1], beam[2], "Beam")
		set.Body.Texture, set.Body.TextureSpeed, set.Body.TextureLength = texture, beam[4], beam[5]
		set.Muzzle:SetAttribute("SignatureId", beam[1])
		accent(set.Muzzle, "V2-81", "Shining Circle", beam[3], 8, nil, beam[5])
	end
	local frost = stage("AbsoluteZero", "Frost", "Burst")
	local ice = Color3.fromRGB(133, 226, 255)
	for i = 1, 12 do
		local a = i * math.pi / 6
		spike("GlacierTooth", Vector3.new(1, 3.8, 1.25), Vector3.new(math.cos(a)*7, -0.5, math.sin(a)*7), 0.45, ice, Enum.Material.Ice, { Life = 0.85 }).Parent = frost
	end
	accent(frost, "V2-64", "Animated Hits", ice, 0, 3, 5)
	local hail = stage("MeteorStorm", "Fire", "Strike")
	put(hail, rock({}, "Cinder", 2.4, Vector3.new(0, 12, 0), { Life = 0.22, Rise = -11, Spin = 200, FadeTo = 0 }))
	accent(hail, "V2-251", "Sparks", Color3.fromRGB(255, 164, 40), 0, 5, 1.4)
	local thunder = stage("ThunderJudgement", "Lightning", "Strike")
	for i = 1, 3 do
		local node = point("Fork", Vector3.new(math.cos(i*2.1)*1.5, i*1.6, math.sin(i*2.1)*1.5), {})
		node.Parent = thunder
		accent(node, "V2-69", "Bolts", Color3.fromRGB(172, 190, 255), 0, 2, 5.2)
	end
	local rune = stage("ArcaneCataclysm", "Arcane", "Ground")
	for i = 1, 6 do
		local a = i * math.pi / 3
		shape(BRICK, "SealEdge", Vector3.new(6, 0.16, 0.24), Color3.fromRGB(255, 109, 238), Enum.Material.Neon, 0.12,
			{ Life = 1.6, Offset = Vector3.new(math.sin(a)*5.2, 0.1, math.cos(a)*5.2) }, CFrame.Angles(0, a, 0)).Parent = rune
	end
	local blast = stage("ArcaneCataclysm", "Arcane", "Burst")
	accent(blast, "V2-81", "Singular Rays", Color3.fromRGB(255, 102, 237), 0, 5, 14)
end

---------------------------------------------------------------- install

local old = ReplicatedStorage:FindFirstChild("SpellsmithVFX")
if old then
	old:Destroy()
end
library.Parent = ReplicatedStorage
game:GetService("ChangeHistoryService"):SetWaypoint("Build the Spellsmith VFX library")
local count = 0
for _, d in library:GetDescendants() do
	if d:IsA("ParticleEmitter") then
		count += 1
	end
end
return string.format("Built ReplicatedStorage.SpellsmithVFX: %d emitters", count)
