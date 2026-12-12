-- Behaviors: how the spell travels and where it applies its impact. The shape fields (radius, count, ...) are
-- read by SpellService and the client effects; a ready spell may override them through its params. tier (1-3) is how
-- heavy a forged spell of this behavior looks, sounds and feels (SpellFactory, wiki/concepts/spell-tiers.md).
return {
	Projectile = {
		name = "Projectile", order = 1, icon = "☄️", noun = "Bolt", price = 0, level = 0, tier = 1,
		damage = 22, cooldown = 0.65, mana = 8,
		speed = 90, range = 95, hitRadius = 1.5,
		blurb = "Launches a bolt toward your aim that strikes the first enemy in its path.",
	},
	Burst = {
		name = "Burst", order = 2, icon = "💥", noun = "Nova", price = 150, level = 1, tier = 2,
		damage = 38, cooldown = 2.5, mana = 25,
		radius = 10,
		blurb = "Detonates instantly at the targeted spot, hitting every enemy in the area.",
	},
	Vortex = {
		name = "Vortex", order = 3, icon = "🌀", noun = "Vortex", price = 300, level = 3, tier = 3,
		damage = 9, cooldown = 5, mana = 40, -- damage is per tick
		radius = 12, duration = 4, tick = 0.5,
		blurb = "Conjures a storm that drags enemies to its center and damages them every half second.",
	},
	Barrage = {
		name = "Barrage", order = 4, icon = "🏹", noun = "Barrage", price = 450, level = 4, tier = 1,
		damage = 11, cooldown = 1.5, mana = 16, -- damage is per bolt
		count = 5, spread = 36, speed = 80, range = 70, hitRadius = 1.5,
		blurb = "Fires a fan of five bolts, each striking the first enemy in its path.",
	},
	Nova = {
		name = "Nova", order = 5, icon = "💫", noun = "Ring", price = 550, level = 5, tier = 2,
		damage = 30, cooldown = 3, mana = 26,
		radius = 12, knock = 10,
		blurb = "A ring bursts out from you and throws enemies back.",
	},
	Wave = {
		name = "Wave", order = 6, icon = "🌊", noun = "Wave", price = 650, level = 6, tier = 2,
		damage = 30, cooldown = 3.5, mana = 30,
		width = 12, length = 42, speed = 45,
		blurb = "A wall rolls forward through enemies, hitting each one once.",
	},
	Orb = {
		name = "Orb", order = 7, icon = "🟣", noun = "Orb", price = 800, level = 8, tier = 2,
		damage = 8, cooldown = 5, mana = 38, -- damage is per pulse
		speed = 18, range = 48, radius = 4.5, pulse = 0.3,
		blurb = "A slow orb drifts forward and hurts everything near it every third of a second.",
	},
	Beam = {
		name = "Beam", order = 8, icon = "🔦", noun = "Beam", price = 1000, level = 9, tier = 3,
		damage = 12, cooldown = 4, mana = 32, -- damage is per tick
		charge = 0.35, duration = 1, tick = 0.2, length = 45, width = 3,
		blurb = "After a short charge, a ray sweeps everything in a line for a second.",
	},
	Meteor = {
		name = "Meteor", order = 9, icon = "🌠", noun = "Meteor", price = 1200, level = 11, tier = 3,
		damage = 70, cooldown = 6, mana = 45,
		radius = 9, delay = 1.1,
		blurb = "Marks a circle, then a meteor crashes down on it a moment later.",
	},
	Rain = {
		name = "Rain", order = 10, icon = "🌧️", noun = "Rain", price = 1400, level = 13, tier = 3,
		damage = 14, cooldown = 7, mana = 50, -- damage is per drop
		radius = 10, duration = 3, drops = 15, dropRadius = 3.2,
		blurb = "Strikes fall all over a marked area for three seconds.",
	},
}
