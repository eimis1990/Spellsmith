-- What one client sees of the endless tower (wiki/concepts/endless-tower.md, since 2026-12-15). The server decides the
-- stages (TowerService.luau); this client only draws its own view of them:
--   * other wizards' tower enemies are taken out of this client's world (an enemy model's Owner attribute: a UserId that
--     is not this player's), those there at the start and each as it arrives, so the cursor, the aim, the target lock,
--     the boss bar and the enemy animator never meet one
--   * another wizard fighting in the tower (their TowerStage set) is drawn half see-through, as "in their own run"
--   * every gate shows its stage number (this lap's), "BOSS" on a boss stage, and is green and open up to this player's
--     highest stage plus one, red and solid past it: open on this client only, the server never trusts it. Since
--     2026-12-15 (the owner: "Green and red walls should be more green and red, not it's too much transparent") a gate
--     is a strong colour, its field of light scrolls up it and its two posts glow with it; walking through a green one
--     into the next stage plays a whoosh and a chime and the gate flashes; walking into a red one plays a thud, the
--     gate flashes and the toast says which stage to clear first. Since the owner's next notes that evening: an open
--     gate is fainter (0.55) and fades almost away, its field and its stage number with it, as the camera comes within
--     22 studs of it (walking through, the view is not green); passing one flashes its posts, not the gate; and the red
--     gate of a stage just unlocked breaks into square pieces that fall to the floor (`TowerDebris`), with a crash, as
--     the green one fades in behind them (the owner: "red wall would like a crash into square pieces that would drop
--     down revealing our green stage wall")
--   * the bar under the minimap anywhere in the tower (since 2026-12-15; until then only in a stage): "Stage n  ·  k
--     left", then "Stage n  ·  Clear", or "Endless Tower" between, and Lobby, which takes the player to the lobby's
--     spawn (the owner: "We need a way to teleport back into lobby")
--   * Stage 1's three runes, floating in arena 1's middle while one is owed (walking into one takes it: the server)
--   * the jump stone's list: the stages the player may jump to (TowerStages.jumps: every fifth stage cleared and the next,
--     scrolling, since 2026-12-15)
--   * Continue (since 2026-12-15, the owner: "if I went all the way to stage 20 and die then I need to go all the way to
--     the 20 again"): the hologram past the bridge, right of the path, its floating sign saying "CONTINUE" and the
--     furthest open stage, its prompt sending "continue"; and after a fall in the tower, a bar under the coins offering
--     Continue for 30 s
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Remotes = Shared:WaitForChild("Remotes")
local Config = require(Shared.Config)
local Stages = require(Shared.TowerStages)
local Zones = require(Shared.CastZones)
local Defs = require(Shared.SpellDefinitions)
local UI = require(script.Parent.UIKit)
local RuneArt = require(script.Parent.RuneArt)
local PlaceBar = require(script.Parent.PlaceBar)
local ShopArt = require(script.Parent.ShopArt)
local T = UI.Theme

local TowerController = {}

local player = Players.LocalPlayer
local OPEN, SHUT = Color3.fromRGB(40, 255, 100), Color3.fromRGB(255, 36, 52)
local OPEN_FIELD, SHUT_FIELD = Color3.fromRGB(150, 255, 180), Color3.fromRGB(255, 150, 160) -- the field's bands
-- how see-through each is (the owner, 2026-12-15: "green wall should be even more transparent"; through that day 0.62
-- and 0.38, then 0.32 and 0.16, then 0.55 and 0.16), and its field
local OPEN_SEE, SHUT_SEE = 0.72, 0.16
local OPEN_FIELD_SEE, SHUT_FIELD_SEE = 0.62, 0.05
local BREAK_DELAY = 2 -- a red gate breaks this long after the clear that unlocks it (the owner: so it is noticed)
local NEAR_IN, NEAR_OUT = 5, 22 -- the camera this near an open gate sees through it almost wholly; from this far it fades
local GONE = 0.94 -- an open gate's see-through with the camera at it
local FADE = 0.5 -- how see-through another wizard in the tower is drawn
local ctx
local bar, title -- the stage bar (PlaceBar) and its label
local runes = nil -- { parts } while Stage 1's runes float
local chooser = nil -- the jump stone's list, while open
local fields = {} -- the gates' field textures, scrolled up every frame
local inTowerNow = false -- the player stands in the tower (the bar shows)
local animUntil = setmetatable({}, { __mode = "k" }) -- [gate] = until when an animation, not the camera, sets its look
local seeNow = setmetatable({}, { __mode = "k" }) -- [gate] = the see-through last set by the camera's fade
local lastBest = nil -- the best stage at the last repaint: a rise opens one gate, which breaks
local breakAt = setmetatable({}, { __mode = "k" }) -- [gate] = when it breaks; until then it stays red
local padRefs = nil -- the Continue pad's prompt and sign, while it is streamed in
local continueBar, continueTitle -- the bar that offers Continue after a fall in the tower
local continueUntil = 0

---------------------------------------------------------------- other wizards' enemies

local function strangers(model)
	local owner = model:GetAttribute("Owner")
	if owner ~= nil and owner ~= player.UserId then
		model:Destroy() -- on this client only: the server keeps it for its owner
	end
end

---------------------------------------------------------------- other wizards in the tower

local function fadeOthers()
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Character then
			local k = if other:GetAttribute("TowerStage") ~= nil then FADE else 0
			for _, part in other.Character:GetDescendants() do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					part.LocalTransparencyModifier = k
				end
			end
		end
	end
end

---------------------------------------------------------------- gates

local function best()
	local tower = ctx.state.tower
	return tower and tower.best or 0
end

-- The lap of the stage the player is in (0 outside the tower).
local function lap()
	local stage = player:GetAttribute("TowerStage")
	return if stage then Stages.lap(stage) else 0
end

local function labelOf(gate)
	local gui = gate:FindFirstChild("StageLabel")
	if gui then
		return gui
	end
	gui = Instance.new("SurfaceGui")
	gui.Name = "StageLabel"
	gui.Face = Enum.NormalId.Back -- the side that faces the way in (south)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.Parent = gate
	local number = UI.label({ Name = "Number", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromScale(0.9, 0.3), FontFace = T.Title, TextScaled = true, TextColor3 = Color3.new(1, 1, 1) }, gui, false)
	UI.stroke(number, Color3.fromRGB(40, 16, 30), 3, 0, true)
	local boss = UI.label({ Name = "Boss", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58),
		Size = UDim2.fromScale(0.8, 0.14), FontFace = T.Heavy, TextScaled = true, TextColor3 = Color3.fromRGB(255, 226, 120), Text = "BOSS" }, gui, false)
	UI.stroke(boss, Color3.fromRGB(40, 16, 30), 2, 0, true)
	local back = gui:Clone() -- and the same on the far side
	back.Face = Enum.NormalId.Front
	back.Name = "StageLabelBack"
	back.Parent = gate
	return gui
end

-- Walking into a red gate: a thud where it is, the gate flashes, and the toast says which stage to clear first (at most
-- once a BUMP_EVERY). A red gate is solid on this client, so the wizard touching it is the wizard walking into it (the
-- Humanoid's MoveDirection reads 0 in a render step, so it cannot tell).
local BUMP_EVERY = 0.9
local bumpAt = 0
local hooked = setmetatable({}, { __mode = "k" })
local flash, hookBump -- (flash below)
local function bump(gate)
	local t = Zones.tower()
	local i = gate:GetAttribute("Arena")
	if not (gate.CanCollide and t and type(i) == "number") or os.clock() < bumpAt or breakAt[gate] then
		return -- (a gate about to break is not shut to the one who unlocked it)
	end
	bumpAt = os.clock() + BUMP_EVERY
	local stage = lap() * t.arenas + i
	ctx.sound("gate_bump", gate.Position, 1, 0.8)
	animUntil[gate] = os.clock() + 0.5
	flash(gate, 0, SHUT_SEE)
	ctx.toast(string.format("Clear Stage %d first", stage - 1), Color3.fromRGB(255, 120, 120))
end
hookBump = function(gate)
	if hooked[gate] then
		return
	end
	hooked[gate] = true
	gate.Touched:Connect(function(hit)
		local char = player.Character
		if char and hit:IsDescendantOf(char) then
			bump(gate)
		end
	end)
end

-- A red gate breaks open: square pieces of it (2 studs a side) flash, then from its middle outward come loose and fall
-- to the floor, tumbling, with a crash and a spray of sparks; they fade 2.2 s later. Behind them the gate, now green,
-- fades in. The pieces are this client's own, in the collision group TowerDebris: they meet the map and nothing else.
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"
local function shatter(gate)
	local cf, size = gate.CFrame, gate.Size
	local cols, rows = math.max(1, math.round(size.X / 2)), math.max(1, math.round(size.Y / 2))
	local w, h = size.X / cols, size.Y / rows
	local folder = workspace:FindFirstChild("Effects") or workspace
	local pieces = {}
	for c = 0, cols - 1 do
		for r = 0, rows - 1 do
			local piece = Instance.new("Part")
			piece.Name = "GateShard"
			piece.Size = Vector3.new(w * 0.92, h * 0.92, size.Z + 0.3)
			piece.CFrame = cf * CFrame.new(-size.X / 2 + w * (c + 0.5), -size.Y / 2 + h * (r + 0.5), 0)
			piece.Color = Color3.fromRGB(255, 210, 210)
			piece.Material = Enum.Material.Neon
			piece.Transparency = 0.1
			piece.Anchored, piece.CanCollide, piece.CanQuery, piece.CanTouch, piece.CastShadow = true, true, false, false, false
			piece.CollisionGroup = "TowerDebris"
			piece.Parent = folder
			TweenService:Create(piece, TweenInfo.new(0.18), { Color = SHUT }):Play()
			table.insert(pieces, piece)
		end
	end
	ctx.sound("gate_break", cf.Position, 1, 1)
	local burst = Instance.new("Part")
	burst.Name = "GateBurst"
	burst.Anchored, burst.CanCollide, burst.CanQuery, burst.CanTouch = true, false, false, false
	burst.Transparency = 1
	burst.Size = Vector3.new(size.X, size.Y, 1)
	burst.CFrame = cf
	burst.Parent = folder
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = SPARKLES
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 120, 120), Color3.fromRGB(255, 230, 150))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
	sparks.Lifetime = NumberRange.new(0.6, 1.2)
	sparks.Speed = NumberRange.new(6, 16)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Acceleration = Vector3.new(0, -18, 0)
	sparks.Rate = 0
	sparks.Parent = burst
	-- the gate, green now, comes in behind them
	animUntil[gate] = os.clock() + 1.6
	gate.Transparency = 1
	for _, child in gate:GetChildren() do
		if child.Name == "Field" and child:IsA("Texture") then
			child.Transparency = 1
			TweenService:Create(child, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.4), { Transparency = OPEN_FIELD_SEE }):Play()
		end
	end
	TweenService:Create(gate, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.4), { Transparency = OPEN_SEE }):Play()
	task.delay(0.15, function()
		sparks:Emit(60)
		local centre = cf.Position
		for _, piece in pieces do
			local off = piece.Position - centre
			local away = Vector3.new(off.X, off.Y * 0.6, 0).Magnitude
			task.delay(away * 0.012, function()
				if not piece.Parent then
					return
				end
				piece.Anchored = false
				local side = if math.random() < 0.5 then 1 else -1 -- tumbling out to either side of where the gate stood
				piece.AssemblyLinearVelocity = cf.LookVector * side * (1.5 + math.random() * 4)
					+ Vector3.new((math.random() - 0.5) * 5 + off.X * 0.25, 1 + math.random() * 5, 0)
				piece.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14
			end)
		end
	end)
	task.delay(2.4, function()
		for _, piece in pieces do
			if piece.Parent then
				TweenService:Create(piece, TweenInfo.new(0.6), { Transparency = 1, Size = piece.Size * 0.4 }):Play()
			end
		end
		task.wait(0.7)
		for _, piece in pieces do
			piece:Destroy()
		end
		burst:Destroy()
	end)
end

local paintGate
function paintGate(gate, unlocked)
	local i = gate:GetAttribute("Arena")
	if type(i) ~= "number" or not gate:IsA("BasePart") then
		return
	end
	local stage = lap() * Config.Tower.arenas + i
	local open = Stages.unlocked(best(), stage)
	if open and breakAt[gate] then
		open = false -- unlocked, but still red until it breaks
	elseif open and stage == unlocked and gate:GetAttribute("Open") == false then -- red a moment ago, unlocked now
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - gate.Position).Magnitude < 160 then
			-- it stays red a moment after the clear (the owner: "after 2s when enemies defeated, it happens now so fast that
			-- players won't even notice it"), then breaks
			open = false
			breakAt[gate] = os.clock() + BREAK_DELAY
			task.delay(BREAK_DELAY, function()
				if breakAt[gate] and gate.Parent then
					breakAt[gate] = nil
					paintGate(gate) -- green now
					shatter(gate)
				end
			end)
		end
	end
	gate.Color = if open then OPEN else SHUT
	gate.CanCollide = not open
	gate.CanTouch = not open -- walking into a red one is felt (bump)
	gate.Transparency = if open then OPEN_SEE else SHUT_SEE -- a green wall of light to walk through, a red one
	seeNow[gate] = nil
	gate:SetAttribute("Open", open)
	hookBump(gate)
	for _, child in gate:GetChildren() do
		if child.Name == "Post" and child:IsA("BasePart") then
			child.Color = gate.Color
		elseif child.Name == "Field" and child:IsA("Texture") then
			child.Color3 = if open then OPEN_FIELD else SHUT_FIELD
			child.Transparency = if open then OPEN_FIELD_SEE else SHUT_FIELD_SEE
			if not table.find(fields, child) then
				table.insert(fields, child)
			end
		end
	end
	labelOf(gate)
	for _, name in { "StageLabel", "StageLabelBack" } do
		local gui = gate:FindFirstChild(name)
		if gui then
			gui.Number.Text = "Stage " .. stage
			gui.Boss.Visible = Stages.boss(stage) ~= nil
		end
	end
end

-- Each frame: an open gate the camera is near fades almost away, its field, posts and stage number with it, so walking
-- through one the view stays clear; one the camera has left is as before. A gate an animation is drawing is left to it.
local function gateLooks()
	local cam = workspace.CurrentCamera
	local map = workspace:FindFirstChild("Map")
	local tower = map and map:FindFirstChild("Tower")
	local gates = tower and tower:FindFirstChild("Gates")
	if not (cam and gates) then
		return
	end
	local cp, now = cam.CFrame.Position, os.clock()
	for _, gate in gates:GetChildren() do
		if gate:IsA("BasePart") and gate:GetAttribute("Open") == true and (animUntil[gate] or 0) < now then
			local p = gate.Position
			local near = 0
			if math.abs(cp.X - p.X) < gate.Size.X / 2 + 8 and cp.Y < p.Y + gate.Size.Y / 2 + 10 then
				near = math.clamp((NEAR_OUT - math.abs(cp.Z - p.Z)) / (NEAR_OUT - NEAR_IN), 0, 1)
			end
			local see = OPEN_SEE + (GONE - OPEN_SEE) * near
			if seeNow[gate] == nil or math.abs(seeNow[gate] - see) > 0.01 then
				seeNow[gate] = see
				gate.Transparency = see
				for _, child in gate:GetChildren() do
					if child.Name == "Field" and child:IsA("Texture") then
						child.Transparency = OPEN_FIELD_SEE + (0.98 - OPEN_FIELD_SEE) * near
					elseif child.Name == "Post" and child:IsA("BasePart") then
						child.Transparency = 0.8 * near -- they glow hard at the edges of a view from the neck
					elseif child:IsA("SurfaceGui") then
						child.Enabled = near < 0.5
					end
				end
			end
		end
	end
end

function TowerController.refresh()
	local map = workspace:FindFirstChild("Map")
	local tower = map and map:FindFirstChild("Tower")
	local gates = tower and tower:FindFirstChild("Gates")
	local b = best()
	local unlocked = if lastBest ~= nil and b > lastBest then b + 1 else nil -- the stage a clear has just opened
	lastBest = b
	for _, gate in ipairs(gates and gates:GetChildren() or {}) do
		paintGate(gate, unlocked)
	end
	TowerController.refreshPad()
	TowerController.refreshRunes()
	TowerController.refreshBar()
end

---------------------------------------------------------------- Continue: the pad by the bridge, and after a fall

-- While either of the tower's bars shows, the HUD's goals panel steps aside (they share the place under the coins): a
-- client-side attribute, TowerBar, that HUDController reads.
local function syncBars()
	local shown = (bar ~= nil and bar.Parent.Enabled) or (continueBar ~= nil and continueBar.Parent.Enabled)
	if (player:GetAttribute("TowerBar") == true) ~= shown then
		player:SetAttribute("TowerBar", shown or nil)
	end
end

-- The hologram's floating sign ("CONTINUE", "Stage n"), its column of light, its sparks and its prompt, for a player who
-- has cleared a stage; hidden from one who has cleared none (their Stage 1 is right there). The prompt sends "continue"
-- (TowerService). The sign bobs (the render step below).
function TowerController.refreshPad()
	if not padRefs or not padRefs.prompt.Parent then
		return
	end
	local n = Stages.continueTo(best())
	local show = best() >= 1 and n ~= nil
	padRefs.prompt.Enabled = show
	padRefs.prompt.ObjectText = if n then "Stage " .. n else ""
	padRefs.gui.Enabled = show
	padRefs.stage.Text = if n then "Stage " .. n else ""
	for _, d in padRefs.pad:GetDescendants() do
		if d:IsA("Beam") or d:IsA("ParticleEmitter") or d:IsA("PointLight") then
			d.Enabled = show
		end
	end
end

-- Hooked again each time the pad streams back in (since 2026-12-16 it is hooked once per instance: the same pad can come
-- back, and a second sign, its stage stale, stood over the first after a run up to stage 60).
local function hookPad(pad)
	local prompt, at = pad:WaitForChild("ContinuePrompt", 5), pad:WaitForChild("Sign", 5)
	if not (prompt and at) then
		return
	end
	if not prompt:GetAttribute("Hooked") then
		prompt:SetAttribute("Hooked", true)
		prompt.Triggered:Connect(function()
			Remotes.Tower:FireServer("continue")
		end)
	end
	local old = pad:FindFirstChild("ContinueSign")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "ContinueSign"
	gui.Adornee = at
	gui.Size = UDim2.fromScale(9, 3.6)
	gui.LightInfluence = 0
	gui.MaxDistance = 160
	gui.Parent = pad
	UI.image("glow_round", { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromScale(1.3, 1.5),
		ImageColor3 = Color3.fromRGB(90, 235, 255), ImageTransparency = 0.45, ZIndex = 0 }, gui)
	local head = UI.label({ Name = "Head", Size = UDim2.fromScale(1, 0.32), FontFace = T.Heavy, TextScaled = true,
		TextColor3 = Color3.fromRGB(150, 250, 255), Text = "CONTINUE", ZIndex = 2 }, gui, false)
	UI.stroke(head, Color3.fromRGB(10, 60, 90), 2, 0, true)
	local stage = UI.label({ Name = "Stage", Position = UDim2.fromScale(0, 0.32), Size = UDim2.fromScale(1, 0.68), FontFace = T.Title,
		TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = "", ZIndex = 2 }, gui, false)
	UI.stroke(stage, Color3.fromRGB(10, 90, 140), 3, 0, true)
	padRefs = { prompt = prompt, gui = gui, stage = stage, pad = pad, sign = at, signUp = at.Position.X }
	TowerController.refreshPad()
end

-- After a fall in the tower, back at the lobby's spawn: a bar under the coins offers Continue (one click) for 30 s, or
-- until the player walks into the tower.
local function offerContinue()
	local n = Stages.continueTo(best())
	if not (continueBar and n and best() >= 1) then
		return
	end
	continueTitle.Text = "Back to Stage " .. n
	continueBar.Parent.Enabled = true
	continueUntil = os.clock() + 30
	syncBars()
end

local function buildContinue()
	local gui = UI.new("ScreenGui", { Name = "SpellsmithContinue", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	continueBar, continueTitle = PlaceBar.new(gui, "", function()
		gui.Enabled = false
		syncBars()
		Remotes.Tower:FireServer("continue")
	end, { button = "Continue", instant = true, colour = Color3.fromRGB(34, 140, 116) })
end

---------------------------------------------------------------- the stage bar

function TowerController.refreshBar()
	if not bar then
		return
	end
	local stage = player:GetAttribute("TowerStage")
	bar.Parent.Enabled = (stage ~= nil or inTowerNow) and not (continueBar and continueBar.Parent.Enabled)
	syncBars()
	TowerController.refreshEssence()
	if not stage then
		title.Text = "Endless Tower"
		return
	end
	local left = player:GetAttribute("TowerLeft")
	local cleared = player:GetAttribute("TowerCleared") == true
	if cleared then
		title.Text = string.format("Stage %d  ·  Clear", stage)
	elseif type(left) == "number" then
		title.Text = string.format("Stage %d  ·  %d left", stage, left)
	else
		title.Text = string.format("Stage %d", stage)
	end
end

-- The bar's essence counter (since 2026-12-16, wiki/concepts/gear-and-enchanting.md): a violet crystal and the essence
-- held, between the stage and Lobby; the crystals earned fly into it (Rewards.essence).
local essence -- { frame (the crystal), text, bump }
function TowerController.refreshEssence()
	if essence then
		essence.text.Text = UI.number(ctx.state.essence or 0)
	end
end

-- Where earned essence flies: the counter while the bar shows, else nowhere.
function TowerController.essenceTarget()
	if bar and bar.Parent.Enabled and essence then
		return { frame = essence.frame, bump = essence.bump }
	end
	return nil
end

local function buildBar()
	local gui = UI.new("ScreenGui", { Name = "SpellsmithTower", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	bar, title = PlaceBar.new(gui, "", function()
		Remotes.Tower:FireServer("leave")
	end, { button = "Lobby" })
	local strip = bar:FindFirstChild("Bar")
	local leave = strip and strip:FindFirstChild("Leave")
	if strip and leave then
		leave.LayoutOrder = 3
		local chip = UI.new("Frame", { Name = "Essence", LayoutOrder = 2, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30) }, strip)
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 3),
			SortOrder = Enum.SortOrder.LayoutOrder }, chip)
		local icon = UI.new("ImageLabel", { Name = "Crystal", LayoutOrder = 1, BackgroundTransparency = 1, Image = ShopArt.essence, Size = UDim2.fromOffset(28, 28) }, chip)
		local text = UI.label({ Name = "Amount", LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), Text = "0", FontFace = T.Heavy,
			TextSize = 18, TextColor3 = Color3.fromRGB(104, 36, 160) }, chip, false)
		local pop = UI.new("UIScale", {}, icon)
		essence = { frame = icon, text = text, bump = function()
			pop.Scale = 1.3
			TweenService:Create(pop, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end }
	end
end

---------------------------------------------------------------- Stage 1's runes

local function runeSpots()
	local centre = Zones.arenaCentre(1)
	local spots = {}
	local n = #Config.Tower.firstRunes
	for i = 1, n do
		spots[i] = centre + Vector3.new((i - (n + 1) / 2) * Config.Tower.runeSpacing, 0, 0)
	end
	return spots
end

function TowerController.refreshRunes()
	local tower = ctx.state.tower
	local owed = tower and tower.rune == "owed" and Zones.tower() ~= nil
	if owed and not runes then
		runes = {}
		for i, spot in ipairs(runeSpots()) do
			local id = Config.Tower.firstRunes[i]
			local def = Defs.find(id)
			local anchor = Instance.new("Part")
			anchor.Name = "TowerRune_" .. id
			anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
			anchor.Transparency = 1
			anchor.Size = Vector3.one
			anchor.Position = spot + Vector3.new(0, 4, 0)
			anchor.Parent = workspace
			local ring = Instance.new("Part") -- a glowing ring on the floor under it
			ring.Name = "Ring"
			ring.Shape = Enum.PartType.Cylinder
			ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch = true, false, false, false
			ring.Material = Enum.Material.Neon
			ring.Color = def and def.color or T.Gold
			ring.Transparency = 0.45
			ring.Size = Vector3.new(0.12, Config.Tower.runeReach * 2, Config.Tower.runeReach * 2)
			ring.CFrame = CFrame.new(spot + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			ring.Parent = anchor
			local gui = Instance.new("BillboardGui")
			gui.Name = "Rune"
			gui.Size = UDim2.fromScale(4.2, 5.2)
			gui.LightInfluence = 0
			gui.MaxDistance = 160
			gui.Parent = anchor
			local icon = UI.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(1, 0.8) }, gui)
			UI.new("UIAspectRatioConstraint", {}, icon)
			if def then
				RuneArt.apply(icon, def)
			end
			local name = UI.label({ Name = "Name", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1.4, 0.2),
				FontFace = T.Title, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = def and def.name or id }, gui, false)
			UI.stroke(name, T.Ink, 2, 0, true)
			local light = Instance.new("PointLight")
			light.Color = def and def.color or T.Gold
			light.Range = 12
			light.Brightness = 1.4
			light.Parent = anchor
			table.insert(runes, { part = anchor, base = anchor.Position, phase = i })
		end
	elseif not owed and runes then
		for _, r in ipairs(runes) do
			r.part:Destroy()
		end
		runes = nil
	end
end

---------------------------------------------------------------- the jump stone

local function closeChooser()
	if chooser then
		chooser:Destroy()
		chooser = nil
	end
end

local function openChooser()
	closeChooser()
	local list = Stages.jumps(best())
	local gui = UI.new("ScreenGui", { Name = "SpellsmithJump", ResetOnSpawn = false, DisplayOrder = 30 }, player.PlayerGui)
	chooser = gui
	local rowsH = math.min(46 * #list, 46 * 7) -- at most seven rows show; the rest scroll (every fifth stage cleared)
	local card = UI.new("Frame", { Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, 112 + rowsH), BackgroundColor3 = Color3.fromRGB(46, 28, 70), BackgroundTransparency = 0.05 }, gui)
	UI.corner(card, 14)
	UI.stroke(card, T.Gold, 2, 0.1)
	UI.label({ Name = "Title", Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 30), Text = "Tower Stone", FontFace = T.Title,
		TextSize = 24, TextColor3 = T.GoldLight }, card, true)
	local scroll = UI.new("ScrollingFrame", { Name = "Stages", Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 0, rowsH),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.fromOffset(0, 46 * #list),
		CanvasPosition = Vector2.new(0, math.max(0, 46 * #list - rowsH)) }, card) -- the furthest at the bottom, in view
	for k, n in ipairs(list) do
		local row = UI.button({ Name = "Stage" .. n, Position = UDim2.fromOffset(24, 46 * (k - 1)), Size = UDim2.new(1, -48, 0, 38),
			BackgroundColor3 = Color3.fromRGB(88, 56, 140), Text = if n > best() then string.format("Stage %d  ·  Next", n)
				elseif Stages.boss(n) then string.format("Stage %d  ·  Boss", n) else string.format("Stage %d", n),
			FontFace = T.Heavy, TextSize = 18, TextColor3 = Color3.new(1, 1, 1) }, scroll)
		UI.corner(row, 8)
		row.Activated:Connect(function()
			Remotes.Tower:FireServer("jump", n)
			closeChooser()
		end)
	end
	local close = UI.button({ Name = "Close", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(120, 34),
		BackgroundColor3 = Color3.fromRGB(142, 106, 66), Text = "Close", FontFace = T.Heavy, TextSize = 16, TextColor3 = Color3.fromRGB(255, 244, 218) }, card)
	UI.corner(close, 8)
	close.Activated:Connect(closeChooser)
end

local function watchStone(tower)
	local function hook(stone)
		local prompt = stone:FindFirstChild("JumpPrompt", true)
		if prompt and not prompt:GetAttribute("Hooked") then -- once per prompt, however often the stone streams back in
			prompt:SetAttribute("Hooked", true)
			prompt.Triggered:Connect(openChooser)
		end
	end
	local stone = tower:FindFirstChild("JumpStone")
	if stone then
		hook(stone)
	end
	local pad = tower:FindFirstChild("ContinuePad")
	if pad then
		task.spawn(hookPad, pad)
	end
	tower.ChildAdded:Connect(function(child)
		if child.Name == "JumpStone" then
			task.wait()
			hook(child)
		elseif child.Name == "ContinuePad" then
			task.wait()
			hookPad(child)
		end
	end)
end

---------------------------------------------------------------- walking through a gate, and into one

-- Each frame in a neck: crossing an open gate northwards (into the next stage) whooshes and chimes, and the gate
-- flashes. (Walking into a shut one: bump, above.)
local lastZ = nil
local function gateNamed(i)
	local map = workspace:FindFirstChild("Map")
	local tower = map and map:FindFirstChild("Tower")
	local gates = tower and tower:FindFirstChild("Gates")
	return gates and gates:FindFirstChild("Gate" .. i)
end
flash = function(gate, see, back)
	if gate and gate:IsA("BasePart") then
		gate.Transparency = see
		TweenService:Create(gate, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Transparency = back }):Play()
	end
end
local function watchGates()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local t = Zones.tower()
	if not (root and hum and hum.Health > 0 and t) then
		lastZ = nil
		return
	end
	local pos = root.Position
	if math.abs(pos.X - t.origin.X) > Config.Tower.neck / 2 + 2 then
		lastZ = pos.Z
		return
	end
	local i = math.floor((t.gate1.Z - pos.Z) / t.pitch + 0.5) + 1 -- the nearest gate
	if i >= 1 and i <= t.arenas + 1 then
		local gz = t.gate1.Z - t.pitch * (i - 1)
		local stage = lap() * t.arenas + i
		local open = Stages.unlocked(best(), stage)
		if open and lastZ and lastZ > gz and pos.Z <= gz then
			ctx.sound("gate_pass", Vector3.new(t.origin.X, pos.Y, gz), 1, 0.7)
			local gate = gateNamed(i) -- its posts flash white; the gate itself stays clear to see through
			for _, post in gate and gate:GetChildren() or {} do
				if post.Name == "Post" and post:IsA("BasePart") then
					post.Color = Color3.new(1, 1, 1)
					TweenService:Create(post, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Color = OPEN }):Play()
				end
			end
		end
	end
	lastZ = pos.Z
end

---------------------------------------------------------------- start

-- ctx: { enemies = workspace.Enemies, state = the client's progress, sound(name, pos, pitch, volume), toast(text, colour) }
function TowerController.start(context)
	ctx = context
	for _, model in ipairs(ctx.enemies:GetChildren()) do
		strangers(model)
	end
	ctx.enemies.ChildAdded:Connect(strangers)
	buildBar()
	buildContinue()
	-- a fall in the tower: back at the lobby's spawn, Continue is offered (offerContinue)
	local fellInTower = false
	local function watchFall(char)
		local hum = char:WaitForChild("Humanoid", 10)
		if hum then
			hum.Died:Connect(function()
				if player:GetAttribute("TowerStage") ~= nil or inTowerNow then
					fellInTower = true
				end
			end)
		end
	end
	if player.Character then
		task.spawn(watchFall, player.Character)
	end
	player.CharacterAdded:Connect(function(char)
		task.spawn(watchFall, char)
		if fellInTower then
			fellInTower = false
			task.delay(1, offerContinue)
		end
	end)
	for _, name in { "TowerStage", "TowerLeft", "TowerCleared" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			if name == "TowerStage" then
				TowerController.refresh()
			else
				TowerController.refreshBar()
			end
		end)
	end
	task.spawn(function()
		local map = workspace:WaitForChild("Map")
		local tower = map:WaitForChild("Tower", 60)
		if not tower then
			return
		end
		local gates = tower:WaitForChild("Gates", 60)
		if gates then
			gates.ChildAdded:Connect(function(gate)
				task.wait()
				paintGate(gate)
			end)
		end
		watchStone(tower)
		TowerController.refresh()
	end)
	-- the runes bob and turn; the gates' fields scroll up; walking through or into a gate; other wizards in the tower
	-- stay faded; the bar shows while the player is in the tower
	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		if runes then
			for _, r in ipairs(runes) do
				r.part.Position = r.base + Vector3.new(0, math.sin(t * 2 + r.phase) * 0.6, 0)
			end
		end
		if padRefs and padRefs.sign.Parent then -- the hologram's sign floats up and down
			padRefs.sign.Position = Vector3.new(padRefs.signUp + math.sin(t * 1.6) * 0.35, 0, 0)
		end
		for k = #fields, 1, -1 do
			local field = fields[k]
			if field.Parent then
				field.OffsetStudsV = (t * 4) % 16
			else
				table.remove(fields, k) -- its gate streamed out
			end
		end
		watchGates()
		gateLooks()
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			fadeOthers()
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local now = root ~= nil and Zones.tower() ~= nil and Zones.inTower(root.Position)
			if now ~= inTowerNow then
				inTowerNow = now
				TowerController.refreshBar()
			end
			if continueBar and continueBar.Parent.Enabled and (inTowerNow or os.clock() > continueUntil) then
				continueBar.Parent.Enabled = false -- in the tower again, or not taken
				TowerController.refreshBar()
			end
		end
	end)
end

return TowerController
