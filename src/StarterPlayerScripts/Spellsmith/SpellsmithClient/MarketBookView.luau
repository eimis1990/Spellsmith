-- Positions are measured in the owner's 2720 x 1530 reference. Text and controls stay live.
-- The Spells Market (SpellMarketController) and, since 2026-12-11, the Wands & Staffs shop (MarketController) are this
-- view; the Spellbook (SpellbookController) borrows its tabs. Book.new(count, tabs, opts): opts.cards gives taller item
-- cards, opts.turntable the astrolabe's star disc, pedestal and turning model, opts.compare (stat names) an
-- "In hand / Selected" table in place of the facts (the owner's Wands & Staffs mock-up of 2026-12-11).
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

local SPINE = 1360 -- the book's middle, and the astrolabe's

local function words(parent, name, value, x,y,w,h, size, align, color, font)
	local gui = make("TextLabel", parent, name, x,y,w,h)
	gui.Text, gui.TextColor3, gui.Font = value, color or ink, font or serif
	gui.TextSize, gui.TextWrapped, gui.TextXAlignment = size, true, align or left
	return gui
end

-- The tabs hang from a leather band along the book's top edge (since 2026-12-11; until then from a thin rail whose
-- sprite carried a piece of a gold tab at its end). Centred on the spine, or on `middle` (four tabs: between the
-- title and the purse); the band is nine-sliced to any length.
function Book.tabStrip(header, names, width, pitch, middle)
	local span = width + pitch * (#names - 1)
	local x0 = (middle or SPINE) - span / 2
	local band = make("ImageLabel", header, "TabBand", x0 - 58, 166, span + 116, 108)
	Book.skin(band, "band")
	band.ScaleType, band.SliceCenter, band.SliceScale = Enum.ScaleType.Slice, Rect.new(64, 28, 960, 72), 1.08
	local tabs = {}
	for i, name in names do
		local tab = make("ImageButton", header, name, x0 + (i - 1) * pitch, 150, width, 148)
		Book.skin(tab, "tab")
		local caption = words(tab, "Caption", name, 5, 10, width - 10, 84, 42, center, gold)
		caption.FontFace = UI.Theme.Title
		tabs[i] = tab
	end
	return tabs, band, x0
end

-- The selected tab is gold and hangs over the page's top edge; the others are purple and end at it.
-- Where the title lettering goes (the Spells Market's, Wands & Staffs', the Spellbook's). On a phone in landscape (since
-- 2026-12-12) Roblox's buttons cover the book's top left corner, so the lettering stands on its side in the margin left of
-- the book, reading upwards, centred on the pages' height, shrunk to the margin when that is narrower than the lettering
-- is tall. `w` x `h` is its size and (x, y) its place elsewhere, in the header's 2720 x 1530 units; `width` the screen's
-- width and `scale` the book's.
local BOOK_LEFT, PAGES_TOP, PAGES_HEIGHT = 138, 262, 1212 -- the left page's edge and the pages' height
function Book.placeTitle(lettering, w, h, x, y, width, scale, side)
	if not side then
		lettering.Rotation, lettering.AnchorPoint = 0, Vector2.zero
		place(lettering, x, y, w, h)
		return
	end
	local margin = BOOK_LEFT + math.max(0, (width / scale - 2720) / 2) -- the book's margin and the screen beyond the shell
	local room = margin - 24 -- clear of the page's edge and the screen's
	local k = math.min(1, room / h)
	lettering.Rotation, lettering.AnchorPoint = -90, Vector2.new(0.5, 0.5)
	lettering.Size = UDim2.fromOffset(w * k, h * k)
	lettering.Position = UDim2.fromOffset(BOOK_LEFT - 12 - room / 2, PAGES_TOP + PAGES_HEIGHT / 2)
end

function Book.paintTabs(tabs, active, width)
	for i, tab in tabs do
		local on = i == active
		Book.skin(tab, if on then "selectedTab" else "tab")
		if not on then
			local r = tab.ImageRectSize
			tab.ImageRectSize = Vector2.new(r.X, math.floor(r.Y * 0.74))
		end
		tab.Size = UDim2.fromOffset(width, if on then 150 else 112)
		tab.ZIndex = if on then 3 else 2
		tab.Caption.TextColor3 = if on then UI.Theme.ButtonInk else UI.Theme.Text
	end
end

function Book.new(count, tabs, opts)
	opts = opts or {}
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
	local title = words(header,"Title",opts.title or "Spells Market",294,72,525,180,66)
	title.TextTransparency = 1 -- illustrated lettering supplies the visible title
	local lettering = sprite(header,"Lettering",opts.lettering or "title",282,64,551,201)
	if opts.lettering == "titleWands" then
		lettering.Size = UDim2.fromOffset(578, 201) -- its own shape, 768 x 267
	end
	local rail, tabX
	local tabW, tabPitch = if #tabs > 2 then 246 else 260, if #tabs > 2 then 258 else 276
	self.tabW = tabW
	self.tabs, rail, tabX = Book.tabStrip(header, tabs, tabW, tabPitch, if #tabs > 2 then 1428 else nil)
	Book.paintTabs(self.tabs, 1, tabW)
	local purse = sprite(header,"Purse","wallet",2016,118,298,93)
	self.wallet = words(purse,"Balance","",72,22,126,50,42,right)
	-- the purse's "+" opens the Coin Shop (since 2026-12-12; until then a hint about earning coins): the controllers
	-- connect self.coinInfo
	local plus = make("TextButton",purse,"CoinInfo",209,10,78,73)
	plus.Text = ""
	self.coinInfo = plus
	self.close = sprite(header,"Close","close",2347,109,107,109,true)
	self.close.Modal = true

	self.list = make("ScrollingFrame",shell,"Inventory",311,367,572,959)
	local cards = opts.cards -- taller cards with a picture box (the wand shop)
	local CARD_PITCH = 176
	self.list.CanvasSize = UDim2.fromOffset(0, count*(if cards then CARD_PITCH else 96))
	self.list.ScrollingDirection = Enum.ScrollingDirection.Y
	self.list.ScrollBarThickness, self.list.ScrollBarImageColor3 = 6, Color3.fromRGB(188,151,90)
	self.rows = {}
	for i=1,count do
		if cards then
			-- the card's icon box is 30..136 of its 768 x 167 image: 76 px square at this size
			local row = sprite(self.list,"Item"..i,"card",0,(i-1)*CARD_PITCH+8,550,120,true)
			local thumbnail = make("Frame",row,"Icon",22,22,76,76)
			local name = words(row,"Name","",118,14,410,52,40,left,ink)
			name.FontFace = UI.Theme.Title
			self.rows[i]={button=row,thumbnail=thumbnail,words=name,
				status=words(row,"Status","",118,64,300,40,30,left,ink)}
		else
			local row = sprite(self.list,"Item"..i,"normal",0,(i-1)*96,550,92,true)
			local thumbnail = make("Frame",row,"Icon",12,8,119,76)
			local seal = sprite(row,"Seal","seal",451,0,91,92)
			local req = words(seal,"Required","",11,12,69,69,25,center,gold)
			self.rows[i]={button=row,thumbnail=thumbnail,seal=seal,required=req,
				words=words(row,"Name","",146,4,392,46,34),
				status=words(row,"Status","",146,48,300,35,34)}
		end
	end
	local listScale = UI.new("UIScale",{},self.list)
	local stageAt, stageSize
	if opts.turntable then
		-- The astrolabe as a turntable: a star chart in a new ring laid over the page's (its band covers the page's
		-- ring and the picture frame's corners), a pedestal, the model turning in a viewport, arrows and a hint.
		local S, C = 1012, 506 -- the ring's size; its hole is 296 across at this size
		stageAt, stageSize = Vector2.new(SPINE - C, 800 - C), Vector2.new(S, S)
		self.stage = make("Frame",shell,"Turntable",stageAt.X,stageAt.Y,S,S)
		sprite(self.stage,"Disc","disc",C-312,C-312,624,624)
		sprite(self.stage,"Ring","ring",0,0,S,S)
		sprite(self.stage,"Pedestal","pedestal",C-220,C+168,440,225)
		self.preview = make("Frame",self.stage,"Preview",C-300,C-330,600,580)
		self.drag = make("TextButton",self.stage,"DragToInspect",C-300,C-330,600,620)
		self.drag:SetAttribute("Silent", true) -- a drag that turns the model, not a press (ButtonSounds)
		self.drag.Text, self.drag.Modal, self.drag.Selectable = "", true, false
		self.turnLeft = sprite(self.stage,"TurnLeft","arrowLeft",C-300,C+430,84,84,true)
		self.turnRight = sprite(self.stage,"TurnRight","arrowRight",C+216,C+430,84,84,true)
		local hint = words(self.stage,"Hint","Drag to rotate",C-180,C+506,360,48,30,center,ink) -- under the ring's spike
		hint.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic)
	else
		stageAt, stageSize = Vector2.new(1046,617), Vector2.new(627,371)
		self.stage = make("Frame",shell,"Showcase",1046,617,627,371)
		self.art = make("ImageLabel",self.stage,"Art",0,0,627,371)
		self.art.ScaleType = Enum.ScaleType.Crop
		self.picture = make("ImageLabel",self.stage,"Picture",150,22,327,327)
		self.picture.ScaleType = Enum.ScaleType.Fit
	end
	local stageScale = UI.new("UIScale",{},self.stage)
	local detailX = if opts.turntable then 1880 else 1816 -- clear of the turntable ring's spike
	self.detail = make("Frame",shell,"ItemDetails",detailX,348,602,1012)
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
	if opts.compare then
		-- the selected item against the one in hand: a column each, one row per number
		self.blurb.Visible = false
		local box = sprite(detail,"Comparison","stats",0,232,602,500)
		-- inside the frame's corner pieces: 52 to 448 of its 500
		local head = make("Frame",box,"Heading",52,48,498,48)
		local muted = Color3.fromRGB(110, 78, 50)
		words(head,"Bonus","Bonus",6,0,200,48,28,left,muted)
		words(head,"InHand","In hand",196,0,150,48,28,right,muted)
		words(head,"Selected","Selected",346,0,150,48,28,right,muted)
		self.stats={}
		for i,name in opts.compare do
			local row = make("Frame",box,"Row"..i,52,98+(i-1)*68,498,66)
			local rule=make("Frame",row,"Rule",0,0,498,2)
			rule.BackgroundColor3,rule.BackgroundTransparency=ink,.73
			words(row,"Name",name,6,2,220,64,34,left,ink)
			self.stats[i]={words(row,"Current","",196,2,150,64,34,right,ink),words(row,"Next","",346,2,150,64,34,right,ink)}
		end
	else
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
	end
	self.note=words(detail,"Note","",if opts.compare then 0 else 8,if opts.compare then 742 else 756,if opts.compare then 602 else 586,if opts.compare then 64 else 55,if opts.compare then 25 else 26,center)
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
		local lw = if opts.lettering == "titleWands" then 578 else 551
		if portrait then
			Book.placeTitle(lettering, lw, 201, 25, -40, size.X, scale.Scale, false)
		else
			Book.placeTitle(lettering, lw, 201, 282, 64, size.X, scale.Scale, UI.phone())
		end
		purse.Position = if portrait then UDim2.fromOffset(894,15) else UDim2.fromOffset(2016,118)
		self.close.Position = if portrait then UDim2.fromOffset(1240,7) else UDim2.fromOffset(2347,109)
		rail.Visible = not portrait
		for i,tab in self.tabs do
			tab.Position = if portrait then UDim2.fromOffset(14+(i-1)*350,170) else UDim2.fromOffset(tabX+(i-1)*tabPitch,150)
		end
		place(mobilePage,6,249,708,1300)
		listScale.Scale = if portrait then .62 else 1
		place(self.list,if portrait then 28 else 311,if portrait then 292 else 367,572,if portrait then 596 else 959)
		if not cards then
			local compact = not portrait and size.Y < 510
			local pitch = if compact then 140 else 96
			self.list.CanvasSize = UDim2.fromOffset(0,count*pitch)
			for i,row in self.rows do
				place(row.button,0,(i-1)*pitch,550,pitch-4)
				row.thumbnail.Position=UDim2.fromOffset(12,if compact then 26 else 8)
				row.status.Position=UDim2.fromOffset(146,if compact then 74 else 48)
				row.words.Position=UDim2.fromOffset(146,if compact then 20 else 4)
			end
		end
		-- portrait: the stage beside the list, 300 wide
		stageScale.Scale = if portrait then 300 / stageSize.X else 1
		self.stage.Position=if portrait then UDim2.fromOffset(396,if opts.turntable then 300 else 371) else UDim2.fromOffset(stageAt.X,stageAt.Y)
		self.detail.Position=if portrait then UDim2.fromOffset(74,688) else UDim2.fromOffset(detailX,348)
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
