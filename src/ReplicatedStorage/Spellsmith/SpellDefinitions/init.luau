-- Data-driven rune definitions. Spell = Element + Behavior + Modifier.
-- Adding an entry here makes it available to every existing combination:
-- stats come from SpellFactory, execution from SpellService, visuals from SpellEffectsController.
-- One child module per kind (Elements, Behaviors, Modifiers, Spells).
local Defs = {}

Defs.Elements = require(script.Elements)
Defs.Behaviors = require(script.Behaviors)
Defs.Modifiers = require(script.Modifiers)
Defs.Spells = require(script.Spells) -- ready spells: recipe + damage bonus + signature params

-- Runes owned from the start; everything else is bought in the Spells Market.
Defs.free = { Fire = true, Projectile = true, None = true }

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

for id, spell in pairs(Defs.Spells) do
	spell.id = id
	spell.category = "Spell"
	local cost = 0
	for i, runeId in ipairs(spell.recipe) do
		local rune = (i == 1 and Defs.Elements or i == 2 and Defs.Behaviors or Defs.Modifiers)[runeId]
		assert(rune, "ready spell " .. id .. ": unknown rune " .. runeId)
		cost += rune.price
	end
	assert(spell.price > cost, "ready spell " .. id .. " must cost more than its runes")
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

-- Every def of a kind ("Element" | "Behavior" | "Modifier" | "Spell"), in shop order.
local kindTables = { Element = Defs.Elements, Behavior = Defs.Behaviors, Modifier = Defs.Modifiers, Spell = Defs.Spells }
function Defs.byKind(kind)
	return Defs.sorted(kindTables[kind])
end

return Defs
