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
--     gate flashes and the toast says which stage to clear first
--   * the bar under the minimap anywhere in the tower (since 2026-12-15; until then only in a stage): "Stage n  ·  k
--     left", then "Stage n  ·  Clear", or "Endless Tower" between, and Lobby, which takes the player to the lobby's
--     spawn (the owner: "We need a way to teleport back into lobby")
--   * Stage 1's three runes, floating in arena 1's middle while one is owed (walking into one takes it: the server)
--   * the jump stone's list: the stages the player may jump to (TowerStages.jumps)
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
local T = UI.Theme

local TowerController = {}

local player = Players.LocalPlayer
local OPEN, SHUT = Color3.fromRGB(40, 255, 100), Color3.fromRGB(255, 36, 52)
local OPEN_FIELD, SHUT_FIELD = Color3.fromRGB(150, 255, 180), Color3.fromRGB(255, 150, 160) -- the field's bands
local OPEN_SEE, SHUT_SEE = 0.32, 0.16 -- how see-through each is (until 2026-12-15: 0.62 and 0.38)
local FADE = 0.5 -- how see-through another wizard in the tower is drawn
local ctx
local bar, title -- the stage bar (PlaceBar) and its label
local runes = nil -- { parts } while Stage 1's runes float
local chooser = nil -- the jump stone's list, while open
local fields = {} -- the gates' field textures, scrolled up every frame
local inTowerNow = false -- the player stands in the tower (the bar shows)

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
	if not (gate.CanCollide and t and type(i) == "number") or os.clock() < bumpAt then
		return
	end
	bumpAt = os.clock() + BUMP_EVERY
	local stage = lap() * t.arenas + i
	ctx.sound("gate_bump", gate.Position, 1, 0.8)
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

local function paintGate(gate)
	local i = gate:GetAttribute("Arena")
	if type(i) ~= "number" or not gate:IsA("BasePart") then
		return
	end
	local stage = lap() * Config.Tower.arenas + i
	local open = Stages.unlocked(best(), stage)
	gate.Color = if open then OPEN else SHUT
	gate.CanCollide = not open
	gate.CanTouch = not open -- walking into a red one is felt (bump)
	gate.Transparency = if open then OPEN_SEE else SHUT_SEE -- a green wall of light to walk through, a red one
	gate:SetAttribute("Open", open)
	hookBump(gate)
	for _, child in gate:GetChildren() do
		if child.Name == "Post" and child:IsA("BasePart") then
			child.Color = gate.Color
		elseif child.Name == "Field" and child:IsA("Texture") then
			child.Color3 = if open then OPEN_FIELD else SHUT_FIELD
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

function TowerController.refresh()
	local map = workspace:FindFirstChild("Map")
	local tower = map and map:FindFirstChild("Tower")
	local gates = tower and tower:FindFirstChild("Gates")
	for _, gate in ipairs(gates and gates:GetChildren() or {}) do
		paintGate(gate)
	end
	TowerController.refreshRunes()
	TowerController.refreshBar()
end

---------------------------------------------------------------- the stage bar

function TowerController.refreshBar()
	if not bar then
		return
	end
	local stage = player:GetAttribute("TowerStage")
	bar.Parent.Enabled = stage ~= nil or inTowerNow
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

local function buildBar()
	local gui = UI.new("ScreenGui", { Name = "SpellsmithTower", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	bar, title = PlaceBar.new(gui, "", function()
		Remotes.Tower:FireServer("leave")
	end, { button = "Lobby" })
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
	local card = UI.new("Frame", { Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, 112 + 46 * #list), BackgroundColor3 = Color3.fromRGB(46, 28, 70), BackgroundTransparency = 0.05 }, gui)
	UI.corner(card, 14)
	UI.stroke(card, T.Gold, 2, 0.1)
	UI.label({ Name = "Title", Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 30), Text = "Tower Stone", FontFace = T.Title,
		TextSize = 24, TextColor3 = T.GoldLight }, card, true)
	for k, n in ipairs(list) do
		local row = UI.button({ Name = "Stage" .. n, Position = UDim2.fromOffset(24, 52 + 46 * (k - 1)), Size = UDim2.new(1, -48, 0, 38),
			BackgroundColor3 = Color3.fromRGB(88, 56, 140), Text = if Stages.boss(n) then string.format("Stage %d  ·  Boss", n) else string.format("Stage %d", n),
			FontFace = T.Heavy, TextSize = 18, TextColor3 = Color3.new(1, 1, 1) }, card)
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
		if prompt then
			prompt.Triggered:Connect(openChooser)
		end
	end
	local stone = tower:FindFirstChild("JumpStone")
	if stone then
		hook(stone)
	end
	tower.ChildAdded:Connect(function(child)
		if child.Name == "JumpStone" then
			task.wait()
			hook(child)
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
			flash(gateNamed(i), 0.05, OPEN_SEE)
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
		for k = #fields, 1, -1 do
			local field = fields[k]
			if field.Parent then
				field.OffsetStudsV = (t * 4) % 16
			else
				table.remove(fields, k) -- its gate streamed out
			end
		end
		watchGates()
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
		end
	end)
end

return TowerController
