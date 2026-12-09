-- Positions are measured in the owner's 2720 x 1530 reference. Text and controls stay live.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UI = require(script.Parent.UIKit)
local Market = require(script.Parent.MarketView)
local Art = require(script.Parent.MarketBookArt)
local Book = { destroy = Market.destroy }
local ink = Color3.fromRGB(57, 34, 20)
local gold = Color3.fromRGB(255, 232, 179)
local serif = Enum.Font.Garamond
local left, right, center = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

local function place(gui, x, y, w, h)
	gui.Position, gui.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	return gui
end

local function make(class, parent, name, x, y, w, h)
	local gui = UI.new(class, { Name = name, BackgroundTransparency = 1 }, parent)
	return place(gui, x, y, w, h)
end

function Book.skin(gui, key)
	local rect = Art.rects[key]
	gui.Image = Art.images[rect and rect[1] or key]
	gui.ImageRectOffset = if rect then Vector2.new(rect[2], rect[3]) else Vector2.zero
	gui.ImageRectSize = if rect then Vector2.new(rect[4], rect[5]) else Vector2.zero
end

local function sprite(parent, name, key, x, y, w, h, clickable)
	local gui = make(if clickable then "ImageButton" else "ImageLabel", parent, name, x,y,w,h)
	Book.skin(gui, key)
	return gui
end

local function words(parent, name, value, x,y,w,h, size, align, color, font)
	local gui = make("TextLabel", parent, name, x,y,w,h)
	gui.Text, gui.TextColor3, gui.Font = value, color or ink, font or serif
	gui.TextSize, gui.TextWrapped, gui.TextXAlignment = size, true, align or left
	return gui
end

function Book.new(count, tabs)
	local self = {}
	local player = Players.LocalPlayer
	local pg = player:WaitForChild("PlayerGui")
	self.gui = UI.new("ScreenGui", {Name="WandMarket", DisplayOrder=35, ResetOnSpawn=false,
		ScreenInsets=Enum.ScreenInsets.None, ClipToDeviceSafeArea=false}, pg)
	local scene = sprite(self.gui, "Library", "library", 0,0,1,1)
	scene.Size, scene.ScaleType, scene.Active = UDim2.fromScale(1,1), Enum.ScaleType.Crop, true
	self.safe = UI.new("ScreenGui", {Name="WandMarketControls", DisplayOrder=36, ResetOnSpawn=false,
		ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets, ZIndexBehavior=Enum.ZIndexBehavior.Sibling}, pg)
	local safe = make("Frame", self.safe, "SafeArea", 0,0,1,1)
	safe.Size = UDim2.fromScale(1,1)
	local shell = make("Frame", safe, "Shop", 0,0,2720,1530)
	shell.AnchorPoint, shell.Position = Vector2.new(.5,.5), UDim2.fromScale(.5,.5)
	local scale = UI.new("UIScale", {}, shell)
	local spread = make("Frame",shell,"Book",0,0,2720,1530)
	sprite(spread,"LeftPage","bookLeft",138,262,1268,1212)
	sprite(spread,"RightPage","bookRight",1406,262,1268,1212)
	local mobilePage = sprite(shell,"Parchment","stats",0,0,1,1)
	local header = make("Frame",shell,"Header",0,0,2720,270)
	local headerScale = UI.new("UIScale",{},header)
	local title = words(header,"Title","Spells Market",294,72,525,180,66)
	title.TextTransparency = 1 -- illustrated lettering supplies the visible title
	local lettering = sprite(header,"Lettering","title",282,64,551,201)
	local rail = sprite(header,"TabRail","rail",845,207,1184,47)
	self.tabs = {}
	for i,name in tabs do
		local tab = sprite(header,name,"tab",894+(i-1)*276,113,260,143,true)
		words(tab,"Caption",name,5,8,250,86,42,center,gold).FontFace = UI.Theme.Title
		self.tabs[i] = tab
	end
	local purse = sprite(header,"Purse","wallet",2016,118,298,93)
	words(purse,"Label","Coins",80,9,119,30,26,right)
	self.wallet = words(purse,"Balance","",67,34,132,48,38,right)
	local plus = make("TextButton",purse,"CoinInfo",209,10,78,73)
	plus.Text = ""
	local hint = words(header,"CoinHint","Earn coins from enemies and mission clears.",1858,216,520,50,24,center,gold)
	hint.BackgroundColor3, hint.BackgroundTransparency, hint.Visible = UI.Theme.Panel,.08,false
	plus.Activated:Connect(function() hint.Visible = not hint.Visible end)
	self.close = sprite(header,"Close","close",2347,109,107,109,true)
	self.close.Modal = true

	self.list = make("ScrollingFrame",shell,"Inventory",311,367,572,959)
	self.list.CanvasSize = UDim2.fromOffset(0, count*96)
	self.list.ScrollingDirection = Enum.ScrollingDirection.Y
	self.list.ScrollBarThickness, self.list.ScrollBarImageColor3 = 6, Color3.fromRGB(188,151,90)
	self.rows = {}
	for i=1,count do
		local row = sprite(self.list,"Item"..i,"normal",0,(i-1)*96,550,92,true)
		local thumbnail = make("Frame",row,"Icon",12,8,119,76)
		local seal = sprite(row,"Seal","seal",451,0,91,92)
		local req = words(seal,"Required","",11,12,69,69,25,center,gold)
		self.rows[i]={button=row,thumbnail=thumbnail,seal=seal,required=req,
			words=words(row,"Name","",146,4,392,46,34),
			status=words(row,"Status","",146,48,300,35,34)}
	end
	local listScale = UI.new("UIScale",{},self.list)
	self.stage = make("Frame",shell,"Showcase",1046,617,627,371)
	local stageScale = UI.new("UIScale",{},self.stage)
	self.art = make("ImageLabel",self.stage,"Art",0,0,627,371)
	self.art.ScaleType = Enum.ScaleType.Crop
	self.picture = make("ImageLabel",self.stage,"Picture",150,22,327,327)
	self.picture.ScaleType = Enum.ScaleType.Fit
	self.detail = make("Frame",shell,"ItemDetails",1816,348,602,1012)
	local detail = self.detail
	local detailScale = UI.new("UIScale",{},detail)
	self.tier = words(detail,"Tier","",10,0,586,65,43)
	UI.image("orn_sparkle",{Name="TierStar",Position=UDim2.fromOffset(229,15),Size=UDim2.fromOffset(37,36),ScaleType=Enum.ScaleType.Fit},detail)
	self.itemName = words(detail,"ItemName","",10,64,588,114,80,left,ink,Enum.Font.GrenzeGotisch)
	self.itemName.TextTransparency = 1
	self.capital = sprite(detail,"Initial","stats",9,66,100,104)
	self.initial = words(self.capital,"Letter","",4,-6,92,112,96,center,ink,Enum.Font.GrenzeGotisch)
	self.remainder = words(detail,"NameAfterInitial","",110,54,480,124,90,left,ink,Enum.Font.GrenzeGotisch)
	sprite(detail,"Divider","flourish",10,174,530,43)
	self.blurb = words(detail,"Description","",10,228,580,132,43)
	self.blurb.TextYAlignment=Enum.TextYAlignment.Top
	local stats = sprite(detail,"Numbers","stats",0,371,602,390)
	self.facts={}
	for i=1,4 do
		local row = make("Frame",stats,"Row"..i,42,26+(i-1)*80,518,77)
		local icon=sprite(row,"Symbol","Runes",4,12,46,52)
		self.facts[i]={row=row,icon=icon,name=words(row,"Name","",65,0,152,77,39),
			value=words(row,"Value","",213,0,304,77,32,right)}
		if i<4 then
			local rule=make("Frame",row,"Rule",0,76,518,2)
			rule.BackgroundColor3,rule.BackgroundTransparency=ink,.73
		end
	end
	self.note=words(detail,"Note","",8,756,586,55,26,center)
	self.buy=sprite(detail,"Action","buy",-4,807,611,160,true)
	self.actionText=words(self.buy,"Caption","",44,16,522,126,37,center,gold)
	self.latch=sprite(detail,"Latch","lock",267,911,66,100)
	if RunService:IsStudio() then
		self.dev=make("Frame",shell,"Dev",963,1468,795,56)
		for i,entry in {{"devReset","DEV: reset progress"},{"devCoins","DEV: +1,000 coins"},{"devUnlock","DEV: unlock all"}} do
			local b=make("TextButton",self.dev,entry[1],(i-1)*265,0,265,54)
			b.Text,b.Font,b.TextSize,b.TextColor3=entry[2],serif,32,gold
			self[entry[1]]=b
		end
	end
	local function layout()
		local size=safe.AbsoluteSize
		local portrait=size.X < size.Y
		spread.Visible, mobilePage.Visible = not portrait, portrait
		local w,h = if portrait then 720 else 2720, if portrait then 1570 else 1530
		shell.Size,scale.Scale = UDim2.fromOffset(w,h),math.min(size.X/w,size.Y/h)
		headerScale.Scale = if portrait then .51 else 1
		header.Position = if portrait then UDim2.fromOffset(8,78) else UDim2.fromOffset(0,0)
		lettering.Position = if portrait then UDim2.fromOffset(25,-40) else UDim2.fromOffset(282,64)
		purse.Position = if portrait then UDim2.fromOffset(894,15) else UDim2.fromOffset(2016,118)
		self.close.Position = if portrait then UDim2.fromOffset(1240,7) else UDim2.fromOffset(2347,109)
		hint.Position = if portrait then UDim2.fromOffset(770,107) else UDim2.fromOffset(1858,216)
		rail.Visible = not portrait
		for i,tab in self.tabs do
			tab.Position = if portrait then UDim2.fromOffset(14+(i-1)*350,170) else UDim2.fromOffset(894+(i-1)*276,113)
		end
		place(mobilePage,6,249,708,1300)
		listScale.Scale = if portrait then .62 else 1
		place(self.list,if portrait then 28 else 311,if portrait then 292 else 367,572,if portrait then 596 else 959)
		local compact = not portrait and size.Y < 510
		local pitch = if compact then 140 else 96
		self.list.CanvasSize = UDim2.fromOffset(0,count*pitch)
		for i,row in self.rows do
			place(row.button,0,(i-1)*pitch,550,pitch-4)
			row.thumbnail.Position=UDim2.fromOffset(12,if compact then 26 else 8)
			row.status.Position=UDim2.fromOffset(146,if compact then 74 else 48)
			row.words.Position=UDim2.fromOffset(146,if compact then 20 else 4)
		end
		stageScale.Scale = if portrait then .47 else 1
		self.stage.Position=if portrait then UDim2.fromOffset(396,371) else UDim2.fromOffset(1046,617)
		self.detail.Position=if portrait then UDim2.fromOffset(74,688) else UDim2.fromOffset(1816,348)
		detailScale.Scale=if portrait then .91 else 1
		if self.dev then
			self.dev.Visible = not portrait
		end
	end
	self.resized=safe:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	Market.takeOver(self, player)
	return self
end
return Book
