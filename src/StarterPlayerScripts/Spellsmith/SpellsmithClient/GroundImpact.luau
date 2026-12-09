-- Local, cosmetic fragments. Sample each chip's footing so volleys can cross paths and ledges.
local GroundImpact = {}
local flying = {}
local rng = Random.new()

function GroundImpact.emit(parent, position, radius, count)
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - position).Magnitude > 175 then return end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local surfaces = { workspace.Terrain }
	local map = workspace:FindFirstChild("Map")
	if map then table.insert(surfaces, map) end
	params.FilterDescendantsInstances = surfaces
	params.RespectCanCollide = true
	local phase = rng:NextNumber(0, 2 * math.pi)
	for i = 1, math.min(count, 80 - #flying) do
		local angle = phase + 2 * math.pi * (i + rng:NextNumber(-0.25, 0.25)) / count
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local origin = position + out * radius * rng:NextNumber(0.55, 1) + Vector3.yAxis * 3
		local hit = workspace:Raycast(origin, -Vector3.yAxis * 13, params)
		if not hit or hit.Normal.Y < 0.45 or hit.Material == Enum.Material.Water then continue end
		local size = math.clamp(radius * 0.16, 0.45, 1.65) * rng:NextNumber(0.65, 1.4)
		local chip = Instance.new("Part")
		chip.Name = "GroundFragment"
		chip.Material = hit.Material
		chip.Color = if hit.Instance == workspace.Terrain then workspace.Terrain:GetMaterialColor(hit.Material) else hit.Instance.Color
		chip.Size = Vector3.new(size, size * rng:NextNumber(0.45, 0.85), size * rng:NextNumber(0.6, 1.15))
		chip.Anchored, chip.CanCollide, chip.CanTouch, chip.CanQuery = true, false, false, false
		chip.CFrame = CFrame.new(hit.Position)
		chip.Parent = parent
		table.insert(flying, { part = chip, age = 0, life = rng:NextNumber(0.52, 0.9),
			start = hit.Position, travel = out * rng:NextNumber(2, 4 + radius * 0.5),
			height = rng:NextNumber(2, 4 + radius * 0.45), spin = rng:NextNumber(-7, 7) })
	end
end

function GroundImpact.update(dt)
	for i = #flying, 1, -1 do
		local f = flying[i]
		f.age += dt
		local t = f.age / f.life
		if t >= 1 then
			f.part:Destroy()
			table.remove(flying, i)
		else
			local pos = f.start + f.travel * t + Vector3.yAxis * (4 * f.height * t * (1 - t))
			f.part.CFrame = CFrame.new(pos) * CFrame.Angles(t * f.spin, f.spin + t * 3, t * 2)
			f.part.Transparency = math.clamp((t - 0.72) / 0.28, 0, 1)
		end
	end
end

return GroundImpact
