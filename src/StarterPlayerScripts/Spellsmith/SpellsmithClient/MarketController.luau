-- The Wands & Staffs shop at the Wand Merchant: browse both collections, compare the selected item with the one in
-- hand, buy and equip (wiki/concepts/equipment.md). The server owns the purse and the inventory
-- (ProgressionService); this only asks it and redraws from the snapshots it sends back.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Prompts = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Spellsmith"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local View = require(script.Parent.MarketView)
local Preview = require(script.Parent.WandPreview)

local Market = {}
local player = Players.LocalPlayer
local lists = { Wands = {}, Staffs = {} } -- the catalog, by tab
for _, item in ipairs(Config.Equipment) do
	table.insert(lists[item.kind .. "s"], item)
end

local function reduction(v)
	return if v == 0 then "0%" else "−" .. v .. "%"
end
-- The compared numbers: a Config.Equipment field, its name, and how it reads. Higher is better for all of them.
local STATS = {
	{ "damage", "Spell damage", function(v) return string.format("×%.2f", v) end },
	{ "defense", "Damage taken", reduction },
	{ "cooldown", "Spell cooldown", reduction },
	{ "mana", "Max mana", function(v) return tostring(Config.MaxMana + v) end },
	{ "slots", "Spell slots", tostring },
}

local ctx, state, onOpen
local view, hero, controls, previousFocus, promptsEnabled
local tab, selected = "Wands", 1
local lastSelection = { Wands = 1, Staffs = 1 }
local thumbnails, connections = {}, {}
local dragInput, lastPoint
local mint = Color3.fromRGB(153, 233, 193)
local rose = Color3.fromRGB(245, 174, 181)

-- The item's model on display at the market: the shop shows copies of those meshes.
local function rackModel(item)
	local market = workspace:FindFirstChild("Map")
	for _, name in { "Lobby", "WandsMarket", "stall_goods_wands", item.kind .. "Display", item.id } do
		market = market and market:FindFirstChild(name)
	end
	return market
end

local function clearHero()
	dragInput, lastPoint = nil, nil
	if hero then hero:destroy(); hero = nil end
end

local function showHero()
	clearHero()
	local source = rackModel(lists[tab][selected])
	if source and source.PrimaryPart then
		hero = Preview.new(view.preview, source, false)
	end
end

local function draw()
	local wands = tab == "Wands"
	local items = lists[tab]
	local item, hand = items[selected], state.item
	UI.setImage(view.wands, if wands then "frame_button_gold" else "frame_button_purple", 12)
	UI.setImage(view.staffs, if wands then "frame_button_purple" else "frame_button_gold", 12)
	view.wands.Caption.TextColor3 = if wands then UI.Theme.ButtonInk else UI.Theme.Text
	view.staffs.Caption.TextColor3 = if wands then UI.Theme.Text else UI.Theme.ButtonInk
	view.wallet.Text = UI.number(state.coins)
	for i, row in view.rows do
		local entry = items[i]
		local inHand = hand ~= nil and hand.id == entry.id
		local carried = table.find(state.carried, entry.id) ~= nil
		row.button.Name = entry.id
		row.words.Text = entry.name
		row.button.BackgroundTransparency = if i == selected then .20 else 1
		row.mark.Visible = i == selected
		row.status.Text = if inHand then "In hand" elseif carried then "Carried" elseif state.owned[entry.id] then "Owned"
			else UI.number(entry.price) .. " coins"
		row.status.TextColor3 = if inHand or carried then mint elseif state.owned[entry.id] then UI.Theme.Lilac else UI.Theme.Gold
	end
	view.tier.Text = item.kind .. " " .. item.tier
	view.itemName.Text = item.name
	for i, stat in STATS do
		local field, text = stat[1], stat[3]
		local before, after = view.stats[i][1], view.stats[i][2]
		before.Text = if hand then text(hand[field]) else "—"
		after.Text = text(item[field])
		after.TextColor3 = if not hand or item[field] == hand[field] then UI.Theme.Text elseif item[field] > hand[field] then mint else rose
	end
	view.note.Text = if state.carry > 1
		then string.format("Carrying %d of %d. Equipping fills a free place, or replaces the one in hand.", #state.carried, state.carry)
		else "You carry one wand or staff. Level " .. Config.CarrySlots[2].level .. " lets you carry two."

	local owned = state.owned[item.id] ~= nil
	local inHand = hand ~= nil and hand.id == item.id
	local canAct = not inHand and (owned or state.coins >= item.price)
	view.buy.Interactable = canAct
	UI.setImage(view.buy, if canAct then "frame_button_gold" else "frame_button_purple", 12)
	view.actionText.TextColor3 = if canAct then UI.Theme.ButtonInk else UI.Theme.Lilac
	view.actionText.Text = if inHand then "In hand" elseif owned then "Equip"
		elseif state.coins < item.price then "Need " .. UI.number(item.price - state.coins) .. " more coins"
		else "Buy  ·  " .. UI.number(item.price) .. " coins"
end

local function clearThumbnails()
	for _, thumb in thumbnails do thumb:destroy() end
	table.clear(thumbnails)
end

local function showCollection()
	clearThumbnails()
	for i, row in view.rows do
		local source = rackModel(lists[tab][i])
		if source and source.PrimaryPart then thumbnails[i] = Preview.new(row.thumbnail, source, true) end
	end
	showHero()
	draw()
end

local function selectTab(nextTab)
	if tab == nextTab then return end
	lastSelection[tab] = selected
	tab, selected = nextTab, lastSelection[nextTab]
	showCollection()
end

-- Buy (which also puts it in hand) or Equip. The server decides; its snapshot redraws the shop.
local function act()
	local item = lists[tab][selected]
	if state.owned[item.id] then
		ctx.gear("equip", item.id)
	elseif state.coins >= item.price then
		ctx.gear("buy", item.id)
	end
end

local function close()
	if not view then return end
	clearHero()
	lastSelection[tab] = selected
	clearThumbnails()
	for _, connection in connections do connection:Disconnect() end
	table.clear(connections)
	View.destroy(view)
	view = nil
	Prompts.Enabled = promptsEnabled
	if controls then controls:Enable() end
	if previousFocus and previousFocus:IsDescendantOf(player.PlayerGui) then GuiService.SelectedObject = previousFocus end
	previousFocus = nil
end

local function open()
	if view then return end
	onOpen()
	-- start on the first wand not owned yet: for a new player that is the one their coins buy
	tab, selected = "Wands", lastSelection.Wands
	for i, item in lists.Wands do
		if not state.owned[item.id] then
			selected = i
			break
		end
	end
	previousFocus = GuiService.SelectedObject
	local names = {}
	for i, stat in STATS do names[i] = stat[2] end
	view = View.new(#lists.Wands, names)
	promptsEnabled = Prompts.Enabled
	Prompts.Enabled = false
	if controls then controls:Disable() end
	for i, row in view.rows do
		row.button.Activated:Connect(function()
			if selected ~= i then selected = i; showHero(); draw() end
		end)
	end
	showCollection()
	view.wands.Activated:Connect(function() selectTab("Wands") end)
	view.staffs.Activated:Connect(function() selectTab("Staffs") end)
	view.buy.Activated:Connect(act)
	view.close.Activated:Connect(close)
	if view.dev then
		view.devReset.Activated:Connect(function() ctx.gear("devReset") end)
		view.devCoins.Activated:Connect(function() ctx.gear("devCoins") end)
	end
	view.turnLeft.Activated:Connect(function() if hero then hero:rotate(-math.pi / 6, 0) end end)
	view.turnRight.Activated:Connect(function() if hero then hero:rotate(math.pi / 6, 0) end end)
	view.drag.InputBegan:Connect(function(input)
		if not dragInput and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragInput, lastPoint = input, input.Position
		end
	end)
	table.insert(connections, Input.InputChanged:Connect(function(input)
		if not dragInput or not hero then return end
		local mouse = dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement
		if not mouse and input ~= dragInput then return end
		local delta = input.Position - lastPoint
		lastPoint = input.Position
		local width = math.max(view.drag.AbsoluteSize.X, 1)
		hero:rotate(-delta.X * 2 * math.pi / width, delta.Y / width)
	end))
	table.insert(connections, Input.InputEnded:Connect(function(input)
		if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 then dragInput = nil end
	end))
	table.insert(connections, Input.WindowFocusReleased:Connect(function() dragInput = nil end))
	table.insert(connections, Input.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB then close() end
	end))
	table.insert(connections, RunService.RenderStepped:Connect(function()
		if hero then hero:updatePose() end
		if tab == "Staffs" then
			for _, thumb in thumbnails do thumb:updatePose() end
		end
	end))
	if Input:GetLastInputType() == Enum.UserInputType.Gamepad1 then GuiService.SelectedObject = view.rows[selected].button end
end

function Market.isOpen()
	return view ~= nil
end

-- The model of a wand or staff, for the item reveal.
Market.displayModel = rackModel

-- Called when the server sends new state: coins, what is owned and what is in hand.
function Market.refresh()
	if view then draw() end
end

function Market.init(context, enter)
	ctx, state, onOpen = context, context.state, enter
	task.spawn(function()
		local playerModule = player.PlayerScripts:WaitForChild("PlayerModule", 10)
		if playerModule then
			controls = require(playerModule):GetControls()
			if view then controls:Disable() end
		end
	end)
	local warmed = false
	Prompts.PromptShown:Connect(function(prompt)
		if warmed or prompt.Name ~= "WandMarketPrompt" then return end
		local first = rackModel(lists.Wands[1])
		if first then
			warmed = true
			task.spawn(function() ContentProvider:PreloadAsync(first.Parent:GetChildren()) end)
		end
	end)
	Prompts.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "WandMarketPrompt" and prompt:FindFirstAncestor("Wand Merchant") then open() end
	end)
	player.CharacterRemoving:Connect(close)
end

return Market
