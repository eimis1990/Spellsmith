-- Derives a full spell (name, stats, description) from a config { ElementId, BehaviorId, ModifierId }.
-- Shared by server (authoritative stats) and client (preview + prediction), so numbers always agree.
local Defs = require(script.Parent.SpellDefinitions)

local Factory = {}
local cache = {}

function Factory.isValid(config)
	return type(config) == "table"
		and type(config.ElementId) == "string"
		and type(config.BehaviorId) == "string"
		and type(config.ModifierId) == "string"
		and Defs.Elements[config.ElementId] ~= nil
		and Defs.Behaviors[config.BehaviorId] ~= nil
		and Defs.Modifiers[config.ModifierId] ~= nil
end

-- Caller must pass a valid config (see isValid).
function Factory.build(config)
	local key = config.ElementId .. "|" .. config.BehaviorId .. "|" .. config.ModifierId
	local spell = cache[key]
	if spell then
		return spell
	end

	local element = Defs.Elements[config.ElementId]
	local behavior = Defs.Behaviors[config.BehaviorId]
	local modifier = Defs.Modifiers[config.ModifierId]
	local damage = math.floor(behavior.damage * element.damageMult + 0.5)
	local ticks = behavior.duration and math.floor(behavior.duration / behavior.tick) or 1

	spell = {
		key = key,
		ElementId = config.ElementId,
		BehaviorId = config.BehaviorId,
		ModifierId = config.ModifierId,
		element = element,
		behavior = behavior,
		modifier = modifier,
		name = Defs.Names[key] or (modifier.prefix .. element.adj .. " " .. behavior.noun),
		damage = damage, -- per hit, or per tick for persistent behaviors
		cooldown = math.floor(behavior.cooldown * modifier.cooldownMult * 100 + 0.5) / 100,
		mana = math.floor(behavior.mana * element.manaMult * modifier.manaMult + 0.5),
		damageText = (ticks > 1 and (damage .. " x " .. ticks .. " ticks") or tostring(damage)) .. "  " .. element.statusText,
		description = behavior.blurb .. " " .. element.blurb .. (modifier.blurb ~= "" and (" " .. modifier.blurb) or ""),
	}
	cache[key] = spell
	return spell
end

-- Runnable check: every element x behavior x modifier combination must build into a sane spell.
function Factory.selfCheck()
	local count = 0
	for elementId in pairs(Defs.Elements) do
		for behaviorId in pairs(Defs.Behaviors) do
			for modifierId in pairs(Defs.Modifiers) do
				local config = { ElementId = elementId, BehaviorId = behaviorId, ModifierId = modifierId }
				assert(Factory.isValid(config), "invalid config")
				local spell = Factory.build(config)
				assert(spell.damage > 0 and spell.cooldown > 0 and spell.mana > 0 and #spell.name > 0, "bad spell " .. spell.key)
				count += 1
			end
		end
	end
	assert(Factory.build({ ElementId = "Fire", BehaviorId = "Projectile", ModifierId = "None" }).name == "Fireball")
	assert(Factory.build({ ElementId = "Lightning", BehaviorId = "Vortex", ModifierId = "Chain" }).name == "Thunderstorm")
	assert(not Factory.isValid({ ElementId = "Fire", BehaviorId = "Nope", ModifierId = "None" }))
	return count
end

return Factory
