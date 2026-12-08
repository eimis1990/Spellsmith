-- A mission's arrival cinematic (wiki/concepts/missions.md): the camera leaves the player for a few shots of what
-- lies ahead, between black bars, with the mission's name and goal, and comes back through a dip to black.
-- Any key, click or tap skips it. It only moves this player's camera: the game goes on underneath.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Spellsmith"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local T = UI.Theme

local Cutscene = {}

local FOV = 58
local DIP = 0.3 -- seconds to black and back at each end
-- Shots by mission id: seconds, the camera's position and what it looks at, at the start and at the end of the
-- shot, and the caption's two lines (%s is the mission's name or goal). Mission 1's points follow
-- studio/build_map.luau: the trail head at (0, -48), the ruins near (20, -285), the Guardian's court at (0, -452).
local SHOTS = {
	[1] = {
		{ 3.6, Vector3.new(2, 17, -50), Vector3.new(-2, 6, -100), Vector3.new(-3, 11, -82), Vector3.new(-4, 5, -125), "MISSION 1", "name" },
		{ 3.0, Vector3.new(-14, 9, -238), Vector3.new(4, 5, -272), Vector3.new(8, 12, -262), Vector3.new(30, 6, -292), "An old forest, full of slimes and worse", nil },
		{ 3.8, Vector3.new(12, 8, -388), Vector3.new(0, 9, -452), Vector3.new(13, 11, -404), Vector3.new(0, 10, -452), "YOUR GOAL", "objective" },
	},
}

local playing = false

function Cutscene.active()
	return playing
end

-- Plays the mission's cinematic, if it has one. setHud(visible) hides and shows the game's HUD. Yields until over.
function Cutscene.play(missionId, setHud)
	local shots, mission = SHOTS[missionId], Config.Missions[missionId]
	if not shots or playing then
		return
	end
	playing = true
	local camera = workspace.CurrentCamera
	local fov = camera.FieldOfView

	local gui = UI.new("ScreenGui", { Name = "SpellsmithCutscene", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 90 }, Players.LocalPlayer.PlayerGui)
	local function bar(y)
		return UI.new("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0.115), BackgroundColor3 = Color3.new(0, 0, 0) }, gui)
	end
	bar(0)
	local bottom = bar(1)
	local small = UI.label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.05, 0, 0.885, -62), Size = UDim2.new(0.9, 0, 0, 24), FontFace = T.Heavy, TextSize = 20, TextColor3 = T.Lilac, TextXAlignment = Enum.TextXAlignment.Left }, gui, 2)
	local big = UI.title({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.05, 0, 0.885, -8), Size = UDim2.new(0.9, 0, 0, 56), TextSize = 46, TextXAlignment = Enum.TextXAlignment.Left }, gui, 3)
	UI.label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 0), Size = UDim2.new(0.5, 0, 0, 22), FontFace = T.Bold, TextSize = 16, TextColor3 = T.Muted, TextXAlignment = Enum.TextXAlignment.Right,
		Text = UserInputService.TouchEnabled and "Tap to skip" or "Press any key to skip" }, bottom, false)
	local veil = UI.new("Frame", { Name = "Veil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 10 }, gui)
	local function dip(to)
		TweenService:Create(veil, TweenInfo.new(DIP), { BackgroundTransparency = to }):Play()
		task.wait(DIP)
	end

	local skipped = false
	local skip = UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Keyboard or kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch
			or kind == Enum.UserInputType.Gamepad1 then
			skipped = true
		end
	end)

	setHud(false)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FOV
	for _, shot in ipairs(shots) do
		if skipped then
			break
		end
		local seconds, fromPos, fromLook, toPos, toLook, line, field = table.unpack(shot)
		small.Text = field and line or ""
		big.Text = field and mission[field] or line
		big.TextSize = field and 46 or 30
		camera.CFrame = CFrame.lookAt(fromPos, fromLook)
		if veil.BackgroundTransparency < 1 then
			dip(1) -- up from black on the first shot; later shots are plain cuts
		end
		local start = os.clock()
		while not skipped do
			local t = (os.clock() - start) / seconds
			if t >= 1 then
				break
			end
			local eased = TweenService:GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			camera.CFrame = CFrame.lookAt(fromPos:Lerp(toPos, eased), fromLook:Lerp(toLook, eased))
			RunService.RenderStepped:Wait()
		end
	end
	skip:Disconnect()

	dip(0) -- to black, give the camera back, and up again behind the player
	camera.FieldOfView = fov
	camera.CameraType = Enum.CameraType.Custom
	setHud(true)
	for _, child in ipairs(gui:GetChildren()) do
		if child ~= veil then
			child:Destroy()
		end
	end
	dip(1)
	gui:Destroy()
	playing = false
end

return Cutscene
