-- Where spells may be cast (wiki/concepts/combat-and-controls.md). studio/build_map.luau marks it on the Map.Lobby
-- folder: a box (attributes NoCastMin, NoCastMax) where spells are off, and inside it the training grounds' lawns
-- where they work again: rectangles (CastCentre and CastHalf, half the size in x and z, for the first; CastCentre2 and
-- CastHalf2 for the second, and so on: four since 2026-12-12, one square on 2026-12-11), or a circle (CastCentre,
-- CastRadius) on a map built before 2026-12-11. studio/build_arena.luau marks the Battle Arena on Map.Arena
-- (ArenaCentre, RingRadius, ArenaRadius): within ArenaRadius of its centre spells work only inside the ring, never in
-- the safe zone round it (wiki/concepts/battle-arena.md). Everywhere else, Mission 1 included, spells work. The client
-- uses it to hide the aim and refuse a cast; the server uses it to ignore a cast, so a client cannot cast where it
-- should not. Test Spell from the Spell Forge is not a cast and is not limited by it.
local CastZones = {}

local zone = nil -- { min, max, areas = { { centre, half or radius }, ... } } once the map's marks have been read
local arena = nil -- { centre, ring, radius } once the arena's marks have been read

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
	if typeof(min) ~= "Vector3" or typeof(max) ~= "Vector3" then
		return nil -- a map without the marks (or not loaded yet) is read again next time
	end
	local areas = {}
	for i = 1, 99 do
		local suffix = i > 1 and tostring(i) or ""
		local centre, half = lobby:GetAttribute("CastCentre" .. suffix), lobby:GetAttribute("CastHalf" .. suffix)
		local radius = lobby:GetAttribute("CastRadius" .. suffix)
		if typeof(centre) ~= "Vector3" then
			break
		elseif typeof(half) == "Vector3" then
			table.insert(areas, { centre = centre, half = half })
		elseif type(radius) == "number" then
			table.insert(areas, { centre = centre, radius = radius })
		end
	end
	if #areas > 0 then
		zone = { min = min, max = max, areas = areas }
	end
	return zone
end

local function readArena()
	if arena then
		return arena
	end
	local map = workspace:FindFirstChild("Map")
	local folder = map and map:FindFirstChild("Arena")
	local centre = folder and folder:GetAttribute("ArenaCentre")
	local ring, radius = folder and folder:GetAttribute("RingRadius"), folder and folder:GetAttribute("ArenaRadius")
	if typeof(centre) == "Vector3" and type(ring) == "number" and type(radius) == "number" then
		arena = { centre = centre, ring = ring, radius = radius }
	end
	return arena
end

-- The Battle Arena's marks: { centre, ring, radius }, or nil in a place without it.
function CastZones.arena()
	return readArena()
end

-- How far position is from the arena's centre, across the ground, or nil without an arena.
function CastZones.arenaDistance(position)
	local a = readArena()
	if not a then
		return nil
	end
	return Vector3.new(position.X - a.centre.X, 0, position.Z - a.centre.Z).Magnitude
end

-- Whether position is in the Battle Arena (its ring or its safe zone).
function CastZones.inArena(position)
	local d = CastZones.arenaDistance(position)
	return d ~= nil and d <= arena.radius
end

-- Whether position is inside the arena's ring, where players fight.
function CastZones.inRing(position)
	local d = CastZones.arenaDistance(position)
	return d ~= nil and d <= arena.ring
end

-- Whether a character standing at position may cast.
function CastZones.canCast(position)
	local d = CastZones.arenaDistance(position)
	if d and d <= arena.radius then
		return d <= arena.ring
	end
	local z = read()
	if not z then
		return true
	end
	local inBox = position.X >= z.min.X and position.X <= z.max.X and position.Y >= z.min.Y and position.Y <= z.max.Y
		and position.Z >= z.min.Z and position.Z <= z.max.Z
	if not inBox then
		return true
	end
	for _, a in ipairs(z.areas) do
		local dx, dz = position.X - a.centre.X, position.Z - a.centre.Z
		if a.half and math.abs(dx) <= a.half.X and math.abs(dz) <= a.half.Z then
			return true
		elseif a.radius and dx * dx + dz * dz <= a.radius * a.radius then
			return true
		end
	end
	return false
end

-- The endless tower's marks (since 2026-12-15; studio/build_tower.luau writes them on Map.Tower, a Folder, so every
-- client has them): { origin = arena 1's centre, gate1, pitch (centre to centre), radius, arenas, entrance (a CFrame:
-- the bridge's south end, facing the tower) }, or nil in a place without the tower.
local tower = nil
function CastZones.tower()
	if tower then
		return tower
	end
	local map = workspace:FindFirstChild("Map")
	local folder = map and map:FindFirstChild("Tower")
	local origin = folder and folder:GetAttribute("Origin")
	if typeof(origin) == "Vector3" then
		tower = { origin = origin, gate1 = folder:GetAttribute("Gate1"), pitch = folder:GetAttribute("Pitch"),
			radius = folder:GetAttribute("Radius"), arenas = folder:GetAttribute("Arenas"), entrance = folder:GetAttribute("Entrance"),
			bank = folder:GetAttribute("Bank") or 16, lobby = folder:GetAttribute("Lobby") or folder:GetAttribute("Entrance") }
	end
	return tower
end

-- The middle of arena i, on its floor.
function CastZones.arenaCentre(i)
	local t = CastZones.tower()
	return t.origin + Vector3.new(0, 0, -t.pitch * (i - 1))
end

-- The arena a position is in: for one north of gate 1 within radius + 8 of the tower's line, the arena whose slot it is
-- in (arena i's runs from gate i to gate i + 1; the strip behind the last gate is slot arenas + 1); else nil.
function CastZones.towerArena(position)
	local t = CastZones.tower()
	if not t or position.Z > t.gate1.Z or math.abs(position.X - t.origin.X) > t.radius + 8 then
		return nil
	end
	local slot = math.floor((t.gate1.Z - position.Z) / t.pitch) + 1
	return if slot <= t.arenas + 1 then slot else nil
end

-- Whether a position is in the tower at all: an arena's slot, or the funnel between the stream's far bank and gate 1.
-- South of the bank a player is back in the lobby (since 2026-12-15 that ends their run: TowerService.luau).
function CastZones.inTower(position)
	local t = CastZones.tower()
	if not t then
		return false
	end
	if CastZones.towerArena(position) then
		return true
	end
	return position.Z > t.gate1.Z and position.Z <= t.bank and math.abs(position.X - t.origin.X) < 40
end

-- What the client says when a cast is refused at position: the arena's safe zone, or the lobby.
function CastZones.refusal(position)
	if CastZones.inArena(position) then
		return "Spells work only inside the arena's ring"
	end
	return "Spells work only in the training ground"
end

return CastZones
