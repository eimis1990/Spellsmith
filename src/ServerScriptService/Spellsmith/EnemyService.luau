-- Enemy state, AI, damage and status effects. Combat + status logic live here because
-- they only ever act on enemy records (ponytail: split out a CombatService when players can be spell targets).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fx = ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Remotes"):WaitForChild("Fx")
local HUDArt = require(ReplicatedStorage.Spellsmith:WaitForChild("HUDArt"))
local Defs = require(ReplicatedStorage.Spellsmith:WaitForChild("SpellDefinitions"))
local storage = game:GetService("ServerStorage"):WaitForChild("Spellsmith")
local Kit = require(storage:WaitForChild("Kit"))

local EnemyService = {}
local enemies = {} -- alive enemy records
EnemyService.list = enemies
EnemyService.onDefeat = nil -- function(player, enemy), for every player who damaged an enemy that fell; set by Main
EnemyService.onDeath = nil -- function(enemy), once for every enemy that falls; set by Main
-- The share of a hit that reaches a player (their wand or staff's defense); Main points it at Progression.
EnemyService.defense = function(_player)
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

-- Keep the physical footprint independent of the animated silhouette.
local function collider(model, root, cf, size)
	return add(model, root, cf, {Name = "Collider", Size = size, Transparency = 1, CanCollide = true})
end

local function buildEnemy(model, root, def, kind)
	local library = storage:FindFirstChild("EnemyModels")
	assert(library and library:FindFirstChild(kind), "Install Forest Path rigs with studio/build_enemies.luau")
	local rig = library[kind]:Clone()
	rig.Name = "Art"
	local floor = -def.size.Y / 2 - HIP - rig:GetAttribute("MeshBottom")
	rig:PivotTo(CFrame.new(0, floor, 0))
	local mount = Instance.new("WeldConstraint")
	mount.Part0, mount.Part1, mount.Parent = root, rig.PrimaryPart, root
	rig.PrimaryPart.Anchored = false
	rig.Parent = model
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("EnemyKind", kind)
	model:SetAttribute("ArtTop", floor + rig:GetAttribute("MeshBottom") + rig:GetAttribute("MeshHeight"))
	if def.hop then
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
-- also untouched by its status effect (EnemyService.applyStatus), and its plate says what it resists.
local Types = {
	GreenSlime = {
		-- gentle on purpose: a brand-new player standing still should survive well past the first kills
		name = "Green Slime", hp = 35, speed = 7, damage = 3, attackRange = 5.5, attackCd = 1.5,
		aggro = 26, xp = 10, coins = 4, radius = 1.8, hop = true, -- short aggro keeps the spawn pad, forge and dummy safe
		resist = { Lightning = 0.5 }, -- wet jelly: the shock runs through it into the ground
		size = Vector3.new(3.2, 2.4, 3.2), color = Color3.fromRGB(95, 210, 90), build = buildEnemy,
	},
	FrostSlime = {
		name = "Frost Slime", hp = 90, speed = 9, damage = 8, attackRange = 6, attackCd = 1.2,
		aggro = 30, xp = 20, coins = 8, radius = 2.2, hop = true,
		aura = 12, -- players inside this radius are slowed
		resist = { Frost = 0.25 }, -- it is ice
		size = Vector3.new(4, 3, 4), color = Color3.fromRGB(120, 200, 255), build = buildEnemy,
	},
	Golem = {
		name = "Armored Golem", hp = 200, speed = 6.5, attackRange = 8, attackCd = 2.8,
		aggro = 32, xp = 45, coins = 20, radius = 3.2,
		pullable = false, ccMult = 0.5,
		resist = { Fire = 0.5 }, -- stone and plate do not burn
		slam = { radius = 10, windup = 0.9, damage = 28 },
		size = Vector3.new(5, 8, 3.5), color = Color3.fromRGB(125, 128, 140), build = buildEnemy,
	},
	Guardian = {
		name = "Crystal Guardian", boss = true, hp = 1000, speed = 5, attackRange = 9, attackCd = 3.2,
		aggro = 44, xp = 200, coins = 100, radius = 5,
		pullable = false, ccMult = 0.25,
		resist = { Frost = 0.5 }, -- crystal is as cold and hard as ice already
		size = Vector3.new(9, 14, 9), color = Color3.fromRGB(170, 90, 255), build = buildEnemy,
	},
	Dummy = {
		name = "Training Dummy", dummy = true, hp = math.huge, radius = 1.8, pullable = false,
		size = Vector3.new(3, 6, 2), color = Color3.fromRGB(210, 180, 120), build = buildDummy,
	},
}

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

-- Name plate and health bar over an enemy, styled like the HUD (raw/2026-12-07-gui-concept-hud.webp):
-- a dark name pill over a rounded bar with the hit points written on it, and under the bar what the enemy
-- resists, in that element's colour.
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

local function healthBar(root, def)
	local resists, resistColor = resistance(def)
	local grow = resists and 1.36 or 1 -- the line under the bar makes the plate that much taller
	local height = (def.boss and 2.4 or 1.7) * grow
	local gui = ui("BillboardGui", {
		Name = "HealthBar",
		-- in studs: scales with the enemy and with distance, like the world
		Size = UDim2.fromScale(def.boss and def.size.X * 1.1 or math.max(5, def.size.X * 1.6), height),
		-- the plate grows upwards: its lower edge stays where it was
		StudsOffset = Vector3.new(0, root.Parent:GetAttribute("ArtTop") + (def.boss and 2.2 or 1.6) + (height - height / grow) / 2, 0),
		MaxDistance = 110,
		LightInfluence = 0,
	}, nil)
	local plate = ui("TextLabel", {
		Name = "Name", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.8, 0.46 / grow),
		BackgroundColor3 = Color3.fromRGB(30, 22, 48), BackgroundTransparency = 0.08, BorderSizePixel = 0,
		FontFace = HEAVY, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = def.name,
	}, gui)
	ui("UICorner", { CornerRadius = UDim.new(1, 0) }, plate)
	ui("UIPadding", { PaddingTop = UDim.new(0.14, 0), PaddingBottom = UDim.new(0.12, 0), PaddingLeft = UDim.new(0.08, 0), PaddingRight = UDim.new(0.08, 0) }, plate)
	ui("UIStroke", { Color = Color3.fromRGB(150, 120, 210), Transparency = 0.55, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, plate)

	local back = ui("Frame", { Name = "Bar", Position = UDim2.fromScale(0, 0.54 / grow), Size = UDim2.fromScale(1, 0.44 / grow), BackgroundColor3 = Color3.fromRGB(26, 14, 30), BorderSizePixel = 0 }, gui)
	ui("UICorner", { CornerRadius = UDim.new(1, 0) }, back)
	ui("UIStroke", { Color = INK, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, back)
	local fill = ui("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, back)
	ui("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local top, mid, bottom
	if def.boss then
		top, mid, bottom = Color3.fromRGB(236, 180, 255), Color3.fromRGB(200, 90, 255), Color3.fromRGB(120, 40, 190)
	else
		top, mid, bottom = Color3.fromRGB(255, 130, 130), Color3.fromRGB(235, 64, 72), Color3.fromRGB(168, 28, 40)
	end
	ui("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(0.45, mid), ColorSequenceKeypoint.new(1, bottom) }) }, fill)
	local text = ui("TextLabel", {
		Name = "HP", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, FontFace = HEAVY, TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1), Text = def.hp .. " / " .. def.hp, ZIndex = 2,
	}, back)
	ui("UIPadding", { PaddingTop = UDim.new(0.1, 0), PaddingBottom = UDim.new(0.08, 0) }, text)
	ui("UIStroke", { Color = INK, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, text)
	if resists then
		local line = ui("TextLabel", {
			Name = "Resists", Position = UDim2.fromScale(0, 0.76), Size = UDim2.fromScale(1, 0.24), BackgroundTransparency = 1,
			FontFace = HEAVY, TextScaled = true, TextColor3 = resistColor, Text = resists,
		}, gui)
		ui("UIStroke", { Color = INK, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, line)
		root.Parent:SetAttribute("Resists", resists) -- the HUD's boss bar shows it too
	end
	gui.Parent = root
	return fill, text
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
		hum.JumpPower = def.hop and 24 or 0
		hum.AutoJumpEnabled = false
		hum.RequiresNeck = false
		hum.BreakJointsOnDeath = false
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.Parent = model
	end

	local e = {
		typeId = typeId,
		def = def,
		model = model,
		root = root,
		hum = hum,
		hp = def.hp,
		home = Vector3.new(position.X, 0, position.Z),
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
		e.fill, e.hpText = healthBar(root, def)
		model:SetAttribute("HP", def.hp)
		model:SetAttribute("MaxHP", def.hp)
	end

	model:PivotTo(CFrame.new(position.X, def.size.Y / 2 + HIP, position.Z) * CFrame.Angles(0, e.yaw, 0))
	model.Parent = folder
	if hum then
		root:SetNetworkOwner(nil) -- server-owned so clients cannot move enemies
	end
	table.insert(enemies, e)
	return e
end

---------------------------------------------------------------- combat

local function kill(e)
	e.dead = true
	local index = table.find(enemies, e)
	if index then
		table.remove(enemies, index)
	end
	Fx:FireAllClients("death", { pos = e.root.Position, color = e.def.color, size = e.def.radius, boss = e.def.boss })
	if EnemyService.onDefeat then
		-- progression is awarded once to every player who damaged this enemy
		for player in pairs(e.contributors) do
			if player.Parent then
				EnemyService.onDefeat(player, e)
			end
		end
	end
	if EnemyService.onDeath then
		EnemyService.onDeath(e)
	end
	if e.summoner then
		e.summoner.minions -= 1
	end
	e.model:Destroy() -- for good: a mission's enemies spawn once for a run (MissionService)
end

local function showHealth(e)
	e.fill.Size = UDim2.fromScale(math.clamp(e.hp / e.def.hp, 0, 1), 1)
	e.hpText.Text = math.max(0, math.ceil(e.hp)) .. " / " .. e.def.hp
	e.model:SetAttribute("HP", math.max(0, e.hp))
end

local peaceful = false -- true after a mission's boss falls: remaining enemies stand down and deal no damage

-- Removes every enemy but the training dummy, without rewards: the end of a mission run.
function EnemyService.clear()
	peaceful = false
	for i = #enemies, 1, -1 do
		local e = enemies[i]
		if not e.def.dummy then
			e.dead = true
			table.remove(enemies, i)
			e.model:Destroy()
		end
	end
end

-- Immediately dissolves every boss-summoned minion with a visual puff (no rewards) when the boss falls.
function EnemyService.banishMinions()
	for i = #enemies, 1, -1 do
		local e = enemies[i]
		if e.minion then
			e.dead = true
			local pos = e.root and e.root.Position
			table.remove(enemies, i)
			if pos then
				Fx:FireAllClients("death", { pos = pos, color = e.def.color, size = e.def.size.Y, boss = false })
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
		if e.def.boss then
			e.hp = e.def.hp
			showHealth(e)
		end
	end
end

-- Returns damage dealt and whether it was resisted. The amount always comes from server-side spell stats.
function EnemyService.damage(e, amount, elementId, player)
	if e.dead then
		return 0, false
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

	if player then
		e.contributors[player] = true
		-- being hit provokes the enemy, so sniping from outside its territory still starts a fight
		e.provoked = player
		e.provokedUntil = os.clock() + 6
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

-- Enemies whose body overlaps the circle, nearest first. ponytail: 2D test, assumes a flat arena.
function EnemyService.inRadius(pos, radius, cap, exclude)
	local found = {}
	for _, e in ipairs(enemies) do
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

-- Shows a ground indicator on every client, then damages players still inside after `delay`.
function EnemyService.telegraph(pos, radius, delay, damage, source)
	pos = Vector3.new(pos.X, 0, pos.Z)
	Fx:FireAllClients("telegraph", { pos = pos, radius = radius, delay = delay })
	task.delay(delay, function()
		if peaceful or (source and source.dead) then
			return
		end
		for _, player in ipairs(Players:GetPlayers()) do
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if hum and root and hum.Health > 0 and not player:GetAttribute("GuideHold") and flat(root.Position - pos).Magnitude <= radius then
				hum:TakeDamage(damage * EnemyService.defense(player))
			end
		end
	end)
end

---------------------------------------------------------------- AI

-- The players enemies may notice and attack: alive, and not held by Mission 1's first-run guide (GuideHold, set by
-- ProgressionService while the guide waits for the player to press a button).
local function livePlayers()
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 and not player:GetAttribute("GuideHold") then
			table.insert(list, { player = player, hum = hum, pos = root.Position })
		end
	end
	return list
end

local function moveToward(e, target, speed, now)
	local offset = flat(target - e.root.Position)
	if offset.Magnitude < 1.5 then
		e.hum:Move(Vector3.zero)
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
			local angle = math.random() * math.pi * 2
			EnemyService.spawn("GreenSlime", here + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 11, { minion = true, summoner = e, aggro = 60 })
			e.minions += 1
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
					local key = dot.elementId .. "|" .. (dot.player and dot.player.UserId or 0)
					local batch = dots[key]
					if not batch then
						batch = { element = dot.elementId, player = dot.player, hits = {} }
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
		if peaceful then
			hum:Move(Vector3.zero)
			continue -- mission complete: enemies stand down and cannot hurt players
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
		if not target then
			moveToward(e, e.home, def.speed, now)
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
					target.hum:TakeDamage(def.damage * EnemyService.defense(target.player))
				end
			end
		else
			moveToward(e, target.pos, speed, now)
		end
	end

	for _, batch in pairs(dots) do
		-- everyone sees the enemy flash; only the player who set the burn sees its numbers (the client checks `player`)
		local who = batch.player and batch.player.Parent and batch.player or nil
		Fx:FireAllClients("hits", { element = batch.element, dot = true, hits = batch.hits, player = who })
	end

	-- Frost Slime aura: slow players standing near one
	for _, p in ipairs(players) do
		local chilled = false
		for _, e in ipairs(enemies) do
			if e.def.aura and flat(p.pos - e.root.Position).Magnitude <= e.def.aura then
				chilled = true
				break
			end
		end
		if p.player:GetAttribute("Chilled") ~= chilled then
			p.player:SetAttribute("Chilled", chilled)
			p.hum.WalkSpeed = chilled and 9 or 16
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
