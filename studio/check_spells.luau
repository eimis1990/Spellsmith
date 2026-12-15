-- Data check for runes, ready spells and SpellFactory. Run in Studio, Edit mode, through `execute_luau`.
-- Requires a clone of the whole Spellsmith folder (Studio caches a module's first require). Returns "ok: N spells".
local copy = game:GetService("ReplicatedStorage").Spellsmith:Clone()
copy.Name = "SpellsmithCheck"
copy.Parent = game:GetService("ServerStorage")
local ok, result = pcall(function()
	local Factory = require(copy.SpellFactory)
	local Defs = require(copy.SpellDefinitions)

	local n = Factory.selfCheck()
	assert(n == 1020, "selfCheck built " .. n) -- 1,000 forged and twenty ready spells (ten of them mythic, since 2026-12-14)
	for _, kind in { "Element", "Behavior", "Modifier" } do
		assert(#Defs.byKind(kind) == 10, kind .. " count " .. #Defs.byKind(kind))
	end
	assert(#Defs.byKind("Spell") == 20, "Spell count " .. #Defs.byKind("Spell"))
	local fireball = Factory.build({ ElementId = "Fire", BehaviorId = "Projectile", ModifierId = "None" })
	assert(fireball.damage == 22 and fireball.name == "Fireball", "fireball")
	assert(Factory.build({ ElementId = "Fire", BehaviorId = "Projectile", ModifierId = "Rapid" }).cooldown == 0.39, "rapid cooldown")
	local cannon = Factory.build({ SpellId = "RadiantCannon" })
	assert(cannon.damage == 33 and cannon.name == "Radiant Cannon" and cannon.SpellId == "RadiantCannon", "cannon")
	-- the damage line the shop and the forge show carries a multi-hit spell's count (Factory.hits)
	for id, text in { RadiantCannon = "33 x 7 ticks  + daze", MeteorStorm = "24 x 24 drops  + burn",
		TidalBarrage = "16 x 7 bolts  + soak", GaleSphere = "10 a pulse  + knockback",
		-- the mythic spells: a storm's last blast, a spell's own status and its second one are written out too
		Singularity = "22 x 6 ticks + 198 blast  + drain", GlacialLance = "151  + deep freeze", ThunderCage = "118  + long stun",
		BriarheartEruption = "145  + poison  + root", AstralBarrage = "24 x 9 bolts  ", DragonsBreath = "18 x 12 ticks  + burn" } do
		local got = Factory.build({ SpellId = id }).damageText
		assert(got == text, id .. " damage text " .. got)
	end
	assert(cannon.behavior.width == 6 and Defs.Behaviors.Beam.width == 3, "params must copy, not mutate")
	assert(Factory.build({ SpellId = "AbsoluteZero" }).modifier.radius == 8 and Defs.Modifiers.Lingering.radius == 5, "modifier params")
	assert(Factory.isValid({ SpellId = "VoidLance" }) and not Factory.isValid({ SpellId = "Nope" }), "isValid")
	-- the mythic spells: tier 6, their own numbers laid over their behaviors' (which stay as they were), their own statuses
	local mythic = 0
	for id in Defs.Spells do
		local spell = Factory.build({ SpellId = id })
		if spell.tier == 6 then
			mythic += 1
			assert(spell.cooldown >= 10 and spell.mana >= 80, id .. " should cost an ultimate's mana and cooldown")
		end
	end
	assert(mythic == 10, mythic .. " mythic spells, want 10")
	local breath, lance, cage = Factory.build({ SpellId = "DragonsBreath" }), Factory.build({ SpellId = "GlacialLance" }), Factory.build({ SpellId = "ThunderCage" })
	assert(breath.behavior.flare == 0.26 and breath.behavior.turn == 110 and Defs.Behaviors.Beam.flare == nil, "a beam's cone is the spell's alone")
	assert(lance.behavior.length == 150 and lance.element.status.factor == 0.3 and Defs.Elements.Frost.status.factor == 0.5, "a spell's own status must copy, not mutate")
	assert(cage.element.status.duration == 1.6 and Defs.Elements.Lightning.status.duration == 0.5, "Thunder Cage's stun")
	local briar = Factory.build({ SpellId = "BriarheartEruption" })
	assert(briar.also and briar.also.status.kind == "root" and briar.also.id == "Nature" and briar.element.status.kind == "poison", "a second status")
	assert(Factory.build({ SpellId = "Singularity" }).behavior.finale.power == 9 and Defs.Behaviors.Vortex.finale == nil, "a storm's last blast")
	assert(Factory.build({ SpellId = "AstralBarrage" }).behavior.homing == 150 and Defs.Behaviors.Barrage.homing == nil, "seeking bolts")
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
