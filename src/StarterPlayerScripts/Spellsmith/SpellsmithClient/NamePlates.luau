-- Name plates over every wizard's head (wiki/concepts/player-stats.md, since 2026-12-14), drawn by each client from
-- the player attributes the server keeps (ProgressionService.push): a gold crown for VIP, the display name, the level,
-- the rebirth in roman numerals and the Power. They replace Roblox's own name over the head (hidden here, for this
-- client only) and fade with distance; the local player's own plate shows only when the camera is pulled back.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local UI = require(script.Parent.UIKit)
local ShopArt = require(script.Parent.ShopArt)
local T = UI.Theme

local NamePlates = {}

local player = Players.LocalPlayer
local plates = {} -- [player] = { gui, name, line, crown }
local MAX = 90

local function roman(n)
	local out, map = "", { { 10, "X" }, { 9, "IX" }, { 5, "V" }, { 4, "IV" }, { 1, "I" } }
	for _, pair in map do
		while n >= pair[1] do
			out ..= pair[2]
			n -= pair[1]
		end
	end
	return out
end

local function number(n)
	local text, count = tostring(math.floor(n)), 0
	repeat
		text, count = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return text
end

local function update(p)
	local plate = plates[p]
	if not plate then
		return
	end
	local vip = p:GetAttribute("VIP") == true
	plate.crown.Visible = vip
	plate.name.TextColor3 = if vip then Color3.fromRGB(255, 214, 100) else Color3.new(1, 1, 1)
	local level = p:GetAttribute("Level") or 1
	local rebirths = p:GetAttribute("Rebirths") or 0
	local power = p:GetAttribute("Power") or 0
	local parts = { "Lv " .. level }
	if rebirths > 0 then
		table.insert(parts, '<font color="#FFAA78">Rebirth ' .. roman(rebirths) .. "</font>")
	end
	table.insert(parts, '<font color="#FFE08A">⚡ ' .. number(power) .. "</font>")
	plate.line.Text = table.concat(parts, "  ·  ")
end

local function attach(p, char)
	local head = char:WaitForChild("Head", 10)
	local hum = char:WaitForChild("Humanoid", 10)
	if not head or not hum or char ~= p.Character then
		return
	end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- ours replaces Roblox's name (for this client)
	if plates[p] and plates[p].gui then
		plates[p].gui:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "SpellsmithNamePlate"
	gui.Size = UDim2.fromOffset(260, 52)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = MAX
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.Adornee = head
	gui.ResetOnSpawn = false
	local crown = UI.new("ImageLabel", { Name = "Crown", BackgroundTransparency = 1, Image = ShopArt.VIP, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(34, 34), Visible = false }, gui)
	local name = UI.label({ Name = "Name", Size = UDim2.new(1, 0, 0, 26), Text = p.DisplayName, FontFace = T.Heavy, TextSize = 21 }, gui, 2)
	local line = UI.label({ Name = "Line", Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 22), Text = "", FontFace = T.Heavy, TextSize = 16,
		TextColor3 = Color3.fromRGB(220, 210, 240), RichText = true }, gui, 1.8)
	gui.Parent = player:WaitForChild("PlayerGui")
	plates[p] = { gui = gui, name = name, line = line, crown = crown, own = p == player }
	update(p)
end

local function watch(p)
	for _, attr in { "VIP", "Level", "Rebirths", "Power" } do
		p:GetAttributeChangedSignal(attr):Connect(function()
			update(p)
		end)
	end
	p.CharacterAdded:Connect(function(char)
		attach(p, char)
	end)
	if p.Character then
		task.spawn(attach, p, p.Character)
	end
end

function NamePlates.start()
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p)
		if plates[p] then
			plates[p].gui:Destroy()
			plates[p] = nil
		end
	end)
	-- the player's own plate only when the camera is pulled back from them
	RunService.Heartbeat:Connect(function()
		local plate = plates[player]
		local char = player.Character
		local head = char and char:FindFirstChild("Head")
		if plate and plate.gui and head then
			local d = (workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude
			plate.gui.Enabled = d > 14
		end
	end)
end

return NamePlates
