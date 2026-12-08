-- UI helpers and theme shared by the HUD and the Spell Forge. The look follows the owner's two GUI concepts
-- (raw/2026-12-07-gui-concept-*.webp): dark purple panels, gold frames, glossy icons, a chunky serif for titles.
-- Art is in UIAssets (generated images on Roblox); layout, text and bars are built here in code.
local Assets = require(script.Parent.UIAssets)

local UIKit = {}

local MERRIWEATHER = "rbxasset://fonts/families/Merriweather.json"
local NUNITO = "rbxasset://fonts/families/Nunito.json"

UIKit.Theme = {
	Panel = Color3.fromRGB(34, 24, 52),
	PanelLight = Color3.fromRGB(52, 38, 78),
	Purple = Color3.fromRGB(150, 95, 255),
	Lilac = Color3.fromRGB(196, 178, 236),
	Gold = Color3.fromRGB(255, 205, 90),
	GoldLight = Color3.fromRGB(255, 240, 196),
	GoldDeep = Color3.fromRGB(240, 168, 64),
	Ink = Color3.fromRGB(36, 18, 52), -- outline colour for text on art
	ButtonInk = Color3.fromRGB(74, 40, 12), -- text on the gold button
	Text = Color3.fromRGB(246, 242, 255),
	Muted = Color3.fromRGB(165, 152, 196),
	Health = Color3.fromRGB(110, 214, 64),
	Health2 = Color3.fromRGB(46, 150, 40),
	Mana = Color3.fromRGB(80, 150, 255),
	Mana2 = Color3.fromRGB(36, 84, 214),
	Danger = Color3.fromRGB(232, 64, 72),
	Title = Font.new(MERRIWEATHER, Enum.FontWeight.Heavy),
	Heavy = Font.new(NUNITO, Enum.FontWeight.Heavy),
	Bold = Font.new(NUNITO, Enum.FontWeight.ExtraBold),
	Regular = Font.new(NUNITO, Enum.FontWeight.Bold),
}
local T = UIKit.Theme
UIKit.Images = Assets.Images
UIKit.Previews = Assets.Previews

-- 1234567 -> "1,234,567"
function UIKit.number(amount)
	return (tostring(amount):reverse():gsub("(%d%d%d)(%d)", "%1,%2"):reverse())
end

function UIKit.new(class, props, parent)
	local inst = Instance.new(class)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	for key, value in pairs(props) do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

local function merged(defaults, props)
	for key, value in pairs(props or {}) do
		defaults[key] = value
	end
	return defaults
end

function UIKit.corner(parent, radius)
	return UIKit.new("UICorner", { CornerRadius = typeof(radius) == "UDim" and radius or UDim.new(0, radius or 8) }, parent)
end

function UIKit.stroke(parent, color, thickness, transparency, contextual)
	return UIKit.new("UIStroke", {
		Color = color or T.Ink,
		Thickness = thickness or 1.5,
		Transparency = transparency or 0,
		ApplyStrokeMode = contextual and Enum.ApplyStrokeMode.Contextual or Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
	}, parent)
end

function UIKit.gradient(parent, top, bottom, rotation)
	return UIKit.new("UIGradient", { Color = ColorSequence.new(top, bottom), Rotation = rotation or 90 }, parent)
end

-- Sets an ImageLabel/ImageButton to one of the generated images. `corner` (display pixels) sizes the
-- frame's border for 9-slice images; other images are drawn whole.
function UIKit.setImage(gui, name, corner)
	local img = Assets.Images[name]
	if not img then
		error("unknown UI image: " .. tostring(name), 2)
	end
	gui.Image = img.id
	if img.slice then
		local s = img.slice
		gui.ScaleType = Enum.ScaleType.Slice
		gui.SliceCenter = Rect.new(s[1], s[2], img.w - s[3], img.h - s[4])
		gui.SliceScale = (corner or s[1]) / s[1]
	else
		gui.ScaleType = Enum.ScaleType.Stretch
	end
end

function UIKit.image(name, props, parent, corner)
	local gui = UIKit.new("ImageLabel", merged({ BackgroundTransparency = 1 }, props), parent)
	UIKit.setImage(gui, name, corner)
	return gui
end

function UIKit.imageButton(name, props, parent, corner)
	local gui = UIKit.new("ImageButton", merged({ BackgroundTransparency = 1, AutoButtonColor = false }, props), parent)
	UIKit.setImage(gui, name, corner)
	return gui
end

-- Plain text in the rounded body font, outlined so it reads over art.
function UIKit.label(props, parent, outline)
	local label = UIKit.new("TextLabel", merged({ BackgroundTransparency = 1, FontFace = T.Bold, TextColor3 = T.Text, TextSize = 16, Text = "" }, props), parent)
	if outline ~= false then
		UIKit.stroke(label, T.Ink, outline or 1.5, 0.15, true)
	end
	return label
end

-- Gold serif title with a dark outline, like "Spell Forge" and the spell names.
function UIKit.title(props, parent, outline)
	local label = UIKit.new("TextLabel", merged({ BackgroundTransparency = 1, FontFace = T.Title, TextColor3 = Color3.new(1, 1, 1), TextSize = 30, Text = "" }, props), parent)
	UIKit.gradient(label, T.GoldLight, T.GoldDeep)
	UIKit.stroke(label, T.Ink, outline or 2.5, 0, true)
	return label
end

function UIKit.button(props, parent)
	return UIKit.new("TextButton", merged({ BackgroundTransparency = 1, AutoButtonColor = false, Text = "" }, props), parent)
end

-- Soft, tinted glow behind `target` (placed as its sibling, one ZIndex lower, since children always draw
-- above their parent). `spread` is how far it reaches past the target, in display pixels.
function UIKit.glowBehind(target, color, spread, transparency, round)
	local a = target.AnchorPoint
	return UIKit.image(round and "glow_round" or "glow_soft", {
		Name = target.Name .. "Glow",
		AnchorPoint = a,
		Position = target.Position + UDim2.fromOffset((a.X * 2 - 1) * spread, (a.Y * 2 - 1) * spread),
		Size = target.Size + UDim2.fromOffset(spread * 2, spread * 2),
		ImageColor3 = color,
		ImageTransparency = transparency or 0.2,
		ZIndex = target.ZIndex - 1,
	}, target.Parent, spread * 1.6)
end

-- Progress bar in the gold capsule frame. Returns the frame and the fill (resize the fill with a 0..1 X scale).
function UIKit.bar(props, top, bottom, parent)
	local frame = UIKit.image("frame_bar", props, parent, (props.Size and props.Size.Y.Offset or 24) * 0.5)
	local inset = math.max(3, math.floor((props.Size and props.Size.Y.Offset or 24) * 0.2))
	local channel = UIKit.new("Frame", {
		Name = "Channel", BackgroundTransparency = 1, ClipsDescendants = false,
		Position = UDim2.fromOffset(inset + 1, inset), Size = UDim2.new(1, -(inset + 1) * 2, 1, -inset * 2), ZIndex = 2,
	}, frame)
	local fill = UIKit.new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2 }, channel)
	UIKit.corner(fill, UDim.new(1, 0))
	UIKit.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, top:Lerp(Color3.new(1, 1, 1), 0.35)),
			ColorSequenceKeypoint.new(0.45, top),
			ColorSequenceKeypoint.new(1, bottom),
		}),
	}, fill)
	return frame, fill, channel
end

local function spellImageName(spell)
	return "spell_" .. string.lower(spell.ElementId) .. "_" .. string.lower(spell.BehaviorId)
end
UIKit.spellImageName = spellImageName

-- A spell's icon: the element x behavior picture, with the modifier's rune in a badge when it has one.
-- Call icon.set(spell or nil).
function UIKit.spellIcon(parent, size)
	local root = UIKit.image("spell_fire_projectile", { Name = "SpellIcon", Size = UDim2.fromOffset(size, size), ZIndex = 3 }, parent)
	local badgeSize = math.floor(size * 0.42)
	local badge = UIKit.image("frame_badge", {
		Name = "Modifier", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, badgeSize * 0.2, 1, badgeSize * 0.15),
		Size = UDim2.fromOffset(badgeSize, badgeSize), ZIndex = 4, Visible = false,
	}, root)
	local rune = UIKit.image("rune_chain", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 5 }, badge)
	local plus = UIKit.label({ Size = UDim2.fromScale(1, 1), Text = "+", FontFace = T.Heavy, TextSize = math.floor(size * 0.6), TextColor3 = T.Lilac, TextTransparency = 0.45, ZIndex = 3, Visible = false }, root, false)

	local icon = { frame = root }
	function icon.set(spell)
		if spell then
			UIKit.setImage(root, spellImageName(spell))
			root.ImageTransparency = 0
			plus.Visible = false
			local hasModifier = spell.ModifierId ~= "None"
			badge.Visible = hasModifier
			if hasModifier then
				UIKit.setImage(rune, "rune_" .. string.lower(spell.ModifierId))
			end
		else
			root.ImageTransparency = 1
			badge.Visible = false
			plus.Visible = true
		end
	end
	return icon
end

return UIKit
