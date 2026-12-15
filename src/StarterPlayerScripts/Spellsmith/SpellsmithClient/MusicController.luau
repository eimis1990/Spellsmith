-- Background music (wiki/concepts/audio.md): one looping track for the lobby, one for Mission 1, crossfaded when the
-- player walks (or is moved by the portal) from one to the other. While the lobby and Mission 1 share a place, the
-- track follows the player's position: north of the lobby's gate wall is Mission 1. Once each mission is its own
-- place, each place plays its own track.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local Audio = require(script.Parent:WaitForChild("AudioAssets"))

local Music = {}

local VOLUME = 0.3 -- each track is levelled to about -18 dBFS; this sits it under the spell sounds
local FADE = 2.5 -- seconds for a crossfade
local MISSION_Z = -1500 -- halfway between the lobby (z >= -41) and Mission 1 (z <= -3041, studio/build_map.luau)
local MARGIN = 1 -- studs either side of the line before the track changes, so standing on it never flickers

local tracks = {}
local current
local root

local function track(name, id)
	local s = Instance.new("Sound")
	s.Name = "Music_" .. name
	s.SoundId = id
	s.Looped = true
	s.Volume = 0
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
	if Players.LocalPlayer and Players.LocalPlayer:GetAttribute("Mission") then
		return "mission1"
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
