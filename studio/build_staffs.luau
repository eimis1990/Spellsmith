-- Run in Studio Edit after syncing src/. Each ID is an owner-uploaded staff GLB.
local storage = game:GetService("ServerStorage").Spellsmith
local InsertService = game:GetService("InsertService")
local manifest = require(storage.StaffImportData:Clone())
local display = require(storage.WandDisplay:Clone())
local ids = {132159275009921, 94530651145674, 125077043807923, 88728739833183, 125588164849385}
local heights = {5.4535, 5.576, 6.136, 6.476, 6.644}
local finishes = {
	Gold = {"F6B443", Enum.Material.Metal}, Silver = {"B49FAC", Enum.Material.Metal},
	Plum = {"513046", Enum.Material.Metal}, Enamel = {"50236E", Enum.Material.SmoothPlastic},
	Lacquer = {"5A2975", Enum.Material.SmoothPlastic}, LeatherEdge = {"A56B48", Enum.Material.Leather},
	Diamond = {"A121EB", Enum.Material.Glass}, DiamondLight = {"B84BF5", Enum.Material.Glass},
}

local function applyFinish(part, kind)
	if kind == "Walnut" or kind == "Leather" then
		local surface = assert(part:FindFirstChildOfClass("SurfaceAppearance"), "Missing baked finish")
		assert(surface.ColorMap:match("^rbxassetid://%d+$") and surface.NormalMap:match("^rbxassetid://%d+$")
			and surface.NormalMap ~= surface.ColorMap, "Missing baked color or normal map")
		part.Color = Color3.new(1, 1, 1)
	else
		local finish = finishes[kind]
		part.Color, part.Material = Color3.fromHex(finish[1]), finish[2]
		if part.Material == Enum.Material.Glass then
			part.Reflectance, part.Transparency = .12, .06
		end
	end
end

local function pivot(rig, name, position)
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame = name, Vector3.new(.05, .05, .05), CFrame.new(position)
	part.Transparency, part.Massless, part.CastShadow = 1, true, false
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Parent = rig
	return part
end

local function build(tier)
	local staff = Instance.new("Model")
	staff.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	staff.Name = string.format("Staff%02d", tier)
	staff:SetAttribute("StaffTier", tier)
	staff:SetAttribute("SourceAssetId", ids[tier])
	local rig, pieces = Instance.new("Folder"), Instance.new("Folder")
	rig.Name, rig.Parent = "Rig", staff
	pieces.Name, pieces.Parent = "Pieces", staff
	local grip = pivot(rig, "Grip", Vector3.zero)
	grip.Anchored, staff.PrimaryPart = true, grip
	-- Exact source names distinguish existing digits (e.g. "Pendant cap 103") from Roblox's slot suffixes.
	local byName = {}
	for name, specs in manifest[tier] do
		local group = Instance.new("Model")
		group.Name, group.Parent = name, pieces
		local driver = grip
		if specs.pivot then
			driver = pivot(rig, name, specs.pivot)
			local joint = Instance.new("Motor6D")
			joint.Name, joint.Part0, joint.Part1 = "Spin", grip, driver
			joint.C0 = grip.CFrame:ToObjectSpace(driver.CFrame)
			joint:SetAttribute("TurnsPerLoop", 1)
			joint:SetAttribute("LoopSeconds", 8)
			joint:AddTag("SpellsmithWandIdle")
			joint.Parent = driver
		end
		for slot = 1, #specs do
			local key = name .. (if slot == 1 then "" else tostring(slot))
			assert(not byName[key], "Duplicate GLB primitive " .. key)
			byName[key] = {group = group, driver = driver, finish = specs[slot], slot = slot}
		end
	end
	local imported = InsertService:LoadAsset(ids[tier])
	for _, part in imported:GetDescendants() do
		if part:IsA("MeshPart") then
			local name = part.Name:gsub("^S%d%d ", ""):gsub("\\u2022", "•")
			local data = assert(byName[name], "Unknown material primitive " .. part.Name)
			byName[name] = nil
			for _, child in part:GetChildren() do
				if not child:IsA("SurfaceAppearance") then child:Destroy() end
			end
			applyFinish(part, data.finish)
			part.Name = "Facet" .. data.slot
			part.Anchored, part.Massless = false, true
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			part.Parent = data.group
			local weld = Instance.new("WeldConstraint")
			weld.Name, weld.Part0, weld.Part1, weld.Parent = "Mount", data.driver, part, part
		end
	end
	imported:Destroy()
	assert(not next(byName), "Missing GLB primitive in " .. staff.Name .. ": " .. tostring(next(byName)))
	local box, size = staff:GetBoundingBox()
	assert(math.abs(size.Y - heights[tier]) < .02, staff.Name .. " imported at the wrong height")
	staff:SetAttribute("GripAboveBase", size.Y / 2 - box.Y)
	return staff
end

local previous = storage:FindFirstChild("Staffs")
assert(not previous or previous:GetAttribute("SpellsmithStaffLibrary"), "Staffs is already in use")
local library = Instance.new("Folder")
library.Name = "Staffs"
library:SetAttribute("SpellsmithStaffLibrary", true)
for tier = 1, #ids do build(tier).Parent = library end
local lobby = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Lobby")
local market = lobby and lobby:FindFirstChild("WandsMarket")
if market then display.populateStaffs(market.stall_goods_wands, library) end
if previous then previous:Destroy() end
library.Parent = storage
game:GetService("ChangeHistoryService"):SetWaypoint("Install the five Wands & Staffs staffs")
return "Installed five staff templates and mounted the staffs behind the merchant when present."
