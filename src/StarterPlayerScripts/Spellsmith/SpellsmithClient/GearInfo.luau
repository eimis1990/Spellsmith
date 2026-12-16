-- What the Wizard Gear window says about a wizard's gear (wiki/concepts/gear-and-enchanting.md, since 2026-12-16),
-- worked out from the client's state the same way the server works it out (Stats.luau, Config.Enchant): the live
-- slots and their items, what an enchantment adds before and after, what it costs and whether it can be paid. Pure:
-- nothing here draws or asks the server anything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))

local GearInfo = {}

-- 1234567 -> "1,234,567" (UIKit.number's way)
local function number(amount)
	local text, count = tostring(amount), 0
	repeat
		text, count = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return text
end
GearInfo.number = number

GearInfo.ROMAN = { "I", "II", "III" }
GearInfo.LOCKED = { -- the slots that open in later updates, with their pictures (ShopArt)
	Head = "slotHead", Wings = "slotWings", Robe = "slotRobe", Boots = "slotBoots",
	Grimoire = "slotGrimoire", Amulet = "slotAmulet", Ring = "slotRing",
}

-- The enchant level of a slot key ("w1".."w3", "cape") in the state.
function GearInfo.level(state, key)
	local enchant = state.enchant or {}
	if key == "cape" then
		return enchant.cape or 0
	end
	local pos = tonumber(string.match(key or "", "^w(%d)$"))
	return pos and enchant.w and enchant.w[pos] or 0
end

-- The weapon slots the wizard has (one per wand or staff they may carry: Config.carryLimit, at least two shown) and the
-- Cape slot, in order: { key, kind = "weapon" | "cape", pos, label, id, item (Config entry) or cape, level, inHand,
-- locked, lockText }.
function GearInfo.slots(state)
	local list = {}
	local carry = math.max(1, state.carry or 1)
	local shown = math.max(2, carry)
	for pos = 1, shown do
		local id = state.carried and state.carried[pos]
		local slot = { key = "w" .. pos, kind = "weapon", pos = pos, label = "Weapon " .. GearInfo.ROMAN[pos], id = id,
			item = id and Config.item(id), level = GearInfo.level(state, "w" .. pos), inHand = id ~= nil and state.active == pos }
		if pos > carry then
			slot.locked = true
			slot.lockText = if pos == 2 then "Unlocks at level 8" else "Arcane Holster pass"
		end
		table.insert(list, slot)
	end
	local cape = Config.cape(state.cape)
	table.insert(list, { key = "cape", kind = "cape", label = "Cape", id = state.cape, cape = cape, level = GearInfo.level(state, "cape") })
	return list
end

-- The slot with this key, from GearInfo.slots.
function GearInfo.slot(state, key)
	for _, slot in GearInfo.slots(state) do
		if slot.key == key then
			return slot
		end
	end
	return nil
end

-- Stats.luau's profile from the state, with the weapon in hand and the levels that count; over: { item, cape,
-- weapon (level), capeLevel } to see a different case.
function GearInfo.profile(state, over)
	over = over or {}
	local active = state.active or 1
	local item = over.item
	if item == nil then
		item = state.carried and Config.item(state.carried[active]) or false
	end
	local cape = over.cape
	if cape == nil then
		cape = Config.cape(state.cape) or false
	end
	return {
		level = state.level or 1, rebirths = state.rebirths or 0,
		item = item or nil, cape = cape or nil,
		enchant = { weapon = over.weapon or GearInfo.level(state, "w" .. active), cape = over.capeLevel or GearInfo.level(state, "cape") },
	}
end

-- What one more level on a slot changes, as the wizard would be with that slot's item in hand (a weapon slot) or the
-- cape worn: { { label, before, after, gain } } as text, the Power line last.
function GearInfo.preview(state, slot)
	local over = {}
	if slot.kind == "weapon" then
		over.item = slot.item or false
	end
	local function stats(level)
		local o = table.clone(over)
		if slot.kind == "weapon" then
			o.weapon = level
		else
			o.capeLevel = level
		end
		return Stats.compute(GearInfo.profile(state, o))
	end
	local a, b = stats(slot.level), stats(math.min(Config.Enchant.max, slot.level + 1))
	local rows = {}
	local function row(label, before, after, gain)
		table.insert(rows, { label = label, before = before, after = after, gain = gain })
	end
	if slot.kind == "weapon" then
		row("Spell damage", string.format("x%.2f", a.damage), string.format("x%.2f", b.damage), string.format("+%.2f", b.damage - a.damage))
		row("Mana", number(a.mana), number(b.mana), "+" .. (b.mana - a.mana))
	else
		row("Health", number(a.health), number(b.health), "+" .. (b.health - a.health))
		row("Defense", a.defense .. "%", b.defense .. "%", "+" .. (b.defense - a.defense) .. "%")
	end
	row("Power", number(a.power), number(b.power), "+" .. number(b.power - a.power))
	return rows
end

-- The cost of a slot's next level, and whether it can be paid: coins, essence, ok, why (a line for the button).
function GearInfo.next(state, slot)
	if slot.level >= Config.Enchant.max then
		return 0, 0, false, "MAX"
	end
	local coins, essence = Config.enchantCost(slot.level + 1)
	local haveCoins, haveEssence = state.coins or 0, state.essence or 0
	if slot.kind == "weapon" and not slot.id then
		return coins, essence, false, "Put a wand or staff here"
	elseif slot.kind == "cape" and not slot.cape then
		return coins, essence, false, "Wear a cape first"
	elseif haveEssence < essence then
		return coins, essence, false, string.format("Need %d more essence", essence - haveEssence)
	elseif haveCoins < coins then
		return coins, essence, false, "Need " .. number(coins - haveCoins) .. " more coins"
	end
	return coins, essence, true, nil
end

-- Whether any live slot with something in it can be enchanted now (the menu's dot).
function GearInfo.anyReady(state)
	for _, slot in GearInfo.slots(state) do
		if not slot.locked then
			local _, _, ok = GearInfo.next(state, slot)
			if ok then
				return true
			end
		end
	end
	return false
end

-- The look of a level: name and colour ("", nil at +0), and the level the next look comes at and its name (nil at the
-- last). The first look (Enchanted, at +1) shows on nothing in the world, so before +5 the next one named is Glowing.
function GearInfo.look(level)
	local grade, index = Config.enchantGrade(level)
	local nextGrade = Config.Enchant.grades[math.max(index + 1, 2)]
	return grade and grade.name or "", grade and grade.color or nil, nextGrade and nextGrade.from or nil, nextGrade and nextGrade.name or nil
end

-- A cape's numbers, for its pane and the Change list: { { label, value } }.
function GearInfo.capeLines(cape)
	local lines = {
		{ "Spell damage", "+" .. cape.damage .. "%" },
		{ "Health", "+" .. cape.health },
		{ "Levitation", string.format("%gs  ·  x%g speed", cape.float, cape.speed) },
	}
	local best, others = {}, cape.resistAll or 0
	for element, value in cape.resist do
		table.insert(best, { element, value })
	end
	table.sort(best, function(x, y)
		return x[2] > y[2]
	end)
	local parts = {}
	for i = 1, math.min(2, #best) do
		table.insert(parts, best[i][1] .. " " .. best[i][2] .. "%")
	end
	if others > 0 then
		table.insert(parts, "others " .. others .. "%")
	end
	if #parts > 0 then
		table.insert(lines, { "Resists", table.concat(parts, ", ") })
	end
	return lines
end

-- A wand's or staff's numbers: { { label, value } }.
function GearInfo.itemLines(item)
	local lines = { { "Spell damage", string.format("x%.2f", item.damage) } }
	if item.defense > 0 then
		table.insert(lines, { "Defense", item.defense .. "%" })
	end
	if item.cooldown > 0 then
		table.insert(lines, { "Cooldowns", "-" .. item.cooldown .. "%" })
	end
	if item.mana > 0 then
		table.insert(lines, { "Mana", "+" .. item.mana })
	end
	table.insert(lines, { "Spell slots", tostring(item.slots) })
	return lines
end

-- What a slot's enchantment adds now, in one line ("" at +0).
function GearInfo.enchantLine(slot)
	local E = Config.Enchant
	if slot.level <= 0 then
		return ""
	end
	if slot.kind == "weapon" then
		return string.format("+%d%% damage, +%d mana", E.weapon.damage * slot.level, E.weapon.mana * slot.level)
	end
	return string.format("+%d health, +%d%% defense", E.cape.health * slot.level, E.cape.defense * slot.level)
end

return GearInfo
