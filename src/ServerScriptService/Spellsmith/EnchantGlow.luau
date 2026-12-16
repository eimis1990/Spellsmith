-- Marks an enchanted item for the enchant aura (wiki/concepts/gear-and-enchanting.md, since 2026-12-16): the wand or
-- staff in hand (Main's hold, through its crown, the Tip) and the worn cape (CapeService.dress and glow, through its
-- cloth) get their slot's level and their own two colours as attributes, EnchantLevel, AuraColor and AuraColor2, and
-- every client draws the aura from them (EnchantAura.luau), for every player it sees. The server draws nothing: the
-- aura's ribbons move every frame, which is a client's work. Until the evening of 2026-12-16 this put particles on the
-- crown here (an orb, sparkles and a light from +5, in the grade's colour).
local Players = game:GetService("Players")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Spellsmith"):WaitForChild("Config"))
local Progression = require(script.Parent.ProgressionService)

local EnchantGlow = {}

-- Puts enchant `level` on the item `part` belongs to (the held Wand, whose child the Tip is, or the WizardCape, whose
-- child its cloth is), in place of any it had. kind "cape" for a cape; a wand's or staff's colours come from
-- Config.Enchant.colors by the item in hand, a cape's are its color and accent.
function EnchantGlow.apply(part, level, kind)
	local item = part and part.Parent
	if not item then
		return
	end
	level = math.floor(tonumber(level) or 0)
	item:SetAttribute("EnchantLevel", if level > 0 then level else nil)
	if kind == "cape" then
		local cape = Config.cape(item:GetAttribute("Cape"))
		item:SetAttribute("AuraColor", cape and cape.color or nil)
		item:SetAttribute("AuraColor2", cape and (cape.accent or cape.color) or nil)
		return
	end
	-- Main's hold puts the item on the character last: its id is looked up once it is there
	task.defer(function()
		local char = item.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		local data = player and Progression.get(player)
		local held = data and Progression.item(data)
		local pair = held and Config.Enchant.colors[held.id]
		if pair then
			item:SetAttribute("AuraColor", pair[1])
			item:SetAttribute("AuraColor2", pair[2])
		end
	end)
end

return EnchantGlow
