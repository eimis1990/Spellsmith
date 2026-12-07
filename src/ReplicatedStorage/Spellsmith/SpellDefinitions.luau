-- Data-driven rune definitions. Spell = Element + Behavior + Modifier.
-- Adding an entry here makes it available to every existing combination:
-- stats come from SpellFactory, execution from SpellService, visuals from SpellEffectsController.
-- ponytail: one data module for all three rune kinds; split per kind when the tables outgrow a screen.
local Defs = {}

-- Elements: damage properties, status effect, colors.
Defs.Elements = {
	Fire = {
		name = "Fire", order = 1, icon = "🔥", adj = "Flame",
		color = Color3.fromRGB(255, 130, 40), color2 = Color3.fromRGB(255, 60, 20),
		damageMult = 1, manaMult = 1, speedMult = 1,
		status = { kind = "burn", duration = 3, dpsFraction = 0.3 }, -- burn dps = hit damage * fraction
		statusText = "+ burn",
		blurb = "Sets enemies ablaze, burning them for damage over time.",
	},
	Frost = {
		name = "Frost", order = 2, icon = "❄️", adj = "Frost",
		color = Color3.fromRGB(110, 200, 255), color2 = Color3.fromRGB(230, 245, 255),
		damageMult = 0.9, manaMult = 1, speedMult = 1,
		status = { kind = "slow", duration = 3, factor = 0.5 },
		statusText = "+ slow",
		blurb = "Chills enemies, slowing their movement.",
	},
	Lightning = {
		name = "Lightning", order = 3, icon = "⚡", adj = "Thunder",
		color = Color3.fromRGB(175, 100, 255), color2 = Color3.fromRGB(235, 215, 255),
		damageMult = 1.3, manaMult = 1.1, speedMult = 2.4,
		status = { kind = "stun", duration = 0.5 },
		statusText = "+ stun",
		blurb = "Strikes almost instantly for high damage and a brief stun.",
	},
}

-- Behaviors: how the spell travels and where it applies its impact.
Defs.Behaviors = {
	Projectile = {
		name = "Projectile", order = 1, icon = "☄️", noun = "Bolt",
		damage = 22, cooldown = 0.65, mana = 8,
		speed = 90, range = 95, hitRadius = 1.5,
		blurb = "Launches a bolt toward your aim that strikes the first enemy in its path.",
	},
	Burst = {
		name = "Burst", order = 2, icon = "💥", noun = "Nova",
		damage = 38, cooldown = 2.5, mana = 25,
		radius = 10,
		blurb = "Detonates instantly at the targeted spot, hitting every enemy in the area.",
	},
	Vortex = {
		name = "Vortex", order = 3, icon = "🌀", noun = "Vortex",
		damage = 9, cooldown = 5, mana = 40, -- damage is per tick
		radius = 12, duration = 4, tick = 0.5,
		blurb = "Conjures a storm that drags enemies to its center and damages them every half second.",
	},
}

-- Modifiers: what happens after an impact lands.
Defs.Modifiers = {
	None = {
		name = "None", order = 1, icon = "✨", prefix = "",
		manaMult = 1, cooldownMult = 1,
		blurb = "",
		unlockBlurb = "Standard spell behavior.",
	},
	Chain = {
		name = "Chain", order = 2, icon = "🔗", prefix = "Chain ",
		manaMult = 1.4, cooldownMult = 1.25,
		jumps = 3, range = 22, power = 0.6,
		blurb = "The first hit jumps to up to 3 nearby enemies.",
	},
	Echo = {
		name = "Echo", order = 3, icon = "🔁", prefix = "Echoing ",
		manaMult = 1.3, cooldownMult = 1.2,
		delay = 0.6, power = 0.6, radius = 6, -- radius used when the behavior has no area of its own
		blurb = "Each impact repeats after a short delay.",
	},
}

-- Signature names. Anything not listed gets a generated name (prefix + adjective + noun).
Defs.Names = {
	["Fire|Projectile|None"] = "Fireball",
	["Frost|Projectile|None"] = "Ice Bolt",
	["Lightning|Projectile|Chain"] = "Chain Lightning",
	["Fire|Burst|Echo"] = "Double Inferno",
	["Frost|Burst|None"] = "Frost Nova",
	["Fire|Vortex|Chain"] = "Infernal Storm",
	["Frost|Vortex|Echo"] = "Frozen Maelstrom",
	["Lightning|Vortex|Chain"] = "Thunderstorm",
}

Defs.Categories = {
	{ key = "ElementId", title = "Element", defs = Defs.Elements },
	{ key = "BehaviorId", title = "Behavior", defs = Defs.Behaviors },
	{ key = "ModifierId", title = "Modifier", defs = Defs.Modifiers },
}

for _, category in ipairs(Defs.Categories) do
	for id, def in pairs(category.defs) do
		def.id = id
		def.category = category.title
	end
end

-- Rune ids are unique across the three tables.
function Defs.find(id)
	return Defs.Elements[id] or Defs.Behaviors[id] or Defs.Modifiers[id]
end

function Defs.sorted(defs)
	local list = {}
	for _, def in pairs(defs) do
		table.insert(list, def)
	end
	table.sort(list, function(a, b)
		return a.order < b.order
	end)
	return list
end

return Defs
