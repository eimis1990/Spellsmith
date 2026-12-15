-- Balance and progression knobs for the Spellsmith POC. All values are starting points.
local Config = {
	MaxMana = 100,
	ManaRegen = 12, -- per second

	DashCooldown = 1.2,
	DashSpeed = 70,
	DashTime = 0.18,

	MaxCastRange = 60, -- how far from the caster a placed spell (Burst, Vortex, Meteor, Rain) can land
	MaxBurstTargets = 12,
	MaxVortexTargets = 8,
	MaxVortexPerPlayer = 2,
	MaxBeamsPerPlayer = 1,
	MaxOrbsPerPlayer = 2,
	MaxRainsPerPlayer = 1,
	MaxPoolsPerPlayer = 4,
	MaxWaveTargets = 12,
	MaxOrbTargets = 6,
	MaxBeamTargets = 8,
	MaxRainTargets = 6,
	SpellShopRange = 24, -- buying in the Spells Market works within this distance of it
	MaxModifierImpacts = 12, -- modifier impacts (chain jumps, echoes, shards, pools, explosions) allowed per cast

	TestRange = 80, -- "Test Spell" works within this distance of the training dummy. Set when the forge opened at the Spells Market's counter, 64.2 from it; the forge now opens anywhere

	Starting = { "Fire", "Projectile", "None" }, -- the spell a first wand comes with (element, behavior, modifier); its runes are Defs.free

	-- Coins (wiki/concepts/progression.md). Enemies pay the `coins` in EnemyService's Types.
	StartCoins = 250, -- a new player's purse
	TrainingHits = 5, -- casts that must hit the training dummy in the tutorial; together they pay the XP to level 2

	-- Wands and staffs, in shop order (wiki/concepts/equipment.md). id is the model's name in
	-- ServerStorage.Spellsmith.Wands / Staffs. damage multiplies spell damage; defense and cooldown are percent taken
	-- off damage taken and spell cooldowns; mana adds to MaxMana; slots is how many spells the item stores.
	Equipment = {
		{ id = "Wand01", kind = "Wand", tier = "I", name = "Set Spark", price = 100, damage = 1.00, defense = 0, cooldown = 0, mana = 0, slots = 3 },
		{ id = "Wand02", kind = "Wand", tier = "II", name = "Bound Amethyst", price = 200, damage = 1.08, defense = 3, cooldown = 2, mana = 0, slots = 3 },
		{ id = "Wand03", kind = "Wand", tier = "III", name = "Suspended Focus", price = 450, damage = 1.16, defense = 6, cooldown = 4, mana = 0, slots = 3 },
		{ id = "Wand04", kind = "Wand", tier = "IV", name = "Twin Satellites", price = 800, damage = 1.25, defense = 9, cooldown = 6, mana = 0, slots = 3 },
		{ id = "Wand05", kind = "Wand", tier = "V", name = "Crowned Star", price = 1300, damage = 1.35, defense = 12, cooldown = 8, mana = 0, slots = 3 },
		{ id = "Staff01", kind = "Staff", tier = "I", name = "Walnut Crook", price = 2000, damage = 1.42, defense = 14, cooldown = 9, mana = 10, slots = 4 },
		{ id = "Staff02", kind = "Staff", tier = "II", name = "Silver Horns", price = 3000, damage = 1.55, defense = 17, cooldown = 11, mana = 20, slots = 4 },
		{ id = "Staff03", kind = "Staff", tier = "III", name = "Sunwheel", price = 4500, damage = 1.70, defense = 20, cooldown = 13, mana = 30, slots = 4 },
		{ id = "Staff04", kind = "Staff", tier = "IV", name = "Jeweled Crescent", price = 6500, damage = 1.85, defense = 23, cooldown = 15, mana = 40, slots = 4 },
		{ id = "Staff05", kind = "Staff", tier = "V", name = "Astral Compass", price = 9000, damage = 2.00, defense = 26, cooldown = 18, mana = 50, slots = 4 },
	},
	-- How many wands or staffs a player carries at once, by level. The highest entry reached counts.
	CarrySlots = { { level = 1, slots = 1 }, { level = 8, slots = 2 } },
	SwapCooldown = 1, -- seconds between swaps of the item in hand
	ShopRange = 24, -- buying and equipping work within this distance of the Wand Merchant (the prompt reaches 13)

	-- Missions (wiki/concepts/missions.md). place is the Roblox place a run of the mission happens in, or 0 while
	-- its map is still part of the lobby's place: then the portal moves players inside the place. Completing a
	-- mission pays firstBonus coins the first time and bonus coins after that.
	LobbyPlace = 83850065815448, -- the experience's start place
	Missions = {
		{ id = 1, name = "Forest Path", folder = "Mission1B", keys = 2, keyObjective = "Collect 2 Golden Keys", objective = "Defeat the Crystal Guardian", place = 0, firstBonus = 150, bonus = 50 },
		{ id = 2, name = "Whispering Mire", folder = "Mission2", keys = 3, keyObjective = "Collect 3 Golden Keys", objective = "Explore Whispering Mire", place = 0, firstBonus = 300, bonus = 120 },
	},
}

function Config.xpNeeded(level)
	return 40 + level * 20
end

local byId = {}
for _, item in ipairs(Config.Equipment) do
	byId[item.id] = item
end

-- The mission this place is for, or nil in the lobby's place (and while no mission has a place of its own).
function Config.missionHere()
	for _, mission in ipairs(Config.Missions) do
		if mission.place ~= 0 and mission.place == game.PlaceId then
			return mission
		end
	end
	return nil
end

-- The equipment entry with this id, or nil.
function Config.item(id)
	return byId[id]
end

function Config.carryLimit(level)
	local slots = 1
	for _, step in ipairs(Config.CarrySlots) do
		if level >= step.level then
			slots = step.slots
		end
	end
	return slots
end

-- A spell's cooldown with this item in hand (item may be nil). Server and client both use it, so they agree.
function Config.cooldown(spell, item)
	return spell.cooldown * (1 - (item and item.cooldown or 0) / 100)
end

return Config
