-- The look an enchanted item takes on in the world (wiki/concepts/gear-and-enchanting.md, since 2026-12-16), in its
-- grade's colour (Config.Enchant.grades): Enchanted (+1 to +4) shows nothing yet; Glowing (+5) a soft orb of light and
-- sparkles round the crown; Radiant (+10) a bigger orb, more sparkles and a light; Blazing (+15) and Ascended (+20)
-- also a stream of sparks rising from it, the most at +20. On a cape the sparkles and sparks come off its cloth. The
-- server puts it on the wand or staff in hand (Main's hold, at its crown) and on the worn cape (CapeService.dress), so
-- every player sees it; the Wizard Gear window shows the same grades in its colours. Textures: Roblox's own sparkle and
-- the game's uploaded round glow (UIAssets' glow_round).
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Spellsmith"):WaitForChild("Config"))

local EnchantGlow = {}

local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"
local ORB = "rbxassetid://120987172817088" -- glow_round
-- by the grade's place in Config.Enchant.grades: the orb's size and rate (none on a cape), sparkles a second and their
-- size, the light's brightness and range, and the rising sparks a second
local LOOKS = {
	[2] = { orb = 1.3, orbRate = 5, rate = 9, size = 0.5 },
	[3] = { orb = 1.8, orbRate = 7, rate = 16, size = 0.6, light = 1.6, range = 8 },
	[4] = { orb = 2.3, orbRate = 9, rate = 24, size = 0.7, light = 2.2, range = 10, aura = 14 },
	[5] = { orb = 2.9, orbRate = 12, rate = 34, size = 0.8, light = 3, range = 12, aura = 26 },
}
local NAMES = { "EnchantOrb", "EnchantGlow", "EnchantAura", "EnchantLight" }

local function clear(part)
	for _, name in NAMES do
		local old = part:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
end

local function emitter(part, name, props)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.LightEmission = 1
	e.LightInfluence = 0
	for k, v in props do
		e[k] = v
	end
	e.Parent = part
	return e
end

local function sequence(points)
	local keys = {}
	for _, p in points do
		table.insert(keys, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(keys)
end

-- Puts the look of enchant `level` on `part`, in place of any it had: kind "crown" (a wand's or staff's Tip: the orb and
-- everything at that point) or "cape" (the cape's cloth: sparkles over its box, no orb).
function EnchantGlow.apply(part, level, kind)
	if not part then
		return
	end
	clear(part)
	local grade, index = Config.enchantGrade(level or 0)
	local look = LOOKS[index]
	if not grade or not look then
		return
	end
	local cape = kind == "cape"
	local white = grade.color:Lerp(Color3.new(1, 1, 1), 0.6)
	if not cape then
		emitter(part, "EnchantOrb", {
			Texture = ORB, Color = ColorSequence.new(white, grade.color), Rate = look.orbRate,
			Lifetime = NumberRange.new(0.45, 0.7), Speed = NumberRange.new(0, 0.2), LockedToPart = true,
			Size = sequence({ { 0, look.orb * 0.6 }, { 0.4, look.orb }, { 1, look.orb * 0.8 } }),
			Transparency = sequence({ { 0, 0.55 }, { 0.4, 0.35 }, { 1, 1 } }),
		})
	end
	local s = look.size * (if cape then 1.3 else 1)
	emitter(part, "EnchantGlow", {
		Texture = SPARKLES, Color = ColorSequence.new(white, grade.color), Rate = look.rate * (if cape then 1.5 else 1),
		Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(0.6, 1.8), SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120),
		Size = sequence({ { 0, 0 }, { 0.2, s }, { 1, 0 } }), Transparency = sequence({ { 0, 0 }, { 1, 0.5 } }),
	})
	if look.aura then
		emitter(part, "EnchantAura", {
			Texture = SPARKLES, Color = ColorSequence.new(grade.color, white), Rate = look.aura,
			Lifetime = NumberRange.new(0.9, 1.5), Speed = NumberRange.new(2, 3.5), Acceleration = Vector3.new(0, 3, 0),
			SpreadAngle = Vector2.new(35, 35), EmissionDirection = Enum.NormalId.Top, Drag = 0.5,
			Size = sequence({ { 0, s * 0.8 }, { 1, 0 } }), Transparency = sequence({ { 0, 0 }, { 1, 0.7 } }),
		})
	end
	if look.light then
		local light = Instance.new("PointLight")
		light.Name = "EnchantLight"
		light.Color = grade.color
		light.Brightness = look.light
		light.Range = look.range
		light.Shadows = false
		light.Parent = part
	end
end

return EnchantGlow
