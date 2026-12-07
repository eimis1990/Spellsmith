-- Tiny UI helpers + theme shared by the HUD and the spellbook.
local UIKit = {}

UIKit.Theme = {
	Panel = Color3.fromRGB(22, 17, 36),
	PanelLight = Color3.fromRGB(46, 36, 74),
	Purple = Color3.fromRGB(150, 95, 255),
	Gold = Color3.fromRGB(255, 205, 90),
	Text = Color3.fromRGB(240, 235, 255),
	Muted = Color3.fromRGB(165, 155, 190),
	Health = Color3.fromRGB(230, 70, 80),
	Mana = Color3.fromRGB(80, 150, 255),
	Bold = Enum.Font.GothamBold,
	Regular = Enum.Font.GothamMedium,
}
local T = UIKit.Theme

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
	for key, value in pairs(props) do
		defaults[key] = value
	end
	return defaults
end

function UIKit.corner(parent, radius)
	return UIKit.new("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

function UIKit.stroke(parent, color, thickness, transparency)
	return UIKit.new("UIStroke", {
		Color = color or T.Purple,
		Thickness = thickness or 1.5,
		Transparency = transparency or 0.35,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

function UIKit.panel(props, parent)
	local frame = UIKit.new("Frame", merged({ BackgroundColor3 = T.Panel, BackgroundTransparency = 0.25 }, props), parent)
	UIKit.corner(frame, 10)
	UIKit.stroke(frame)
	return frame
end

function UIKit.label(props, parent)
	return UIKit.new("TextLabel", merged({ BackgroundTransparency = 1, Font = T.Bold, TextColor3 = T.Text, TextSize = 14, Text = "" }, props), parent)
end

function UIKit.button(props, parent)
	local button = UIKit.new("TextButton", merged({ BackgroundColor3 = T.PanelLight, Font = T.Bold, TextColor3 = T.Text, TextSize = 14, Text = "" }, props), parent)
	UIKit.corner(button, 8)
	return button
end

-- Progress bar. Returns the background frame and the fill frame (resize the fill with a 0..1 X scale).
function UIKit.bar(props, fillColor, parent)
	local back = UIKit.new("Frame", merged({ BackgroundColor3 = T.Panel, BackgroundTransparency = 0.25 }, props), parent)
	UIKit.corner(back, 5)
	UIKit.stroke(back, T.Purple, 1, 0.5)
	local fill = UIKit.new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = fillColor }, back)
	UIKit.corner(fill, 5)
	return back, fill
end

-- A spell's visual identity: element-colored disc, behavior glyph in the middle,
-- element badge bottom-left and modifier badge bottom-right. Call icon.set(spell or nil).
function UIKit.spellIcon(parent, size)
	local root = UIKit.new("Frame", { Name = "SpellIcon", Size = UDim2.fromOffset(size, size), BackgroundColor3 = T.PanelLight }, parent)
	UIKit.corner(root, size / 2)
	local gradient = UIKit.new("UIGradient", { Rotation = 55, Enabled = false }, root)
	local main = UIKit.label({ Size = UDim2.fromScale(1, 1), TextSize = math.floor(size * 0.5), TextColor3 = T.Muted }, root)
	local badge = math.floor(size * 0.4)
	local element = UIKit.label({ Size = UDim2.fromOffset(badge, badge), Position = UDim2.new(0, -3, 1, -badge + 3), TextSize = math.floor(size * 0.28) }, root)
	local modifier = UIKit.label({ Size = UDim2.fromOffset(badge, badge), Position = UDim2.new(1, -badge + 3, 1, -badge + 3), TextSize = math.floor(size * 0.28) }, root)

	local icon = { frame = root }
	function icon.set(spell)
		if spell then
			root.BackgroundColor3 = Color3.new(1, 1, 1)
			gradient.Color = ColorSequence.new(spell.element.color2, spell.element.color)
			gradient.Enabled = true
			main.Text = spell.behavior.icon
			element.Text = spell.element.icon
			modifier.Text = spell.ModifierId ~= "None" and spell.modifier.icon or ""
		else
			gradient.Enabled = false
			root.BackgroundColor3 = T.PanelLight
			main.Text = "+"
			element.Text = ""
			modifier.Text = ""
		end
	end
	return icon
end

return UIKit
