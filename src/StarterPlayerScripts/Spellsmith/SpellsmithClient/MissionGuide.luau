-- Mission 1's first-run guide (wiki/concepts/onboarding.md), after the owner's request of 2026-12-11. It plays once per
-- player, on a Mission 1 trip, when the cinematic is over, until the player has finished it (the server's saved
-- guideM1 flag).
--
--   1-3. The world dims, the player's movement stops and enemies leave them alone (the server's GuideHold), and a card
--        explains one control at a time, with a pulsing ring and a bouncing arrow on its button; the guide waits until
--        the player uses it: cast a spell, teleport, raise the shield.
--   4.   A straight line of arrows from the player to the first Golden Key's chest, the Frost Slimes' (KeyIndex 1); a
--        card at the top says what to do there: get to it, beat its guards, open it.
--   5.   When the key has flown into its slot, a popup says the second key opens the Boss Gate, with the second slot
--        ringed, until the player presses "Got it". Then the server saves the guide as done.
--
-- Leaving the mission stops it; it starts over on the next trip. Nothing here decides anything: the server owns the
-- run, the keys and the hold.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local UI = require(script.Parent:WaitForChild("UIKit"))
local T = UI.Theme

local MissionGuide = {}

local player = Players.LocalPlayer
local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local GOLD = Color3.fromRGB(255, 214, 110)
local CREAM = Color3.fromRGB(255, 246, 226)
local PANEL = Color3.fromRGB(38, 22, 62)
local NEAR_CHEST = 34 -- studs: closer than this, the route gives way to "beat the guards"

-- ctx: state, remote(what), target(name) -> GuiObject, keySlot(i) -> GuiObject, setControls(on), arrows(step|nil),
-- sound(name)
local ctx
local pulse = Instance.new("BindableEvent") -- what the player did: "cast", "teleport", "shield", mission events
local running = false
local dimGui, ringGui, cardGui
local dim, card, ring, pointer
local ringTarget = nil
local ringRound = true

local INTRO = {
	{
		kind = "cast", target = "cast", count = "1 / 3",
		title = "Defeat enemies with spells",
		body = touch and "Tap the Cast button to throw the spell in your selected slot. Try it now!"
			or "Aim with the mouse and click to throw the spell in your selected slot. Try it now!",
		key = touch and "TAP CAST" or "CLICK",
	},
	{
		kind = "teleport", target = "teleport", count = "2 / 3",
		title = "Teleport out of trouble",
		body = "Blink forward the way you face, out of a tight spot or a slam's circle. Try it now!",
		key = touch and "TAP TELEPORT" or "Q",
	},
	{
		kind = "shield", target = "shield", count = "3 / 3",
		title = "Raise your shield",
		body = "For 5 seconds every hit on you is halved. It is ready again after 10 seconds. Try it now!",
		key = touch and "TAP SHIELD" or "F",
	},
}

---------------------------------------------------------------- the look

local function label(parent, props)
	local l = UI.label(props, parent)
	l.TextWrapped = true
	return l
end

local function build()
	dimGui = UI.new("ScreenGui", { Name = "SpellsmithGuideDim", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, Enabled = false }, player.PlayerGui)
	dim = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0 }, dimGui)

	ringGui = UI.new("ScreenGui", { Name = "SpellsmithGuideRing", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 32, Enabled = false }, player.PlayerGui)
	ring = UI.new("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(100, 100) }, ringGui)
	UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
	UI.new("UIStroke", { Color = GOLD, Thickness = 5, Transparency = 0 }, ring)
	pointer = UI.new("TextLabel", { Name = "Pointer", AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Size = UDim2.fromOffset(60, 56),
		Text = "▼", TextColor3 = GOLD, TextSize = 54, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0,
		TextStrokeColor3 = Color3.fromRGB(40, 20, 60) }, ringGui)

	cardGui = UI.new("ScreenGui", { Name = "SpellsmithGuide", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 31, Enabled = false }, player.PlayerGui)
	card = UI.new("Frame", { Name = "Card", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(560, 150), BackgroundColor3 = PANEL, BackgroundTransparency = 0.06 }, cardGui)
	UI.new("UICorner", { CornerRadius = UDim.new(0, 16) }, card)
	UI.new("UIStroke", { Color = GOLD, Thickness = 3 }, card)
	UI.new("UIScale", { Name = "Scale" }, card)
	label(card, { Name = "Count", Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -40, 0, 22), Text = "",
		FontFace = T.Heavy, TextSize = 16, TextColor3 = T.Lilac, TextXAlignment = Enum.TextXAlignment.Left })
	label(card, { Name = "Title", Position = UDim2.fromOffset(20, 30), Size = UDim2.new(1, -40, 0, 38), Text = "",
		FontFace = T.Title, TextSize = 30, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left })
	label(card, { Name = "Body", Position = UDim2.fromOffset(20, 70), Size = UDim2.new(1, -170, 0, 66), Text = "",
		FontFace = T.Regular, TextSize = 19, TextColor3 = CREAM, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top })
	local key = UI.new("Frame", { Name = "Key", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0, 100),
		Size = UDim2.fromOffset(130, 54), BackgroundColor3 = Color3.fromRGB(255, 236, 190) }, card)
	UI.new("UICorner", { CornerRadius = UDim.new(0, 10) }, key)
	UI.new("UIStroke", { Color = Color3.fromRGB(150, 98, 40), Thickness = 3 }, key)
	label(key, { Name = "Text", Size = UDim2.fromScale(1, 1), Text = "", FontFace = T.Heavy, TextSize = 24,
		TextColor3 = Color3.fromRGB(70, 40, 20) }).TextScaled = false
	local ok = UI.new("TextButton", { Name = "Ok", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0, 100),
		Size = UDim2.fromOffset(130, 54), BackgroundColor3 = Color3.fromRGB(246, 178, 44), Text = "Got it",
		FontFace = T.Heavy, TextSize = 24, TextColor3 = Color3.fromRGB(60, 30, 10), AutoButtonColor = true, Visible = false }, card)
	UI.new("UICorner", { CornerRadius = UDim.new(0, 10) }, ok)
	UI.new("UIStroke", { Color = Color3.fromRGB(255, 240, 200), Thickness = 3 }, ok)
	ok.Activated:Connect(function()
		pulse:Fire("ok")
	end)
	if ctx.topCard then
		ctx.topCard(card) -- the HUD keeps its banner and shield bar clear of it
	end
end

-- The card: a step's count, title, body and key (or, with ok, the "Got it" button instead of the key).
local function showCard(count, title, body, key, ok, compact)
	card.Count.Text = count or ""
	card.Title.Text = title
	card.Body.Text = body
	card.Key.Visible = key ~= nil and not ok
	card.Key.Text.Text = key or ""
	card.Ok.Visible = ok == true
	card.Body.Size = UDim2.new(1, (key or ok) and -170 or -40, 0, 66)
	card.Size = UDim2.fromOffset(560, compact and 132 or 150)
	cardGui.Enabled = true
	card.Scale.Scale = 0.85
	TweenService:Create(card.Scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function hideCard()
	cardGui.Enabled = false
end

-- Rings a HUD element and points at it, until it is set to nil.
local function highlight(target, round)
	ringTarget = target
	ringRound = round ~= false
	ring.UICorner.CornerRadius = ringRound and UDim.new(0.5, 0) or UDim.new(0, 14)
	ringGui.Enabled = target ~= nil
end

local function setDim(on)
	dimGui.Enabled = on
end

-- Every frame: the ring follows its target and pulses, the pointer bobs above it; the card sits under the top bar.
local function step()
	local inset = GuiService:GetGuiInset().Y
	card.Position = UDim2.new(0.5, 0, 0, inset + 8) -- at the top, under Roblox's bar
	if ringTarget and ringTarget.Parent then
		local pos, size = ringTarget.AbsolutePosition, ringTarget.AbsoluteSize
		local t = os.clock()
		local grow = 1 + 0.08 * (0.5 + 0.5 * math.sin(t * 6))
		local w = (math.max(size.X, size.Y) + 18) * grow
		ring.Size = ringRound and UDim2.fromOffset(w, w) or UDim2.fromOffset((size.X + 18) * grow, (size.Y + 18) * grow)
		ring.Position = UDim2.fromOffset(pos.X + size.X / 2, pos.Y + size.Y / 2 + inset)
		ring.UIStroke.Transparency = 0.15 * (0.5 + 0.5 * math.sin(t * 6))
		pointer.Position = UDim2.fromOffset(pos.X + size.X / 2, pos.Y + inset - 10 - 10 * math.abs(math.sin(t * 4)))
	end
end

---------------------------------------------------------------- waiting

local function inMission()
	return player:GetAttribute("Mission") == 1
end

-- Waits until the player does one of `kinds` (a set), or leaves the mission. Returns the kind and its data, or nil.
local function waitFor(kinds)
	while true do
		local kind, data = pulse.Event:Wait()
		if kind == "abort" then
			return nil
		end
		if kinds[kind] then
			return kind, data
		end
	end
end

local function chest(index)
	local folder = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Mission1B")
	local boxes = folder and folder:FindFirstChild("KeyBoxes")
	for _, box in ipairs(boxes and boxes:GetChildren() or {}) do
		if box:GetAttribute("KeyIndex") == index then
			return box
		end
	end
	return nil
end

---------------------------------------------------------------- the guide

local function finish(done)
	running = false
	highlight(nil)
	setDim(false)
	hideCard()
	ctx.arrows(nil)
	ctx.setControls(true)
	ctx.remote(done and "done" or "release")
	if done then
		ctx.state.guideM1 = "done"
	end
end

local function run()
	-- 1-3: one control at a time, the world held still
	ctx.remote("hold")
	ctx.setControls(false)
	setDim(true)
	for _, s in ipairs(INTRO) do
		showCard(s.count, s.title, s.body, s.key)
		highlight(ctx.target(s.target), s.target ~= "cast" or touch)
		ctx.remote("hold") -- renewed for each step: the server lifts a hold by itself after a while
		if not waitFor({ [s.kind] = true }) then
			return finish(false)
		end
		ctx.sound("click")
		card.Title.Text = "Well done!"
		task.wait(0.9)
		if not inMission() then
			return finish(false)
		end
	end
	highlight(nil)
	setDim(false)
	ctx.setControls(true)
	ctx.remote("release")

	-- 4: to the first key's chest, past its guards
	local box = chest(1)
	if not box then
		return finish(true) -- a map without the chest: nothing more to show
	end
	local at = box:GetPivot().Position
	showCard("FIRST GOLDEN KEY", "Find the first Golden Key",
		"Follow the arrows to the chest in the ice cavern. Frost Slimes guard it.", nil, false, true)
	local phase = "travel"
	ctx.arrows({ route = { { at.X, at.Z } }, marker = at + Vector3.new(0, 7, 0), text = "Golden Key" })
	local keyGot = false
	local watcher = task.spawn(function()
		while running and not keyGot do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and phase == "travel" then
				if (root.Position - at).Magnitude < NEAR_CHEST then
					phase = "guards"
					showCard("FIRST GOLDEN KEY", "Defeat the guards",
						"Beat the Frost Slimes round the chest. Its ward breaks when the last one falls.", nil, false, true)
				end
			end
			task.wait(1)
		end
	end)
	while true do
		local kind, d = waitFor({ chestUnlocked = true, keyCollected = true })
		if not kind then
			task.cancel(watcher)
			return finish(false)
		end
		if kind == "chestUnlocked" and phase ~= "open" then
			phase = "open"
			showCard("FIRST GOLDEN KEY", "Open the chest",
				touch and "The ward is broken. Walk up to the chest and tap its prompt." or "The ward is broken. Walk up to the chest and press E.",
				nil, false, true)
			ctx.arrows({ route = { { at.X, at.Z } }, marker = at + Vector3.new(0, 7, 0), text = "Open me" })
		elseif kind == "keyCollected" then
			keyGot = true
			break
		end
	end
	task.cancel(watcher)
	ctx.arrows(nil)
	hideCard()

	-- 5: one key of two, and where the second is
	task.wait(1.7) -- the key flies into its slot first
	if not inMission() then
		return finish(false)
	end
	ctx.remote("hold")
	ctx.setControls(false)
	setDim(true)
	showCard("1 OF 2 GOLDEN KEYS", "One more key to find",
		"The Boss Gate opens only with both Golden Keys. Find the second chest, guarded by Armored Golems, and bring its key.",
		nil, true)
	highlight(ctx.keySlot(2), false)
	if not waitFor({ ok = true }) then
		return finish(false)
	end
	ctx.sound("click")
	finish(true)
end

---------------------------------------------------------------- hooks

function MissionGuide.init(context)
	ctx = context
	build()
	RunService.RenderStepped:Connect(function()
		if running then
			step()
		end
	end)
	player:GetAttributeChangedSignal("Mission"):Connect(function()
		if running and not inMission() then
			pulse:Fire("abort")
		end
	end)
end

-- After a mission's cinematic: starts the guide on Mission 1 if this player has not finished it yet.
function MissionGuide.start(missionId)
	if missionId ~= 1 or running or ctx.state.guideM1 == "done" or not inMission() then
		return
	end
	running = true
	task.spawn(function()
		local ok, err = pcall(run)
		if not ok then
			warn("[Spellsmith] Mission 1 guide stopped: " .. tostring(err))
			if running then
				finish(false)
			end
		end
	end)
end

-- What the player just did ("cast", "teleport", "shield") or what the mission reported ("chestUnlocked",
-- "keyCollected"), for the guide's steps.
function MissionGuide.on(kind, data)
	if running then
		pulse:Fire(kind, data)
	end
end

function MissionGuide.active()
	return running
end

return MissionGuide
