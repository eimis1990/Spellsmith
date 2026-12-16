-- What the mission map scripts build with (studio/build_mission2.luau, studio/build_mission3.luau; since 2026-12-13,
-- wiki/entities/mission-3-map.md): a map in Map.<name> and its walkable floors in Map.Ground.<name>, round an origin.
--
-- The ground is a grid of 8 by 8 stud tiles (corners on multiples of 8: wiki/concepts/art-style.md). A script paints
-- cells (`region`, `setCell`: a floor height, a cap colour, a side colour and a zone; or water, or a chasm) and calls
-- `buildGround`: each tile becomes a cap in its colour over a body of earth or rock down to its lowest neighbour, water
-- cells a mud bed under Terrain water, and every tile with nothing beside it gets a rock column there (with an
-- invisible wall over it), so the map has no edge to drop off or squeeze past. Every built part carries the Studs
-- material variant. Props come from the owner's map pack in ServerStorage.Spellsmith.StuddedPack (licensed for use,
-- not redistribution: wiki/entities/studded-map-pack.md), cloned, scaled, recoloured and set on the floor.
--
-- In Studio Edit only (a map script requires a clone of this module: Studio caches a module's first require).
local ServerStorage = game:GetService("ServerStorage")

local MapBuilder = {}

local STUDS = "Studs" -- the stud MaterialVariant build_map.luau makes
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"

-- The colours both missions share.
MapBuilder.C = {
	grass = Color3.fromRGB(104, 172, 74), marsh = Color3.fromRGB(78, 146, 90), dirt = Color3.fromRGB(196, 156, 104),
	dirtDark = Color3.fromRGB(150, 112, 76), mud = Color3.fromRGB(70, 92, 70),
	sand = Color3.fromRGB(196, 158, 108), sandLight = Color3.fromRGB(214, 182, 132), rock = Color3.fromRGB(150, 124, 98),
	rockDark = Color3.fromRGB(116, 96, 80), mossRock = Color3.fromRGB(112, 120, 96),
	stone = Color3.fromRGB(156, 154, 168), stoneDark = Color3.fromRGB(120, 118, 136), stoneLight = Color3.fromRGB(182, 180, 194),
	cave = Color3.fromRGB(84, 76, 112), caveLight = Color3.fromRGB(98, 92, 132), caveRock = Color3.fromRGB(66, 58, 92),
	arena = Color3.fromRGB(140, 138, 156), rune = Color3.fromRGB(128, 82, 196), wood = Color3.fromRGB(132, 90, 56),
	woodDark = Color3.fromRGB(98, 66, 42), gold = Color3.fromRGB(236, 182, 64),
	crystal = Color3.fromRGB(110, 220, 255), violet = Color3.fromRGB(184, 120, 255), spore = Color3.fromRGB(160, 240, 110),
}

function MapBuilder.shade(c, k)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end
local shade = MapBuilder.shade

local function luma(c)
	return 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
end
local function isLeaf(c)
	return c.G > c.R and c.G > c.B * 0.9
end

-- The key chest and the gate barrier both missions use: ServerStorage.Spellsmith.MissionKit (made the first time from
-- the Studio-made Mission 2's, and kept in the place since 2026-12-13).
function MapBuilder.kit()
	local storage = ServerStorage.Spellsmith
	local kit = storage:FindFirstChild("MissionKit")
	if not kit then
		local m2 = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Mission2")
		local key = m2 and m2:FindFirstChild("KeyBoxes") and m2.KeyBoxes:FindFirstChildWhichIsA("Model")
		local barrier = m2 and m2:FindFirstChild("BossGate") and m2.BossGate:FindFirstChild("Barrier")
		assert(key and barrier, "MapBuilder.kit: no ServerStorage.Spellsmith.MissionKit, and Map.Mission2 has no chest and barrier to make it from")
		kit = Instance.new("Folder")
		kit.Name = "MissionKit"
		local k = key:Clone()
		k.Name = "KeyBox"
		k.Parent = kit
		local b = barrier:Clone()
		b.Name = "GateBarrier"
		b.Parent = kit
		kit.Parent = storage
	end
	return kit.KeyBox, kit.GateBarrier
end

-- Two faces that lie in one plane, face the same way and overlap flicker as the camera moves (z-fighting): a wall
-- built flush with the side of the floor's body, a bridge's rail flush with its deck, the caps of two walls meeting at
-- a corner, the segments of a round wall, the parts of a pack piece. After a build every such face is parted (since
-- 2026-12-13, at the owner's word: "a wall here has overlap surfaces so flickers"). The faces that meet in a plane are
-- given depths as a graph is coloured, biggest part first, so no two that overlap share one: depth 0 stays, depth k
-- draws back k × UNFLICKER studs (a ring of equal segments needs three depths). Faces within NEAR of one plane count
-- as one. A part too thin to draw back keeps its
-- face. Blocks of any turn are compared, their faces' rectangles by separating axes. With check set it only counts
-- the overlapping pairs ("list" also returns them by group). Returns how many faces were drawn back (or the count).
local UNFLICKER, THIN, NEAR = 0.08, 0.25, 0.03
-- Two faces' rectangles in one plane overlap by more than a sliver: no axis of either keeps them apart.
local function overlapping(f, g)
	local pf, pg = f.part.Position, g.part.Position
	for _, w in { f.u, f.v, g.u, g.v } do
		local rf = f.hu * math.abs(f.u:Dot(w)) + f.hv * math.abs(f.v:Dot(w))
		local rg = g.hu * math.abs(g.u:Dot(w)) + g.hv * math.abs(g.v:Dot(w))
		if rf + rg - math.abs((pf - pg):Dot(w)) <= 0.05 then
			return false
		end
	end
	return true
end
function MapBuilder.unflicker(roots, check)
	local function pass()
		local buckets = {}
		for _, root in roots do
			for _, part in root:GetDescendants() do
				if part:IsA("Part") and part.Shape == Enum.PartType.Block and part.Transparency < 0.95 then
					local cf, size = part.CFrame, part.Size
					local axes = { cf.XVector, cf.YVector, cf.ZVector }
					local half = { size.X / 2, size.Y / 2, size.Z / 2 }
					local volume = size.X * size.Y * size.Z
					for a = 1, 3 do
						local b, c = a % 3 + 1, (a + 1) % 3 + 1
						for _, sign in { -1, 1 } do
							local n = axes[a] * sign
							local plane = n:Dot(cf.Position) + half[a]
							-- by facing (whole numbers: a formatted -0.00 and 0.00 would part faces that meet)
							local key = string.format("%d %d %d", math.floor(n.X * 100 + 0.5), math.floor(n.Y * 100 + 0.5),
								math.floor(n.Z * 100 + 0.5))
							local list = buckets[key]
							if not list then
								list = {}
								buckets[key] = list
							end
							table.insert(list, { part = part, a = a, n = n, plane = plane, u = axes[b], hu = half[b], v = axes[c],
								hv = half[c], thick = 2 * half[a], volume = volume })
						end
					end
				end
			end
		end
		local found, seen, moved = 0, {}, 0
		for _, list in buckets do
			-- in order of plane, so each face meets only those within NEAR of it (the pack's pieces have faces 0.01 apart)
			table.sort(list, function(x, y)
				return x.plane < y.plane
			end)
			local edges = {}
			-- Runs of faces, each within NEAR of the one before (two faces within NEAR of each other are always in one
			-- run); in a run a sweep along one axis of its plane meets only faces whose extents along it overlap: rectangles
			-- apart along any axis cannot overlap. Since 2026-12-16: comparing every pair in a run (the sixty-arena tower's
			-- thousands of floor tops lie in one plane) took most of a 25-minute build. The pairs found are the same.
			local i = 1
			while i <= #list do
				local last = i
				while last < #list and list[last + 1].plane - list[last].plane < NEAR do
					last += 1
				end
				if last > i then
					local t = list[i].u -- an axis in the plane: a bucket's faces all face one way
					local lo, hi, run = {}, {}, {}
					for k = i, last do
						local f = list[k]
						local c = f.part.Position:Dot(t)
						local r = f.hu * math.abs(f.u:Dot(t)) + f.hv * math.abs(f.v:Dot(t))
						lo[k], hi[k] = c - r, c + r
						table.insert(run, k)
					end
					table.sort(run, function(x, y)
						return lo[x] < lo[y]
					end)
					for x = 1, #run do
						local a = run[x]
						local f = list[a]
						for y = x + 1, #run do
							local c = run[y]
							if lo[c] > hi[a] then
								break -- this one and every later one start past f's end
							end
							local g = list[c]
							if math.abs(g.plane - f.plane) < NEAR and f.part ~= g.part and math.abs(f.n:Dot(g.n)) > 0.9995
								and overlapping(f, g) then
								found += 1
								if check == "list" then
									local k = string.format("%s %.2f / %s %.2f", f.part.Parent.Name, f.thick, g.part.Parent.Name, g.thick)
									seen[k] = (seen[k] or 0) + 1
								end
								edges[a] = edges[a] or {}
								edges[c] = edges[c] or {}
								table.insert(edges[a], c)
								table.insert(edges[c], a)
							end
						end
					end
				end
				i = last + 1
			end
			if not check and next(edges) then
				-- the thin first (they cannot draw back, so they keep depth 0), then the biggest
				local order = {}
				for i in edges do
					table.insert(order, i)
				end
				table.sort(order, function(x, y)
					local p, q = list[x], list[y]
					local tp, tq = p.thick < THIN, q.thick < THIN
					if tp ~= tq then
						return tp
					end
					if p.volume ~= q.volume then
						return p.volume > q.volume
					end
					return x < y
				end)
				local depth = {}
				for _, i in order do
					local used = {}
					for _, j in edges[i] do
						if depth[j] then
							used[depth[j]] = true
						end
					end
					local k = 0
					while used[k] do
						k += 1
					end
					local f = list[i]
					local back = k * UNFLICKER
					if k > 0 and f.thick - back < THIN / 2 then
						k, back = 0, 0 -- too thin: it keeps its face
					end
					depth[i] = k
					if back > 0 then
						local p = f.part
						p.Size -= Vector3.new(f.a == 1 and back or 0, f.a == 2 and back or 0, f.a == 3 and back or 0)
						p.CFrame -= f.n * (back / 2)
						moved += 1
					end
				end
			end
		end
		if check then
			return found, seen
		end
		return moved
	end
	if check then
		return pass()
	end
	-- a face drawn back can land near one it never met: pass again until nothing moves
	local total = 0
	for _ = 1, 6 do
		local moved = pass()
		total += moved
		if moved == 0 then
			break
		end
	end
	return total
end

-- opts: { origin = Vector3, name = "Mission3", missionId = 3, seed = number, clear = { centre (local), size } }
function MapBuilder.new(opts)
	local B = { origin = opts.origin, name = opts.name, missionId = opts.missionId, rng = Random.new(opts.seed or 1) }
	local rng = B.rng
	local PACK = ServerStorage.Spellsmith:FindFirstChild("StuddedPack")
	assert(PACK, "MapBuilder: ServerStorage.Spellsmith.StuddedPack (the map pack pieces) is missing; it lives only in the place")
	local map = workspace:FindFirstChild("Map")
	assert(map and map:FindFirstChild("Ground"), "MapBuilder: workspace.Map.Ground is missing; run build_map.luau first")
	B.map = map

	local function L(x, y, z) -- a point of the mission: x and z from its origin, y from its ground
		return opts.origin + Vector3.new(x, y, z)
	end
	B.L = L

	-- clears what a run of the script made before: the folders, the Terrain in its area, its enemy markers
	function B.clear(keepOld)
		for _, old in { map:FindFirstChild(opts.name), map.Ground:FindFirstChild(opts.name) } do
			if old and not keepOld then
				old:Destroy()
			end
		end
		local spawns = workspace:FindFirstChild("EnemySpawns")
		if not spawns then
			spawns = Instance.new("Folder")
			spawns.Name = "EnemySpawns"
			spawns.Parent = workspace
		end
		for _, marker in spawns:GetChildren() do
			if marker:GetAttribute("MissionId") == opts.missionId then
				marker:Destroy()
			end
		end
		B.spawns = spawns
		if opts.clear then
			workspace.Terrain:FillBlock(CFrame.new(L(opts.clear.centre.X, opts.clear.centre.Y, opts.clear.centre.Z)), opts.clear.size,
				Enum.Material.Air)
		end
	end

	local root = Instance.new("Folder")
	root.Name = opts.name
	root:SetAttribute("MissionId", opts.missionId)
	local floors = Instance.new("Folder") -- walkable surfaces: in Map.Ground, where spells look for the floor (SpellService)
	floors.Name = opts.name
	B.root, B.floors = root, floors
	local groups = {}
	local function group(name)
		if name == "Floors" then
			return floors
		end
		if not groups[name] then
			local f = Instance.new("Folder")
			f.Name = name
			f.Parent = root
			groups[name] = f
		end
		return groups[name]
	end
	B.group = group

	---------------------------------------------------------------- parts

	local function part(props, groupName)
		local p = Instance.new(props.Class or "Part")
		props.Class = nil
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = Enum.Material.SmoothPlastic
		local studs = props.Studs ~= false
		props.Studs = nil
		if props.Shape then
			p.Shape = props.Shape
			props.Shape = nil
		end
		for k, v in pairs(props) do
			p[k] = v
		end
		if studs and p.Material == Enum.Material.SmoothPlastic then
			p.MaterialVariant = STUDS
		end
		p.Parent = typeof(groupName) == "Instance" and groupName or group(groupName or "Decor")
		return p
	end
	B.part = part

	-- A block from world CFrame cf, of size, in colour.
	local function block(groupName, cf, size, color, extra)
		local props = { CFrame = cf, Size = size, Color = color }
		for k, v in extra or {} do
			props[k] = v
		end
		return part(props, groupName)
	end
	B.block = block

	-- A block spanning local x0..x1, y0..y1, z0..z1.
	local function span(groupName, x0, y0, z0, x1, y1, z1, color, extra)
		return block(groupName, CFrame.new(L((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)),
			Vector3.new(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0)), color, extra)
	end
	B.span = span

	-- A flat disc lying on the floor at local (x, y, z).
	function B.disc(groupName, x, y, z, radius, thick, color, extra)
		local e = { Shape = Enum.PartType.Cylinder }
		for k, v in extra or {} do
			e[k] = v
		end
		return block(groupName, CFrame.new(L(x, y + thick / 2, z)) * CFrame.Angles(0, 0, math.pi / 2),
			Vector3.new(thick, radius * 2, radius * 2), color, e)
	end

	local INVISIBLE = { Transparency = 1, CanQuery = false, CanTouch = false, Studs = false, CastShadow = false }
	-- An invisible wall: keeps players (a levitating one included) inside.
	function B.bound(x0, y0, z0, x1, y1, z1)
		return span("Bounds", x0, y0, z0, x1, y1, z1, Color3.new(1, 1, 1), table.clone(INVISIBLE))
	end
	function B.boundAt(cf, size)
		return block("Bounds", cf, size, Color3.new(1, 1, 1), table.clone(INVISIBLE))
	end

	function B.light(p, color, range, brightness)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness or 1, false
		l.Parent = p
		return l
	end

	function B.motes(p, color, rate, size, rise)
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = SPARKLES
		pe.Color = ColorSequence.new(color)
		pe.LightEmission = 1
		pe.LightInfluence = 0
		pe.Rate = rate or 4
		pe.Lifetime = NumberRange.new(1.5, 3)
		pe.Speed = NumberRange.new(0.3, 1.2)
		pe.Acceleration = Vector3.new(0, rise or 0.8, 0)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, size or 0.4), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.2), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = p
		return pe
	end

	---------------------------------------------------------------- the map pack's pieces

	-- Recolours that fit a pack piece, keeping its own light and dark.
	local RECOLOR = {}
	B.RECOLOR = RECOLOR
	function RECOLOR.crystal(p, tone)
		local h, s = p.Color:ToHSV()
		if p.Material == Enum.Material.Neon or (s > 0.3 and h > 0.45 and h < 0.95) then
			local base = tone == "violet" and MapBuilder.C.violet or MapBuilder.C.crystal
			p.Color = shade(base, 0.6 + luma(p.Color) * 0.7)
		end
	end
	function RECOLOR.mushroom(p, tone) -- a red cap to violet (or blue), its white spots to glowing pale cyan
		local h, s, v = p.Color:ToHSV()
		if s > 0.45 and (h < 0.06 or h > 0.9) then
			local base = tone == "blue" and Color3.fromRGB(96, 150, 255) or Color3.fromRGB(168, 96, 240)
			p.Color = shade(base, 0.55 + luma(p.Color) * 0.8)
		elseif s < 0.15 and v > 0.85 and p.Size.Magnitude < 4 then
			p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(170, 235, 255)
		end
	end
	function RECOLOR.sandstone(p)
		if not isLeaf(p.Color) then
			local l = luma(p.Color)
			p.Color = Color3.new(0.45 + l * 0.42, 0.37 + l * 0.38, 0.28 + l * 0.32)
		end
	end
	function RECOLOR.caveRock(p)
		if not isLeaf(p.Color) then
			local l = luma(p.Color)
			p.Color = Color3.new(0.25 + l * 0.3, 0.22 + l * 0.28, 0.34 + l * 0.36)
		end
	end
	function RECOLOR.mire(p) -- leaves to deep mossy and teal greens, as the twilight marsh wants
		if isLeaf(p.Color) then
			local l = luma(p.Color)
			p.Color = Color3.new(0.16 + l * 0.35, 0.36 + l * 0.45, 0.3 + l * 0.32)
		end
	end
	-- the endless tower's Inferno (since 2026-12-16): rock to charred basalt, leaves to ash, crystal, glass and glow to
	-- molten lava
	-- (only bright, strong colours glow: a torch's brown pole stays wood; rock is dark, for its sunlit faces read pale)
	function RECOLOR.ember(p)
		local _, s, v = p.Color:ToHSV()
		local l = luma(p.Color)
		if p.Material == Enum.Material.Neon or p.Material == Enum.Material.Glass or (s > 0.5 and v > 0.8 and not isLeaf(p.Color)) then
			p.Color = shade(Color3.fromRGB(255, 112, 36), 0.75 + v * 0.35)
			p.Material = Enum.Material.Neon
		elseif isLeaf(p.Color) then
			p.Color = Color3.new(0.24 + l * 0.2, 0.22 + l * 0.18, 0.2 + l * 0.16)
		else
			p.Color = Color3.new(0.08 + l * 0.2, 0.06 + l * 0.13, 0.05 + l * 0.11)
		end
	end
	-- the tower's Crypt: stone to violet grey, leaves to dead grey green, glass and glow to green soulfire
	function RECOLOR.crypt(p)
		local _, _, v = p.Color:ToHSV()
		local l = luma(p.Color)
		if p.Material == Enum.Material.Neon or p.Material == Enum.Material.Glass then
			p.Color = shade(Color3.fromRGB(110, 255, 170), 0.7 + v * 0.35)
			p.Material = Enum.Material.Neon
		elseif isLeaf(p.Color) then
			p.Color = Color3.new(0.22 + l * 0.25, 0.3 + l * 0.3, 0.26 + l * 0.25)
		else
			p.Color = Color3.new(0.24 + l * 0.3, 0.21 + l * 0.27, 0.3 + l * 0.34)
		end
	end

	-- A pack piece set with its bottom on the floor at local (x, y, z), turned yaw degrees.
	-- opts: scale, recolor, tone, noCollide (the whole piece), yaw, sink (studs into the floor).
	function B.pack(name, x, y, z, popts, groupName)
		popts = popts or {}
		local template = PACK:FindFirstChild(name)
		assert(template, "MapBuilder: map pack piece missing: " .. name)
		local m = template:Clone()
		local pivot = m:GetPivot()
		m.PrimaryPart = nil
		m.WorldPivot = pivot
		if popts.scale then
			m:ScaleTo(popts.scale)
		end
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
				if popts.recolor then
					RECOLOR[popts.recolor](p, popts.tone)
				end
				if popts.noCollide or (m:GetAttribute("Kind") == "Plant" and isLeaf(p.Color)) then
					p.CanCollide = false
					p.CanQuery = false
					p.CanTouch = false
				end
			end
		end
		m:PivotTo(CFrame.new(L(x, y, z)) * CFrame.Angles(0, math.rad(popts.yaw or rng:NextNumber(0, 360)), 0))
		local cf, size = m:GetBoundingBox()
		m:TranslateBy(Vector3.new(0, L(x, y, z).Y - (cf.Position.Y - size.Y / 2) - (popts.sink or 0), 0))
		m.Parent = typeof(groupName) == "Instance" and groupName or group(groupName or "Decor")
		return m
	end

	-- The pack's Neon parts in a piece, every nth lit (the crystals and lamps).
	function B.lightUp(m, color, range, brightness, every)
		local n = 0
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Material == Enum.Material.Neon then
				n += 1
				if n % (every or 1) == 0 then
					B.light(p, color or p.Color, range or 10, brightness or 0.9)
				end
			end
		end
	end

	---------------------------------------------------------------- the ground: a grid of 8-stud tiles

	local cells = {} -- ["ix,iz"] = { ix, iz, top, cap, side, zone, water?, surface?, chasm? }
	B.cells = cells
	local function key(ix, iz)
		return ix .. "," .. iz
	end
	local function cellAt(ix, iz)
		return cells[key(ix, iz)]
	end
	B.cellAt = cellAt
	-- the cell under local (x, z)
	function B.cellUnder(x, z)
		return cellAt(math.floor(x / 8), math.floor(z / 8))
	end
	local function setCell(ix, iz, c)
		if c then
			c.ix, c.iz = ix, iz
		end
		cells[key(ix, iz)] = c
	end
	B.setCell = setCell
	-- Calls fn(ix, iz, cx, cz) for every tile whose centre lies inside local x0..x1, z0..z1.
	local function region(x0, z0, x1, z1, fn)
		for ix = math.floor(x0 / 8), math.ceil(x1 / 8) - 1 do
			for iz = math.floor(z0 / 8), math.ceil(z1 / 8) - 1 do
				local cx, cz = ix * 8 + 4, iz * 8 + 4
				if cx > x0 and cx < x1 and cz > z0 and cz < z1 then
					fn(ix, iz, cx, cz)
				end
			end
		end
	end
	B.region = region
	function B.inCircle(x, z, cx, cz, r)
		return (x - cx) ^ 2 + (z - cz) ^ 2 <= r * r
	end
	function B.inEllipse(x, z, cx, cz, rx, rz)
		return ((x - cx) / rx) ^ 2 + ((z - cz) / rz) ^ 2 <= 1
	end
	local function land(top, cap, side, zone)
		return { top = top, cap = cap, side = side, zone = zone }
	end
	B.land = land
	-- Water: a mud bed at `top` (default -5) under Terrain water up to `surface` (default 0.8 under the bed's rim, -0.8).
	function B.water(zone, top, surface)
		return { top = top or -5, surface = surface or -0.8, cap = MapBuilder.C.mud, side = MapBuilder.C.mud, zone = zone or "water", water = true }
	end
	function B.chasm()
		return { top = -40, chasm = true, zone = "chasm" }
	end

	-- Trails: caps of `color` along a line of points (local x, z), `width` either side.
	function B.trail(points, width, color)
		for i = 1, #points - 1 do
			local a, b = Vector2.new(points[i][1], points[i][2]), Vector2.new(points[i + 1][1], points[i + 1][2])
			local x0, x1 = math.min(a.X, b.X) - width, math.max(a.X, b.X) + width
			local z0, z1 = math.min(a.Y, b.Y) - width, math.max(a.Y, b.Y) + width
			region(x0, z0, x1, z1, function(ix, iz, cx, cz)
				local c = cellAt(ix, iz)
				if not c or c.water or c.chasm then
					return
				end
				local p = Vector2.new(cx, cz)
				local ab = b - a
				local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
				if (p - (a + ab * t)).Magnitude <= width then
					c.cap = color
				end
			end)
		end
	end

	-- Outcrops: crags raised out of the floor round local (x, z), the tops stepped, too high to climb.
	function B.outcrop(x, z, radius, height, cap, side)
		region(x - radius, z - radius, x + radius, z + radius, function(ix, iz, cx, cz)
			local c = cellAt(ix, iz)
			local d = math.sqrt((cx - x) ^ 2 + (cz - z) ^ 2)
			if c and not c.water and not c.chasm and d <= radius then
				local rise = height * (0.55 + 0.45 * (1 - d / radius)) + rng:NextInteger(0, 2)
				setCell(ix, iz, land(c.top + math.floor(rise), cap, side, c.zone))
			end
		end)
	end

	-- Builds the painted cells. gopts: { ownWalls = { [zone] = true } (zones that build their own walls: no columns),
	-- columns = { [zone] = { lowest, highest (studs over the floor), side colour, cap colour } }, passages = { { x0, z0,
	-- x1, z1 }, ... } (stairs and ramps stand there: no column), deep = { [zone] = studs } (how far an edge tile's body
	-- goes down where nothing is beside it; default 10, 26 for own-wall zones), onCell = function(cell, cap, body, low)
	-- (optional: called for each tile built, with its top part and the body under it, nil for a slab, and how low the
	-- body reaches) }. Returns the tiles, bodies and columns built; B.columns lists the columns.
	function B.buildGround(gopts)
		local ownWalls, columnSpec, passages = gopts.ownWalls or {}, gopts.columns or {}, gopts.passages or {}
		local function passage(ix, iz)
			local cx, cz = ix * 8 + 4, iz * 8 + 4
			for _, r in passages do
				if cx > r[1] and cx < r[3] and cz > r[2] and cz < r[4] then
					return true
				end
			end
			return false
		end
		local tiles, bodies = 0, 0
		local NEIGHBOURS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
		local columns = {}
		local ordered = {} -- the tiles in a fixed order, so the seeded colours and heights come out the same every run
		for _, c in cells do
			table.insert(ordered, c)
		end
		table.sort(ordered, function(a, b)
			return a.ix < b.ix or (a.ix == b.ix and a.iz < b.iz)
		end)
		for _, c in ordered do
			if c.chasm then
				continue
			end
			local x, z = c.ix * 8 + 4, c.iz * 8 + 4
			local low = c.top
			for _, d in NEIGHBOURS do
				local n = cellAt(c.ix + d[1], c.iz + d[2])
				local deep = (gopts.deep and gopts.deep[c.zone]) or (if ownWalls[c.zone] then 26 else 10)
				local nt = if n == nil then c.top - deep elseif n.chasm then -44 else n.top
				low = math.min(low, nt)
			end
			local jitter = 0.94 + rng:NextNumber() * 0.12
			local cap, body
			if low >= c.top - 0.1 then -- a tile among tiles as high: one slab
				cap = span("Floors", x - 4, c.top - 4, z - 4, x + 4, c.top, z + 4, shade(c.cap, jitter))
				tiles += 1
			else -- a cap over a body of earth or rock down to the lowest neighbour
				cap = span("Floors", x - 4, c.top - 1.2, z - 4, x + 4, c.top, z + 4, shade(c.cap, jitter))
				body = span("Floors", x - 4, low - 0.6, z - 4, x + 4, c.top - 1.2, z + 4, shade(c.side, 0.92 + rng:NextNumber() * 0.12))
				tiles += 1
				bodies += 1
			end
			if gopts.onCell then -- the map's own finish for a tile (the tower's walls: studio/build_tower.luau)
				gopts.onCell(c, cap, body, low)
			end
			if c.water then
				workspace.Terrain:FillBlock(CFrame.new(L(x, (c.top + c.surface) / 2, z)), Vector3.new(8, c.surface - c.top, 8),
					Enum.Material.Water)
			end
			if not ownWalls[c.zone] then
				for dx = -1, 1 do
					for dz = -1, 1 do
						local nx, nz = c.ix + dx, c.iz + dz
						if not cellAt(nx, nz) and not passage(nx, nz) then
							local spec = columnSpec[c.zone] or columnSpec.default
							local top = math.max(c.top, 0) + spec[1] + rng:NextNumber() * (spec[2] - spec[1])
							local k = key(nx, nz)
							if not columns[k] or columns[k].top < top then
								columns[k] = { ix = nx, iz = nz, top = top, zone = c.zone, base = math.min(c.top, 0) - 8 }
							end
						end
					end
				end
			end
		end
		-- The rock columns round everything: stepped tops, a cap of the zone's ground, an invisible wall over each
		local list = {}
		for _, col in columns do
			table.insert(list, col)
		end
		table.sort(list, function(a, b)
			return a.ix < b.ix or (a.ix == b.ix and a.iz < b.iz)
		end)
		for _, col in list do
			local spec = columnSpec[col.zone] or columnSpec.default
			local x, z = col.ix * 8 + 4, col.iz * 8 + 4
			local top = math.floor(col.top)
			span("Cliffs", x - 4, col.base, z - 4, x + 4, top - 1.2, z + 4, shade(spec[3], 0.88 + rng:NextNumber() * 0.2))
			span("Cliffs", x - 4, top - 1.2, z - 4, x + 4, top, z + 4, shade(spec[4], 0.9 + rng:NextNumber() * 0.15))
			B.bound(x - 4, top, z - 4, x + 4, top + 40, z + 4)
		end
		B.columns = list
		return tiles, bodies, #list
	end

	---------------------------------------------------------------- stairs, ramps, bridges, walls

	-- Steps from local z0 at height y0 to z1 at y1 (along z), between x0 and x1.
	function B.stairs(x0, x1, z0, z1, y0, y1, steps, color)
		local deep = (z1 - z0) / steps
		for i = 0, steps - 1 do
			local top = y0 + (y1 - y0) * (i + 1) / steps
			local za, zb = z0 + deep * i, z0 + deep * (i + 1)
			span("Floors", x0, math.min(y0, y1) - 2, za, x1, top, zb, shade(color, i % 2 == 0 and 1 or 0.93))
		end
	end
	-- The same along x: from x0 at y0 to x1 at y1, between z0 and z1.
	function B.stairsX(z0, z1, x0, x1, y0, y1, steps, color)
		local deep = (x1 - x0) / steps
		for i = 0, steps - 1 do
			local top = y0 + (y1 - y0) * (i + 1) / steps
			local xa, xb = x0 + deep * i, x0 + deep * (i + 1)
			span("Floors", xa, math.min(y0, y1) - 2, z0, xb, top, z1, shade(color, i % 2 == 0 and 1 or 0.93))
		end
	end

	-- A smooth ramp between two flat ends (local), studs on top: a sloped slab with earth under it.
	function B.ramp(ax, az, bx, bz, ya, yb, width, color)
		local a, b = L(ax, ya, az), L(bx, yb, bz)
		local length = (b - a).Magnitude
		block("Floors", CFrame.lookAt(a:Lerp(b, 0.5), b) * CFrame.new(0, -1, 0), Vector3.new(width, 2, length + 1), color)
		local low = math.min(ya, yb)
		local mid = L((ax + bx) / 2, 0, (az + bz) / 2)
		local horizontal = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude
		block("Floors", CFrame.lookAt(Vector3.new(mid.X, low - 4, mid.Z), Vector3.new(b.X, low - 4, b.Z)),
			Vector3.new(width, 6, horizontal), shade(color, 0.8))
	end

	-- Planks across from local (ax, az) to (bx, bz) at deck height y, width w, with posts and rope rails.
	function B.planks(ax, az, bx, bz, y, w, rails)
		local C = MapBuilder.C
		local length = (Vector3.new(bx, 0, bz) - Vector3.new(ax, 0, az)).Magnitude
		local frame = CFrame.lookAt(L(ax, y, az), L(bx, y, bz))
		-- one walkable deck under the planks, so nothing snags between them
		block("Floors", frame * CFrame.new(0, -0.45, -length / 2), Vector3.new(w, 0.5, length), C.woodDark)
		local n = math.floor(length / 1.8)
		for i = 0, n - 1 do
			block("Bridges", frame * CFrame.new((rng:NextNumber() - 0.5) * 0.3, -0.05, -(i + 0.5) * length / n),
				Vector3.new(w + 0.4, 0.4, length / n - 0.25), shade(C.wood, 0.88 + rng:NextNumber() * 0.2))
		end
		for _, side in { -1, 1 } do
			block("Bridges", frame * CFrame.new(side * (w / 2 - 0.3), -0.2, -length / 2), Vector3.new(0.6, 0.6, length), C.woodDark)
			if rails then
				for i = 0, math.floor(length / 8) do
					local d = math.min(i * 8, length)
					block("Bridges", frame * CFrame.new(side * (w / 2 + 0.2), 1.2, -d), Vector3.new(0.7, 3.6, 0.7), C.woodDark)
				end
				block("Bridges", frame * CFrame.new(side * (w / 2 + 0.2), 2.7, -length / 2), Vector3.new(0.25, 0.25, length),
					Color3.fromRGB(196, 170, 120), { Studs = false })
				B.boundAt(frame * CFrame.new(side * (w / 2 + 0.6), 6, -length / 2), Vector3.new(0.4, 12, length))
			end
		end
	end

	-- A ruined stone wall from local (ax, az) to (bx, bz) on floor y: segments of slightly different heights, merlons
	-- on top, and an invisible wall over it. color: the stone (default the shared stone).
	function B.wall(ax, az, bx, bz, y, height, thick, color)
		local C = MapBuilder.C
		local stone = color or C.stone
		local length = (Vector3.new(bx, 0, bz) - Vector3.new(ax, 0, az)).Magnitude
		if length < 0.5 then
			return
		end
		local n = math.max(1, math.floor(length / 12))
		local frame = CFrame.lookAt(L(ax, y, az), L(bx, y, bz))
		for i = 0, n - 1 do
			local seg = length / n
			local h = height - (rng:NextNumber() < 0.25 and rng:NextInteger(2, 4) or 0)
			block("Walls", frame * CFrame.new(0, h / 2 - 2, -(i + 0.5) * seg), Vector3.new(thick, h + 4, seg + 0.05),
				shade(stone, 0.9 + rng:NextNumber() * 0.15))
			block("Walls", frame * CFrame.new(0, 1, -(i + 0.5) * seg), Vector3.new(thick + 0.6, 2, seg + 0.05), shade(stone, 0.78))
			for k = 0, math.floor(seg / 4) - 1 do
				if k % 2 == 0 then
					block("Walls", frame * CFrame.new(0, h + 1, -(i * seg + k * 4 + 2)), Vector3.new(thick + 0.3, 2, 2.2), shade(stone, 1.12))
				end
			end
		end
		B.boundAt(frame * CFrame.new(0, height + 20, -length / 2), Vector3.new(thick, 40, length))
	end

	function B.pillar(x, y, z, size, height, color)
		local C = MapBuilder.C
		span("Walls", x - size / 2, y - 2, z - size / 2, x + size / 2, y + height, z + size / 2, color or C.stoneDark)
		span("Walls", x - size / 2 - 0.6, y + height, z - size / 2 - 0.6, x + size / 2 + 0.6, y + height + 1.4, z + size / 2 + 0.6, C.stoneLight)
	end

	---------------------------------------------------------------- enemies, arrival, the end

	-- An enemy marker on the floor at local (x, y, z). mopts: yaw (degrees), key (GuardKey), aggro.
	function B.marker(kind, x, y, z, mopts)
		mopts = mopts or {}
		local m = Instance.new("Part")
		m.Name = kind
		m.Size = Vector3.one
		m.Anchored, m.CanCollide, m.CanQuery, m.CanTouch = true, false, false, false
		m.Transparency = 1
		m.CFrame = CFrame.new(L(x, y + 1, z)) * CFrame.Angles(0, math.rad(mopts.yaw or 0), 0)
		m:SetAttribute("EnemyType", kind)
		m:SetAttribute("MissionId", opts.missionId)
		if mopts.key then
			m:SetAttribute("GuardKey", mopts.key)
		end
		if mopts.aggro then
			m:SetAttribute("Aggro", mopts.aggro)
		end
		m.Parent = B.spawns
		return m
	end

	-- A key chest (KeyIndex i) stood on the floor at local (x, y, z), turned yaw degrees, in Map.<name>.KeyBoxes.
	function B.keyBox(i, x, y, z, yaw)
		local template = MapBuilder.kit()
		local keys = root:FindFirstChild("KeyBoxes")
		if not keys then
			keys = Instance.new("Folder")
			keys.Name = "KeyBoxes"
			keys.Parent = root
		end
		local box = template:Clone()
		box.Name = "KeyBox" .. i
		box:SetAttribute("KeyIndex", i)
		box:SetAttribute("Opened", false)
		local cf = box:GetBoundingBox()
		local chestArt = box:FindFirstChild("Treasure Chest")
		local groundY
		if chestArt then
			local ccf, csize = chestArt:GetBoundingBox()
			groundY = ccf.Position.Y - csize.Y / 2
		else
			local _, size = box:GetBoundingBox()
			groundY = cf.Position.Y - size.Y / 2
		end
		box:PivotTo(CFrame.new(L(x, y, z) + (box:GetPivot().Position - Vector3.new(cf.Position.X, groundY, cf.Position.Z)))
			* CFrame.Angles(0, math.rad(yaw or 0), 0))
		box.Parent = keys
		return box
	end

	-- Parents the map and its floors and returns the number of parts in them.
	function B.finish(arrival)
		B.unflickered = MapBuilder.unflicker({ root, floors })
		root:SetAttribute("Arrival", arrival)
		root.Parent = map
		floors.Parent = map.Ground
		local count = 0
		for _, f in { root, floors } do
			for _, d in f:GetDescendants() do
				if d:IsA("BasePart") then
					count += 1
				end
			end
		end
		return count
	end

	return B
end

return MapBuilder
