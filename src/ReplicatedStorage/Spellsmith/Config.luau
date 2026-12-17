-- Balance and progression knobs for the Spellsmith POC. All values are starting points.
local Config = {
	MaxMana = 100,
	ManaRegen = 12, -- per second

	-- A player's walking speed, studs a second (since 2026-12-14, the owner: "run a bit faster ... 50% faster"; Roblox's
	-- default 16 before). The server sets it on every character (Main) and puts it back after a slow (EnemyService for
	-- the Frost Slime's chill and Mission 3's spores, ArenaService for a spell's slow). Levitation floats at a cape's
	-- `speed` times it, so floating is faster by the same share.
	WalkSpeed = 24,
	SlowedWalkSpeed = 13.5, -- chilled (near a Frost Slime) or spored (Mission 3's clouds and snares): 9 of 16 before

	-- The teleport (Q, or the round button), in place of the dash since 2026-12-11 (Teleport.luau). In the Battle Arena
	-- its cooldown is Arena.teleportCooldown (Config.teleportCooldown): there it is an escape from other wizards.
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
	-- Levitation, a wizard cape's gift (since 2026-12-13; Levitation.luau on clients, CapeService on the server): a second
	-- press of Jump soon after the first lifts the wearer LevitateHeight studs above the floor they left (never more
	-- above where they are), where they float and move for their cape's `float` seconds at its `speed` times their
	-- walking speed, then sink gently back down. Each cape's numbers are in Capes below.
	LevitateHeight = 7.5, -- studs from the floor left to the feet: under the lobby wall's 9.8, a little over a jump
	LevitateRise = 14, -- studs a second at most, going up (about 0.4 s from a jump)
	LevitateSink = 10, -- studs a second at most, going down as it ends: a soft landing
	LevitateDoubleTap = 0.4, -- seconds between the two presses of Jump
	LevitateLandGuard = 0.45, -- seconds after lift-off before another press of Jump lands early (since 2026-12-14)

	-- Loading screens (LoadingScreen.luau, wiki/concepts/missions.md): the least time one stays up, on joining and on every
	-- trip (since 2026-12-12). It stays longer while the world round the player streams in.
	LoadingMinSeconds = 5,

	MaxCastRange = 60, -- how far from the caster a placed spell (Burst, Vortex, Meteor, Rain) can land
	-- Aiming in three dimensions (since 2026-12-14; SpellService's aimDir): a bolt or a beam cast at an enemy or a wizard
	-- goes to the middle of its body, up or down to AimPitch degrees; cast at the ground it keeps its height over the
	-- ground (AimChest studs for a bolt, and for a caster in the air that much and a little more over the aimed spot),
	-- along a slope of up to AimSlope degrees. A bolt cast at a moving target is led: aimed where the target will be if
	-- it keeps going, up to AimLead seconds ahead (a target that turns, jumps or teleports is missed).
	AimChest = 2,
	AimPitch = 60,
	AimSlope = 35,
	AimLead = 0.75,
	BeamTurn = 70, -- degrees a second a firing beam swings after its caster's aim, unless its behavior names its own `turn`
	AimRate = 0.1, -- seconds between the aim updates a client sends while its beam fires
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
	StartCoins = 0, -- a new player's purse: every coin is earned, from Stage 1 on (250 until 2026-12-15, for the first wand and a rune)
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

	-- The wizard capes (wiki/entities/wizard-capes.md): twenty tiers, I to XX, bought with coins (tier I free) from their
	-- level and, from tier XIV, a number of rebirths; kept for good, worn one at a time. id names the model in
	-- ServerStorage.Spellsmith.Capes and the hall's stand Stand_<id>; circle is the magic circle (MagicCircles.DESIGNS) under
	-- a levitating wearer and a cape on show, color and accent tint it, the sparkles and the trail. damage is the percent
	-- it adds to its wearer's spell damage and health the health it adds (wiki/concepts/player-stats.md). Levitation:
	-- float seconds afloat, speed times the wearer's walking speed while afloat, cooldown seconds from one lift-off to the
	-- next, trail how strong the trail it leaves is (0 none, 1 the strongest). resist: percent taken off the damage of a
	-- spell or enemy attack of that element; resistAll: off every other element's. rarity colours its name (Rarities).
	-- Looks (moving parts, particles) are in CapeLooks.luau.
	Capes = {
		{ id = "Wanderer", tier = "I", name = "Wanderer's Cloak", price = 0, level = 1, rebirths = 0, rarity = "Common", circle = "terra",
			color = Color3.fromRGB(196, 150, 98), accent = Color3.fromRGB(236, 214, 170), damage = 2, health = 5,
			float = 4, speed = 1.0, cooldown = 9, trail = 0, resist = {} },
		{ id = "Ember", tier = "II", name = "Ember Cloak", price = 400, level = 2, rebirths = 0, rarity = "Common", circle = "solar",
			color = Color3.fromRGB(255, 110, 40), accent = Color3.fromRGB(255, 214, 110), damage = 4, health = 10,
			float = 4.5, speed = 1.0, cooldown = 8.5, trail = 0.25, resist = { Fire = 20 } },
		{ id = "Frost", tier = "III", name = "Frostweave Cape", price = 800, level = 3, rebirths = 0, rarity = "Common", circle = "frost",
			color = Color3.fromRGB(110, 200, 255), accent = Color3.fromRGB(230, 250, 255), damage = 6, health = 15,
			float = 4.5, speed = 1.05, cooldown = 8, trail = 0.3, resist = { Frost = 25 } },
		{ id = "Wildwood", tier = "IV", name = "Wildwood Mantle", price = 1400, level = 5, rebirths = 0, rarity = "Uncommon", circle = "grove",
			color = Color3.fromRGB(120, 200, 70), accent = Color3.fromRGB(255, 236, 130), damage = 8, health = 20,
			float = 5, speed = 1.1, cooldown = 8, trail = 0.35, resist = { Nature = 30, Earth = 10 } },
		{ id = "Astral", tier = "V", name = "Astral Mantle", price = 2200, level = 7, rebirths = 0, rarity = "Uncommon", circle = "astral",
			color = Color3.fromRGB(150, 110, 255), accent = Color3.fromRGB(255, 222, 140), damage = 10, health = 25,
			float = 5.5, speed = 1.15, cooldown = 7.5, trail = 0.5, resist = { Arcane = 30, Light = 10, Shadow = 10 } },
		{ id = "Storm", tier = "VI", name = "Stormcaller Cloak", price = 3200, level = 9, rebirths = 0, rarity = "Uncommon", circle = "storm",
			color = Color3.fromRGB(130, 190, 255), accent = Color3.fromRGB(235, 245, 255), damage = 13, health = 30,
			float = 5.5, speed = 1.4, cooldown = 7, trail = 0.6, resist = { Lightning = 35, Wind = 20 } },
		{ id = "Tide", tier = "VII", name = "Tidecaller Cape", price = 4500, level = 11, rebirths = 0, rarity = "Rare", circle = "tide",
			color = Color3.fromRGB(40, 190, 210), accent = Color3.fromRGB(220, 250, 255), damage = 16, health = 35,
			float = 7, speed = 1.15, cooldown = 7, trail = 0.6, resist = { Water = 35, Fire = 15, Frost = 15 } },
		{ id = "Holo", tier = "VIII", name = "Holo Mantle", price = 6500, level = 13, rebirths = 0, rarity = "Rare", circle = "astral",
			color = Color3.fromRGB(170, 220, 255), accent = Color3.fromRGB(255, 190, 240), damage = 19, health = 40,
			float = 6.5, speed = 1.3, cooldown = 6.5, trail = 0.8, resist = { Light = 40 }, resistAll = 10 },
		{ id = "Void", tier = "IX", name = "Void Shroud", price = 9000, level = 16, rebirths = 0, rarity = "Rare", circle = "umbra",
			color = Color3.fromRGB(150, 70, 255), accent = Color3.fromRGB(240, 200, 255), damage = 22, health = 45,
			float = 7, speed = 1.4, cooldown = 6, trail = 0.9, resist = { Shadow = 50 }, resistAll = 20 },
		{ id = "Chrono", tier = "X", name = "Chrono Mantle", price = 12500, level = 20, rebirths = 0, rarity = "Epic", circle = "dawn",
			color = Color3.fromRGB(255, 196, 80), accent = Color3.fromRGB(150, 235, 255), damage = 25, health = 50,
			float = 8, speed = 1.5, cooldown = 5, trail = 1, resist = {}, resistAll = 35 },
		-- tiers XI to XX (2026-12-14): cloth that glows by itself in gradients, the higher ones with moving parts
		{ id = "Sakura", tier = "XI", name = "Sakura Mantle", price = 15000, level = 23, rebirths = 0, rarity = "Epic", circle = "grove",
			color = Color3.fromRGB(255, 150, 200), accent = Color3.fromRGB(255, 236, 246), damage = 29, health = 60,
			float = 8.5, speed = 1.5, cooldown = 5, trail = 1, resist = { Nature = 50, Water = 30 }, resistAll = 25 },
		{ id = "Phoenix", tier = "XII", name = "Phoenix Plume", price = 19000, level = 26, rebirths = 0, rarity = "Epic", circle = "solar",
			color = Color3.fromRGB(255, 110, 30), accent = Color3.fromRGB(255, 220, 110), damage = 33, health = 70,
			float = 8.5, speed = 1.6, cooldown = 4.8, trail = 1, resist = { Fire = 55 }, resistAll = 27 },
		{ id = "Aurora", tier = "XIII", name = "Aurora Veil", price = 24000, level = 29, rebirths = 0, rarity = "Legendary", circle = "frost",
			color = Color3.fromRGB(60, 230, 200), accent = Color3.fromRGB(200, 140, 255), damage = 37, health = 80,
			float = 9, speed = 1.55, cooldown = 4.6, trail = 1, resist = { Frost = 55, Light = 35 }, resistAll = 28 },
		{ id = "Abyss", tier = "XIV", name = "Abyssal Leviathan", price = 30000, level = 32, rebirths = 1, rarity = "Legendary", circle = "tide",
			color = Color3.fromRGB(60, 230, 230), accent = Color3.fromRGB(150, 120, 255), damage = 41, health = 90,
			float = 9, speed = 1.6, cooldown = 4.4, trail = 1, resist = { Water = 60, Shadow = 35 }, resistAll = 30 },
		{ id = "Dragon", tier = "XV", name = "Dragonscale Mantle", price = 38000, level = 35, rebirths = 1, rarity = "Legendary", circle = "solar",
			color = Color3.fromRGB(60, 210, 120), accent = Color3.fromRGB(255, 140, 40), damage = 46, health = 100,
			float = 9, speed = 1.65, cooldown = 4.2, trail = 1, resist = { Earth = 60, Fire = 40 }, resistAll = 31 },
		{ id = "Geode", tier = "XVI", name = "Amethyst Geode", price = 48000, level = 38, rebirths = 2, rarity = "Legendary", circle = "terra",
			color = Color3.fromRGB(180, 100, 255), accent = Color3.fromRGB(255, 200, 255), damage = 51, health = 115,
			float = 9.5, speed = 1.65, cooldown = 4, trail = 1, resist = { Arcane = 60, Earth = 40 }, resistAll = 33 },
		{ id = "Phantom", tier = "XVII", name = "Phantom Veil", price = 60000, level = 41, rebirths = 2, rarity = "Mythic", circle = "umbra",
			color = Color3.fromRGB(120, 240, 230), accent = Color3.fromRGB(190, 150, 255), damage = 56, health = 130,
			float = 9.5, speed = 1.7, cooldown = 3.8, trail = 1, resist = { Shadow = 60, Arcane = 40 }, resistAll = 34 },
		{ id = "Eclipse", tier = "XVIII", name = "Solar Eclipse", price = 75000, level = 44, rebirths = 3, rarity = "Mythic", circle = "dawn",
			color = Color3.fromRGB(255, 190, 60), accent = Color3.fromRGB(255, 110, 40), damage = 62, health = 145,
			float = 10, speed = 1.7, cooldown = 3.6, trail = 1, resist = { Light = 60, Shadow = 50 }, resistAll = 36 },
		{ id = "Nebula", tier = "XIX", name = "Nebula Sovereign", price = 95000, level = 47, rebirths = 4, rarity = "Mythic", circle = "astral",
			color = Color3.fromRGB(220, 90, 230), accent = Color3.fromRGB(80, 210, 240), damage = 68, health = 160,
			float = 10, speed = 1.75, cooldown = 3.4, trail = 1, resist = { Arcane = 65, Light = 45 }, resistAll = 38 },
		{ id = "Archmage", tier = "XX", name = "Archmage Regalia", price = 120000, level = 50, rebirths = 5, rarity = "Mythic", circle = "astral",
			color = Color3.fromRGB(190, 130, 255), accent = Color3.fromRGB(255, 212, 100), damage = 75, health = 180,
			float = 10, speed = 1.8, cooldown = 3.2, trail = 1, resist = {}, resistAll = 45 },
	},
	-- the colour of each rarity's name, on the stands' cards and in the cape viewer (CapeViewer.luau)
	Rarities = {
		Common = Color3.fromRGB(200, 200, 214), Uncommon = Color3.fromRGB(120, 226, 110), Rare = Color3.fromRGB(86, 176, 255),
		Epic = Color3.fromRGB(190, 116, 255), Legendary = Color3.fromRGB(255, 192, 64), Mythic = Color3.fromRGB(255, 86, 146),
	},
	CapeRange = 40, -- buying or wearing one works within this distance of its stand in the hall (since 2026-12-14; 14 at
	-- the old podium): the cape viewer opens from the stand and the cape's own button, so the player stands at it
	-- (since 2026-12-16 an owned cape can also be put on anywhere from the Wizard Gear window)

	-- Enchanting (wiki/concepts/gear-and-enchanting.md, since 2026-12-16): every gear slot has its own level, +0 to max,
	-- kept when a better item goes into the slot. weapon: what one level of a weapon slot adds while its wand or staff is
	-- in hand (damage: percent more spell damage; mana); cape: what one level of the Cape slot adds while a cape is worn
	-- (health; defense: percent off every hit). Reaching level L costs coins x L x L coins and essence x L essence
	-- (Config.enchantCost). grades: the looks a slot's item takes on, each from its first level (Config.enchantGrade).
	Enchant = {
		max = 20,
		weapon = { damage = 4, mana = 3 },
		cape = { health = 12, defense = 1 },
		coins = 40,
		essence = 10,
		grades = {
			{ from = 1, name = "Enchanted", color = Color3.fromRGB(206, 186, 255) },
			{ from = 5, name = "Glowing", color = Color3.fromRGB(110, 205, 255) },
			{ from = 10, name = "Radiant", color = Color3.fromRGB(196, 120, 255) },
			{ from = 15, name = "Blazing", color = Color3.fromRGB(255, 196, 70) },
			{ from = 20, name = "Ascended", color = Color3.fromRGB(255, 120, 180) },
		},
		-- each wand's and staff's aura colours (since 2026-12-16; EnchantAura.luau): its own colour, taken from its crystals
		-- and its effects, and a second for its ribbons, motes and flare, so no two items look alike. A cape's are its
		-- color and accent (Capes below).
		colors = {
			Wand01 = { Color3.fromRGB(196, 130, 255), Color3.fromRGB(255, 214, 150) }, -- Set Spark: lilac, wood gold
			Wand02 = { Color3.fromRGB(100, 175, 255), Color3.fromRGB(205, 240, 255) }, -- Bound Amethyst: azure, pale ice
			Wand03 = { Color3.fromRGB(110, 245, 175), Color3.fromRGB(215, 255, 230) }, -- Suspended Focus: mint
			Wand04 = { Color3.fromRGB(240, 110, 255), Color3.fromRGB(255, 214, 140) }, -- Twin Satellites: magenta, gold
			Wand05 = { Color3.fromRGB(255, 140, 200), Color3.fromRGB(255, 240, 200) }, -- Crowned Star: rose, starlight
			Staff01 = { Color3.fromRGB(160, 95, 255), Color3.fromRGB(231, 198, 255) }, -- Walnut Crook: violet, lavender
			Staff02 = { Color3.fromRGB(110, 220, 255), Color3.fromRGB(235, 250, 255) }, -- Silver Horns: ice cyan, white
			Staff03 = { Color3.fromRGB(60, 225, 110), Color3.fromRGB(255, 226, 150) }, -- Sunwheel: emerald, sun gold
			Staff04 = { Color3.fromRGB(255, 140, 30), Color3.fromRGB(255, 214, 140) }, -- Jeweled Crescent: amber, pale gold
			Staff05 = { Color3.fromRGB(255, 200, 80), Color3.fromRGB(110, 130, 255) }, -- Astral Compass: gold, night blue
		},
	},
	-- Essence (since 2026-12-16): enchanting's currency, earned in play and never sold. Every enemy pays enemy (a boss
	-- boss) times its strength, rounded, at least 1 (a tower stage's strength; 1 in a mission; summons pay none); a tower
	-- stage's first clear pays clear + perStage x the stage, times bossClear on a boss stage. Since 2026-12-17 missions pay
	-- it too: their enemies, their completion (a mission's firstEssence the first time, essence after) and a Reward Vault's
	-- hoard (vaultEssence).
	Essence = { enemy = 1, boss = 20, clear = 5, perStage = 1, bossClear = 3 },

	-- A player's stats (wiki/concepts/player-stats.md, since 2026-12-14; Stats.luau works them out on server and client):
	-- health is Roblox's MaxHealth, mana the pool spells cost, regen its refill a second; levels and rebirths grow them.
	Stats = {
		health = 100, healthPerLevel = 4, healthPerRebirth = 25, -- +4 health a level above 1, +25 a rebirth
		manaPerLevel = 2, manaPerRebirth = 10, -- on top of MaxMana and the item in hand's mana
		regenPerLevel = 0.1, -- mana a second added to ManaRegen a level above 1
	},
	-- Rebirth (wiki/concepts/rebirths.md, since 2026-12-14): at level baseLevel + levelStep x rebirths a player may be reborn:
	-- back to level 1 with XP 0, keeping coins, items, runes, spells and capes, for good bonuses each time: damage, coins
	-- and xp are percents added per rebirth (health and mana per rebirth are in Stats). The top capes want rebirths.
	Rebirth = { max = 10, baseLevel = 25, levelStep = 5, damage = 10, coins = 25, xp = 20 },

	-- The game passes (wiki/concepts/shop.md, since 2026-12-14): bought once with Robux, kept for good. passId is the pass
	-- on Roblox and productId (potions, bundles) the developer product, made on 2026-12-14 by tools/store_products.py at a
	-- fixed price; 0 for one not made yet (the shop shows it; Studio grants it for the playtest, a live server says
	-- "Coming soon"). Each pass's perk is applied where named in its comment.
	Passes = {
		{ id = "VIP", name = "VIP", robux = 349, passId = 2121823281, tag = "MOST POPULAR", -- Stats.luau, Rewards (daily), NamePlates
			perks = { "+25% coins and XP from everything", "A golden VIP crown over your name", "Double daily login rewards" } },
		{ id = "Coins2x", name = "2x Coins", robux = 249, passId = 2120491493, -- Stats.luau
			perks = { "Double coins from enemies, missions and quests", "Stacks with potions and VIP" } },
		{ id = "XP2x", name = "2x XP", robux = 199, passId = 2122273466, -- Stats.luau
			perks = { "Double XP from everything", "Level up and rebirth twice as fast" } },
		{ id = "Holster", name = "Arcane Holster", robux = 129, passId = 2121871462, -- Config.carryLimit
			perks = { "Carry one more wand or staff", "Swap between three items with R" } },
		{ id = "SkyWalker", name = "Sky Walker", robux = 99, passId = 2121163136, tag = "NEW", -- Config.levitation
			perks = { "Levitate 3 seconds longer", "Levitation cooldown 2 seconds shorter" } },
	},
	-- Potions (developer products, bought as often as wanted): 2x coins or XP for `minutes` of play (the time counts down only
	-- while the player is in the game; a second potion adds its minutes).
	Boosts = {
		{ id = "Coins30", name = "Coin Potion", kind = "coins", minutes = 30, robux = 39, productId = 3745730924 },
		{ id = "XP30", name = "XP Potion", kind = "xp", minutes = 30, robux = 29, productId = 3745731132 },
		{ id = "Mega", name = "Mega Potion", kind = "both", minutes = 120, robux = 149, productId = 3745731343, tag = "BEST VALUE" },
	},
	-- Bundles (developer products, each bought once): coins, a cape given at once whatever the player's level, and both
	-- potions' minutes. worth is what the parts would cost bought alone, in Robux, for the card.
	Bundles = {
		{ id = "Starter", name = "Starter Pack", robux = 99, productId = 3745731508, coins = 3000, cape = "Frost", boost = 30, worth = 320, tag = "80% OFF" },
		{ id = "Hero", name = "Hero Bundle", robux = 399, productId = 3745731700, coins = 10000, cape = "Storm", boost = 60, worth = 900 },
		{ id = "Legend", name = "Legend Bundle", robux = 999, productId = 3745731888, coins = 30000, cape = "Void", boost = 180, worth = 2400, tag = "BEST VALUE" },
	},

	-- Daily login rewards (wiki/concepts/daily-rewards.md, since 2026-12-14): one a day (UTC), day 1 to 7 and round again; a
	-- missed day starts again at day 1. VIP doubles the coins. boost: a potion's kind and minutes.
	Daily = {
		{ coins = 250 }, { coins = 400 }, { boost = "xp", minutes = 20 }, { coins = 750 },
		{ coins = 1000 }, { boost = "coins", minutes = 20 }, { coins = 2500 },
	},
	-- Playtime gifts: one visit's minutes played open these in turn (counted again on every visit)
	Gifts = {
		{ minutes = 2, coins = 100 }, { minutes = 5, coins = 200 }, { minutes = 10, boost = "xp", boostMinutes = 10 },
		{ minutes = 15, coins = 400 }, { minutes = 25, coins = 600 }, { minutes = 40, boost = "coins", boostMinutes = 15 },
		{ minutes = 60, coins = 1500 },
	},
	-- Daily quests: QuestsPerDay of these each day (UTC), picked and sized for each player by the day; done ones pay their
	-- coins and XP when claimed, all three QuestBonus more. what: the counter they read (RewardsService).
	Quests = {
		{ id = "defeat", text = "Defeat %d enemies", goals = { 15, 25, 40 }, coins = 400, xp = 200 },
		{ id = "mission", text = "Complete %d missions", goals = { 1, 2 }, coins = 600, xp = 400 },
		{ id = "cast", text = "Cast %d spells", goals = { 50, 100 }, coins = 300, xp = 150 },
		{ id = "earn", text = "Earn %d coins", goals = { 600, 1200 }, coins = 350, xp = 150 },
		{ id = "levitate", text = "Levitate %d times", goals = { 8, 15 }, coins = 250, xp = 120 },
		{ id = "boss", text = "Defeat %d boss", goals = { 1 }, coins = 500, xp = 300 },
		{ id = "arena", text = "Score %d arena kills", goals = { 2, 4 }, coins = 500, xp = 250 },
		{ id = "chest", text = "Open %d key chests", goals = { 2, 4 }, coins = 350, xp = 150 },
	},
	QuestsPerDay = 3,
	QuestBonus = { coins = 600, xp = 300 },
	-- Codes to type in the Codes window, each once per player (upper case here; typed in any case)
	Codes = {
		RELEASE = { coins = 500 },
		SPELLSMITH = { coins = 1000 },
		CAPES = { boost = "coins", minutes = 15 },
		ARCHMAGE = { coins = 750, boost = "xp", minutes = 15 },
	},
	-- Playing together: each friend in the server adds friendBonus percent coins and XP (up to friendMax friends), Roblox
	-- Premium adds premiumBonus, being in the group groupId (0: no group yet, nothing shown) adds groupBonus to coins. An
	-- invite that brings a friend in for the first time pays the inviter inviteReward and the friend invitedReward.
	Social = { friendBonus = 10, friendMax = 4, premiumBonus = 10, groupId = 0, groupBonus = 10, inviteReward = 1000, invitedReward = 500 },
	-- The lobby's leaderboards (LeaderboardService): refreshed every `refresh` seconds, the top `size` shown
	Boards = { refresh = 90, size = 10 },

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
			firstEssence = 30, essence = 10,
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
		-- its map is built by studio/build_mission2.luau since 2026-12-13 (wiki/entities/mission-2-map.md)
		{ id = 2, name = "Whispering Mire", folder = "Mission2", keys = 3, keyObjective = "Collect 3 Golden Keys", objective = "Defeat the Mycelium Overlord", place = 0, firstBonus = 300, bonus = 120,
			firstEssence = 45, essence = 15,
			look = { -- a warm sunset over a misty mire, the mushrooms and lamps glowing (since 2026-12-13)
				sky = { -- "Simple Sunset Sky", Creator Store asset 82796424171704
					Bk = "rbxassetid://116125630991600", Dn = "rbxassetid://129095827049856", Ft = "rbxassetid://102861865671030",
					Lf = "rbxassetid://101856865035667", Rt = "rbxassetid://91813273790778", Up = "rbxassetid://72828282060364",
					sun = 0, moon = 0,
				},
				lighting = {
					ClockTime = 17.3, GeographicLatitude = 30, Brightness = 2.1, ExposureCompensation = -0.15,
					Ambient = Color3.fromRGB(112, 106, 124), OutdoorAmbient = Color3.fromRGB(154, 144, 156),
					ColorShift_Bottom = Color3.fromRGB(0, 0, 0), ColorShift_Top = Color3.fromRGB(255, 186, 140),
					EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.3, ShadowSoftness = 0.3,
				},
				atmosphere = { Density = 0.3, Offset = 0.18, Color = Color3.fromRGB(196, 184, 196), Decay = Color3.fromRGB(120, 116, 150), Glare = 0.25, Haze = 1.5 },
				grade = { Brightness = 0, Contrast = 0.08, Saturation = 0.04, TintColor = Color3.fromRGB(255, 246, 240) },
			} },
		-- since 2026-12-13 (wiki/entities/mission-3-map.md): its map is built by studio/build_mission3.luau. vaultCoins: what
		-- the Reward Vault's chest pays each player once a run, after the boss; chests: what the key chests' wards are
		-- called when they break
		{ id = 3, name = "Crystal Spore Grotto", folder = "Mission3", keys = 3, keyObjective = "Collect 3 Golden Keys", objective = "Defeat the Crystalline Spore Behemoth", place = 0, firstBonus = 450, bonus = 180,
			vaultCoins = 100, vaultEssence = 15, chests = { "Spore Marsh", "Crawler Quarry", "Crystal Caverns" },
			firstEssence = 60, essence = 20,
			look = { -- a bright magical night over a glowing grotto: the Battle Arena's starry sky and light, a lilac haze
				sky = { -- "Purple Space Sky Galaxy Night Skybox Stars Dark HD", Creator Store asset 138820118883293
					Bk = "rbxassetid://14543264135", Dn = "rbxassetid://14543358958", Ft = "rbxassetid://14543257810",
					Lf = "rbxassetid://14543275895", Rt = "rbxassetid://14543280890", Up = "rbxassetid://14543371676",
					sun = 0, moon = 8,
				},
				lighting = {
					ClockTime = 0.3, GeographicLatitude = 20, Brightness = 3, ExposureCompensation = 0.75,
					Ambient = Color3.fromRGB(152, 144, 184), OutdoorAmbient = Color3.fromRGB(180, 170, 210),
					ColorShift_Bottom = Color3.fromRGB(0, 0, 0), ColorShift_Top = Color3.fromRGB(130, 120, 170),
					EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.3, ShadowSoftness = 0.4,
				},
				atmosphere = { Density = 0.22, Offset = 0.1, Color = Color3.fromRGB(150, 128, 210), Decay = Color3.fromRGB(84, 64, 146), Glare = 0, Haze = 1.1 },
				grade = { Brightness = 0.02, Contrast = 0.1, Saturation = 0.2, TintColor = Color3.fromRGB(248, 244, 255) },
			} },
		-- since 2026-12-17 (wiki/entities/mission-4-map.md): the Frostfire Necropolis, built by studio/build_mission4.luau
		-- after Layout B, a citadel hub with wings round it. boss: the kind whose fall completes the run (here the Glacial
		-- Titan and the Pyroclastic Djinn guard keys, bosses too); texts: the lines of its puzzle, its vault and its hoard
		{ id = 4, name = "Frostfire Necropolis", folder = "Mission4", keys = 3, keyObjective = "Collect 3 Golden Keys", objective = "Defeat the Soulreaver Lich", place = 0, firstBonus = 650, bonus = 260,
			boss = "SoulreaverLich",
			vaultCoins = 150, vaultEssence = 25, chests = { "Titan's Throne", "Djinn's Forge", "Frozen Crypt" },
			firstEssence = 80, essence = 30,
			texts = {
				puzzleIntro = "The Frozen Crypt! Turn the three sluice gates (E) to lead the lava to its door of ice.",
				puzzleSolved = "The ice door melts! The Frozen Crypt lies open.",
				vaultOpen = "The Lich is destroyed! The Reward Vault opens: claim the hoard, then step through the portal.",
				hoard = "The Lich's hoard",
			},
			look = { -- a frozen night under a green aurora: Mission 3's starry sky, a cold teal light, and the aurora's
				-- curtains, which MissionLook draws in the sky round the map (aurora: its centre)
				sky = { -- "Purple Space Sky Galaxy Night Skybox Stars Dark HD", Creator Store asset 138820118883293
					Bk = "rbxassetid://14543264135", Dn = "rbxassetid://14543358958", Ft = "rbxassetid://14543257810",
					Lf = "rbxassetid://14543275895", Rt = "rbxassetid://14543280890", Up = "rbxassetid://14543371676",
					sun = 0, moon = 10,
				},
				lighting = {
					ClockTime = 0.1, GeographicLatitude = 24, Brightness = 2.8, ExposureCompensation = 0.7,
					Ambient = Color3.fromRGB(132, 156, 168), OutdoorAmbient = Color3.fromRGB(160, 190, 200),
					ColorShift_Bottom = Color3.fromRGB(0, 0, 0), ColorShift_Top = Color3.fromRGB(110, 180, 160),
					EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.35, ShadowSoftness = 0.4,
				},
				atmosphere = { Density = 0.18, Offset = 0.08, Color = Color3.fromRGB(120, 176, 176), Decay = Color3.fromRGB(56, 112, 122), Glare = 0, Haze = 1.1 },
				grade = { Brightness = 0.02, Contrast = 0.1, Saturation = 0.15, TintColor = Color3.fromRGB(240, 252, 250) },
				aurora = { centre = Vector3.new(12000, 0, -3000) },
			} },
	},

	-- The Battle Arena (wiki/concepts/battle-arena.md): players fight each other inside its ring; outside it is the safe
	-- zone. It is part of this place (studio/build_arena.luau, Map.Arena), so the players of one lobby server meet there.
	-- damage multiplies every spell hit on a player (the numbers were made for enemies); cc shortens the slows, cracks,
	-- soaks and dazes a player suffers; killCredit is how long a hit still earns the kill.
	-- look is what the client shows there instead of the lobby's sky and lighting (MissionLook.luau).
	Arena = {
		name = "Battle Arena",
		maxPlayers = 10, -- the most in the arena at once; the top of the screen has a slot for each
		damage = 0.75, -- 0.5 until 2026-12-14: fights between equal wizards took 10 to 25 bolts
		cc = 0.5,
		-- since 2026-12-14: the item's defense, the cape's resistance and the shield together take at most this share off
		-- a spell's hit on a player (a top cape, staff and shield together took 87% off)
		maxReduction = 0.7,
		-- since 2026-12-14, a stun on a player (wiki/concepts/battle-arena.md): it lasts its spell's full time (not cc's
		-- share), at most stunMax seconds; while it lasts they cannot move, jump, cast, teleport or levitate (the Stunned
		-- attribute), and for stunImmunity seconds after it ends they cannot be stunned again, so no chain of stuns holds
		-- a wizard down
		stunMax = 2,
		stunImmunity = 4,
		pullSpeed = 22, -- studs a second a vortex or Gravity drags a player to its middle (15 until 2026-12-14)
		teleportCooldown = 5, -- seconds between teleports for a wizard in the arena (Config.TeleportCooldown elsewhere)
		killCredit = 10, -- seconds
		-- the safe zone's spawn pads heal (since 2026-12-13): a player standing on one gets back this share of their
		-- health a second, within radius studs of its middle; not within `after` seconds of taking or dealing a spell's
		-- hit (since 2026-12-14), so stepping out of the ring is a retreat, not a refill in the middle of a fight
		heal = { radius = 6.5, rate = 0.2, after = 5 },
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

	-- The first minute's funnel (wiki/concepts/onboarding.md, since 2026-12-15): the steps a new player takes, in order,
	-- each logged once per player to Roblox's onboarding funnel (AnalyticsService:LogOnboardingFunnelStepEvent) with its
	-- number here, so the Creator Hub shows where new players stop. Only players who first join after it existed count.
	Funnel = { "joined", "firstCast", "firstKill", "stage1", "runePicked", "spellForged", "stage2", "stage5", "stage10" },

	-- The endless tower (wiki/concepts/endless-tower.md, since 2026-12-15): a chain of round arenas north of the lobby's
	-- bridge, one stage each, private to each player (its enemies belong to them alone). TowerStages.luau reads this.
	-- arenas: how many are built (studio/build_tower.luau); stage n is played in arena ((n - 1) % arenas) + 1, stronger
	-- each lap. open: the highest stage that can be entered. maxEnemies: the most enemies a player's stage holds at once
	-- (the boss and its summons included): a first guess until the trial at full load on a phone (the plan's Task 2).
	-- Sizes in studs: an arena's half-width (radius), the distance from one arena's centre to the next (pitch), a neck's
	-- width. ring: how far from the arena's middle the regular enemies go once out of the arena's caves (since
	-- 2026-12-15 they come out of caves: TowerService.luau); aggro and bossAggro: how far they see. growth: strength(n) =
	-- 1 + growth * (n - 1) multiplies an enemy's health, its hits, its coins and its XP. clear: a stage's first clear pays coins + coinsPerStage
	-- * n and xp + xpPerStage * n, times bossMult on a boss stage.
	Tower = {
		arenas = 60, -- 30 until 2026-12-16, when the Inferno, the Glacier and the Crypt brought three new bosses
		open = math.huge, -- every stage can be entered (10 while stages 11 to 30 waited for their bosses, 2026-12-15)
		maxEnemies = 8,
		radius = 48, pitch = 104, neck = 16, -- a neck is two 8-stud tiles wide (a boss's 12 passes)
		ring = 16, aggro = 36, bossAggro = 48, bossMinions = 3,
		growth = 0.03,
		clear = { coins = 20, coinsPerStage = 5, xp = 10, xpPerStage = 5, bossMult = 5 },
		-- each ten arenas: its look (studio/build_tower.luau) and the enemies it draws from, its boss at the tenth; a
		-- theme's own mix (below) when it has fewer than three kinds. The last three (since 2026-12-16,
		-- wiki/entities/tower-enemies.md): the Inferno's imps and their hulking kin under the Pyroclastic Djinn, the
		-- Glacier's ice trolls under the Glacial Titan, the Crypt's lesser liches with the two under the Soulreaver Lich.
		themes = {
			{ name = "Forest", enemies = { "GreenSlime", "FrostSlime", "Golem" }, boss = "Guardian" },
			{ name = "Mire", enemies = { "VenomSpitter", "SporeShaman", "MireBrute" }, boss = "MyceliumOverlord" },
			{ name = "Grotto", enemies = { "CrystalCrawler", "SporeStalker", "CrystalWingBat" }, boss = "SporeBehemoth" },
			{ name = "Inferno", enemies = { "CinderScamp", "CinderBrute" }, boss = "PyroclasticDjinn",
				mix = { { 3, 0 }, { 3, 1 }, { 2, 2 }, { 4, 1 }, { 3, 2 }, { 2, 3 }, { 4, 2 }, { 3, 3 }, { 2, 4 } } },
			{ name = "Glacier", enemies = { "FrostShardling", "FrostSlime", "CrystalCrawler" }, boss = "GlacialTitan" },
			{ name = "Crypt", enemies = { "CryptWraith", "CinderBrute", "FrostShardling" }, boss = "SoulreaverLich" },
		},
		-- stages 1 to 9 of a ten: how many of the theme's first, second and third enemy
		mix = { { 3, 0, 0 }, { 3, 1, 0 }, { 2, 2, 0 }, { 3, 2, 0 }, { 3, 1, 1 }, { 2, 2, 1 }, { 3, 2, 1 }, { 2, 3, 1 }, { 2, 2, 2 } },
		-- Stage 1's first clear offers one of these runes, free (the new first minute: wiki/concepts/onboarding.md); they
		-- float runeSpacing apart in the arena's middle and are taken by walking within runeReach of one. stoneReach: how
		-- near the jump stone a jump is obeyed. coverBeyond: a move farther than this is covered by the travel screen.
		firstRunes = { "Frost", "Burst", "Chain" }, runeSpacing = 10, runeReach = 4, stoneReach = 14, coverBeyond = 200,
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

-- The cape with this id, or nil.
for i, cape in ipairs(Config.Capes) do
	cape.n = i -- its place on the ladder, 1 to 20
end
function Config.capeIndex(id)
	local cape = Config.cape(id)
	return cape and cape.n or 0
end

-- A cape's levitation for a wearer, with the Sky Walker pass (skyWalker true): float seconds, cooldown seconds, speed.
function Config.levitation(cape, skyWalker)
	if not cape then
		return 0, math.huge, 1
	end
	if skyWalker then
		return cape.float + 3, math.max(2.5, cape.cooldown - 2), cape.speed
	end
	return cape.float, cape.cooldown, cape.speed
end

-- The teleport's cooldown for a wizard: the Battle Arena's while they are in it (inArena: their Arena attribute).
function Config.teleportCooldown(inArena)
	return if inArena then Config.Arena.teleportCooldown else Config.TeleportCooldown
end

-- The level a player with this many rebirths must reach to be reborn, or nil at the most rebirths.
function Config.rebirthLevel(rebirths)
	if rebirths >= Config.Rebirth.max then
		return nil
	end
	return Config.Rebirth.baseLevel + Config.Rebirth.levelStep * rebirths
end

local function finder(list, idField)
	return function(key)
		for _, entry in ipairs(list) do
			if entry.id == key or (type(key) == "number" and key ~= 0 and entry[idField] == key) then
				return entry
			end
		end
		return nil
	end
end
Config.pass = finder(Config.Passes, "passId") -- by id ("VIP") or game pass id
Config.boost = finder(Config.Boosts, "productId") -- by id or developer product id
Config.bundle = finder(Config.Bundles, "productId")

-- The cape with this id, or nil.
function Config.cape(id)
	for _, cape in ipairs(Config.Capes) do
		if cape.id == id then
			return cape
		end
	end
	return nil
end

-- What it costs to take an enchant slot to `level` (from level - 1): coins, essence.
function Config.enchantCost(level)
	local E = Config.Enchant
	return E.coins * level * level, E.essence * level
end

-- The look of an enchant level: its entry in Enchant.grades and its place there (nil, 0 at +0).
function Config.enchantGrade(level)
	local found, index = nil, 0
	for i, grade in ipairs(Config.Enchant.grades) do
		if (level or 0) >= grade.from then
			found, index = grade, i
		end
	end
	return found, index
end

-- The essence a tower enemy pays (def: its type's entry; strength: its stage's).
function Config.enemyEssence(def, strength)
	local E = Config.Essence
	return math.max(1, math.floor((if def.boss then E.boss else E.enemy) * (strength or 1) + 0.5))
end

-- The essence a tower stage's first clear pays.
function Config.clearEssence(stage, boss)
	local E = Config.Essence
	return (E.clear + E.perStage * stage) * (if boss then E.bossClear else 1)
end

-- The share (0..1) of an element's damage a cape takes off: its own number for that element, else its resistAll.
function Config.capeResist(cape, elementId)
	if not cape or not elementId then
		return 0
	end
	return math.max(cape.resist[elementId] or 0, cape.resistAll or 0) / 100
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

-- How many wands or staffs a player carries: by level (CarrySlots), at least 2 once reborn (a rebirth brings the level
-- back to 1, and would otherwise take the second item away), and one more with the Arcane Holster pass.
function Config.carryLimit(level, rebirths, holster)
	local slots = 1
	for _, step in ipairs(Config.CarrySlots) do
		if level >= step.level then
			slots = step.slots
		end
	end
	if (rebirths or 0) > 0 then
		slots = math.max(slots, 2)
	end
	return slots + (if holster then 1 else 0)
end

-- A spell's cooldown with this item in hand (item may be nil). Server and client both use it, so they agree.
function Config.cooldown(spell, item)
	return spell.cooldown * (1 - (item and item.cooldown or 0) / 100)
end

return Config
