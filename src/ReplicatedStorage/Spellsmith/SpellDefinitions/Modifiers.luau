-- Modifiers: what happens after an impact lands. damageMult defaults to 1 (SpellFactory).
return {
	None = {
		name = "None", order = 1, icon = "✨", prefix = "", price = 0, level = 0,
		manaMult = 1, cooldownMult = 1,
		blurb = "",
		unlockBlurb = "Standard spell behavior.",
	},
	Chain = {
		name = "Chain", order = 2, icon = "🔗", prefix = "Chain ", price = 150, level = 1,
		manaMult = 1.4, cooldownMult = 1.25,
		jumps = 3, range = 22, power = 0.6,
		blurb = "The first hit jumps to up to 3 nearby enemies.",
	},
	Echo = {
		name = "Echo", order = 3, icon = "🔁", prefix = "Echoing ", price = 250, level = 3,
		manaMult = 1.3, cooldownMult = 1.2,
		delay = 0.6, power = 0.6, radius = 6, -- radius used when the behavior has no area of its own
		blurb = "Each impact repeats after a short delay.",
	},
	Rapid = {
		name = "Rapid", order = 4, icon = "⏩", prefix = "Rapid ", price = 350, level = 4,
		damageMult = 0.75, manaMult = 0.8, cooldownMult = 0.6,
		blurb = "Casts much faster for less mana, but each hit is weaker.",
	},
	Shards = {
		name = "Shards", order = 5, icon = "💎", prefix = "Shard ", price = 450, level = 5,
		manaMult = 1.3, cooldownMult = 1.15,
		count = 4, range = 10, power = 0.4,
		blurb = "The hit sprays 4 shards along the ground, each hurting the first enemy it finds.",
	},
	Siphon = {
		name = "Siphon", order = 6, icon = "🧲", prefix = "Siphon ", price = 500, level = 6,
		manaMult = 1.1, cooldownMult = 1,
		mana = 2, maxMana = 10,
		blurb = "Every enemy you hit gives back some mana.",
	},
	Gravity = {
		name = "Gravity", order = 7, icon = "🕳️", prefix = "Gravity ", price = 600, level = 7,
		manaMult = 1.3, cooldownMult = 1.2,
		radius = 10, time = 0.6,
		blurb = "Pulls nearby enemies in to the point of impact.",
	},
	Lingering = {
		name = "Lingering", order = 8, icon = "♨️", prefix = "Lingering ", price = 700, level = 8,
		manaMult = 1.35, cooldownMult = 1.2,
		radius = 5, duration = 3, tick = 0.5, power = 0.15,
		blurb = "Leaves a pool of the element that keeps hurting enemies standing in it.",
	},
	Overcharge = {
		name = "Overcharge", order = 9, icon = "🔋", prefix = "Overcharged ", price = 900, level = 10,
		damageMult = 1.4, manaMult = 1.6, cooldownMult = 1.2,
		tierUp = 1, -- an overcharged spell is one tier heavier (SpellFactory)
		blurb = "Pours in extra power for much more damage, at a cost.",
	},
	Volatile = {
		name = "Volatile", order = 10, icon = "🧨", prefix = "Volatile ", price = 1000, level = 12,
		manaMult = 1.25, cooldownMult = 1.1,
		radius = 7, power = 0.5,
		blurb = "Enemies this spell kills explode, hurting those around them.",
	},
}
