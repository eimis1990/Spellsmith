-- Builds ReplicatedStorage.SpellsmithMythic, the mesh pieces of the mythic spells' big effects
-- (wiki/entities/mythic-effects.md), from the model tools/vfx/upload_mythic.py uploaded (tools/vfx/mythic_meshes.py made
-- it in headless Blender). Run in Studio Edit mode; running it again rebuilds the folder. The client (Spectacle.luau)
-- clones the pieces, sizes, colours and moves them; without the folder it builds plain wedges and balls instead.
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MESHES = 87123007670304 -- "Spellsmith mythic effect meshes": Spike, Lance, Thorn, Spire, Star, Torus, Blade, Funnel
local BOTH_SIDES = { Funnel = true, Blade = true } -- seen from inside or from below too

local model = InsertService:LoadAsset(MESHES)
local old = ReplicatedStorage:FindFirstChild("SpellsmithMythic")
if old then
	old:Destroy()
end
local root = Instance.new("Folder")
root.Name = "SpellsmithMythic"
root:SetAttribute("Source", "rbxassetid://" .. MESHES)
local meshes = Instance.new("Folder")
meshes.Name = "Meshes"
meshes.Parent = root

local made = {}
for _, part in model:GetDescendants() do
	if part:IsA("MeshPart") then
		local size = part.Size
		part.Size = size / math.max(size.X, size.Y, size.Z) -- its longest side 1 stud; the client scales it
		part.CFrame = CFrame.new() -- as it was made: standing along +Y (the flat ones lying in X and Z)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = Color3.new(1, 1, 1)
		part.DoubleSided = BOTH_SIDES[part.Name] == true
		part.Parent = meshes
		table.insert(made, string.format("%s (%.2f, %.2f, %.2f)", part.Name, part.Size.X, part.Size.Y, part.Size.Z))
	end
end
model:Destroy()
table.sort(made)
assert(#made == 8, "expected 8 pieces, got " .. #made)
root.Parent = ReplicatedStorage
return "ok: SpellsmithMythic with " .. table.concat(made, ", ")
