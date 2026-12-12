-- The look of a mission run (wiki/concepts/missions.md) and of the Battle Arena (wiki/concepts/battle-arena.md): its sky
-- and lighting. While the lobby and the missions share
-- a place they share one Lighting, whose own settings are the lobby's (studio/build_map.luau). So the client swaps the
-- look itself: while the local player's "Mission" attribute names a mission whose Config entry has a look, its sky,
-- Lighting properties, Atmosphere and colour grade replace the place's; when the run ends the place's come back. Only
-- this client's Lighting changes. Once each mission is its own place, its look can live in that place instead.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))

local MissionLook = {}

local FACES = { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" }

local saved = nil -- what the place had before a mission's look was put on: { sky, atmosphere, lighting = {}, grade = {} }
local made = {} -- instances this module made for the look on show

local function restore()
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
