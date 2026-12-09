-- Where the equipped spell will land, shown while aiming (wiki/concepts/combat-and-controls.md). Each behavior's data
-- picks its marker. One with a range or a length (Projectile, Barrage, Wave, Orb, Beam) flies or reaches out from the
-- caster: a crosshair instead of the mouse cursor, white, red over an enemy within that reach. The others draw a magic
-- circle on the ground, as wide as their area and in their element's colour: Burst, Vortex, Meteor and Rain where they
-- will land, Nova round the caster, where its ring forms. The circle dims while the spell cools down or when the cursor
-- is past casting range, and flashes outward on the cast. On touch screens both sit where the aim assist points.
-- Neither shows in the lobby outside the training ground, where spells are off (CastZones). The client only shows the
-- aim; the server still decides where spells land.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local CastZones = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("CastZones"))

local Aim = {}

-- Uploaded 2026-12-07 from tools/vfx/aim_textures.py (white on transparent, tinted here).
local TEX = {
	circle = "rbxassetid://89399450942202",
	crosshair = "rbxassetid://128487731868407",
}
local WHITE = Color3.new(1, 1, 1)
local RED = Color3.fromRGB(255, 64, 64)
local GROUND_Y = 0.09 -- just above the tiles' tops (the world is flat at y = 0)

local player = Players.LocalPlayer
local ctx
local circle, inner, gui, cross, effects
local spin, color, size = 0, WHITE, 1

local function newCircle(name, diameterScale)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(2, 0.05, 2)
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = TEX.circle
	decal.Parent = p
	p:SetAttribute("Scale", diameterScale)
	return p, decal
end

function Aim.init(context)
	ctx = context
	effects = workspace:FindFirstChild("Effects") or workspace
	circle = { newCircle("AimCircle", 1) }
	inner = { newCircle("AimCircleInner", 0.62) }
	gui = Instance.new("ScreenGui")
	gui.Name = "SpellsmithAim"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true -- so GUI positions match GetMouseLocation and WorldToViewportPoint
	gui.DisplayOrder = 30 -- above the HUD and the forge: it stands in for the cursor
	gui.Parent = player:WaitForChild("PlayerGui")
	cross = Instance.new("ImageLabel")
	cross.Name = "Crosshair"
	cross.BackgroundTransparency = 1
	cross.AnchorPoint = Vector2.new(0.5, 0.5)
	cross.Image = TEX.crosshair
	cross.Visible = false
	cross.Parent = gui
end

local function touchOnly()
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

-- The point a placed spell will land on, as SpellService.targetPoint works it out, and whether it was cut short; round:
-- the ground under the caster, where a Nova's ring forms.
local function landing(root, aim, round)
	if round then
		return Vector3.new(root.Position.X, GROUND_Y, root.Position.Z), false
	end
	local offset = Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z)
	local dir = offset.Magnitude > 0.1 and offset.Unit or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local origin = root.Position + dir * 2
	local reach = Vector3.new(aim.X - origin.X, 0, aim.Z - origin.Z)
	local far = reach.Magnitude > Config.MaxCastRange
	if far then
		reach = reach.Unit * Config.MaxCastRange
	end
	return Vector3.new(origin.X + reach.X, GROUND_Y, origin.Z + reach.Z), far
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
	inner[1].Parent = parent
end

local function showCross(on)
	cross.Visible = on
	UserInputService.MouseIconEnabled = not (on and not touchOnly())
end

-- Every frame. aim(root) returns the aim point and the enemy model under it (or nil).
function Aim.update(dt)
	local state = ctx.state
	local spell = state.built[state.slot]
	local root = ctx.root()
	local mode, round = nil, false
	if spell and root and not ctx.forgeOpen() and CastZones.canCast(root.Position) then -- no aim where spells are off
		mode, round = marker(spell)
	end
	if not mode then
		showCircle(false)
		showCross(false)
		return
	end
	local point, enemy = ctx.aim(root)
	local cooling = os.clock() < (state.cooldownEnd[state.slot] or 0) -- a slot that was never cast has no entry

	if mode == "circle" then
		showCross(false)
		local spot, far = landing(root, point, round)
		local d = spell.behavior.radius * 2
		spin += dt
		circle[1].Size = Vector3.new(d, 0.05, d)
		circle[1].CFrame = CFrame.new(spot) * CFrame.Angles(0, spin * 0.35, 0)
		inner[1].Size = Vector3.new(d * 0.62, 0.05, d * 0.62)
		inner[1].CFrame = CFrame.new(spot + Vector3.new(0, 0.01, 0)) * CFrame.Angles(0, -spin * 0.6, 0)
		local alpha = (far or cooling) and 0.6 or 0.12
		circle[2].Color3 = spell.element.color
		inner[2].Color3 = spell.element.color2
		circle[2].Transparency = alpha
		inner[2].Transparency = math.min(1, alpha + 0.2)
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
		showCross(false)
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
	showCross(true)
end

-- On a cast: a circle spell's circle flashes outward from where it lands (a Nova's, round the caster).
function Aim.cast(spell, root, aim)
	if not spell or not root then
		return
	end
	local mode, round = marker(spell)
	if mode ~= "circle" then
		return
	end
	local spot = landing(root, aim, round)
	local d = spell.behavior.radius * 2
	local p, decal = newCircle("AimCircleCast", 1)
	p.Size = Vector3.new(d, 0.05, d)
	p.CFrame = CFrame.new(spot + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, spin * 0.35, 0)
	decal.Color3 = spell.element.color2
	decal.Transparency = 0
	p.Parent = effects
	TweenService:Create(p, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(d * 1.25, 0.05, d * 1.25) }):Play()
	TweenService:Create(decal, TweenInfo.new(0.4), { Transparency = 1 }):Play()
	Debris:AddItem(p, 0.45)
end

return Aim
