-- Populate the existing seven-stud rack, using its current position and orientation.
local Display = {}

local function isOriginalWandPart(p, rack)
	local v = rack.CFrame:PointToObjectSpace(p.Position)
	local peg = math.round((v.X + 2.8) / 1.12)
	if peg < 0 or peg > 5 or math.abs(v.X - (-2.8 + peg * 1.12)) > .025 then return false end
	local function matches(size, y, z)
		return (p.Size - size).Magnitude < .025 and math.abs(v.Y-y) < .025 and math.abs(v.Z-z) < .025
	end
	return matches(Vector3.new(.22, 2.8, .22), 1.65, 0)
		or matches(Vector3.new(.3, .3, .3), .50, 0)
		or matches(Vector3.new(.5, .5, .5), 3.10, .20)
end

local function counterRack(goods)
	for _, part in goods:GetChildren() do
		if part:IsA("BasePart") and (part.Size - Vector3.new(7, .5, 1.2)).Magnitude < .025 then return part end
	end
	error("Wands Market rack base missing")
end

function Display.populate(goods, library)
	if not library then return end -- A fresh place can still use the original box-kit rack.
	local rack = counterRack(goods)
	local old = goods:FindFirstChild("WandDisplay")
	assert(not old or old:GetAttribute("SpellsmithWandDisplay"), "WandDisplay is already in use")
	local display = Instance.new("Folder")
	display.Name = "WandDisplay"
	display:SetAttribute("SpellsmithWandDisplay", true)
	for tier = 1, 5 do
		local wand = assert(library:FindFirstChild(string.format("Wand%02d", tier)), "Missing wand template"):Clone()
		local height = rack.Size.Y / 2 + wand:GetAttribute("GripAboveBase") - .012
		wand:PivotTo(rack.CFrame * CFrame.new((3-tier) * 1.45, height, 0))
		wand.Parent = display
	end
	-- Keep the six original kit props in the file. The rack, boxes and hand-placed decor stay visible.
	for _, p in goods:GetChildren() do
		if p:IsA("BasePart") and isOriginalWandPart(p, rack) then
			p.Transparency = 1
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			-- The classic stud finish may also have per-face Texture instances.
			for _, face in p:GetChildren() do
				if face:IsA("Decal") then face.Transparency = 1 end
			end
		end
	end
	if old then old:Destroy() end
	display.Parent = goods
end

-- A floor stand off the north end of the counter. The separate sockets accommodate the wider crowns.
function Display.populateStaffs(goods, library)
	if not library then return end
	local old = goods:FindFirstChild("StaffDisplay")
	assert(not old or old:GetAttribute("SpellsmithStaffDisplay"), "StaffDisplay is already in use")
	local display = Instance.new("Folder")
	display.Name = "StaffDisplay"
	display:SetAttribute("SpellsmithStaffDisplay", true)
	local stand = Instance.new("Model")
	stand.Name, stand.Parent = "Stand", display
	local floor = counterRack(goods).CFrame * CFrame.new(13.45, -3.85, -1.85)
	local function timber(name, size, offset, material, color)
		local part = Instance.new("Part")
		part.Name, part.Size, part.CFrame = name, size, floor * CFrame.new(offset)
		part.Anchored, part.CanTouch = true, false
		part.Material, part.Color = material, Color3.fromHex(color)
		part.Parent = stand
		return part
	end
	local length = 13.7
	local wood, metal = Enum.Material.Wood, Enum.Material.Metal
	for _, x in {-6.30, 6.30} do
		timber("Foot", Vector3.new(.64,.24,1.42), Vector3.new(x,.12,.13), wood, "563A35")
		timber("Upright", Vector3.new(.30,1.63,.32), Vector3.new(x,1.045,.51), wood, "67483C")
		timber("Post cap", Vector3.new(.39,.12,.41), Vector3.new(x,1.92,.51), metal, "CF9C4B")
	end
	timber("Lower rail", Vector3.new(length,.31,.98), Vector3.new(0,.40,.12), wood, "69483C")
	timber("Brass edge", Vector3.new(length,.046,.054), Vector3.new(0,.44,-.38), metal, "CF9C4B")
	timber("Back rail", Vector3.new(12.6,.19,.20), Vector3.new(0,1.64,.52), wood, "563A35")
	-- Read left to right from the shopper's side; the spacing increases with the size of the head.
	for tier, x in {5.62, 3.60, 1.14, -1.65, -4.95} do
		local staff = assert(library:FindFirstChild(string.format("Staff%02d", tier)), "Missing staff"):Clone()
		timber("Socket", Vector3.new(.50,.10,.50), Vector3.new(x,.60,0), metal, "BF8C49")
		staff:PivotTo(floor * CFrame.new(x, .64 + staff:GetAttribute("GripAboveBase"), 0))
		staff.Parent = display
	end
	if old then old:Destroy() end
	display.Parent = goods
end

return Display
