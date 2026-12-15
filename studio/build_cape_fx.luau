-- Run in Studio Edit mode, after src/ is in the place. Builds ReplicatedStorage.SpellsmithCapeFX, the wizard capes'
-- moving parts and particles (wiki/entities/wizard-capes.md), which every client hangs on every cape it sees
-- (Capes.luau, CapeLooks.luau):
--   Props.<Star|Gear|Shard|Dial|HandLong|HandShort>  the moving parts' meshes, from the model assets/models/capes/
--                                                    props.py made (CapeData.props), anchored and plain
--   <cape id>.Cloth   emitters put in the cape's mesh: they fill its box, so they sparkle all over the cape
--   <cape id>.Hem     emitters put on the hem's three bones (L4, M4, R4): they fall or roll off the hem
--   Void.Wisp         the beam the Void Shroud's tendrils are drawn with
-- Like studio/build_vfx.luau, it holds only choices: which emitter of which copied pack piece
-- (ServerStorage.Spellsmith.VFXSource, never in the repo), at what rate, size, colour and life. Emitters marked
-- with no Source use Roblox's own sparkle texture.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InsertService = game:GetService("InsertService")
local storage = game:GetService("ServerStorage"):WaitForChild("Spellsmith")
local source = assert(storage:FindFirstChild("VFXSource"), "ServerStorage.Spellsmith.VFXSource is missing")
local Data = require(storage.CapeData:Clone())

local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"
-- drawn by tools/vfx/cape_particle_sprites.py (white on transparent, tinted here), uploaded 2026-12-14
local PETAL = "rbxassetid://112989490532842"
local FEATHER = "rbxassetid://107103902613661"

local function emitterOf(id, which)
	for _, model in source:GetChildren() do
		if model:GetAttribute("Source") == id then
			local n = 0
			for _, d in model:GetDescendants() do
				if d:IsA("ParticleEmitter") then
					n += 1
					if d.Name == which or n == which then
						return d
					end
				end
			end
		end
	end
	error("VFXSource has no emitter " .. tostring(which) .. " in " .. id)
end

local function seq(...)
	local v = { ... }
	if #v == 1 then
		return NumberSequence.new(v[1])
	end
	local points = {}
	for i, x in v do
		table.insert(points, NumberSequenceKeypoint.new((i - 1) / (#v - 1), x))
	end
	return NumberSequence.new(points)
end

local function colors(a, b)
	return ColorSequence.new(a, b or a)
end

-- An emitter from a pack piece (src = { id, which }) or Roblox's sparkle, with every listed property set.
local function emitter(name, src, props)
	local pe
	if src then
		pe = emitterOf(src[1], src[2]):Clone()
		for _, c in pe:GetChildren() do
			c:Destroy()
		end
	else
		pe = Instance.new("ParticleEmitter")
		pe.Texture = SPARKLES
	end
	pe.Name = name
	pe.Enabled = true
	pe.LockedToPart = false
	pe.EmissionDirection = Enum.NormalId.Top
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Drag = 0
	pe.VelocityInheritance = 0
	for k, v in props do
		pe[k] = v
	end
	pe:SetAttribute("BaseRate", pe.Rate) -- Capes.luau raises it while the wearer levitates
	return pe
end

local C = Color3.fromRGB
local LOOKS = {
	Ember = {
		Cloth = {
			emitter("Embers", nil, { Rate = 5, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(0.4, 1),
				Acceleration = Vector3.new(0, 1.6, 0), Size = seq(0.14, 0), Color = colors(C(255, 200, 90), C(255, 80, 30)),
				LightEmission = 1, LightInfluence = 0, Transparency = seq(0.1, 0.9) }),
		},
	},
	Frost = {
		Hem = {
			emitter("Snow", { "V2-250", "Snow" }, { Rate = 1.2, Lifetime = NumberRange.new(1.5, 2.5),
				Speed = NumberRange.new(0.2, 0.6), Acceleration = Vector3.new(0, -1.2, 0), Size = seq(0.16, 0.1),
				Color = colors(C(240, 250, 255)), LightEmission = 0.6, LightInfluence = 0.3 }),
		},
	},
	Wildwood = {
		Cloth = {
			emitter("Fireflies", { "V2-224", "Fireflies" }, { Rate = 2.5, Lifetime = NumberRange.new(2, 4),
				Speed = NumberRange.new(0.15, 0.5), Acceleration = Vector3.new(0, 0.2, 0), Size = seq(0, 0.12, 0.05, 0.12, 0),
				Color = colors(C(230, 255, 120)), LightEmission = 1, LightInfluence = 0, Transparency = seq(0) }),
		},
	},
	Astral = {
		Cloth = {
			emitter("Stardust", { "V2-103", "Stars" }, { Rate = 4, Lifetime = NumberRange.new(1.2, 2),
				Speed = NumberRange.new(0.1, 0.35), Acceleration = Vector3.zero, Size = seq(0, 0.24, 0),
				Color = colors(C(255, 230, 160), C(210, 200, 255)), LightEmission = 1, LightInfluence = 0,
				Transparency = seq(0), RotSpeed = NumberRange.new(-60, 60) }),
		},
	},
	Storm = {
		Cloth = {
			emitter("Zaps", { "V2-114", "Zaps" }, { Rate = 2, Size = seq(0.7, 0.4), Speed = NumberRange.new(0, 0),
				Color = colors(C(190, 225, 255)), LightEmission = 1, LightInfluence = 0, Acceleration = Vector3.zero }),
		},
		Hem = {
			emitter("Cloud", { "V2-209", "CloudStuffs" }, { Rate = 1.2, Lifetime = NumberRange.new(1.5, 2.5),
				Speed = NumberRange.new(0.2, 0.6), Acceleration = Vector3.new(0, -0.3, 0), Size = seq(0.6, 1.5),
				Color = colors(C(130, 136, 150), C(90, 94, 108)), Transparency = seq(0.45, 1), LightEmission = 0,
				LightInfluence = 1, RotSpeed = NumberRange.new(-20, 20) }),
		},
	},
	Tide = {
		Cloth = {
			emitter("Bubbles", { "V2-202", 1 }, { Rate = 5, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(0.2, 0.5),
				Acceleration = Vector3.new(0, 1.8, 0), Size = seq(0.08, 0.18), Color = colors(C(220, 250, 255)),
				LightEmission = 0.4, LightInfluence = 0.5, Transparency = seq(0.2, 0.8) }),
		},
		Hem = {
			emitter("Drips", { "V2-25", "Droplets" }, { Rate = 3, Lifetime = NumberRange.new(0.6, 1),
				Speed = NumberRange.new(0, 0.4), Acceleration = Vector3.new(0, -14, 0), Size = seq(0.09, 0.05),
				Color = colors(C(150, 230, 240)), LightEmission = 0.3, LightInfluence = 0.6 }),
		},
	},
	Holo = {
		Cloth = {
			emitter("Prism", { "V2-199", 1 }, { Rate = 8, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(0.1, 0.4),
				Acceleration = Vector3.zero, Size = seq(0, 0.16, 0), LightEmission = 1, LightInfluence = 0,
				Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(140, 230, 255)), ColorSequenceKeypoint.new(0.5, C(255, 170, 240)),
					ColorSequenceKeypoint.new(1, C(255, 240, 160)) }) }),
			emitter("GlitchR", { "V2-37", "ParticleEmitterR" }, { Rate = 2.5, Size = seq(0.16), Color = colors(C(255, 90, 160)) }),
			emitter("GlitchB", { "V2-37", "ParticleEmitterB" }, { Rate = 2.5, Size = seq(0.16), Color = colors(C(90, 200, 255)) }),
		},
	},
	Void = {
		Cloth = {
			emitter("Shadow", { "V2-21", 3 }, { Rate = 4, Lifetime = NumberRange.new(0.8, 1.2), Speed = NumberRange.new(0.3, 0.6),
				Acceleration = Vector3.new(0, -0.4, 0), Size = seq(1.2, 0), Color = colors(C(40, 0, 70), C(0, 0, 0)),
				Transparency = seq(0.45, 1), LightEmission = 0, LightInfluence = 1 }),
			emitter("Motes", { "V2-191", "Stars" }, { Rate = 5, Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(0.2, 0.5),
				Acceleration = Vector3.new(0, 0.5, 0), Size = seq(0, 0.18, 0), Color = colors(C(220, 150, 255), C(150, 60, 255)),
				LightEmission = 1, LightInfluence = 0, Transparency = seq(0) }),
		},
		Hem = {
			emitter("Smoke", { "V1-88", "SMOKE" }, { Rate = 2.5, Lifetime = NumberRange.new(1.2, 1.8), Speed = NumberRange.new(0.2, 0.5),
				Acceleration = Vector3.new(0, -0.6, 0), Size = seq(0.5, 1.6), Color = colors(C(60, 20, 90), C(10, 0, 20)),
				Transparency = seq(0.4, 1), LightEmission = 0, LightInfluence = 1, RotSpeed = NumberRange.new(-30, 30) }),
		},
	},
	Chrono = {
		Cloth = {
			emitter("GoldDust", { "V2-18", 1 }, { Rate = 10, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(0.05, 0.2),
				Acceleration = Vector3.new(0, 0.3, 0), Size = seq(0.07), Color = colors(C(255, 220, 130), C(255, 180, 60)),
				LightEmission = 1, LightInfluence = 0 }),
			emitter("Glint", { "V1-35", "Shine" }, { Rate = 1.2, Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(0, 0),
				Acceleration = Vector3.zero, Size = seq(0, 0.5, 0), Color = colors(C(255, 240, 190)), LightEmission = 1,
				LightInfluence = 0 }),
		},
	},
}

-- the capes of 2026-12-14, tiers XI to XX
local function seqKeys(points)
	local k = {}
	for _, pt in points do
		table.insert(k, NumberSequenceKeypoint.new(pt[1], pt[2]))
	end
	return NumberSequence.new(k)
end
local function custom(name, texture, props)
	local pe = emitter(name, nil, props)
	pe.Texture = texture
	return pe
end
LOOKS.Sakura = {
	Cloth = {
		custom("Petals", PETAL, { Rate = 3.5, Lifetime = NumberRange.new(2.2, 3.4), Speed = NumberRange.new(0.2, 0.6),
			Acceleration = Vector3.new(0.5, -0.9, 0.3), Drag = 0.6, Size = seq(0.17, 0.13), Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-90, 90), Color = colors(C(255, 196, 222), C(255, 150, 196)), LightEmission = 0.35,
			LightInfluence = 0.6, Transparency = seqKeys({ { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }) }),
		emitter("Glow", { "V2-199", 1 }, { Rate = 3, Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(0.05, 0.2),
			Acceleration = Vector3.zero, Size = seq(0, 0.14, 0), Color = colors(C(255, 220, 236)), LightEmission = 1, LightInfluence = 0 }),
	},
}
LOOKS.Phoenix = {
	Cloth = {
		emitter("Embers", nil, { Rate = 9, Lifetime = NumberRange.new(1, 1.7), Speed = NumberRange.new(0.5, 1.2),
			Acceleration = Vector3.new(0, 2.4, 0), Size = seq(0.16, 0), Color = colors(C(255, 220, 110), C(255, 80, 20)),
			LightEmission = 1, LightInfluence = 0, Transparency = seq(0.05, 0.9) }),
	},
	Hem = {
		custom("Feathers", FEATHER, { Rate = 0.9, Lifetime = NumberRange.new(1.6, 2.4), Speed = NumberRange.new(0.2, 0.5),
			Acceleration = Vector3.new(0, -0.8, 0.4), Drag = 0.8, Size = seq(0.3, 0.22), Rotation = NumberRange.new(-40, 40),
			RotSpeed = NumberRange.new(-60, 60), Color = colors(C(255, 200, 90), C(255, 90, 30)), LightEmission = 0.7,
			LightInfluence = 0.3, Transparency = seqKeys({ { 0, 0.1 }, { 0.75, 0.25 }, { 1, 1 } }) }),
		emitter("Sparks", { "V1-54", "Sparks" }, { Rate = 3, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(0.6, 1.4),
			Acceleration = Vector3.new(0, 3, 0), Size = seq(0.12, 0), Color = colors(C(255, 230, 140), C(255, 120, 30)),
			LightEmission = 1, LightInfluence = 0 }),
	},
}
LOOKS.Aurora = {
	Cloth = {
		emitter("Shimmer", { "V2-199", 1 }, { Rate = 6, Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(0.1, 0.3),
			Acceleration = Vector3.new(0, 0.3, 0), Size = seq(0, 0.16, 0), LightEmission = 1, LightInfluence = 0,
			Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(120, 255, 210)), ColorSequenceKeypoint.new(0.5, C(170, 130, 255)),
				ColorSequenceKeypoint.new(1, C(255, 150, 220)) }) }),
	},
	Hem = {
		emitter("Snow", { "V2-250", "Snow" }, { Rate = 1.4, Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(0.2, 0.6),
			Acceleration = Vector3.new(0, -1.1, 0), Size = seq(0.15, 0.09), Color = colors(C(236, 250, 255)), LightEmission = 0.7,
			LightInfluence = 0.3 }),
	},
}
LOOKS.Abyss = {
	Cloth = {
		emitter("Bubbles", { "V2-202", 1 }, { Rate = 4, Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(0.2, 0.5),
			Acceleration = Vector3.new(0, 1.6, 0), Size = seq(0.07, 0.16), Color = colors(C(170, 250, 255)), LightEmission = 0.6,
			LightInfluence = 0.3, Transparency = seq(0.2, 0.85) }),
		emitter("Glints", { "V2-191", "Stars" }, { Rate = 5, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(0.1, 0.3),
			Acceleration = Vector3.zero, Size = seq(0, 0.15, 0), Color = colors(C(90, 255, 230), C(150, 120, 255)), LightEmission = 1,
			LightInfluence = 0, Transparency = seq(0) }),
	},
}
LOOKS.Dragon = {
	Cloth = {
		emitter("Ash", nil, { Rate = 6, Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(0.3, 0.8),
			Acceleration = Vector3.new(0, 1.4, 0), Size = seq(0.12, 0), Color = colors(C(255, 180, 70), C(255, 70, 20)),
			LightEmission = 1, LightInfluence = 0, Transparency = seq(0.1, 0.9) }),
	},
	Hem = {
		emitter("Smoke", { "V1-91", "SMOKE" }, { Rate = 1.6, Lifetime = NumberRange.new(1.2, 1.8), Speed = NumberRange.new(0.2, 0.5),
			Acceleration = Vector3.new(0, 0.6, 0), Size = seq(0.4, 1.3), Color = colors(C(70, 56, 50), C(30, 24, 22)),
			Transparency = seq(0.55, 1), LightEmission = 0, LightInfluence = 1, RotSpeed = NumberRange.new(-25, 25) }),
	},
}
LOOKS.Geode = {
	Cloth = {
		emitter("Glint", { "V1-35", "Shine" }, { Rate = 1.6, Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(0, 0),
			Acceleration = Vector3.zero, Size = seq(0, 0.55, 0), Color = colors(C(230, 180, 255)), LightEmission = 1, LightInfluence = 0 }),
		emitter("Sparkles", { "V2-190", 1 }, { Rate = 4, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(0.1, 0.3),
			Acceleration = Vector3.new(0, 0.2, 0), Size = seq(0, 0.13, 0), Color = colors(C(200, 130, 255), C(255, 190, 255)),
			LightEmission = 1, LightInfluence = 0 }),
	},
}
LOOKS.Phantom = {
	Cloth = {
		emitter("Mist", { "V2-21", 3 }, { Rate = 3, Lifetime = NumberRange.new(0.9, 1.4), Speed = NumberRange.new(0.2, 0.5),
			Acceleration = Vector3.new(0, 0.5, 0), Size = seq(0.9, 0), Color = colors(C(140, 255, 240), C(160, 130, 255)),
			Transparency = seq(0.55, 1), LightEmission = 0.6, LightInfluence = 0.4 }),
	},
	Hem = {
		emitter("Wisps", { "V1-88", "SMOKE" }, { Rate = 2.5, Lifetime = NumberRange.new(1.2, 1.8), Speed = NumberRange.new(0.2, 0.5),
			Acceleration = Vector3.new(0, 0.4, 0), Size = seq(0.4, 1.4), Color = colors(C(120, 230, 230), C(60, 90, 140)),
			Transparency = seq(0.5, 1), LightEmission = 0.5, LightInfluence = 0.5, RotSpeed = NumberRange.new(-30, 30) }),
	},
}
LOOKS.Eclipse = {
	Cloth = {
		emitter("GoldDust", { "V2-18", 1 }, { Rate = 10, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(0.05, 0.2),
			Acceleration = Vector3.new(0, 0.3, 0), Size = seq(0.07), Color = colors(C(255, 220, 130), C(255, 140, 50)),
			LightEmission = 1, LightInfluence = 0 }),
		emitter("Glint", { "V1-35", "Shine" }, { Rate = 1.4, Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(0, 0),
			Acceleration = Vector3.zero, Size = seq(0, 0.6, 0), Color = colors(C(255, 236, 180)), LightEmission = 1, LightInfluence = 0 }),
	},
	Hem = {
		emitter("Cinders", nil, { Rate = 3, Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(0.3, 0.7),
			Acceleration = Vector3.new(0, 1.5, 0), Size = seq(0.1, 0), Color = colors(C(255, 170, 60), C(255, 60, 20)),
			LightEmission = 1, LightInfluence = 0 }),
	},
}
LOOKS.Nebula = {
	Cloth = {
		emitter("Nebula", { "V2-191", "Nebulea1" }, { Rate = 1.4, Lifetime = NumberRange.new(1.4, 2.2), Speed = NumberRange.new(0.1, 0.3),
			Acceleration = Vector3.zero, Size = seq(0.6, 1.2), Color = colors(C(230, 90, 220), C(70, 200, 240)),
			Transparency = seq(0.7, 1), LightEmission = 1, LightInfluence = 0, RotSpeed = NumberRange.new(-20, 20) }),
		emitter("Stars", { "V2-191", "Stars" }, { Rate = 7, Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(0.1, 0.35),
			Acceleration = Vector3.zero, Size = seq(0, 0.18, 0), Color = colors(C(255, 245, 255), C(200, 170, 255)),
			LightEmission = 1, LightInfluence = 0, Transparency = seq(0) }),
	},
}
LOOKS.Archmage = {
	Cloth = {
		emitter("Sparkles", { "V2-199", 1 }, { Rate = 7, Lifetime = NumberRange.new(0.9, 1.5), Speed = NumberRange.new(0.1, 0.35),
			Acceleration = Vector3.new(0, 0.4, 0), Size = seq(0, 0.17, 0), LightEmission = 1, LightInfluence = 0,
			Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 225, 140)), ColorSequenceKeypoint.new(1, C(210, 150, 255)) }) }),
		emitter("GoldDust", { "V2-18", 1 }, { Rate = 8, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(0.05, 0.2),
			Acceleration = Vector3.new(0, 0.3, 0), Size = seq(0.07), Color = colors(C(255, 220, 130)), LightEmission = 1, LightInfluence = 0 }),
	},
}

local folder = Instance.new("Folder")
folder.Name = "SpellsmithCapeFX"

-- the moving parts' meshes
local props = Instance.new("Folder")
props.Name = "Props"
props.Parent = folder
local asset = InsertService:LoadAsset(Data.props)
local made = {}
for _, part in asset:GetDescendants() do
	if part:IsA("MeshPart") then
		local p = part:Clone()
		-- where the mesh's middle sits from the point it turns about (the model was made round that point)
		p:SetAttribute("Center", part.Position)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = true, false, false, false, false, true
		p.CFrame = CFrame.new() * part.CFrame.Rotation
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = props
		table.insert(made, string.format("%s %s", p.Name, tostring(p.Size)))
	end
end
asset:Destroy()

for id, look in LOOKS do
	local f = Instance.new("Folder")
	f.Name = id
	for kind, list in look do
		local k = Instance.new("Folder")
		k.Name = kind
		for _, pe in list do
			pe.Parent = k
		end
		k.Parent = f
	end
	f.Parent = folder
end

-- the Void Shroud's tendrils: a soft wisp of smoke along a beam
local wisp = Instance.new("Beam")
wisp.Name = "Wisp"
wisp.Texture = emitterOf("V1-88", "SMOKE").Texture
wisp.TextureMode = Enum.TextureMode.Stretch
wisp.TextureSpeed = 0.6
wisp.Color = ColorSequence.new(C(200, 120, 255), C(90, 30, 170))
wisp.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.7, 0.4),
	NumberSequenceKeypoint.new(1, 1) })
wisp.LightEmission = 0.8
wisp.LightInfluence = 0.2
wisp.Width0, wisp.Width1 = 0.75, 0.12
wisp.Segments = 16
wisp.FaceCamera = true
wisp.Parent = folder.Void

local old = ReplicatedStorage:FindFirstChild("SpellsmithCapeFX")
if old then
	old:Destroy()
end
folder.Parent = ReplicatedStorage
table.sort(made)
return "ok: cape fx\n" .. table.concat(made, "\n")
