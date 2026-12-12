-- What the camera and the screen do to sell a spell's weight (wiki/concepts/spell-tiers.md). All of it is local to this
-- client and never touches gameplay.
--
--   CameraFX.trauma(amount)                   shake: trauma 0-1, shake = trauma squared, rotation only, smooth noise
--   CameraFX.shakeAt(amount, pos, reach, own) the same, fading to nothing `reach` studs from this player (at least `own`)
--   CameraFX.kick(pitch, yaw, rise, fall)     a recoil: the view jolts by degrees and springs back
--   CameraFX.punch(degrees, rise, fall)       the field of view widens and springs back (a pressure wave)
--   CameraFX.impact(o)                        a screen pulse: dark vignette, blur, colour grade, an impact frame
--   CameraFX.mood(o, seconds)                 the world dims and drains of colour while an ultimate is invoked
--   CameraFX.cinematic(shots, o)              the camera is taken for a few shots between black bars, then eased back
--
-- The shake follows Squirrel Eiserloh's "Juicing Your Cameras With Math" (GDC 2016): trauma squared, Perlin noise, and in
-- 3D only rotation. It is added after the camera script has placed the camera and taken off again before it runs the
-- next frame, so the camera script never reads a shaken camera (the classic camera turns from the camera's own look
-- direction, and would drift). Anything another script writes to the camera in between is left alone.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Assets = require(script.Parent:WaitForChild("ImpactAssets"))
local player = Players.LocalPlayer

local CameraFX = {}

-- Accessibility and taste (open question: a settings panel). shake scales every shake and kick; flashes off turns the
-- impact frame and the white flash into a darkening; cinematics off keeps the camera with the player during ultimates.
CameraFX.settings = { shake = 1, flashes = true, cinematics = true }

local MAX_PITCH, MAX_YAW, MAX_ROLL = math.rad(3.6), math.rad(3.0), math.rad(2.6) -- at full trauma
local DECAY = 1.2 -- trauma lost a second
local SPEED = 17 -- how fast the noise runs

local trauma = 0
local rumble, rumbleUntil = 0, 0 -- a floor under the trauma while something keeps shaking (a beam firing)
local clock = 0
local kicks, punches = {}, {}
local applied, writtenCF = CFrame.identity, nil -- the shake on the camera now, and the CFrame we left it at
local fovApplied, writtenFov = 0, nil
local scriptCF, blendCF = nil, nil -- while a cinematic eases out: the camera script's own CFrame, and the blend we drew

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- 0 to 1 and back: up over `rise`, down over `fall`; nil once over
local function envelope(e, now)
	local age = now - e.born
	if age < e.rise then
		return smooth(age / e.rise)
	elseif age < e.rise + e.fall then
		return 1 - smooth((age - e.rise) / e.fall)
	end
	return nil
end

function CameraFX.trauma(amount)
	trauma = math.clamp(trauma + amount * CameraFX.settings.shake, 0, 1)
end

local function rootPosition()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return root and root.Position or workspace.CurrentCamera.CFrame.Position
end

-- Trauma from something at `pos`: all of it here, none `reach` studs away; `own` (0-1) is the least this player feels
-- of it wherever they are (the caster of a big spell feels their own impact).
function CameraFX.shakeAt(amount, pos, reach, own)
	local k = pos and math.clamp(1 - (rootPosition() - pos).Magnitude / reach, 0, 1) or 1
	k = math.max(k, own or 0)
	if k > 0 then
		CameraFX.trauma(amount * k)
	end
	return k
end

-- Keeps the shake at no less than `level` trauma for `seconds` (a beam firing, an ultimate gathering).
function CameraFX.rumble(level, seconds)
	level *= CameraFX.settings.shake
	local now = os.clock()
	if now > rumbleUntil or level >= rumble then
		rumble, rumbleUntil = level, now + seconds
	end
end

function CameraFX.kick(pitch, yaw, rise, fall)
	local s = CameraFX.settings.shake
	if s > 0 then
		table.insert(kicks, { pitch = math.rad(pitch) * s, yaw = math.rad(yaw or 0) * s, rise = rise or 0.04, fall = fall or 0.22, born = os.clock() })
	end
end

function CameraFX.punch(degrees, rise, fall)
	table.insert(punches, { amount = degrees, rise = rise or 0.06, fall = fall or 0.35, born = os.clock() })
end

---------------------------------------------------------------- the camera, every frame

local function undo()
	local camera = workspace.CurrentCamera
	if writtenCF and camera.CFrame == writtenCF then
		camera.CFrame = camera.CFrame * applied:Inverse()
	end
	if blendCF and camera.CFrame:FuzzyEq(blendCF, 1e-4) then
		camera.CFrame = scriptCF -- the camera script carries on from its own view, not the blend
	end
	scriptCF, blendCF = nil, nil
	if writtenFov and math.abs(camera.FieldOfView - writtenFov) < 1e-3 then
		camera.FieldOfView -= fovApplied
	end
	applied, writtenCF, fovApplied, writtenFov = CFrame.identity, nil, 0, nil
end

local function apply(dt)
	local camera = workspace.CurrentCamera
	clock += dt
	local now = os.clock()
	local t = now < rumbleUntil and math.max(trauma, rumble) or trauma
	local s = t * t
	local pitch = MAX_PITCH * s * math.noise(11.3, clock * SPEED)
	local yaw = MAX_YAW * s * math.noise(27.1, clock * SPEED)
	local roll = MAX_ROLL * s * math.noise(43.7, clock * SPEED)
	for i = #kicks, 1, -1 do
		local k = envelope(kicks[i], now)
		if k then
			pitch += kicks[i].pitch * k
			yaw += kicks[i].yaw * k
		else
			table.remove(kicks, i)
		end
	end
	local fov = 0
	for i = #punches, 1, -1 do
		local k = envelope(punches[i], now)
		if k then
			fov += punches[i].amount * k
		else
			table.remove(punches, i)
		end
	end
	trauma = math.max(0, trauma - DECAY * dt)
	if pitch ~= 0 or yaw ~= 0 or roll ~= 0 then
		applied = CFrame.Angles(pitch, yaw, roll)
		camera.CFrame = camera.CFrame * applied
		writtenCF = camera.CFrame
	end
	if fov ~= 0 then
		camera.FieldOfView = math.clamp(camera.FieldOfView + fov, 20, 110)
		fovApplied = fov
		writtenFov = camera.FieldOfView
	end
end

RunService:BindToRenderStep("SpellsmithCameraFXUndo", Enum.RenderPriority.First.Value, undo)
RunService:BindToRenderStep("SpellsmithCameraFX", Enum.RenderPriority.Camera.Value + 5, apply)

---------------------------------------------------------------- the screen

local gui = Instance.new("ScreenGui")
gui.Name = "SpellsmithScreenFX"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = -2 -- under the HUD
gui.Parent = player:WaitForChild("PlayerGui")

local function overlay(name, image, size)
	local img = Instance.new("ImageLabel")
	img.Name = name
	img.BackgroundTransparency = 1
	img.Image = image
	img.ImageTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(size, size)
	img.ScaleType = Enum.ScaleType.Stretch
	img.Parent = gui
	return img
end

local vignette = overlay("Vignette", Assets.vignette, 1)
vignette.ImageColor3 = Color3.new(0, 0, 0)
local lines = overlay("SpeedLines", Assets.speed_lines, 1.5)
local flashFrame = Instance.new("Frame")
flashFrame.Name = "Flash"
flashFrame.Size = UDim2.fromScale(1, 1)
flashFrame.BackgroundColor3 = Color3.new(1, 1, 1)
flashFrame.BackgroundTransparency = 1
flashFrame.BorderSizePixel = 0
flashFrame.Parent = gui

local barsGui = Instance.new("ScreenGui")
barsGui.Name = "SpellsmithCinematicBars"
barsGui.IgnoreGuiInset = true
barsGui.ResetOnSpawn = false
barsGui.DisplayOrder = 85 -- over the HUD
barsGui.Parent = gui.Parent
local function bar(top)
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0, top and 1 or 0)
	f.Position = UDim2.fromScale(0, top and 0 or 1)
	f.Size = UDim2.fromScale(1, 0.11)
	f.Parent = barsGui
	return f
end
local topBar, bottomBar = bar(true), bar(false)

local function camEffect(class, name)
	local camera = workspace.CurrentCamera
	local e = camera:FindFirstChild(name)
	if not e then
		e = Instance.new(class)
		e.Name = name
		e.Parent = camera
	end
	return e
end

local function grade()
	return camEffect("ColorCorrectionEffect", "SpellsmithImpactGrade")
end

local function blur()
	local b = camEffect("BlurEffect", "SpellsmithImpactBlur")
	return b
end

local function tween(inst, time, props, style, dir)
	local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

-- The world's mood under an ultimate's invoke and impacts: darker, harder, less colour. Rest is all zero.
local mood = { brightness = 0, contrast = 0, saturation = 0 }
local REST = { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) }

-- A screen pulse at an impact. o: strength (0-1: the vignette and the grade), blur (pixels), frame (true: a single
-- impact frame, grey and hard, with speed lines: an ultimate's), color (the element's, tinting the lines and the
-- flash), flash (0-1: a white-hot flash, for the biggest).
function CameraFX.impact(o)
	local strength = math.clamp(o.strength or 0.5, 0, 1)
	local flashes = CameraFX.settings.flashes
	vignette.ImageTransparency = math.min(vignette.ImageTransparency, 1 - 0.85 * strength)
	tween(vignette, 0.55 + 0.4 * strength, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	if (o.blur or 0) > 0 then
		local b = blur()
		b.Size = math.max(b.Size, o.blur)
		tween(b, 0.3, { Size = 0 })
	end
	local g = grade()
	g.Brightness = mood.brightness - 0.06 * strength
	g.Contrast = mood.contrast + 0.25 * strength
	g.Saturation = mood.saturation + 0.12 * strength
	if o.frame and flashes then
		-- one impact frame: the world goes grey and hard for a beat, focus lines rush in, then it all eases back
		g.Saturation, g.Contrast, g.Brightness = -1, 0.9, 0.04
		lines.ImageColor3 = o.color and o.color:Lerp(Color3.new(1, 1, 1), 0.6) or Color3.new(1, 1, 1)
		lines.Rotation = math.random(0, 359)
		lines.ImageTransparency = 0.1
		lines.Size = UDim2.fromScale(1.35, 1.35)
		tween(lines, 0.32, { ImageTransparency = 1, Size = UDim2.fromScale(1.7, 1.7) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.08, function()
			tween(g, 0.35, { Saturation = mood.saturation, Contrast = mood.contrast, Brightness = mood.brightness })
		end)
	else
		tween(g, 0.45, { Saturation = mood.saturation, Contrast = mood.contrast, Brightness = mood.brightness })
	end
	if (o.flash or 0) > 0 then
		flashFrame.BackgroundColor3 = flashes and (o.color and o.color:Lerp(Color3.new(1, 1, 1), 0.7) or Color3.new(1, 1, 1)) or Color3.new(0, 0, 0)
		flashFrame.BackgroundTransparency = 1 - (flashes and 0.55 or 0.35) * o.flash
		tween(flashFrame, 0.22, { BackgroundTransparency = 1 })
	end
end

-- While an ultimate is invoked: the world dims and greys, the vignette closes in, faint speed lines; then it lifts.
function CameraFX.mood(o, seconds)
	mood.brightness, mood.contrast, mood.saturation = o.brightness or -0.12, o.contrast or 0.15, o.saturation or -0.35
	local g = grade()
	tween(g, 0.15, { Brightness = mood.brightness, Contrast = mood.contrast, Saturation = mood.saturation })
	tween(vignette, 0.15, { ImageTransparency = 1 - (o.vignette or 0.6) })
	if o.lines then
		lines.ImageColor3 = o.color or Color3.new(1, 1, 1)
		lines.Size = UDim2.fromScale(1.6, 1.6)
		tween(lines, 0.2, { ImageTransparency = 1 - o.lines })
	end
	task.delay(seconds, function()
		mood.brightness, mood.contrast, mood.saturation = 0, 0, 0
		tween(grade(), 0.35, REST)
		tween(vignette, 0.4, { ImageTransparency = 1 })
		tween(lines, 0.25, { ImageTransparency = 1 })
	end)
end

---------------------------------------------------------------- the cinematic camera

local cinematic -- the one playing, or nil
local controls

-- Set by the client script: hides the HUD while a cinematic plays (on = true) and brings it back.
CameraFX.onCinematic = nil
local function hud(on)
	if CameraFX.onCinematic then
		pcall(CameraFX.onCinematic, on)
	end
end

local function setControls(on)
	if not controls then
		local module = player:FindFirstChild("PlayerScripts") and player.PlayerScripts:FindFirstChild("PlayerModule")
		local ok, c = pcall(function()
			return module and require(module):GetControls()
		end)
		controls = ok and c or nil
	end
	if controls then
		if on then
			controls:Enable()
		else
			controls:Disable()
		end
	end
end

-- Keeps this player still for `seconds` (an ultimate's invoke), whatever the camera does: the PlayerModule's controls
-- off where PlayerScripts has it (a place can keep it elsewhere), and the character's walk speed at 0 either way. The
-- speed comes back only if nothing else changed it meanwhile.
function CameraFX.hold(seconds)
	setControls(false)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local speed = hum and hum.WalkSpeed
	if hum and speed > 0 then
		hum.WalkSpeed = 0
	end
	local token = {}
	CameraFX._hold = token
	task.delay(seconds, function()
		if CameraFX._hold == token then
			setControls(true)
		end
		if hum and speed and speed > 0 and hum.WalkSpeed == 0 then
			hum.WalkSpeed = speed
		end
	end)
end

function CameraFX.busy()
	return cinematic ~= nil
end

local function bars(show, time)
	tween(topBar, time, { Position = UDim2.fromScale(0, show and 0.11 or 0) })
	tween(bottomBar, time, { Position = UDim2.fromScale(0, show and 0.89 or 1) })
end

-- Plays shots on this player's camera: each { time = seconds, cf = function(t) -> CFrame (t from 0 to 1),
-- fov = function(t) -> degrees, or a number }, back to back between black bars. Any key, click or tap after `grace`
-- seconds skips the rest. At the end (or on a skip) the camera eases back to the player over `out` seconds instead of
-- cutting. Returns false when cinematics are off or one is already playing.
function CameraFX.cinematic(shots, o)
	o = o or {}
	if not CameraFX.settings.cinematics or cinematic then
		return false
	end
	local camera = workspace.CurrentCamera
	local state = { shot = 1, started = os.clock(), fov = camera.FieldOfView, done = false, startCF = camera.CFrame }
	cinematic = state
	bars(true, 0.16)
	hud(true)
	local grace = os.clock() + (o.grace or 0.3)
	local skip = UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if os.clock() >= grace and (kind == Enum.UserInputType.Keyboard or kind == Enum.UserInputType.MouseButton1
			or kind == Enum.UserInputType.MouseButton2 or kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.Gamepad1) then
			state.done = true
		end
	end)
	camera.CameraType = Enum.CameraType.Scriptable
	local last = camera.CFrame
	local function finish()
		RunService:UnbindFromRenderStep("SpellsmithCinematic")
		skip:Disconnect()
		local from, fromFov = last, camera.FieldOfView
		-- the camera script takes over from where the player's camera was before the cinematic, and the view eases
		-- from the last shot onto it; undo() puts its own CFrame back each frame, so the blend never steers it
		camera.CFrame = state.startCF
		camera.CameraType = Enum.CameraType.Custom
		bars(false, 0.22)
		hud(false)
		local out, begin = o.out or 0.35, os.clock()
		pcall(RunService.UnbindFromRenderStep, RunService, "SpellsmithCinematicOut")
		RunService:BindToRenderStep("SpellsmithCinematicOut", Enum.RenderPriority.Camera.Value + 1, function()
			local k = smooth((os.clock() - begin) / out)
			local cam = workspace.CurrentCamera
			if cam.CameraType ~= Enum.CameraType.Scriptable and k < 1 then
				scriptCF = cam.CFrame
				cam.CFrame = from:Lerp(scriptCF, k)
				blendCF = cam.CFrame
				cam.FieldOfView = fromFov + (state.fov - fromFov) * k
			end
			if k >= 1 then
				cam.FieldOfView = state.fov
				RunService:UnbindFromRenderStep("SpellsmithCinematicOut")
				cinematic = nil
			end
		end)
		if o.onEnd then
			task.spawn(o.onEnd)
		end
	end
	local shotStart = os.clock()
	RunService:BindToRenderStep("SpellsmithCinematic", Enum.RenderPriority.Camera.Value + 1, function()
		local shot = shots[state.shot]
		if state.done or not shot then
			finish()
			return
		end
		local t = (os.clock() - shotStart) / shot.time
		if t >= 1 then
			state.shot += 1
			shotStart = os.clock()
			if shots[state.shot] and shots[state.shot].onStart then
				task.spawn(shots[state.shot].onStart)
			end
			return
		end
		local ok, cf = pcall(shot.cf, t)
		if ok and cf then
			camera.CameraType = Enum.CameraType.Scriptable -- in case something handed it back
			camera.CFrame = cf
			last = cf
			local fov = type(shot.fov) == "function" and shot.fov(t) or shot.fov
			if fov then
				camera.FieldOfView = fov
			end
		end
	end)
	if shots[1] and shots[1].onStart then
		task.spawn(shots[1].onStart)
	end
	return true
end

return CameraFX
