-- Run once in Studio Edit mode (2026-12-14): adds the Cape Hall to the live place exactly as studio/build_map.luau now
-- builds it, without rebuilding the whole lobby (which would also redo every flower and bush the place has differently,
-- wiki/entities/lobby.md). It refuses to run when Map.Lobby.CapeHall is already there.
--   1. takes away the capes' podium, the east wall between z 48 and 80 (two sections and three piers) and the trees that
--      stood where the wing goes
--   2. lays the ground tiles again from x 56 east, with the map script's new rule (the wing paved), its water left alone
--   3. builds the wing's walls (north side, east end, south side) and the hall itself (CapeHall.luau)
--   4. plants the close line of trees round the wing (the map script's seed 47), moves the invisible walls, widens the
--      no-cast box
-- Needs src/ in the place first (ServerStorage.Spellsmith.Kit with the new KitData, CapeHall, Config).
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local storage = ServerStorage.Spellsmith
local Kit = require(storage.Kit:Clone())
local CapeHall = require(storage.CapeHall:Clone())
local Config = require(ReplicatedStorage.Spellsmith.Config:Clone())

local map = workspace:FindFirstChild("Map")
local lobby = map and map:FindFirstChild("Lobby")
assert(lobby, "no Map.Lobby")
if lobby:FindFirstChild("CapeHall") then
	return "refused: the Cape Hall is already built (Map.Lobby.CapeHall)"
end
local ground, forest, bounds = map:FindFirstChild("Ground"), map:FindFirstChild("Forest"), map:FindFirstChild("Bounds")

local EAST_X0, EAST_Z0, EAST_X1, EAST_Z1 = CapeHall.X0, CapeHall.Z0, CapeHall.X1, CapeHall.Z1
local HALF_WIDTH, GATE_Z, LOBBY_Z1, TILE = 64, -40, 96, 8
local report = {}
local function note(fmt, ...)
	table.insert(report, string.format(fmt, ...))
end
local function inEast(x, z, pad)
	pad = pad or 0
	return x >= EAST_X0 - pad and x <= EAST_X1 + pad and z >= EAST_Z0 - pad and z <= EAST_Z1 + pad
end
local function at(x, z, yaw)
	return CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end
local function dist(x, z, cx, cz)
	return math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
end
local frontYaw = CapeHall.frontYaw
local count = 0
local function put(model, parent)
	model.Parent = parent
	count += 1
	if count % 100 == 0 then
		task.wait()
	end
	return model
end

---------------------------------------------------------------- 1. away
local gone = 0
local podium = lobby:FindFirstChild("CapePodium")
if podium then
	podium:Destroy()
	gone += 1
end
for _, m in lobby:GetChildren() do
	if m:IsA("Model") and (m.Name == "lobby_wall" or m.Name == "lobby_wall_pier") then
		local p = m:GetPivot().Position
		if math.abs(p.X - HALF_WIDTH) < 1 and p.Z > 44 and p.Z < 84 then
			m:Destroy()
			gone += 1
		end
	end
end
note("taken away: the podium and %d wall pieces", gone - (podium and 1 or 0))
local felled = 0
for _, t in (forest and forest:GetChildren() or {}) do
	if t:IsA("Model") then
		local p = t:GetPivot().Position
		if inEast(p.X, p.Z, 9) then
			t:Destroy()
			felled += 1
		end
	end
end
note("trees felled in the wing: %d", felled)

---------------------------------------------------------------- 2. ground tiles (the map script's rule)
local M, L, P = 1, 2, 3
local BASE_TILE = { "lc_tile_meadow", "lc_tile_loam", "lc_tile_paver" }
local PAIR = { [M * 4 + L] = "lc_meadow_loam_", [L * 4 + P] = "lc_loam_paver_", [M * 4 + P] = "lc_meadow_paver_" }
local function rotl(m, k)
	return bit32.band(bit32.bor(bit32.lshift(m, k), bit32.rshift(m, 4 - k)), 15)
end
local SHAPE = {}
for base, suffix in pairs({ [1] = "corner", [3] = "edge", [5] = "diagonal", [14] = "inset" }) do
	for k = 0, 3 do
		SHAPE[rotl(base, k)] = SHAPE[rotl(base, k)] or { suffix, k }
	end
end
local SAND_X0, SAND_Z0, SAND_X1, SAND_Z1 = -8, 40, 56, 88
local SAND_GRASS = { { 50, 47, 8 }, { 54, 84, 8 } }
local WING_X0, WING_Z0, WING_X1, WING_Z1 = -176, 32, 0, 160
local LANE_Z = 96
local WATER = { { -64, 16, 32, 32 }, { 32, 8, 64, 40 } }
local function inWater(x, z)
	for _, r in ipairs(WATER) do
		if x > r[1] and x < r[3] and z > r[2] and z < r[4] then
			return true
		end
	end
	return false
end
local function inMain(x, z)
	return math.abs(x) <= HALF_WIDTH and z >= GATE_Z and z <= LOBBY_Z1
end
local function inWing(x, z, pad)
	pad = pad or 0
	return x >= WING_X0 - pad and x <= WING_X1 + pad and z >= WING_Z0 - pad and z <= WING_Z1 + pad
end
local function lobbyMaterial(x, z)
	if x > EAST_X0 and inEast(x, z) then
		return P
	end
	if math.abs(x) <= 8 and z >= 32 and z <= 40 then
		return L
	end
	if x >= WING_X0 + 16 and x <= -8 and math.abs(z - LANE_Z) <= 8 then
		return L
	end
	if x >= SAND_X0 and x <= SAND_X1 and z >= SAND_Z0 and z <= SAND_Z1 and not (z <= SAND_Z0 and x >= 32) then
		for _, g in ipairs(SAND_GRASS) do
			if dist(x, z, g[1], g[2]) < g[3] then
				return M
			end
		end
		return L
	end
	return M
end
local function cornerMaterial(x, z)
	if inMain(x, z) or inWing(x, z) or inEast(x, z) then
		return lobbyMaterial(x, z)
	end
	return M
end
local function tiled(x, z)
	return (math.abs(x) < 128 and z > -160 and z < 136) or inWing(x, z, 40) or inEast(x, z, 40)
end
local function key(cx, cz)
	return (cx + 512) * 2048 + (cz + 1024)
end
-- the tiles from x 56 east (corner columns i = 7 to 30), every z the map script tiles there
local I0, I1, J0, J1 = 7, 30, -20, 25
local removed = 0
for _, t in (ground and ground:GetChildren() or {}) do
	if t:IsA("Model") and string.sub(t.Name, 1, 3) == "lc_" then
		local p = t:GetPivot().Position
		if p.X > I0 * TILE and p.X < I1 * TILE and p.Z > J0 * TILE and p.Z < J1 * TILE then
			t:Destroy()
			removed += 1
		end
	end
end
local corner = {}
for i = I0, I1 do
	corner[i] = {}
	for j = J0, J1 do
		corner[i][j] = cornerMaterial(i * TILE, j * TILE)
	end
end
local laid = 0
for i = I0, I1 - 1 do
	for j = J0, J1 - 1 do
		local sw, se, ne, nw = corner[i][j + 1], corner[i + 1][j + 1], corner[i + 1][j], corner[i][j]
		local x, z = i * TILE + TILE / 2, j * TILE + TILE / 2
		local lo, hi = math.min(sw, se, ne, nw), math.max(sw, se, ne, nw)
		if lo == M and hi == P and (sw == L or se == L or ne == L or nw == L) then
			sw, se, ne, nw = math.max(sw, L), math.max(se, L), math.max(ne, L), math.max(nw, L)
			lo = L
		end
		if inWater(x, z) or not tiled(x, z) then
			-- water's own pieces, or the haze slab
		elseif lo == hi then
			local name = BASE_TILE[lo]
			local tr = Random.new(key(i, j))
			if lo == L and tr:NextNumber() < 0.14 then
				name = "lc_tile_gravelly_loam"
			elseif lo == P and tr:NextNumber() < (if inMain(x, z) or inWing(x, z) or inEast(x, z) then 0.03 else 0.06) then
				name = "lc_tile_fractured_paver"
			end
			put(Kit.build(name, at(x, z, tr:NextInteger(0, 3) * 90)), ground)
			laid += 1
		else
			local mask = (sw == hi and 1 or 0) + (se == hi and 2 or 0) + (ne == hi and 4 or 0) + (nw == hi and 8 or 0)
			local shape = SHAPE[mask]
			put(Kit.build(PAIR[lo * 4 + hi] .. shape[1], at(x, z, shape[2] * 90)), ground)
			laid += 1
		end
	end
end
note("ground tiles: %d taken up, %d laid", removed, laid)

---------------------------------------------------------------- 3. walls and the hall
local function wallRun(x1, z1, x2, z2, nx, nz, lastPier, noFirstPier)
	local n = math.round(dist(x1, z1, x2, z2) / 16)
	for i = 0, n do
		local x, z = x1 + (x2 - x1) * i / n, z1 + (z2 - z1) * i / n
		if (i < n or lastPier) and not (i == 0 and noFirstPier) then
			put(Kit.build("lobby_wall_pier", at(x, z, 0)), lobby)
		end
		if i < n then
			local mx, mz = x + (x2 - x1) / n / 2, z + (z2 - z1) / n / 2
			local turned = math.round(((x1 == x2 and mz or mx) - 8) / 16) % 2 == 0
			put(Kit.build("lobby_wall", at(mx, mz, frontYaw(mx, mz, mx + nx, mz + nz) + (turned and 180 or 0))), lobby)
		end
	end
end
-- (a first run that stopped after this step left them: the wing's corner pier says they stand)
local walled = false
for _, m in lobby:GetChildren() do
	if m:IsA("Model") and m.Name == "lobby_wall_pier" and (m:GetPivot().Position - Vector3.new(EAST_X1, 0, EAST_Z0)).Magnitude < 1 then
		walled = true
	end
end
if not walled then
	wallRun(EAST_X0, EAST_Z0, EAST_X1, EAST_Z0, 0, 1, true, true)
	wallRun(EAST_X1, EAST_Z0, EAST_X1, EAST_Z1, -1, 0, true, true)
	wallRun(EAST_X1, EAST_Z1, EAST_X0, EAST_Z1, 0, -1, false, true)
end
local hall = CapeHall.build(Kit, Config.Capes, lobby)
local hallParts = 0
for _, d in hall:GetDescendants() do
	if d:IsA("BasePart") then
		hallParts += 1
	end
end
note("walls round the wing and the hall built: %d parts in Map.Lobby.CapeHall", hallParts)

---------------------------------------------------------------- 4. trees, bounds, no-cast
local existing = {}
for _, t in (forest and forest:GetChildren() or {}) do
	if t:IsA("Model") then
		local p = t:GetPivot().Position
		table.insert(existing, { p.X, p.Z })
	end
end
local function nearTree(x, z, spacing)
	for _, t in existing do
		if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < spacing * spacing then
			return true
		end
	end
	return false
end
local function clearOf(x, z, r)
	return not (inMain(x, z) or inWing(x, z, r + 2) or inEast(x, z, r + 2)) and not (math.abs(x) <= HALF_WIDTH + r + 2 and z >= GATE_Z - r - 2 and z <= LOBBY_Z1 + r + 2)
end
local eastRng = Random.new(47)
local planted = 0
for _ = 1, 600 do
	local x, z = eastRng:NextNumber(EAST_X0, EAST_X1 + 40), eastRng:NextNumber(EAST_Z0 - 40, EAST_Z1 + 40)
	local roll = eastRng:NextNumber()
	local kind = roll < 0.42 and "oak" or (roll < 0.82 and "tall_oak" or "spruce")
	local scale = eastRng:NextNumber(1.4, 1.75)
	local r = 2.8 * scale
	if not inEast(x, z, r + 2) and clearOf(x, z, r) and not nearTree(x, z, 14) then
		local cf = at(x, z, eastRng:NextNumber(0, 360))
		put(Kit.tree(kind, cf, { scale = scale, seed = eastRng:NextInteger(1, 1000000) }), forest)
		table.insert(existing, { x, z })
		planted += 1
	end
end
note("trees planted round the wing: %d", planted)

local moved = 0
for _, w in (bounds and bounds:GetChildren() or {}) do
	if w:IsA("BasePart") then
		local p = w.Position
		local alongZ = w.Size.Z > 40
		-- the east wall's bound (x 64, z -41 to 96) and the spawn ground's south bound (z 96, x 0 to 64)
		if (math.abs(p.X - HALF_WIDTH) < 1 and p.Z > 20 and p.Z < 40) or (math.abs(p.Z - LOBBY_Z1) < 1 and p.X > 20 and p.X < 45) then
			w:Destroy()
			moved += 1
		end
	end
end
local function wall(x1, z1, x2, z2)
	local length = dist(x1, z1, x2, z2)
	local w = Instance.new("Part")
	w.Name = "Wall"
	w.Anchored = true
	w.Transparency = 1
	w.CanQuery = false
	w.CastShadow = false
	w.Size = Vector3.new(1, 60, length + 1)
	w.CFrame = CFrame.lookAt(Vector3.new((x1 + x2) / 2, 30, (z1 + z2) / 2), Vector3.new(x2, 30, z2))
	w.Parent = bounds
end
wall(HALF_WIDTH, GATE_Z - 1, HALF_WIDTH, EAST_Z0)
wall(EAST_X0, EAST_Z0, EAST_X1, EAST_Z0)
wall(EAST_X1, EAST_Z0, EAST_X1, EAST_Z1)
wall(WING_X1, LOBBY_Z1, EAST_X1, LOBBY_Z1)
note("invisible walls: %d taken away, 4 set", moved)
lobby:SetAttribute("NoCastMax", Vector3.new(EAST_X1, 200, WING_Z1))
return "ok: Cape Hall added\n" .. table.concat(report, "\n")
