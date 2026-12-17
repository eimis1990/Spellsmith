-- Player state: the runes and ready spells owned, defeats, XP, coins, the wands and staffs owned and the spells stored
-- in each, mana and cooldowns (wiki/concepts/progression.md, wiki/concepts/equipment.md). Runes, spells, XP, coins and
-- equipment are saved in a DataStore; mana and cooldowns last for the session. The server owns all of it; clients only
-- ever receive snapshots.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local AnalyticsService = game:GetService("AnalyticsService")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Remotes = Shared:WaitForChild("Remotes")
local Config = require(Shared.Config)
local Defs = require(Shared.SpellDefinitions)
local Factory = require(Shared.SpellFactory)
local Stats = require(Shared.Stats)
local TowerStages = require(Shared.TowerStages)

local Progression = {}
local store = {}

Progression.onGear = nil -- set by Main: called with the player when the item in hand changes
Progression.onCape = nil -- set by Main: called with the player when the cape worn may have changed (a reset)
Progression.onEvent = nil -- set by Main (RewardsService.count): called with (player, what, amount) for the daily quests
Progression.onRebirth = nil -- set by Main: called with (player, rebirths) after a rebirth (the announcement)

-- ponytail: plain GetAsync/SetAsync with no session lock. Fine while the game is one place; add a lock (or
-- UpdateAsync with a session id) when missions become places of their own and a teleport can race a save.
local SAVE_EVERY = 120
local saves
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("SpellsmithPlayer_v1")
	end)
	if ok then
		saves = result
	else
		warn("[Spellsmith] no DataStore, progress will not be saved: " .. tostring(result))
	end
end

-- The first wand's spell must be made of the free runes: one that is not would never cast and be dropped on the next load.
assert(Defs.free[Config.Starting[1]] and Defs.free[Config.Starting[2]] and Defs.free[Config.Starting[3]],
	"Config.Starting must name runes in Defs.free")

local function starterSpell()
	return { ElementId = Config.Starting[1], BehaviorId = Config.Starting[2], ModifierId = Config.Starting[3] }
end

-- A slot's spell, rebuilt from the ids of a valid config (Factory.isValid): never keep a client-built or saved table.
local function copy(config)
	if config.SpellId then
		return { SpellId = config.SpellId }
	end
	return { ElementId = config.ElementId, BehaviorId = config.BehaviorId, ModifierId = config.ModifierId }
end

local function list(set)
	local ids = {}
	for id in pairs(set) do
		table.insert(ids, id)
	end
	return ids
end

local MAX_FORGED = 30 -- maximum saved custom spell recipes in the player's Spellbook library

local function rememberForged(data, config)
	if not config or config.SpellId ~= nil or not Factory.isValid(config) or not Progression.owns(data, config) then
		return
	end
	for _, existing in ipairs(data.forged) do
		if existing.ElementId == config.ElementId
			and existing.BehaviorId == config.BehaviorId
			and existing.ModifierId == config.ModifierId then
			return
		end
	end
	table.insert(data.forged, 1, copy(config))
	while #data.forged > MAX_FORGED do
		table.remove(data.forged)
	end
end

-- What a new player has (since 2026-12-15, the new first minute: wiki/concepts/onboarding.md): the free runes, the
-- first wand (Set Spark) in hand with the starter spell, Fireball, in its first slot, and an empty purse: every coin is
-- earned, from Stage 1 of the endless tower on. (Until 2026-12-15 a purse of 250 for buying the first wand and a rune.)
local function fresh()
	local wand = Config.Equipment[1]
	local slots = table.create(wand.slots, false)
	slots[1] = starterSpell()
	return {
		unlocked = table.clone(Defs.free), -- [rune id] = true: Fire, Projectile and None, the rest bought
		spells = {}, -- [ready spell id] = true: bought in the Spells Market
		forged = { starterSpell() }, -- custom forged spell recipes saved in the Spellbook's My Spells tab
		defeats = 0,
		level = 1,
		xp = 0,
		coins = Config.StartCoins,
		owned = { [wand.id] = { spells = slots } }, -- [item id] = { spells = { config or false, ... } }: the spells live in the wand or staff
		carried = { wand.id }, -- ids of the items taken along, at most Config.carryLimit(level)
		active = 1, -- index in carried of the item in hand
		-- the tutorial's step: "stage1" (clear the tower's first stage), "rune" (take one of the three runes its first
		-- clear offers), "forge" (save a spell with it in the Spellbook), "done". Until 2026-12-15: "wand", "rune",
		-- "forge", "train", "portal"
		tutorial = "stage1",
		tower = { best = 0 }, -- the endless tower: the highest stage cleared; rune: Stage 1's rune, "owed" or "taken"
		-- the first minute's funnel (Config.Funnel): on for a player whose first visit came after it; steps: the ones logged
		funnel = { on = true, steps = {} },
		missions = {}, -- [mission id as text] = how many times it was completed
		guideM1 = nil, -- "done" once the player has cleared Mission 1, which ends its first-run guide (Tutorial.luau)
		hints = {}, -- [hint id] = true: the contextual introductions this player has had (Progression.hintSeen)
		receipts = {}, -- the Robux purchase ids already paid, newest last, at most Config.ReceiptsKept (Progression.grantPack)
		capes = {}, -- [cape id] = true: the wizard capes this player has had (bought with coins, or in a bundle)
		cape = nil, -- the cape id worn, or nil (CapeService puts it on the character)
		-- since 2026-12-14 (wiki/concepts/player-stats.md, rebirths.md, shop.md, daily-rewards.md)
		rebirths = 0, -- times reborn (Progression.rebirth)
		boosts = { coins = 0, xp = 0 }, -- potion seconds left, counting down only while the player is in the game
		bundles = {}, -- [bundle id] = true: the bundles bought (each once)
		daily = { day = 0, streak = 0 }, -- the UTC day of the last daily reward claimed, and the streak it made
		quests = { day = 0, list = {}, bonus = false }, -- today's quests: { id, goal, progress, claimed } and the bonus
		codes = {}, -- [CODE] = true: the codes redeemed
		referrals = {}, -- the user ids whose first visit this player's invite brought (paid once each)
		invitedBy = nil, -- the user id whose invite brought this player, once paid
		-- since 2026-12-16 (wiki/concepts/gear-and-enchanting.md): essence, enchanting's currency from the endless tower,
		-- and each gear slot's enchant level: w, the weapon slots (one per carried item, by its place in `carried`), and
		-- the Cape slot. A level stays with its slot whatever goes in.
		essence = 0,
		enchant = { w = { 0, 0, 0 }, cape = 0 },
	}
end

function Progression.get(player)
	return store[player]
end

-- A forged spell needs its three runes; a ready spell must have been bought.
function Progression.owns(data, config)
	if config.SpellId ~= nil then
		return data.spells[config.SpellId] == true
	end
	return data.unlocked[config.ElementId] == true
		and data.unlocked[config.BehaviorId] == true
		and data.unlocked[config.ModifierId] == true
end

-- The item in hand: its Config.Equipment entry and its record with the stored spells. nil, nil without one.
function Progression.item(data)
	local id = data.carried[data.active]
	return Config.item(id), data.owned[id]
end

-- The portal refuses nobody (since 2026-12-15): a player who goes to a mission or the Battle Arena before the tutorial
-- is done has ended it (Progression.portalUsed); Stage 1's rune stays owed. Until then it stayed shut until the first
-- wand was bought, a rune learned, a spell forged and the training dummy hit five times.

-- The session's cooldown ends for an item's slots: each carried item keeps its own.
function Progression.cooldowns(data, id)
	local list = data.cooldowns[id]
	if not list then
		list = {}
		data.cooldowns[id] = list
	end
	return list
end

-- The enchant levels that count now (Stats.luau's profile.enchant): the in-hand weapon slot's and the Cape slot's.
function Progression.enchantNow(data)
	return { weapon = data.enchant.w[data.active] or 0, cape = data.enchant.cape or 0 }
end

function Progression.maxMana(data)
	local item = Progression.item(data)
	local S = Config.Stats
	local enchant = if item then (data.enchant.w[data.active] or 0) * Config.Enchant.weapon.mana else 0
	return math.floor(Config.MaxMana + (item and item.mana or 0) + S.manaPerLevel * (data.level - 1) + S.manaPerRebirth * (data.rebirths or 0) + enchant)
end

-- Mana a second (wiki/concepts/player-stats.md): more with every level.
function Progression.regen(data)
	return Config.ManaRegen + Config.Stats.regenPerLevel * (data.level - 1)
end

-- Mana regenerates lazily: computed from the last change instead of ticking every frame.
function Progression.mana(data, now)
	return math.min(Progression.maxMana(data), data.mana + Progression.regen(data) * (now - data.manaT))
end

---------------------------------------------------------------- stats (Stats.luau), potions, passes

-- Potion seconds left of a kind ("coins" or "xp"), counting down while the player is in the game.
function Progression.boostLeft(data, kind)
	local left = (data.boosts and data.boosts[kind]) or 0
	if data.boostT then
		left -= os.clock() - data.boostT
	end
	return math.max(0, left)
end

-- Brings the potion clocks up to now (before a save or a change).
local function tickBoosts(data)
	if data.boostT then
		for _, kind in { "coins", "xp" } do
			data.boosts[kind] = Progression.boostLeft(data, kind)
		end
	end
	data.boostT = os.clock()
end

-- Adds a potion's seconds of a kind ("coins", "xp" or "both").
function Progression.addBoost(data, kind, seconds)
	tickBoosts(data)
	for _, k in (if kind == "both" then { "coins", "xp" } else { kind }) do
		data.boosts[k] = (data.boosts[k] or 0) + seconds
	end
end

-- What Stats.compute needs to know about this player.
function Progression.profile(player, data)
	local item = Progression.item(data)
	return {
		level = data.level, rebirths = data.rebirths or 0, item = item, cape = Config.cape(data.cape),
		passes = data.passes or {},
		boosts = { coins = Progression.boostLeft(data, "coins") > 0, xp = Progression.boostLeft(data, "xp") > 0 },
		friends = data.friends or 0, premium = data.premium == true, group = data.group == true,
		enchant = Progression.enchantNow(data),
	}
end

function Progression.stats(player, data)
	data = data or store[player]
	return data and Stats.compute(Progression.profile(player, data)) or nil
end

-- The multiplier a cast's damage gets (SpellService): the item's, the cape's, the rebirths' and the in-hand weapon
-- slot's enchantment (Stats.luau works it out the same way).
function Progression.damageMult(data)
	local item = Progression.item(data)
	local cape = Config.cape(data.cape)
	local enchant = if item then (data.enchant.w[data.active] or 0) * Config.Enchant.weapon.damage else 0
	return (item and item.damage or 1) * (1 + (cape and cape.damage or 0) / 100) * (1 + Config.Rebirth.damage * (data.rebirths or 0) / 100)
		* (1 + enchant / 100)
end

function Progression.carryLimit(data)
	return Config.carryLimit(data.level, data.rebirths, data.passes and data.passes.Holster)
end

-- Sets the character's MaxHealth to the player's health stat. A spawn starts full; a higher maximum adds the difference
-- to the current health, a lower one only caps it.
function Progression.applyHealth(player, fresh)
	local data = store[player]
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not (data and hum) or hum.Health <= 0 then
		return
	end
	local stats = Progression.stats(player, data)
	local old = hum.MaxHealth
	if math.abs(old - stats.health) < 0.5 and not fresh then
		return
	end
	hum.MaxHealth = stats.health
	if fresh then
		hum.Health = stats.health
	elseif stats.health > old then
		hum.Health = math.min(stats.health, hum.Health + (stats.health - old))
	end
end

function Progression.syncMana(player, data, now)
	player:SetAttribute("Mana", Progression.mana(data, now))
	player:SetAttribute("ManaT", workspace:GetServerTimeNow())
end

-- Mana given back mid-fight (the Siphon modifier): up to the maximum, and the client hears of it at once.
function Progression.gainMana(player, amount)
	local data = store[player]
	if not data then
		return
	end
	local now = os.clock()
	data.mana = math.min(Progression.maxMana(data), Progression.mana(data, now) + amount)
	data.manaT = now
	Progression.syncMana(player, data, now)
end

-- The share of an enemy's hit, or another player's spell, that reaches this player: the item in hand takes its defense
-- off, the cape worn its resistance to the hit's element (elementId, nil for an attack of no element), and a raised
-- shield (the ShieldUntil attribute, in server time, set by Main.server.luau) takes Config.ShieldReduction off the rest.
-- While they invoke an ultimate (the InvokeUntil attribute, set by SpellService) nothing reaches them.
function Progression.defense(player, elementId)
	local invokeUntil = player:GetAttribute("InvokeUntil")
	if type(invokeUntil) == "number" and workspace:GetServerTimeNow() < invokeUntil then
		return 0
	end
	local data = store[player]
	local item = data and Progression.item(data)
	-- the item's defense and, while a cape is worn, the Cape slot's enchantment (since 2026-12-16)
	local capeEnchant = if data and data.cape then (data.enchant.cape or 0) * Config.Enchant.cape.defense else 0
	local share = 1 - math.min(90, (item and item.defense or 0) + capeEnchant) / 100
	-- the cape worn takes its share off a hit of an element it resists (wiki/entities/wizard-capes.md)
	share *= 1 - Config.capeResist(data and Config.cape(data.cape), elementId)
	local shieldUntil = player:GetAttribute("ShieldUntil")
	if type(shieldUntil) == "number" and workspace:GetServerTimeNow() < shieldUntil then
		share *= 1 - Config.ShieldReduction
	end
	return share
end

function Progression.push(player)
	local data = store[player]
	if not data then
		return
	end
	local profile = Progression.profile(player, data)
	local stats = Stats.compute(profile)
	Remotes.State:FireClient(player, {
		unlocked = data.unlocked,
		spells = list(data.spells), -- the ready spells owned
		forged = data.forged, -- custom forged spell recipes saved in the Spellbook
		defeats = data.defeats,
		level = data.level,
		xp = data.xp,
		xpNeed = Config.xpNeeded(data.level),
		coins = data.coins,
		owned = data.owned,
		carried = data.carried,
		active = data.active,
		carry = Progression.carryLimit(data),
		tutorial = data.tutorial,
		tower = data.tower,
		missions = data.missions,
		guideM1 = data.guideM1,
		hints = data.hints,
		capes = list(data.capes),
		cape = data.cape,
		-- since 2026-12-14
		rebirths = data.rebirths,
		rebirthLevel = Config.rebirthLevel(data.rebirths),
		stats = stats,
		bonusLines = Stats.bonusLines(profile, stats),
		passes = list(data.passes or {}),
		boosts = { coins = Progression.boostLeft(data, "coins"), xp = Progression.boostLeft(data, "xp") },
		bundles = list(data.bundles),
		daily = Progression.dailyView and Progression.dailyView(data) or nil,
		quests = data.quests,
		gifts = Progression.giftView and Progression.giftView(data) or nil,
		premium = data.premium == true,
		inGroup = data.group == true,
		-- since 2026-12-16
		essence = data.essence,
		enchant = data.enchant,
	})
	-- what every client's name plate shows (NamePlates.luau) and the leaderboards read
	player:SetAttribute("Level", data.level)
	player:SetAttribute("Rebirths", data.rebirths)
	player:SetAttribute("Power", stats.power)
	player:SetAttribute("VIP", (data.passes and data.passes.VIP) == true)
	player:SetAttribute("SkyWalker", (data.passes and data.passes.SkyWalker) == true)
	Progression.applyHealth(player)
end

---------------------------------------------------------------- saving

local function key(player)
	return "u_" .. player.UserId
end

-- v = 1 still: spells (a list of ready spell ids) and slots holding { SpellId } are new, and a save without them reads
-- as one that owns no ready spell.
local function pack(data)
	return {
		v = 1, unlocked = list(data.unlocked), spells = list(data.spells), forged = data.forged, defeats = data.defeats, level = data.level,
		xp = data.xp, coins = data.coins, owned = data.owned, carried = data.carried, active = data.active,
		tutorial = data.tutorial, tower = data.tower, missions = data.missions, guideM1 = data.guideM1,
		funnel = { on = data.funnel.on, steps = list(data.funnel.steps) },
		hints = list(data.hints), receipts = data.receipts, capes = list(data.capes), cape = data.cape,
		rebirths = data.rebirths, bundles = list(data.bundles), daily = data.daily, quests = data.quests,
		codes = list(data.codes), referrals = data.referrals, invitedBy = data.invitedBy,
		boosts = { coins = Progression.boostLeft(data, "coins"), xp = Progression.boostLeft(data, "xp") },
		essence = data.essence, enchant = data.enchant,
	}
end

local STEPS = { stage1 = true, rune = true, forge = true, done = true }

-- Copies a saved table into fresh data, keeping only what the game still knows: a rune, ready spell, item or slot
-- that no longer exists is dropped instead of breaking the player. Runes from the old defeat milestones stay owned.
local function restore(data, saved)
	if type(saved) ~= "table" then
		return -- a new player
	end
	for _, id in ipairs(type(saved.unlocked) == "table" and saved.unlocked or {}) do
		if Defs.find(id) then
			data.unlocked[id] = true
		end
	end
	for _, id in ipairs(type(saved.spells) == "table" and saved.spells or {}) do
		if Defs.Spells[id] then
			data.spells[id] = true
		end
	end
	data.defeats = math.max(0, tonumber(saved.defeats) or 0)
	data.level = math.max(1, math.floor(tonumber(saved.level) or 1))
	data.xp = math.max(0, tonumber(saved.xp) or 0)
	data.coins = math.max(0, math.floor(tonumber(saved.coins) or 0))
	for id, record in pairs(type(saved.owned) == "table" and saved.owned or {}) do
		local item = Config.item(id)
		if item and type(record) == "table" then
			local spells = table.create(item.slots, false)
			for i = 1, item.slots do
				local config = type(record.spells) == "table" and record.spells[i]
				if Factory.isValid(config) and Progression.owns(data, config) then -- runes and spells are restored first
					spells[i] = copy(config)
					rememberForged(data, config)
				end
			end
			data.owned[id] = { spells = spells }
		end
	end
	-- Restore saved custom forged spells (oldest last so newest stay on top)
	if type(saved.forged) == "table" then
		for i = #saved.forged, 1, -1 do
			rememberForged(data, saved.forged[i])
		end
	end
	data.rebirths = math.clamp(math.floor(tonumber(saved.rebirths) or 0), 0, Config.Rebirth.max)
	data.carried = {} -- what the save carries (a new player's carry the first wand: fresh)
	for _, id in ipairs(type(saved.carried) == "table" and saved.carried or {}) do
		-- a Holster pass is not known yet while loading (StoreService checks it after): its third item comes back to hand
		-- from the inventory when it is
		if data.owned[id] and not table.find(data.carried, id) and #data.carried < Config.carryLimit(data.level, data.rebirths) then
			table.insert(data.carried, id)
		end
	end
	if #data.carried == 0 then -- owns something but carries nothing: take the best one along
		for _, item in ipairs(Config.Equipment) do
			if data.owned[item.id] then
				data.carried[1] = item.id
			end
		end
	end
	for key, count in pairs(type(saved.missions) == "table" and saved.missions or {}) do
		if Config.Missions[tonumber(key)] then
			data.missions[tostring(key)] = math.max(0, math.floor(tonumber(count) or 0))
		end
	end
	data.active = math.clamp(math.floor(tonumber(saved.active) or 1), 1, math.max(1, #data.carried))
	-- The endless tower (since 2026-12-15): a save without it starts at stage 0. The tutorial: a save from before the
	-- tower is past it (it bought a wand, or never started: then the new first minute starts), and so is a step the game
	-- does not know.
	local tower = type(saved.tower) == "table" and saved.tower or nil
	data.tower = { best = math.max(0, math.floor(tonumber(tower and tower.best) or 0)),
		rune = tower and (tower.rune == "owed" or tower.rune == "taken") and tower.rune or nil }
	if not tower then
		data.tutorial = if saved.tutorial == "wand" then "stage1" else "done"
	else
		data.tutorial = STEPS[saved.tutorial] and saved.tutorial or "done"
	end
	-- a save from before the funnel is a player who was here already: they are not counted
	local funnel = type(saved.funnel) == "table" and saved.funnel or {}
	data.funnel = { on = funnel.on == true, steps = {} }
	for _, step in ipairs(type(funnel.steps) == "table" and funnel.steps or {}) do
		if table.find(Config.Funnel, step) then
			data.funnel.steps[step] = true
		end
	end
	if saved.guideM1 == "done" then
		data.guideM1 = "done"
	end
	for _, id in ipairs(type(saved.hints) == "table" and saved.hints or {}) do
		if Progression.validHint(id) then
			data.hints[id] = true
		end
	end
	for _, id in ipairs(type(saved.receipts) == "table" and saved.receipts or {}) do
		if type(id) == "string" and #id <= 64 then
			table.insert(data.receipts, id)
		end
	end
	while #data.receipts > Config.ReceiptsKept do
		table.remove(data.receipts, 1)
	end
	for _, id in ipairs(type(saved.capes) == "table" and saved.capes or {}) do
		if Config.cape(id) then
			data.capes[id] = true
		end
	end
	if type(saved.cape) == "string" and data.capes[saved.cape] then
		data.cape = saved.cape
	end
	-- since 2026-12-14
	local boosts = type(saved.boosts) == "table" and saved.boosts or {}
	data.boosts = { coins = math.clamp(tonumber(boosts.coins) or 0, 0, 86400 * 30), xp = math.clamp(tonumber(boosts.xp) or 0, 0, 86400 * 30) }
	for _, id in ipairs(type(saved.bundles) == "table" and saved.bundles or {}) do
		if Config.bundle(id) then
			data.bundles[id] = true
		end
	end
	if type(saved.daily) == "table" then
		data.daily = { day = math.max(0, math.floor(tonumber(saved.daily.day) or 0)), streak = math.max(0, math.floor(tonumber(saved.daily.streak) or 0)) }
	end
	if type(saved.quests) == "table" and type(saved.quests.list) == "table" then
		local list = {}
		for _, q in ipairs(saved.quests.list) do
			local def = type(q) == "table" and Progression.questDef and Progression.questDef(q.id)
			if def and #list < Config.QuestsPerDay then
				table.insert(list, { id = q.id, goal = math.max(1, math.floor(tonumber(q.goal) or 1)),
					progress = math.max(0, math.floor(tonumber(q.progress) or 0)), claimed = q.claimed == true })
			end
		end
		data.quests = { day = math.max(0, math.floor(tonumber(saved.quests.day) or 0)), list = list, bonus = saved.quests.bonus == true }
	end
	for _, code in ipairs(type(saved.codes) == "table" and saved.codes or {}) do
		if type(code) == "string" and #code <= 30 then
			data.codes[code] = true
		end
	end
	for _, id in ipairs(type(saved.referrals) == "table" and saved.referrals or {}) do
		if type(id) == "number" and #data.referrals < 200 then
			table.insert(data.referrals, id)
		end
	end
	if type(saved.invitedBy) == "number" then
		data.invitedBy = saved.invitedBy
	end
	-- since 2026-12-16: a save from before has no essence and every slot at +0
	data.essence = math.max(0, math.floor(tonumber(saved.essence) or 0))
	local enchant = type(saved.enchant) == "table" and saved.enchant or {}
	local function level(value)
		return math.clamp(math.floor(tonumber(value) or 0), 0, Config.Enchant.max)
	end
	local w = type(enchant.w) == "table" and enchant.w or {}
	data.enchant = { w = { level(w[1]), level(w[2]), level(w[3]) }, cape = level(enchant.cape) }
end

-- Writes the player's progress if it changed, or `snapshot` (a packed table: a Robux purchase's, Progression.grantPack)
-- now. Returns whether it was written. A test that switches saving off (its first line a return) makes it answer nil.
local function save(player, snapshot)
	local data = store[player]
	-- never write data that was not read first: a failed load must not overwrite real progress with a new player's
	if not (data and data.loaded and (data.dirty or snapshot) and saves) then
		return false
	end
	if not snapshot then
		data.dirty = false
		tickBoosts(data)
	end
	local ok, err = pcall(saves.SetAsync, saves, key(player), snapshot or pack(data))
	if not ok then
		if not snapshot then
			data.dirty = true
		end
		warn("[Spellsmith] save failed for " .. player.Name .. ": " .. tostring(err))
	end
	return ok
end

Progression.save = save -- MissionService saves before it teleports a player to another place

task.spawn(function()
	while true do
		task.wait(SAVE_EVERY)
		local players = {}
		for player in pairs(store) do
			table.insert(players, player)
		end
		for _, player in ipairs(players) do
			local data = store[player]
			if data and (Progression.boostLeft(data, "coins") > 0 or Progression.boostLeft(data, "xp") > 0) then
				data.dirty = true -- a running potion's time left changes by itself
			end
			save(player)
		end
	end
end)

game:BindToClose(function()
	local pending = 0
	for player in pairs(store) do
		pending += 1
		task.spawn(function()
			save(player)
			pending -= 1
		end)
	end
	while pending > 0 do
		task.wait()
	end
end)

---------------------------------------------------------------- players

local function changed(player, data)
	data.dirty = true
	Progression.push(player)
end
Progression.changed = changed

-- Yields while the saved progress loads.
function Progression.add(player)
	local data = fresh()
	local loaded = false
	if saves then
		local ok, saved = pcall(saves.GetAsync, saves, key(player))
		if ok then
			loaded = true
			restore(data, saved)
			data.isNew = saved == nil -- a first visit (an invite pays only this one)
		else
			warn("[Spellsmith] load failed for " .. player.Name .. ", playing without saving: " .. tostring(saved))
		end
	end
	if not player.Parent then
		return -- left while loading
	end
	local now = os.clock()
	data.loaded = loaded
	if not loaded then
		player:SetAttribute("Unsaved", true) -- this session's progress is not saved (devReset with a table sets it too)
	end
	data.dirty = false
	data.cooldowns = {}
	data.swapT = 0
	data.buyT = 0 -- when the last Spells Market purchase went through
	data.boostT = now -- the potion clocks run from here
	data.joinedT = now -- the playtime gifts count from here (RewardsService)
	data.gifts = {} -- [gift index] = true: claimed this visit
	data.passes = data.passes or {} -- [pass id] = true: the game passes owned (StoreService checks them with Roblox)
	data.premium = player.MembershipType == Enum.MembershipType.Premium
	data.mana = Progression.maxMana(data)
	data.manaT = now
	store[player] = data
	Progression.syncMana(player, data, now)
	Progression.push(player) -- the client's Ready may have come before the load finished
	Progression.funnel(player, "joined")
end

-- The names the funnel's steps have on the Creator Hub.
local FUNNEL_NAMES = {
	joined = "Joined", firstCast = "First cast", firstKill = "First kill", stage1 = "Stage 1 cleared", runePicked = "Rune picked",
	spellForged = "Spell forged", stage2 = "Stage 2 cleared", stage5 = "Stage 5 cleared", stage10 = "Stage 10 cleared",
}
-- Logs a step of the first minute's funnel (Config.Funnel) for this player, the first time only, and only for a player
-- the funnel counts. Roblox records it on live servers only (a Studio playtest's call does nothing there); in Studio the
-- client hears it ("funnel": { step, index }) for the checks.
function Progression.funnel(player, step)
	local data = store[player]
	local index = table.find(Config.Funnel, step)
	if not data or not index or not data.funnel.on or data.funnel.steps[step] then
		return
	end
	data.funnel.steps[step] = true
	data.dirty = true
	pcall(AnalyticsService.LogOnboardingFunnelStepEvent, AnalyticsService, player, index, FUNNEL_NAMES[step] or step)
	if RunService:IsStudio() then
		Remotes.Fx:FireClient(player, "funnel", { step = step, index = index })
	end
end

function Progression.remove(player)
	save(player)
	store[player] = nil
end

-- Adds XP, raises the level as often as it reaches, and tells the client about a level gained.
local function gainXp(player, data, amount)
	local carry = Progression.carryLimit(data)
	local level = data.level
	data.xp += amount
	while data.xp >= Config.xpNeeded(data.level) do
		data.xp -= Config.xpNeeded(data.level)
		data.level += 1
	end
	if data.level > level then
		local now = Progression.carryLimit(data)
		-- from: the level before, so the client can name everything the levels passed put on the Spells Market's shelves
		Remotes.Fx:FireClient(player, "levelUp", { level = data.level, from = level, carry = now > carry and now or nil,
			rebirth = Config.rebirthLevel(data.rebirths) == data.level or nil })
	end
end
Progression.gainXp = gainXp

-- Coins and XP earned in play, multiplied by the player's passes, potions, rebirths and friends (Stats.luau); they pop
-- at pos and fly to the purse. Returns the coins and XP paid. The daily quests count the coins.
function Progression.earn(player, coins, xp, pos, kind)
	local data = store[player]
	if not data then
		return 0, 0
	end
	local stats = Progression.stats(player, data)
	coins = math.floor((coins or 0) * stats.coinMult + 0.5)
	xp = math.floor((xp or 0) * stats.xpMult + 0.5)
	if coins > 0 then
		data.coins += coins
		if Progression.onEvent then
			Progression.onEvent(player, "earn", coins)
		end
	end
	if pos and (coins > 0 or xp > 0) then
		Remotes.Fx:FireClient(player, kind or "coins", { amount = coins, xp = xp, pos = pos })
	end
	if xp > 0 then
		gainXp(player, data, xp)
	end
	return coins, xp
end

-- Essence earned (since 2026-12-16, the endless tower: Config.Essence): added, and the crystals pop at pos and fly to the
-- tower bar's counter (the client's "essence" event). Not multiplied by anything: no pass or potion buys it.
function Progression.addEssence(player, amount, pos)
	local data = store[player]
	amount = math.floor(tonumber(amount) or 0)
	if not data or amount <= 0 then
		return
	end
	data.essence += amount
	data.dirty = true
	Remotes.Fx:FireClient(player, "essence", { amount = amount, pos = pos, total = data.essence })
end

-- A stage of the endless tower cleared (TowerService): the first time a stage above the player's best is cleared, it
-- becomes their best and pays its clear reward ({ coins, xp }, popping at pos) and its essence (Config.clearEssence).
-- Stage 1's first clear also brings level 2 (the XP still missing at level 1 is added) and owes the player one of
-- Config.Tower.firstRunes, and the tutorial moves on to taking it. Returns whether it was a first clear.
function Progression.towerClear(player, stage, reward, pos)
	local data = store[player]
	if not data or type(stage) ~= "number" or stage <= data.tower.best then
		return false
	end
	data.tower.best = stage
	Progression.earn(player, reward.coins, reward.xp, pos, "jackpot") -- the client's biggest shower of coins
	Progression.addEssence(player, Config.clearEssence(stage, TowerStages.boss(stage) ~= nil), pos)
	if stage == 1 then
		if data.level == 1 then
			gainXp(player, data, math.max(0, Config.xpNeeded(1) - data.xp))
		end
		if data.tower.rune == nil then
			data.tower.rune = "owed"
		end
		if data.tutorial == "stage1" then
			data.tutorial = "rune"
		end
	end
	Progression.funnel(player, "stage" .. stage) -- stages 1, 2, 5 and 10 are funnel steps (Config.Funnel)
	if Progression.onTowerClear then
		Progression.onTowerClear(player, stage)
	end
	changed(player, data)
	return true
end

-- One of Stage 1's runes taken (TowerService: the player walked into it), while it is owed: owned from now on, the
-- tutorial moves on to forging a spell with it, and the client shows the rune learned. Returns whether it was taken.
function Progression.takeRune(player, id)
	local data = store[player]
	if not data or data.tower.rune ~= "owed" or not table.find(Config.Tower.firstRunes, id) then
		return false
	end
	local def = Defs.find(id)
	if not def then
		return false
	end
	data.unlocked[id] = true
	data.tower.rune = "taken"
	if data.tutorial == "rune" then
		data.tutorial = "forge"
	end
	Remotes.Fx:FireClient(player, "learned", { kind = def.category, id = id }) -- "Element", "Behavior" or "Modifier"
	Progression.funnel(player, "runePicked")
	if Progression.onRuneTaken then
		Progression.onRuneTaken(player, id)
	end
	changed(player, data)
	return true
end

-- Called once per contributing player when an enemy dies.
function Progression.onDefeat(player, enemy)
	local data = store[player]
	if not data then
		return
	end
	data.defeats += 1
	-- the numbers pop where it fell, and the coins fly to the purse (multiplied: Progression.earn); a tower enemy pays
	-- as much more as it was stronger (its strength: TowerStages.strength)
	local strength = enemy.strength or 1
	Progression.earn(player, (enemy.def.coins or 0) * strength, (enemy.def.xp or 0) * strength, enemy.root.Position)
	-- every enemy pays essence too, a summons none (since 2026-12-16 in the tower; since 2026-12-17 in missions as well:
	-- Config.Essence)
	if not enemy.minion and not enemy.def.dummy then
		Progression.addEssence(player, Config.enemyEssence(enemy.def, strength), enemy.root.Position)
	end
	Progression.funnel(player, "firstKill")
	if Progression.onEvent then
		Progression.onEvent(player, "defeat", 1)
		if enemy.def.boss then
			Progression.onEvent(player, "boss", 1)
		end
	end
	changed(player, data)
end

function Progression.unlockAll(player)
	local data = store[player]
	if not data then
		return
	end
	for _, category in ipairs(Defs.Categories) do
		for id in pairs(category.defs) do
			data.unlocked[id] = true
		end
	end
	for id in pairs(Defs.Spells) do
		data.spells[id] = true
	end
	changed(player, data)
end

-- The forge writes a spell into a slot of the item in hand: a forged config, or an owned ready spell { SpellId }.
function Progression.saveSpell(player, slot, config)
	local data = store[player]
	if not data then
		return
	end
	local item, record = Progression.item(data)
	if item and type(slot) == "number" and slot % 1 == 0 and slot >= 1 and slot <= item.slots
		and Factory.isValid(config) and Progression.owns(data, config) then
		record.spells[slot] = copy(config)
		rememberForged(data, config)
		data.dirty = true
		if not config.SpellId and not (Defs.free[config.ElementId] and Defs.free[config.BehaviorId] and Defs.free[config.ModifierId]) then
			Progression.funnel(player, "spellForged") -- a spell of the player's own making, with a rune they earned
		end
		if data.tutorial == "forge" then
			data.tutorial = "done" -- the first self-made spell ends the tutorial (since 2026-12-15)
			if Progression.onForged then
				Progression.onForged(player, config)
			end
		end
	end
	Progression.push(player) -- also corrects a client that predicted a rejected save
end

-- The Spells Market's Equip: an owned ready spell into a slot of the item in hand.
function Progression.equipSpell(player, spellId, slot)
	Progression.saveSpell(player, slot, { SpellId = spellId })
end

---------------------------------------------------------------- wands and staffs

-- Whether the player stands within range of a market's salesman (workspace.Salesmen), measured from its root, where
-- its prompt is. A player out of range is told why: the shops do not stop walking, so one can drift away behind them.
local function atShop(player, merchantName, range)
	local salesmen = workspace:FindFirstChild("Salesmen")
	local merchant = salesmen and salesmen:FindFirstChild(merchantName)
	if not merchant then
		return true -- a place without the merchant (a fresh rebuild) still lets the shop be tried
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local at = merchant:FindFirstChild("HumanoidRootPart")
	if root ~= nil and (root.Position - (at and at.Position or merchant:GetPivot().Position)).Magnitude <= range then
		return true
	end
	Remotes.Fx:FireClient(player, "notice", { text = "Walk back to the " .. merchantName })
	return false
end

-- Puts an owned item in hand: one already carried is switched to, a free carry slot is filled, otherwise it
-- takes the place of the item in hand.
local function equip(data, id)
	local index = table.find(data.carried, id)
	if index then
		data.active = index
	elseif #data.carried < Progression.carryLimit(data) then
		table.insert(data.carried, id)
		data.active = #data.carried
	else
		data.carried[data.active] = id
	end
end

local function gearChanged(player, data)
	local now = os.clock()
	data.mana = Progression.mana(data, now) -- clamps to the new item's max mana
	data.manaT = now
	Progression.syncMana(player, data, now)
	changed(player, data)
	if Progression.onGear then
		Progression.onGear(player)
	end
end

-- The client only names what it wants: "buy" or "equip" an item id at the merchant, or "swap" the item in hand.
function Progression.gear(player, action, id)
	local data = store[player]
	if not data then
		return
	end
	if action == "swap" then
		local now = os.clock()
		if #data.carried >= 2 and now >= data.swapT - 0.1 then
			data.swapT = now + Config.SwapCooldown
			data.active = data.active % #data.carried + 1
			gearChanged(player, data)
		else
			Progression.push(player) -- corrects a client that predicted a refused swap
		end
		return
	end
	local item = type(id) == "string" and Config.item(id) or nil
	if not item or not atShop(player, "Wand Merchant", Config.ShopRange) then
		return
	end
	if action == "buy" and not data.owned[id] and data.coins >= item.price then
		data.coins -= item.price
		-- the first item comes with the starter spell; later ones start as a copy of the spells in hand
		local spells = table.create(item.slots, false)
		local _, held = Progression.item(data)
		if held then
			for i = 1, math.min(item.slots, #held.spells) do
				spells[i] = held.spells[i] and table.clone(held.spells[i])
			end
		else
			spells[1] = starterSpell()
		end
		data.owned[id] = { spells = spells }
		equip(data, id)
		Remotes.Fx:FireClient(player, "bought", { id = id })
		gearChanged(player, data)
	elseif action == "equip" and data.owned[id] and data.carried[data.active] ~= id then
		equip(data, id)
		gearChanged(player, data)
	else
		Progression.push(player)
	end
end

---------------------------------------------------------------- the Spells Market

-- What the Spells Market sells, by the kind a client names. Runes are kept in data.unlocked, ready spells in data.spells.
local SHELVES = { Element = Defs.Elements, Behavior = Defs.Behaviors, Modifier = Defs.Modifiers, Spell = Defs.Spells }
local BUY_GAP = 0.3 -- seconds after a purchase before the next goes through: a spammed request buys once

-- The client only names a kind and an id. The level, the price, ownership and the distance are decided here. Nothing
-- is sold before the first wand: a new player's purse pays for the wand first (a rune bought before it would leave the
-- tutorial's rune step unpayable, and a purse topped up on every join would buy runes for free).
function Progression.buy(player, kind, id)
	local data = store[player]
	if not data then
		return
	end
	local shelf = SHELVES[kind]
	local def = shelf and shelf[id]
	local owned = kind == "Spell" and data.spells or data.unlocked
	local now = os.clock()
	if not def or #data.carried == 0 or owned[id] or data.level < def.level or data.coins < def.price
		or now - data.buyT < BUY_GAP or not atShop(player, "Spell Merchant", Config.SpellShopRange) then
		Progression.push(player) -- corrects a client that predicted the purchase
		return
	end
	data.buyT = now
	data.coins -= def.price
	owned[id] = true
	local item, record = Progression.item(data)
	if kind == "Spell" and item then -- a ready spell goes into the first empty slot of the item in hand
		for i = 1, item.slots do
			if not record.spells[i] then
				record.spells[i] = { SpellId = id }
				break
			end
		end
	elseif kind ~= "Spell" and data.tutorial == "rune" then
		data.tutorial = "forge" -- next: forge a spell with it
	end
	Remotes.Fx:FireClient(player, "learned", { kind = kind, id = id })
	changed(player, data)
end

-- A treasure chest opened (a Reward Vault's hoard): pays its coins, which pop at pos and fly to the purse, and its
-- essence (since 2026-12-17).
function Progression.treasure(player, coins, pos, essence)
	local data = store[player]
	if not data or (coins <= 0 and (essence or 0) <= 0) then
		return
	end
	if coins > 0 then
		Progression.earn(player, coins, 0, pos)
	end
	Progression.addEssence(player, essence or 0, pos and pos + Vector3.new(0, 1.5, 0))
	changed(player, data)
end

-- A mission's goal was reached. Pays the completion bonus, coins and (since 2026-12-17) essence, and returns the coins,
-- whether this was the first time, and the essence.
function Progression.completeMission(player, id)
	local data = store[player]
	local mission = Config.Missions[id]
	if not data or not mission then
		return 0, false, 0
	end
	local key = tostring(id)
	local first = (data.missions[key] or 0) == 0
	local bonus = first and mission.firstBonus or mission.bonus
	local essence = (first and mission.firstEssence or mission.essence) or 0
	data.missions[key] = (data.missions[key] or 0) + 1
	bonus = Progression.earn(player, bonus, 0) -- multiplied like every coin earned in play
	Progression.addEssence(player, essence) -- never multiplied (Config.Essence)
	if Progression.onEvent then
		Progression.onEvent(player, "mission", 1)
	end
	if id == 1 then
		data.guideM1 = "done" -- Mission 1 cleared: its first-run guide is over (Tutorial.luau)
	end
	changed(player, data)
	return bonus, first, essence
end

-- The contextual introductions (Tutorial.luau on the client): which ones a player has had is saved, so each comes
-- once. An id is a short word, optionally with a colon and an item id ("swap", "afford:Wand02"); at most MAX_HINTS.
local MAX_HINTS = 64
function Progression.validHint(id)
	return type(id) == "string" and #id <= 40 and string.match(id, "^[%w_]+:?[%w_]*$") ~= nil
end

function Progression.hintSeen(player, id)
	local data = store[player]
	if not data or not Progression.validHint(id) or data.hints[id] then
		return
	end
	local count = 0
	for _ in pairs(data.hints) do
		count += 1
	end
	if count < MAX_HINTS then
		data.hints[id] = true
		data.dirty = true -- the client already knows; the next snapshot carries it
	end
end

-- The first trip through the portal ends the tutorial.
-- The wizard capes (wiki/entities/wizard-capes.md): E at a cape's stand on the podium buys it, when the player has
-- not got it yet, has reached its level and can pay (tier I costs nothing), and puts it on; E at one they have puts it
-- on; E at the one worn takes it off. Returns what happened: "on" (with true when it was just bought), "off", or nil
-- and a line saying why not. CapeService checks the player stands at the podium.
function Progression.toggleCape(player, id)
	local data = store[player]
	local cape = Config.cape(id)
	if not data or not cape then
		return nil
	end
	if data.cape == id then
		data.cape = nil
		changed(player, data)
		return "off"
	end
	local bought = false
	if not data.capes[id] then
		if (data.rebirths or 0) < (cape.rebirths or 0) then
			return nil, string.format("The %s needs %d rebirth%s", cape.name, cape.rebirths, if cape.rebirths == 1 then "" else "s")
		end
		if data.level < cape.level then
			return nil, string.format("Reach level %d for the %s", cape.level, cape.name)
		end
		if data.coins < cape.price then
			return nil, string.format("The %s costs %d coins", cape.name, cape.price)
		end
		data.coins -= cape.price
		data.capes[id] = true
		bought = true
	end
	data.cape = id
	changed(player, data)
	return "on", bought
end

-- The cape viewer's buttons (CapeService checks the player stands in the hall): "buy" a cape not owned (and put it on),
-- "wear" one owned, "off" the one worn. Same answers as toggleCape.
function Progression.capeAction(player, action, id)
	local data = store[player]
	local cape = Config.cape(id)
	if not data or not cape then
		return nil
	end
	if action == "off" then
		if data.cape ~= id then
			return nil
		end
		return Progression.toggleCape(player, id)
	elseif action == "wear" then
		if not data.capes[id] or data.cape == id then
			return nil
		end
		return Progression.toggleCape(player, id)
	elseif action == "buy" then
		if data.capes[id] then
			return nil
		end
		return Progression.toggleCape(player, id)
	end
	return nil
end

---------------------------------------------------------------- rebirth (wiki/concepts/rebirths.md)

-- Back to level 1 with XP 0, keeping everything else, for a rebirth's bonuses; only from Config.rebirthLevel. Returns
-- the new count, or nil and why not.
function Progression.rebirth(player)
	local data = store[player]
	if not data then
		return nil, "Your progress is still loading."
	end
	local need = Config.rebirthLevel(data.rebirths or 0)
	if not need then
		return nil, "You have reached the highest rebirth."
	end
	if data.level < need then
		return nil, string.format("Reach level %d to be reborn", need)
	end
	data.rebirths = (data.rebirths or 0) + 1
	data.level = 1
	data.xp = 0
	-- the carry limit stays at two once reborn (Config.carryLimit); the item in hand stays in hand
	local limit = Progression.carryLimit(data)
	if #data.carried > limit then
		local held = data.carried[data.active]
		while #data.carried > limit do
			table.remove(data.carried)
		end
		data.active = table.find(data.carried, held) or 1
		data.carried[data.active] = held
	end
	gearChanged(player, data)
	Progression.applyHealth(player, true)
	print(string.format("[Spellsmith] %s (%d) reborn: rebirth %d", player.Name, player.UserId, data.rebirths))
	if Progression.onRebirth then
		Progression.onRebirth(player, data.rebirths)
	end
	return data.rebirths
end

function Progression.portalUsed(player)
	local data = store[player]
	if data and data.tutorial ~= "done" then
		data.tutorial = "done"
		changed(player, data)
	end
end

---------------------------------------------------------------- the Coin Shop (StoreService asks)

-- What a Robux purchase gives (wiki/concepts/coin-store.md, shop.md): applied to a player's data (the live one, or a
-- copy that is saved first). A coin pack's coins; a potion's minutes; a bundle's coins, cape and potion minutes, and
-- the bundle marked bought. Returns what the client's "purchased" event says.
local function purchaseOf(product)
	if product.kind == "pack" then
		return function(d)
			d.coins += product.entry.coins
		end, { pack = product.entry.id, coins = product.entry.coins }
	elseif product.kind == "boost" then
		return function(d)
			Progression.addBoost(d, product.entry.kind, product.entry.minutes * 60)
		end, { boost = product.entry.id }
	else -- a bundle
		local b = product.entry
		return function(d)
			d.coins += b.coins
			if b.cape and Config.cape(b.cape) then
				d.capes[b.cape] = true
			end
			if (b.boost or 0) > 0 then
				Progression.addBoost(d, "both", b.boost * 60)
			end
			d.bundles[b.id] = true
		end, { bundle = b.id, coins = b.coins }
	end
end

local function copyData(data)
	local out = {}
	for k, v in pairs(data) do
		out[k] = if type(v) == "table" then table.clone(v) else v
	end
	return out
end

-- Pays a Robux purchase (product: { kind = "pack" | "boost" | "bundle", entry = its Config entry }). Called from
-- MarketplaceService.ProcessReceipt (StoreService), which Roblox repeats until it hears true, on this server or a later
-- one. So what it gives is only the player's once it is saved: the save with it and the purchase id is written first,
-- and only then is it added (a spend while that write was under way is kept). A purchase id already in the save was
-- paid before: true at once. False, and nothing paid, while the progress is still loading, when the write fails, or on
-- a live server where the progress did not load (nothing can be saved there; Roblox asks again on the next join). A
-- bundle already bought is not sold twice (the shop hides it; a second purchase made anyway pays its coins only). In
-- Studio, whose purchases are Roblox's free test purchases, an unsaved session (a failed load, a restored test save, an
-- admin edit, saving switched off for a test) is paid for the session only. Then the client hears "purchased".
function Progression.grantProduct(player, purchaseId, product)
	local data = store[player]
	for _ = 1, 40 do -- a purchase can arrive while the progress is still loading: wait up to 10 s
		if data or not player.Parent then
			break
		end
		task.wait(0.25)
		data = store[player]
	end
	if not data or type(purchaseId) ~= "string" then
		return false
	end
	while data.granting do -- one purchase at a time per player, so two saves never cross and drop one's id
		task.wait(0.1)
	end
	if table.find(data.receipts, purchaseId) then
		return true
	end
	if product.kind == "bundle" and data.bundles[product.entry.id] then
		product = { kind = "pack", entry = { id = product.entry.id, coins = product.entry.coins } } -- bought before: coins only
	end
	local apply, fx = purchaseOf(product)
	local studio = RunService:IsStudio()
	if data.loaded and saves then
		local copy = copyData(data)
		apply(copy)
		local snapshot = pack(copy)
		snapshot.receipts = table.clone(data.receipts)
		table.insert(snapshot.receipts, purchaseId)
		while #snapshot.receipts > Config.ReceiptsKept do
			table.remove(snapshot.receipts, 1)
		end
		data.granting = true
		local ok, written = pcall(save, player, snapshot)
		data.granting = nil
		if not ok or written == false or (written == nil and not studio) then
			return false
		end
	elseif not studio then
		return false
	end
	apply(data)
	table.insert(data.receipts, purchaseId)
	while #data.receipts > Config.ReceiptsKept do
		table.remove(data.receipts, 1)
	end
	changed(player, data)
	print(string.format("[Spellsmith] %s %s paid to %s (%d), purchase %s%s", product.kind, product.entry.id,
		player.Name, player.UserId, purchaseId, if data.loaded then "" else ", for this session only"))
	Remotes.Fx:FireClient(player, "purchased", fx)
	return true
end

-- A coin pack (the Coin Shop): kept for StoreService's older callers.
function Progression.grantPack(player, purchaseId, coinPack)
	return Progression.grantProduct(player, purchaseId, { kind = "pack", entry = coinPack })
end

-- The game passes this player owns (StoreService asks Roblox on joining and hears of new ones): sets one, pushes the
-- state, and brings a third carried item back with the Holster.
function Progression.setPass(player, id, owned)
	local data = store[player]
	if not data or not Config.pass(id) then
		return
	end
	if (data.passes[id] == true) == (owned == true) then
		return
	end
	data.passes[id] = owned or nil
	if id == "Holster" and owned then
		-- the item last carried third may be waiting in the inventory: nothing to do, the player takes it at the merchant
	elseif id == "Holster" and not owned then
		local limit = Progression.carryLimit(data)
		while #data.carried > limit do
			table.remove(data.carried)
		end
		data.active = math.clamp(data.active, 1, math.max(1, #data.carried))
	end
	Progression.push(player)
end

-- Friends in the server, Premium and the group change the coins and XP bonuses (RewardsService counts them).
function Progression.setSocial(player, friends, group)
	local data = store[player]
	if not data then
		return
	end
	if data.friends ~= friends or data.group ~= group then
		data.friends, data.group = friends, group
		Progression.push(player)
	end
end

---------------------------------------------------------------- the admin menu (Main checks who may ask)

-- 1234567 -> "1,234,567"
local function number(amount)
	local text, count = tostring(amount), 0
	repeat -- one comma at a time from the right: a single gsub misses every third group (1000000 -> "1000,000")
		text, count = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return text
end

-- An admin's edit of any player in this server (wiki/concepts/admin-menu.md). action: "look" (no change), "give",
-- "take" or "coins" (set) coins, "level", "shelves" (every level gate), "spells" (every rune and ready spell), "portal"
-- (the tutorial done and a first wand in hand), "guide" (Mission 1's first-run guide and the hints again) or "reset" (a
-- new player's progress, since 2026-12-16; the reply's `reset` tells Main to send them to the spawn). Coins and levels are
-- clamped to Config.AdminMaxCoins and AdminMaxLevel. With sessionOnly (Studio, which shares the live saves) the
-- target's session stops saving, as after a failed load; otherwise the edit saves like any progress. Every edit is
-- logged to the server's output, and a target other than the admin is told. Returns the reply for the admin's menu: a
-- message, and the target's coins and level after the edit.
function Progression.admin(admin, target, action, value, sessionOnly)
	local data = store[target]
	local function reply(text)
		return { text = text, target = target, coins = data and data.coins, level = data and data.level,
			rebirths = data and data.rebirths }
	end
	if not data then
		return reply(target.Name .. "'s progress is still loading.")
	elseif action == "look" then
		return reply("")
	elseif action == "give" or action == "take" or action == "coins" or action == "level" then
		if type(value) ~= "number" or value % 1 ~= 0 then -- NaN and the infinities fail this too
			return reply("Enter a whole number.")
		elseif (action == "give" or action == "take") and value < 1 then
			return reply("Enter a number of coins from 1 up.")
		end
	elseif action == "rebirths" then
		if type(value) ~= "number" or value % 1 ~= 0 or value < 0 then
			return reply("Enter a whole number of rebirths from 0 up.")
		end
	elseif action ~= "shelves" and action ~= "spells" and action ~= "portal" and action ~= "guide" and action ~= "reset" then
		return reply("Unknown admin action.")
	end

	if sessionOnly then
		data.loaded = false
		target:SetAttribute("Unsaved", true)
	end
	local coins, level = data.coins, data.level
	local text, told -- the admin's message, and the target's
	if action == "give" or action == "take" or action == "coins" then
		local amount = math.min(value, Config.AdminMaxCoins)
		if action == "give" then
			data.coins = math.max(coins, math.min(coins + amount, Config.AdminMaxCoins))
			told = "An admin gave you " .. number(data.coins - coins) .. " coins."
		elseif action == "take" then
			data.coins = math.max(0, coins - amount)
			told = "An admin took " .. number(coins - data.coins) .. " coins."
		else
			data.coins = math.max(0, amount)
			told = "An admin set your coins to " .. number(data.coins) .. "."
		end
		changed(target, data)
		text = "coins " .. number(coins) .. " -> " .. number(data.coins)
	elseif action == "rebirths" then
		local before = data.rebirths
		data.rebirths = math.clamp(value, 0, Config.Rebirth.max)
		gearChanged(target, data)
		text = "rebirths " .. before .. " -> " .. data.rebirths
		told = "An admin set your rebirths to " .. data.rebirths .. "."
	elseif action == "reset" then -- since 2026-12-16: a new player's progress; Main then sends them back to the spawn
		local rebirths = data.rebirths
		Progression.devReset(target, nil, true)
		text = "reset to a new player (was level " .. level .. ", " .. number(coins) .. " coins, " .. rebirths .. " rebirths)"
		told = "An admin reset your progress: you start again as a new player."
	elseif action == "spells" then
		Progression.unlockAll(target)
		text, told = "every rune and ready spell owned", "An admin gave you every rune and ready spell."
	elseif action == "guide" then
		data.guideM1 = nil
		data.hints = {} -- the contextual introductions come again too (since 2026-12-12)
		changed(target, data)
		text, told = "Mission 1's first-run guide and the feature hints play again", "An admin reset your guides."
	elseif action == "portal" then
		if #data.carried == 0 then
			local id = "Wand01"
			if not data.owned[id] then
				local slots = table.create(Config.item(id).slots, false)
				slots[1] = starterSpell()
				data.owned[id] = { spells = slots }
			end
			equip(data, id)
		end
		data.tutorial = "done"
		gearChanged(target, data)
		text, told = "mission portal open", "An admin opened the mission portal for you."
	else -- "level" or "shelves"
		if action == "shelves" then
			value = data.level
			for _, category in Defs.Categories do
				for _, def in category.defs do value = math.max(value, def.level) end
			end
			for _, def in Defs.Spells do value = math.max(value, def.level) end
			for _, step in Config.CarrySlots do value = math.max(value, step.level) end
		end
		if action == "level" then
			value = math.clamp(value, 1, Config.AdminMaxLevel)
		end
		if value ~= data.level then data.xp = 0 end
		data.level = value
		local limit = Config.carryLimit(value, data.rebirths, data.passes and data.passes.Holster)
		if #data.carried > limit then
			local held = data.carried[data.active]
			while #data.carried > limit do table.remove(data.carried) end
			data.active = table.find(data.carried, held) or limit
			data.carried[data.active] = held
		end
		gearChanged(target, data)
		text = "level " .. level .. " -> " .. data.level .. (if action == "shelves" then ", every level gate open" else "")
		told = "An admin set your level to " .. data.level .. "."
	end

	local note = if sessionOnly then " Not saved (Studio playtest)."
		elseif not data.loaded then " Not saved: their progress did not load this session."
		else ""
	print(string.format("[Spellsmith] admin %s (%d) -> %s (%d): %s.%s", admin.Name, admin.UserId, target.Name,
		target.UserId, text, note))
	if target ~= admin then
		Remotes.Fx:FireClient(target, "notice", { text = told, sound = "equip" })
	end
	local answer = reply(target.Name .. ": " .. text .. "." .. note)
	answer.reset = action == "reset"
	return answer
end

---------------------------------------------------------------- development (Main refuses these outside Studio)

-- Back to a new player's progress, which is saved like any progress ("DEV: reset progress"). With a saved table (the
-- Market's "devRestore", for migration checks), to that table restored as a join restores it; a test's table is
-- never real progress, so the session stops saving, as after a failed load. With asNew (the admin menu's "reset",
-- since 2026-12-16) the bundles go too, so the shop offers them as to a new player, and the funnel's record stays, so
-- a player reset is never counted as a new one; the purchase ids and the invite records stay in both.
function Progression.devReset(player, saved, asNew)
	local data = store[player]
	if not data then
		return
	end
	local new = fresh()
	restore(new, saved)
	new.receipts = data.receipts -- the purchases already paid stay paid, whatever the progress becomes
	if asNew then
		new.funnel = data.funnel
	else
		new.bundles = data.bundles
	end
	new.invitedBy = data.invitedBy
	new.referrals = data.referrals
	for field, value in pairs(new) do
		data[field] = value
	end
	data.guideM1 = new.guideM1 -- nil in a new player's progress, which pairs above never visits
	data.cape = new.cape -- likewise
	data.boostT = os.clock()
	if Progression.onCape then
		Progression.onCape(player)
	end
	if saved ~= nil then
		data.loaded = false
		player:SetAttribute("Unsaved", true)
	end
	data.cooldowns = {}
	gearChanged(player, data)
end

function Progression.devCoins(player)
	local data = store[player]
	if data then
		data.coins += 1000
		changed(player, data)
	end
end

---------------------------------------------------------------- the Wizard Gear window and enchanting (since 2026-12-16)
-- wiki/concepts/gear-and-enchanting.md. The client names a slot or an item; every rule is checked here.

local ENCHANT_GAP = 0.25 -- seconds between two enchantments: a spammed click enchants once a step
local WEAPON_SLOTS = { w1 = 1, w2 = 2, w3 = 3 }

-- An enchant slot ("w1" to "w3", the weapon slots by their place in `carried`, or "cape"): its level, whether something
-- is in it, and a weapon slot's place. nil for a slot that does not exist.
function Progression.enchantSlot(data, slot)
	local pos = WEAPON_SLOTS[slot]
	if pos then
		return data.enchant.w[pos] or 0, data.carried[pos] ~= nil and pos <= Progression.carryLimit(data), pos
	elseif slot == "cape" then
		return data.enchant.cape or 0, data.cape ~= nil, nil
	end
	return nil
end

-- Brings the mana up to now after something changed its maximum (an item, an enchantment) and tells the client.
local function manaChanged(player, data)
	local now = os.clock()
	data.mana = Progression.mana(data, now)
	data.manaT = now
	Progression.syncMana(player, data, now)
end

-- The Enchant button: one level more on a slot with something in it, for its coins and essence (Config.enchantCost).
-- It always succeeds. Answers with the "enchanted" event ({ slot, level, grade = the look's name when this level reached
-- a new one }), or a notice saying why not; the item's glow follows (Progression.onEnchant, set by Main).
function Progression.enchant(player, slot)
	local data = store[player]
	if not data then
		return
	end
	local level, filled, pos = Progression.enchantSlot(data, slot)
	local function refuse(text)
		if text then
			Remotes.Fx:FireClient(player, "notice", { text = text })
		end
		Progression.push(player) -- corrects a client that predicted it
	end
	if level == nil then
		return refuse(nil)
	elseif not filled then
		return refuse(if pos then "Put a wand or staff in that slot first" else "Wear a cape to enchant the Cape slot")
	elseif level >= Config.Enchant.max then
		return refuse("This slot is fully enchanted")
	end
	local now = os.clock()
	if now - (data.enchantT or 0) < ENCHANT_GAP then
		return refuse(nil)
	end
	local coins, essence = Config.enchantCost(level + 1)
	if data.essence < essence then
		return refuse(string.format("You need %s more essence. It drops in the Endless Tower and in missions", number(essence - data.essence)))
	elseif data.coins < coins then
		return refuse(string.format("You need %s more coins", number(coins - data.coins)))
	end
	data.enchantT = now
	data.coins -= coins
	data.essence -= essence
	if pos then
		data.enchant.w[pos] = level + 1
	else
		data.enchant.cape = level + 1
	end
	manaChanged(player, data)
	changed(player, data)
	local before, after = Config.enchantGrade(level), Config.enchantGrade(level + 1)
	Remotes.Fx:FireClient(player, "enchanted", { slot = slot, level = level + 1, grade = if after and after ~= before then after.name else nil })
	if Progression.onEnchant then
		Progression.onEnchant(player, slot)
	end
end

-- The window's Change for a weapon slot: an owned wand or staff into weapon slot `pos` (1 to the carry limit). One
-- already carried in another slot trades places with what is there; the slots' levels stay where they are. The item in
-- hand stays the one in the same slot. Works anywhere (buying is still at the merchant).
function Progression.carry(player, id, pos)
	local data = store[player]
	local item = type(id) == "string" and Config.item(id)
	pos = tonumber(pos)
	if not (data and item and data.owned[id] and pos and pos % 1 == 0 and pos >= 1 and pos <= Progression.carryLimit(data)
		and pos <= #data.carried + 1) then
		Progression.push(player)
		return
	end
	local from = table.find(data.carried, id)
	if from == pos or (from and not data.carried[pos]) then -- a carried item moves only by trading places: no gap
		Progression.push(player)
		return
	end
	if from then
		data.carried[from], data.carried[pos] = data.carried[pos], id
	else
		data.carried[pos] = id
	end
	gearChanged(player, data)
end

-- The window's Hold: the wand or staff in weapon slot `pos` into hand (the swap's cooldown applies).
function Progression.hold(player, pos)
	local data = store[player]
	pos = tonumber(pos)
	local now = os.clock()
	if not (data and pos and data.carried[pos] and pos ~= data.active and now >= data.swapT - 0.1) then
		if data then
			Progression.push(player)
		end
		return
	end
	data.swapT = now + Config.SwapCooldown
	data.active = pos
	gearChanged(player, data)
end

-- Studio only (Main checks): essence for the checks and for trying the window; a slot's level set outright.
function Progression.devEssence(player, amount)
	local data = store[player]
	if data then
		data.essence = math.max(0, data.essence + math.floor(tonumber(amount) or 100))
		changed(player, data)
	end
end
function Progression.devEnchant(player, slot, level)
	local data = store[player]
	if not data then
		return
	end
	local _, _, pos = Progression.enchantSlot(data, slot)
	if slot ~= "cape" and not pos then
		return
	end
	level = math.clamp(math.floor(tonumber(level) or 0), 0, Config.Enchant.max)
	if pos then
		data.enchant.w[pos] = level
	else
		data.enchant.cape = level
	end
	manaChanged(player, data)
	changed(player, data)
	if Progression.onEnchant then
		Progression.onEnchant(player, slot)
	end
end

return Progression
