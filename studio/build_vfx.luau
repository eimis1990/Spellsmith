-- Run in Studio Edit mode. Builds ReplicatedStorage.SpellsmithVFX, the particle effects of the wands and staffs, the
-- spells and the status effects, out of the owner's VFX packs (wiki/entities/vfx-library.md).
--
-- The packs are not in this repo: copies of the chosen pieces live only in the place, in
-- ServerStorage.Spellsmith.VFXSource, each named after the pack place and piece it came from ("V1-37 J - ELECTRIC ORB").
-- This script holds only the choices: which emitters, at what size, colour, rate and count.
--
-- What the library holds, and who uses it:
--   Items.<Wand02..Staff05>  attachments placed on the item's Grip (Main.server.luau, in hand and on the shop's rack)
--   Spells.<element>.<stage> what SpellEffectsController plays: Cast, Bolt, Impact, Burst, Strike, Vortex, Ground
--   Status.<Burn|Chill|Shock> emitters EnemyService hangs on a burning, slowed or stunned enemy
-- A stage folder holds emitters that use the volume of the part they are put in, and attachments that emit from a
-- point. Its Volume attribute is the size of that part. An emitter with an EmitCount attribute is played once with
-- Emit (after EmitDelay seconds); one without it runs while its part exists.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local storage = game:GetService("ServerStorage"):WaitForChild("Spellsmith")
local source = assert(storage:FindFirstChild("VFXSource"), "ServerStorage.Spellsmith.VFXSource is missing: the pack copies live only in the place")

---------------------------------------------------------------- picking and tuning

local function emittersOf(id)
	for _, model in source:GetChildren() do
		if model:GetAttribute("Source") == id then
			local list = {}
			for _, d in model:GetDescendants() do
				if d:IsA("ParticleEmitter") then
					table.insert(list, d)
				end
			end
			return list
		end
	end
	error("VFXSource has no " .. id)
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

-- A copy of one emitter of a source, tuned. `which` is the emitter's name or its place in the source's list.
-- o.scale scales size, speed and acceleration together; o.color replaces the colours; o.fade makes it fainter;
-- o.count makes it a one-shot emitter (EmitCount) and o.delay delays that; any other key sets that property.
local function take(id, which, o)
	o = o or {}
	local list, found = emittersOf(id), nil
	if type(which) == "number" then
		found = list[which]
	else
		for _, e in list do
			if e.Name == which then
				found = e
				break
			end
		end
	end
	local e = assert(found, id .. " has no emitter " .. tostring(which)):Clone()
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

-- The pieces the items are made of (each a function, so every use gets its own copies):
local glow = function(k, rate, fade) -- a soft violet bloom: V2 "Core" shadow sprite
	return take("V2-79", "Shadow", { name = "Glow", scale = k, Rate = rate, color = colors(LILAC, VIOLET), fade = fade or 0.35 })
end
local dust = function(k, rate, c1, c2, fall) -- glittering motes drifting off the stone: V2 "Mage Throwing Pink effect"
	return take("V2-192", 1, { name = "Dust", scale = k, Rate = rate, color = colors(c1 or LILAC, c2 or VIOLET), LightEmission = 1, Acceleration = Vector3.new(0, fall or 0.6, 0), Lifetime = NumberRange.new(0.8, 1.3) })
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
local flame = function(k, rate) -- violet magic flame licking upwards: V2 "Fire" (its sprite is violet itself)
	return take("V2-193", 1, { name = "ArcaneFlame", scale = k, Rate = rate, Lifetime = NumberRange.new(0.35, 0.5) })
end

local items = folder("Items", library)
local function item(itemId, parts)
	local f = folder(itemId, items)
	for _, part in parts do
		point(part[1], anchor(itemId, part.at) + (part.offset or Vector3.zero), part[2]).Parent = f
	end
end

-- Wand I has none. Each later wand adds a layer; the staffs start small again and end with the most.
item("Wand02", { { "Amethyst", { glow(0.2, 8), glint(0.1, 0.8, LILAC) } } })
item("Wand03", { { "Focus", { glow(0.26, 12), dust(0.11, 12), glint(0.12, 1) } } })
item("Wand04", { { "Focus", { glow(0.3, 14), dust(0.12, 16), rings("V2-92", 0.42, 14, LILAC, VIOLET) } } })
item("Wand05", {
	{ "Focus", { glow(0.33, 16), dust(0.13, 18), rings("V2-92", 0.46, 16, GOLD, LILAC), flame(0.13, 30) } },
	{ "Star", { take("V1-31", "Singular Rays", { name = "StarRays", scale = 0.22, color = colors(GOLD) }), twinkles(0.16, 5, LILAC) }, at = "star" },
})
item("Staff01", { { "Diamond", { dust(0.13, 9), glow(0.26, 7, 0.4) } } })
item("Staff02", { { "Diamond", { glow(0.36, 14), dust(0.14, 14, WHITE, LILAC), twinkles(0.22, 5) } } })
item("Staff03", {
	{ "Sun", {
		take("V2-136", 1, { name = "SunRays", scale = 0.42, color = colors(GOLD, AMBER) }),
		take("V2-136", 2, { name = "SunHalo", scale = 0.42, color = colors(GOLD, AMBER) }),
		glint(0.2, 1.4, GOLD),
		dust(0.14, 14, GOLD, AMBER),
	} },
})
item("Staff04", {
	{ "Crescent", {
		take("V2-82", 1, { name = "Glow", scale = 0.3, Rate = 9, color = colors(ROSE, VIOLET), fade = 0.55 }),
		rings("V2-97", 0.2, 45, ROSE, LILAC),
		dust(0.15, 18, ROSE, VIOLET, -0.8),
	} },
})
item("Staff05", {
	{ "Compass", {
		take("V2-82", 1, { name = "Glow", scale = 0.34, Rate = 10, color = colors(LILAC, VIOLET), fade = 0.5 }),
		rings("V2-97", 0.28, 55, GOLD, WHITE),
		flame(0.2, 45),
		take("V1-31", "Shining Circle", { name = "Halo", scale = 0.4, color = colors(GOLD) }),
		twinkles(0.28, 8, LILAC),
	} },
})

---------------------------------------------------------------- spells

local spells = folder("Spells", library)
local stage = function(element, name, volume, list)
	local f = folder(name, spells:FindFirstChild(element) or folder(element, spells), volume)
	put(f, list)
	return f
end

-- Fire: orange flame, a cartoon explosion, a burning floor round a pillar of fire.
local FIRE1, FIRE2 = Color3.fromRGB(255, 196, 90), Color3.fromRGB(255, 80, 20)
stage("Fire", "Cast", nil, { point("Flash", nil, {
	take("V1-64", 1, { scale = 0.3, count = 1 }),
	take("V1-64", 2, { scale = 0.3, count = 1 }),
	take("V1-64", 5, { scale = 0.3, count = 10 }),
}) })
stage("Fire", "Bolt", nil, {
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
	take("V1-55", "BURNING FLOOR", { Rate = 45, Shape = Enum.ParticleEmitterShape.Disc, fade = 0.3 }),
	take("V1-55", "FLAMES", { scale = 1.3, Rate = 60, Shape = Enum.ParticleEmitterShape.Disc }),
	take("V1-55", "SPECKS", { Rate = 30, Shape = Enum.ParticleEmitterShape.Disc }),
	point("Pillar", Vector3.new(0, 0.2, 0), {
		take("V1-53", "FLAMEPILLAR", { scale = 0.7, Rate = 80 }),
		take("V1-53", "SPIKES", { scale = 0.6, Rate = 40 }),
		take("V1-53", "GLOW", { scale = 0.8, Rate = 20 }),
	}),
	point("Rune", nil, { take("V1-45", "Circle", { scale = 2.4, Rate = 1.2, Lifetime = NumberRange.new(1.2, 1.2), color = colors(FIRE1, FIRE2) }) }),
})

-- Frost: an icy wisp with a trail of twinkles, a blue star burst, a cyan spiral in a snowfall.
local ICE1, ICE2 = Color3.fromRGB(220, 246, 255), Color3.fromRGB(90, 190, 255)
stage("Frost", "Cast", nil, { point("Flash", nil, {
	take("V1-75", "Beams", { scale = 0.3, count = 1, Brightness = 4 }),
	take("V1-75", "Circle", { scale = 0.3, count = 1, Brightness = 4 }),
	take("V1-75", "Traces", { scale = 0.3, count = 4 }),
}) })
stage("Frost", "Bolt", nil, {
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
		point("Gusts", Vector3.new(0, 0.6, 0), { take("V1-21", "Swirl", { scale = 1.25, Rate = 4 }) }),
		-- snow thrown up off the ground and falling back
		take("V2-250", 1, { name = "Snow", Rate = 80, Size = NumberSequence.new(0.22), Speed = NumberRange.new(4, 9), Acceleration = Vector3.new(0, -3, 0), Lifetime = NumberRange.new(2.5, 3.5), SpreadAngle = Vector2.new(25, 25), Shape = Enum.ParticleEmitterShape.Disc }),
	})
end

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
stage("Lightning", "Bolt", nil, {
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
	point("Swirl", Vector3.new(0, 0.8, 0), { take("V1-48", "Swirl", { scale = 1.8, Rate = 7 }) }),
	take("V2-2", "TrailElectricity", { name = "Crackle", Rate = 24, Shape = Enum.ParticleEmitterShape.Disc, Size = NumberSequence.new(3), color = colors(VOLT1, VOLT2) }),
})

---------------------------------------------------------------- status effects on enemies (sized for the enemy's box)

local status = folder("Status", library)
put(folder("Burn", status), {
	take("V1-54", "Fire", { Rate = 18 }),
	take("V1-54", "Sparks", { Rate = 22 }),
})
put(folder("Chill", status), {
	take("V2-71", 1, { name = "Mist", Rate = 7, Size = NumberSequence.new(0, 2.4), Lifetime = NumberRange.new(0.8, 1.2), color = colors(ICE1, ICE2) }),
	take("V2-35", 1, { name = "Frost", scale = 0.5, Rate = 16, color = colors(ICE1, ICE2) }),
	take("V2-199", 1, { name = "Glints", scale = 0.4, Rate = 6, color = colors(ICE1), Lifetime = NumberRange.new(0.8, 1.2), SpreadAngle = Vector2.new(180, 180) }),
})
put(folder("Shock", status), {
	take("V2-52", 1, { name = "Crackle", scale = 0.35, Rate = 14, color = colors(Color3.fromRGB(200, 140, 255), VOLT2) }),
	take("V2-49", 1, { name = "Stars", scale = 0.9, Rate = 6 }),
})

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
