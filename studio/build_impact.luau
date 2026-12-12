-- Builds ReplicatedStorage.SpellsmithImpact, the rock pieces of a tier 5 spell's broken ground
-- (wiki/concepts/spell-tiers.md), from the model tools/vfx/upload_impact.py uploaded (tools/vfx/impact_rocks.py made it
-- in headless Blender). Run in Studio Edit mode; running it again rebuilds the folder. The client (GroundBreak.luau)
-- clones the pieces, sizes them per impact and paints them with the material and colour of the ground they break out
-- of; without the folder it builds plain blocks instead.
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ROCKS = 74390427601955 -- "Spellsmith impact rocks": Slab1-6 (flat-topped ground plates) and Chunk1-4

local model = InsertService:LoadAsset(ROCKS)
local old = ReplicatedStorage:FindFirstChild("SpellsmithImpact")
if old then
	old:Destroy()
end
local root = Instance.new("Folder")
root.Name = "SpellsmithImpact"
root:SetAttribute("Source", "rbxassetid://" .. ROCKS)
local rocks = Instance.new("Folder")
rocks.Name = "Rocks"
rocks.Parent = root

local made = {}
for _, part in model:GetDescendants() do
	if part:IsA("MeshPart") then
		local size = part.Size
		part.Size = size / math.max(size.X, size.Y, size.Z) -- longest side 1 stud; the client scales it
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = true
		part.Material = Enum.Material.Ground
		part.Color = Color3.fromRGB(110, 90, 70)
		part.Parent = rocks
		table.insert(made, part.Name)
	end
end
model:Destroy()
table.sort(made)
assert(#made == 10, "expected 10 pieces, got " .. #made)
root.Parent = ReplicatedStorage
return "ok: SpellsmithImpact with " .. table.concat(made, ", ")
