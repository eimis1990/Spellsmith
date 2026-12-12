-- The ground a heavy spell lands on (wiki/concepts/spell-tiers.md), local to this client and cosmetic: nothing here
-- collides, is hit by rays or changes the map.
--
--   GroundBreak.crater(pos, radius, color, scale)  tier 5: the ground cracks open with a glow of the element's colour,
--                                                   slabs of it heave up round the rim and sink back a few seconds
--                                                   later, chunks are thrown out, dust rolls outward, a blast mark stays
--   GroundBreak.trench(from, to, width, color)     tier 5 along a beam: cracks and slabs down its line
--   GroundBreak.mark(pos, radius, alpha, life)     tier 2-4: a blast mark that fades
--   GroundBreak.ring(pos, radius, color, alpha)    a shock ring sweeping out over the ground
--   GroundBreak.dust(pos, radius, amount)          a burst of dust in the colour of the ground
--
-- The pieces are the Blender rocks in ReplicatedStorage.SpellsmithImpact (studio/build_impact.luau); every one takes the
-- material and colour of the ground it breaks out of (Terrain's through GetMaterialColor). Without them, plain blocks.
-- The images are tools/vfx/impact_textures.py's (ImpactAssets). Water and steep ground are left alone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Assets = require(script.Parent:WaitForChild("ImpactAssets"))

local GroundBreak = {}

local MAX_PIECES = 150 -- rocks alive at once on this client; a crater over the limit gets fewer
local REACH = 240 -- studs from the camera beyond which no ground breaks (too far to see)
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local UP = Vector3.yAxis

local rng = Random.new()
local alive = 0
local folder = Instance.new("Folder")
folder.Name = "GroundBreak"
folder.Parent = workspace

local slabs, chunks = {}, {}
local function library()
	if #slabs > 0 then
		return true
	end
	local lib = ReplicatedStorage:FindFirstChild("SpellsmithImpact")
	local rocks = lib and lib:FindFirstChild("Rocks")
	if not rocks then
		return false
	end
	for _, p in rocks:GetChildren() do
		if p:IsA("BasePart") then
			table.insert(p.Name:find("^Slab") and slabs or chunks, p)
		end
	end
	return #slabs > 0
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.IgnoreWater = false -- water is met, so nothing breaks out of it
params.RespectCanCollide = true
local function ground(pos)
	local list = { workspace.Terrain }
	local map = workspace:FindFirstChild("Map")
	if map then
		table.insert(list, map)
	end
	params.FilterDescendantsInstances = list
	local hit = workspace:Raycast(pos + UP * 6, -UP * 24, params)
	if not hit or hit.Normal.Y < 0.55 or hit.Material == Enum.Material.Water then
		return nil
	end
	return hit
end

local function surface(hit)
	if hit.Instance == workspace.Terrain then
		return hit.Material, workspace.Terrain:GetMaterialColor(hit.Material)
	end
	return hit.Material, hit.Instance.Color
end

local function tween(inst, time, props, style, dir)
	local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function far(pos)
	local camera = workspace.CurrentCamera
	return not camera or (camera.CFrame.Position - pos).Magnitude > REACH
end

---------------------------------------------------------------- flat images on the ground

-- A thin invisible plate lying on the ground with an image on its top: a Decal, or for a glow a SurfaceGui that ignores
-- the light (LightInfluence 0) and shines with `glow` brightness, so the bloom catches it.
local function plate(name, at, size, image, color, alpha, glow, lift)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(size, 0.05, size)
	p.CFrame = CFrame.new(at + UP * (lift or 0.06)) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
	local face
	if glow then
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Top
		sg.LightInfluence = 0
		sg.Brightness = glow
		sg.CanvasSize = Vector2.new(512, 512)
		sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = image
		img.ImageColor3 = color
		img.ImageTransparency = alpha
		img.Parent = sg
		sg.Parent = p
		face = img
	else
		local d = Instance.new("Decal")
		d.Face = Enum.NormalId.Top
		d.Texture = image
		d.Color3 = color
		d.Transparency = alpha
		d.Parent = p
		face = d
	end
	p.Parent = folder
	return p, face
end

local function fade(face, delay, time, life)
	task.delay(delay, function()
		if face.Parent then
			tween(face, time, face:IsA("ImageLabel") and { ImageTransparency = 1 } or { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
	Debris:AddItem(face.Parent:IsA("SurfaceGui") and face.Parent.Parent or face.Parent, life or (delay + time + 0.1))
end

function GroundBreak.mark(pos, radius, alpha, life)
	local hit = ground(pos)
	if not hit or far(pos) then
		return
	end
	life = life or 5
	local _, face = plate("BlastMark", hit.Position, radius * 2.6, Assets.scorch, Color3.new(1, 1, 1), alpha or 0.25, nil, 0.04)
	fade(face, life * 0.6, life * 0.4)
end

function GroundBreak.ring(pos, radius, color, alpha)
	local hit = ground(pos)
	if not hit or far(pos) then
		return
	end
	local part, face = plate("ShockRing", hit.Position, radius * 0.4, Assets.shock_ring, color, alpha or 0.3, nil, 0.1)
	tween(part, 0.42, { Size = Vector3.new(radius * 2.7, 0.05, radius * 2.7) }, Enum.EasingStyle.Quart)
	tween(face, 0.42, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(part, 0.5)
end

function GroundBreak.dust(pos, radius, amount)
	local hit = ground(pos)
	if not hit or far(pos) then
		return
	end
	local _, color = surface(hit)
	color = color:Lerp(Color3.fromRGB(150, 135, 115), 0.45)
	local host = Instance.new("Part")
	host.Name = "Dust"
	host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch = true, false, false, false
	host.Transparency = 1
	host.Size = Vector3.new(radius * 0.8, 0.2, radius * 0.8)
	host.CFrame = CFrame.new(hit.Position + UP * 0.4)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = SMOKE
	pe.Color = ColorSequence.new(color)
	pe.LightEmission = 0
	pe.LightInfluence = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, radius * 0.35), NumberSequenceKeypoint.new(1, radius * 0.9) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(1.1, 2.2)
	pe.Speed = NumberRange.new(radius * 0.8, radius * 1.7)
	pe.Drag = 3.2
	pe.Acceleration = Vector3.new(0, 1.5, 0)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.SpreadAngle = Vector2.new(82, 82) -- out low across the ground, with some climbing
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-40, 40)
	pe.Rate = 0
	pe.Parent = host
	host.Parent = folder
	pe:Emit(amount or 18)
	Debris:AddItem(host, 2.5)
end

---------------------------------------------------------------- rocks

local function piece(list, size, material, color)
	local p
	if #list > 0 then
		p = list[rng:NextInteger(1, #list)]:Clone()
		local s = p.Size
		p.Size = s / math.max(s.X, s.Y, s.Z) * size
	else -- no library in this place: a plain block of about the same shape
		p = Instance.new("Part")
		p.Size = Vector3.new(size, size * 0.32, size * 0.72)
	end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Material = material
	p.Color = color
	p.CastShadow = size > 1.5
	return p
end

-- A slab of ground heaving up at `at`: its edge away from the centre (`outward`) lifts by `tilt` degrees, so its top
-- faces back into the crater and the rim stands up round it like a bowl's (from outside, the far slabs show their
-- tops and the near ones their broken undersides). It rises from under the ground in 0.14 s, overshooting a little,
-- holds for `hold` seconds and sinks back over 1.3 s. Its colour is the ground's, a little earthier: broken ground.
local DIRT = Color3.fromRGB(96, 72, 50)
local function heave(at, outward, size, tilt, hold, material, color)
	if alive >= MAX_PIECES then
		return
	end
	local p = piece(slabs, size, material, color:Lerp(DIRT, 0.22))
	local depth = p.Size.Y
	local final = CFrame.lookAt(at, at + outward) * CFrame.Angles(math.rad(tilt), 0, math.rad(rng:NextNumber(-12, 12))) + UP * size * 0.12
	p.CFrame = final - UP * (depth * 1.6 + size * 0.3)
	p.Parent = folder
	alive += 1
	tween(p, 0.14, { CFrame = final }, Enum.EasingStyle.Back)
	task.delay(0.14 + hold, function()
		tween(p, 1.3, { CFrame = final - UP * (depth * 1.8 + size * 0.45) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(1.35)
		p:Destroy()
		alive -= 1
	end)
end

-- Chunks thrown up and out from `at`; each flies an arc, tumbling, lands, lies a moment and shrinks away.
local thrown = {}
local function throw(at, count, size, reach, material, color)
	for _ = 1, count do
		if alive >= MAX_PIECES then
			return
		end
		local s = size * rng:NextNumber(0.45, 1.1)
		local p = piece(chunks, s, material, color)
		local angle = rng:NextNumber(0, 2 * math.pi)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local land = at + out * reach * rng:NextNumber(0.6, 1.4)
		local hit = ground(land)
		local landY = hit and hit.Position.Y or at.Y
		p.CFrame = CFrame.new(at + UP * 0.5)
		p.Parent = folder
		alive += 1
		table.insert(thrown, {
			part = p, from = at + UP * 0.5, to = Vector3.new(land.X, landY + s * 0.25, land.Z), age = 0,
			flight = rng:NextNumber(0.55, 0.9), height = rng:NextNumber(3, 6) + reach * 0.35, lie = rng:NextNumber(1.2, 2.2),
			spin = Vector3.new(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), rng:NextNumber(-9, 9)), size = p.Size,
		})
	end
end

function GroundBreak.update(dt)
	for i = #thrown, 1, -1 do
		local f = thrown[i]
		f.age += dt
		if f.age < f.flight then
			local t = f.age / f.flight
			local pos = f.from:Lerp(f.to, t) + UP * (4 * f.height * t * (1 - t))
			f.part.CFrame = CFrame.new(pos) * CFrame.Angles(f.spin.X * f.age, f.spin.Y * f.age, f.spin.Z * f.age)
		elseif f.age < f.flight + f.lie then
			local k = math.clamp((f.age - f.flight - f.lie + 0.4) / 0.4, 0, 1) -- shrinks in its last 0.4 s
			f.part.Size = f.size * (1 - 0.9 * k)
		else
			f.part:Destroy()
			alive -= 1
			table.remove(thrown, i)
		end
	end
end

---------------------------------------------------------------- the crater

-- scale (0-1) makes a smaller break for a smaller strike (a Meteor Storm's drops): fewer, smaller slabs, no glow.
-- low keeps the slabs small and flat and brief, for a break round the caster's own feet (a Nova), which must not wall
-- in their camera.
function GroundBreak.crater(pos, radius, color, scale, low)
	scale = scale or 1
	local hit = ground(pos)
	if not hit or far(pos) then
		return false
	end
	library()
	local centre = hit.Position
	local material, ground_ = surface(hit)
	local hold = low and 2.4 or 3.2 + 1.8 * scale

	-- the cracks, the glow inside them, the blast mark under both
	local _, mark = plate("CraterMark", centre, radius * 2.9, Assets.scorch, Color3.new(1, 1, 1), 0.12, nil, 0.03)
	fade(mark, hold + 1.5, 2.2)
	local _, cracks = plate("CraterCracks", centre, radius * 2.5, Assets.crack_dark, Color3.new(1, 1, 1), 0.02, nil, 0.05)
	fade(cracks, hold + 0.6, 1.8)
	if scale > 0.5 then
		local _, glow = plate("CraterGlow", centre, radius * 2.5, Assets.crack_glow, color, 0, 3.5, 0.08)
		fade(glow, 0.9, 1.9) -- the cracks glow on a moment after the blast, then cool
	end

	-- slabs of ground heave up round the rim; a second, smaller ring inside a big crater
	local count = math.clamp(math.floor(radius * 1.15 * scale + 0.5), 4, 18)
	local phase = rng:NextNumber(0, 2 * math.pi)
	local function rimRing(n, from, to, sizeK)
		for i = 1, n do
			local a = phase + (i + rng:NextNumber(-0.3, 0.3)) / n * 2 * math.pi
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local spot = ground(centre + out * radius * rng:NextNumber(from, to))
			if spot then
				local m, c = surface(spot)
				local size = math.clamp(radius * sizeK * rng:NextNumber(0.8, 1.2), 1.2, low and 3 or 7.5)
				heave(spot.Position, out, size, low and rng:NextNumber(16, 28) or rng:NextNumber(32, 58), hold * rng:NextNumber(0.85, 1.1), m, c)
			end
		end
	end
	rimRing(count, 0.72, 0.98, (low and 0.24 or 0.44) * (0.6 + 0.4 * scale))
	if radius >= 8 and scale > 0.6 and not low then
		rimRing(math.floor(count * 0.55), 0.38, 0.55, 0.22)
	end

	throw(centre, math.floor((4 + radius * 0.4) * scale + 0.5), math.clamp(radius * 0.16, 0.6, 1.8), radius * 0.9, material, ground_)
	GroundBreak.dust(centre, radius, math.floor(14 + 14 * scale))
	return true
end

-- Cracks and heaved slabs along a line (a beam's path): a few small breaks spaced down it and one at its end.
function GroundBreak.trench(from, to, width, color)
	local length = (to - from) * Vector3.new(1, 0, 1)
	local dist = length.Magnitude
	if dist < 2 then
		return
	end
	local dir = length.Unit
	local side = dir:Cross(UP)
	local steps = math.clamp(math.floor(dist / 9), 1, 6)
	for i = 1, steps do
		local at = from + dir * (dist * i / (steps + 1)) + side * rng:NextNumber(-0.6, 0.6)
		local hit = ground(at)
		if hit then
			local _, cracks = plate("TrenchCracks", hit.Position, width * 2.2, Assets.crack_dark, Color3.new(1, 1, 1), 0.08, nil, 0.05)
			fade(cracks, 3.5, 1.6)
			local _, glow = plate("TrenchGlow", hit.Position, width * 2.2, Assets.crack_glow, color, 0.1, 3, 0.08)
			fade(glow, 0.5, 1.4)
			local m, c = surface(hit)
			for _, s in { -1, 1 } do
				local spot = ground(hit.Position + side * s * width * rng:NextNumber(0.7, 1.0))
				if spot then
					heave(spot.Position, side * s, math.clamp(width * 0.7, 1.2, 4), rng:NextNumber(34, 52), 3.2, m, c)
				end
			end
		end
	end
	GroundBreak.crater(to, width * 1.8, color, 0.7)
end

return GroundBreak
