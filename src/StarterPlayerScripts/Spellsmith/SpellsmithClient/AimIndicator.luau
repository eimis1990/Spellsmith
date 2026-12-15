-- Where the equipped spell will land, shown while aiming (wiki/concepts/combat-and-controls.md). Each behavior's data
-- picks its marker. One with a range or a length (Projectile, Barrage, Wave, Orb, Beam) flies or reaches out from the
-- caster: a crosshair instead of the mouse cursor, white, red over an enemy within that reach. The others draw a magic
-- circle on the ground, as wide as their area and in their element's colour: Burst, Vortex, Meteor and Rain where they
-- will land, Nova round the caster, where its ring forms. The circle dims while the spell cools down or when the cursor
-- is past casting range, and flashes outward on the cast. On touch screens both sit where the aim assist points.
-- Neither shows in the lobby outside the training ground, where spells are off (CastZones). The client only shows the
-- aim; the server still decides where spells land.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local CastZones = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("CastZones"))
local GroundSurface = require(script.Parent:WaitForChild("GroundSurface"))

local Aim = {}

-- Per-element geometric & runic ground ornaments uploaded 2026-12-10 from tools/vfx/build_element_circles.py
-- (white on transparent, self-luminous via SurfaceGui and tinted in each element's colours);
-- crosshair uploaded 2026-12-07; pointing-hand UI cursor uploaded 2026-12-10 (assets/ui/hud/out/cursor_hand.png).
local ELEMENT_CIRCLES = {
	Fire = "rbxassetid://71372100433711",
	Frost = "rbxassetid://80304894822256",
	Lightning = "rbxassetid://88517993804674",
	Earth = "rbxassetid://102920276573469",
	Wind = "rbxassetid://100279920082246",
	Water = "rbxassetid://139765916042580",
	Nature = "rbxassetid://116011965078929",
	Light = "rbxassetid://116059047326117",
	Shadow = "rbxassetid://129235944003182",
	Arcane = "rbxassetid://137381454633593",
}
local TEX = {
	circle = "rbxassetid://137381454633593",
	orbit = "rbxassetid://135501812439694",
	crosshair = "rbxassetid://128487731868407",
	hand = "rbxassetid://120052275501641",
}
local WHITE = Color3.new(1, 1, 1)
local RED = Color3.fromRGB(255, 64, 64)
local GROUND_LIFT = 0.08 -- floats cleanly above the highest walkable floor tile under the circle
local IGNORE_GUI = { SpellsmithAim = true, SpellsmithToast = true }

local player = Players.LocalPlayer
local ctx
local circle, orbit, gui, cross, hand, effects
local spin, color, size = 0, WHITE, 1
local smoothY = nil

-- Keeps very dark secondary colours (such as Shadow's near-black color2) legible as a glowing rune halo.
local function luminousTint(c, fallback)
	local lum = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
	if lum < 0.22 then
		return (fallback or c):Lerp(WHITE, 0.35)
	end
	return c
end

local function circleTex(elementId)
	return ELEMENT_CIRCLES[elementId] or TEX.circle
end

local function newCircle(name, texture)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(2, 0.04, 2)
	local sgui = Instance.new("SurfaceGui")
	sgui.Name = "Ornament"
	sgui.Face = Enum.NormalId.Top
	sgui.AlwaysOnTop = false
	sgui.LightInfluence = 0
	sgui.Brightness = 1.5
	sgui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sgui.CanvasSize = Vector2.new(512, 512)
	sgui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sgui.Parent = p
	local img = Instance.new("ImageLabel")
	img.Name = "Sigil"
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = texture
	img.Parent = sgui
	return p, img
end

function Aim.init(context)
	ctx = context
	effects = workspace:FindFirstChild("Effects") or workspace
	circle = { newCircle("AimCircle", TEX.circle) }
	orbit = { newCircle("AimCircleOrbit", TEX.orbit) }
	gui = Instance.new("ScreenGui")
	gui.Name = "SpellsmithAim"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true -- so GUI positions match GetMouseLocation and WorldToViewportPoint
	gui.DisplayOrder = 100 -- above HUD, forge, shops and modals: stands in for the mouse cursor
	gui.Parent = player:WaitForChild("PlayerGui")
	cross = Instance.new("ImageLabel")
	cross.Name = "Crosshair"
	cross.BackgroundTransparency = 1
	cross.AnchorPoint = Vector2.new(0.5, 0.5)
	cross.Image = TEX.crosshair
	cross.Visible = false
	cross.Parent = gui
	hand = Instance.new("ImageLabel")
	hand.Name = "Pointer"
	hand.BackgroundTransparency = 1
	hand.AnchorPoint = Vector2.new(0.07, 0.023) -- exact fingertip hotspot of cursor_hand.png
	hand.Image = TEX.hand
	hand.Visible = false
	hand.Parent = gui

	-- Preload all 10 element magic-circle ornaments + orbital halo in the background so hotbar switches are instant.
	task.spawn(function()
		local urls = { TEX.orbit, TEX.crosshair, TEX.hand }
		for _, id in pairs(ELEMENT_CIRCLES) do
			table.insert(urls, id)
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, urls)
	end)
end

local function touchOnly()
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

-- True when the PC mouse cursor is hovering over any visible UI view or button (excluding our cursor layer and toasts).
local function overUi(screen)
	local pgui = player:FindFirstChild("PlayerGui")
	if not pgui then
		return false
	end
	local inset = GuiService:GetGuiInset()
	for _, obj in ipairs(pgui:GetGuiObjectsAtPosition(screen.X - inset.X, screen.Y - inset.Y)) do
		local sg = obj:FindFirstAncestorOfClass("ScreenGui")
		if sg and sg.Enabled and not IGNORE_GUI[sg.Name] and obj.Visible then
			if obj:IsA("GuiButton") or obj:IsA("TextBox") then
				return true
			elseif obj:IsA("ImageLabel") and obj.Image ~= "" and obj.ImageTransparency < 0.95 then
				return true
			elseif (obj:IsA("Frame") or obj:IsA("ScrollingFrame") or obj:IsA("CanvasGroup")) and obj.BackgroundTransparency < 0.95 then
				return true
			end
		end
	end
	return false
end

-- The point a placed spell will land on, as SpellService.targetPoint works it out, and whether it was cut short; round:
-- the ground under the caster, where a Nova's ring forms. Samples floor height across the spell radius so the circle
-- never clips underneath raised dirt/cobble paths, stone plazas or bridges.
local function landing(root, aim, round, radius)
	local x, z, far
	if round then
		x, z, far = root.Position.X, root.Position.Z, false
	else
		local offset = Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z)
		local dir = offset.Magnitude > 0.1 and offset.Unit or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
		local origin = root.Position + dir * 2
		local reach = Vector3.new(aim.X - origin.X, 0, aim.Z - origin.Z)
		far = reach.Magnitude > Config.MaxCastRange
		if far then
			reach = reach.Unit * Config.MaxCastRange
		end
		x, z = origin.X + reach.X, origin.Z + reach.Z
	end
	local y = GroundSurface.height(Vector3.new(x, root.Position.Y, z), radius or 8) + GROUND_LIFT
	return Vector3.new(x, y, z), far
end

-- "cross" for a behavior that reaches out from the caster (a range or a length), else "circle"; and whether the circle
-- lies round the caster (Nova) rather than at the aimed spot.
local function marker(spell)
	local b = spell.behavior
	return (b.range or b.length) and "cross" or "circle", spell.BehaviorId == "Nova"
end

local function showCircle(on)
	local parent = on and effects or nil
	circle[1].Parent = parent
	orbit[1].Parent = parent
	if not on then
		smoothY = nil
	end
end

local function setCursor(kind)
	cross.Visible = kind == "cross"
	hand.Visible = kind == "hand"
	if touchOnly() then
		UserInputService.MouseIconEnabled = true
	else
		UserInputService.MouseIconEnabled = kind == nil
	end
end

-- Every frame. aim(root) returns the aim point and the enemy model under it (or nil).
function Aim.update(dt)
	if not touchOnly() then
		local mousePos = UserInputService:GetMouseLocation()
		if overUi(mousePos) then
			showCircle(false)
			local px = math.floor(38 * math.clamp(workspace.CurrentCamera.ViewportSize.Y / 720, 0.85, 1.45) + 0.5)
			hand.Size = UDim2.fromOffset(px, px)
			hand.Position = UDim2.fromOffset(mousePos.X, mousePos.Y)
			setCursor("hand")
			return
		end
	end

	local state = ctx.state
	local spell = state.built[state.slot]
	local root = ctx.root()
	local mode, round = nil, false
	if spell and root and not ctx.forgeOpen() and CastZones.canCast(root.Position) then -- no aim where spells are off
		mode, round = marker(spell)
	end
	if not mode then
		showCircle(false)
		setCursor(nil)
		return
	end
	local point, enemy = ctx.aim(root)
	local cooling = os.clock() < (state.cooldownEnd[state.slot] or 0) -- a slot that was never cast has no entry

	if mode == "circle" then
		setCursor(nil)
		local radius = spell.behavior.radius
		local spot, far = landing(root, point, round, radius)
		if smoothY then
			smoothY += (spot.Y - smoothY) * math.min(1, dt * 22)
		else
			smoothY = spot.Y
		end
		local placed = Vector3.new(spot.X, smoothY, spot.Z)
		local d = radius * 2
		spin += dt
		circle[1].Size = Vector3.new(d, 0.04, d)
		circle[1].CFrame = CFrame.new(placed) * CFrame.Angles(0, spin * 0.32, 0)
		orbit[1].Size = Vector3.new(d * 1.08, 0.04, d * 1.08)
		orbit[1].CFrame = CFrame.new(placed + Vector3.new(0, 0.01, 0)) * CFrame.Angles(0, -spin * 0.52, 0)
		local alpha = (far or cooling) and 0.62 or 0.14
		local mainColor = luminousTint(spell.element.color, spell.element.color2)
		local haloColor = luminousTint(spell.element.color2, mainColor)
		local tex = circleTex(spell.ElementId)
		if circle[2].Image ~= tex then
			circle[2].Image = tex
		end
		circle[2].ImageColor3 = mainColor
		orbit[2].ImageColor3 = haloColor
		circle[2].ImageTransparency = alpha
		orbit[2].ImageTransparency = math.min(1, alpha + 0.22)
		showCircle(true)
		return
	end

	showCircle(false)
	local screen
	if touchOnly() then
		local v, onScreen = workspace.CurrentCamera:WorldToViewportPoint(point)
		screen = onScreen and Vector2.new(v.X, v.Y) or nil
	else
		screen = UserInputService:GetMouseLocation()
	end
	if not screen then
		setCursor(nil)
		return
	end
	local locked = false
	if enemy and enemy.PrimaryPart then
		locked = (enemy.PrimaryPart.Position - root.Position).Magnitude <= (spell.behavior.range or spell.behavior.length) + 2
	end
	local k = math.min(1, dt * 18)
	color = color:Lerp(locked and RED or WHITE, k)
	size += ((locked and 1.18 or 1) - size) * k
	local px = math.floor(40 * math.clamp(workspace.CurrentCamera.ViewportSize.Y / 720, 0.7, 1.6) * size + 0.5)
	cross.Size = UDim2.fromOffset(px, px)
	cross.Position = UDim2.fromOffset(screen.X, screen.Y)
	cross.ImageColor3 = color
	cross.ImageTransparency = cooling and 0.35 or 0
	setCursor("cross")
end

-- On a cast: a circle spell's element ornament flashes outward from where it lands (a Nova's, round the caster).
function Aim.cast(spell, root, aim)
	if not spell or not root then
		return
	end
	local mode, round = marker(spell)
	if mode ~= "circle" then
		return
	end
	local radius = spell.behavior.radius
	local spot = landing(root, aim, round, radius)
	local d = radius * 2
	local p, img = newCircle("AimCircleCast", circleTex(spell.ElementId))
	p.Size = Vector3.new(d, 0.04, d)
	p.CFrame = CFrame.new(spot + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, spin * 0.32, 0)
	img.ImageColor3 = luminousTint(spell.element.color2, spell.element.color)
	img.ImageTransparency = 0
	p.Parent = effects
	TweenService:Create(p, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(d * 1.28, 0.04, d * 1.28) }):Play()
	TweenService:Create(img, TweenInfo.new(0.42), { ImageTransparency = 1 }):Play()
	Debris:AddItem(p, 0.46)
end

return Aim
