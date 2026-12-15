-- Run in Studio Edit, after src/ is in the place: builds ServerStorage.Spellsmith.Capes, the twenty wizard capes
-- (wiki/entities/wizard-capes.md), from the skinned models uploaded by assets/models/capes/upload.py. Each becomes a
-- Model named after its cape id holding one MeshPart "Cape" with its bones and a SurfaceAppearance: the colour map the
-- importer made, and the uploaded normal, metalness, roughness and glow maps. The mesh's pivot is the cape's origin
-- (the wearer's torso's top-back edge, where the model stood at the world origin when loaded), so CapeService can put
-- it on any avatar from there. The folder is kept in the place (SurfaceAppearance maps can only be set in Studio).
local InsertService = game:GetService("InsertService")
local storage = game:GetService("ServerStorage").Spellsmith
local Data = require(storage.CapeData:Clone()) -- a clone: Studio caches a module's first require

local function build(id, d)
	local asset = InsertService:LoadAsset(d.model)
	local rig = asset:FindFirstChildWhichIsA("Model") or asset
	rig.Parent = nil
	asset:Destroy()
	for _, child in rig:GetChildren() do
		if not child:IsA("BasePart") then
			child:Destroy() -- the importer's InitialPoses folder and AnimationController: the client poses the bones
		end
	end
	local mesh = rig:FindFirstChildWhichIsA("MeshPart")
	assert(mesh, id .. ": no MeshPart in model " .. d.model)
	mesh.Name = "Cape"
	mesh.Anchored = true -- the template stands still; CapeService welds its clones
	mesh.CanCollide, mesh.CanTouch, mesh.CanQuery, mesh.Massless = false, false, false, true
	mesh.CastShadow = true
	assert((mesh.Size - d.size).Magnitude < 0.1, string.format("%s: imported %s, built %s", id, tostring(mesh.Size), tostring(d.size)))

	local look = Instance.new("SurfaceAppearance")
	look.ColorMap = mesh.TextureID
	look.NormalMap = d.normal
	look.MetalnessMap = d.metalness
	look.RoughnessMap = d.roughness
	look.EmissiveMaskContent = Content.fromUri(d.emissive)
	look.EmissiveStrength = d.glow
	look.EmissiveTint = Color3.new(1, 1, 1)
	if d.colorAlpha then -- the Phantom Veil fades out towards its hem: its own colour map, with the alpha
		look.ColorMap = d.colorAlpha
		look.AlphaMode = Enum.AlphaMode.Transparency
	end
	look.Parent = mesh
	mesh.Transparency = d.transparency or 0 -- the Holo Mantle is see-through

	local bones = 0
	for _, b in mesh:GetDescendants() do
		if b:IsA("Bone") then
			bones += 1
		end
	end
	local model = Instance.new("Model")
	model.Name = id
	mesh.Parent = model
	model.PrimaryPart = mesh
	-- the pivot at the cape's origin, the world origin while it stands here: set on the part, since a clone of a model
	-- with a PrimaryPart takes its pivot from PivotOffset
	mesh.PivotOffset = mesh.CFrame:Inverse()
	model:SetAttribute("SourceAssetId", d.model)
	model:SetAttribute("Glow", d.glow)
	rig:Destroy()
	return model, string.format("%s: %d bones, size %s, centre %s", id, bones, tostring(mesh.Size), tostring(mesh.Position))
end

local folder = Instance.new("Folder")
folder.Name = "Capes"
local report = {}
for id, d in Data do
	if type(d) == "table" then -- Data.props is the moving parts' model (studio/build_cape_fx.luau)
		local model, line = build(id, d)
		model.Parent = folder
		table.insert(report, line)
	end
end
local old = storage:FindFirstChild("Capes")
if old then
	old:Destroy()
end
folder.Parent = storage
table.sort(report)
return "ok: capes\n" .. table.concat(report, "\n")
