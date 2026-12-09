-- Where every rune and spell picture comes from. The art that exists is used; anything without art yet (the new
-- runes, most element x behavior pairs) gets a fallback that looks meant: a rune is the octagon
-- frame tinted with its element's colour (gold for a behavior, lilac for a modifier) with its first letter on it;
-- a spell is a card, a gradient in its element's colours with its three runes and its name.
-- When the real paintings arrive they are picked up by name (rune_<id>, spell_<id>, paint_<element>_<behavior>).
local UI = require(script.Parent.UIKit)
local Assets = require(script.Parent.UIAssets)
local Defs = require(game:GetService("ReplicatedStorage"):WaitForChild("Spellsmith"):WaitForChild("SpellDefinitions"))
local T = UI.Theme

local RuneArt = {}

local function image(name)
	return Assets.Images[name]
end

-- def (or its id) -> the image name, and the tint to put on it (nil: none).
function RuneArt.icon(def)
	def = type(def) == "string" and Defs.find(def) or def
	local name = "rune_" .. string.lower(def.id)
	if image(name) then
		return name, nil
	end
	return "frame_octagon", def.color or (def.category == "Behavior" and T.Gold or T.Lilac)
end

-- Puts a rune's picture on an ImageLabel, with the fallback's letter when it has no art. def nil: the lock.
function RuneArt.apply(label, def)
	local letter = label:FindFirstChild("Letter")
	if not def then
		UI.setImage(label, "icon_lock")
		label.ImageColor3 = Color3.new(1, 1, 1)
		if letter then
			letter.Visible = false
		end
		return
	end
	def = type(def) == "string" and Defs.find(def) or def
	local name, tint = RuneArt.icon(def)
	UI.setImage(label, name)
	label.ImageColor3 = tint or Color3.new(1, 1, 1)
	if tint and not letter then
		letter = UI.label({ Name = "Letter", Size = UDim2.fromScale(1, 1), FontFace = T.Title, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), ZIndex = label.ZIndex + 1 }, label, false)
		UI.new("UITextSizeConstraint", { MaxTextSize = 64 }, letter)
		UI.new("UIPadding", { PaddingTop = UDim.new(0.22, 0), PaddingBottom = UDim.new(0.22, 0) }, letter)
		UI.stroke(letter, T.Ink, 2, 0.1, true)
	end
	if letter then
		letter.Visible = tint ~= nil
		letter.Text = string.upper(string.sub(def.name, 1, 1))
	end
end

-- The spell's painting as an asset id, or nil. A forged spell keeps its original painting (Previews) over any newer
-- one; a ready spell has its own. small (the hotbar) wants the square spell_<e>_<b> icon, which is never the big painting.
function RuneArt.picture(spell, small)
	local e, b = string.lower(spell.ElementId), string.lower(spell.BehaviorId)
	local function named(name)
		return image(name) and image(name).id
	end
	local readyId = spell.SpellId and string.lower(spell.SpellId)
	return (small and readyId and named("icon_" .. readyId))
		or (readyId and named("spell_" .. readyId))
		or (small and named("spell_" .. e .. "_" .. b))
		or Assets.Previews[spell.key]
		or named("paint_" .. e .. "_" .. b)
		or nil
end

-- The fallback card for a spell with no painting. compact: no name, for the hotbar.
function RuneArt.card(parent, spell, compact)
	-- darkened below: the white letters and the name must read on light elements
	local card = UI.new("Frame", { Name = "Card", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = parent.ZIndex + 1 }, parent)
	UI.corner(card, compact and 10 or 14)
	UI.new("UIGradient", { Rotation = 45, Color = ColorSequence.new(spell.element.color:Lerp(T.Ink, 0.45), spell.element.color2:Lerp(T.Ink, 0.55)) }, card)
	UI.stroke(card, T.Ink, 2, 0.3)
	local row = UI.new("Frame", { Name = "Runes", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, compact and 0.5 or 0.4), Size = UDim2.fromScale(0.9, compact and 0.5 or 0.5), BackgroundTransparency = 1, ZIndex = card.ZIndex + 1 }, card)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0.04, 0) }, row)
	for i, id in { spell.ElementId, spell.BehaviorId, spell.ModifierId } do
		if i < 3 or spell.ModifierId ~= "None" then
			local rune = UI.image("icon_lock", { Size = UDim2.fromScale(0.3, 1), ZIndex = card.ZIndex + 2 }, row)
			UI.new("UIAspectRatioConstraint", { AspectRatio = 1 }, rune) -- square, and never wider than a third of the card
			RuneArt.apply(rune, id)
		end
	end
	if not compact then
		UI.title({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.94), Size = UDim2.fromScale(0.92, 0.2), Text = spell.name, TextScaled = true, ZIndex = card.ZIndex + 2 }, card, 2)
	end
	return card
end

-- Fills an ImageLabel with a spell's art: the painting, or the card over it when there is none.
-- nameless: the spell's name is already shown beside it (the forge).
function RuneArt.show(host, spell, compact, nameless)
	local old = host:FindFirstChild("Card")
	if old and old:GetAttribute("Key") == spell.key then
		return
	end
	if old then
		old:Destroy()
	end
	local picture = RuneArt.picture(spell, compact)
	host.Image = picture or ""
	if not picture then
		RuneArt.card(host, spell, compact or nameless):SetAttribute("Key", spell.key)
	end
end

-- The modifier's rune in a round badge on the host's bottom-right corner, above any card. badge.set(modifierId or nil).
function RuneArt.badge(host, size)
	local frame = UI.image("frame_badge", {
		Name = "Modifier", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, size * 0.2, 1, size * 0.15),
		Size = UDim2.fromOffset(size, size), ZIndex = host.ZIndex + 10, Visible = false,
	}, host)
	local rune = UI.image("icon_lock", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), ZIndex = host.ZIndex + 11 }, frame)
	return {
		frame = frame,
		set = function(modifierId)
			frame.Visible = modifierId ~= nil and modifierId ~= "None"
			if frame.Visible then
				RuneArt.apply(rune, modifierId)
			end
		end,
	}
end

function RuneArt.hide(host)
	host.Image = ""
	if host:FindFirstChild("Card") then
		host.Card:Destroy()
	end
end

return RuneArt
