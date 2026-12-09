-- The client's side of a mission run (wiki/concepts/missions.md): the loading screen and cinematic of the trip,
-- the objective panel while the player is on a run, and the completion view. The server owns the run
-- (MissionService); this draws what it reports and asks only to leave.
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Spellsmith"):WaitForChild("Config"))
local HUDArt = require(game:GetService("ReplicatedStorage").Spellsmith.HUDArt)
local UI = require(script.Parent.UIKit)
local Loading = require(script.Parent.LoadingScreen)
local Cutscene = require(script.Parent.Cutscene)
local T = UI.Theme

local Mission = {}
local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local CENTER = Vector2.new(0.5, 0.5)
local TRAVEL_SECONDS = 2.6 -- the least a trip's loading screen stays up; the server moves the character at 0.8 s
local JOIN_SECONDS = 1.5 -- the least it stays up when the game is joined
local RETURN_SECONDS = 20 -- the completion view goes back to the lobby by itself after this long

local ctx
local panel, tally, leave -- the objective panel
local complete -- the completion view's ScreenGui while it is up
local traveling = false
local controls

local function setControls(on)
	if not controls then
		local module = player.PlayerScripts:FindFirstChild("PlayerModule")
		controls = module and require(module):GetControls()
	end
	if controls then
		if on then controls:Enable() else controls:Disable() end
	end
end

-- True while a loading screen or the cinematic has the screen: the game takes no input then.
function Mission.busy()
	return traveling or Loading.active() or Cutscene.active()
end

---------------------------------------------------------------- objective panel

local function refreshPanel()
	local mission = Config.Missions[player:GetAttribute("Mission")]
	panel.Parent.Enabled = mission ~= nil
	if mission then
		panel.Header.Text = "MISSION " .. mission.id
		panel.Title.Text = mission.name
		panel.Objective.Text = mission.objective
		tally.Text = string.format("Enemies defeated  %d / %d", workspace:GetAttribute("MissionDefeated") or 0, workspace:GetAttribute("MissionTotal") or 0)
	end
end

local function buildPanel()
	local gui = UI.new("ScreenGui", { Name = "SpellsmithMission", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	panel = UI.new("ImageLabel", { Name = "Objective", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(292, 132) }, gui)
	HUDArt.set(panel, "parchment")
	local ink = Color3.fromRGB(66, 39, 20)
	local scale = UI.new("UIScale", {}, panel)
	UI.label({ Name = "Header", Position = UDim2.fromOffset(18, 12), Size = UDim2.fromOffset(200, 16), FontFace = T.Heavy, TextSize = 13, TextColor3 = ink, TextXAlignment = LEFT }, panel, false)
	UI.label({ Name = "Title", Position = UDim2.fromOffset(18, 28), Size = UDim2.fromOffset(256, 30), TextSize = 23, TextColor3 = ink, FontFace = T.Title, TextXAlignment = LEFT }, panel, false)
	UI.image("orn_gem", { Position = UDim2.fromOffset(16, 62), Size = UDim2.fromOffset(22, 22) }, panel)
	UI.label({ Name = "Objective", Position = UDim2.fromOffset(44, 60), Size = UDim2.fromOffset(234, 26), FontFace = T.Heavy, TextSize = 16, TextColor3 = ink, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd }, panel, false)
	tally = UI.label({ Name = "Tally", Position = UDim2.fromOffset(18, 92), Size = UDim2.fromOffset(180, 22), FontFace = T.Bold, TextSize = 13, TextColor3 = ink, TextXAlignment = LEFT }, panel, false)
	-- leaving takes two clicks, so a stray one does not end a run
	leave = UI.button({ Name = "Leave", Position = UDim2.fromOffset(186, 92), Size = UDim2.fromOffset(92, 22), Text = "Leave", FontFace = T.Bold, TextSize = 13, TextColor3 = Color3.fromRGB(102, 43, 79), TextXAlignment = RIGHT }, panel)
	local armed = 0
	leave.Activated:Connect(function()
		if os.clock() < armed then
			ctx.leaveMission()
		else
			armed = os.clock() + 3
			leave.Text = "Leave? Click again"
			task.delay(3, function()
				leave.Text = "Leave"
			end)
		end
	end)

	local compass = player.PlayerGui:WaitForChild("SpellsmithHUD"):WaitForChild("Minimap")
	local function place()
		scale.Scale = compass.UIScale.Scale
		panel.Position = UDim2.new(1, -12, 0, compass.Position.Y.Offset + compass.AbsoluteSize.Y + 4)
	end
	compass:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	compass:GetPropertyChangedSignal("Position"):Connect(place)
	place()

	player:GetAttributeChangedSignal("Mission"):Connect(refreshPanel)
	workspace:GetAttributeChangedSignal("MissionDefeated"):Connect(refreshPanel)
	workspace:GetAttributeChangedSignal("MissionTotal"):Connect(refreshPanel)
	refreshPanel()
end

---------------------------------------------------------------- completion view

local function closeComplete()
	if complete then
		complete:Destroy()
		complete = nil
	end
end

local function clock(seconds)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function showComplete(d)
	closeComplete()
	local mission = Config.Missions[d.mission]
	if not mission then
		return
	end
	local gui = UI.new("ScreenGui", { Name = "SpellsmithMissionComplete", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	complete = gui
	UI.new("Frame", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 6, 24), BackgroundTransparency = 0.45, Active = true }, gui)
	local window = UI.image("frame_window", { Name = "Window", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 420), Active = true }, gui, 26)
	local scale = UI.new("UIScale", { Scale = 0.8 }, window)
	local fit = math.min((workspace.CurrentCamera.ViewportSize.Y - 40) / 460, (workspace.CurrentCamera.ViewportSize.X - 24) / 540, 1.5)
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit }):Play()

	UI.image("orn_crest", { AnchorPoint = CENTER, Position = UDim2.fromOffset(260, 4), Size = UDim2.fromOffset(64, 64), ZIndex = 3 }, window)
	UI.title({ Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 50), Text = "Mission Complete!", TextSize = 40 }, window, 3)
	UI.label({ Position = UDim2.fromOffset(0, 92), Size = UDim2.new(1, 0, 0, 22), Text = string.format("Mission %d  ·  %s", mission.id, mission.name), FontFace = T.Heavy, TextSize = 17, TextColor3 = T.Lilac }, window, 1.5)

	local rows = {
		{ "Time", clock(math.floor(d.seconds or 0)) },
		{ "Enemies defeated", tostring(d.defeats or 0) },
		{ "Coins from enemies", "+" .. UI.number(d.coins or 0) },
		{ "Experience", "+" .. UI.number(d.xp or 0) .. " XP" },
		{ d.first and "First completion bonus" or "Completion bonus", "+" .. UI.number(d.bonus or 0) .. " coins" },
	}
	for i, row in ipairs(rows) do
		local y = 130 + (i - 1) * 40
		local last = i == #rows
		local line = UI.new("Frame", { Position = UDim2.fromOffset(52, y + 36), Size = UDim2.fromOffset(416, 1), BackgroundColor3 = T.Lilac, BackgroundTransparency = 0.8 }, window)
		line.Visible = not last
		UI.label({ Position = UDim2.fromOffset(56, y), Size = UDim2.fromOffset(250, 34), Text = row[1], FontFace = T.Regular, TextSize = 18, TextXAlignment = LEFT }, window, 1.5)
		UI.label({ Position = UDim2.fromOffset(264, y), Size = UDim2.fromOffset(200, 34), Text = row[2], FontFace = T.Heavy, TextSize = 19, TextColor3 = last and T.Gold or T.Text, TextXAlignment = RIGHT }, window, 1.5)
	end

	local button = UI.imageButton("frame_button_gold", { Name = "Return", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(260, 342), Size = UDim2.fromOffset(330, 54) }, window, 22)
	local caption = UI.label({ Size = UDim2.fromScale(1, 1), FontFace = T.Title, TextSize = 20, TextColor3 = T.ButtonInk }, button, false)
	button.Activated:Connect(function()
		ctx.leaveMission()
	end)
	ctx.sound("levelup")

	-- goes back by itself, so a player who walked away is not left in an empty mission
	task.spawn(function()
		for left = RETURN_SECONDS, 1, -1 do
			if complete ~= gui then
				return
			end
			caption.Text = string.format("Return to the lobby  (%d)", left)
			task.wait(1)
		end
		if complete == gui then
			ctx.leaveMission()
		end
	end)
end

---------------------------------------------------------------- the trip

-- A mission's arrival: the loading screen gives way to the cinematic, which gives the view back to the player.
local function arrive(missionId)
	local function setHud(visible) -- the objective panel steps out with the HUD
		ctx.setHud(visible)
		panel.Parent.Enabled = visible and Config.Missions[player:GetAttribute("Mission")] ~= nil
	end
	task.spawn(Cutscene.play, missionId, setHud) -- its black veil is up before the loading screen lifts
	Loading.hide()
	while Cutscene.active() do
		task.wait()
	end
end

local handlers = {}

-- The server is taking the player somewhere: into a mission, or back to the lobby.
function handlers.travel(d)
	if traveling then
		return
	end
	traveling = true
	ctx.interrupt()
	closeComplete()
	setControls(false)
	Loading.cover(d.to, d.mission)
	if d.teleport then -- another place: the engine keeps this screen up until that place's own takes over
		TeleportService:SetTeleportGui(Loading.gui())
		Loading.creep()
		return
	end
	Loading.fill(TRAVEL_SECONDS)
	if d.to == "mission" then
		arrive(d.mission)
	else
		Loading.hide()
	end
	setControls(true)
	traveling = false
end

function handlers.travelFailed()
	Loading.hide()
	setControls(true)
	traveling = false
	ctx.toast("The portal fizzled. Try again in a moment.", T.Gold)
end

function handlers.missionComplete(d)
	showComplete(d)
end

-- Handles the server's mission events. Returns whether the event was one of them.
function Mission.handle(kind, data)
	local handler = handlers[kind]
	if handler then
		task.spawn(handler, data)
	end
	return handler ~= nil
end

-- The game was joined: this place's loading screen stays up until the game's images and the player's progress
-- have loaded. In a mission's own place the cinematic follows.
function Mission.arrive()
	local mission = Config.missionHere()
	traveling = true
	Loading.cover(mission and "mission" or "lobby", mission and mission.id, true)
	Loading.fill(JOIN_SECONDS, ctx.synced)
	if mission then
		setControls(false)
		arrive(mission.id)
		setControls(true)
	else
		Loading.hide()
	end
	traveling = false
end

function Mission.init(context)
	ctx = context
	buildPanel()
end

return Mission
