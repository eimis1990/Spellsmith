-- Spellsmith client entry point: input, local prediction, and wiring between the controllers.
-- The client never decides damage, unlocks, mana or cooldowns; it predicts them for feel and the server corrects.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Remotes = Shared:WaitForChild("Remotes")
local Config = require(Shared:WaitForChild("Config"))
local Defs = require(Shared:WaitForChild("SpellDefinitions"))
local Factory = require(Shared:WaitForChild("SpellFactory"))
local CastZones = require(Shared:WaitForChild("CastZones"))
local UI = require(script:WaitForChild("UIKit"))
local Effects = require(script:WaitForChild("SpellEffectsController"))
local CameraFX = require(script:WaitForChild("CameraFX"))
local HUD = require(script:WaitForChild("HUDController"))
CameraFX.onCinematic = function(on) -- an ultimate's cinematic plays without the HUD over it
	HUD.setVisible(not on)
end
local Book = require(script:WaitForChild("SpellbookController"))
local Market = require(script:WaitForChild("MarketController"))
local SpellMarket = require(script:WaitForChild("SpellMarketController"))
local Aim = require(script:WaitForChild("AimIndicator"))
local Music = require(script:WaitForChild("MusicController"))
local Portal = require(script:WaitForChild("PortalEffects"))
local Guide = require(script:WaitForChild("GuideArrows"))
local Mission = require(script:WaitForChild("MissionController"))
local Reveal = require(script:WaitForChild("ItemReveal"))
local Gestures = require(script:WaitForChild("CastGestures"))
local Teleport = require(script:WaitForChild("Teleport"))
local ShieldEffects = require(script:WaitForChild("ShieldEffects"))
local Tutorial = require(script:WaitForChild("Tutorial"))
local Rewards = require(script:WaitForChild("Rewards"))
local Arena = require(script:WaitForChild("ArenaController"))
local CoinStore = require(script:WaitForChild("CoinStore"))
local Lock = require(script:WaitForChild("TargetLock"))
local Capes = require(script:WaitForChild("Capes"))
local Levitation = require(script:WaitForChild("Levitation"))
-- the meta game of 2026-12-14: the Shop, the cape viewer, stats, rebirth, daily rewards, codes, the HUD's new buttons
local WindowKit = require(script:WaitForChild("WindowKit"))
local Shop = require(script:WaitForChild("Shop"))
local CapeViewer = require(script:WaitForChild("CapeViewer"))
local StatsWindow = require(script:WaitForChild("StatsWindow"))
local WizardWindow = require(script:WaitForChild("WizardWindow")) -- the Wizard Gear window (since 2026-12-16)
local GearInfo = require(script:WaitForChild("GearInfo"))
local EnchantAura = require(script:WaitForChild("EnchantAura")) -- every enchanted wand's, staff's and cape's aura (since 2026-12-16)
local RebirthWindow = require(script:WaitForChild("RebirthWindow"))
local DailyWindow = require(script:WaitForChild("DailyWindow"))
local CodesWindow = require(script:WaitForChild("CodesWindow"))
local MetaHUD = require(script:WaitForChild("MetaHUD"))
local NamePlates = require(script:WaitForChild("NamePlates"))
local ShopDisplays = require(script:WaitForChild("ShopDisplays"))
local TowerController = require(script:WaitForChild("TowerController"))
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local enemies = workspace:WaitForChild("Enemies")

local state = {
	unlocked = {},
	defeats = 0,
	level = 1,
	xp = 0,
	xpNeed = Config.xpNeeded(1),
	coins = 0,
	owned = {}, -- [item id] = { spells = { config or false, ... } }: every wand and staff bought
	carried = {}, -- ids of the items taken along
	active = 1, -- index in carried of the item in hand
	carry = 1, -- how many items may be carried at this level
	tutorial = "stage1", -- "stage1", "rune", "forge" or "done" (Tutorial.luau; until 2026-12-15 "wand", "rune", "forge", "train", "portal")
	tower = { best = 0 }, -- the endless tower: the highest stage cleared, and Stage 1's rune ("owed" or "taken")
	missions = {}, -- [mission id as text] = times cleared
	hints = {}, -- [hint id] = true: the contextual introductions already had (Tutorial.luau)
	item = nil, -- the Config.Equipment entry in hand; nil until the first wand is bought
	spells = {}, -- the spells stored in the item in hand: saved configs, false = empty slot
	readySpells = {}, -- ids of the ready spells owned (the State's "spells")
	forged = {}, -- saved custom forged spell recipes shown in the Spellbook's Spells tab
	newRune = nil, -- the rune bought last in this session: the tutorial's forge step starts from it
	built = {}, -- SpellFactory results per slot
	slot = 1,
	cooldownEnd = {}, -- per slot of the item in hand; each carried item keeps its own
	cooldownLen = {},
	manaBase = Config.MaxMana,
	manaT = os.clock(),
	-- since 2026-12-14 (the server's snapshot): rebirths, stats (Stats.luau), passes, potions, bundles, the daily reward,
	-- quests and gifts; snapT is when the snapshot came, for the clocks that run from it
	rebirths = 0,
	stats = nil,
	passes = {},
	boosts = { coins = 0, xp = 0 },
	bundles = {},
	snapT = os.clock(),
}
-- A potion's seconds left, counted down from the snapshot.
function state.boostLeft(kind)
	return math.max(0, (state.boosts[kind] or 0) - (os.clock() - state.snapT))
end
local timers = {} -- [item id] = { ends = {}, lens = {} }

-- the cast input held, and where it aims: the locked target first (TargetLock.luau), else "cursor" (a key: 1-4 or F,
-- at the point under the mouse) or "assist" (a hotbar slot pressed, or touch's Cast button: the aim assist). holdInput
-- is what holds it, whose release alone stops it: a KeyCode, "mouse" or a touch's InputObject.
local holding, aimMode, holdInput = false, "cursor", nil
local synced = false -- the server's first snapshot of this player's progress has arrived
local lastWarn, dashReady, swapReady = 0, 0, 0
local NO_WAND = "Buy your first wand at Wands & Staffs"

local function shopOpen() -- Wands & Staffs, the Spells Market, the Coin Shop or a meta window (the Shop, a viewer...)
	return Market.isOpen() or SpellMarket.isOpen() or CoinStore.isOpen() or WindowKit.anyOpen()
end

-- Mana from the server's stats (level, rebirths and the item in hand: Stats.luau), the item's alone until they come.
local function maxMana()
	return if state.stats then state.stats.mana else Config.MaxMana + (state.item and state.item.mana or 0)
end

local function mana()
	local regen = if state.stats then state.stats.regen else Config.ManaRegen
	return math.min(maxMana(), state.manaBase + regen * (os.clock() - state.manaT))
end

local function rebuild()
	table.clear(state.built)
	for i, config in ipairs(state.spells) do
		state.built[i] = (config and Factory.isValid(config)) and Factory.build(config) or nil
	end
end

-- Points the state at the item in hand: its spells, its slots' cooldowns.
local function applyGear()
	local id = state.carried[state.active]
	local record = id and state.owned[id]
	state.item = record and Config.item(id) or nil
	state.spells = state.item and record.spells or {}
	local t = timers[id or ""] or { ends = {}, lens = {} }
	timers[id or ""] = t
	state.cooldownEnd, state.cooldownLen = t.ends, t.lens
	rebuild()
	if not state.built[state.slot] then
		state.slot = 1
	end
end

local function parts()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return char, hum, root
	end
	return nil, nil, nil
end

---------------------------------------------------------------- aiming

-- The cursor only ever hits enemies or the ground, so tree trunks and canopies never pull the aim point
-- up into the trees (spells still stop on trunks on the server).
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Include
aimParams.FilterDescendantsInstances = { enemies, workspace:WaitForChild("Map"):WaitForChild("Ground") }

local function enemyOf(instance) -- the enemy model a part belongs to, or nil
	while instance and instance.Parent ~= enemies do
		instance = instance.Parent
	end
	return instance
end

-- In the Battle Arena the other wizards there are targets too (wiki/concepts/battle-arena.md): their characters.
local function opponents()
	local list = {}
	if player:GetAttribute("Arena") then
		for _, p in ipairs(Players:GetPlayers()) do
			local hum = p ~= player and p:GetAttribute("Arena") and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 and p.Character.PrimaryPart then
				table.insert(list, p.Character)
			end
		end
	end
	return list
end
local ground = workspace.Map.Ground

-- Desktop: aim at the enemy or ground spot under the cursor. Also returns the enemy model under it, if any.
local function mouseAim()
	local camera = workspace.CurrentCamera
	local mouse = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local rivals = opponents()
	if #rivals > 0 then -- the cursor can rest on another wizard
		table.insert(rivals, enemies)
		table.insert(rivals, ground)
		aimParams.FilterDescendantsInstances = rivals
	elseif #aimParams.FilterDescendantsInstances ~= 2 then
		aimParams.FilterDescendantsInstances = { enemies, ground }
	end
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, aimParams)
	if hit then
		local model = enemyOf(hit.Instance)
		if not model then
			model = hit.Instance:FindFirstAncestorOfClass("Model")
			model = model and Players:GetPlayerFromCharacter(model) and model or nil
		end
		return hit.Position, model
	end
	if ray.Direction.Y < -0.01 then
		return ray.Origin + ray.Direction * (-ray.Origin.Y / ray.Direction.Y) -- ground plane
	end
	return ray.Origin + ray.Direction * 200
end

-- Touch: aim along the camera, snapping to the enemy closest to that line. Also returns that enemy's model.
local function assistAim(root)
	local look = workspace.CurrentCamera.CFrame.LookVector
	local forward = Vector3.new(look.X, 0, look.Z)
	forward = forward.Magnitude > 0.01 and forward.Unit or root.CFrame.LookVector
	local best, bestModel, bestScore = nil, nil, 0.8 -- cos of roughly 37 degrees
	local candidates = enemies:GetChildren()
	for _, rival in ipairs(opponents()) do
		table.insert(candidates, rival)
	end
	for _, model in ipairs(candidates) do
		local part = model:IsA("Model") and model.PrimaryPart
		if part then
			local offset = Vector3.new(part.Position.X - root.Position.X, 0, part.Position.Z - root.Position.Z)
			local dist = offset.Magnitude
			if dist > 0.5 and dist < 75 then
				local score = offset.Unit:Dot(forward) - dist / 400
				if score > bestScore then
					best, bestModel, bestScore = part.Position, model, score
				end
			end
		end
	end
	return best or (root.Position + forward * 40), bestModel
end

-- Where a cast goes: the locked target; else the aim assist (a hotbar slot or touch's Cast button), or the point under
-- the cursor (a key). Also returns the enemy's model or the wizard's character the aim rests on, if any: the server
-- sends a bolt or a beam to the middle of its body (since 2026-12-14), wherever it stands or floats.
local function aimPoint(root)
	local locked = Lock.get()
	if locked and locked.PrimaryPart then
		return locked.PrimaryPart.Position, locked
	end
	if aimMode == "assist" then
		return assistAim(root)
	end
	return mouseAim()
end

---------------------------------------------------------------- actions

local function tryCast()
	local slot = state.slot
	local spell = state.built[slot]
	local now = os.clock()
	local char, _, root = parts()
	if not state.item then -- no wand yet: say so where a cast would otherwise work
		if root and CastZones.canCast(root.Position) and now - lastWarn > 1.5 then
			lastWarn = now
			HUD.toast(NO_WAND, UI.Theme.Gold)
			Effects.ui("deny")
		end
		return
	end
	if not char or not spell or now < (state.cooldownEnd[slot] or 0) then
		return
	end
	if not CastZones.canCast(root.Position) then
		if now - lastWarn > 1.5 then
			lastWarn = now
			HUD.toast(CastZones.refusal(root.Position), UI.Theme.Muted) -- the lobby, or the arena's safe zone
			Effects.ui("deny")
		end
		return
	end
	if player:GetAttribute("Dazed") then -- a Light spell's daze in the Battle Arena
		if now - lastWarn > 1 then
			lastWarn = now
			HUD.toast("Dazed! You cannot cast for a moment", UI.Theme.Gold)
			Effects.ui("deny")
		end
		return
	end
	if player:GetAttribute("Stunned") then -- a stun in the Battle Arena: no casting, teleport or levitation while it lasts
		if now - lastWarn > 1 then
			lastWarn = now
			HUD.toast("Stunned!", UI.Theme.Gold)
			Effects.ui("deny")
		end
		return
	end
	local current = mana()
	if current < spell.mana then
		if now - lastWarn > 1 then
			lastWarn = now
			HUD.toast("Not enough mana", UI.Theme.Mana)
			Effects.ui("deny")
		end
		return
	end

	local aim, model = aimPoint(root)
	state.manaBase = current - spell.mana
	state.manaT = now
	local cooldown = Config.cooldown(spell, state.item)
	state.cooldownEnd[slot] = now + cooldown
	state.cooldownLen[slot] = cooldown
	Remotes.Cast:FireServer(slot, aim, model)
	Tutorial.on("cast")

	-- instant local feedback; the spell itself appears when the server confirms
	local dir = Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z)
	if dir.Magnitude > 0.5 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	end
	Effects.castFeedback(char, spell.ElementId, spell.BehaviorId, spell.tier)
	Aim.cast(spell, root, aim)
end

-- Quick cast (since 2026-12-16, wiki/concepts/combat-and-controls.md): a slot's key or its hotbar button casts that
-- spell at once, held it keeps casting, and the slot cast last stays lit (F and touch's Cast button cast it again). An
-- empty slot opens the Spellbook to forge something for it; a wand has no fourth slot. `by` is what holds the cast.
local function castSlot(index, mode, by)
	if index > #state.spells then
		return
	end
	if not state.built[index] then
		Book.open(index)
		return
	end
	if state.slot ~= index then
		state.slot = index
		HUD.refresh()
	end
	holding, aimMode, holdInput = true, mode, by
	tryCast()
end

-- Whether an input's end lets go of the cast its start holds.
local function releases(input)
	if holdInput == nil then
		return false
	elseif holdInput == "mouse" then
		return input.UserInputType == Enum.UserInputType.MouseButton1
	elseif typeof(holdInput) == "EnumItem" then
		return input.KeyCode == holdInput
	end
	return input == holdInput
end

-- Takes the next carried wand or staff in hand. Predicted here; the server's next snapshot confirms it.
local function swap()
	local now = os.clock()
	if #state.carried < 2 or now < swapReady or Book.isOpen() or shopOpen() then
		return
	end
	swapReady = now + Config.SwapCooldown
	state.active = state.active % #state.carried + 1
	applyGear()
	HUD.refresh()
	Remotes.Gear:FireServer("swap")
	HUD.toast(state.item.name .. " in hand", UI.Theme.Gold)
	Effects.ui("swap")
	Tutorial.on("swap")
end

-- The teleport (Q or the round button; the dash until 2026-12-11): rise, vanish, reappear ahead (Teleport.luau).
local function dash()
	local now = os.clock()
	local char, hum, root = parts()
	if not root or now < dashReady or hum.Health <= 0 then
		return
	end
	if player:GetAttribute("Stunned") then -- a stun in the Battle Arena holds the wizard where they are
		if now - lastWarn > 1 then
			lastWarn = now
			HUD.toast("Stunned!", UI.Theme.Gold)
			Effects.ui("deny")
		end
		return
	end
	Levitation.stop() -- a teleport ends a levitation: it moves the character its own way
	if Teleport.go(char, hum, root, Gestures, Effects) then
		-- in the Battle Arena the teleport recharges more slowly: there it is an escape from other wizards
		local cooldown = Config.teleportCooldown(player:GetAttribute("Arena") == true)
		dashReady = now + cooldown
		HUD.dashUsed(cooldown)
		Tutorial.on("teleport")
	else
		HUD.toast("No room to teleport", UI.Theme.Muted)
	end
end

-- The shield (G, F until 2026-12-12, or the blue round button): asks the server, which raises it if its cooldown has run out; the bubble
-- shows when the server's ShieldUntil attribute arrives (ShieldEffects.luau).
local shieldReady = 0
local function shield()
	local now = os.clock()
	local _, hum = parts()
	if not hum or now < shieldReady then
		return
	end
	shieldReady = now + Config.ShieldCooldown
	Remotes.Shield:FireServer()
	HUD.shieldUsed(Config.ShieldCooldown)
	Tutorial.on("shield")
end

local function nearDummy() -- within Test Spell's reach of a training dummy (one in each training ground)
	local _, _, root = parts()
	if not root then
		return false
	end
	for _, dummy in enemies:GetChildren() do
		local part = dummy.Name == "Training Dummy" and dummy.PrimaryPart
		if part and (part.Position - root.Position).Magnitude <= Config.TestRange then
			return true
		end
	end
	return false
end

---------------------------------------------------------------- controllers

local ctx = {
	state = state,
	enemies = enemies,
	mana = mana,
	maxMana = maxMana,
	-- a hotbar slot pressed (mouse or touch) casts its spell at the locked target or the aim assist, and held keeps
	-- casting until that press ends (released in InputEnded below)
	slotDown = function(index, input)
		if shopOpen() or Mission.busy() or Reveal.active() then
			return
		end
		castSlot(index, "assist", if input.UserInputType == Enum.UserInputType.MouseButton1 then "mouse" else input)
	end,
	swap = swap,
	-- "buy" or "equip" at the merchant; the DEV buttons in Studio; the Wizard Gear window's "carry" sends the slot as
	-- `extra` (until 2026-12-16 the third value was dropped here, so Equip in the window did nothing)
	gear = function(action, id, extra)
		Remotes.Gear:FireServer(action, id, extra)
	end,
	market = function(action, a, b) -- the Spells Market: "buy" (kind, id), "equip" (ready spell id, slot); DEV buttons
		Remotes.Market:FireServer(action, a, b)
	end,
	dash = dash,
	shield = shield,
	nearDummy = nearDummy,
	canCast = function() -- false in the lobby outside the training ground (CastZones)
		local _, _, root = parts()
		return root == nil or CastZones.canCast(root.Position)
	end,
	toast = function(text, color)
		HUD.toast(text, color)
	end,
	click = function()
		Effects.ui("click")
	end,
	toggleSpellbook = function()
		Book.toggle()
	end,
	openSpellbook = function(runeId)
		Book.open(nil, runeId)
	end,
	forgeChanged = function(open)
		HUD.setForgeMode(open)
	end,
	setHolding = function(on, useAssist) -- touch's Cast button: the slot lit, again and again while held
		holding = on
		aimMode = if useAssist then "assist" else "cursor"
		holdInput = nil
		if on then
			tryCast()
		end
	end,
	saveSpell = function(slot, config) -- Create & Equip; a ready spell goes in through the Spells Market's equip
		state.spells[slot] = config
		if not config.SpellId then
			local exists = false
			for _, f in ipairs(state.forged) do
				if f.ElementId == config.ElementId and f.BehaviorId == config.BehaviorId and f.ModifierId == config.ModifierId then
					exists = true
					break
				end
			end
			if not exists then
				table.insert(state.forged, 1, { ElementId = config.ElementId, BehaviorId = config.BehaviorId, ModifierId = config.ModifierId })
			end
		end
		rebuild()
		state.slot = slot
		HUD.refresh()
		if config.SpellId then
			Remotes.Market:FireServer("equip", config.SpellId, slot)
		else
			Remotes.SaveSpell:FireServer(slot, config)
		end
		HUD.toast(state.built[slot].name .. " equipped in slot " .. slot, UI.Theme.Gold)
		Effects.ui("equip")
	end,
	testSpell = function(config)
		Remotes.TestSpell:FireServer(config)
		local char = parts()
		if char then
			local spell = Factory.build(config) -- a ready spell names no runes itself
			Effects.castFeedback(char, spell.ElementId, spell.BehaviorId, spell.tier)
		end
	end,
	devUnlockAll = function()
		Remotes.DevUnlockAll:FireServer()
	end,
	openCoinStore = function() -- the "+" on a purse, or a shop's "Need N more coins" (CoinStore.luau)
		CoinStore.open()
	end,
	-- the meta game (since 2026-12-14)
	meta = function(action, a, b) -- the Meta remote: "rebirth", "daily", "gift", "quest", "code", "cape", "devBuy"
		Remotes.Meta:FireServer(action, a, b)
	end,
	openShop = function(tab)
		Shop.open(tab)
	end,
	openRebirth = function()
		RebirthWindow.open()
	end,
	openStats = function() -- the Wizard Gear window's Stats tab (a window of its own until 2026-12-16)
		Tutorial.on("gear")
		WizardWindow.open("Stats")
	end,
	openGear = function(tab, slot) -- the Wizard Gear window: "Gear", "Enchant" (on a slot key) or "Stats"
		Tutorial.on("gear") -- the first enchantment's pointer at the Gear button is taken up
		WizardWindow.open(tab, slot)
	end,
	gearReady = function() -- an enchantment can be paid for: the Gear button's dot
		return state.tutorial == "done" and GearInfo.anyReady(state)
	end,
	openDaily = function(tab)
		DailyWindow.open(tab)
	end,
	openCodes = function()
		CodesWindow.open()
	end,
	view = function(capeId) -- the cape viewer, from a stand in the Cape Hall
		CapeViewer.open(capeId)
	end,
	displayModel = function(capeId)
		return Capes.displayModel(capeId)
	end,
	questReady = function()
		return DailyWindow.questReady()
	end,
	giftReady = function()
		return DailyWindow.giftReady()
	end,
	menuBox = function()
		return HUD.menuBox()
	end,
	setMenuTop = function(x, y) -- MetaHUD's layout: where the HUD's Runes popover and notification go
		HUD.setMenuTop(x, y)
	end,
	toggleRunes = function()
		HUD.toggleRunes()
	end,
	toggleGoals = function()
		HUD.toggleGoals()
	end,
	reveal = function(entry)
		Reveal.show(entry)
	end,
	-- the mission trip (MissionController)
	enterMission = function(missionId)
		Remotes.Mission:FireServer("enter", missionId)
	end,
	leaveMission = function()
		Remotes.Mission:FireServer("leave")
	end,
	-- the Battle Arena (ArenaController, and its row in Mission Select)
	enterArena = function()
		Remotes.Mission:FireServer("arena")
	end,
	leaveArena = function()
		Remotes.Mission:FireServer("leaveArena")
	end,
	setArenaBar = function(frame)
		HUD.setArenaBar(frame)
	end,
	setHud = function(visible)
		HUD.setVisible(visible)
	end,
	interrupt = function() -- a loading screen is about to cover the game
		holding = false
		Lock.set(nil)
		if Book.isOpen() then
			Book.close()
		end
	end,
	synced = function()
		return synced
	end,
	sound = function(name)
		Effects.ui(name)
	end,
}

HUD.init(ctx)
-- every button clicks (ButtonSounds.luau); a button marked Silent does not
require(script:WaitForChild("ButtonSounds")).start(function()
	Effects.ui("click")
end)
require(script:WaitForChild("AdminMenu"))(player, Remotes, Config) -- in Studio, and for Config.Admins on live servers
Book.init(ctx)
Market.init(ctx, function()
	holding = false
	if Book.isOpen() then Book.close() end
end)
SpellMarket.init(ctx)
Mission.init(ctx)
Arena.init(ctx)
-- the rewards' celebrations, and the tutorial's pointers, places and contextual introductions
Rewards.init({
	wallet = HUD.wallet,
	bump = HUD.bumpWallet,
	sound = function(name, pitch, volume)
		Effects.sound(name, nil, pitch, volume)
	end,
	soundAt = function(name, pos, pitch, volume)
		Effects.sound(name, pos, pitch, volume)
	end,
})
Tutorial.init({
	state = state,
	target = function(name) -- the menu's buttons are MetaHUD's
		if name == "spellbook" then
			return MetaHUD.target("Spellbook")
		elseif name == "gear" then -- on phones the Gear button is in the Menu
			return MetaHUD.target("Gear") or MetaHUD.target("Menu")
		end
		return HUD.target(name)
	end,
	bookOpen = Book.isOpen,
	bookTargets = Book.guideTargets,
	marketOpen = Market.isOpen,
	marketBuy = Market.buyTarget,
	spellMarketOpen = SpellMarket.isOpen,
	spellMarketBuy = SpellMarket.buyTarget,
	busy = function() -- a loading screen, cinematic, selector, completion view or item reveal has the screen
		return Mission.busy() or Reveal.active()
	end,
	canCast = ctx.canCast,
	arrows = Guide.show,
	seen = function(id) -- saved, so each contextual introduction comes once
		Remotes.Mission:FireServer("hint", id)
	end,
	notify = HUD.notifyNews,
	bossGate = Mission.bossGate,
	sound = Effects.ui,
	menuRow = HUD.menuRow,
	gearReady = function()
		return GearInfo.anyReady(state)
	end,
})
Book.setGuideHook(Tutorial.on)
CoinStore.init({
	state = state,
	toast = HUD.toast,
	sound = Effects.ui,
	holdCoins = HUD.holdCoins,
	reveal = Reveal.show,
	fly = Rewards.fly,
	studioPack = function(id) -- Studio only, for a pack with no product yet (Main refuses it elsewhere)
		Remotes.Gear:FireServer("devPack", id)
	end,
	shopPurse = function() -- bought coins fly to the Shop's purse while its window is open
		return Shop.purse()
	end,
})
task.spawn(Mission.arrive) -- the loading screen covers the game while it loads
require(script:WaitForChild("MissionLook")).init()
ShieldEffects.start(Effects.sound)
-- the wizard capes: their bones on every wearer and in the Cape Hall (Capes.luau), and levitation (Levitation.luau)
Capes.start({
	state = function()
		return state
	end,
	view = function(id) -- E at a stand opens the cape viewer
		CapeViewer.open(id)
	end,
})
-- the meta game's windows and buttons (since 2026-12-14)
Shop.init(ctx)
CapeViewer.init(ctx)
StatsWindow.init(ctx)
WizardWindow.init(ctx)
RebirthWindow.init(ctx)
DailyWindow.init(ctx)
CodesWindow.init(ctx)
MetaHUD.build(ctx)
HUD.onLayout = MetaHUD.layout
HUD.onVisible = MetaHUD.setVisible
HUD.onForge = MetaHUD.setForge
NamePlates.start()
ShopDisplays.start(ctx) -- the Cape Hall's floating shop displays and the Rebirth Altar's sigil
task.spawn(function() -- every second: the potions' clocks and the next gift's countdown on the HUD
	while true do
		task.wait(1)
		MetaHUD.tick()
	end
end)
Levitation.start({
	gestures = Gestures,
	sound = Effects.sound,
	toast = HUD.toast,
	busy = function() -- a loading screen, cinematic or item reveal has the screen
		return Mission.busy() or Reveal.active()
	end,
})
Music.init(function()
	local _, _, root = parts()
	return root
end)
TowerController.start({ enemies = enemies, state = state, sound = Effects.sound, toast = HUD.toast }) -- before anything walks the enemies: other wizards' go first
Lock.init({
	enemies = enemies,
	rivals = opponents, -- the other wizards in the Battle Arena
	root = function()
		local _, _, root = parts()
		return root
	end,
})
Aim.init({
	state = state,
	root = function()
		local _, _, root = parts()
		return root
	end,
	aim = function(root) -- what the indicator shows: the locked target; else the assist on touch screens, the cursor elsewhere
		local locked = Lock.get()
		if locked then
			return locked.PrimaryPart.Position, locked
		end
		if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
			return assistAim(root)
		end
		return mouseAim()
	end,
	forgeOpen = function()
		return Book.isOpen() or shopOpen() or Mission.busy() or Reveal.active()
	end,
})

---------------------------------------------------------------- server events

Remotes.State.OnClientEvent:Connect(function(snapshot)
	local before = state.carried[state.active]
	local capeBefore = state.cape
	for _, field in ipairs({ "unlocked", "defeats", "level", "xp", "xpNeed", "coins", "owned", "carried", "active", "carry", "tutorial", "tower", "forged", "guideM1", "hints", "missions", "capes", "cape",
		"rebirths", "rebirthLevel", "stats", "bonusLines", "passes", "boosts", "bundles", "daily", "quests", "gifts", "premium", "inGroup",
		"essence", "enchant" }) do
		state[field] = snapshot[field]
	end
	state.snapT = os.clock()
	state.passes = state.passes or {}
	state.boosts = state.boosts or { coins = 0, xp = 0 }
	state.bundles = state.bundles or {}
	state.rebirths = state.rebirths or 0
	state.forged = state.forged or {}
	state.hints = state.hints or {}
	state.missions = state.missions or {} -- [mission id as text] = times cleared (the goals panel, the tutorial)
	state.tower = state.tower or { best = 0 }
	state.essence = state.essence or 0
	state.enchant = state.enchant or { w = { 0, 0, 0 }, cape = 0 }
	state.readySpells = snapshot.spells -- not state.spells: that is the slots of the item in hand
	applyGear()
	if synced and state.item and state.carried[state.active] ~= before then
		Effects.ui("swap") -- a new item in hand (a swap was already heard when it was predicted)
	end
	synced = true
	HUD.refresh()
	Book.refresh()
	Market.refresh()
	SpellMarket.refresh()
	CoinStore.refresh()
	Capes.refresh() -- the hall's labels: bought, affordable, in reach of the level
	Guide.set(state.tutorial)
	-- the meta windows and buttons
	Shop.refresh()
	CapeViewer.refresh()
	WizardWindow.refresh()
	if synced and (state.carried[state.active] ~= before or state.cape ~= capeBefore) then
		WizardWindow.looksChanged() -- the wizard's copy in the window follows a new item in hand or cape
	end
	RebirthWindow.refresh()
	DailyWindow.refresh()
	MetaHUD.refresh()
	MetaHUD.layout()
	ShopDisplays.refresh()
	TowerController.refresh() -- the gates' colours and Stage 1's runes follow the best stage
	Mission.refreshEssence() -- the mission bar's essence counter
end)

-- Once a visit, after the loading screen: today's daily reward when it waits, and a minute later, for a wizard without
-- the Starter Pack, a word about it. Both wait until the tutorial is done and the player is out of the tower (since
-- 2026-12-15: no window opens by itself over a new player's first minutes, or over a fight).
local function free()
	return synced and not Mission.busy() and not Reveal.active() and state.tutorial == "done" and player:GetAttribute("TowerStage") == nil
end
task.spawn(function()
	repeat
		task.wait(1)
	until free()
	task.wait(2.5)
	if free() and state.daily and not state.daily.claimed and not shopOpen() then
		DailyWindow.open("Login")
	end
	task.wait(75)
	repeat
		task.wait(1)
	until free()
	if not table.find(state.bundles or {}, "Starter") then
		HUD.notifyNews({ header = "STARTER PACK  ·  80% OFF", name = "3,000 coins, a cape & potions",
			blurb = "Only once per wizard. Open the Shop to see it!" })
	end
end)

Remotes.Fx.OnClientEvent:Connect(function(kind, data)
	if type(data) ~= "table" then
		return
	end
	if kind == "notice" then -- a short message from the server, such as the portal refusing a player without a wand
		HUD.toast(tostring(data.text), UI.Theme.Gold)
		Effects.ui(if data.sound == "equip" then "equip" else "deny") -- "equip" for good news, such as an admin's gift
	elseif kind == "levelUp" then
		HUD.notifyLevel(data.level, data.carry, data.from)
		Effects.ui("levelup")
		HUD.flashXp() -- the bars flash; no burst in the middle of the screen (since 2026-12-15)
		if data.rebirth then -- the level the next rebirth needs
			HUD.notifyNews({ header = "REBIRTH READY", name = "You can be reborn!", blurb = "Open Rebirth for permanent bonuses." })
		end
	elseif kind == "coins" then -- an enemy fell: its coins and XP pop there, its coins spill and fly to the purse
		Rewards.earned({ coins = data.amount, xp = data.xp, pos = data.pos })
	elseif kind == "jackpot" then -- a tower stage's first clear: the biggest shower of coins (Rewards.luau)
		Rewards.earned({ coins = data.amount, xp = data.xp, pos = data.pos, big = true })
	elseif kind == "essence" then -- essence earned (the tower since 2026-12-16, missions since 2026-12-17): { amount, pos,
		-- total }; the crystals fly to the tower bar's counter, or the mission bar's
		if type(data.total) == "number" then
			state.essence = data.total
		end
		Rewards.essence(data, TowerController.essenceTarget() or Mission.essenceTarget())
		TowerController.refreshEssence()
		Mission.refreshEssence()
	elseif kind == "enchanted" then -- an enchantment went through: { slot, level, grade } (the Wizard Gear window's forge)
		WizardWindow.enchanted(data) -- its banner names a new look: no toast over it
	elseif kind == "reward" then -- a training hit in the tutorial: { coins, xp, pos }
		Rewards.earned(data)
		Effects.ui("coin")
	elseif kind == "cape" then -- a cape put on or taken off at the podium: { id, on, first } (Capes.luau)
		-- from the Wizard Gear window (since 2026-12-16) the window shows the change itself: no toast over it
		local quiet = WizardWindow.isOpen() and not data.first
		Capes.onFx(data, { reveal = Reveal.show, toast = if quiet then function() end else HUD.toast, sound = Effects.ui })
	elseif kind == "purchased" then -- something bought with Robux and saved: a coin pack { pack, coins }, else a pass,
		-- potion or bundle (Shop.luau)
		if data.pack then
			CoinStore.purchased(data)
		else
			Shop.purchased(data)
			if data.coins and data.coins > 0 then
				Rewards.fly(data.coins, { count = 20 })
			end
		end
	elseif kind == "reborn" then -- a rebirth went through: { rebirths }
		RebirthWindow.celebrate(data.rebirths)
	elseif kind == "claimed" then -- a daily reward, gift, quest or the quests' bonus was paid: { what, coins, xp, boost }
		if (data.coins or 0) > 0 then
			Rewards.fly(data.coins, { count = math.clamp(math.floor(data.coins / 60), 8, 24) })
		end
		local what = if data.what == "daily" then "Daily reward" elseif data.what == "gift" then "Gift"
			elseif data.what == "questBonus" then "Quest bonus" else "Quest reward"
		local parts = {}
		if (data.coins or 0) > 0 then table.insert(parts, "+" .. UI.number(data.coins) .. " coins") end
		if (data.xp or 0) > 0 then table.insert(parts, "+" .. UI.number(data.xp) .. " XP") end
		if data.boost then table.insert(parts, string.format("2x %s for %d min", if data.boost == "xp" then "XP" else "coins", data.minutes or 0)) end
		HUD.toast(what .. ": " .. table.concat(parts, "  ·  "), UI.Theme.GoldLight)
		Effects.ui("unlock")
	elseif kind == "quest" then -- a daily quest moved: { index, progress, goal, done }
		local q = state.quests and state.quests.list and state.quests.list[data.index]
		if q then
			local was = q.progress >= q.goal
			q.progress = data.progress
			if data.done and not was then
				HUD.toast("Quest complete! Claim it in Daily › Quests", UI.Theme.GoldLight)
				Effects.ui("unlock")
			end
			DailyWindow.refresh()
			MetaHUD.refresh()
		end
	elseif kind == "codeResult" then
		CodesWindow.result(data)
	elseif kind == "announce" then -- a line for the whole server: a rebirth, a top cape bought
		MetaHUD.announce(tostring(data.text))
	elseif kind == "bought" then
		local item = Config.item(data.id)
		if item then
			Reveal.show({
				heading = string.upper(item.kind) .. " ACQUIRED",
				name = item.name,
				detail = string.format("Holds %d spells  ·  Spell damage ×%.2f", item.slots, item.damage),
				model = Market.displayModel(item),
			})
		end
	elseif kind == "learned" then -- a rune or a ready spell bought in the Spells Market: { kind = "Element"|"Behavior"|"Modifier"|"Spell", id }
		if data.kind == "Spell" and Defs.Spells[data.id] then
			local spell = Factory.build({ SpellId = data.id })
			Reveal.showImage({ title = "SPELL LEARNED", name = spell.name, line = spell.description, spell = spell })
		elseif Defs[tostring(data.kind) .. "s"] and Defs[data.kind .. "s"][data.id] then
			local def = Defs[data.kind .. "s"][data.id]
			Reveal.showImage({ title = "RUNE LEARNED", name = def.name, line = def.blurb, rune = def })
			state.newRune = def.id
			task.spawn(function() -- then "NEW RUNE LEARNED" with Open Spellbook, once the reveal is put away
				repeat
					task.wait(0.1)
				until not Reveal.active()
				HUD.notifyUnlock(def.id)
			end)
		end
	elseif Mission.handle(kind, data) then
		return -- the trip into a mission or back, and the completion view
	elseif Arena.handle(kind, data) then
		return -- the Battle Arena's kill feed, and pushes and pulls on this player's character
	else
		Effects.handle(kind, data)
	end
end)

local function syncMana()
	local value, stamp = player:GetAttribute("Mana"), player:GetAttribute("ManaT")
	if value and stamp then
		state.manaBase = value
		state.manaT = os.clock() - math.max(0, workspace:GetServerTimeNow() - stamp)
	end
end
player:GetAttributeChangedSignal("ManaT"):Connect(syncMana)
syncMana()

local function onCharacter(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	local last = hum.Health
	hum.HealthChanged:Connect(function(health)
		if health < last - 0.5 then
			HUD.hurt()
			Effects.shake(0.35)
			Effects.ui("hurt")
		end
		last = health
	end)
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

---------------------------------------------------------------- input

local slotKeys = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4 }
local touches = {} -- [touch InputObject] = { at, t }: touches in the world, to tell a tap from a drag

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or shopOpen() or Mission.busy() or Reveal.active() then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 and not ctx.canCast() then
		-- in the lobby (no casting there): a click on a cape floating in the Cape Hall opens its viewer
		local cape = Capes.pick(UserInputService:GetMouseLocation())
		if cape then
			CapeViewer.open(cape)
			return
		end
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		-- a click picks the target (TargetLock.luau): on an enemy it locks onto it, anywhere else it lets the lock go. It
		-- casts nothing since 2026-12-16 (quick cast: the spells' keys and slots do)
		Lock.set(Lock.pick(UserInputService:GetMouseLocation(), 10))
	elseif input.UserInputType == Enum.UserInputType.Touch then
		touches[input] = { at = input.Position, t = os.clock() } -- a tap in the world, if it ends soon and barely moves
	elseif slotKeys[input.KeyCode] then
		if Book.isOpen() then
			Book.setTarget(slotKeys[input.KeyCode]) -- in the forge the number keys pick where Create & Equip saves
		else
			castSlot(slotKeys[input.KeyCode], "cursor", input.KeyCode) -- at the locked target, else under the cursor
		end
	elseif input.KeyCode == Enum.KeyCode.Q then
		dash()
	elseif input.KeyCode == Enum.KeyCode.F then -- the slot lit (cast last) again, at the locked target or the cursor
		holding, aimMode, holdInput = true, "cursor", Enum.KeyCode.F
		tryCast()
	elseif input.KeyCode == Enum.KeyCode.G then
		shield()
	elseif input.KeyCode == Enum.KeyCode.R then
		swap()
	elseif input.KeyCode == Enum.KeyCode.B then
		Book.toggle()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if releases(input) then -- the key, the slot's press or the mouse that holds the cast
		holding, holdInput = false, nil
	end
	if input.UserInputType == Enum.UserInputType.Touch and touches[input] then
		-- touch: a tap (under 0.4 s, moved under 12 px) on an enemy locks onto it; a tap elsewhere changes nothing, so the
		-- thumbstick and the camera never let a lock go by accident
		local touch = touches[input]
		touches[input] = nil
		if os.clock() - touch.t < 0.4 and (input.Position - touch.at).Magnitude < 12 then
			local inset = GuiService:GetGuiInset() -- a touch's Position leaves out the top bar; the pick wants the screen's
			local cape = not ctx.canCast() and Capes.pick(Vector2.new(input.Position.X, input.Position.Y) + inset)
			if cape then -- a tap on a cape in the hall opens its viewer
				CapeViewer.open(cape)
				return
			end
			local picked = Lock.pick(Vector2.new(input.Position.X, input.Position.Y) + inset, 36)
			if picked then -- locked onto; it casts nothing since 2026-12-16 (the slots and the Cast button do)
				Lock.set(picked)
			end
		end
	end
end)

Portal.start() -- the lobby portal turns, glows and sparkles (its own frame loop, only near the gate)
EnchantAura.start() -- draws every player's enchanted items' auras (its own frame loop, only near the camera)

-- While a beam of this player's fires, their aim goes to the server every Config.AimRate seconds (the Aim remote), and
-- the beam swings after it (SpellService.aim).
local aimSent = 0
local function steerBeam()
	local now = os.clock()
	if now - aimSent < Config.AimRate or not Effects.beaming() then
		return
	end
	aimSent = now
	local _, _, root = parts()
	local remote = Remotes:FindFirstChild("Aim")
	if root and remote then
		remote:FireServer(aimPoint(root))
	end
end

-- One frame loop for everything visual; holding the cast input re-casts as soon as the cooldown ends.
RunService.RenderStepped:Connect(function(dt)
	if holding then
		tryCast()
	end
	steerBeam()
	Effects.update(dt)
	HUD.update(dt)
	Arena.update(dt)
	HUD.shieldLeft(ShieldEffects.left(), Config.ShieldDuration)
	Lock.update(dt)
	Aim.update(dt)
	Music.update(dt)
	Guide.update()
end)

-- Our own hotbar and health bar replace the defaults (the backpack would also steal the 1-3 keys).
task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

Remotes.Ready:FireServer()
