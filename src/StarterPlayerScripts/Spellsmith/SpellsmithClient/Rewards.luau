-- Celebrations of what the player earns (wiki/concepts/effects-and-audio.md, since 2026-12-12): numbers that pop where
-- coins and XP were earned, a handful of coins that fly from there into the purse (which bumps and counts up, in the
-- HUD), and for a level gained a burst of light in the middle of the screen. Nothing here takes input or decides
-- anything: the server pays, and says so with the Fx events "coins" (an enemy fell) and "reward" (a training hit).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local UI = require(script.Parent.UIKit)
local T = UI.Theme

local Rewards = {}

local player = Players.LocalPlayer
local GOLD = Color3.fromRGB(255, 214, 96)
local LILAC = Color3.fromRGB(214, 176, 255)
local ctx -- { wallet() -> GuiObject (the purse), bump() (the purse pops), sound(name, pitch, volume) }
local layer -- the ScreenGui the flying coins and the level-up burst are drawn in

local function tween(object, seconds, goal, style, direction)
	local t = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local function viewScale()
	return math.clamp(workspace.CurrentCamera.ViewportSize.Y / 720, 0.7, 1.8)
end

-- "+10" beside a coin and "+12 XP" under it, popping up over a point in the world and rising as they fade.
local function popWorld(pos, coins, xp)
	local anchor = Instance.new("Part")
	anchor.Name = "RewardPop"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = pos + Vector3.new(0, 2.6, 0)
	anchor.Parent = workspace:FindFirstChild("Effects") or workspace
	Debris:AddItem(anchor, 1.6)
	local s = viewScale()
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(150 * s, 70 * s)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Parent = anchor
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = gui
	local function line(y, text, color, icon)
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Position = UDim2.fromScale(0, y)
		row.Size = UDim2.fromScale(1, 0.5)
		row.Parent = gui
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(icon and 0.36 or 0, 0)
		label.Size = UDim2.fromScale(icon and 0.64 or 1, 1)
		label.Font = Enum.Font.GothamBlack
		label.TextScaled = true
		label.TextXAlignment = icon and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
		label.Text = text
		label.TextColor3 = color
		label.TextStrokeColor3 = Color3.fromRGB(30, 14, 44)
		label.TextStrokeTransparency = 0.1
		label.Parent = row
		local image
		if icon then
			image = Instance.new("ImageLabel")
			image.BackgroundTransparency = 1
			image.Image = UI.Images.icon_coin.id
			image.SizeConstraint = Enum.SizeConstraint.RelativeYY
			image.AnchorPoint = Vector2.new(1, 0)
			image.Position = UDim2.fromScale(0.34, 0)
			image.Size = UDim2.fromScale(1, 1)
			image.Parent = row
		end
		task.delay(0.8, function()
			tween(label, 0.55, { TextTransparency = 1, TextStrokeTransparency = 1 })
			if image then
				tween(image, 0.55, { ImageTransparency = 1 })
			end
		end)
	end
	if coins and coins > 0 then
		line(0, "+" .. UI.number(coins), GOLD, true)
	end
	if xp and xp > 0 then
		line(if coins and coins > 0 then 0.5 else 0.25, "+" .. xp .. " XP", LILAC, false)
	end
	tween(scale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(gui, 1.4, { StudsOffset = Vector3.new(0, 3.2, 0) })
end

-- Coins fly from a point on the screen into the purse: out in a little burst, then along a curve, one after another;
-- each lands with a clink a little higher than the last, and the purse bumps. `to`, optional: another purse (the Coin
-- Shop's): { wallet, layer (a ScreenGui that ignores the top bar's inset, drawn above it), bump, count }.
local function fly(from, amount, to)
	to = to or {}
	local wallet = to.wallet or ctx.wallet()
	local over = to.layer or layer
	local landed = to.bump or ctx.bump
	if not wallet or not wallet.Visible or wallet.AbsoluteSize.X <= 0 then
		return
	end
	local inset = over.AbsolutePosition -- the layer ignores the top bar's inset; AbsolutePosition does not
	local goal = wallet.AbsolutePosition + Vector2.new(wallet.AbsoluteSize.X * 0.22, wallet.AbsoluteSize.Y * 0.5) - inset
	local s = viewScale()
	local count = to.count or math.clamp(math.ceil(amount / 5), 3, 9)
	for i = 1, count do
		task.delay((i - 1) * 0.06, function()
			local coin = UI.image("icon_coin", { Name = "FlyingCoin", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(30 * s, 30 * s),
				Position = UDim2.fromOffset(from.X, from.Y), ZIndex = 50 }, over)
			local angle = math.random() * math.pi * 2
			local out = from + Vector2.new(math.cos(angle), math.sin(angle)) * (34 + math.random() * 30) * s
			tween(coin, 0.22, { Position = UDim2.fromOffset(out.X, out.Y) }, Enum.EasingStyle.Quad)
			task.wait(0.22)
			-- the curve: a control point above the straight line, so the coins arc into the purse
			local start, finish = out, goal
			local control = (start + finish) / 2 + Vector2.new(0, -120 * s)
			local t0 = os.clock()
			local duration = 0.5 + math.random() * 0.12
			while coin.Parent do
				local t = math.min(1, (os.clock() - t0) / duration)
				local e = t * t -- quicker towards the purse
				local p = start:Lerp(control, e):Lerp(control:Lerp(finish, e), e)
				coin.Position = UDim2.fromOffset(p.X, p.Y)
				coin.Size = UDim2.fromOffset(30 * s * (1 - 0.35 * e), 30 * s * (1 - 0.35 * e))
				if t >= 1 then
					break
				end
				task.wait()
			end
			coin:Destroy()
			ctx.sound("coin", 1 + math.min(i, 12) * 0.05, 0.22)
			landed()
		end)
	end
end

-- Where on the screen the coins set off from: just over the point the numbers popped at, or the middle of the screen
-- when there is no such point or it is out of sight.
local function screenPoint(pos)
	if typeof(pos) == "Vector3" then
		local point, onScreen = workspace.CurrentCamera:WorldToViewportPoint(pos)
		if onScreen and point.Z > 0 then
			return Vector2.new(point.X, point.Y - 40)
		end
	end
	local size = workspace.CurrentCamera.ViewportSize
	return Vector2.new(size.X / 2, size.Y * 0.55)
end

-- Something paid this player: { coins = n, xp = n, pos = Vector3 } (pos optional: the middle of the screen then).
function Rewards.earned(d)
	local coins = tonumber(d.coins) or 0
	local xp = tonumber(d.xp) or 0
	if typeof(d.pos) == "Vector3" then
		popWorld(d.pos, coins, xp)
	end
	if coins > 0 then
		fly(screenPoint(d.pos), coins)
	end
end

-- Bought coins (the Coin Shop's packs): `amount` coins fly from the middle of the screen into the purse, or `to`'s.
function Rewards.fly(amount, to)
	fly(screenPoint(nil), amount, to)
end

-- A level gained: rays of gold and violet turning behind "LEVEL UP!" and the new level, sparkles bursting out, for
-- about two and a half seconds. It never takes a click (the game goes on under it); the HUD's notification says what
-- the level brings.
function Rewards.levelUp(level)
	local s = viewScale()
	local burst = UI.new("Frame", { Name = "LevelUp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.34),
		Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 10 }, layer)
	local scale = UI.new("UIScale", { Scale = 0.3 * s }, burst)
	local gold = UI.image("fx_rays", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(560, 560), ImageColor3 = T.Gold, ImageTransparency = 1, ZIndex = 10 }, burst)
	local violet = UI.image("fx_rays", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(400, 400), ImageColor3 = Color3.fromRGB(176, 120, 255), ImageTransparency = 1, Rotation = 15, ZIndex = 11 }, burst)
	local glow = UI.image("glow_round", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, 220), ImageColor3 = Color3.fromRGB(255, 230, 160), ImageTransparency = 1, ZIndex = 12 }, burst)
	local title = UI.title({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -18), Size = UDim2.fromOffset(520, 76),
		Text = "LEVEL UP!", TextSize = 66, ZIndex = 14 }, burst, 3.5)
	local sub = UI.label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 40), Size = UDim2.fromOffset(400, 40),
		Text = "Level " .. tostring(level), FontFace = T.Heavy, TextSize = 34, TextColor3 = T.GoldLight, ZIndex = 14 }, burst, 2.5)
	tween(scale, 0.45, { Scale = s }, Enum.EasingStyle.Back)
	tween(gold, 0.3, { ImageTransparency = 0.15 })
	tween(violet, 0.3, { ImageTransparency = 0.3 })
	tween(glow, 0.3, { ImageTransparency = 0.35 })
	tween(gold, 2.6, { Rotation = 60 }, Enum.EasingStyle.Linear)
	tween(violet, 2.6, { Rotation = -45 }, Enum.EasingStyle.Linear)
	for i = 1, 16 do
		local angle = (i / 16) * math.pi * 2 + math.random() * 0.3
		local reach = 180 + math.random() * 110
		local size = 22 + math.random() * 18
		local sparkle = UI.image("orn_sparkle", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size, size), ImageColor3 = if i % 3 == 0 then Color3.fromRGB(214, 176, 255) else T.GoldLight, ZIndex = 13 }, burst)
		tween(sparkle, 0.9 + math.random() * 0.4, { Position = UDim2.new(0.5, math.cos(angle) * reach, 0.5, math.sin(angle) * reach * 0.7),
			Rotation = math.random(-180, 180), ImageTransparency = 1 }, Enum.EasingStyle.Quart)
	end
	task.delay(2.1, function()
		for _, item in ipairs({ gold, violet, glow }) do
			tween(item, 0.5, { ImageTransparency = 1 })
		end
		for _, label in ipairs({ title, sub }) do
			tween(label, 0.5, { TextTransparency = 1 })
			local stroke = label:FindFirstChildOfClass("UIStroke")
			if stroke then
				tween(stroke, 0.5, { Transparency = 1 })
			end
		end
		tween(scale, 0.5, { Scale = s * 1.15 })
		task.wait(0.55)
		burst:Destroy()
	end)
end

function Rewards.init(context)
	ctx = context
	layer = UI.new("ScreenGui", { Name = "SpellsmithRewards", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30 }, player:WaitForChild("PlayerGui"))
end

return Rewards
