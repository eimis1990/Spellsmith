-- The lobby's leaderboards (wiki/concepts/player-stats.md, since 2026-12-14): "Most Powerful" (Power), "Highest Stage"
-- (the endless tower's, since 2026-12-15) and "Top Rebirths" (rebirths, then level), the top Config.Boards.size of
-- every player who has played, from three OrderedDataStores. Each player's scores are written every two minutes while they play and when they leave; the boards
-- (Map.Lobby.Leaderboards.<board>.Screen, placed by CapeHall.luau) are drawn again every Config.Boards.refresh
-- seconds. The board's SurfaceGui is made here, so it needs nothing but a part named Screen.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local Progression = require(script.Parent.ProgressionService)

local Boards = {}

local BOARDS = {
	{ id = "Power", title = "MOST POWERFUL", store = "SpellsmithPower_v1", unit = "Power",
		score = function(data, player) return player:GetAttribute("Power") or 0 end,
		show = function(v) return string.format("%s", Boards.number(v)) end },
	-- since 2026-12-15: the endless tower's highest cleared stage (wiki/concepts/endless-tower.md), in the middle board
	{ id = "Stage", title = "HIGHEST STAGE", store = "SpellsmithStage_v1", unit = "Stage",
		score = function(data) return data.tower and data.tower.best or 0 end,
		show = function(v) return string.format("Stage %d", v) end },
	{ id = "Rebirths", title = "TOP REBIRTHS", store = "SpellsmithRebirths_v1", unit = "Rebirths",
		score = function(data) return (data.rebirths or 0) * 1000 + math.min(999, data.level) end,
		show = function(v) return string.format("Rebirth %d  ·  Lv %d", v // 1000, v % 1000) end },
}

function Boards.number(n)
	local text, count = tostring(math.floor(n)), 0
	repeat
		text, count = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return text
end

local stores = {}
for _, b in BOARDS do
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(b.store)
	end)
	stores[b.id] = ok and store or nil
end

local names = {} -- [user id] = name
local function nameOf(userId)
	if names[userId] then
		return names[userId]
	end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		names[userId] = p.DisplayName
		return p.DisplayName
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	names[userId] = ok and name or ("Wizard " .. userId)
	return names[userId]
end

local function write(player)
	local data = Progression.get(player)
	if not data or not data.loaded or player.UserId <= 0 then
		return -- a failed load, a test save, or a Studio test player (negative ids) is not on the boards
	end
	for _, b in BOARDS do
		local store = stores[b.id]
		local value = math.floor(b.score(data, player))
		if store and value > 0 then
			pcall(store.SetAsync, store, "u_" .. player.UserId, value)
		end
	end
end

-- The board's screen: a title bar and ten rows, made once on its Screen part.
local function screenOf(model, title)
	local part = model:FindFirstChild("Screen", true)
	if not part then
		return nil
	end
	local gui = part:FindFirstChild("Board")
	if gui then
		return gui
	end
	gui = Instance.new("SurfaceGui")
	gui.Name = "Board"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Brightness = 1.4
	gui.Parent = part
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(30, 18, 52)
	bg.BorderSizePixel = 0
	bg.Parent = gui
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.fromRGB(58, 34, 96), Color3.fromRGB(22, 12, 40))
	grad.Parent = bg
	local head = Instance.new("TextLabel")
	head.Name = "Title"
	head.BackgroundTransparency = 1
	head.Size = UDim2.new(1, 0, 0.15, 0)
	head.Font = Enum.Font.Merriweather
	head.TextScaled = true
	head.Text = title
	head.TextColor3 = Color3.fromRGB(255, 214, 110)
	head.Parent = bg
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(40, 16, 60)
	stroke.Thickness = 3
	stroke.Parent = head
	for i = 1, Config.Boards.size do
		local row = Instance.new("Frame")
		row.Name = "Row" .. i
		row.BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(0, 0, 0)
		row.BackgroundTransparency = if i % 2 == 0 then 0.94 else 1
		row.BorderSizePixel = 0
		row.Position = UDim2.new(0.03, 0, 0.16 + (i - 1) * 0.082, 0)
		row.Size = UDim2.new(0.94, 0, 0.078, 0)
		row.Parent = bg
		local rank = Instance.new("TextLabel")
		rank.Name = "Rank"
		rank.BackgroundTransparency = 1
		rank.Size = UDim2.new(0.12, 0, 1, 0)
		rank.Font = Enum.Font.GothamBlack
		rank.TextScaled = true
		rank.Text = "#" .. i
		rank.TextColor3 = if i == 1 then Color3.fromRGB(255, 214, 90) elseif i == 2 then Color3.fromRGB(220, 226, 240)
			elseif i == 3 then Color3.fromRGB(230, 160, 100) else Color3.fromRGB(190, 176, 220)
		rank.Parent = row
		local name = Instance.new("TextLabel")
		name.Name = "Player"
		name.BackgroundTransparency = 1
		name.Position = UDim2.new(0.13, 0, 0, 0)
		name.Size = UDim2.new(0.5, 0, 1, 0)
		name.Font = Enum.Font.GothamBold
		name.TextScaled = true
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Text = ""
		name.TextColor3 = Color3.fromRGB(246, 240, 255)
		name.Parent = row
		local value = Instance.new("TextLabel")
		value.Name = "Score"
		value.BackgroundTransparency = 1
		value.Position = UDim2.new(0.62, 0, 0, 0)
		value.Size = UDim2.new(0.38, 0, 1, 0)
		value.Font = Enum.Font.GothamBold
		value.TextScaled = true
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.Text = ""
		value.TextColor3 = Color3.fromRGB(255, 226, 150)
		value.Parent = row
		for _, l in { rank, name, value } do
			local c = Instance.new("UITextSizeConstraint")
			c.MaxTextSize = 34
			c.Parent = l
		end
	end
	return gui
end

local function draw()
	local lobby = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Lobby")
	local folder = lobby and lobby:FindFirstChild("Leaderboards")
	if not folder then
		return
	end
	for _, b in BOARDS do
		local model = folder:FindFirstChild(b.id)
		local store = stores[b.id]
		local gui = model and screenOf(model, b.title)
		if gui and store then
			local ok, pages = pcall(store.GetSortedAsync, store, false, Config.Boards.size)
			local entries = ok and pages:GetCurrentPage() or {}
			for i = 1, Config.Boards.size do
				local row = gui:FindFirstChild("Row" .. i, true)
				local e = entries[i]
				if row then
					local id = e and tonumber(string.match(e.key, "^u_(%d+)$"))
					row.Player.Text = if id then nameOf(id) else "—"
					row.Score.Text = if e then b.show(e.value) else ""
				end
			end
		end
	end
end

function Boards.start()
	Players.PlayerRemoving:Connect(write)
	task.spawn(function()
		task.wait(8)
		while true do
			for _, player in Players:GetPlayers() do
				write(player)
			end
			draw()
			task.wait(Config.Boards.refresh)
		end
	end)
end

return Boards
