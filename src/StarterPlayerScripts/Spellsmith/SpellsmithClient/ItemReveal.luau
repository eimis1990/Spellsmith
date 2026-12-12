-- The item reveal (wiki/concepts/item-reveal.md): the moment a player gets something. The screen dims, the item
-- pops up in the middle and turns over a sunburst that spins behind it, with what happened ("WAND ACQUIRED") and
-- the item's name above; then it is put away, shrinking down into the hotbar. One sound when it appears (a rune and
-- a ready spell have their own), one when it is put away. It stays for HOLD seconds, or until a click, tap or key.
-- The game's other screens (the HUD, the shop) step aside while the item is up and come back as it is put away.
--
-- Reveal.show({ heading, name, detail, model, image, picture, after }): model is a wand or staff on the market's rack,
-- image the name of a UIAssets picture, picture an image's asset id (a Coin Shop pack's); one of the three. after, if
-- given, runs once the item is put away (the Coin Shop's coins fly into the purse then). Reveal.showImage({ title, name, line, rune or spell }) shows a rune
-- (a Defs entry) or a built spell through RuneArt instead of a model: its art, or the fallback when it has none. Reveals asked for while one is up wait their turn.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local UI = require(script.Parent.UIKit)
local Preview = require(script.Parent.WandPreview)
local Effects = require(script.Parent.SpellEffectsController)
local RuneArt = require(script.Parent.RuneArt)
local T = UI.Theme

local Reveal = {}

local HOLD = 3.6 -- seconds the item is shown before it is put away by itself
local SKIP_AFTER = 0.9 -- a click, tap or key puts it away sooner, but not before this: the click that bought it is still going
local OUT = 0.5 -- seconds the item takes to fly down into the hotbar
local CENTER = Vector2.new(0.5, 0.5)
local MIDDLE = UDim2.fromOffset(360, 372) -- where the item sits on the 720 x 720 stage
local VIOLET = Color3.fromRGB(170, 120, 255)
local SKIP_KEYS = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.ButtonA] = true }

local queue = {}
local showing = false
local gui, blur, frame, keys -- what one reveal puts up: cleared when it ends, however it ends
local hidden = {} -- the game's other ScreenGuis, switched off while the item is up

local function tween(inst, seconds, props, style, direction, delay)
	TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out, 0, false, delay or 0), props):Play()
end

-- Gives a GuiObject a scale that starts at nothing and pops up to full size. Returns the scale, to shrink it again.
local function pop(target, seconds, style, delay)
	local scale = UI.new("UIScale", { Scale = 0 }, target)
	tween(scale, seconds, { Scale = 1 }, style or Enum.EasingStyle.Back, nil, delay)
	return scale
end

-- A round glow that swells and fades: the flash as the item appears, and the puff where it lands.
local function burst(parent, position, color, from, to, seconds)
	local glow = UI.image("glow_round", { AnchorPoint = CENTER, Position = position, Size = UDim2.fromOffset(from, from), ImageColor3 = color, ImageTransparency = 0.05, ZIndex = 6 }, parent)
	tween(glow, seconds, { Size = UDim2.fromOffset(to, to), ImageTransparency = 1 })
end

local function restore()
	for _, other in hidden do
		other.Enabled = true
	end
	table.clear(hidden)
end

local function clear()
	restore()
	for _, thing in { gui, blur } do
		thing:Destroy()
	end
	for _, connection in { frame, keys } do
		connection:Disconnect()
	end
	gui, blur, frame, keys = nil, nil, nil, nil
end

local function present(info)
	local camera = workspace.CurrentCamera
	local playerGui = Players.LocalPlayer.PlayerGui
	for _, other in playerGui:GetChildren() do -- ours only: the engine's own (touch controls, chat) are left alone
		if other:IsA("ScreenGui") and other.Enabled and (other.Name:find("^Spellsmith") or other.Name:find("^WandMarket")) then
			other.Enabled = false
			table.insert(hidden, other)
		end
	end
	gui = UI.new("ScreenGui", { Name = "SpellsmithReveal", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	blur = UI.new("BlurEffect", { Name = "RevealBlur", Size = 0 }, camera)
	-- a button over the whole screen: it takes the clicks meant for the shop underneath, and a click on it skips
	local dim = UI.button({ Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 6, 24), BackgroundTransparency = 1 }, gui)
	dim:SetAttribute("Silent", true) -- putting it away has its own sound (ButtonSounds)
	local stage = UI.new("Frame", { Name = "Stage", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(720, 720), BackgroundTransparency = 1 }, gui)
	local view = camera.ViewportSize
	UI.new("UIScale", { Scale = math.clamp(math.min(view.Y / 720, view.X / 640), 0.45, 1.8) }, stage)

	-- behind the item: two sunbursts turning against each other, a glow, and sparkles that twinkle
	local aura = UI.new("Frame", { Name = "Aura", AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromOffset(900, 900), BackgroundTransparency = 1 }, stage)
	local function layer(image, size, color, transparency, z)
		return UI.image(image, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), ImageColor3 = color, ImageTransparency = transparency, ZIndex = z }, aura)
	end
	local raysBack = layer("fx_rays", 900, VIOLET, 0.45, 1)
	local raysFront = layer("fx_rays", 700, T.Gold, 0.15, 2)
	local glow = layer("glow_round", 520, T.GoldLight, 0.25, 3)
	local sparkles = {}
	for i = 1, 14 do
		local angle, radius = i * 2 * math.pi / 14 + (i % 2) * 0.25, 170 + (i % 4) * 55
		sparkles[i] = UI.image("orn_sparkle", { AnchorPoint = CENTER, Position = UDim2.new(0.5, math.cos(angle) * radius, 0.5, math.sin(angle) * radius), ZIndex = 4 }, aura)
	end

	local holder = UI.new("Frame", { Name = "Item", AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromOffset(360, 430), BackgroundTransparency = 1, ZIndex = 2 }, stage)
	local item, picture
	if info.model and info.model.PrimaryPart then
		item = Preview.new(holder, info.model, "bare")
	elseif info.rune or info.spell then
		picture = UI.new("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = info.rune and UDim2.fromOffset(260, 260) or UDim2.fromOffset(360, 240) }, holder)
		if info.rune then
			RuneArt.apply(picture, info.rune)
		else
			UI.corner(picture, 16)
			picture.ScaleType = Enum.ScaleType.Crop
			RuneArt.show(picture, info.spell)
		end
	elseif info.image then
		picture = UI.image(info.image, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(260, 260) }, holder)
	elseif info.picture then
		picture = UI.new("ImageLabel", { BackgroundTransparency = 1, Image = info.picture, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(330, 330) }, holder)
	end

	local words = UI.new("Frame", { Name = "Words", AnchorPoint = CENTER, Position = UDim2.fromOffset(360, 92), Size = UDim2.fromOffset(700, 110), BackgroundTransparency = 1, ZIndex = 3 }, stage)
	UI.label({ Name = "Heading", Size = UDim2.new(1, 0, 0, 28), Text = info.heading, FontFace = T.Heavy, TextSize = 22, TextColor3 = T.Lilac }, words, 2)
	UI.title({ Name = "ItemName", Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 74), Text = info.name, TextSize = 58 }, words, 3)
	local detail = UI.label({ Name = "Detail", AnchorPoint = CENTER, Position = UDim2.fromOffset(360, 636), Size = UDim2.fromOffset(700, 28), Text = info.detail or "", TextSize = 20, TextColor3 = T.GoldLight, ZIndex = 3 }, stage, 2)
	local hint = UI.label({ Name = "Hint", AnchorPoint = CENTER, Position = UDim2.fromOffset(360, 676), Size = UDim2.fromOffset(700, 22), Text = if UserInputService.TouchEnabled then "Tap to continue" else "Click to continue", FontFace = T.Regular, TextSize = 15, TextColor3 = T.Muted, ZIndex = 3, Visible = false }, stage, 1.5)

	-- in: the light bursts open, the item springs up out of it, the words follow
	Effects.ui(info.rune and "learned_rune" or info.spell and "learned_spell" or "reveal")
	tween(dim, 0.25, { BackgroundTransparency = 0.2 })
	tween(blur, 0.25, { Size = 16 })
	burst(stage, MIDDLE, Color3.new(1, 1, 1), 160, 1300, 0.55)
	local auraScale = pop(aura, 0.5)
	local itemScale = pop(holder, 0.9, Enum.EasingStyle.Elastic, 0.05)
	local wordScales = { pop(words, 0.4, nil, 0.25), pop(detail, 0.35, nil, 0.45) }

	local start, skipped = os.clock(), false
	local function skip()
		skipped = os.clock() - start >= SKIP_AFTER
	end
	dim.Activated:Connect(skip)
	keys = UserInputService.InputBegan:Connect(function(input)
		if SKIP_KEYS[input.KeyCode] then
			skip()
		end
	end)
	frame = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - start
		raysBack.Rotation, raysFront.Rotation = -t * 14, t * 24
		glow.ImageTransparency = 0.25 + 0.1 * math.sin(t * 3)
		for i, sparkle in sparkles do
			local size = (30 + (i % 3) * 18) * math.max(0, math.sin(t * (2.2 + (i % 4) * 0.5) + i * 1.7))
			sparkle.Size = UDim2.fromOffset(size, size)
			sparkle.Rotation = t * 40
		end
		if item then
			item:rotate(dt * 1.3, 0)
			item:updatePose()
		elseif picture then
			picture.Position = UDim2.new(0.5, 0, 0.5, math.sin(t * 2) * 8)
		end
		hint.Visible = t >= SKIP_AFTER and not skipped
	end)
	repeat
		task.wait()
	until skipped or os.clock() - start >= HOLD

	-- out: the light closes and the item drops into the hotbar at the bottom of the screen
	skipped = true
	restore()
	Effects.ui("stash")
	for _, scale in wordScales do
		tween(scale, 0.22, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	end
	tween(auraScale, 0.35, { Scale = 0 }, nil, Enum.EasingDirection.In)
	tween(itemScale, OUT, { Scale = 0.1 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	tween(holder, OUT, { Position = UDim2.fromOffset(360, 760) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	tween(dim, OUT, { BackgroundTransparency = 1 })
	tween(blur, OUT, { Size = 0 })
	task.wait(OUT)
	holder.Visible = false
	burst(stage, UDim2.fromOffset(360, 716), T.Gold, 30, 320, 0.3)
	task.wait(0.3)
end

-- True while a reveal is up: the game takes no input then.
function Reveal.active()
	return showing
end

function Reveal.showImage(info)
	Reveal.show({ heading = info.title, name = info.name, detail = info.line, rune = info.rune, spell = info.spell })
end

function Reveal.show(info)
	table.insert(queue, info)
	if showing then
		return
	end
	showing = true
	task.spawn(function()
		while queue[1] do
			local info = table.remove(queue, 1)
			local ok, problem = pcall(present, info)
			clear()
			if not ok then
				warn("[Spellsmith] item reveal: " .. tostring(problem))
			end
			if info.after then
				task.spawn(info.after)
			end
		end
		showing = false
	end)
end

return Reveal
