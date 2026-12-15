-- Derives a full spell (name, stats, description) from a config { ElementId, BehaviorId, ModifierId } or { SpellId }.
-- Shared by server (authoritative stats) and client (preview + prediction), so numbers always agree.
local Defs = require(script.Parent.SpellDefinitions)

local Factory = {}
local cache = {}

Factory.MAX_FORGED_TIER = 4 -- tiers 5 and 6 are kept for ready spells
Factory.MAX_TIER = 6 -- tier 5: the ultimates; tier 6: the mythic spells (since 2026-12-14)
Factory.TIER_NAMES = { "I", "II", "III", "IV", "V", "VI" } -- as the forge and the Spells Market write a tier
Factory.TIER_TITLES = { [5] = "ULTIMATE", [6] = "MYTHIC" } -- what they add after it

-- A config is a forged { ElementId, BehaviorId, ModifierId } or a ready spell { SpellId }.
function Factory.isValid(config)
	if type(config) ~= "table" then
		return false
	end
	if config.SpellId ~= nil then
		return type(config.SpellId) == "string" and Defs.Spells[config.SpellId] ~= nil
	end
	return type(config.ElementId) == "string"
		and type(config.BehaviorId) == "string"
		and type(config.ModifierId) == "string"
		and Defs.Elements[config.ElementId] ~= nil
		and Defs.Behaviors[config.BehaviorId] ~= nil
		and Defs.Modifiers[config.ModifierId] ~= nil
end

-- How a behavior's damage lands, as the shop and the forge write it: once ("22"), or a number of times ("9 x 8 ticks",
-- "11 x 5 bolts", "14 x 15 drops", "8 a pulse"), so a multi-hit spell never reads as one hit.
function Factory.hits(behavior, damage)
	local ticks = behavior.duration and behavior.tick and math.floor(behavior.duration / behavior.tick + 1e-6)
	if ticks and ticks > 1 then
		local text = string.format("%d x %d ticks", damage, ticks)
		if behavior.finale then -- a ready spell's storm ends in a blast of `power` ticks' damage
			text ..= string.format(" + %d blast", damage * behavior.finale.power)
		end
		return text
	elseif behavior.count then
		return string.format("%d x %d bolts", damage, behavior.count)
	elseif behavior.drops then
		return string.format("%d x %d drops", damage, behavior.drops)
	elseif behavior.pulse then
		return damage .. " a pulse"
	end
	return tostring(damage)
end

local function withParams(def, params)
	local copy = table.clone(def)
	for k, v in pairs(params or {}) do
		copy[k] = v
	end
	return copy
end

-- Caller must pass a valid config (see isValid).
function Factory.build(config)
	local ready = config.SpellId and Defs.Spells[config.SpellId]
	local key = ready and ("Spell|" .. config.SpellId) or (config.ElementId .. "|" .. config.BehaviorId .. "|" .. config.ModifierId)
	local spell = cache[key]
	if spell then
		return spell
	end

	local elementId, behaviorId, modifierId
	if ready then
		elementId, behaviorId, modifierId = table.unpack(ready.recipe)
	else
		elementId, behaviorId, modifierId = config.ElementId, config.BehaviorId, config.ModifierId
	end
	local element = Defs.Elements[elementId]
	local behavior = Defs.Behaviors[behaviorId]
	local modifier = Defs.Modifiers[modifierId]
	if ready then
		local params = table.clone(ready.params)
		params.modifier = nil
		behavior = withParams(behavior, params)
		modifier = withParams(modifier, ready.params.modifier)
		if ready.status then -- its own status in place of its element's (a longer stun, a deeper slow), for this spell alone
			element = withParams(element, { status = ready.status, statusText = ready.statusText or element.statusText })
		end
	end
	local bonus = ready and ready.damageMult or 1
	local manaBonus = ready and ready.manaMult or 1
	local cooldownBonus = ready and ready.cooldownMult or 1
	local damage = math.floor(behavior.damage * element.damageMult * (modifier.damageMult or 1) * bonus + 0.5)
	-- how heavy the spell looks, sounds and feels (wiki/concepts/spell-tiers.md): a ready spell names its own (4 or 5);
	-- a forged one takes its behavior's (1-3), one more when overcharged, so a forged spell reaches 4 at most
	local tier = ready and ready.tier or math.min(Factory.MAX_FORGED_TIER, behavior.tier + (modifier.tierUp or 0))

	spell = {
		key = key,
		SpellId = config.SpellId,
		ElementId = elementId,
		BehaviorId = behaviorId,
		ModifierId = modifierId,
		element = element,
		behavior = behavior,
		modifier = modifier,
		name = ready and ready.name or Defs.Names[key] or (modifier.prefix .. element.adj .. " " .. behavior.noun),
		damage = damage, -- per hit, or per tick for persistent behaviors
		tier = tier, -- 1-6; a tier 5 spell is an ultimate and a tier 6 a mythic (SpellService invokes both before casting)
		-- a ready spell's second status, applied after its element's (Spells.luau's `also`), as a stand-in element:
		-- EnemyService and ArenaService read its id (for resistance) and its status
		also = ready and ready.also and { id = elementId, status = ready.also } or nil,
		cooldown = math.floor(behavior.cooldown * modifier.cooldownMult * cooldownBonus * 100 + 0.5) / 100,
		mana = math.floor(behavior.mana * element.manaMult * modifier.manaMult * manaBonus + 0.5),
		damageText = Factory.hits(behavior, damage) .. "  " .. element.statusText .. (ready and ready.alsoText and ("  " .. ready.alsoText) or ""),
		description = ready and ready.blurb
			or (behavior.blurb .. " " .. element.blurb .. (modifier.blurb ~= "" and (" " .. modifier.blurb) or "")),
	}
	cache[key] = spell
	return spell
end

-- Runnable check: every element x behavior x modifier combination and every ready spell must build into a sane spell.
-- Returns how many were built.
function Factory.selfCheck()
	local count = 0
	for elementId in pairs(Defs.Elements) do
		for behaviorId in pairs(Defs.Behaviors) do
			for modifierId in pairs(Defs.Modifiers) do
				local config = { ElementId = elementId, BehaviorId = behaviorId, ModifierId = modifierId }
				assert(Factory.isValid(config), "invalid config")
				local spell = Factory.build(config)
				assert(spell.damage > 0 and spell.cooldown > 0 and spell.mana > 0 and #spell.name > 0, "bad spell " .. spell.key)
				assert(spell.tier >= 1 and spell.tier <= Factory.MAX_FORGED_TIER, "bad tier " .. spell.key)
				count += 1
			end
		end
	end
	for spellId in pairs(Defs.Spells) do
		local spell = Factory.build({ SpellId = spellId })
		assert(Factory.isValid({ SpellId = spellId }) and spell.damage > 0 and spell.cooldown > 0 and spell.mana > 0, "bad ready spell " .. spellId)
		assert(spell.tier >= 4 and spell.tier <= Factory.MAX_TIER, "ready spell " .. spellId .. " needs tier 4 to " .. Factory.MAX_TIER)
		count += 1
	end
	assert(Factory.build({ ElementId = "Fire", BehaviorId = "Projectile", ModifierId = "None" }).name == "Fireball")
	assert(Factory.build({ ElementId = "Lightning", BehaviorId = "Vortex", ModifierId = "Chain" }).name == "Thunderstorm")
	assert(Factory.build({ ElementId = "Fire", BehaviorId = "Projectile", ModifierId = "Overcharge" }).tier == 2)
	assert(Factory.build({ ElementId = "Fire", BehaviorId = "Meteor", ModifierId = "Overcharge" }).tier == 4)
	assert(not Factory.isValid({ ElementId = "Fire", BehaviorId = "Nope", ModifierId = "None" }))
	return count
end

return Factory
