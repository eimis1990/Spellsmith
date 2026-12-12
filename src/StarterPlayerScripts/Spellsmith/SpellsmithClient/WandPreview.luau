-- Viewport copies use the rack's finished materials and the same pose as the moving crystals.
-- Preview.new(host, source, thumbnail): false is the shop's large view on its plinth, true a row's thumbnail of the
-- item's head, "bare" the whole item with nothing under it (ItemReveal), "pedestal" the whole item standing with its
-- base at the bottom of the view, on the Wands & Staffs book's painted pedestal (since 2026-12-11).
-- All but the thumbnails also play the item's particle effects over the view (PreviewParticles, since 2026-12-12).
local UI = require(script.Parent.UIKit)
local Particles = require(script.Parent.PreviewParticles)
local Preview = {}
Preview.__index = Preview

local function disc(parent, y, height, diameter, color)
	UI.new("Part", {
		Name = "Plinth", Anchored = true, CanCollide = false, Shape = Enum.PartType.Cylinder,
		Material = Enum.Material.SmoothPlastic, Color = color, Size = Vector3.new(height, diameter, diameter),
		CFrame = CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2),
	}, parent)
end

function Preview.new(host, source, thumbnail)
	local viewport = UI.new("ViewportFrame", {
		Name = "WandViewport", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(200, 187, 211), LightColor = Color3.fromRGB(255, 244, 224),
		LightDirection = Vector3.new(-.45, -.65, .75), Active = false,
	}, host)
	local camera = UI.new("Camera", {Name = "InspectionCamera", FieldOfView = 28}, viewport)
	viewport.CurrentCamera = camera
	local model = UI.new("Model", {Name = source.Name}, viewport)
	local grip = source.PrimaryPart
	local origin = grip.CFrame
	local moving = {}
	local animateGems = thumbnail ~= true or source:GetAttribute("StaffTier") ~= nil
	for _, part in (source:FindFirstChild("Pieces") or source):GetDescendants() do -- a wand is Atomic, so it is whole (Main.server.luau)
		if part:IsA("MeshPart") then
			local mesh = part:Clone()
			for _, child in mesh:GetChildren() do
				if not child:IsA("SurfaceAppearance") then child:Destroy() end
			end
			mesh.Anchored = true
			mesh.CFrame = origin:ToObjectSpace(part.CFrame)
			mesh.Parent = model
			local mount = part:FindFirstChild("Mount")
			if animateGems and mount and mount.Part0 ~= grip then
				table.insert(moving, {part, mesh})
			end
		end
	end
	local bounds, size = model:GetBoundingBox()
	local h = size.Y
	local bottom = -source:GetAttribute("GripAboveBase")
	local self = setmetatable({
		viewport = viewport, camera = camera, origin = grip, moving = moving,
		target = bounds.Position, height = h, width = size.X, yaw = 0, tilt = .035,
	}, Preview)
	if thumbnail == "pedestal" then
		self.target = Vector3.new(0, bottom + h * .5, 0)
		self.height, self.width = h * 1.12, math.max(size.X, size.Z) * 1.3
		self.tilt = .06
	elseif thumbnail == "bare" then
		self.height, self.width = h * 1.1, math.max(size.X, size.Z) * 1.25 -- room for it to turn
	elseif thumbnail then
		self.height = h * .49
		self.target = Vector3.new(bounds.X, bottom + h * .81, bounds.Z)
		self.yaw = -.12
	else
		local d = h * .68
		disc(viewport, bottom - h*.083, h*.090, d*.97, Color3.fromRGB(48, 34, 79))
		-- A ring of cut stone faces catches the light at different angles as the camera turns.
		for i=0,11 do
			local angle=i*math.pi/6
			local radius=d*.48
			local shade=if i%2==0 then Color3.fromRGB(76,51,110) else Color3.fromRGB(63,43,95)
			UI.new("Part", {
				Name="PlinthFacet", Anchored=true, CanCollide=false, Material=Enum.Material.Slate, Color=shade,
				Size=Vector3.new(2*radius*math.tan(math.pi/12), h*.091, h*.032),
				CFrame=CFrame.new(0,bottom-h*.081,0)*CFrame.Angles(0,angle,0)*CFrame.new(0,0,radius),
			}, viewport)
		end
		disc(viewport, bottom - h*.034, h*.019, d*1.013, Color3.fromRGB(214, 159, 79))
		disc(viewport, bottom - h*.013, h*.036, d*.96, Color3.fromRGB(113, 84, 150))
		self.target = Vector3.new(0, bottom + h*.45, 0)
		self.height, self.width = h * 1.30, math.max(d, size.X) * 1.14
		self.tilt = .075
	end
	self:updateCamera()
	self.resized = viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:updateCamera() end)
	if thumbnail ~= true then
		self.particles = Particles.new(host, viewport, camera, source)
		self.clock = os.clock()
	end
	return self
end

function Preview:updateCamera()
	local pixels = self.viewport.AbsoluteSize
	local aspect = math.max(.15, pixels.X / math.max(1, pixels.Y))
	local distance = math.max(self.height, self.width / aspect) * .5 / math.tan(math.rad(self.camera.FieldOfView) * .5)
	local dir = Vector3.new(math.sin(self.yaw)*math.cos(self.tilt), math.sin(self.tilt), -math.cos(self.yaw)*math.cos(self.tilt))
	self.camera.CFrame = CFrame.lookAt(self.target + dir * distance, self.target)
end

function Preview:rotate(dx, dy)
	self.yaw = (self.yaw + dx) % (2 * math.pi)
	self.tilt = math.clamp(self.tilt + dy, -.32, .42)
	self:updateCamera()
end

function Preview:updatePose()
	if not self.origin.Parent then return end
	local cf = self.origin.CFrame
	for _, pair in self.moving do
		pair[2].CFrame = cf:ToObjectSpace(pair[1].CFrame)
	end
	if self.particles then
		local now = os.clock()
		self.particles:step(now - self.clock)
		self.clock = now
	end
end

function Preview:destroy()
	if self.particles then self.particles:destroy() end
	self.resized:Disconnect()
	self.viewport:Destroy()
end

return Preview
