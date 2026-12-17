-- Mission cinematics (wiki/concepts/missions.md): the arrival overview, the Boss Gate opening when unlocked with
-- two Golden Keys, and the Boss Gate sealing shut behind the player on entering the arena. Between black bars,
-- with captions, returning through a dip to black. Any key, click or tap skips it (after a brief grace window).
-- It only moves this player's camera: the game goes on underneath.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Spellsmith"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local T = UI.Theme

local Cutscene = {}

local FOV = 58
local DIP = 0.3 -- default seconds to black and back at each end
-- Shots by mission id: seconds, camera fromPos, fromLook, toPos, toLook, topLine, mainLineOrField.
-- Mission 1 (Option B: Ancient Crossroads & Twin-Route Valley) sits at ORIGIN = (3000, 0, -3000): arrival at (0, +48),
-- Blossom Crossroads at (0, -32), Frozen Brook (west) & Overgrown Keep (east), Rune-Stone Bridge at (0, -192),
-- Boss Gate at (0, -212), Crystal Guardian Court at (0, -276).
local M1 = Vector3.new(3000, 0, -3000)
local M2 = Vector3.new(6000, 0, -3000)
-- Mission 3, the Crystal Spore Grotto (studio/build_mission3.luau), from M3 = (9000, 0, -3000): the outpost at z 296..408,
-- the marsh to z 80, the courtyard (floor 8) to z -72 with the Runic Gate, the arena (floor 16) round (0, -188), the
-- quarry west of x -192, the caverns east of x 96.
local M3 = Vector3.new(9000, 0, -3000)
-- Mission 4, the Frostfire Necropolis (studio/build_mission4.luau), from M4 = (12000, 0, -3000): the camp at z 296..408,
-- the snowfield to z 152, the citadel hub (floor 8) to z -72 with the Soulreaver's Gate, the sanctum (floor 24) round
-- (0, -212), the glacier wing west of x -152 with the Titan's throne (20) north of it, the caldera east of x 152 with
-- the Djinn's forge (20), the necropolis south-east, its Frozen Crypt's ice door at (344, 292).
local M4 = Vector3.new(12000, 0, -3000)
local SHOTS = {
	[1] = {
		{ 3.6, M1 + Vector3.new(4, 18, 42), M1 + Vector3.new(0, 10, -32), M1 + Vector3.new(-6, 22, 6), M1 + Vector3.new(0, 8, -48), "MISSION 1", "name" },
		{ 3.4, M1 + Vector3.new(-58, 22, -62), M1 + Vector3.new(20, 6, -120), M1 + Vector3.new(52, 24, -76), M1 + Vector3.new(0, 10, -212), "Find two Golden Keys and unlock the Boss Gate", nil },
		{ 3.8, M1 + Vector3.new(18, 16, -220), M1 + Vector3.new(0, 10, -276), M1 + Vector3.new(-14, 18, -236), M1 + Vector3.new(0, 10, -276), "YOUR GOAL", "objective" },
	},
	[2] = {
		{ 3.6, M2 + Vector3.new(6, 20, 232), M2 + Vector3.new(0, 12, 94), M2 + Vector3.new(-8, 26, 152), M2 + Vector3.new(0, 14, -16), "MISSION 2", "name" },
		{ 3.6, M2 + Vector3.new(-92, 38, 18), M2 + Vector3.new(40, 14, -48), M2 + Vector3.new(86, 40, -32), M2 + Vector3.new(0, 22, -210), "Explore three elevated mire wings for 3 Golden Keys", nil },
		{ 3.6, M2 + Vector3.new(16, 30, -158), M2 + Vector3.new(0, 24, -288), M2 + Vector3.new(-14, 34, -224), M2 + Vector3.new(0, 22, -288), "THE SANCTUM", "objective" },
	},
	[3] = {
		{ 3.6, M3 + Vector3.new(8, 16, 404), M3 + Vector3.new(0, 6, 300), M3 + Vector3.new(-6, 30, 320), M3 + Vector3.new(0, 8, 170), "MISSION 3", "name" },
		{ 3.8, M3 + Vector3.new(-110, 80, 250), M3 + Vector3.new(-250, 8, 110), M3 + Vector3.new(150, 84, 110), M3 + Vector3.new(250, 6, -90), "Find three Golden Keys: in the marsh, the quarry and the crystal caverns", nil },
		{ 3.8, M3 + Vector3.new(0, 44, 40), M3 + Vector3.new(0, 22, -180), M3 + Vector3.new(0, 52, -80), M3 + Vector3.new(0, 24, -196), "THE GROTTO'S HEART", "objective" },
	},
	[4] = {
		{ 3.6, M4 + Vector3.new(8, 18, 404), M4 + Vector3.new(0, 8, 300), M4 + Vector3.new(-6, 30, 330), M4 + Vector3.new(0, 12, 160), "MISSION 4", "name" },
		{ 3.8, M4 + Vector3.new(-150, 110, 210), M4 + Vector3.new(-300, 12, -60), M4 + Vector3.new(150, 110, 210), M4 + Vector3.new(300, 12, -60), "Find three Golden Keys: the Titan's throne, the Djinn's forge and the frozen crypt", nil },
		{ 3.8, M4 + Vector3.new(0, 60, 10), M4 + Vector3.new(0, 26, -212), M4 + Vector3.new(0, 72, -100), M4 + Vector3.new(0, 28, -224), "THE SOULREAVER'S SANCTUM", "objective" },
	},
}

local GATE_OPEN_SHOTS = {
	[1] = {
		{ 1.95, M1 + Vector3.new(-10, 7, -194), M1 + Vector3.new(0, 8, -212), M1 + Vector3.new(0, 9.5, -200), M1 + Vector3.new(0, 8.5, -216), "BOSS GATE", "The Seal Breaks!", 44 },
		{ 1.55, M1 + Vector3.new(0, 10, -210), M1 + Vector3.new(0, 10, -276), M1 + Vector3.new(6, 13, -234), M1 + Vector3.new(0, 11, -276), "CRYSTAL GUARDIAN COURT", "Enter the arena to face the Guardian", 30 },
	},
	[2] = {
		{ 1.95, M2 + Vector3.new(-10, 23, -190), M2 + Vector3.new(0, 24, -210), M2 + Vector3.new(0, 25.5, -197), M2 + Vector3.new(0, 24.5, -214), "IRON-VINE BOSS GATE", "The Threefold Seal Breaks!", 42 },
		{ 1.55, M2 + Vector3.new(0, 24, -199), M2 + Vector3.new(0, 24, -288), M2 + Vector3.new(8, 29, -236), M2 + Vector3.new(0, 24, -288), "MYCELIUM OVERLORD SANCTUM", "Step onto the high sanctum", 30 },
	},
	[3] = {
		{ 1.95, M3 + Vector3.new(-14, 16, -46), M3 + Vector3.new(0, 18, -72), M3 + Vector3.new(0, 17, -54), M3 + Vector3.new(0, 17, -76), "ANCIENT RUNIC GATE", "The Threefold Seal Breaks!", 42 },
		{ 1.75, M3 + Vector3.new(0, 15, -62), M3 + Vector3.new(0, 24, -190), M3 + Vector3.new(6, 24, -100), M3 + Vector3.new(0, 26, -196), "THE BEHEMOTH'S ARENA", "Climb the stairs, if you dare", 30 },
	},
	[4] = {
		{ 1.95, M4 + Vector3.new(-14, 16, -46), M4 + Vector3.new(0, 18, -72), M4 + Vector3.new(0, 17, -54), M4 + Vector3.new(0, 17, -76), "SOULREAVER'S GATE", "The Threefold Seal Breaks!", 42 },
		{ 1.75, M4 + Vector3.new(0, 15, -62), M4 + Vector3.new(0, 30, -212), M4 + Vector3.new(6, 30, -104), M4 + Vector3.new(0, 32, -220), "THE LICH'S SANCTUM", "Climb the stairs, if you dare", 30 },
	},
}

local GATE_SEAL_SHOTS = {
	[1] = {
		{ 2.1, M1 + Vector3.new(10, 8.5, -236), M1 + Vector3.new(0, 7.5, -212), M1 + Vector3.new(-8, 10, -232), M1 + Vector3.new(0, 7.0, -212), "NO ESCAPE", "The Boss Gate Seals Shut!", 42 },
	},
	[2] = {
		{ 2.1, M2 + Vector3.new(10, 24.5, -234), M2 + Vector3.new(0, 23.5, -210), M2 + Vector3.new(-8, 26, -230), M2 + Vector3.new(0, 23.0, -210), "NO ESCAPE", "The Sanctum Gate Seals Shut!", 42 },
		-- the boss reveal (since 2026-12-13): a push in on the Mycelium Overlord on its dais as it roars (BOSS_CUE)
		{ 3.2, M2 + Vector3.new(14, 23, -252), M2 + Vector3.new(0, 29, -296), M2 + Vector3.new(4, 28, -268), M2 + Vector3.new(0, 31, -296), "MYCELIUM OVERLORD", "Lord of the Whispering Mire", 44 },
	},
	-- the Behemoth's awakening (since 2026-12-13): the server wakes it 2.1 s into this cinematic (MissionService's
	-- AWAKEN_AT) and its pose and the arena's effects play for everyone (EnemyService.wake): the eyes and heart ignite
	-- 0.8 s in, it rises, roars at 3.0 (crystal spikes burst round it at 3.3), raises its fists and slams the arena at 5.8
	[3] = {
		{ 2.1, M3 + Vector3.new(10, 18, -98), M3 + Vector3.new(0, 15, -72), M3 + Vector3.new(-8, 20, -94), M3 + Vector3.new(0, 14, -72), "NO ESCAPE", "The Runic Gate Seals Shut!", 42 },
		{ 2.6, M3 + Vector3.new(0, 21, -116), M3 + Vector3.new(0, 25, -198), M3 + Vector3.new(4, 20, -134), M3 + Vector3.new(0, 27, -198), "Something stirs at the heart of the grotto...", nil },
		{ 2.4, M3 + Vector3.new(16, 22, -160), M3 + Vector3.new(0, 36, -198), M3 + Vector3.new(10, 21, -166), M3 + Vector3.new(0, 39, -198), "CRYSTALLINE SPORE BEHEMOTH", "Colossus of the Crystal Spore Grotto", 40 },
		{ 2.7, M3 + Vector3.new(-50, 36, -148), M3 + Vector3.new(0, 18, -198), M3 + Vector3.new(-34, 30, -132), M3 + Vector3.new(0, 16, -198), "Shatter its crystal heart!", nil },
	},
	-- the Lich's reveal (since 2026-12-17): a push in on it in its circle as it roars (BOSS_CUE)
	[4] = {
		{ 2.1, M4 + Vector3.new(10, 18, -98), M4 + Vector3.new(0, 15, -72), M4 + Vector3.new(-8, 20, -94), M4 + Vector3.new(0, 14, -72), "NO ESCAPE", "The Sanctum Gate Seals Shut!", 42 },
		{ 3.2, M4 + Vector3.new(14, 30, -176), M4 + Vector3.new(0, 33, -224), M4 + Vector3.new(4, 33, -194), M4 + Vector3.new(0, 35, -224), "SOULREAVER LICH", "Master of the Frostfire Necropolis", 44 },
	},
}

-- A mission whose seal cinematic ends on its boss: the shot the boss roars in, and how long into it. Mission 3's
-- awakening is the server's: its cues only shake the camera with the roar and the slam.
local BOSS_CUE = { [2] = { shot = 2, delay = 0.45 }, [4] = { shot = 2, delay = 0.45 } }
local SEAL_SHAKES = { [3] = { { shot = 3, delay = 0.45, shake = 1.6 }, { shot = 4, delay = 0.75, shake = 2.6 } } }

-- Mission 3's Prism Seal breaking (prismSolved): the camera on the caverns' door as the light strikes it.
local PRISM_SHOTS = {
	[3] = {
		{ 2.6, M3 + Vector3.new(36, 20, -6), M3 + Vector3.new(94, 13, -28), M3 + Vector3.new(62, 16, -16), M3 + Vector3.new(94, 13, -28), "THE PRISM SEAL BREAKS", "The Crystal Caverns lie open", 40 },
	},
	-- Mission 4's Lava Sluices (since 2026-12-17): the camera on the crypt's ice door as the lava melts it
	[4] = {
		{ 3.0, M4 + Vector3.new(298, 16, 268), M4 + Vector3.new(344, 6, 292), M4 + Vector3.new(316, 11, 280), M4 + Vector3.new(344, 6, 292), "THE ICE DOOR MELTS", "The Frozen Crypt lies open", 40 },
	},
}

local playing = false

function Cutscene.active()
	return playing
end

-- Core letterboxed camera sequence runner shared by mission arrival and gate cutscenes.
-- opts: { mission, dipTime, startFromBlack, cueShot, cueDelay, onCue, shakeOnCue, cues }; cues: more of the same, a
-- list of { shot, delay, fn, shake }.
local function playSequence(shots, setHud, opts)
	if not shots or playing then
		return
	end
	opts = opts or {}
	local mission = opts.mission
	local dipTime = opts.dipTime or DIP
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
	local veil = UI.new("Frame", {
		Name = "Veil",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = opts.startFromBlack and 0 or 1,
		ZIndex = 10,
	}, gui)
	local function dip(to)
		TweenService:Create(veil, TweenInfo.new(dipTime), { BackgroundTransparency = to }):Play()
		task.wait(dipTime)
	end

	local skipped = false
	local canSkipAt = os.clock() + 0.35
	local skip = UserInputService.InputBegan:Connect(function(input)
		if os.clock() < canSkipAt then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Keyboard or kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch
			or kind == Enum.UserInputType.Gamepad1 then
			skipped = true
		end
	end)

	if not opts.startFromBlack then
		dip(0) -- dip smoothly from live gameplay into the letterboxed camera
	end
	setHud(false)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FOV

	local cueFired = false
	local shakeAmt = 0

	for idx, shot in ipairs(shots) do
		if skipped then
			break
		end
		local seconds, fromPos, fromLook, toPos, toLook, line, fieldOrBig, customSize = table.unpack(shot)
		if mission and fieldOrBig and mission[fieldOrBig] then
			small.Text = line or ""
			big.Text = mission[fieldOrBig]
			big.TextSize = 46
		elseif customSize then
			small.Text = line or ""
			big.Text = fieldOrBig or ""
			big.TextSize = customSize
		else
			small.Text = ""
			big.Text = line or ""
			big.TextSize = 30
		end
		camera.CFrame = CFrame.lookAt(fromPos, fromLook)
		if veil.BackgroundTransparency < 1 then
			dip(1) -- up from black on the first shot; later shots are plain cuts
		end
		local start = os.clock()
		while not skipped do
			local elapsed = os.clock() - start
			if not cueFired and opts.onCue and idx == (opts.cueShot or 1) and elapsed >= (opts.cueDelay or 0) then
				cueFired = true
				task.spawn(opts.onCue)
				if opts.shakeOnCue then
					shakeAmt = opts.shakeOnCue
				end
			end
			for _, cue in opts.cues or {} do
				if not cue.fired and idx == cue.shot and elapsed >= cue.delay then
					cue.fired = true
					task.spawn(cue.fn)
					if cue.shake then
						shakeAmt = cue.shake
					end
				end
			end
			local t = elapsed / seconds
			if t >= 1 then
				break
			end
			local eased = TweenService:GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			local pos = fromPos:Lerp(toPos, eased)
			if shakeAmt > 0.02 then
				pos += Vector3.new((math.random() - 0.5) * shakeAmt, (math.random() - 0.5) * shakeAmt, 0)
				shakeAmt *= 0.88
			else
				shakeAmt = 0
			end
			camera.CFrame = CFrame.lookAt(pos, fromLook:Lerp(toLook, eased))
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

-- Plays the mission's arrival cinematic, if it has one. setHud(visible) hides and shows the game's HUD. Yields until over.
function Cutscene.play(missionId, setHud)
	local shots, mission = SHOTS[missionId], Config.Missions[missionId]
	if not shots then
		return
	end
	playSequence(shots, setHud, { mission = mission, dipTime = DIP, startFromBlack = true })
end

-- Plays the Boss Gate unlocking & opening cinematic when the player presses E with all Golden Keys.
function Cutscene.playGateOpen(missionId, setHud, onReveal)
	playSequence(GATE_OPEN_SHOTS[missionId or 1] or GATE_OPEN_SHOTS[1], setHud, {
		dipTime = 0.22,
		startFromBlack = false,
		cueShot = 1,
		cueDelay = 0.42,
		onCue = onReveal,
	})
end

-- Plays the Boss Gate slamming shut behind the player's back when they enter the Boss Arena; in Mission 2 the camera
-- then shows the boss, and onBoss() (its roar) plays as it comes into view.
function Cutscene.playGateSeal(missionId, setHud, onSlam, onBoss)
	local boss = BOSS_CUE[missionId or 1]
	local cues = boss and onBoss and { { shot = boss.shot, delay = boss.delay, fn = onBoss, shake = 1.4 } } or nil
	for _, s in SEAL_SHAKES[missionId or 1] or {} do
		cues = cues or {}
		table.insert(cues, { shot = s.shot, delay = s.delay, fn = function() end, shake = s.shake })
	end
	playSequence(GATE_SEAL_SHOTS[missionId or 1] or GATE_SEAL_SHOTS[1], setHud, {
		dipTime = 0.16,
		startFromBlack = false,
		cueShot = 1,
		cueDelay = 0.24,
		onCue = onSlam,
		shakeOnCue = 0.9,
		cues = cues,
	})
end

-- Plays the Prism Seal breaking (Mission 3); onBreak() plays as the shot starts. Missions without the puzzle: nothing.
function Cutscene.playPrism(missionId, setHud, onBreak)
	local shots = PRISM_SHOTS[missionId]
	if not shots then
		return
	end
	playSequence(shots, setHud, { dipTime = 0.2, startFromBlack = false, cueShot = 1, cueDelay = 0.3, onCue = onBreak, shakeOnCue = 0.7 })
end

return Cutscene
