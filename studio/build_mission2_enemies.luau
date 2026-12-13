-- Run in Studio Edit, after src/ is in the place: builds ServerStorage.Spellsmith.Mission2EnemyModels, the four
-- Mission 2 enemies (Venom Spitter, Spore Shaman, Mire Brute, Mycelium Overlord), from the skinned models uploaded by
-- assets/models/mission2_enemies/upload.py (wiki/entities/mission-2-enemies.md); with MISSION = 3,
-- Mission3EnemyModels, Mission 3's four (Crystal Crawler, Spore Stalker, Crystal-Wing Bat, Crystalline Spore
-- Behemoth) from Mission3EnemyData (wiki/entities/mission-3-enemies.md). Each becomes one MeshPart "Skin"
-- with its bones, a SurfaceAppearance (the colour map the importer made, the glow mask as EmissiveMaskContent), point
-- lights and particle emitters on small "Glow" bones under the bones they follow, and the feet's centre at its pivot.
-- The folder is kept in the place (SurfaceAppearance maps can only be set in Studio); EnemyService clones from it.
local MISSION = 2 -- 2 or 3: which mission's enemies to build
local InsertService = game:GetService("InsertService")
local storage = game:GetService("ServerStorage").Spellsmith
local Data = require(storage["Mission" .. MISSION .. "EnemyData"]:Clone()) -- a clone: Studio caches a module's first require

local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"

-- How each kind of particle drifts. Sizes in studs, lives in seconds.
local PRESETS = {
	spores = { rate = 4, life = { 2.5, 4 }, speed = { 0.2, 0.8 }, size = 0.3, accel = Vector3.new(0, -0.35, 0), spread = 180 },
	motes = { rate = 3, life = { 1.2, 2 }, speed = { 0.6, 1.4 }, size = 0.22, accel = Vector3.new(0, 1.2, 0), spread = 70 },
	sparkle = { rate = 6, life = { 0.5, 1 }, speed = { 0.4, 1 }, size = 0.45, accel = Vector3.zero, spread = 180 },
	capspores = { rate = 10, life = { 3.5, 5.5 }, speed = { 1.5, 4 }, size = 0.5, accel = Vector3.new(0, -0.6, 0), spread = 180 },
	-- Mission 3: crystal glints off spines and crowns, toxic spores rising from a stalker's pods, crystal dust trailing
	-- from wing tips and claws
	glint = { rate = 5, life = { 0.4, 0.8 }, speed = { 0.2, 0.6 }, size = 0.6, accel = Vector3.zero, spread = 180 },
	toxic = { rate = 6, life = { 1.6, 2.6 }, speed = { 0.4, 1.2 }, size = 0.4, accel = Vector3.new(0, 0.8, 0), spread = 60 },
	dust = { rate = 9, life = { 0.6, 1.1 }, speed = { 0.1, 0.4 }, size = 0.3, accel = Vector3.new(0, -1.2, 0), spread = 180 },
}

local function glowBone(mesh, parentName, name, at)
	local bone = mesh:FindFirstChild(parentName, true)
	assert(bone and bone:IsA("Bone"), "no bone " .. parentName .. " in " .. mesh:GetFullName())
	local glow = Instance.new("Bone")
	glow.Name = name
	glow.Parent = bone
	glow.WorldPosition = at -- the model stands at the origin, unposed, so world = model space
	return glow
end

local function emitter(color, preset)
	local p = PRESETS[preset]
	local pe = Instance.new("ParticleEmitter")
	pe.Name = preset
	pe.Texture = SPARKLES
	pe.Color = ColorSequence.new(color)
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Rate = p.rate
	pe.Lifetime = NumberRange.new(p.life[1], p.life[2])
	pe.Speed = NumberRange.new(p.speed[1], p.speed[2])
	pe.Acceleration = p.accel
	pe.SpreadAngle = Vector2.new(p.spread, p.spread)
	pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, p.size), NumberSequenceKeypoint.new(1, 0),
	})
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.15), NumberSequenceKeypoint.new(0.75, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.RotSpeed = NumberRange.new(-40, 40)
	return pe
end

local function build(kind, d)
	local asset = InsertService:LoadAsset(d.model)
	local rig = asset:FindFirstChildWhichIsA("Model") or asset
	rig.Parent = nil
	asset:Destroy()
	rig.Name = kind
	for _, child in rig:GetChildren() do
		if not child:IsA("BasePart") then
			child:Destroy() -- the importer's InitialPoses folder and AnimationController: the client poses the bones
		end
	end
	local mesh = rig:FindFirstChildWhichIsA("MeshPart")
	assert(mesh, kind .. ": no MeshPart in model " .. d.model)
	mesh.Name = "Skin"
	mesh.Anchored = true -- the template stands still; EnemyService unanchors its clones
	mesh.CanCollide, mesh.CanTouch, mesh.CanQuery, mesh.Massless = false, false, false, true
	mesh.CastShadow = true
	local height = mesh.Size.Y
	assert(math.abs(height - d.height) < 0.1, kind .. ": imported " .. height .. " studs tall, built " .. d.height)

	local look = Instance.new("SurfaceAppearance")
	look.ColorMap = mesh.TextureID
	look.EmissiveMaskContent = Content.fromUri(d.emissive)
	look.EmissiveStrength = d.glow
	look.EmissiveTint = Color3.new(1, 1, 1)
	look.Parent = mesh

	local bones = 0
	for _, b in mesh:GetDescendants() do
		if b:IsA("Bone") then
			bones += 1
		end
	end
	for _, l in d.lights do
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = l.color, l.range, l.brightness, false
		light.Parent = glowBone(mesh, l.bone, "Glow" .. l.name, l.at)
	end
	for i, p in d.particles do
		emitter(p.color, p.preset).Parent = glowBone(mesh, p.bone, "GlowFx" .. i, p.at)
	end

	rig.PrimaryPart = mesh
	-- the pivot at the feet's centre, the world origin while it stands here: set on the part, since a clone of a model
	-- with a PrimaryPart takes its pivot from PivotOffset (WorldPivot alone left the clones' pivot at the mesh's centre)
	mesh.PivotOffset = mesh.CFrame:Inverse()
	rig:SetAttribute("Skinned", true)
	rig:SetAttribute("MeshBottom", mesh.Position.Y - height / 2) -- from the pivot: about 0
	rig:SetAttribute("MeshHeight", height)
	rig:SetAttribute("SourceAssetId", d.model)
	return rig, string.format("%s: %d bones, %.2f studs, %d lights, %d emitters", kind, bones, height, #d.lights, #d.particles)
end

local folder = Instance.new("Folder")
folder.Name = "Mission" .. MISSION .. "EnemyModels"
local report = {}
for kind, d in Data do
	local rig, line = build(kind, d)
	rig.Parent = folder
	table.insert(report, line)
end
local old = storage:FindFirstChild(folder.Name)
if old then
	old:Destroy()
end
folder.Parent = storage
game:GetService("ChangeHistoryService"):SetWaypoint("Build Mission " .. MISSION .. " enemy rigs")
table.sort(report)
return table.concat(report, "\n")
