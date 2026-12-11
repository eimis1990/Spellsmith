-- Where spells may be cast (wiki/concepts/combat-and-controls.md). studio/build_map.luau marks it on the Map.Lobby
-- folder: a box (attributes NoCastMin, NoCastMax) where spells are off, and inside it the training ground's lawn
-- where they work again: a square (CastCentre, CastHalf: half its size in x and z) since 2026-12-11, or a circle
-- (CastCentre, CastRadius) on a map built before then. Everywhere else, Mission 1 included,
-- spells work. The client uses it to hide the aim and refuse a cast; the server uses it to ignore a cast, so a
-- client cannot cast where it should not. Test Spell from the Spell Forge is not a cast and is not limited by it.
local CastZones = {}

local zone = nil -- { min, max, centre, half or radius } once the map's marks have been read

local function read()
	if zone then
		return zone
	end
	local map = workspace:FindFirstChild("Map")
	local lobby = map and map:FindFirstChild("Lobby")
	if not lobby then
		return nil
	end
	local min, max = lobby:GetAttribute("NoCastMin"), lobby:GetAttribute("NoCastMax")
	local centre, radius, half = lobby:GetAttribute("CastCentre"), lobby:GetAttribute("CastRadius"), lobby:GetAttribute("CastHalf")
	if typeof(min) == "Vector3" and typeof(max) == "Vector3" and typeof(centre) == "Vector3" then
		if typeof(half) == "Vector3" then
			zone = { min = min, max = max, centre = centre, half = half }
		elseif type(radius) == "number" then
			zone = { min = min, max = max, centre = centre, radius = radius }
		end
	end
	return zone -- a map without the marks (or not loaded yet) is read again next time
end

-- Whether a character standing at position may cast.
function CastZones.canCast(position)
	local z = read()
	if not z then
		return true
	end
	local inBox = position.X >= z.min.X and position.X <= z.max.X and position.Y >= z.min.Y and position.Y <= z.max.Y
		and position.Z >= z.min.Z and position.Z <= z.max.Z
	if not inBox then
		return true
	end
	local dx, dz = position.X - z.centre.X, position.Z - z.centre.Z
	if z.half then
		return math.abs(dx) <= z.half.X and math.abs(dz) <= z.half.Z
	end
	return dx * dx + dz * dz <= z.radius * z.radius
end

return CastZones
