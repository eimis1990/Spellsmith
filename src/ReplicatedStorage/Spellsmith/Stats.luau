-- A player's stats (wiki/concepts/player-stats.md, since 2026-12-14), worked out the same way on the server, which uses
-- them, and on the client, which shows them (the stats panel, the cape viewer's comparisons). Pure: it reads only the
-- profile it is given and Config.
--
-- profile: { level, rebirths, item (a Config.Equipment entry, or nil), cape (a Config.Capes entry, or nil),
--            passes = { [pass id] = true }, boosts = { coins = bool, xp = bool }, friends = n, premium = bool, group = bool,
--            enchant = { weapon = the in-hand weapon slot's level, cape = the Cape slot's level } (since 2026-12-16) }
--
-- Health:  Stats.health + healthPerLevel per level above 1 + healthPerRebirth per rebirth + the cape's health + the Cape
--          slot's enchantment (Config.Enchant.cape.health a level, while a cape is worn).
-- Mana:    MaxMana + the item in hand's mana + manaPerLevel per level above 1 + manaPerRebirth per rebirth + the weapon
--          slot's enchantment (Enchant.weapon.mana a level); it refills ManaRegen + regenPerLevel per level above 1 a second.
-- Damage:  the item's multiplier x (1 + the cape's damage %) x (1 + Rebirth.damage % per rebirth) x (1 + the weapon
--          slot's enchantment: Enchant.weapon.damage % a level).
-- Defense: the item's percent off every hit + the Cape slot's enchantment (Enchant.cape.defense a level); the cape
--          resists its elements (Config.capeResist).
-- Power:   one number for all of it: health + mana + 200 per whole of damage over 1 + 5 per defense percent + a quarter of
--          the cape's resistances summed over the ten elements. A new wizard has 200; a full one about 2,600.
-- Coins and XP multipliers: the 2x pass and a potion double each (so up to x4 together); VIP, rebirths, friends in the
-- server, Premium and the group add percents on top.
local Config = require(script.Parent.Config)

local Stats = {}

Stats.ELEMENTS = { "Fire", "Frost", "Lightning", "Earth", "Wind", "Water", "Nature", "Light", "Shadow", "Arcane" }

function Stats.compute(profile)
	local S, R = Config.Stats, Config.Rebirth
	local level = math.max(1, profile.level or 1)
	local rebirths = math.max(0, profile.rebirths or 0)
	local item, cape = profile.item, profile.cape
	local passes = profile.passes or {}
	local boosts = profile.boosts or {}
	local friends = math.clamp(profile.friends or 0, 0, Config.Social.friendMax)

	-- the enchantments count only with something in the slot: a wand or staff in hand, a cape worn
	local E = Config.Enchant
	local enchant = profile.enchant or {}
	local wl = if item then math.clamp(math.floor(enchant.weapon or 0), 0, E.max) else 0
	local cl = if cape then math.clamp(math.floor(enchant.cape or 0), 0, E.max) else 0

	local out = {}
	out.health = math.floor(S.health + S.healthPerLevel * (level - 1) + S.healthPerRebirth * rebirths + (cape and cape.health or 0)
		+ E.cape.health * cl)
	out.mana = math.floor(Config.MaxMana + (item and item.mana or 0) + S.manaPerLevel * (level - 1) + S.manaPerRebirth * rebirths
		+ E.weapon.mana * wl)
	out.regen = Config.ManaRegen + S.regenPerLevel * (level - 1)
	out.damage = (item and item.damage or 1) * (1 + (cape and cape.damage or 0) / 100) * (1 + R.damage * rebirths / 100)
		* (1 + E.weapon.damage * wl / 100)
	out.defense = (item and item.defense or 0) + E.cape.defense * cl
	out.enchantWeapon, out.enchantCape = wl, cl
	local resist = 0
	for _, element in Stats.ELEMENTS do
		resist += Config.capeResist(cape, element) * 100
	end
	out.resist = resist / #Stats.ELEMENTS -- the average over the ten elements, in percent
	out.power = math.floor(out.health + out.mana + 200 * (out.damage - 1) + 5 * out.defense + resist / 4 + 0.5)

	-- coins: the 2x pass and a coin potion each double; VIP, rebirths, friends, Premium and the group add percents
	local social = friends * Config.Social.friendBonus + (profile.premium and Config.Social.premiumBonus or 0)
	out.coinBonus = (passes.VIP and 25 or 0) + R.coins * rebirths + social + (profile.group and Config.Social.groupBonus or 0)
	out.coinMult = (passes.Coins2x and 2 or 1) * (boosts.coins and 2 or 1) * (1 + out.coinBonus / 100)
	out.xpBonus = (passes.VIP and 25 or 0) + R.xp * rebirths + social
	out.xpMult = (passes.XP2x and 2 or 1) * (boosts.xp and 2 or 1) * (1 + out.xpBonus / 100)
	out.friends = friends
	return out
end

-- The pieces of the coins and XP multipliers, for the stats panel: { { label, text }, ... }
function Stats.bonusLines(profile, stats)
	local lines = {}
	local passes, boosts = profile.passes or {}, profile.boosts or {}
	local function add(label, text)
		table.insert(lines, { label, text })
	end
	if passes.Coins2x then add("2x Coins pass", "x2 coins") end
	if boosts.coins then add("Coin Potion", "x2 coins") end
	if passes.XP2x then add("2x XP pass", "x2 XP") end
	if boosts.xp then add("XP Potion", "x2 XP") end
	if passes.VIP then add("VIP", "+25% coins & XP") end
	if (profile.rebirths or 0) > 0 then
		add("Rebirths", string.format("+%d%% coins, +%d%% XP", Config.Rebirth.coins * profile.rebirths, Config.Rebirth.xp * profile.rebirths))
	end
	if stats.friends > 0 then
		add("Friends here", string.format("+%d%% coins & XP", stats.friends * Config.Social.friendBonus))
	end
	if profile.premium then add("Roblox Premium", string.format("+%d%% coins & XP", Config.Social.premiumBonus)) end
	if profile.group then add("Group member", string.format("+%d%% coins", Config.Social.groupBonus)) end
	return lines
end

return Stats
