-- Rebuilds the authored enemy rigs from their Roblox model IDs in one swap.
local storage = game:GetService("ServerStorage").Spellsmith
local manifest = require(storage.EnemyImportData:Clone())
local assets = {GreenSlime = 134463740176376, FrostSlime = 82009040114724, Golem = 82598419922036, Guardian = 111392302459572}
local heights = {GreenSlime = 2.95, FrostSlime = 3.53, Golem = 7.20, Guardian = 8.09}
local jelly = {Green = true, Lime = true, ["Green Shade"] = true, Blue = true, ["Blue Edge"] = true, ["Blue Shade"] = true}

local function visual(part)
	part.Anchored, part.Massless = false, true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
end

local function style(part, finish, color)
	part.Color = Color3.fromHex(color)
	part.Material = Enum.Material.SmoothPlastic
	if jelly[finish] then
		part.Transparency = .26
		part.Reflectance = .05
	elseif finish:match("^Steel") then
		part.Material = Enum.Material.Metal
	elseif finish == "Amber" or finish == "Heart" or finish == "Glint" then
		part.Material = Enum.Material.Neon
	elseif finish:match("^Ice") or finish:match("^Spine") or finish:match("^Cyan") then
		part.Reflectance = .12
	end
end

local function build(kind, id)
	local spec = manifest[kind]
	local rig = Instance.new("Model")
	rig.Name = kind
	rig:SetAttribute("SourceAssetId", id)
	local pivots = {}
	local motorCount, softCount = 0, 0
	for name, row in spec.joints do
		local pivot = Instance.new("Part")
		visual(pivot)
		pivot.Name, pivot.Transparency, pivot.CastShadow = name, 1, false
		pivot.Size, pivot.Position = Vector3.one * .05, row[2]
		pivot.Parent = rig
		pivots[name] = pivot
	end
	for name, row in spec.joints do
		local pivot, parent = pivots[name], pivots[row[1]]
		if parent then
			local joint = Instance.new("Motor6D")
			joint.Name, joint.Part0, joint.Part1 = name, parent, pivot
			joint.C0 = parent.CFrame:ToObjectSpace(pivot.CFrame)
			joint.Parent = pivot
			motorCount += 1
		else
			pivot.Anchored, rig.PrimaryPart = true, pivot
		end
	end
	local imported = game:GetService("InsertService"):LoadAsset(id)
	local seen = {}
	local bottom, top = math.huge, -math.huge
	for _, part in imported:GetDescendants() do
		if not part:IsA("MeshPart") then continue end
		local name = part.Name
		local row = assert(spec.pieces[name], "Unknown imported piece " .. name)
		assert(not seen[name], "Duplicate imported piece " .. name)
		seen[name] = true
		local driver = pivots[row[1]]
		if driver.Name == "Squash and stretch" then softCount += 1 end
		assert((part.Position - row[4]).Magnitude < .04, "Imported centre differs for " .. kind .. "." .. name .. " " .. tostring(part.Position))
		part:ClearAllChildren()
		visual(part)
		style(part, row[2], row[3])
		part.Name, part.Parent = row[2], driver
		local weld = Instance.new("Weld")
		weld.Name, weld.Part0, weld.Part1 = "Mount", driver, part
		weld.C0 = driver.CFrame:ToObjectSpace(part.CFrame)
		weld.Parent = part
		local half = part.Size * .5
		local cf = part.CFrame
		local dy = math.abs(cf.XVector.Y) * half.X + math.abs(cf.YVector.Y) * half.Y + math.abs(cf.ZVector.Y) * half.Z
		bottom, top = math.min(bottom, cf.Y - dy), math.max(top, cf.Y + dy)
	end
	imported:Destroy()
	for name in spec.pieces do assert(seen[name], "Missing " .. kind .. "." .. name) end
	assert(math.abs(top - bottom - heights[kind]) < .06, "Wrong imported height: " .. kind .. " " .. (top - bottom))
	rig:SetAttribute("MotorCount", motorCount)
	rig:SetAttribute("SoftCount", softCount)
	rig:SetAttribute("MeshHeight", top - bottom)
	rig:SetAttribute("MeshBottom", bottom)
	return rig
end

local function install()
	local old = storage:FindFirstChild("EnemyModels")
	assert(not old or old:GetAttribute("ForestPathLibrary"), "EnemyModels is already in use")
	local library = Instance.new("Folder")
	library.Name = "EnemyModels"
	library:SetAttribute("ForestPathLibrary", true)
	for kind, id in assets do build(kind, id).Parent = library end
	if old then old:Destroy() end
	library.Parent = storage
	return library
end

return {install = install}
