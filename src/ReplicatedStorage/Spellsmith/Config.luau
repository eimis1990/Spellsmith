-- Balance and progression knobs for the Spellsmith POC. All values are starting points.
local Config = {
	MaxMana = 100,
	ManaRegen = 12, -- per second

	-- The teleport (Q, or the round button), in place of the dash since 2026-12-11 (Teleport.luau)
	TeleportCooldown = 1.2,
	TeleportDistance = 22, -- studs, the way the character faces (the dash went about 12.6)
	TeleportLift = 1.6, -- studs the wizard rises before vanishing, and floats over the landing spot
	TeleportRise = 0.22, -- seconds of rising
	TeleportHover = 0.14, -- seconds held in the air at the landing spot before dropping
	AfterimageTime = 3, -- seconds the dark silhouette stays where the wizard left
	-- The shield (G since 2026-12-12, F before; or the blue round button), since 2026-12-11 (ShieldService on the server,
	-- ShieldEffects on clients)
	ShieldDuration = 5, -- seconds it lasts
	ShieldCooldown = 10, -- seconds from raising it until it can be raised again
	ShieldReduction = 0.5, -- share of every enemy hit it takes off while up

	-- Loading screens (LoadingScreen.luau, wiki/concepts/missions.md): the least time one stays up, on joining and on every
	-- trip (since 2026-12-12). It stays longer while the world round the player streams in.
	LoadingMinSeconds = 5,

	MaxCastRange = 60, -- how far from the caster a placed spell (Burst, Vortex, Meteor, Rain) can land
	-- The target lock (since 2026-12-12, TargetLock.luau): a click or tap on an enemy keeps casts aimed at it until it falls
	TargetLockRange = 150, -- studs: farther than this from the player, the lock lets go
	-- Spell tiers (wiki/concepts/spell-tiers.md). A tier 5 spell (an ultimate) is invoked for this long before it is
	-- cast: the caster stands still, takes no damage from enemies, and their camera plays the spell's cinematic.
	UltimateInvoke = 0.75,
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

	TestRange = 80, -- "Test Spell" works within this distance of a training dummy, and aims at the nearest. Set when the forge opened at the Spells Market's counter, 64.2 from it; the forge now opens anywhere

	Starting = { "Fire", "Projectile", "None" }, -- the spell a first wand comes with (element, behavior, modifier); its runes are Defs.free

	-- Coins (wiki/concepts/progression.md). Enemies pay the `coins` in EnemyService's Types.
	StartCoins = 250, -- a new player's purse
	TrainingHits = 5, -- casts that must hit the training dummy in the tutorial; together they pay the XP to level 2
	TrainingHitCoins = 10, -- coins each of those hits pays (since 2026-12-12), so the first minute already earns
	-- Tutorial hints (Tutorial.luau, wiki/concepts/onboarding.md): a hint shows only when the player has not done the
	-- expected thing within this many seconds, and goes the moment they do it
	HintDelay = 5, -- seconds before a button or row is pointed at
	LineDelay = 6, -- seconds without getting closer before the line of arrows to a place appears

	-- The admin menu (wiki/concepts/admin-menu.md). Admins: the Roblox user ids that get it on live servers, the owner's
	-- (the place's CreatorId) first; add more ids here. The server checks the sender of every admin request against this
	-- list (in Studio anyone playtesting may use it); the client only reads it to decide whether to show the button.
	Admins = { 11776523082 },
	AdminMaxCoins = 1000000, -- the most coins an admin can give or set (a balance already above it is never cut by a gift)
	AdminMaxLevel = 100, -- the highest level an admin can set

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
	-- The Coin Shop's packs, bought with Robux (wiki/concepts/coin-store.md), cheapest first. Each is a developer
	-- product of this experience: productId is its id on Roblox (made on 2026-12-12 through Open Cloud, on sale at a
	-- fixed price, the pack's picture as its icon), 0 for a pack not made yet (the shop then shows the pack, and in
	-- Studio buying it grants it as Roblox's test purchase would; on a live server it says "Coming soon"). coins is
	-- what the pack pays, bonus the percent it pays over the Pouch's rate (20 coins a Robux, rounded), shown on its
	-- card; tag a ribbon over the card; image its picture (CoinStore.luau, the products' icons). The prices are Roblox's
	-- usual steps and the coins are pegged to the shop: the Sack buys the first staff, the Hoard the dearest, the Vault
	-- all five.
	CoinPacks = {
		{ id = "Pouch", name = "Coin Pouch", coins = 1000, bonus = 0, robux = 49, productId = 3744257099 },
		{ id = "Sack", name = "Coin Sack", coins = 2200, bonus = 10, robux = 99, productId = 3744257377 },
		{ id = "Chest", name = "Treasure Chest", coins = 5000, bonus = 25, robux = 199, productId = 3744257548, tag = "MOST POPULAR" },
		{ id = "Hoard", name = "Dragon's Hoard", coins = 11200, bonus = 40, robux = 399, productId = 3744257722 },
		{ id = "Vault", name = "Archmage's Vault", coins = 25600, bonus = 60, robux = 799, productId = 3744257895, tag = "BEST VALUE" },
	},
	ReceiptsKept = 50, -- the newest Robux purchase ids kept in a save, so a purchase Roblox sends twice pays once

	-- How many wands or staffs a player carries at once, by level. The highest entry reached counts.
	CarrySlots = { { level = 1, slots = 1 }, { level = 8, slots = 2 } },
	SwapCooldown = 1, -- seconds between swaps of the item in hand
	ShopRange = 24, -- buying and equipping work within this distance of the Wand Merchant (the prompt reaches 13)

	-- Missions (wiki/concepts/missions.md). place is the Roblox place a run of the mission happens in, or 0 while
	-- its map is still part of the lobby's place: then a live portal sends the player alone to a reserved server of
	-- this place, and in Studio, where teleports cannot run, it moves them inside the place. Completing a
	-- mission pays firstBonus coins the first time and bonus coins after that. look, when set, is what the client
	-- shows during a run of the mission instead of the place's own (the lobby's) sky and lighting (MissionLook.luau):
	-- sky (skybox faces, sun and moon sizes), lighting (Lighting properties), atmosphere (an Atmosphere's properties;
	-- the lobby has none, so its fog shows) and grade (the Grade ColorCorrectionEffect's properties).
	LobbyPlace = 83850065815448, -- the experience's start place
	Missions = {
		{ id = 1, name = "Forest Path", folder = "Mission1B", keys = 2, keyObjective = "Collect 2 Golden Keys", objective = "Defeat the Crystal Guardian", place = 0, firstBonus = 150, bonus = 50,
			look = { -- a soft, clear afternoon in a magical wood: the place's lighting until 2026-12-11
				sky = { -- "Scandinavian Cliff Sky", Creator Store asset 131901020859521
					Bk = "rbxassetid://112787460200811", Dn = "rbxassetid://81076181399899", Ft = "rbxassetid://124332264322305",
					Lf = "rbxassetid://120510427829268", Rt = "rbxassetid://94336775240103", Up = "rbxassetid://112359760975211",
					sun = 0, moon = 0,
				},
				lighting = {
					ClockTime = 15.6, GeographicLatitude = 28, Brightness = 2.6,
					Ambient = Color3.fromRGB(96, 98, 112), OutdoorAmbient = Color3.fromRGB(140, 146, 160),
					ColorShift_Bottom = Color3.fromRGB(0, 0, 0), ColorShift_Top = Color3.fromRGB(0, 0, 0),
					EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.2, ShadowSoftness = 0.25,
				},
				atmosphere = { -- a lilac-blue haze swallows long views through the trunks
					Density = 0.42, Offset = 0.25, Color = Color3.fromRGB(214, 222, 240), Decay = Color3.fromRGB(130, 150, 160),
					Glare = 0.15, Haze = 1.2,
				},
				grade = { Brightness = 0, Contrast = 0.05, Saturation = 0 },
			} },
		{ id = 2, name = "Whispering Mire", folder = "Mission2", keys = 3, keyObjective = "Collect 3 Golden Keys", objective = "Defeat the Mycelium Overlord", place = 0, firstBonus = 300, bonus = 120 },
	},

	-- The Battle Arena (wiki/concepts/battle-arena.md): players fight each other inside its ring; outside it is the safe
	-- zone. It is part of this place (studio/build_arena.luau, Map.Arena), so the players of one lobby server meet there.
	-- damage multiplies every spell hit on a player (players have 100 health; the numbers were made for enemies); cc
	-- shortens the slows, stuns and dazes a player suffers; killCredit is how long a hit still earns the kill.
	-- look is what the client shows there instead of the lobby's sky and lighting (MissionLook.luau).
	Arena = {
		name = "Battle Arena",
		maxPlayers = 10, -- the most in the arena at once; the top of the screen has a slot for each
		damage = 0.5,
		cc = 0.5,
		killCredit = 10, -- seconds
		look = { -- a bright night under a purple starry sky, as in the owner's concept
			sky = { -- "Purple Space Sky Galaxy Night Skybox Stars Dark HD", Creator Store asset 138820118883293
				Bk = "rbxassetid://14543264135", Dn = "rbxassetid://14543358958", Ft = "rbxassetid://14543257810",
				Lf = "rbxassetid://14543275895", Rt = "rbxassetid://14543280890", Up = "rbxassetid://14543371676",
				sun = 0, moon = 8,
			},
			lighting = {
				ClockTime = 0.3, GeographicLatitude = 20, Brightness = 3, ExposureCompensation = 0.7,
				Ambient = Color3.fromRGB(150, 140, 180), OutdoorAmbient = Color3.fromRGB(176, 166, 206),
				ColorShift_Bottom = Color3.fromRGB(0, 0, 0), ColorShift_Top = Color3.fromRGB(130, 120, 170),
				EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.3, ShadowSoftness = 0.4,
			},
			atmosphere = { Density = 0.24, Offset = 0.1, Color = Color3.fromRGB(150, 120, 210), Decay = Color3.fromRGB(80, 56, 140), Glare = 0, Haze = 1.1 },
			grade = { Brightness = 0.02, Contrast = 0.12, Saturation = 0.18, TintColor = Color3.fromRGB(248, 244, 255) },
		},
	},
}

function Config.xpNeeded(level)
	return 40 + level * 20
end

local byId = {}
for _, item in ipairs(Config.Equipment) do
	byId[item.id] = item
end

-- The mission this server is for, or nil in a lobby server. A mission server is a mission's own place, or (since
-- 2026-12-12) a reserved server of this place that a lobby sent one player to: the server marks it with the workspace's
-- MissionServer attribute once its player arrives, and the player's client knows from the teleport data it came with.
function Config.missionHere()
	for _, mission in ipairs(Config.Missions) do
		if mission.place ~= 0 and mission.place == game.PlaceId then
			return mission
		end
	end
	local id = workspace:GetAttribute("MissionServer")
	if id == nil and game:GetService("RunService"):IsClient() then
		local ok, data = pcall(function()
			return game:GetService("TeleportService"):GetLocalPlayerTeleportData()
		end)
		id = ok and type(data) == "table" and data.mission or nil
	end
	return type(id) == "number" and Config.Missions[id] or nil
end

-- The equipment entry with this id, or nil.
function Config.item(id)
	return byId[id]
end

-- The coin pack with this id ("Chest") or developer product id, or nil. Product id 0 (not made yet) finds nothing.
function Config.coinPack(key)
	for _, pack in ipairs(Config.CoinPacks) do
		if pack.id == key or (type(key) == "number" and key ~= 0 and pack.productId == key) then
			return pack
		end
	end
	return nil
end

-- Whether this Roblox user id is in Config.Admins.
function Config.isAdmin(userId)
	return table.find(Config.Admins, userId) ~= nil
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
