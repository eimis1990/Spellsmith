-- Run in Studio Edit, after src/ is in the place: builds ServerStorage.Spellsmith.Mission2EnemyModels, the four
-- Mission 2 enemies (Venom Spitter, Spore Shaman, Mire Brute, Mycelium Overlord), from the skinned models uploaded by
-- assets/models/mission2_enemies/upload.py (wiki/entities/mission-2-enemies.md); with MISSION = 3,
-- Mission3EnemyModels, Mission 3's four (Crystal Crawler, Spore Stalker, Crystal-Wing Bat, Crystalline Spore
-- Behemoth) from Mission3EnemyData (wiki/entities/mission-3-enemies.md); with MISSION = "Tower", TowerEnemyModels,
-- the endless tower's five (Cinder Scamp, Frost Shardling, Pyroclastic Djinn, Soulreaver Lich, Glacial Titan) and their
-- scaled variants from TowerEnemyData (wiki/entities/tower-enemies.md). Each becomes one MeshPart "Skin"
-- with its bones, a SurfaceAppearance (the colour map the importer made, the glow mask as EmissiveMaskContent, and since
-- 2026-12-16 the normal, roughness and metalness maps where the build made them), point lights and particle emitters
-- on small "Glow" bones under the bones they follow, and the feet's centre at its pivot. A tower boss also holds one of
-- the game's staffs, enlarged, on a Motor6D "StaffGrip" that EnemyAnimation.client.luau moves with its hand bone.
-- The folder is kept in the place (SurfaceAppearance maps can only be set in Studio); EnemyService clones from it.
local MISSION = 2 -- 2, 3 or "Tower": which enemies to build
local InsertService = game:GetService("InsertService")
local storage = game:GetService("ServerStorage").Spellsmith
local SET = if MISSION == "Tower" then "Tower" else "Mission" .. MISSION
local Data = require(storage[SET .. "EnemyData"]:Clone()) -- a clone: Studio caches a module's first require
local Assets = require(game:GetService("StarterPlayer").StarterPlayerScripts.Spellsmith.SpellsmithClient.EnchantAssets:Clone())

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
	-- the tower's (since 2026-12-16): embers rising off lava, calm flame tongues (the enchant aura's flipbook, upright),
	-- frost mist sinking off ice, snow drifting down, soulfire (the same flames, green), ghostly wisps
	embers = { rate = 8, life = { 1.2, 2 }, speed = { 0.6, 1.6 }, size = 0.22, accel = Vector3.new(0, 2.4, 0), spread = 60 },
	flames = { rate = 9, life = { 0.7, 1.1 }, speed = { 0.4, 1.2 }, size = 1.2, accel = Vector3.new(0, 2.6, 0), spread = 25,
		texture = "flame", flipbook = true, upright = true, light = 0.7 },
	frost = { rate = 3, life = { 2.4, 3.6 }, speed = { 0.2, 0.6 }, size = 1.8, accel = Vector3.new(0, -0.3, 0), spread = 180,
		texture = "soft", light = 0.3, faint = true },
	snow = { rate = 6, life = { 2, 3 }, speed = { 0.2, 0.6 }, size = 0.22, accel = Vector3.new(0, -1, 0), spread = 180 },
	soulfire = { rate = 9, life = { 0.8, 1.2 }, speed = { 0.4, 1 }, size = 1.1, accel = Vector3.new(0, 2.2, 0), spread = 25,
		texture = "flame", flipbook = true, upright = true, light = 0.8 },
	wisps = { rate = 3, life = { 2, 3.2 }, speed = { 0.3, 0.9 }, size = 1.3, accel = Vector3.new(0, 0.7, 0), spread = 120,
		texture = "soft", light = 0.6, faint = true },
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

-- scale: the preset's size and speed times this (a boss's flames are bigger than a minion's)
local function emitter(color, preset, scale)
	local p = PRESETS[preset]
	local k = scale or 1
	local pe = Instance.new("ParticleEmitter")
	pe.Name = preset
	pe.Texture = if p.texture then Assets[p.texture] else SPARKLES
	pe.Color = ColorSequence.new(color)
	pe.LightEmission = p.light or 1
	pe.LightInfluence = 0
	pe.Rate = p.rate
	pe.Lifetime = NumberRange.new(p.life[1], p.life[2])
	pe.Speed = NumberRange.new(p.speed[1] * k, p.speed[2] * k)
	pe.Acceleration = p.accel * k
	pe.SpreadAngle = Vector2.new(p.spread, p.spread)
	pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, p.size * k), NumberSequenceKeypoint.new(1, 0),
	})
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, if p.faint then 0.7 else 0.15),
		NumberSequenceKeypoint.new(0.75, if p.faint then 0.82 else 0.35), NumberSequenceKeypoint.new(1, 1),
	})
	pe.RotSpeed = NumberRange.new(-40, 40)
	if p.flipbook then
		pe.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		pe.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, p.size * k * 0.7), NumberSequenceKeypoint.new(0.5, p.size * k),
			NumberSequenceKeypoint.new(1, p.size * k * 0.8) })
		pe.Transparency = NumberSequence.new(0.2, 0.5)
		pe.RotSpeed = NumberRange.new(0)
		pe.Rotation = NumberRange.new(-8, 8)
	end
	if p.upright then
		pe.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	end
	return pe
end

-- One of the game's staffs (ServerStorage.Spellsmith.Staffs), enlarged, in a boss's hand (a tower boss, since
-- 2026-12-16): its pieces welded to its grip, the grip on a Motor6D from the skin whose C0 puts it at s.at with its
-- shaft along s.up and its front towards s.ahead (the rig stands unposed at the origin, so world = model space). The
-- motor carries the hand bone's name and the grip's place in that bone's frame; EnemyAnimation.client.luau sets its
-- Transform every frame so the staff follows the posed hand. The staff's own effects come with it, scaled.
local function attachStaff(rig, mesh, s)
	local template = storage:FindFirstChild("Staffs") and storage.Staffs:FindFirstChild(s.item)
	assert(template, "no staff " .. s.item .. " in ServerStorage.Spellsmith.Staffs")
	local staff = template:Clone()
	staff.Name = "Staff"
	for _, d in staff:GetDescendants() do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	local grip = staff.PrimaryPart
	assert(grip, s.item .. " has no PrimaryPart (its grip)")
	local vfx = game:GetService("ReplicatedStorage"):FindFirstChild("SpellsmithVFX")
	local set = vfx and vfx:FindFirstChild("Items") and vfx.Items:FindFirstChild(s.item)
	for _, a in set and set:GetChildren() or {} do
		a:Clone().Parent = grip -- Main.server.luau's adorn
	end
	staff:PivotTo(CFrame.new())
	staff:ScaleTo(staff:GetScale() * s.scale) -- this scales its particles too (sizes and speeds), not its lights
	-- the effects grow less than the staff (a 3.2 times larger sparkle hid the Silver Horns' head): back to scale ^ 0.6
	local soften = s.scale ^ 0.6 / s.scale
	for _, pe in staff:GetDescendants() do
		if pe:IsA("ParticleEmitter") then
			local keys = {}
			for _, kp in pe.Size.Keypoints do
				table.insert(keys, NumberSequenceKeypoint.new(kp.Time, kp.Value * soften, kp.Envelope * soften))
			end
			pe.Size = NumberSequence.new(keys)
			pe.Speed = NumberRange.new(pe.Speed.Min * soften, pe.Speed.Max * soften)
			pe.Acceleration *= soften
		elseif pe:IsA("PointLight") then
			pe.Range = math.min(40, pe.Range * s.scale ^ 0.6)
		end
	end
	local up = s.up.Unit
	local ahead = s.ahead - up * s.ahead:Dot(up)
	ahead = if ahead.Magnitude > 1e-3 then ahead.Unit else Vector3.new(0, 0, -1)
	local back = -ahead
	-- the grip s.grip studs down the shaft from s.at: the hand holds the staff a little above its foot
	local gripAt = CFrame.fromMatrix(s.at - up * (s.grip or 0), up:Cross(back), up, back)
	staff:PivotTo(gripAt)
	for _, p in staff:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
			if p ~= grip then
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = grip, p
				weld.Parent = p
			end
		end
	end
	local hand = mesh:FindFirstChild(s.bone, true)
	assert(hand and hand:IsA("Bone"), "no bone " .. s.bone .. " for the staff")
	local motor = Instance.new("Motor6D")
	motor.Name = "StaffGrip"
	motor.Part0, motor.Part1 = mesh, grip
	motor.C0 = mesh.CFrame:Inverse() * gripAt
	motor:SetAttribute("Bone", s.bone)
	motor:SetAttribute("Offset", hand.WorldCFrame:Inverse() * gripAt)
	motor.Parent = mesh
	staff.Parent = rig
	return staff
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
	-- what each surface is made of (the tower's enemies): matte lava rock, glossy ice, bone, cloth, metal
	if d.normal then
		look.NormalMap = d.normal
	end
	if d.roughness then
		look.RoughnessMap = d.roughness
	end
	if d.metalness then
		look.MetalnessMap = d.metalness
	end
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
		emitter(p.color, p.preset, p.scale).Parent = glowBone(mesh, p.bone, "GlowFx" .. i, p.at)
	end
	if d.staff then
		attachStaff(rig, mesh, d.staff)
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

-- A scaled copy of a built rig under another name (a tower minion from a boss's model: the Crypt Wraith is a small
-- Soulreaver Lich), posed by the animator as its original (ArtKind).
local function variant(rig, kind, v)
	local copy = rig:Clone()
	copy.Name = v.name
	copy:ScaleTo(v.scale)
	local mesh = copy.PrimaryPart
	mesh.PivotOffset = mesh.CFrame:Inverse() -- the pivot back at the feet's centre, the origin
	for _, l in copy:GetDescendants() do
		if l:IsA("PointLight") then
			l.Range *= v.scale
		end
	end
	copy:SetAttribute("MeshBottom", mesh.Position.Y - mesh.Size.Y / 2)
	copy:SetAttribute("MeshHeight", mesh.Size.Y)
	copy:SetAttribute("ArtKind", kind)
	return copy, string.format("%s: %s at %.2f, %.2f studs", v.name, kind, v.scale, mesh.Size.Y)
end

local folder = Instance.new("Folder")
folder.Name = SET .. "EnemyModels"
local report = {}
for kind, d in Data do
	local rig, line = build(kind, d)
	rig.Parent = folder
	table.insert(report, line)
	for _, v in d.variants or {} do
		local copy, vline = variant(rig, kind, v)
		copy.Parent = folder
		table.insert(report, vline)
	end
end
local old = storage:FindFirstChild(folder.Name)
if old then
	old:Destroy()
end
folder.Parent = storage
game:GetService("ChangeHistoryService"):SetWaypoint("Build " .. SET .. " enemy rigs")
table.sort(report)
return table.concat(report, "\n")
