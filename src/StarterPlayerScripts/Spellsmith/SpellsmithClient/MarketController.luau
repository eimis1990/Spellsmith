-- Shopping preview only. This local wallet and equipment selection never enter combat or player progression.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Prompts = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local UI = require(script.Parent.UIKit)
local View = require(script.Parent.MarketView)
local Preview = require(script.Parent.WandPreview)

local Market = {}
local player = Players.LocalPlayer
local catalog = {
	{name="Set Spark",       tier="I",   price=0,   damage=1.00, defense=0,  cooldown=0},
	{name="Bound Amethyst",  tier="II",  price=150, damage=1.05, defense=2,  cooldown=1},
	{name="Suspended Focus", tier="III", price=300, damage=1.10, defense=4,  cooldown=3},
	{name="Twin Satellites", tier="IV",  price=450, damage=1.20, defense=8,  cooldown=6},
	{name="Crowned Star",    tier="V",   price=650, damage=1.30, defense=10, cooldown=8},
}
local staffs = {
	{name="Walnut Crook", tier="I", description="A violet diamond turns inside a carved walnut crook. Saddle leather wraps the wooden grip."},
	{name="Silver Horns", tier="II", description="Two smoked-silver horns frame the turning diamond. A second stone sits in the gold pommel."},
	{name="Sunwheel", tier="III", description="A violet diamond turns inside a gold sunwheel. A gold ribbon winds around the lacquered shaft."},
	{name="Jeweled Crescent", tier="IV", description="A round diamond turns inside the gold-lined crescent. Five violet shards hover around it, and two diamond drops hang from its arms."},
	{name="Astral Compass", tier="V", description="A round violet diamond turns inside a tilted gold ring. Paired gold crescents frame the notched violet shoulders."},
}
local owned = {[1]=true, [2]=true}
local coins, equipped, selected = 1200, 1, 4
local view, hero, controls, onOpen, previousFocus, promptsEnabled
local tab = "Wands"
local lastSelection = {Wands=4, Staffs=1}
local thumbnails, connections = {}, {}
local dragInput, lastPoint
local mint = Color3.fromRGB(153,233,193)
local rose = Color3.fromRGB(245,174,181)

local function balance(amount)
	return (tostring(amount):reverse():gsub("(%d%d%d)(%d)", "%1,%2"):reverse())
end

local function rackModel(i, category)
	local prefix = if (category or tab) == "Wands" then "Wand" else "Staff"
	local market = workspace:FindFirstChild("Map")
	for _, name in {"Lobby","WandsMarket","stall_goods_wands",prefix.."Display",string.format("%s%02d",prefix,i)} do
		market = market and market:FindFirstChild(name)
	end
	return market
end

local function clearHero()
	dragInput, lastPoint = nil, nil
	if hero then hero:destroy(); hero=nil end
end

local function showHero()
	clearHero()
	local source = rackModel(selected)
	if source and source.PrimaryPart then
		hero = Preview.new(view.preview,source,false)
	end
end

local function reduction(v)
	return if v == 0 then "0%" else "−"..v.."%"
end

local function draw()
	local wands = tab=="Wands"
	local items = if wands then catalog else staffs
	view.bonuses.Visible,view.comparison.Visible,view.buy.Visible=wands,wands,wands
	view.description.Visible=not wands
	UI.setImage(view.wands, if wands then "frame_button_gold" else "frame_button_purple",12)
	UI.setImage(view.staffs, if wands then "frame_button_purple" else "frame_button_gold",12)
	view.wands.Caption.TextColor3=if wands then UI.Theme.ButtonInk else UI.Theme.Text
	view.staffs.Caption.TextColor3=if wands then UI.Theme.Text else UI.Theme.ButtonInk
	view.wallet.Text=balance(coins)
	local item, current=items[selected],catalog[equipped]
	for i,row in view.rows do
		row.button.Name=(if wands then "Wand" else "Staff")..i
		row.words.Text=items[i].name
		row.button.BackgroundTransparency=if i==selected then .20 else 1
		row.mark.Visible=i==selected
		row.status.Text=if not wands then "Staff "..items[i].tier elseif i==equipped then "Equipped" elseif owned[i] then "Owned" else catalog[i].price.." coins"
		row.status.TextColor3=if not wands then UI.Theme.Lilac elseif i==equipped then mint elseif owned[i] then UI.Theme.Lilac else UI.Theme.Gold
	end
	view.tier.Text=(if wands then "Wand " else "Staff ")..item.tier
	view.itemName.Text=item.name
	if not wands then
		view.description.Text=item.description
		return
	end
	for i,field in {"damage","defense","cooldown"} do
		local a,b=current[field],item[field]
		local before,after=view.stats[i][1],view.stats[i][2]
		before.Text=if i==1 then string.format("×%.2f",a) else reduction(a)
		after.Text=if i==1 then string.format("×%.2f",b) else reduction(b)
		after.TextColor3=if b>a then mint elseif b<a then rose else UI.Theme.Text
	end
	local canAct=selected~=equipped and (owned[selected] or coins>=item.price)
	view.buy.Interactable=canAct
	UI.setImage(view.buy, if canAct then "frame_button_gold" else "frame_button_purple",12)
	view.actionText.TextColor3=if canAct then UI.Theme.ButtonInk else UI.Theme.Lilac
	view.actionText.Text=if selected==equipped then "Equipped" elseif owned[selected] then "Equip"
		elseif coins<item.price then "Need "..(item.price-coins).." more coins" else "Buy  ·  "..item.price.." coins"
end

local function clearThumbnails()
	for _, thumb in thumbnails do thumb:destroy() end
	table.clear(thumbnails)
end

local function showCollection()
	clearThumbnails()
	for i,row in view.rows do
		local source=rackModel(i)
		if source and source.PrimaryPart then thumbnails[i]=Preview.new(row.thumbnail,source,true) end
	end
	showHero()
	draw()
end

local function selectTab(nextTab)
	if tab==nextTab then return end
	lastSelection[tab]=selected
	tab,selected=nextTab,lastSelection[nextTab]
	showCollection()
end

local function act()
	if tab~="Wands" or selected==equipped then return end
	if owned[selected] then
		equipped=selected
	else
		local price=catalog[selected].price
		if coins<price then return end
		coins-=price
		owned[selected]=true
	end
	draw()
end

local function close()
	if not view then return end
	clearHero()
	lastSelection[tab]=selected
	clearThumbnails()
	for _, connection in connections do connection:Disconnect() end
	table.clear(connections)
	View.destroy(view)
	view=nil
	Prompts.Enabled=promptsEnabled
	if controls then controls:Enable() end
	if previousFocus and previousFocus:IsDescendantOf(player.PlayerGui) then GuiService.SelectedObject=previousFocus end
	previousFocus=nil
end

local function open()
	if view then return end
	onOpen()
	tab,selected="Wands",lastSelection.Wands
	previousFocus=GuiService.SelectedObject
	view=View.new(catalog)
	promptsEnabled=Prompts.Enabled
	Prompts.Enabled=false
	if controls then controls:Disable() end
	for i,row in view.rows do
		row.button.Activated:Connect(function()
			if selected~=i then selected=i; showHero(); draw() end
		end)
	end
	showCollection()
	view.wands.Activated:Connect(function() selectTab("Wands") end)
	view.staffs.Activated:Connect(function() selectTab("Staffs") end)
	view.buy.Activated:Connect(act)
	view.close.Activated:Connect(close)
	view.turnLeft.Activated:Connect(function() if hero then hero:rotate(-math.pi/6,0) end end)
	view.turnRight.Activated:Connect(function() if hero then hero:rotate(math.pi/6,0) end end)
	view.drag.InputBegan:Connect(function(input)
		if not dragInput and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) then
			dragInput,lastPoint=input,input.Position
		end
	end)
	table.insert(connections, Input.InputChanged:Connect(function(input)
		if not dragInput or not hero then return end
		local mouse=dragInput.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement
		if not mouse and input~=dragInput then return end
		local delta=input.Position-lastPoint
		lastPoint=input.Position
		local width=math.max(view.drag.AbsoluteSize.X,1)
		hero:rotate(-delta.X*2*math.pi/width,delta.Y/width)
	end))
	table.insert(connections, Input.InputEnded:Connect(function(input)
		if input==dragInput or input.UserInputType==Enum.UserInputType.MouseButton1 then dragInput=nil end
	end))
	table.insert(connections, Input.WindowFocusReleased:Connect(function() dragInput=nil end))
	table.insert(connections, Input.InputBegan:Connect(function(input)
		if input.KeyCode==Enum.KeyCode.ButtonB then close() end
	end))
	table.insert(connections, RunService.RenderStepped:Connect(function()
		if hero then hero:updatePose() end
		if tab=="Staffs" then
			for _, thumb in thumbnails do thumb:updatePose() end
		end
	end))
	if Input:GetLastInputType()==Enum.UserInputType.Gamepad1 then GuiService.SelectedObject=view.rows[selected].button end
end

function Market.isOpen()
	return view~=nil
end

function Market.init(enter)
	onOpen=enter
	task.spawn(function()
		local playerModule=player.PlayerScripts:WaitForChild("PlayerModule",10)
		if playerModule then
			controls=require(playerModule):GetControls()
			if view then controls:Disable() end
		end
	end)
	local warmed = false
	Prompts.PromptShown:Connect(function(prompt)
		if warmed or prompt.Name~="WandMarketPrompt" then return end
		local first = rackModel(1, "Wands")
		if first then
			warmed = true
			task.spawn(function() ContentProvider:PreloadAsync(first.Parent:GetChildren()) end)
		end
	end)
	Prompts.PromptTriggered:Connect(function(prompt)
		if prompt.Name=="WandMarketPrompt" and prompt:FindFirstAncestor("Wand Merchant") then open() end
	end)
	player.CharacterRemoving:Connect(close)
end

return Market
