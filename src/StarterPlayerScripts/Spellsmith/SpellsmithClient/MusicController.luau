-- Background music (wiki/concepts/audio.md): one looping track for the lobby and one for each mission (since 2026-12-13;
-- until then every mission played Mission 1's), crossfaded when the player walks (or is moved by the portal) from one
-- to the other. On a run the player's Mission attribute picks the mission's track; without one, the track follows the
-- player's position: north of the lobby's gate wall is Mission 1. Once each mission is its own place, each place plays
-- its own track.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Audio = require(script.Parent:WaitForChild("AudioAssets"))

local Music = {}

local VOLUME = 0.3 -- each track is levelled to about -18 dBFS; this sits it under the spell sounds
local FADE = 2.5 -- seconds for a crossfade
local MISSION_Z = -1500 -- halfway between the lobby (z >= -41) and Mission 1 (z <= -3041, studio/build_map.luau)
local MARGIN = 1 -- studs either side of the line before the track changes, so standing on it never flickers

local tracks = {}
local current
local root

-- Both tracks play through one group, so a heavy spell can duck the music under its landing (Music.duck) without
-- touching the crossfade between them.
local group = Instance.new("SoundGroup")
group.Name = "SpellsmithMusic"
group.Volume = 1
group.Parent = SoundService
local duckToken

-- Drops the music to `level` (0-1) at once, holds it `hold` seconds and brings it back over `release` seconds. A deeper
-- duck while one is on takes over; a shallower one is ignored.
function Music.duck(level, hold, release)
	if level >= 1 or (duckToken and level > group.Volume) then
		return
	end
	local token = {}
	duckToken = token
	TweenService:Create(group, TweenInfo.new(0.05), { Volume = level }):Play()
	task.delay(hold, function()
		if duckToken == token then
			TweenService:Create(group, TweenInfo.new(release, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 1 }):Play()
			task.delay(release, function()
				if duckToken == token then
					duckToken = nil
				end
			end)
		end
	end)
end

local function track(name, id)
	local s = Instance.new("Sound")
	s.Name = "Music_" .. name
	s.SoundId = id
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = group
	s.Parent = SoundService
	tracks[name] = s
	return s
end

-- getRoot() returns the local character's HumanoidRootPart, or nil while there is none.
function Music.init(getRoot)
	root = getRoot
	for name, id in pairs(Audio.music) do
		track(name, id)
	end
end

local function want()
	local mission = Players.LocalPlayer and Players.LocalPlayer:GetAttribute("Mission")
	if mission then
		-- each mission its own track (since 2026-12-13), Mission 1's for one that has none
		local name = "mission" .. tostring(mission)
		return if tracks[name] then name else "mission1"
	end
	local r = root()
	if not r then
		return current or "lobby"
	end
	local z = r.Position.Z
	if z < MISSION_Z - MARGIN then
		return "mission1"
	elseif z > MISSION_Z + MARGIN then
		return "lobby"
	end
	return current or "lobby"
end

-- Every frame, from the client's frame loop.
function Music.update(dt)
	current = want()
	local step = VOLUME * dt / FADE
	for name, s in pairs(tracks) do
		local target = name == current and VOLUME or 0
		if target > 0 and not s.IsPlaying then
			if s.TimePosition > 0 then
				s:Resume() -- carry on where the track was left
			else
				s:Play()
			end
		end
		if s.Volume < target then
			s.Volume = math.min(target, s.Volume + step)
		elseif s.Volume > target then
			s.Volume = math.max(target, s.Volume - step)
			if s.Volume == 0 and s.IsPlaying then
				s:Pause()
			end
		end
	end
end

return Music
