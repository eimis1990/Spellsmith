-- The Codes window (wiki/concepts/daily-rewards.md, since 2026-12-14): a box to type a code (Config.Codes) and Redeem;
-- the server checks it and answers "codeResult" (RewardsService), shown under the box. Codes are posted where the game
-- is followed (its group and social pages): a reason to follow it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(script.Parent.UIKit)
local WindowKit = require(script.Parent.WindowKit)
local ShopArt = require(script.Parent.ShopArt)
local T = UI.Theme

local Codes = {}

local W, H = 900, 520
local ctx, win, box, result

local function build()
	win = WindowKit.new({ name = "SpellsmithCodes", width = W, height = H, title = if ShopArt.titleCodes ~= "" then ShopArt.titleCodes else "Codes",
		titleW = 380, titleH = 168, displayOrder = 37, top = 110 })
	local body = win.body
	UI.label({ Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 30), Text = "Type a code to claim its reward. Each works once.",
		FontFace = T.Bold, TextSize = 21, TextColor3 = T.Lilac, ZIndex = 4 }, body, 1.5)
	local frame = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), Size = UDim2.fromOffset(600, 72),
		BackgroundColor3 = Color3.fromRGB(20, 12, 36), ZIndex = 4 }, body)
	UI.corner(frame, 16)
	UI.stroke(frame, T.Gold, 2.5, 0.1)
	box = UI.new("TextBox", { Size = UDim2.new(1, -30, 1, 0), Position = UDim2.fromOffset(15, 0), BackgroundTransparency = 1, Text = "",
		PlaceholderText = "Enter code", PlaceholderColor3 = T.Muted, TextColor3 = T.GoldLight, FontFace = T.Heavy, TextSize = 34,
		ClearTextOnFocus = false, ZIndex = 5 }, frame)
	local redeem = WindowKit.buyButton(body, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 160), Size = UDim2.fromOffset(320, 72) }, "REDEEM")
	redeem.Activated:Connect(function()
		local text = box.Text
		if #text > 0 then
			result.Text = "Checking..."
			result.TextColor3 = T.Lilac
			ctx.meta("code", text)
		end
	end)
	result = UI.label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 252), Size = UDim2.fromOffset(780, 34), Text = "",
		FontFace = T.Heavy, TextSize = 22, ZIndex = 4 }, body, 1.5)
	UI.label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(780, 26),
		Text = "New codes are shared in the Spellsmith group and on our socials. Try RELEASE!", FontFace = T.Regular, TextSize = 17,
		TextColor3 = T.Muted, ZIndex = 4 }, body, 1)
end

function Codes.open()
	if not win then
		build()
	end
	result.Text = ""
	win.show()
	ctx.sound("unlock")
end

function Codes.result(data)
	if not win then
		return
	end
	result.Text = tostring(data.text or "")
	result.TextColor3 = if data.ok then Color3.fromRGB(150, 236, 140) else Color3.fromRGB(255, 140, 140)
	ctx.sound(if data.ok then "unlock" else "deny")
	if data.ok then
		box.Text = ""
	end
end

function Codes.isOpen()
	return win ~= nil and win.isOpen()
end

function Codes.init(context)
	ctx = context
end

return Codes
