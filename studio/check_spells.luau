-- Data check for runes, ready spells and SpellFactory. Run in Studio, Edit mode, through `execute_luau`.
-- Requires a clone of the whole Spellsmith folder (Studio caches a module's first require). Returns "ok: N spells".
local copy = game:GetService("ReplicatedStorage").Spellsmith:Clone()
copy.Name = "SpellsmithCheck"
copy.Parent = game:GetService("ServerStorage")
local ok, result = pcall(function()
	local Factory = require(copy.SpellFactory)
	local Defs = require(copy.SpellDefinitions)

	local n = Factory.selfCheck()
	assert(n == 1010, "selfCheck built " .. n)
	for _, kind in { "Element", "Behavior", "Modifier", "Spell" } do
		assert(#Defs.byKind(kind) == 10, kind .. " count " .. #Defs.byKind(kind))
	end
	local fireball = Factory.build({ ElementId = "Fire", BehaviorId = "Projectile", ModifierId = "None" })
	assert(fireball.damage == 22 and fireball.name == "Fireball", "fireball")
	assert(Factory.build({ ElementId = "Fire", BehaviorId = "Projectile", ModifierId = "Rapid" }).cooldown == 0.39, "rapid cooldown")
	local cannon = Factory.build({ SpellId = "RadiantCannon" })
	assert(cannon.damage == 33 and cannon.name == "Radiant Cannon" and cannon.SpellId == "RadiantCannon", "cannon")
	-- the damage line the shop and the forge show carries a multi-hit spell's count (Factory.hits)
	for id, text in { RadiantCannon = "33 x 7 ticks  + daze", MeteorStorm = "24 x 24 drops  + burn",
		TidalBarrage = "16 x 7 bolts  + soak", GaleSphere = "10 a pulse  + knockback" } do
		local got = Factory.build({ SpellId = id }).damageText
		assert(got == text, id .. " damage text " .. got)
	end
	assert(cannon.behavior.width == 6 and Defs.Behaviors.Beam.width == 3, "params must copy, not mutate")
	assert(Factory.build({ SpellId = "AbsoluteZero" }).modifier.radius == 8 and Defs.Modifiers.Lingering.radius == 5, "modifier params")
	assert(Factory.isValid({ SpellId = "VoidLance" }) and not Factory.isValid({ SpellId = "Nope" }), "isValid")
	for id, spell in Defs.Spells do
		local e, b, m = table.unpack(spell.recipe)
		assert(spell.price > Defs.Elements[e].price + Defs.Behaviors[b].price + Defs.Modifiers[m].price, id .. " price")
	end
	for _, def in { Defs.Elements.Frost, Defs.Behaviors.Burst, Defs.Modifiers.Chain } do
		assert(def.level == 1 and def.price == 150, def.id)
	end
	for _, def in { Defs.Elements.Fire, Defs.Behaviors.Projectile, Defs.Modifiers.None } do
		assert(def.level == 0 and def.price == 0 and Defs.free[def.id], def.id)
	end
	return "ok: " .. n .. " spells"
end)
copy:Destroy()
assert(ok, result)
return result
