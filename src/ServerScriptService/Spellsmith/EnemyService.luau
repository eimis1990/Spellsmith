-- Enemy state, AI, damage and status effects. Combat + status logic live here because
-- they only ever act on enemy records (ponytail: split out a CombatService when players can be spell targets).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Fx = ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Remotes"):WaitForChild("Fx")
local PhysicsService = game:GetService("PhysicsService")
local HUDArt = require(ReplicatedStorage.Spellsmith:WaitForChild("HUDArt"))
local Defs = require(ReplicatedStorage.Spellsmith:WaitForChild("SpellDefinitions"))
local Config = require(ReplicatedStorage.Spellsmith:WaitForChild("Config"))
local storage = game:GetService("ServerStorage"):WaitForChild("Spellsmith")
local Kit = require(storage:WaitForChild("Kit"))
local Brains = require(script.Parent:WaitForChild("EnemyBrains"))

local EnemyService = {}
local enemies = {} -- alive enemy records
EnemyService.list = enemies
-- Ownership (since 2026-12-15, the endless tower: wiki/concepts/endless-tower.md). An enemy spawned with an owner (a
-- player's UserId, opts.ownerId) chases, hurts, slows, alarms, heals and pays that player alone, is hit only by their
-- spells, and sends its events to their client only; every other client takes it out of its own world
-- (TowerController.luau). shared: the enemies with no owner (the missions', the training dummies); owned[userId]: each
-- owner's. Both are kept in step with list by track and untrack.
local shared, owned = {}, {}
EnemyService.shared, EnemyService.owned = shared, owned
EnemyService.onOwnedDeath = nil -- function(enemy), for an owned enemy that falls, in place of onDeath; set by TowerService
EnemyService.ownedCap = math.huge -- a summons is skipped while its owner has this many enemies alive (TowerService)
local function track(e)
	table.insert(enemies, e)
	if e.ownerId then
		owned[e.ownerId] = owned[e.ownerId] or {}
		table.insert(owned[e.ownerId], e)
	else
		table.insert(shared, e)
	end
end
local function untrack(e)
	local list = if e.ownerId then owned[e.ownerId] else shared
	for _, l in { enemies, list } do
		local i = l and table.find(l, e)
		if i then
			table.remove(l, i)
		end
	end
	if e.ownerId and owned[e.ownerId] and #owned[e.ownerId] == 0 then
		owned[e.ownerId] = nil
	end
end
-- The enemies a player (by UserId; nil: nobody's) may fight: the shared ones and their own.
function EnemyService.targets(userId)
	local mine = userId and owned[userId]
	if not mine then
		return shared
	end
	local all = table.clone(shared)
	table.move(mine, 1, #mine, #all + 1, all)
	return all
end
-- How many enemies this owner has alive.
function EnemyService.ownedCount(userId)
	local mine = owned[userId]
	return mine and #mine or 0
end
-- Whether enemy e may deal with this player at all: e has no owner, or the player is its owner.
local function mine(e, player)
	return e.ownerId == nil or (player ~= nil and player.UserId == e.ownerId)
end
EnemyService.mine = mine
EnemyService.onDefeat = nil -- function(player, enemy), for every player who damaged an enemy that fell; set by Main
EnemyService.onDeath = nil -- function(enemy), once for every enemy that falls; set by Main
-- The share of a hit that reaches a player (their wand or staff's defense, their cape's resistance to the hit's
-- element); Main points it at Progression.
EnemyService.defense = function(_player, _elementId)
	return 1
end
EnemyService.dummies = {} -- the training dummy records: one in each of the lobby's training grounds

-- The training dummy nearest to position, and how far it is; nil when there is none.
function EnemyService.nearestDummy(position)
	local best, bestDistance = nil, math.huge
	for _, e in ipairs(EnemyService.dummies) do
		local d = (e.root.Position - position).Magnitude
		if d < bestDistance then
			best, bestDistance = e, d
		end
	end
	return best, bestDistance
end

local folder = Instance.new("Folder")
folder.Name = "Enemies"
folder.Parent = workspace

local STEP = 0.15 -- AI tick, seconds
local HIP = 0.3 -- gap between an enemy's root and the ground
local PULL_SPEED = 15
local KNOCK_SPEED = 30 -- studs a second at which a knockback drives an enemy back
local SHOVE = 1 -- studs a projectile's hit pushes its enemy back
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

-- Collision groups (since 2026-12-15): an owned enemy's parts are TowerEnemy, which collides with the map but not with
-- wizards (Main.server.luau puts every character in Wizards) or other owned enemies, so one player's fight never blocks
-- another's. The groups are made here, on the server, and replicate. TowerDoor (the invisible wall in each tower cave's
-- mouth, and its black veil, studio/build_tower.luau) keeps wizards out of the caves and lets their enemies walk out.
-- TowerDebris (a red gate's pieces as it breaks open, made on the client: TowerController.luau) falls onto the map and
-- meets nothing else.
for _, name in { "TowerEnemy", "Wizards", "TowerDoor", "TowerDebris" } do
	if not PhysicsService:IsCollisionGroupRegistered(name) then
		PhysicsService:RegisterCollisionGroup(name)
	end
end
PhysicsService:CollisionGroupSetCollidable("TowerEnemy", "Wizards", false)
PhysicsService:CollisionGroupSetCollidable("TowerEnemy", "TowerEnemy", false)
PhysicsService:CollisionGroupSetCollidable("TowerEnemy", "TowerDoor", false)
for _, other in { "Wizards", "TowerEnemy", "TowerDoor", "TowerDebris" } do
	PhysicsService:CollisionGroupSetCollidable("TowerDebris", other, false)
end

-- Sends an enemy's event: to its owner's client alone when it has an owner (to nobody once they have left), else to
-- every client. e may be nil (an event with no enemy behind it), or { ownerId = ... }.
local function send(e, name, data)
	local owner = e and e.ownerId
	if owner then
		local player = Players:GetPlayerByUserId(owner)
		if player then
			Fx:FireClient(player, name, data)
		end
	else
		Fx:FireAllClients(name, data)
	end
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

---------------------------------------------------------------- models

-- Creates a part at `cf` (relative to the root, which sits at the origin while building) and welds it on.
local function add(model, root, cf, props)
	local p = Instance.new("Part")
	p.CanCollide = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for key, value in pairs(props) do
		p[key] = value
	end
	p.CFrame = cf
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = p
	weld.Parent = p
	p.Parent = model
	return p
end

-- Keep the physical footprint independent of the animated silhouette. A ghost collider is only there to be clicked
-- (the target lock) and blocks nobody: a flying bat's body, up in the air.
local function collider(model, root, cf, size, ghost)
	return add(model, root, cf, {Name = "Collider", Size = size, Transparency = 1, CanCollide = not ghost})
end

-- Mission 1's rigs are in EnemyModels (studio/build_enemies.luau); Mission 2's and Mission 3's skinned rigs in
-- Mission2EnemyModels and Mission3EnemyModels, the endless tower's (since 2026-12-16) in TowerEnemyModels
-- (studio/build_mission2_enemies.luau, kept in the place).
local function template(kind)
	for _, name in { "EnemyModels", "Mission2EnemyModels", "Mission3EnemyModels", "TowerEnemyModels" } do
		local library = storage:FindFirstChild(name)
		local rig = library and library:FindFirstChild(kind)
		if rig then
			return rig
		end
	end
	error("No rig for " .. kind .. ": run studio/build_enemies.luau or studio/build_mission2_enemies.luau")
end

local function buildEnemy(model, root, def, kind)
	local rig = template(kind):Clone()
	rig.Name = "Art"
	-- a flyer's art hangs def.fly studs over its root's feet (the root walks the ground; hits are 2D)
	local floor = -def.size.Y / 2 - HIP - rig:GetAttribute("MeshBottom") + (def.fly or 0)
	rig:PivotTo(CFrame.new(0, floor, 0))
	local mount = Instance.new("WeldConstraint")
	mount.Part0, mount.Part1, mount.Parent = root, rig.PrimaryPart, root
	rig.PrimaryPart.Anchored = false
	rig.Parent = model
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("EnemyKind", kind)
	if def.fly then
		model:SetAttribute("AimLift", def.fly + 1.5) -- the target lock's reticle sits on the flying body (TargetLock.luau)
	end
	model:SetAttribute("ArtTop", floor + rig:GetAttribute("MeshBottom") + rig:GetAttribute("MeshHeight"))
	if def.colliders then -- { offset from the root's centre, size[, ghost] }
		for _, c in def.colliders do
			collider(model, root, CFrame.new(c[1]), c[2], c[3])
		end
	elseif def.hop then
		collider(model, root, CFrame.identity, def.size)
	elseif def.boss then
		local turn = CFrame.Angles(0, math.rad(45), 0)
		collider(model, root, CFrame.new(0, -4.5, 0) * turn, Vector3.new(5, 5, 5))
		collider(model, root, CFrame.new(0, .5, 0) * turn, Vector3.new(6.5, 8, 6.5))
	else
		collider(model, root, CFrame.new(0, .9, 0), Vector3.new(5, 3.8, 3))
		for _, x in {-1.2, 1.2} do
			collider(model, root, CFrame.new(x, -2.5, 0), Vector3.new(1.8, 3, 2))
		end
	end
	if def.aura then
		add(model, root, CFrame.new(0, -def.size.Y / 2 - .2, 0) * CFrame.Angles(0, 0, math.pi / 2), {
			Name = "Aura", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.1, def.aura * 2, def.aura * 2),
			Color = Color3.fromRGB(150, 215, 255), Transparency = .86, Material = Enum.Material.Neon,
			CanTouch = false, CanQuery = false, CastShadow = false,
		})
	end
	model:AddTag("SpellsmithEnemyRig")
end

-- The dummy is the asset kit's training_dummy (kit.py, the training ground's dummy), built on the ground under the
-- root. It never moves, so its parts stay anchored and need no welds.
local function buildDummy(model, root, def)
	local look = Kit.build("training_dummy", CFrame.new(0, -def.size.Y / 2 - HIP, 0))
	for _, p in ipairs(look:GetChildren()) do
		p.Parent = model
	end
	look:Destroy()

	local gui = Instance.new("BillboardGui")
	gui.Name = "Stats"
	gui.Size = UDim2.fromScale(9, 3.6) -- sized in studs so it reads the same at any resolution
	gui.StudsOffset = Vector3.new(0, 5.2, 0) -- its lower edge about 1.2 over the dummy's head
	gui.MaxDistance = 90
	gui.LightInfluence = 0
	local paper = Instance.new("ImageLabel")
	paper.Name = "Parchment"
	paper.Size = UDim2.fromScale(1, 1)
	paper.BackgroundTransparency = 1
	HUDArt.set(paper, "parchment")
	paper.Parent = gui
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.ZIndex = 2
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(65, 38, 21)
	label.Text = "TRAINING DUMMY\nHit me to measure damage"
	label.Parent = gui
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.1, 0)
	padding.PaddingBottom = UDim.new(0.1, 0)
	padding.PaddingLeft = UDim.new(0.06, 0)
	padding.PaddingRight = UDim.new(0.06, 0)
	padding.Parent = label
	gui.Parent = root
end

---------------------------------------------------------------- types

-- resist = { [element id] = share of that element's damage the enemy takes }. An enemy that resists an element is
-- also untouched by its status effect (EnemyService.applyStatus), and its plate says what it resists. element: the
-- element of its attacks (since 2026-12-13), which a player's wizard cape can resist (wiki/entities/wizard-capes.md).
local Types = {
	GreenSlime = {
		gentle = true, -- Mission 1: no alarm, its enemies fight alone
		element = "Nature",
		-- gentle on purpose: a brand-new player standing still should survive well past the first kills
		name = "Green Slime", hp = 35, speed = 7, damage = 3, attackRange = 5.5, attackCd = 1.5,
		aggro = 26, xp = 10, coins = 4, radius = 1.8, hop = true, -- short aggro keeps the spawn pad, forge and dummy safe
		resist = { Lightning = 0.5 }, -- wet jelly: the shock runs through it into the ground
		size = Vector3.new(3.2, 2.4, 3.2), color = Color3.fromRGB(95, 210, 90), build = buildEnemy,
	},
	FrostSlime = {
		gentle = true, -- Mission 1: no alarm, its enemies fight alone
		element = "Frost",
		name = "Frost Slime", hp = 90, speed = 9, damage = 8, attackRange = 6, attackCd = 1.2,
		aggro = 30, xp = 20, coins = 8, radius = 2.2, hop = true,
		aura = 12, -- players inside this radius are slowed
		resist = { Frost = 0.25 }, -- it is ice
		size = Vector3.new(4, 3, 4), color = Color3.fromRGB(120, 200, 255), build = buildEnemy,
	},
	Golem = {
		gentle = true, -- Mission 1: no alarm, its enemies fight alone
		element = "Earth",
		name = "Armored Golem", hp = 200, speed = 6.5, attackRange = 8, attackCd = 2.8,
		aggro = 32, xp = 45, coins = 20, radius = 3.2,
		pullable = false, ccMult = 0.5,
		resist = { Fire = 0.5 }, -- stone and plate do not burn
		slam = { radius = 10, windup = 0.9, damage = 28 },
		size = Vector3.new(5, 8, 3.5), color = Color3.fromRGB(125, 128, 140), build = buildEnemy,
	},
	Guardian = {
		gentle = true, -- Mission 1: no alarm, its enemies fight alone
		element = "Arcane",
		name = "Crystal Guardian", boss = true, hp = 1000, speed = 5, attackRange = 9, attackCd = 3.2,
		aggro = 44, xp = 200, coins = 100, radius = 5,
		pullable = false, ccMult = 0.25,
		resist = { Frost = 0.5 }, -- crystal is as cold and hard as ice already
		size = Vector3.new(9, 14, 9), color = Color3.fromRGB(170, 90, 255), build = buildEnemy,
	},
	-- Mission 2, the Whispering Mire (wiki/entities/mission-2-enemies.md): skinned rigs from the owner's models, each with
	-- a brain in EnemyBrains.luau. muzzle: where its shots leave, from the root's centre (the creature faces -Z).
	VenomSpitter = {
		element = "Nature",
		name = "Venom Spitter", hp = 110, speed = 10, attackRange = 30, attackCd = 2.4, keepAway = 10,
		aggro = 42, xp = 22, coins = 9, radius = 2.3, hop = true, jump = 30,
		leap = true, -- a toad leaps from rest to rest and never glides along the ground (moveToward)
		resist = { Water = 0.5 }, -- a toad: soaking water runs off it
		glob = 12, spray = 9, puddle = 3, -- Venom Glob on landing, each Toxic Spray glob, the puddle every 0.5 s for 4 s
		size = Vector3.new(4.2, 3.6, 4.4), color = Color3.fromRGB(140, 225, 70), build = buildEnemy, brain = "VenomSpitter",
		colliders = { { Vector3.zero, Vector3.new(4.2, 3.4, 4.6) } }, muzzle = Vector3.new(0, 1, -2.5),
	},
	SporeShaman = {
		element = "Nature",
		name = "Spore Shaman", hp = 140, speed = 8, attackRange = 32, attackCd = 2.8, keepAway = 12,
		aggro = 44, xp = 30, coins = 12, radius = 1.9,
		resist = { Arcane = 0.5 }, -- a mage: raw magic washes over it
		burst = 14, bloom = 22, mend = 0.33, -- each Spore Burst orb, Fungal Bloom, Mend's share of an ally's health
		size = Vector3.new(3, 6.4, 3), color = Color3.fromRGB(160, 110, 240), build = buildEnemy, brain = "SporeShaman",
		colliders = { { Vector3.zero, Vector3.new(3, 6.2, 3) } }, muzzle = Vector3.new(1.9, 2.3, -1.6),
	},
	MireBrute = {
		element = "Earth",
		name = "Mire Brute", hp = 320, speed = 7, attackRange = 9, attackCd = 2.6,
		aggro = 44, xp = 60, coins = 26, radius = 3.4, pullable = false, ccMult = 0.5,
		resist = { Earth = 0.5 }, -- it is made of stone
		smash = 30, rush = 26, boulder = 24, -- Ground Slam, Mire Charge, Boulder Toss
		size = Vector3.new(6, 10.6, 4.4), color = Color3.fromRGB(125, 135, 105), build = buildEnemy, brain = "MireBrute",
		colliders = {
			{ Vector3.new(0, 1.6, 0), Vector3.new(7.4, 5.6, 4.4) },
			{ Vector3.new(-1.3, -3.1, 0), Vector3.new(2.4, 4.2, 2.6) },
			{ Vector3.new(1.3, -3.1, 0), Vector3.new(2.4, 4.2, 2.6) },
		},
		muzzle = Vector3.new(3, 4.6, -1),
	},
	MyceliumOverlord = {
		element = "Nature",
		name = "Mycelium Overlord", boss = true, hp = 1500, speed = 6, attackRange = 11, attackCd = 3,
		aggro = 64, xp = 350, coins = 160, radius = 5, pullable = false, ccMult = 0.25,
		resist = { Nature = 0.5 }, -- the mire's own growth
		sweep = 34, rain = 22, roots = 26, nova = 30, -- Claw Sweep, Spore Rain, Root Eruption, Mycelium Nova
		size = Vector3.new(10, 21.6, 8), color = Color3.fromRGB(190, 110, 255), build = buildEnemy, brain = "MyceliumOverlord",
		colliders = {
			{ Vector3.new(0, 1.5, 0), Vector3.new(8.5, 10, 7) },
			{ Vector3.new(-2.1, -7, 0), Vector3.new(3.6, 7.6, 4) },
			{ Vector3.new(2.1, -7, 0), Vector3.new(3.6, 7.6, 4) },
		},
		muzzle = Vector3.new(0, 9, -1),
	},
	-- Mission 3, the Crystal Spore Grotto (wiki/entities/mission-3-enemies.md): skinned rigs from the owner's models,
	-- each with a brain in EnemyBrains.luau.
	CrystalCrawler = {
		element = "Earth",
		name = "Crystal Crawler", hp = 300, speed = 8, attackRange = 30, attackCd = 2.6,
		aggro = 44, xp = 55, coins = 24, radius = 3.4, pullable = false, ccMult = 0.5,
		resist = { Earth = 0.5 }, -- granite plates
		-- Crystal Charge, each shard of the Shard Volley, the Spine Burst after its Crystal Guard, the Crushing Bite;
		-- guard: the share of a hit it takes while curled behind its spines
		rush = 26, shard = 14, spines = 22, bite = 20, guard = 0.3,
		size = Vector3.new(6.4, 6.2, 7.2), color = Color3.fromRGB(120, 215, 255), build = buildEnemy, brain = "CrystalCrawler",
		colliders = { { Vector3.new(0, -0.6, 0), Vector3.new(6.2, 5, 7) } }, muzzle = Vector3.new(0, 3, 0),
	},
	SporeStalker = {
		element = "Nature",
		name = "Spore Stalker", hp = 200, speed = 9, attackRange = 30, attackCd = 2.4, keepAway = 9,
		aggro = 44, xp = 40, coins = 17, radius = 2.4,
		resist = { Nature = 0.5 }, -- a walking spore garden
		-- Spore Spit, each tick of a spore cloud (every 0.5 s, and it slows), each swipe of Root Claw, Root Snare
		spit = 14, cloud = 3, claw = 16, snare = 16,
		size = Vector3.new(4.5, 8.6, 4), color = Color3.fromRGB(170, 240, 110), build = buildEnemy, brain = "SporeStalker",
		colliders = { { Vector3.new(0, 0, 0), Vector3.new(4, 8.4, 3.6) } }, muzzle = Vector3.new(0, 2.2, -2.4),
	},
	CrystalWingBat = {
		element = "Arcane",
		name = "Crystal-Wing Bat", hp = 100, speed = 15, attackRange = 26, attackCd = 2.2,
		aggro = 46, xp = 30, coins = 13, radius = 2.6, fly = 6.5,
		resist = { Wind = 0.5 }, -- it rides the wind
		screech = 15, dive = 20, pod = 12, -- Sonic Screech, Dive Bomb, each Spore Pod
		size = Vector3.new(3, 3, 3), color = Color3.fromRGB(190, 150, 255), build = buildEnemy, brain = "CrystalWingBat",
		-- the body up in the air, to be clicked; nothing on the ground to bump into
		colliders = { { Vector3.new(0, 6.8, 0), Vector3.new(7, 4, 3), true } }, muzzle = Vector3.new(0, 6.6, -1.6),
	},
	SporeBehemoth = {
		element = "Arcane",
		name = "Crystalline Spore Behemoth", boss = true, hp = 2400, speed = 6, attackRange = 14, attackCd = 2.9,
		aggro = 96, xp = 500, coins = 220, radius = 6, pullable = false, ccMult = 0.25, awaken = 7.2,
		resist = { Earth = 0.5, Nature = 0.5 }, -- crystal and stone, crowned in spores
		-- Crystal Slam, each Shard Lance, each crystal of Crystal Rain, a spore cloud's tick, each Prism Beam,
		-- Shatter Nova
		slam = 38, lance = 28, shardRain = 24, cloud = 5, prism = 30, nova = 34,
		size = Vector3.new(12, 25.6, 9), color = Color3.fromRGB(150, 205, 255), build = buildEnemy, brain = "SporeBehemoth",
		colliders = {
			{ Vector3.new(0, 2, 0), Vector3.new(11, 12, 8) },
			{ Vector3.new(-3.2, -7.9, 0), Vector3.new(4.2, 9.6, 4.6) },
			{ Vector3.new(3.2, -7.9, 0), Vector3.new(4.2, 9.6, 4.6) },
		},
		muzzle = Vector3.new(0, 1, -4),
	},
	-- The endless tower's stages 31 to 60 (wiki/entities/tower-enemies.md, since 2026-12-16): skinned rigs from the
	-- owner's models, each with a brain in EnemyBrains.luau. The Cinder Brute is a Cinder Scamp's rig grown 1.65 times and
	-- the Crypt Wraith a Soulreaver Lich's at a third (studio/build_mission2_enemies.luau's variants). burn, soulfire:
	-- each 0.5 s tick of the patch of fire a shot leaves; chill: seconds a frost hit slows. First guesses, to be tuned.
	CinderScamp = {
		element = "Fire",
		name = "Cinder Scamp", hp = 260, speed = 12, attackRange = 26, attackCd = 1.9,
		aggro = 46, xp = 50, coins = 22, radius = 2.2,
		resist = { Fire = 0.25 }, -- molten inside
		claw = 18, bolt = 16, burn = 3, -- Ember Claws, each Firebolt, its burning patch's tick
		size = Vector3.new(3.4, 5.4, 3.2), color = Color3.fromRGB(255, 130, 50), build = buildEnemy, brain = "CinderScamp",
		colliders = { { Vector3.zero, Vector3.new(3.2, 5.2, 3) } }, muzzle = Vector3.new(1.2, 1.8, -1.2),
	},
	CinderBrute = {
		element = "Fire",
		name = "Cinder Brute", hp = 640, speed = 7.5, attackRange = 28, attackCd = 2.6,
		aggro = 46, xp = 110, coins = 46, radius = 3.6, pullable = false, ccMult = 0.5,
		resist = { Fire = 0.25, Earth = 0.5 }, -- a hulk of lava rock
		slam = 38, lob = 30, burn = 4, -- Magma Slam, Lava Lob, the lava pool's tick
		size = Vector3.new(5.6, 8.9, 5.2), color = Color3.fromRGB(255, 110, 40), build = buildEnemy, brain = "CinderBrute",
		colliders = { { Vector3.zero, Vector3.new(5.4, 8.7, 5) } }, muzzle = Vector3.new(2, 3, -2),
	},
	FrostShardling = {
		element = "Frost",
		name = "Frost Shardling", hp = 420, speed = 9.5, attackRange = 24, attackCd = 2.2,
		aggro = 46, xp = 80, coins = 32, radius = 2.4,
		resist = { Frost = 0.25 }, -- it is ice
		claw = 20, shard = 18, chill = 1.5, -- each swipe of Frost Claws, Ice Shard, how long they slow
		size = Vector3.new(3.8, 6.4, 3.4), color = Color3.fromRGB(140, 210, 255), build = buildEnemy, brain = "FrostShardling",
		colliders = { { Vector3.zero, Vector3.new(3.8, 6.2, 3.2) } }, muzzle = Vector3.new(1.8, 1.6, -1.2),
	},
	CryptWraith = {
		element = "Shadow",
		name = "Crypt Wraith", hp = 340, speed = 10, attackRange = 30, attackCd = 2.4, keepAway = 11,
		aggro = 48, xp = 70, coins = 28, radius = 2.2,
		resist = { Shadow = 0.5 }, -- death's own
		bolt = 20, slash = 22, -- Soul Bolt, Grave Slash
		size = Vector3.new(3.4, 8, 3), color = Color3.fromRGB(120, 255, 175), build = buildEnemy, brain = "CryptWraith",
		colliders = { { Vector3.zero, Vector3.new(3.2, 7.8, 2.8) } }, muzzle = Vector3.new(0, 1.8, -1.4),
	},
	PyroclasticDjinn = {
		element = "Fire",
		name = "Pyroclastic Djinn", boss = true, hp = 3400, speed = 6, attackRange = 16, attackCd = 2.7,
		aggro = 96, xp = 650, coins = 280, radius = 6, pullable = false, ccMult = 0.25,
		resist = { Fire = 0.25, Earth = 0.5 }, -- armour of black lava rock
		-- each Fireball of the Volley, each Meteor, each Flame Wave, Lava Slam, Inferno Nova, a burning patch's tick
		fireball = 30, meteor = 30, wave = 32, slam = 40, nova = 38, burn = 5,
		size = Vector3.new(12, 23.6, 8), color = Color3.fromRGB(255, 120, 40), build = buildEnemy, brain = "PyroclasticDjinn",
		colliders = {
			{ Vector3.new(0, 2, -0.5), Vector3.new(10, 12, 6.5) },
			{ Vector3.new(-2.6, -7.8, 0), Vector3.new(3.6, 8, 4.2) },
			{ Vector3.new(2.6, -7.8, 0), Vector3.new(3.6, 8, 4.2) },
		},
		muzzle = Vector3.new(5.6, 7.4, -2.4), -- the head of its staff, in its right hand
	},
	GlacialTitan = {
		element = "Frost",
		name = "Glacial Titan", boss = true, hp = 4400, speed = 5.5, attackRange = 16, attackCd = 2.8,
		aggro = 96, xp = 800, coins = 340, radius = 6.5, pullable = false, ccMult = 0.25,
		resist = { Frost = 0.25, Water = 0.5 }, -- a giant of ice
		-- each Ice Spear, each Hailstone, each Frost Lance, Glacial Stomp, Blizzard Nova; chill: how long frost slows
		spear = 28, hail = 30, lance = 32, stomp = 42, nova = 40, chill = 2,
		size = Vector3.new(13, 25.6, 9), color = Color3.fromRGB(150, 215, 255), build = buildEnemy, brain = "GlacialTitan",
		colliders = {
			{ Vector3.new(0, 2.2, 0), Vector3.new(12, 13, 8) },
			{ Vector3.new(-3.2, -8.3, 0), Vector3.new(4.2, 9, 5) },
			{ Vector3.new(3.2, -8.3, 0), Vector3.new(4.2, 9, 5) },
		},
		muzzle = Vector3.new(7.2, 6.4, -1.6), -- the head of its staff, in its right hand
	},
	SoulreaverLich = {
		element = "Shadow",
		name = "Soulreaver Lich", boss = true, roarColor = Color3.fromRGB(90, 255, 160), hp = 5600, speed = 6.5, attackRange = 18, attackCd = 2.6,
		aggro = 96, xp = 1000, coins = 420, radius = 5.5, pullable = false, ccMult = 0.25,
		resist = { Shadow = 0.5, Frost = 0.5 }, -- undead: the grave's cold is its own
		-- each Soulfire Orb (the huge green fireballs), Reaper's Sweep, each grave of Grasping Graves, each Soul Beam,
		-- Requiem Nova, the soulfire a fireball leaves (each tick)
		fireball = 44, sweep = 40, graves = 32, beam = 34, nova = 46, soulfire = 5,
		size = Vector3.new(9, 23.6, 7), color = Color3.fromRGB(120, 255, 175), build = buildEnemy, brain = "SoulreaverLich",
		colliders = {
			{ Vector3.new(0, -6, 0), Vector3.new(9, 11, 7) },
			{ Vector3.new(0, 4.6, -0.6), Vector3.new(10, 11, 6) },
		},
		muzzle = Vector3.new(0, 7, -4.5), -- over its raised hands, before its chest
	},
	Dummy = {
		name = "Training Dummy", dummy = true, hp = math.huge, radius = 1.8, pullable = false,
		size = Vector3.new(3, 6, 2), color = Color3.fromRGB(210, 180, 120), build = buildDummy,
	},
}

EnemyService.types = Types -- read-only to others: MissionService names a chest's guards from it

---------------------------------------------------------------- the ground

-- Rays for the floor under an enemy, a telegraph or a shot: anything solid but the enemies, the players and the
-- spawn markers.
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.RespectCanCollide = true

local function rays()
	local list = { folder }
	local markers = workspace:FindFirstChild("EnemySpawns")
	if markers then
		table.insert(list, markers)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	groundParams.FilterDescendantsInstances = list
	return groundParams
end

-- The top of the floor under pos, cast from `above` studs over it (default 4) and `depth` down (default 60); nil over
-- a hole. Mission 2 stands on terraces from 0 to 16 studs high, so nothing may assume the ground is at y = 0.
local function groundAt(pos, above, depth)
	local hit = workspace:Raycast(pos + Vector3.new(0, above or 4, 0), Vector3.new(0, -(depth or 60), 0), rays())
	return hit and hit.Position.Y
end
EnemyService.groundAt = groundAt

-- The solid floor under pos, through water: an enemy's step never takes a pond's surface for ground (Mission 3's marsh).
local function solidAt(pos, above, depth)
	local params = rays()
	params.IgnoreWater = true
	local hit = workspace:Raycast(pos + Vector3.new(0, above or 4, 0), Vector3.new(0, -(depth or 60), 0), params)
	params.IgnoreWater = false
	return hit and hit.Position.Y
end

---------------------------------------------------------------- spawning

-- The emitters a status shows on an enemy, all off: the place's effect library's Status.<name> (built by
-- studio/build_vfx.luau, wiki/entities/vfx-library.md), sized for the enemy, or one plain emitter where it is missing.
-- They sit in the enemy's root part, so they fill its box.
local function statusEmitter(root, name, texture, c1, c2, accelY)
	local vfx = ReplicatedStorage:FindFirstChild("SpellsmithVFX")
	local set = vfx and vfx.Status:FindFirstChild(name)
	if set then
		local k = math.clamp(root.Size.X / 3.2, 1, 2.6) -- drawn for a slime; bigger enemies get bigger, denser flames
		local list = {}
		for _, template in set:GetChildren() do
			local pe = template:Clone()
			local points = {}
			for _, p in pe.Size.Keypoints do
				table.insert(points, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
			end
			pe.Size = NumberSequence.new(points)
			pe.Rate *= k
			pe.Enabled = false
			pe.Parent = root
			table.insert(list, pe)
		end
		return list
	end
	local pe = Instance.new("ParticleEmitter")
	pe.Name = name
	pe.Enabled = false
	pe.Texture = texture
	pe.Color = ColorSequence.new(c1, c2)
	pe.LightEmission = 0.8
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.2, 1)
	pe.Lifetime = NumberRange.new(0.4, 0.8)
	pe.Rate = 14
	pe.Speed = NumberRange.new(1, 3)
	pe.Acceleration = Vector3.new(0, accelY, 0)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = root
	return { pe }
end

-- Name plate and health bar over an enemy (since 2026-12-15, the owner: "name wouldn't have that pill background and
-- lifes bar should be more compact and start with green color ... less than 50% hp left then it becomes orange and when
-- it's less than 10% it goes to red"): the name in white with a dark outline, nothing behind it; under it a thin
-- rounded bar with the hit points written on it, green from full to half, orange under half, red at a fifth or less
-- (showHealth; the owner then: "do red for HP when it's 20% or less", under a tenth before that); under the bar what the enemy resists, in that element's colour. Until then a dark name pill over a bar
-- half as tall again, red (a boss's violet) whatever the health. The HUD's boss bar is its own (HUDController).
local HEAVY = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)
local INK = Color3.fromRGB(36, 18, 52)

local function ui(class, props, parent)
	local inst = Instance.new(class)
	for key, value in pairs(props) do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

-- "Resists Frost" and that element's colour, or nil for an enemy that resists nothing.
local function resistance(def)
	local names, color = {}, nil
	for _, element in ipairs(Defs.sorted(Defs.Elements)) do
		if def.resist and def.resist[element.id] then
			table.insert(names, element.name)
			color = color or element.color
		end
	end
	return color and "Resists " .. table.concat(names, " & "), color
end

-- the bar's colours by health: its gradient's top, middle and bottom; green at half or more, orange over a fifth, red at
-- a fifth or less
local HEALTH_BANDS = {
	{ Color3.fromRGB(170, 255, 130), Color3.fromRGB(80, 214, 72), Color3.fromRGB(34, 150, 52) }, -- green
	{ Color3.fromRGB(255, 216, 120), Color3.fromRGB(255, 152, 40), Color3.fromRGB(206, 98, 20) }, -- orange
	{ Color3.fromRGB(255, 130, 130), Color3.fromRGB(235, 64, 72), Color3.fromRGB(168, 28, 40) }, -- red
}
local function healthBand(share)
	return if share >= 0.5 then 1 elseif share > 0.2 then 2 else 3
end
local function healthColors(i)
	local b = HEALTH_BANDS[i]
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, b[1]), ColorSequenceKeypoint.new(0.45, b[2]), ColorSequenceKeypoint.new(1, b[3]) })
end

local function healthBar(root, def, maxHp)
	local resists, resistColor = resistance(def)
	local boss = def.boss == true
	-- rows in studs: the name, a gap, the bar, and the resists line when there is one
	local nameH, barH, resistH = (if boss then 0.62 else 0.46), (if boss then 0.42 else 0.3), (if resists then 0.3 else 0)
	local height = nameH + 0.04 + barH + (if resists then 0.02 + resistH else 0)
	local gui = ui("BillboardGui", {
		Name = "HealthBar",
		-- in studs: scales with the enemy and with distance, like the world (until 2026-12-15 1.6 times an enemy's
		-- width, at least 5; a boss's 1.1 times)
		Size = UDim2.fromScale(if boss then def.size.X * 0.9 else math.max(3.6, def.size.X * 1.15), height),
		-- its lower edge a little over the enemy's art
		StudsOffset = Vector3.new(0, root.Parent:GetAttribute("ArtTop") + (if boss then 1.4 else 0.9) + height / 2, 0),
		MaxDistance = 110,
		LightInfluence = 0,
	}, nil)
	local name = ui("TextLabel", {
		Name = "Name", Size = UDim2.fromScale(1, nameH / height), BackgroundTransparency = 1,
		FontFace = HEAVY, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = def.name,
	}, gui)
	ui("UIStroke", { Color = INK, Thickness = 1.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, name)

	local back = ui("Frame", { Name = "Bar", Position = UDim2.fromScale(0, (nameH + 0.04) / height), Size = UDim2.fromScale(1, barH / height),
		BackgroundColor3 = Color3.fromRGB(26, 14, 30), BorderSizePixel = 0 }, gui)
	ui("UICorner", { CornerRadius = UDim.new(1, 0) }, back)
	ui("UIStroke", { Color = INK, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, back)
	local fill = ui("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, back)
	ui("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local gradient = ui("UIGradient", { Rotation = 90, Color = healthColors(1) }, fill)
	local text = ui("TextLabel", {
		Name = "HP", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, FontFace = HEAVY, TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1), Text = maxHp .. " / " .. maxHp, ZIndex = 2,
	}, back)
	ui("UIPadding", { PaddingTop = UDim.new(0.06, 0), PaddingBottom = UDim.new(0.04, 0) }, text)
	ui("UIStroke", { Color = INK, Thickness = 1.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, text)
	if resists then
		local line = ui("TextLabel", {
			Name = "Resists", Position = UDim2.fromScale(0, 1 - resistH / height), Size = UDim2.fromScale(1, resistH / height),
			BackgroundTransparency = 1, FontFace = HEAVY, TextScaled = true, TextColor3 = resistColor, Text = resists,
		}, gui)
		ui("UIStroke", { Color = INK, Thickness = 1.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, line)
		root.Parent:SetAttribute("Resists", resists) -- the HUD's boss bar shows it too
	end
	gui.Parent = root
	return fill, text, gradient
end

function EnemyService.spawn(typeId, position, opts)
	opts = opts or {}
	local def = Types[typeId]
	if not def then
		warn("[Spellsmith] unknown enemy type:", typeId)
		return nil
	end

	local model = Instance.new("Model")
	model.Name = def.name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.RootPriority = 127
	root.Size = def.size
	root.Transparency = 1
	root.CanCollide = false
	root.Parent = model
	model.PrimaryPart = root
	def.build(model, root, def, typeId)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- the training dummy too: whole on a client, or not there

	local hum
	if def.dummy then
		root.Anchored = true
	else
		-- A Humanoid gives smooth replicated movement and WalkSpeed-based slow/stun for free.
		hum = Instance.new("Humanoid")
		hum.RigType = Enum.HumanoidRigType.R15
		hum.HipHeight = HIP
		hum.WalkSpeed = def.speed
		hum.UseJumpPower = true
		hum.JumpPower = def.hop and (def.jump or 24) or 0
		hum.AutoJumpEnabled = false
		hum.RequiresNeck = false
		hum.BreakJointsOnDeath = false
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.Parent = model
		if def.leap then
			-- it stops dead where it lands, on the frame it lands: the AI step comes only every 0.15 s
			hum.StateChanged:Connect(function(_, new)
				if new == Enum.HumanoidStateType.Landed then
					hum:Move(Vector3.zero)
				end
			end)
		end
	end

	-- an owned enemy's strength (TowerStages.strength) multiplies its health, its hits, its coins and its XP
	local strength = opts.strength or 1
	local maxHp = if def.dummy then def.hp else math.max(1, math.floor(def.hp * strength + 0.5))
	local e = {
		typeId = typeId,
		def = def,
		model = model,
		root = root,
		hum = hum,
		hp = maxHp,
		maxHp = maxHp,
		strength = strength,
		ownerId = opts.ownerId,
		home = Vector3.new(position.X, position.Y, position.Z), -- its Y is set to the floor below
		yaw = opts.yaw or 0,
		aggro = opts.aggro or def.aggro, -- territory radius around home; a spawn can override it
		minion = opts.minion,
		summoner = opts.summoner,
		guardKey = opts.guardKey,
		minions = 0,
		phase = 0,
		contributors = {},
		slowUntil = 0,
		slowFactor = 1,
		chillUntil = 0, -- Frost's slow, which shows Chill (a soak slows too, but shows Soak)
		crackUntil = 0, -- Earth: takes crackFactor times the damage
		crackFactor = 1,
		soakUntil = 0, -- Water: Lightning hits for soakMult times the damage
		soakMult = 1,
		dazeUntil = 0, -- Light: cannot start an attack
		stunUntil = 0,
		busyUntil = 0,
		pullUntil = 0,
		knockUntil = 0, -- being pushed back (EnemyService.knock): the AI step leaves it alone
		nextAttack = os.clock() + 1,
		nextHop = 0,
		emitters = {
			burn = statusEmitter(root, "Burn", FIRE, Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 60, 20), 8),
			slow = statusEmitter(root, "Chill", SPARKLES, Color3.fromRGB(230, 245, 255), Color3.fromRGB(110, 200, 255), -4),
			stun = statusEmitter(root, "Shock", SPARKLES, Color3.fromRGB(235, 215, 255), Color3.fromRGB(175, 100, 255), 0),
			crack = statusEmitter(root, "Crack", SPARKLES, Color3.fromRGB(200, 140, 60), Color3.fromRGB(110, 75, 40), -6),
			soak = statusEmitter(root, "Soak", SPARKLES, Color3.fromRGB(60, 140, 235), Color3.fromRGB(60, 215, 205), -8),
			poison = statusEmitter(root, "Poison", SPARKLES, Color3.fromRGB(70, 190, 70), Color3.fromRGB(190, 240, 80), 3),
			daze = statusEmitter(root, "Daze", SPARKLES, Color3.fromRGB(255, 215, 80), Color3.fromRGB(255, 255, 240), 5),
		},
	}

	if def.dummy then
		e.stats = { total = 0, last = 0, lastT = -100, startT = 0 }
		e.label = root.Stats.Label
		table.insert(EnemyService.dummies, e)
	else
		e.fill, e.hpText, e.hpGradient = healthBar(root, def, maxHp)
		e.hpBand = 1
		model:SetAttribute("HP", maxHp)
		model:SetAttribute("MaxHP", maxHp)
	end

	-- stood on the floor under the marker (until 2026-12-13 on y = 0, where Mission 1's ground is)
	local floor = groundAt(position, 3, 60) or position.Y
	e.home = Vector3.new(position.X, floor, position.Z)
	model:PivotTo(CFrame.new(position.X, floor + def.size.Y / 2 + HIP, position.Z) * CFrame.Angles(0, e.yaw, 0))
	if def.boss then
		model:SetAttribute("Boss", true) -- the HUD's boss bar looks for it
	end
	-- it waits, head bowed and dim, until the gate seals behind a player (EnemyService.awaken); since 2026-12-17 a
	-- mission's marker can put any boss to sleep so (its Asleep attribute: Mission 4's Lich waits in its circle)
	if def.awaken or opts.asleep then
		e.dormant = true
		e.sleeper = true
		model:SetAttribute("Dormant", true)
	end
	if e.ownerId then -- before it is parented, so no other client ever sees it without its owner
		model:SetAttribute("Owner", e.ownerId)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.CollisionGroup = "TowerEnemy"
			end
		end
	end
	model.Parent = folder
	if hum then
		root:SetNetworkOwner(nil) -- server-owned so clients cannot move enemies
	end
	track(e)
	return e
end

---------------------------------------------------------------- combat

local function kill(e)
	e.dead = true
	untrack(e)
	send(e, "death", { pos = e.root.Position, color = e.def.color, size = e.def.radius, boss = e.def.boss })
	if EnemyService.onDefeat then
		-- progression is awarded once to every player who damaged this enemy (an owned one: only its owner can)
		for player in pairs(e.contributors) do
			if player.Parent and mine(e, player) then
				EnemyService.onDefeat(player, e)
			end
		end
	end
	if e.ownerId then
		if EnemyService.onOwnedDeath then
			EnemyService.onOwnedDeath(e)
		end
	elseif EnemyService.onDeath then
		EnemyService.onDeath(e)
	end
	if e.summoner then
		e.summoner.minions -= 1
	end
	e.model:Destroy() -- for good: a mission's enemies spawn once for a run (MissionService)
end

local function showHealth(e)
	local share = math.clamp(e.hp / e.maxHp, 0, 1)
	e.fill.Size = UDim2.fromScale(share, 1)
	e.hpText.Text = math.max(0, math.ceil(e.hp)) .. " / " .. e.maxHp
	local band = healthBand(share)
	if band ~= e.hpBand and e.hpGradient then -- green, orange or red by what is left
		e.hpBand = band
		e.hpGradient.Color = healthColors(band)
	end
	e.model:SetAttribute("HP", math.max(0, e.hp))
end

-- Sets a living enemy's health (Studio's "devHurt", for the health bar's colours) and shows it.
function EnemyService.setHealth(e, hp)
	if e.dead or not e.fill then
		return
	end
	e.hp = math.clamp(hp, 1, e.maxHp)
	showHealth(e)
end

local peaceful = false -- true after a mission's boss falls: remaining enemies stand down and deal no damage
-- Whether enemy e stands down: a mission's peace reaches only the enemies nobody owns (a tower stage on the same server
-- in Studio fights on). e may be nil (an attack with no enemy behind it).
local function calm(e)
	return peaceful and not (e and e.ownerId)
end

-- Removes every enemy but the training dummy and the owned ones, without rewards: the end of a mission run.
function EnemyService.clear()
	peaceful = false
	for i = #enemies, 1, -1 do
		local e = enemies[i]
		if not e.def.dummy and not e.ownerId then
			e.dead = true
			untrack(e)
			e.model:Destroy()
		end
	end
end

-- Removes this owner's enemies, without rewards, events or callbacks: they left their stage, fell, jumped away or left
-- the game. Returns how many went.
function EnemyService.removeOwned(ownerId)
	local list = owned[ownerId]
	if not list then
		return 0
	end
	local n = 0
	for _, e in ipairs(table.clone(list)) do
		e.dead = true
		untrack(e)
		e.model:Destroy()
		n += 1
	end
	owned[ownerId] = nil
	return n
end

-- Immediately dissolves every boss-summoned minion with a visual puff (no rewards) when the boss falls.
function EnemyService.banishMinions()
	for i = #enemies, 1, -1 do
		local e = enemies[i]
		if e.minion and not e.ownerId then -- a mission's: a tower boss's minions are its stage's (TowerService)
			e.dead = true
			local pos = e.root and e.root.Position
			untrack(e)
			if pos then
				send(e, "death", { pos = pos, color = e.def.color, size = e.def.size.Y, boss = false })
			end
			if e.model then
				e.model:Destroy()
			end
		end
	end
end

function EnemyService.setPeaceful(on)
	peaceful = on == true
end

-- A boss that outlives a player is at full health when they come back.
function EnemyService.healBosses()
	for _, e in ipairs(enemies) do
		if e.def.boss and not e.ownerId then
			e.hp = e.maxHp
			e.enraged = false -- the Overlord's second phase starts again
			e.phase = 0
			showHealth(e)
			if e.sleeper then -- a sleeping boss goes back to sleep at home: the next player through the gate wakes it again
				e.dormant = true
				e.provoked = nil
				e.busyUntil, e.immuneUntil = 0, 0
				e.model:SetAttribute("Dormant", true)
				e.model:SetAttribute("Action", nil)
				e.hum:Move(Vector3.zero)
				e.model:PivotTo(CFrame.new(e.home + Vector3.new(0, e.def.size.Y / 2 + HIP, 0)) * CFrame.Angles(0, e.yaw, 0))
			end
		end
	end
end

-- Returns damage dealt and whether it was resisted. The amount always comes from server-side spell stats.
function EnemyService.damage(e, amount, elementId, player)
	if e.dead or (player and not mine(e, player)) then
		return 0, false -- another wizard's tower enemy: their spells pass it by
	end
	local def = e.def
	local mult = def.resist and def.resist[elementId] or 1
	local now = os.clock()
	if now < e.crackUntil then
		mult *= e.crackFactor
	end
	if elementId == "Lightning" and now < e.soakUntil then
		mult *= e.soakMult
	end
	local dmg = math.max(1, math.floor(amount * mult + 0.5))

	if def.dummy then
		local stats = e.stats
		if now - stats.lastT > 6 then -- idle for a while: start a new measurement
			stats.total = 0
			stats.startT = now
		end
		stats.total += dmg
		stats.last = dmg
		stats.lastT = now
		return dmg, false
	end

	if now < (e.immuneUntil or 0) then
		return 0, true -- the Behemoth while it awakens
	end
	if now < (e.guardUntil or 0) then -- a Crystal Crawler curled behind its spines
		dmg = math.max(1, math.floor(dmg * def.guard + 0.5))
	end
	e.lastHurt = now
	if player then
		e.contributors[player] = true
		-- being hit provokes the enemy, so sniping from outside its territory still starts a fight
		e.provoked = player
		e.provokedUntil = os.clock() + 6
		EnemyService.alarm(e, player, now) -- defined below, with the AI
	end
	if e.dormant then
		EnemyService.wake(e, false) -- hit in its sleep: it wakes at once, with a roar but no cinematic
	end
	e.hp -= dmg
	showHealth(e)
	if e.hp <= 0 then
		kill(e)
	end
	return dmg, mult < 1
end

-- Applies an element's status. Status kinds are generic, so a new element only needs data. Returns true when its
-- knockback pushed the enemy (EnemyService.knock), which the hit's event tells the clients: they puff a gust only then.
function EnemyService.applyStatus(e, element, hitDamage, player)
	local status = element.status
	if not status or (e.dead and status.kind ~= "drain") then
		return -- a killing blow still drains
	end
	local def = e.def
	if def.resist and def.resist[element.id] then
		return -- an enemy that resists an element is untouched by its burn, slow or stun
	end
	local now = os.clock()
	local cc = def.ccMult or 1
	local kind = status.kind
	local ccTime = status.duration and status.duration * cc -- crowd control only: burn and poison last their full time
	if kind == "burn" or kind == "poison" then
		local dps = hitDamage * status.dpsFraction
		local dot = e[kind]
		if dot and dot.dps > dps then
			dot.untilT = now + status.duration -- keep the stronger one, refresh it
		else
			e[kind] = { dps = dps, untilT = now + status.duration, nextTick = now + 0.5, elementId = element.id, player = player }
		end
	elseif kind == "slow" then
		e.slowFactor = status.factor
		e.slowUntil = now + ccTime
		e.chillUntil = e.slowUntil
	elseif kind == "root" then -- held nearly still, with none of a chill's frost (a ready spell's thorns, since 2026-12-14)
		e.slowFactor = now < e.slowUntil and math.min(e.slowFactor, status.factor) or status.factor
		e.slowUntil = math.max(e.slowUntil, now + ccTime)
	elseif kind == "stun" then
		e.stunUntil = math.max(e.stunUntil, now + ccTime)
	elseif kind == "crack" then
		e.crackFactor = status.factor
		e.crackUntil = now + ccTime
	elseif kind == "soak" then
		e.soakMult = status.lightningMult
		e.soakUntil = now + ccTime
		e.slowFactor = now < e.slowUntil and math.min(e.slowFactor, status.factor) or status.factor -- never loosens a chill
		e.slowUntil = math.max(e.slowUntil, now + ccTime)
	elseif kind == "daze" then
		e.dazeUntil = math.max(e.dazeUntil, now + ccTime)
	elseif kind == "knockback" then
		local char = player and player.Character
		local from = char and char:FindFirstChild("HumanoidRootPart")
		if from then
			local away = flat(e.root.Position - from.Position)
			if away.Magnitude > 0.1 then
				return EnemyService.knock(e, away.Unit, status.distance)
			end
		end
	elseif kind == "drain" then
		local char = player and player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			hum.Health = math.min(hum.MaxHealth, hum.Health + hitDamage * status.fraction)
		end
	end
end

-- Stops a push's walk where the enemy is, and lets it turn with its walk again.
local function halt(e)
	local v = e.root.AssemblyLinearVelocity
	e.hum:Move(Vector3.zero)
	e.root.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0)
	e.hum.AutoRotate = true
end

-- A pull beats a push: one that starts ends a push under way at once, so a spell whose status pushes and whose
-- modifier pulls (Wind with Gravity: the status lands first) only drags enemies in. The AI step steers from here.
function EnemyService.pull(e, pos, duration)
	if e.def.pullable ~= false and not e.dead then
		e.pullTo = pos
		e.pullUntil = os.clock() + duration
		if os.clock() < e.knockUntil then
			e.knockUntil = 0
			halt(e)
		end
	end
end

-- Pushes an enemy `distance` studs along dir (scaled by its ccMult; without a distance, the small shove a projectile
-- gives). The Humanoid's controller stops an impulse within a tenth of a second, but not its own walk: the walk holds
-- the push's speed, facing where the enemy faced, and the push sets that speed itself at the start and the end (in the
-- air, mid-hop, the walk alone would reach it and stop too slowly). The AI step leaves it alone until it has stopped.
-- An enemy being pulled is not pushed, and a push that would end sooner than the one under way is ignored, so a bolt's
-- 1-stud shove never cuts a Nova's push short. Returns whether it pushed.
function EnemyService.knock(e, dir, distance)
	local now = os.clock()
	if not e.hum or e.def.pullable == false or e.dead or now < e.pullUntil then
		return false
	end
	local seconds = (distance or SHOVE) * (e.def.ccMult or 1) / KNOCK_SPEED
	local untilT = now + seconds + 0.05 -- a few frames past the stop
	if untilT < e.knockUntil then
		return false
	end
	local root, hum = e.root, e.hum
	local v = root.AssemblyLinearVelocity
	e.knockUntil = untilT
	hum.AutoRotate = false
	hum.WalkSpeed = KNOCK_SPEED
	hum:Move(dir)
	root.AssemblyLinearVelocity = Vector3.new(dir.X * KNOCK_SPEED, v.Y, dir.Z * KNOCK_SPEED)
	task.delay(seconds, function()
		if e.knockUntil == untilT and not e.dead then -- a newer push carries on instead, or a pull ended this one
			halt(e)
		end
	end)
	return true
end

-- Enemies whose body overlaps the circle, nearest first, of those a player (by UserId) may fight: the shared ones and
-- their own (all of them when userId is nil). ponytail: 2D test, assumes a flat arena.
function EnemyService.inRadius(pos, radius, cap, exclude, userId)
	local found = {}
	for _, e in ipairs(if userId then EnemyService.targets(userId) else enemies) do
		if not (exclude and exclude[e]) then
			local p = e.root.Position
			local dx, dz = p.X - pos.X, p.Z - pos.Z
			local reach = radius + e.def.radius
			local d2 = dx * dx + dz * dz
			if d2 <= reach * reach then
				table.insert(found, { e = e, d2 = d2 })
			end
		end
	end
	table.sort(found, function(a, b)
		return a.d2 < b.d2
	end)
	local out = {}
	for i = 1, math.min(#found, cap or #found) do
		out[i] = found[i].e
	end
	return out
end

-- Players standing in a circle on the floor at `at` (2D, within a band of height: Mission 2 has terraces), each with
-- their character's root. Players more than 4 studs below the floor or 10 above it are out of it.
local function playersIn(at, radius, ownerId)
	local out = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if ownerId and player.UserId ~= ownerId then
			continue -- an owned enemy's attack reaches its owner alone
		end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			local dy = root.Position.Y - at.Y
			if flat(root.Position - at).Magnitude <= radius and dy > -4 and dy < 10 then
				table.insert(out, { player = player, hum = hum, root = root })
			end
		end
	end
	return out
end

-- source: the enemy whose attack it is; its type's element (Types) is the hit's, which a cape can resist.
local function hurt(list, damage, source)
	local element = source and source.def and source.def.element
	local strength = source and source.strength or 1
	for _, p in ipairs(list) do
		p.hum:TakeDamage(damage * strength * EnemyService.defense(p.player, element))
	end
end

-- The floor under pos, as a point: the place a telegraph is drawn and checked. Cast from just above pos (a player's or
-- an enemy's root, or a floor point), so an arch or a canopy over a player is never taken for the floor.
local function floorPoint(pos)
	return Vector3.new(pos.X, groundAt(pos, 1, 40) or pos.Y, pos.Z)
end

-- Shows a ground indicator on every client, then damages players still inside after `delay`. kind picks how it lands
-- on the clients (nil: the plain slam; "slam", "bloom", "sporefall", "nova", "shot"; Mission 3's "spines", "snare",
-- "crystalslam", "shatter", "shardfall", "cloud"). onHit(list), when given, gets the players it hit. Returns the floor
-- point.
function EnemyService.telegraph(pos, radius, delay, damage, source, kind, onHit)
	local at = floorPoint(pos)
	send(source, "telegraph", { pos = at, radius = radius, delay = delay, kind = kind })
	task.delay(delay, function()
		if calm(source) or (source and source.dead) then
			return
		end
		local list = playersIn(at, radius, source and source.ownerId)
		hurt(list, damage, source)
		if onHit and #list > 0 then
			onHit(list)
		end
	end)
	return at
end

-- Players slowed by spore clouds and roots until a time (os.clock), on top of the Frost Slime's aura: the AI step sets
-- their walking speed and the Spored attribute the HUD shows.
local sporedUntil = {}
function EnemyService.slowPlayers(list, seconds)
	local untilT = os.clock() + seconds
	for _, p in ipairs(list) do
		sporedUntil[p.player] = math.max(sporedUntil[p.player] or 0, untilT)
	end
end
Players.PlayerRemoving:Connect(function(player)
	sporedUntil[player] = nil
end)

---------------------------------------------------------------- AI

-- The players enemies may notice and attack: alive. (Until 2026-12-12 not those Mission 1's first-run guide held still.)
local function livePlayers()
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			table.insert(list, { player = player, hum = hum, pos = root.Position })
		end
	end
	return list
end

-- The alarm (since 2026-12-13, at the owner's word: enemies "fight me one at the time"): an enemy that spots a player
-- or is hit by one calls the others within ALARM studs of it, and every guard of the same chest, to that player: they
-- are provoked for ALARM_TIME s and come to fight together. A sleeping boss is never called, nor Mission 1's enemies
-- (the first mission stays gentle). An enemy that keeps fighting calls again every ALARM_EVERY s, so the others stay
-- with it until the fight ends (a single call let them wander home after ALARM_TIME). At most once a second per enemy.
local ALARM, ALARM_TIME, ALARM_EVERY = 48, 10, 3 -- studs, s called, s between calls while it fights
local function alarm(e, player, now)
	if now < (e.alarmedAt or 0) + 1 or e.def.gentle then
		return
	end
	e.alarmedAt = now
	local here = e.root.Position
	for _, other in ipairs(enemies) do
		if other ~= e and other.ownerId == e.ownerId and not other.dead and not other.dormant and not other.def.dummy and not other.def.gentle then
			local there = other.root.Position
			local near = flat(there - here).Magnitude <= ALARM and math.abs(there.Y - here.Y) < 20
			if near or (e.guardKey and other.guardKey == e.guardKey) then
				if other.provoked ~= player or now > (other.provokedUntil or 0) - 2 then
					other.provoked = player
					other.provokedUntil = now + ALARM_TIME
				end
			end
		end
	end
end
EnemyService.alarm = alarm

-- A leaper (def.leap: the Venom Spitter, since 2026-12-13, at the owner's word: "frog enemies kinda slides after
-- jumps") moves only in the air: from rest it jumps and leaps LEAP_BOOST times its speed, stops where it lands, rests,
-- and leaps again; over a leap and a rest it covers about its walking speed. Slimes still hop as they glide.
local LEAP_BOOST, LEAP_REST = 2.2, { 0.25, 0.45 } -- s resting between leaps

local function moveToward(e, target, speed, now)
	local offset = flat(target - e.root.Position)
	if offset.Magnitude < 1.5 then
		e.hum:Move(Vector3.zero)
		return
	end
	if e.def.leap then
		local airborne = e.hum.FloorMaterial == Enum.Material.Air
		if not airborne and now < e.nextHop then
			e.hum:Move(Vector3.zero) -- resting
			return
		end
		e.hum.WalkSpeed = speed * LEAP_BOOST
		e.hum:Move(offset.Unit)
		if not airborne then
			e.hum.Jump = true
			local air = 2 * e.hum.JumpPower / workspace.Gravity
			e.nextHop = now + air + LEAP_REST[1] + math.random() * (LEAP_REST[2] - LEAP_REST[1])
		end
		return
	end
	e.hum.WalkSpeed = speed
	e.hum:Move(offset.Unit)
	if e.def.hop and now >= e.nextHop then
		e.hum.Jump = true
		e.nextHop = now + 0.6 + math.random() * 0.4
	end
end

-- Clients pose the models against the same clock as the damage warning.
local function action(e, name, windup)
	e.model:SetAttribute("Action", name)
	e.model:SetAttribute("Windup", windup)
	e.model:SetAttribute("ActionStart", workspace:GetServerTimeNow())
end

---------------------------------------------------------------- the brains' helpers (EnemyBrains.luau)

local function stop(e)
	e.hum:Move(Vector3.zero)
end

-- Turns an enemy to look at pos (a Humanoid only turns while it walks).
local function face(e, pos)
	local here = e.root.Position
	local dir = flat(pos - here)
	if dir.Magnitude > 0.1 then
		e.root.CFrame = CFrame.lookAt(here, here + dir)
	end
end

local function feetOf(e)
	return e.root.Position.Y - e.def.size.Y / 2 - HIP
end

-- moveToward, but never off a ledge: the floor just ahead must be there and no more than 3.5 studs lower. Mission 2's
-- enemies stand on terraces and would otherwise walk off them after a player.
local function safeMove(e, pos, speed, now)
	local here = e.root.Position
	local dir = flat(pos - here)
	if dir.Magnitude > 1.5 then
		local feet = feetOf(e)
		local ahead = here + dir.Unit * (e.def.radius + 2.5)
		local floor = solidAt(Vector3.new(ahead.X, feet, ahead.Z), 3, 9)
		if not floor or floor < feet - 3.5 then
			e.hum:Move(Vector3.zero)
			return false
		end
	end
	moveToward(e, pos, speed, now)
	return true
end

-- Players within half a width of the segment a-b on the floor (2D, with playersIn's band of height).
local function playersNear(a, b, half, ownerId)
	local out = {}
	local ab = flat(b - a)
	local len2 = math.max(ab:Dot(ab), 1e-3)
	for _, player in ipairs(Players:GetPlayers()) do
		if ownerId and player.UserId ~= ownerId then
			continue
		end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			local t = math.clamp(flat(root.Position - a):Dot(ab) / len2, 0, 1)
			local closest = a:Lerp(b, t)
			local dy = root.Position.Y - closest.Y
			if flat(root.Position - closest).Magnitude <= half and dy > -4 and dy < 10 then
				table.insert(out, { player = player, hum = hum, root = root })
			end
		end
	end
	return out
end

local ctx = {
	moveToward = safeMove,
	stop = stop,
	face = face,
	action = action,
	groundAt = groundAt,
	circle = function(pos, radius, delay, damage, source, kind, onHit)
		return EnemyService.telegraph(pos, radius, delay, damage, source, kind, onHit)
	end,
	fx = function(e, name, data) -- to the enemy's owner alone, when it has one
		send(e, name, data)
	end,
}

-- A line telegraph: a band `width` wide from `from` to `to` that fills over `delay`, then hurts who is on it (and
-- passes them to onHit, when given). Mission 3's kinds: "lance" (crystal spikes burst up along it), "sonic" (rings of
-- sound fly down it), "prism" (a beam of light from the Behemoth's heart).
function ctx.line(from, to, width, delay, damage, source, kind, onHit)
	local a, b = floorPoint(from), floorPoint(to)
	send(source, "telegraphLine", { from = a, to = b, width = width, delay = delay, kind = kind,
		origin = (kind == "prism" or kind == "soulbeam") and source and source.root and source.root.CFrame:PointToWorldSpace(source.def.muzzle) or nil })
	task.delay(delay, function()
		if calm(source) or (source and source.dead) then
			return
		end
		local list = playersNear(a, b, width / 2 + 1, source and source.ownerId)
		hurt(list, damage, source)
		if onHit and #list > 0 then
			onHit(list)
		end
	end)
end

-- A lobbed shot: the landing circle shows at once; after `windup` the shot leaves the enemy's muzzle and lands after
-- `flight`, hurting who is in the circle, then onLand(floor point, the players it hit). A shot in the air when its enemy
-- falls still lands.
function ctx.shot(e, kind, to, windup, flight, radius, damage, onLand)
	local at = floorPoint(to)
	send(e, "telegraph", { pos = at, radius = radius, delay = windup + flight, kind = "shot" })
	task.delay(windup, function()
		if e.dead or calm(e) then
			return
		end
		local from = e.root.CFrame:PointToWorldSpace(e.def.muzzle or Vector3.new(0, e.def.size.Y * 0.3, -e.def.size.Z / 2))
		send(e, "enemyShot", { from = from, to = at, flight = flight, kind = kind, radius = radius })
		task.delay(flight, function()
			if calm(e) then
				return
			end
			local list = playersIn(at, radius, e.ownerId)
			hurt(list, damage, e)
			if onLand then
				onLand(at, list)
			end
		end)
	end)
end

-- A lingering patch (a venom puddle) that hurts who stands in it every 0.5 s for `seconds`.
function ctx.hazard(pos, radius, seconds, tick, source, kind)
	send(source, "hazard", { pos = pos, radius = radius, seconds = seconds, kind = kind })
	task.spawn(function()
		for _ = 1, math.floor(seconds / 0.5) do
			task.wait(0.5)
			if calm(source) then
				return
			end
			hurt(playersIn(pos, radius, source and source.ownerId), tick, source)
		end
	end)
end

-- A rush down a line towards `to`, cut short before a drop or a wall (it never leaves its terrace). Players it runs
-- into are hurt once and shoved aside on their own client. Returns false when there is no room to run.
function ctx.charge(e, to, width, damage, push, actionName, lineKind)
	local here = e.root.Position
	local feet = feetOf(e)
	local dir = flat(to - here)
	local length = dir.Magnitude
	if length < 6 then
		return false
	end
	dir = dir.Unit
	local reach = 0
	for d = 2, length, 2 do
		local p = here + dir * d
		local floor = solidAt(Vector3.new(p.X, feet, p.Z), 3, 8)
		if not floor or math.abs(floor - feet) > 2.5 then
			break
		end
		local waist = Vector3.new(here.X, feet + 2.5, here.Z) + dir * (d - 2)
		if workspace:Raycast(waist, dir * (2 + e.def.radius), rays()) then
			break
		end
		reach = d
	end
	if reach < 6 then
		return false
	end
	local windup, speed = 0.8, 40
	local seconds = reach / speed
	local a = Vector3.new(here.X, feet, here.Z)
	action(e, actionName or "Charge", windup)
	send(e, "telegraphLine", { from = a, to = a + dir * (reach + e.def.radius), width = width, delay = windup, kind = lineKind or "charge" })
	e.busyUntil = os.clock() + windup + seconds + 0.5
	task.delay(windup, function()
		if e.dead or calm(e) then
			return
		end
		local hum, root = e.hum, e.root
		e.knockUntil = os.clock() + seconds + 0.1 -- the AI step leaves a rush alone, like a push
		hum.AutoRotate = false
		hum.WalkSpeed = speed
		hum:Move(dir)
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(dir.X * speed, v.Y, dir.Z * speed)
		local hit = {}
		local start = os.clock()
		while os.clock() - start < seconds and not e.dead and not calm(e) do
			RunService.Heartbeat:Wait()
			local foot = root.Position - Vector3.new(0, e.def.size.Y / 2 + HIP, 0)
			for _, p in ipairs(playersIn(foot, width / 2 + 1.5, e.ownerId)) do
				if not hit[p.player] then
					hit[p.player] = true
					p.hum:TakeDamage(damage * (e.strength or 1) * EnemyService.defense(p.player, e.def.element))
					local side = flat(p.root.Position - root.Position)
					local away = dir + (side.Magnitude > 0.1 and side.Unit or Vector3.zero) * 0.8
					Fx:FireClient(p.player, "shove", { dir = away.Unit, distance = push })
				end
			end
		end
		if not e.dead then
			halt(e)
		end
	end)
	return true
end

-- Whether an enemy could blink to `to`: a floor there within 3 studs of its own, and no wall on the way.
function ctx.clear(e, to)
	local here = e.root.Position
	local feet = feetOf(e)
	local floor = groundAt(Vector3.new(to.X, feet, to.Z), 4, 10)
	if not floor or math.abs(floor - feet) > 3 then
		return false
	end
	return workspace:Raycast(Vector3.new(here.X, feet + 2.5, here.Z), flat(to - here), rays()) == nil
end

-- Vanishes in a puff and reappears at `to` 0.35 s later.
function ctx.blink(e, to)
	local floor = groundAt(Vector3.new(to.X, feetOf(e), to.Z), 4, 10) or feetOf(e)
	local target = Vector3.new(to.X, floor + e.def.size.Y / 2 + HIP, to.Z)
	send(e, "enemyBlink", { from = e.root.Position, to = target, color = e.def.color })
	task.delay(0.35, function()
		if not e.dead then
			e.model:PivotTo(CFrame.new(target) * e.root.CFrame.Rotation)
		end
	end)
end

-- The nearest hurt ally (below 70 % health; never a boss or the dummy) within range, or nil.
function ctx.wounded(e, range)
	local best, bestDistance = nil, range
	for _, other in ipairs(enemies) do
		if other ~= e and other.ownerId == e.ownerId and not other.dead and not other.def.dummy and not other.def.boss
			and other.hp < other.maxHp * 0.7 then
			local d = (other.root.Position - e.root.Position).Magnitude
			if d < bestDistance then
				best, bestDistance = other, d
			end
		end
	end
	return best
end

-- A beam of spores from e to the ally, and `share` of the ally's health back after `delay`.
function ctx.heal(e, ally, share, delay)
	send(e, "enemyHeal", { from = e.root.Position, model = ally.model, delay = delay })
	task.delay(delay, function()
		if e.dead or ally.dead or calm(e) then
			return
		end
		ally.hp = math.min(ally.maxHp, ally.hp + ally.maxHp * share)
		showHealth(ally)
	end)
end

-- Calls `count` enemies of `kind` in a ring round e; they count as its minions (not in the mission's tally). An owned
-- enemy's minions are its owner's, as strong as it, and never take their owner past EnemyService.ownedCap.
function ctx.summon(e, kind, count, ring)
	for _ = 1, count do
		if e.ownerId and EnemyService.ownedCount(e.ownerId) >= EnemyService.ownedCap then
			break
		end
		local angle = math.random() * math.pi * 2
		local pos = e.root.Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * ring
		local minion = EnemyService.spawn(kind, pos, { minion = true, summoner = e, aggro = 60, ownerId = e.ownerId, strength = e.strength })
		if minion then
			e.minions += 1
			send(minion, "enemySummon", { pos = minion.root.Position, color = minion.def.color })
		end
	end
end

-- A spore cloud: the circle warns for `delay`, then a cloud hangs there for `seconds`, hurting who stands in it every
-- 0.5 s and slowing them for a second after each tick (Spore Stalker, Behemoth).
function ctx.cloud(pos, radius, delay, seconds, tick, source)
	local at = floorPoint(pos)
	send(source, "telegraph", { pos = at, radius = radius, delay = delay, kind = "cloud" })
	task.delay(delay, function()
		if calm(source) or (source and source.dead) then
			return
		end
		send(source, "hazard", { pos = at, radius = radius, seconds = seconds, kind = "spores" })
		for _ = 1, math.floor(seconds / 0.5) do
			task.wait(0.5)
			if calm(source) then
				return
			end
			local list = playersIn(at, radius, source and source.ownerId)
			hurt(list, tick, source)
			EnemyService.slowPlayers(list, 1)
		end
	end)
end

ctx.slow = function(list, seconds)
	EnemyService.slowPlayers(list, seconds)
end

local brains = Brains(ctx)

-- The Crystalline Spore Behemoth's awakening (wiki/entities/crystalline-spore-behemoth.md). With the cinematic (the
-- gate sealed behind a player): it rises from its crouch over def.awaken seconds, its eyes and heart lighting, roars,
-- raises its fists and slams the arena; it takes no damage and does nothing else meanwhile, and the clients get the
-- world's effects at the moments the pose reaches them ("awaken" events). Without (hit in its sleep): a short roar.
function EnemyService.wake(e, cinematic)
	if not e.dormant or e.dead then
		return
	end
	e.dormant = false
	e.model:SetAttribute("Dormant", nil)
	local now = os.clock()
	local here = e.root.Position
	if cinematic and e.def.awaken then
		local seconds = e.def.awaken
		action(e, "Awaken", seconds)
		e.busyUntil = now + seconds + 0.3
		e.immuneUntil = now + seconds
		e.nextAttack = now + seconds + 1
		for _, beat in { { 0.8, "ignite" }, { 3.0, "roar" }, { 3.3, "spikes" }, { 5.8, "slam" } } do
			task.delay(beat[1], function()
				if not e.dead then
					send(e, "awaken", { step = beat[2], pos = e.root.Position, model = e.model })
				end
			end)
		end
	else
		-- a short roar in its own colour (def.roarColor); woken by the cinematic, it holds still until the camera is
		-- back with the player
		action(e, "Roar", 1.4)
		e.busyUntil = now + (cinematic and 3.4 or 1.6)
		e.nextAttack = now + (cinematic and 4 or 2.2)
		send(e, "awaken", { step = "roar", pos = here, model = e.model, color = e.def.roarColor })
	end
end

-- Wakes every sleeping boss nobody owns with its cinematic: MissionService calls it as the camera reaches the boss.
function EnemyService.awaken()
	for _, e in ipairs(enemies) do
		if e.dormant and not e.ownerId then
			EnemyService.wake(e, true)
		end
	end
end

-- Predictable three-step cycle: slam around itself, crystal rain on players, summon slimes.
local function bossAttack(e, targets, now)
	e.phase = e.phase % 3 + 1
	local here = e.root.Position
	if e.phase == 1 or (e.phase == 3 and e.minions >= 4) then
		action(e, "Slam", 1.2)
		EnemyService.telegraph(here, 16, 1.2, 30, e)
		e.busyUntil = now + 1.4
	elseif e.phase == 2 then
		action(e, "Rain", 1)
		for _, target in ipairs(targets) do
			EnemyService.telegraph(target.pos, 7, 1, 22, e)
			for _ = 1, 2 do
				local scatter = Vector3.new(math.random(-14, 14), 0, math.random(-14, 14))
				EnemyService.telegraph(target.pos + scatter, 6, 1.3, 22, e)
			end
		end
		e.busyUntil = now + 0.6
	else
		action(e, "Summon", 0)
		for _ = 1, 2 do
			if e.ownerId and EnemyService.ownedCount(e.ownerId) >= EnemyService.ownedCap then
				break -- a tower boss's summons never take its owner past the cap
			end
			local angle = math.random() * math.pi * 2
			if EnemyService.spawn("GreenSlime", here + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 11,
				{ minion = true, summoner = e, aggro = 60, ownerId = e.ownerId, strength = e.strength }) then
				e.minions += 1
			end
		end
		e.busyUntil = now + 1
	end
	e.nextAttack = now + e.def.attackCd
end

local function updateDummy(e, now)
	local stats = e.stats
	local idle = now - stats.lastT
	if idle <= 6 then
		local dps = stats.total / math.max(1, stats.lastT - stats.startT)
		e.label.Text = string.format("Last hit: %d\nDPS: %.1f\nTotal: %d", stats.last, dps, stats.total)
		e.labelIdle = false
	elseif not e.labelIdle then
		e.label.Text = "TRAINING DUMMY\nHit me to measure damage"
		e.labelIdle = true
	end
end

local function step()
	local now = os.clock()
	local players = livePlayers()
	local dots = {} -- burn ticks this step, batched per element and per player who set them into one Fx event

	for i = #enemies, 1, -1 do
		local e = enemies[i]
		local def = e.def

		for _, kind in { "burn", "poison" } do
			local dot = e[kind]
			if dot then
				-- ticks keep a 0.5 s schedule (a step only catches them up, every 0.15 s), the one due as it ends included
				if now >= dot.nextTick then
					dot.nextTick += 0.5
					local pos = e.root.Position
					local dmg = EnemyService.damage(e, dot.dps * 0.5, dot.elementId, dot.player)
					local key = dot.elementId .. "|" .. (dot.player and dot.player.UserId or 0) .. "|" .. tostring(e.ownerId)
					local batch = dots[key]
					if not batch then
						batch = { element = dot.elementId, player = dot.player, ownerId = e.ownerId, hits = {} }
						dots[key] = batch
					end
					table.insert(batch.hits, { model = (not e.dead) and e.model or nil, pos = pos, dmg = dmg })
				end
				if now >= dot.untilT then
					e[kind] = nil
				end
			end
			if e.dead then
				break
			end
		end
		if e.dead then
			continue
		end

		local active = {
			burn = e.burn ~= nil, slow = now < e.chillUntil, stun = now < e.stunUntil, crack = now < e.crackUntil,
			soak = now < e.soakUntil, poison = e.poison ~= nil, daze = now < e.dazeUntil,
		}
		for name, flag in { Cracked = active.crack, Soaked = active.soak, Poisoned = active.poison, Dazed = active.daze } do
			e.model:SetAttribute(name, flag)
		end
		for kind, flag in active do
			for _, pe in e.emitters[kind] do
				pe.Enabled = flag
			end
		end

		if def.dummy then
			updateDummy(e, now)
			continue
		end

		local hum = e.hum
		if calm(e) or e.dormant then
			hum:Move(Vector3.zero)
			continue -- mission complete: enemies stand down and cannot hurt players; a sleeping boss waits
		end
		if now < e.knockUntil then
			continue -- being pushed back: no steering, no attacking
		end
		if now < e.stunUntil or now < e.busyUntil then
			hum:Move(Vector3.zero)
			continue
		end
		if e.pullTo and now < e.pullUntil then
			moveToward(e, e.pullTo, PULL_SPEED, now) -- swept by a vortex: no attacking
			continue
		end

		-- target the nearest player standing inside this enemy's territory
		local target, best = nil, math.huge
		local inTerritory = {}
		for _, p in ipairs(players) do
			if not mine(e, p.player) then
				continue -- an owned enemy sees its owner alone
			end
			local fromHome = flat(p.pos - e.home).Magnitude
			local provoked = e.provoked == p.player and now < e.provokedUntil and fromHome <= e.aggro * 2.5
			if fromHome <= e.aggro or provoked then
				table.insert(inTerritory, p)
				local dist = flat(p.pos - e.root.Position).Magnitude
				if dist < best then
					target, best = p, dist
				end
			end
		end

		local speed = def.speed * (now < e.slowUntil and e.slowFactor or 1)
		if target and (e.spotted ~= target.player or now >= (e.alarmedAt or 0) + ALARM_EVERY) then
			alarm(e, target.player, now) -- it has just spotted this player, or still fights them: it calls the others
		end
		e.spotted = target and target.player
		if not target then
			(def.brain and safeMove or moveToward)(e, e.home, def.speed, now)
		elseif def.brain then
			brains[def.brain](e, target, best, inTerritory, now, speed)
		elseif def.boss then
			if now >= e.nextAttack and now >= e.dazeUntil then
				hum:Move(Vector3.zero)
				bossAttack(e, inTerritory, now)
			elseif best > def.attackRange then
				moveToward(e, target.pos, speed, now)
			else
				hum:Move(Vector3.zero)
			end
		elseif best <= def.attackRange then
			hum:Move(Vector3.zero)
			if now >= e.nextAttack and now >= e.dazeUntil then
				e.nextAttack = now + def.attackCd
				if def.slam then
					action(e, "Slam", def.slam.windup)
					EnemyService.telegraph(e.root.Position, def.slam.radius, def.slam.windup, def.slam.damage, e)
					e.busyUntil = now + def.slam.windup + 0.4
				else
					action(e, "Bump", 0)
					target.hum:TakeDamage(def.damage * e.strength * EnemyService.defense(target.player, def.element))
				end
			end
		else
			moveToward(e, target.pos, speed, now)
		end
	end

	for _, batch in pairs(dots) do
		-- everyone sees the enemy flash; only the player who set the burn sees its numbers (the client checks `player`)
		local who = batch.player and batch.player.Parent and batch.player or nil
		send({ ownerId = batch.ownerId }, "hits", { element = batch.element, dot = true, hits = batch.hits, player = who })
	end

	-- Frost Slime aura: slow players standing near one; spore clouds and roots slow the same way (Spored)
	for _, p in ipairs(players) do
		local chilled = false
		for _, e in ipairs(enemies) do
			if e.def.aura and mine(e, p.player) and flat(p.pos - e.root.Position).Magnitude <= e.def.aura then
				chilled = true
				break
			end
		end
		local spored = not peaceful and now < (sporedUntil[p.player] or 0)
		if p.player:GetAttribute("Chilled") ~= chilled or (p.player:GetAttribute("Spored") == true) ~= spored then
			p.player:SetAttribute("Chilled", chilled)
			p.player:SetAttribute("Spored", spored or nil)
			p.hum.WalkSpeed = (chilled or spored) and Config.SlowedWalkSpeed or Config.WalkSpeed
		end
	end
end

function EnemyService.start()
	if not storage:FindFirstChild("EnemyModels") then
		require(storage.ForestEnemyLibrary).install()
	end
	task.spawn(function()
		while true do
			task.wait(STEP)
			local ok, err = pcall(step)
			if not ok then
				warn("[Spellsmith] enemy step failed:", err)
			end
		end
	end)
end

return EnemyService
