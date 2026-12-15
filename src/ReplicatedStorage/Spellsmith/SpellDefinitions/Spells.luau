-- Ready spells: a recipe plus a damage bonus and signature params (behavior fields; params.modifier overrides
-- the modifier's fields). Bought whole in the Spells Market. mana/cooldown factors default to 1. tier is 4, 5 or 6: a
-- tier 5 spell is an ultimate and a tier 6 a mythic, both invoked for Config.UltimateInvoke seconds before they are
-- cast (wiki/concepts/spell-tiers.md).
--
-- The ten mythic spells (since 2026-12-14, wiki/entities/ready-spells.md), one for each element, are the widest, the
-- longest-reaching and the strongest. They are still recipes: their shapes are numbers their behaviors read (a Beam's
-- flare and turn, a Barrage's homing, loft and stagger, a Vortex's finale, a Wave's push; SpellService/Behaviors.luau).
-- A spell may also name its own status in place of its element's (status, statusText) and a second one applied after
-- it (also, alsoText), and its own mana and cooldown factors (manaMult, cooldownMult).
return {
	BoulderCrash = {
		name = "Boulder Crash", order = 1, tier = 4, icon = "🪨", recipe = { "Earth", "Projectile", "Shards" },
		damageMult = 1.6, params = { hitRadius = 2.5, speed = 72 }, level = 5, price = 1500,
		blurb = "A huge slow boulder that bursts into shards on impact.",
	},
	TidalBarrage = {
		name = "Tidal Barrage", order = 2, tier = 4, icon = "💧", recipe = { "Water", "Barrage", "Echo" },
		damageMult = 1.5, params = { count = 7, spread = 50 }, level = 6, price = 1800,
		blurb = "Seven waves of water in a wide fan, each one echoing.",
	},
	GaleSphere = {
		name = "Gale Sphere", order = 3, tier = 4, icon = "🌪️", recipe = { "Wind", "Orb", "Gravity" },
		damageMult = 1.5, params = { radius = 6, speed = 22 }, level = 7, price = 2000,
		blurb = "A large storm orb that drags enemies in as it drifts.",
	},
	Thornstorm = {
		name = "Thornstorm", order = 4, tier = 4, icon = "🌿", recipe = { "Nature", "Wave", "Lingering" },
		damageMult = 1.5, params = { width = 16, length = 50 }, level = 8, price = 2400,
		blurb = "A wide wall of thorns that leaves poisonous pools behind.",
	},
	VoidLance = {
		name = "Void Lance", order = 5, tier = 4, icon = "🌑", recipe = { "Shadow", "Beam", "Siphon" },
		damageMult = 1.6, params = { width = 2, length = 60, duration = 1.2 }, level = 10, price = 3000,
		blurb = "A thin, long beam that drains life and returns mana.",
	},
	RadiantCannon = {
		name = "Radiant Cannon", order = 6, tier = 5, icon = "☀️", recipe = { "Light", "Beam", "Overcharge" },
		damageMult = 1.8, params = { charge = 0.9, width = 6, duration = 1.4 }, level = 12, price = 3600,
		blurb = "A long charge, then a thick beam of blinding light.",
	},
	AbsoluteZero = {
		name = "Absolute Zero", order = 7, tier = 5, icon = "❄️", recipe = { "Frost", "Nova", "Lingering" },
		damageMult = 1.6, params = { radius = 16, modifier = { radius = 8 } }, level = 13, price = 3800,
		blurb = "A huge freezing ring that leaves a wide icy pool around you.",
	},
	MeteorStorm = {
		name = "Meteor Storm", order = 8, tier = 5, icon = "🔥", recipe = { "Fire", "Rain", "Volatile" },
		damageMult = 1.7, params = { drops = 24, radius = 14, duration = 3.5 }, level = 15, price = 4500,
		blurb = "A rain of 24 meteors; every kill explodes.",
	},
	ThunderJudgement = {
		name = "Thunder Judgement", order = 9, tier = 5, icon = "⚡", recipe = { "Lightning", "Meteor", "Chain" },
		damageMult = 1.9, params = { radius = 12, modifier = { jumps = 5 } }, level = 17, price = 5500,
		blurb = "A thunderous strike that chains to five more enemies.",
	},
	ArcaneCataclysm = {
		name = "Arcane Cataclysm", order = 10, tier = 5, icon = "🔮", recipe = { "Arcane", "Meteor", "Echo" },
		damageMult = 2.2, params = { radius = 14, delay = 1.6 }, level = 20, price = 7000,
		blurb = "A giant rune glows, then the blast lands twice.",
	},

	-- the mythic spells (tier 6)
	DragonsBreath = {
		name = "Dragon's Breath", order = 11, tier = 6, icon = "🐉", recipe = { "Fire", "Beam", "Lingering" },
		damageMult = 1.5, manaMult = 2, cooldownMult = 2.5, level = 22, price = 8000,
		-- a cone: 5 wide at the wand, 29 wide 46 studs out, swept after the aim faster than any other beam
		params = { charge = 0.5, duration = 2.4, tick = 0.2, length = 46, width = 5, flare = 0.26, turn = 110 },
		blurb = "A roaring cone of dragon fire that you sweep across the battlefield, leaving the ground burning.",
	},
	GlacialLance = {
		name = "Glacial Lance", order = 12, tier = 6, icon = "🧊", recipe = { "Frost", "Beam", "Shards" },
		damageMult = 14, manaMult = 2, cooldownMult = 2.6, level = 25, price = 9500,
		params = { charge = 0.6, duration = 0.3, tick = 0.3, length = 150, width = 5, turn = 40 }, -- one strike
		status = { kind = "slow", duration = 4, factor = 0.3 }, statusText = "+ deep freeze",
		blurb = "A lance of ice that crosses the whole arena in an instant, piercing everything on its line and freezing it nearly still.",
	},
	ThunderCage = {
		name = "Thunder Cage", order = 13, tier = 6, icon = "⚡", recipe = { "Lightning", "Meteor", "Gravity" },
		damageMult = 1.3, manaMult = 1.3, cooldownMult = 1.7, level = 28, price = 11000,
		params = { radius = 15, delay = 0.55, modifier = { radius = 15, time = 0.8 } },
		status = { kind = "stun", duration = 1.6 }, statusText = "+ long stun",
		blurb = "A cage of lightning slams shut: everything inside is stunned and dragged to its heart.",
	},
	Worldbreaker = {
		name = "Worldbreaker", order = 14, tier = 6, icon = "🌋", recipe = { "Earth", "Wave", "Shards" },
		damageMult = 3.6, manaMult = 2, cooldownMult = 2.8, level = 31, price = 13000,
		params = { width = 16, length = 110, speed = 80, push = 10 },
		blurb = "The ground splits open in a line of erupting stone that runs the length of the arena.",
	},
	TempestAscendant = {
		name = "Tempest Ascendant", order = 15, tier = 6, icon = "🌪️", recipe = { "Wind", "Nova", "Echo" },
		damageMult = 4.2, manaMult = 2.6, cooldownMult = 3, level = 34, price = 15000,
		params = { radius = 26, knock = 34 },
		blurb = "A colossal tornado erupts around you and hurls everything away, twice.",
	},
	Tsunami = {
		name = "Tsunami", order = 16, tier = 6, icon = "🌊", recipe = { "Water", "Wave", "Lingering" },
		damageMult = 3.8, manaMult = 2.1, cooldownMult = 2.9, level = 37, price = 17500,
		params = { width = 46, length = 80, speed = 42, push = 28, modifier = { radius = 7 } },
		blurb = "A towering tidal wave, wider than any wall, that carries everything it meets along with it.",
	},
	BriarheartEruption = {
		name = "Briarheart Eruption", order = 17, tier = 6, icon = "🌹", recipe = { "Nature", "Meteor", "Lingering" },
		damageMult = 2.3, manaMult = 1.45, cooldownMult = 1.8, level = 40, price = 20000,
		params = { radius = 20, delay = 0.7, modifier = { radius = 9, duration = 4 } },
		also = { kind = "root", duration = 3, factor = 0.15 }, alsoText = "+ root",
		blurb = "Giant thorn spires burst from the ground over a huge circle, poisoning and rooting everything among them.",
	},
	AstralBarrage = {
		name = "Astral Barrage", order = 18, tier = 6, icon = "✨", recipe = { "Arcane", "Barrage", "Chain" },
		damageMult = 1.75, manaMult = 3.2, cooldownMult = 6.5, level = 43, price = 23000,
		-- nine seekers: fanned wide and lofted, each turning 150 degrees a second onto the target, to 170 studs
		params = { count = 9, spread = 150, speed = 78, range = 170, hitRadius = 1.8, homing = 150, loft = 28, stagger = 0.07 },
		blurb = "Nine star comets arc out and hunt your target down from across the arena, each hit arcing on to those nearby.",
	},
	Singularity = {
		name = "Singularity", order = 19, tier = 6, icon = "🕳️", recipe = { "Shadow", "Vortex", "Volatile" },
		damageMult = 2.2, manaMult = 1.7, cooldownMult = 3, level = 46, price = 26000,
		params = { radius = 22, duration = 3, tick = 0.5, finale = { radius = 26, power = 9 } },
		blurb = "A black hole drags everything in for three seconds, draining it, then collapses in a cataclysmic blast.",
	},
	HeavensVerdict = {
		name = "Heaven's Verdict", order = 20, tier = 6, icon = "👑", recipe = { "Light", "Meteor", "Overcharge" },
		damageMult = 2.2, manaMult = 1.2, cooldownMult = 2.1, level = 50, price = 30000,
		params = { radius = 24, delay = 1.4 },
		blurb = "A golden sigil opens in the sky, and a colossal pillar of light falls on everything beneath it.",
	},
}
