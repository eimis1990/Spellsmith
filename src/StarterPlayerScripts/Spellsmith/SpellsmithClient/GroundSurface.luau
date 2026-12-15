-- Samples walkable floor height under a ground circle or spell effect (wiki/concepts/effects-and-audio.md).
-- Sampling both the centre and points across the circle's footprint ensures ground magic ornaments,
-- discs and runes float cleanly above grass, solid paths, stone plazas, bridges and raised dais tiles
-- instead of clipping underneath paths that sit slightly above y = 0.
local GroundSurface = {}

local params
local cachedGround

local function getParams()
	local map = workspace:FindFirstChild("Map")
	local ground = map and map:FindFirstChild("Ground")
	if not params or cachedGround ~= ground then
		cachedGround = ground
		params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.RespectCanCollide = true
		local list = { workspace.Terrain }
		if ground then
			table.insert(list, ground)
		end
		params.FilterDescendantsInstances = list
	end
	return params
end

local DOWN = Vector3.new(0, -56, 0)
local OFFSETS = {
	{ 0.85, 0 }, { -0.85, 0 }, { 0, 0.85 }, { 0, -0.85 },
	{ 0.6, 0.6 }, { -0.6, 0.6 }, { 0.6, -0.6 }, { -0.6, -0.6 },
	{ 0.42, 0 }, { -0.42, 0 }, { 0, 0.42 }, { 0, -0.42 },
}

-- Returns the highest walkable floor Y across the circle (x, z, radius), ignoring vertical surfaces
-- and steps taller than MAX_STEP above the centre so walls and ledges never pull a circle upward.
local MAX_STEP = 1.6

function GroundSurface.height(pos, radius)
	local rp = getParams()
	local castY = math.max(pos.Y, 0) + 28
	local function sample(x, z)
		local hit = workspace:Raycast(Vector3.new(x, castY, z), DOWN, rp)
		if hit and hit.Normal.Y >= 0.7 then
			return hit.Position.Y
		end
		return nil
	end

	local centerY = sample(pos.X, pos.Z) or 0
	local best = centerY
	if radius and radius > 0.5 then
		local cap = centerY + MAX_STEP
		for _, o in ipairs(OFFSETS) do
			local y = sample(pos.X + o[1] * radius, pos.Z + o[2] * radius)
			if y and y > best and y <= cap then
				best = y
			end
		end
	end
	return best
end

function GroundSurface.at(pos, radius, lift)
	return Vector3.new(pos.X, GroundSurface.height(pos, radius) + (lift or 0.1), pos.Z)
end

return GroundSurface
