-- Run in Studio Edit mode after importing src/. Loads the five owner-uploaded GLBs,
-- restores their material slots, rigs the moving pieces, and fills the existing market rack.
local storage = game:GetService("ServerStorage").Spellsmith
local InsertService = game:GetService("InsertService")
local Display = require(storage.WandDisplay:Clone())
local assets = {114889258013637, 113374049755519, 112396459226629, 113600623839756, 83523052133948}
local expectedMeshes = {7, 9, 17, 22, 39} -- editable Blender pieces, before splitting material primitives
local heights = {2.185, 2.50575, 2.725, 2.975, 3.541}
local glow = {4.8, .74, .36, 1.27, 1.27}
local gold = {"F1B95A", "FFE191", "97521D"}
local pennant = {"6F268D", "501963", gold[1]}
local prefix = "SpellsmithWandLibrary"
local current = storage:FindFirstChild("Wands")
assert(not current or current:GetAttribute(prefix), "ServerStorage.Spellsmith.Wands is already in use")

local function pieceAndSlot(name)
	local stem = name:gsub("^W%d%d ", ""):gsub("\\u2022", "•"):gsub("\\u00e9", "é")
	-- Roblox names later material primitives <mesh>2, <mesh>3, etc. Satellites and
	-- enamel quills already have a space-delimited digit in their original mesh name.
	local part, suffix = stem:match("^(Satellite [12])(%d*)$")
	if part then return part, tonumber(suffix) or 1 end
	if stem:find("enamel quill ", 1, true) then return stem, 1 end
	part, suffix = stem:match("^(.-)(%d+)$")
	return part or stem, tonumber(suffix) or 1
end

local function finish(mesh, name, slot, tier)
	local surface = mesh:FindFirstChildOfClass("SurfaceAppearance")
	if surface then
		assert(surface.ColorMap ~= "", "Missing GLB color map on " .. mesh.Name)
		if surface.NormalMap == surface.ColorMap then surface.NormalMap = "" end
		mesh.Color = Color3.new(1, 1, 1)
		if name:find("wood", 1, true) or name:find("twig", 1, true) or name:find("shaft", 1, true)
			or name:find("shoot", 1, true) or name:find("leather", 1, true) then return end
		-- The importer leaves unresolved local texture indices in the emissive mask.
		-- The Blender jewel uses its own facet image for both albedo and emission.
		surface.EmissiveMaskContent = surface.ColorMapContent
		surface.EmissiveStrength = if name:find("Satellite", 1, true) then 1.55 else glow[tier]
		return
	end
	local color, material = gold[slot] or gold[1], Enum.Material.Metal
	if name:find("leather binding", 1, true) then
		color, material = "4B235E", Enum.Material.Leather
	elseif name:find("swallowtail", 1, true) then
		color = pennant[slot]
		material = if slot == 3 then Enum.Material.Metal else Enum.Material.Fabric
	elseif name:find("embroidery", 1, true) then
		color = gold[2]
	elseif name:find("channel", 1, true) or name:find("enamel seat", 1, true) then
		color, material = "572274", Enum.Material.SmoothPlastic
	elseif name:find("enamel quill", 1, true) then
		color, material = "FFC8FF", Enum.Material.Neon
	end
	mesh.Color, mesh.Material = Color3.fromHex(color), material
end

local function pivot(rig, name, cf, parent, turns)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, Vector3.new(.05, .05, .05), cf
	p.Transparency, p.Anchored, p.Massless = 1, parent == nil, true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Parent = rig
	if parent then
		local motor = Instance.new("Motor6D")
		motor.Name, motor.Part0, motor.Part1 = name .. "Joint", parent, p
		motor.C0 = parent.CFrame:ToObjectSpace(cf)
		if turns then motor:SetAttribute("TurnsPerLoop", turns) else motor:SetAttribute("HoverRise", .09) end
		motor:AddTag("SpellsmithWandIdle")
		motor.Parent = p
	end
	return p
end

local function sparkles(parent, name, offset, rate, size, lifetime, texture)
	local a = Instance.new("Attachment")
	a.Name, a.Position, a.Parent = name, offset, parent
	local e = Instance.new("ParticleEmitter")
	e.Name, e.Texture, e.Rate = name, texture, rate
	e.Color = ColorSequence.new(Color3.fromRGB(255, 216, 255), Color3.fromRGB(172, 87, 255))
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, .22), NumberSequenceKeypoint.new(.22, .04), NumberSequenceKeypoint.new(1, 1),
	})
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size*.64), NumberSequenceKeypoint.new(.22, size), NumberSequenceKeypoint.new(1, .012),
	})
	e.Lifetime, e.Speed = NumberRange.new(lifetime*.7, lifetime), NumberRange.new(.04, .20)
	e.SpreadAngle, e.Rotation, e.RotSpeed = Vector2.new(180, 180), NumberRange.new(0, 360), NumberRange.new(-65, 65)
	e.LightEmission, e.LightInfluence, e.LockedToPart = .9, 0, false
	e.Parent = a
end

local TWINKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SOFT_MOTE = "rbxassetid://127881081684496" -- soft white sprite already used by the lobby portal

local function weld(group, driver)
	for _, mesh in group:GetChildren() do
		local joint = Instance.new("WeldConstraint")
		joint.Name, joint.Part0, joint.Part1 = "Mount", driver, mesh
		joint.Parent = mesh
	end
end

local function build(tier)
	local imported = InsertService:LoadAsset(assets[tier])
	local wand = Instance.new("Model")
	wand.Name = string.format("Wand%02d", tier)
	wand:SetAttribute("WandTier", tier)
	wand:SetAttribute("SourceAssetId", assets[tier])
	local pieces = Instance.new("Folder")
	pieces.Name, pieces.Parent = "Pieces", wand
	local groups = {}
	for _, m in imported:GetDescendants() do
		if m:IsA("MeshPart") then
			for _, child in m:GetChildren() do
				if not child:IsA("SurfaceAppearance") then child:Destroy() end
			end
			local name, slot = pieceAndSlot(m.Name)
			local group = groups[name]
			if not group then
				group = Instance.new("Model")
				group.Name, group.Parent = name, pieces
				groups[name] = group
			end
			finish(m, name, slot, tier)
			m.Name = "Facet" .. slot
			m.Anchored, m.Massless = false, true
			m.CanCollide, m.CanTouch, m.CanQuery = false, false, false
			m.Parent = group
		end
	end
	imported:Destroy()
	assert(#pieces:GetChildren() == expectedMeshes[tier], wand.Name .. " is missing Blender pieces")
	local box, size = wand:GetBoundingBox()
	assert(math.abs(size.Y-heights[tier]) < .02, wand.Name .. " imported at the wrong size")
	wand:SetAttribute("GripAboveBase", size.Y/2-box.Y)
	local rig = Instance.new("Folder")
	rig.Name, rig.Parent = "Rig", wand
	local grip = pivot(rig, "Grip", CFrame.identity, nil)
	wand.PrimaryPart = grip
	local drivers = {}
	if tier >= 3 then
		local focus = groups["Suspended focus"]:GetBoundingBox()
		drivers["Suspended focus"] = pivot(rig, "Focus", CFrame.new(focus.Position), grip, 1)
	end
	if tier == 4 then
		local left = groups["Satellite 1"]:GetBoundingBox()
		local right = groups["Satellite 2"]:GetBoundingBox()
		local orbitCF = CFrame.new((left.Position+right.Position)/2) * CFrame.Angles(-.18, 0, 0)
		local orbit = pivot(rig, "Orbit", orbitCF, grip, 1)
		for i, cf in {left, right} do
			local moon = pivot(rig, "Satellite"..i, CFrame.new(cf.Position)*orbitCF.Rotation, orbit, -2)
			drivers["Satellite "..i] = moon
			sparkles(moon, "CometMotes", Vector3.zero, 18, .115, .46, SOFT_MOTE)
			sparkles(moon, "CometSparkles", Vector3.zero, 5, .10, .35, TWINKLE)
		end
	elseif tier == 5 then
		local starCF = groups["Hovering north star"]:GetBoundingBox()
		local star = pivot(rig, "Star", CFrame.new(starCF.Position), grip, nil)
		drivers["Hovering north star"], drivers["North star • luminous heart"] = star, star
		local haloCF = drivers["Suspended focus"].CFrame * CFrame.Angles(.16, 0, .29)
		local halo = pivot(rig, "Halo", haloCF, grip, .5)
		for _, sign in {-1, 1} do
			sparkles(halo, if sign < 0 then "WestWisp" else "EastWisp", Vector3.new(sign*.68, 0, 0), 16, .13, .85, SOFT_MOTE)
		end
		sparkles(star, "StarTwinkle", Vector3.new(0,.07,0), 5, .16, .64, TWINKLE)
	end
	for name, group in groups do weld(group, drivers[name] or grip) end
	return wand
end

-- Build and validate every template before replacing any installed copy.
local library = Instance.new("Folder")
library.Name = "Wands"
library:SetAttribute(prefix, true)
for tier = 1, #assets do
	local wand = build(tier)
	wand.Parent = library
end
local market = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Lobby")
market = market and market:FindFirstChild("WandsMarket")
if market then Display.populate(market.stall_goods_wands, library) end
if current then current:Destroy() end
library.Parent = storage
game:GetService("ChangeHistoryService"):SetWaypoint("Install the five Spellsmith wands")
return "Built five wand templates and updated the Wands & Staffs rack when present."
