-- Session-only player state: unlocked runes, defeats, XP, saved spells, mana and cooldowns.
-- The server owns all of it; clients only ever receive snapshots.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Remotes = Shared:WaitForChild("Remotes")
local Config = require(Shared.Config)
local Defs = require(Shared.SpellDefinitions)
local Factory = require(Shared.SpellFactory)

local Progression = {}
local store = {}

function Progression.get(player)
	return store[player]
end

function Progression.owns(data, config)
	return data.unlocked[config.ElementId] == true
		and data.unlocked[config.BehaviorId] == true
		and data.unlocked[config.ModifierId] == true
end

-- Mana regenerates lazily: computed from the last change instead of ticking every frame.
function Progression.mana(data, now)
	return math.min(Config.MaxMana, data.mana + Config.ManaRegen * (now - data.manaT))
end

function Progression.syncMana(player, data, now)
	player:SetAttribute("Mana", Progression.mana(data, now))
	player:SetAttribute("ManaT", workspace:GetServerTimeNow())
end

function Progression.push(player)
	local data = store[player]
	if not data then
		return
	end
	Remotes.State:FireClient(player, {
		unlocked = data.unlocked,
		defeats = data.defeats,
		level = data.level,
		xp = data.xp,
		xpNeed = Config.xpNeeded(data.level),
		spells = data.spells,
	})
end

function Progression.add(player)
	local unlocked = {}
	for _, id in ipairs(Config.Starting) do
		unlocked[id] = true
	end
	local now = os.clock()
	local data = {
		unlocked = unlocked,
		defeats = 0,
		level = 1,
		xp = 0,
		-- three saved spells = the three hotbar slots; false marks an empty slot
		spells = {
			{ ElementId = Config.Starting[1], BehaviorId = Config.Starting[2], ModifierId = Config.Starting[3] },
			false,
			false,
		},
		cooldowns = { 0, 0, 0 },
		mana = Config.MaxMana,
		manaT = now,
	}
	store[player] = data
	Progression.syncMana(player, data, now)
end

function Progression.remove(player)
	store[player] = nil
end

-- Called once per contributing player when an enemy dies.
function Progression.onDefeat(player, enemy)
	local data = store[player]
	if not data then
		return
	end
	data.defeats += 1
	data.xp += enemy.def.xp or 0
	while data.xp >= Config.xpNeeded(data.level) do
		data.xp -= Config.xpNeeded(data.level)
		data.level += 1
	end

	local gained = {}
	for _, milestone in ipairs(Config.Milestones) do
		if data.defeats >= milestone.defeats and not data.unlocked[milestone.rune] then
			data.unlocked[milestone.rune] = true
			table.insert(gained, milestone.rune)
		end
	end

	Progression.push(player)
	for _, rune in ipairs(gained) do
		Remotes.Unlock:FireClient(player, rune)
	end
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
	Progression.push(player)
end

function Progression.saveSpell(player, slot, config)
	local data = store[player]
	if not data or (slot ~= 1 and slot ~= 2 and slot ~= 3) then
		return
	end
	if Factory.isValid(config) and Progression.owns(data, config) then
		-- copy only the three ids; never keep a client-built table
		data.spells[slot] = {
			ElementId = config.ElementId,
			BehaviorId = config.BehaviorId,
			ModifierId = config.ModifierId,
		}
	end
	Progression.push(player) -- also corrects a client that predicted a rejected save
end

return Progression
