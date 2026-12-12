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

-- Tier colours and materials (2026-12-12, the owner's direction after the "Epic staffs" sheet; wiki/entities/
-- wizard-staffs.md). Staff I keeps the finishes above. Each later staff replaces a finish kind, or one piece's finish
-- (pieces), so the five read apart and match the wand of their tier: II frost blue, III green, IV orange, V white.
local M = Enum.Material
local THEMES = {
	[2] = { -- Frost: frosted silver horns, pale silver fittings, a deep blue shaft, ice-blue diamonds
		Gold = { "D5E0EC", M.Metal }, Silver = { "C4E6F7", M.Ice }, Plum = { "5B86B8", M.Metal },
		Lacquer = { "263F6B", M.SmoothPlastic }, Diamond = { "6FD3FF", M.Glass }, DiamondLight = { "C6F1FF", M.Glass },
	},
	[3] = { -- Grove: the gold sun wheel on living wood, leaf-green shoulders, a vine round the shaft, emeralds
		Silver = { "5FA83F", M.SmoothPlastic }, Plum = { "5A3A22", M.Wood }, Lacquer = { "7A5230", M.Wood },
		Diamond = { "25D062", M.Glass }, DiamondLight = { "9CFFB6", M.Glass },
		pieces = { ["Winding gold ribbon"] = { "3F8A34", M.SmoothPlastic } },
	},
	[4] = { -- Inferno: an obsidian crescent veined with lava, fire-gold fittings, a basalt shaft, fire diamonds
		Gold = { "E8953A", M.Metal }, Enamel = { "B4552D", M.CrackedLava }, Plum = { "2E2624", M.Basalt },
		Lacquer = { "2B2422", M.Basalt }, Diamond = { "FF8A12", M.Glass }, DiamondLight = { "FFB833", M.Glass },
	},
	[5] = { -- Celestial: gold on midnight-blue enamel, a midnight shaft, white diamonds
		Enamel = { "1C2A66", M.SmoothPlastic }, Plum = { "141C45", M.Metal }, Lacquer = { "1A2352", M.SmoothPlastic },
		Diamond = { "EAF4FF", M.Glass }, DiamondLight = { "FFFFFF", M.Glass },
	},
}

-- Ornaments the Blender pieces have on the front (-Z) only, copied to the back (2026-12-12): each copy is turned half
-- a turn about the upright line through z = plane (0, the shaft, unless named). A copy follows its original's pivot.
local MIRRORED = {
	[2] = { "Gold keystone" },
	[3] = { "Throat • bezel", "Throat • inset diamond", "Wheel keystone" },
	[4] = { "Throat • bezel", "Throat • inset diamond" },
	[5] = {
		"Throat • gold clasp", "Throat • seated diamond", "Gold throat fillet", "Collar gold drop",
		{ "Gold crescent • left", plane = -.03 }, { "Gold crescent • right", plane = -.03 }, -- the shoulders' middle
	},
}

local function applyFinish(part, kind, tier, piece)
	if kind == "Walnut" or kind == "Leather" then
		local surface = assert(part:FindFirstChildOfClass("SurfaceAppearance"), "Missing baked finish")
		assert(surface.ColorMap:match("^rbxassetid://%d+$") and surface.NormalMap:match("^rbxassetid://%d+$")
			and surface.NormalMap ~= surface.ColorMap, "Missing baked color or normal map")
		part.Color = Color3.new(1, 1, 1)
	else
		local theme = THEMES[tier] or {}
		local finish = theme.pieces and theme.pieces[piece] or theme[kind] or finishes[kind]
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
			applyFinish(part, data.finish, tier, data.group.Name)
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
	for _, entry in MIRRORED[tier] or {} do
		local name = if type(entry) == "table" then entry[1] else entry
		local plane = type(entry) == "table" and entry.plane or 0
		local original = assert(pieces:FindFirstChild(name), staff.Name .. " has no " .. name .. " to copy to the back")
		local copy = original:Clone()
		copy.Name = name .. " • back"
		local turn = CFrame.new(0, 0, 2 * plane) * CFrame.Angles(0, math.pi, 0) -- the grip sits at the origin
		for _, part in copy:GetChildren() do
			local mount = part:FindFirstChild("Mount")
			local driver = mount.Part0
			mount:Destroy() -- welded again once moved
			part.CFrame = turn * part.CFrame
			local weld = Instance.new("WeldConstraint")
			weld.Name, weld.Part0, weld.Part1, weld.Parent = "Mount", driver, part, part
		end
		copy.Parent = pieces
	end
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
