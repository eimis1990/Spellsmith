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

function Display.populate(goods, library)
	if not library then return end -- A fresh place can still use the original box-kit rack.
	local rack
	for _, p in goods:GetChildren() do
		if p:IsA("BasePart") and (p.Size - Vector3.new(7, .5, 1.2)).Magnitude < .025 then rack = p; break end
	end
	assert(rack, "Wands Market rack base missing")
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

return Display
