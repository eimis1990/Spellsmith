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

-- Only the wand merchant exchanges the two kit shelves and their boxed stock for wall mounts.
local function removeShelfParts(parent, board, sizes)
	for _, part in parent:GetChildren() do
		if part:IsA("BasePart") and math.abs(board.CFrame:PointToObjectSpace(part.Position).Z + .8) < .03 then
			for _, size in sizes do
				if (part.Size - size).Magnitude < .03 then part:Destroy(); break end
			end
		end
	end
end

function Display.populateStaffs(goods, library)
	if not library then return end
	local old = goods:FindFirstChild("StaffDisplay")
	assert(not old or old:GetAttribute("SpellsmithStaffDisplay"), "StaffDisplay is already in use")
	local stall = goods.Parent.market_stall
	local board
	for _, part in stall:GetChildren() do
		if part:IsA("BasePart") and (part.Size - Vector3.new(14, 6.4, .8)).Magnitude < .03 then
			board = part
			break
		end
	end
	assert(board, "Wands Market backboard missing")
	local display = Instance.new("Folder")
	display.Name = "StaffDisplay"
	display:SetAttribute("SpellsmithStaffDisplay", true)
	local mounts = Instance.new("Model")
	mounts.Name, mounts.Parent = "WallMounts", display
	-- Back the crowns above the original low board so they read against the stall from the aisle.
	local backing = Instance.new("Part")
	backing.Name, backing.Size = "Linen backing", Vector3.new(13.9,7.65,.06)
	backing.CFrame = board.CFrame * CFrame.new(0,2.4,-.431)
	backing.Material, backing.Color = Enum.Material.Fabric, Color3.fromHex("D2B696")
	backing.Anchored, backing.CanCollide, backing.CanTouch, backing.CanQuery = true, false, false, false
	backing.Parent = mounts
	local function brass(name, size, offset)
		local part = Instance.new("Part")
		part.Name, part.Size, part.CFrame = name, size, board.CFrame * CFrame.new(offset)
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
		part.Material, part.Color = Enum.Material.Metal, Color3.fromHex("B88A49")
		part.Parent = mounts
	end
	-- Spacing follows the crown widths. The pommels hang clear and the shafts sit in individual brass forks.
	for tier, x in {5.95, 3.92, 1.44, -1.36, -4.95} do
		local staff = assert(library:FindFirstChild(string.format("Staff%02d", tier)), "Missing staff"):Clone()
		local z = -1.23
		local y = 5.94 - staff:GetExtentsSize().Y + staff:GetAttribute("GripAboveBase")
		staff:PivotTo(board.CFrame * CFrame.new(x, y, z))
		staff.Parent = display
		brass("Backplate", Vector3.new(.45,.44,.10), Vector3.new(x,y,-.44))
		brass("Fork base", Vector3.new(.46,.13,.61), Vector3.new(x,y,-.79))
		for _, sign in {-1,1} do
			brass("Prong", Vector3.new(.09,.13,.29), Vector3.new(x+sign*.185,y,-1.23))
		end
	end
	removeShelfParts(stall, board, {Vector3.new(13,.3,1.6), Vector3.new(.6,6.4,1.8)})
	removeShelfParts(goods, board, {Vector3.new(2.4,.4,.8), Vector3.new(.3,.42,.84)})
	if old then old:Destroy() end
	display.Parent = goods
end

return Display
