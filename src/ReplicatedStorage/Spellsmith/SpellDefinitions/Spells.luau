-- Ready spells: a recipe plus a damage bonus and signature params (behavior fields; params.modifier overrides
-- the modifier's fields). Bought whole in the Spells Market. mana/cooldown factors default to 1. tier is 4 or 5: a tier 5
-- spell is an ultimate, invoked for Config.UltimateInvoke seconds before it is cast (wiki/concepts/spell-tiers.md).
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
}
