-- The look of a mission run (wiki/concepts/missions.md) and of the Battle Arena (wiki/concepts/battle-arena.md): its sky
-- and lighting. While the lobby and the missions share
-- a place they share one Lighting, whose own settings are the lobby's (studio/build_map.luau). So the client swaps the
-- look itself: while the local player's "Mission" attribute names a mission whose Config entry has a look, its sky,
-- Lighting properties, Atmosphere and colour grade replace the place's; when the run ends the place's come back. Only
-- this client's Lighting changes. Once each mission is its own place, its look can live in that place instead.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))

local MissionLook = {}

local FACES = { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" }

local saved = nil -- what the place had before a mission's look was put on: { sky, atmosphere, lighting = {}, grade = {} }
local made = {} -- instances this module made for the look on show
local swaying = nil -- the aurora's sway while it shows (a RunService connection)

-- A look's aurora (Mission 4's, since 2026-12-17): curtains of green light in the sky round the map, made here on the
-- client so they never stream out. Each curtain is a row of tall ribbons that fade upwards and overlap, each drawn with
-- a soft-sided texture of faint rays (tools/vfx/aurora_texture.py), so the row reads as one sheet of light; the rows sway
-- slowly. spec.centre: the map's middle.
local AURORA_TEXTURE = "rbxassetid://129477789811166" -- tools/vfx/aurora_texture.py, uploaded 2026-12-17
local AURORA_ROWS = { -- the row's middle (x, z from the centre), its length, its bottom and top, its colour at the foot
	{ 0, -620, 1500, 170, 470, Color3.fromRGB(70, 255, 150) },
	{ -380, -470, 900, 210, 430, Color3.fromRGB(60, 240, 190) },
	{ 420, -500, 900, 190, 450, Color3.fromRGB(90, 255, 140) },
	{ -650, 80, 1000, 230, 420, Color3.fromRGB(70, 230, 200) },
	{ 650, 40, 1000, 220, 440, Color3.fromRGB(80, 255, 160) },
}
local function aurora(spec)
	local folder = Instance.new("Folder")
	folder.Name = "MissionAurora"
	local ribbons = {}
	for r, row in ipairs(AURORA_ROWS) do
		local mid = spec.centre + Vector3.new(row[1], 0, row[2])
		-- a row runs across the line from the map's middle, so it faces the players
		local across = Vector3.new(-row[2], 0, row[1]).Unit
		local count = math.floor(row[3] / 70)
		for i = 0, count do
			local t = i / count - 0.5
			local foot = mid + across * (t * row[3])
			local anchor = Instance.new("Part")
			anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow = true, false, false, false, false
			anchor.Transparency, anchor.Size = 1, Vector3.one
			anchor.CFrame = CFrame.new(foot)
			local low, high = Instance.new("Attachment"), Instance.new("Attachment")
			local lift = math.sin(i * 1.7 + r) * 30
			low.Position = Vector3.new(0, row[4] + lift, 0)
			high.Position = Vector3.new(0, row[5] + lift * 0.6, 0)
			low.Parent, high.Parent = anchor, anchor
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = low, high
			beam.FaceCamera = true
			beam.Width0, beam.Width1 = 150, 190
			beam.Segments = 1
			beam.Texture = AURORA_TEXTURE
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.TextureLength = 1
			beam.LightEmission, beam.LightInfluence, beam.Brightness = 1, 0, 2.4
			-- the foot's green, paling to teal and a breath of violet at the top; the ends of a row fade
			local edge = math.abs(t) * 2
			local base = 0.45 + edge * edge * 0.45
			beam.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, row[6]),
				ColorSequenceKeypoint.new(0.55, Color3.fromRGB(90, 220, 230)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 110, 255)),
			})
			beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, math.min(1, base + 0.2)),
				NumberSequenceKeypoint.new(0.12, base),
				NumberSequenceKeypoint.new(0.6, math.min(1, base + 0.22)),
				NumberSequenceKeypoint.new(1, 1),
			})
			beam.Parent = anchor
			anchor.Parent = folder
			table.insert(ribbons, { low = low, high = high, across = across, phase = i * 0.55 + r * 1.3, y0 = low.Position.Y, y1 = high.Position.Y })
		end
	end
	folder.Parent = workspace
	table.insert(made, folder)
	-- the curtains ripple: each ribbon's foot drifts along its row and rises and falls a little, ten times a second
	local acc = 0
	swaying = RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		local now = os.clock() * 0.35
		for _, rb in ribbons do
			local drift = rb.across * (math.sin(now + rb.phase) * 18)
			local rise = math.sin(now * 0.7 + rb.phase * 1.3) * 14
			rb.low.Position = drift + Vector3.new(0, rb.y0 + rise, 0)
			rb.high.Position = drift * 1.6 + Vector3.new(0, rb.y1 + rise * 0.5, 0)
		end
	end)
end

local function restore()
	if swaying then
		swaying:Disconnect()
		swaying = nil
	end
	for _, inst in ipairs(made) do
		inst:Destroy()
	end
	made = {}
	if not saved then
		return
	end
	for k, v in pairs(saved.lighting) do
		Lighting[k] = v
	end
	local grade = Lighting:FindFirstChild("Grade")
	if grade then
		for k, v in pairs(saved.grade) do
			grade[k] = v
		end
	end
	if saved.sky then
		saved.sky.Parent = Lighting
	end
	if saved.atmosphere then
		saved.atmosphere.Parent = Lighting
	end
	saved = nil
end

local function put(look)
	saved = { lighting = {}, grade = {} }
	for k, v in pairs(look.lighting or {}) do
		saved.lighting[k] = Lighting[k]
		Lighting[k] = v
	end
	local grade = Lighting:FindFirstChild("Grade")
	if grade and look.grade then
		for k, v in pairs(look.grade) do
			saved.grade[k] = grade[k]
			grade[k] = v
		end
	end
	if look.sky then
		saved.sky = Lighting:FindFirstChildOfClass("Sky")
		if saved.sky then
			saved.sky.Parent = nil
		end
		local sky = Instance.new("Sky")
		sky.Name = "MissionSky"
		for _, face in ipairs(FACES) do
			sky["Skybox" .. face] = look.sky[face]
		end
		sky.SunAngularSize = look.sky.sun or sky.SunAngularSize
		sky.MoonAngularSize = look.sky.moon or sky.MoonAngularSize
		sky.Parent = Lighting
		table.insert(made, sky)
	end
	-- the place's own Atmosphere (if it has one) makes way for the mission's, or goes while the mission has none
	saved.atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if saved.atmosphere and look.atmosphere then
		saved.atmosphere.Parent = nil
	elseif saved.atmosphere then
		saved.atmosphere = nil -- the mission says nothing about haze: the place's stays
	end
	if look.atmosphere then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Name = "MissionAtmosphere"
		for k, v in pairs(look.atmosphere) do
			atmosphere[k] = v
		end
		atmosphere.Parent = Lighting
		table.insert(made, atmosphere)
	end
	if look.aurora then
		aurora(look.aurora)
	end
end

-- The look to show: the mission's on a run, the Battle Arena's night there (its Arena attribute), else the place's own.
local function apply()
	restore()
	local mission = Config.Missions[Players.LocalPlayer:GetAttribute("Mission")]
	if mission and mission.look then
		put(mission.look)
	elseif Players.LocalPlayer:GetAttribute("Arena") and Config.Arena.look then
		put(Config.Arena.look)
	end
end

function MissionLook.init()
	Players.LocalPlayer:GetAttributeChangedSignal("Mission"):Connect(apply)
	Players.LocalPlayer:GetAttributeChangedSignal("Arena"):Connect(apply)
	apply()
end

return MissionLook
