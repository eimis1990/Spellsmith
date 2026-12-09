-- Full-screen celestial shop. Layout is in design pixels, then fitted inside the device's safe area.
-- The Wands & Staffs shop (MarketController) and the Spells Market (SpellMarketController) are both this view.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Prompts = game:GetService("ProximityPromptService")
local UI = require(script.Parent.UIKit)
local T = UI.Theme
local View = {}

local ink = Color3.fromRGB(28, 22, 53)
local violet = Color3.fromRGB(109, 72, 152)
local gold = Color3.fromRGB(228, 185, 113)
local cream = Color3.fromRGB(255, 238, 210)
local muted = Color3.fromRGB(202, 189, 221)
local left = Enum.TextXAlignment.Left
local center = Enum.TextXAlignment.Center
local right = Enum.TextXAlignment.Right
local unit = UDim2.fromScale

local function frame(parent, name, x, y, w, h, color)
	return UI.new("Frame", {Name = name, Position = unit(x,y), Size = unit(w,h),
		BackgroundColor3 = color or ink, BackgroundTransparency = if color then 0 else 1}, parent)
end

local function label(parent, name, value, x, y, w, h, font, maxSize, color, align)
	local l = UI.label({Name=name, Text=value, Position=unit(x,y), Size=unit(w,h), FontFace=font,
		TextColor3=color, TextScaled=true, TextWrapped=true, TextXAlignment=align or left}, parent, false)
	UI.new("UITextSizeConstraint", {MinTextSize=5, MaxTextSize=maxSize}, l)
	return l
end

local function artButton(parent, name, text, image, font, color, maxSize)
	local b = UI.imageButton(image, {Name=name}, parent, 12)
	local caption = label(b, "Caption", text, .08,.12,.84,.76, font,maxSize,color,center)
	return b, caption
end

local function position(gui, x, y, w, h)
	gui.Position, gui.Size = UDim2.fromOffset(x,y), UDim2.fromOffset(w,h)
end

-- Thin etched orbits and compass points on the same plane, behind the actual 3D model.
local function astrolabe(stage)
	UI.image("glow_round", {Name="CelestialLight", Position=unit(-.17,.08), Size=unit(1.34,.83),
		ImageColor3=Color3.fromRGB(142,94,226), ImageTransparency=.52}, stage)
	local ring = frame(stage, "Astrolabe", .5,.40,.96,.78)
	ring.AnchorPoint = Vector2.new(.5,.5)
	UI.new("UIAspectRatioConstraint", {AspectRatio=1}, ring)
	for _, radius in {.97,.87} do
		local c = frame(ring, "Orbit", (1-radius)/2,(1-radius)/2,radius,radius)
		UI.corner(c, UDim.new(.5,0))
		UI.stroke(c, gold, 1, .65)
	end
	local function constellation(points)
		for index, pt in points do
			local node = frame(ring, "ChartStar", pt.X, pt.Y, .011, .011, gold)
			node.AnchorPoint, node.Rotation = Vector2.new(.5,.5), 45
			node.BackgroundTransparency = .30
			local last = points[index-1]
			if last then
				local delta, mid = pt-last, (pt+last)*.5
				local line = frame(ring, "ChartLine", mid.X,mid.Y,delta.Magnitude,.002, gold)
				line.AnchorPoint = Vector2.new(.5,.5)
				line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
				line.BackgroundTransparency = .64
			end
		end
	end
	constellation({Vector2.new(.11,.47),Vector2.new(.17,.37),Vector2.new(.155,.29),Vector2.new(.24,.23),Vector2.new(.30,.25)})
	constellation({Vector2.new(.69,.67),Vector2.new(.78,.70),Vector2.new(.81,.61),Vector2.new(.89,.56)})
	for _, point in {Vector2.new(.24,.23),Vector2.new(.81,.61)} do
		UI.image("orn_sparkle",{Position=unit(point.X,point.Y),AnchorPoint=Vector2.new(.5,.5),Size=unit(.055,.055)},ring)
	end
	for i = 0, 31 do
		local a = i * 2 * math.pi / 32
		local major = i % 4 == 0
		local p = frame(ring, "Graduation", .5+.465*math.sin(a),.5-.465*math.cos(a),
			if major then .009 else .004, if major then .073 else .024, gold)
		p.AnchorPoint, p.Rotation = Vector2.new(.5,.5), math.deg(a)
		p.BackgroundTransparency = if major then .35 else .65
	end
end

local function backdrop(root)
	UI.gradient(root, Color3.fromRGB(15, 13, 36), Color3.fromRGB(58, 38, 89), 68)
	UI.image("glow_round", {Name="VioletHaze", Position=unit(.04,.04), Size=unit(.86,1.3),
		ImageColor3=Color3.fromRGB(113,64,170), ImageTransparency=.63}, root)
	local rng = Random.new(31)
	for i=1,46 do
		local d = if i%7==0 then 3 else 1.5
		local star = UI.new("Frame", {Name="Star", Position=unit(rng:NextNumber(),rng:NextNumber()), Size=UDim2.fromOffset(d,d),
			BackgroundColor3=if i%3==0 then gold else muted, BackgroundTransparency=rng:NextNumber(.26,.65), Rotation=45}, root)
		star.BorderSizePixel=0
	end
end

-- The shop takes the screen while it is open: no prompts and no walking. View.destroy gives them back, with the
-- gamepad's selection. ponytail: walking stays on where PlayerScripts has no PlayerModule (this Studio keeps it in
-- StarterPlayer, so both shops let the character walk); find the running copy before relying on this.
function View.takeOver(self, player)
	self.focus = GuiService.SelectedObject
	self.prompts = Prompts.Enabled
	Prompts.Enabled = false
	local module = player.PlayerScripts:FindFirstChild("PlayerModule")
	self.controls = module and require(module):GetControls()
	if self.controls then self.controls:Disable() end
end

-- rows: how many items a collection lists; stats: the names of the numbers, top to bottom. opts, all optional (the
-- defaults are the Wands & Staffs shop): title; tabs, the collections' names (view.tabs); picture: a picture of the
-- selected thing instead of the turning 3D model (view.picture, a square for a rune's icon, and view.art, a painting
-- or RuneArt's card), and a description (view.blurb) over numbers that are shown, not compared with the item in hand
-- (view.facts[i] = { row, name, value }; their names change with the tab).
function View.new(rows, stats, opts)
	opts = opts or {}
	local tabs = opts.tabs or { "Wands", "Staffs" }
	local many = #tabs > 2
	local self = {}
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- both shops keep these names: ItemReveal steps them aside by name while a purchase is shown
	self.gui = UI.new("ScreenGui", {Name="WandMarket", DisplayOrder=35, ResetOnSpawn=false,
		ScreenInsets=Enum.ScreenInsets.None, ClipToDeviceSafeArea=false, ZIndexBehavior=Enum.ZIndexBehavior.Sibling}, pg)
	local root = frame(self.gui, "Backdrop", 0,0,1,1, Color3.new(1,1,1))
	root.Active = true
	backdrop(root)
	-- A separate transparent safe-area layer keeps every control clear of the Roblox top bar and notches.
	self.safe = UI.new("ScreenGui", {Name="WandMarketControls", DisplayOrder=36, ResetOnSpawn=false,
		ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets, SafeAreaCompatibility=Enum.SafeAreaCompatibility.None,
		ZIndexBehavior=Enum.ZIndexBehavior.Sibling}, pg)
	local safe = frame(self.safe, "SafeArea", 0,0,1,1)
	local shell = frame(safe, "Shop", .5,.5,1,1)
	shell.AnchorPoint = Vector2.new(.5,.5)
	local scale = UI.new("UIScale", {}, shell)
	local header = frame(shell, "Header", 0,0,1,.1)
	local title = label(header,"Title",opts.title or "Wands & Staffs",0,0,.32,1,T.Title,40,cream)
	UI.image("orn_sparkle", {Position=unit(0,.27),Size=unit(.042,.46),ScaleType=Enum.ScaleType.Fit}, header)
	title.Position=unit(.049,0)
	self.tabs = {}
	for i, name in tabs do
		self.tabs[i] = artButton(header, name, name, if i==1 then "frame_button_gold" else "frame_button_purple", T.Title,
			if i==1 then T.ButtonInk else cream,26)
	end
	local purse = frame(header, "Purse", .79,.17,.13,.66, ink)
	UI.corner(purse,UDim.new(.5,0))
	UI.stroke(purse,gold,1.5,.20)
	local coin = UI.image("icon_coin", {Name="Coin", Position=unit(.045,.08), Size=unit(.27,.84)}, purse)
	UI.new("UIAspectRatioConstraint", {AspectRatio=1}, coin)
	label(purse,"Currency","Coins",.31,.04,.62,.34,T.Regular,12,muted,center)
	self.wallet = label(purse,"Balance","",.30,.38,.64,.56,T.Bold,24,cream,center)
	self.close = UI.imageButton("frame_close",{Name="Close",Position=unit(.95,.12),Size=unit(.05,.76),ScaleType=Enum.ScaleType.Fit},header)
	self.close.ScaleType=Enum.ScaleType.Fit
	local rule = frame(shell,"HeaderRule",0,0,1,.003,gold)
	rule.BackgroundTransparency=.52
	self.list = frame(shell,"Inventory",0,0,.28,.8,Color3.fromRGB(33,25,55))
	UI.corner(self.list,12)
	UI.stroke(self.list,violet,1.6,.15)
	self.rows={}
	local pitch=.975/rows -- .195 for five
	for i=1,rows do
		local row=UI.button({Name="Item"..i, Position=unit(.018,.014+(i-1)*pitch),Size=unit(.964,pitch-.009),
			BackgroundColor3=Color3.fromRGB(94,57,127), ClipsDescendants=true}, self.list)
		UI.corner(row,8)
		if i< rows then
			local line=frame(self.list,"Divider",.055,.004+i*pitch,.89,.002,violet)
			line.BackgroundTransparency=.47
		end
		local mark=frame(row,"Selection",0,.08,.012,.84,T.Gold)
		UI.corner(mark,3)
		local thumbnail=frame(row,"Icon",.019,.06,.22,.88)
		local words=label(row,"Name","",.265,.10,.70,.48,T.Title,25,cream)
		local status=label(row,"Status","",.27,.59,.70,.30,T.Bold,17,muted)
		self.rows[i]={button=row,thumbnail=thumbnail,status=status,mark=mark,words=words}
	end
	self.stage=frame(shell,if opts.picture then "Showcase" else "Turntable",0,0,.3,.76)
	astrolabe(self.stage)
	if opts.picture then
		self.picture=UI.new("ImageLabel",{Name="Picture",AnchorPoint=Vector2.new(.5,.5),Position=unit(.5,.40),Size=unit(.5,.5),
			BackgroundTransparency=1},self.stage)
		UI.new("UIAspectRatioConstraint",{AspectRatio=1},self.picture)
		self.art=UI.new("ImageLabel",{Name="Art",AnchorPoint=Vector2.new(.5,.5),Position=unit(.5,.40),Size=unit(.8,.6),
			BackgroundTransparency=1,ScaleType=Enum.ScaleType.Crop},self.stage)
		UI.new("UIAspectRatioConstraint",{AspectRatio=16/9},self.art)
		UI.corner(self.art,14)
		-- frees the mouse, as the turntable's drag area does in the wand shop
		self.close.Modal=true
	else
		self.preview=frame(self.stage,"Preview",0,0,1,.89)
		self.drag=UI.button({Name="DragToInspect",Size=unit(1,.89),Selectable=false,Modal=true},self.stage)
		self.turnLeft = artButton(self.stage,"TurnLeft","‹","frame_button_purple",T.Title,cream,28)
		self.turnRight = artButton(self.stage,"TurnRight","›","frame_button_purple",T.Title,cream,28)
		self.turnLeft.Position,self.turnLeft.Size=unit(.14,.905),unit(.14,.083)
		self.turnRight.Position,self.turnRight.Size=unit(.72,.905),unit(.14,.083)
		label(self.stage,"Hint","Drag to rotate",.29,.91,.42,.07,T.Regular,18,muted,center)
	end

	self.detail=frame(shell,"ItemDetails",0,0,.33,.8)
	self.tier=label(self.detail,"Tier","",0,.015,1,.058,T.Bold,20,gold)
	self.itemName=label(self.detail,"ItemName","",0,.078,1,.14,T.Title,48,cream)
	local divider=frame(self.detail,"DetailRule",0,.245,1,.003,gold)
	divider.BackgroundTransparency=.36
	if opts.picture then
		-- what the selected thing does, then its numbers, a name and a value a row
		self.blurb=label(self.detail,"Description","",0,.265,1,.15,T.Regular,19,muted)
		self.blurb.TextYAlignment=Enum.TextYAlignment.Top
		local box=frame(self.detail,"Numbers",0,.43,1,.342,ink)
		UI.corner(box,10)
		UI.stroke(box,violet,1.2,.18)
		self.facts={}
		for i,stat in stats do
			local row=frame(box,"Row"..i,0,(i-1)/#stats,1,1/#stats)
			if i>1 then
				local line=frame(row,"Divider",.04,0,.92,.02,violet)
				line.BackgroundTransparency=.60
			end
			self.facts[i]={row=row,name=label(row,"Name",stat,.045,.15,.34,.7,T.Regular,21,cream),
				value=label(row,"Value","",.36,.15,.595,.7,T.Bold,22,cream,right)}
		end
	else
		-- the item in hand against the selected one, a row per number
		local box=frame(self.detail,"Comparison",0,.272,1,.50,ink)
		UI.corner(box,10)
		UI.stroke(box,violet,1.2,.18)
		local rowH=1/(#stats+1)
		label(box,"Stat","Bonus",.045,.02,.42,rowH*.8,T.Bold,16,muted)
		label(box,"Equipped","In hand",.475,.02,.245,rowH*.8,T.Bold,16,muted,center)
		label(box,"Selected","Selected",.73,.02,.245,rowH*.8,T.Bold,16,muted,center)
		self.stats={}
		for i,stat in stats do
			local y=rowH*i
			local line=frame(box,"Divider",.04,y-.012,.92,.005,violet)
			line.BackgroundTransparency=.60
			label(box,"Stat"..i,stat,.045,y+rowH*.08,.43,rowH*.8,T.Regular,21,cream)
			local current=label(box,"Current"..i,"",.475,y+rowH*.08,.245,rowH*.8,T.Bold,22,muted,center)
			local nextValue=label(box,"Candidate"..i,"",.73,y+rowH*.08,.245,rowH*.8,T.Bold,22,cream,center)
			self.stats[i]={current,nextValue}
		end
	end
	self.note=label(self.detail,"Carrying","",0,.782,1,.05,T.Regular,16,muted,center)
	self.buy,self.actionText=artButton(self.detail,"Action","Buy","frame_button_gold",T.Title,T.ButtonInk,32)
	self.buy.Position,self.buy.Size=unit(0,.842),unit(1,.15)

	if RunService:IsStudio() then -- development only; the server refuses these outside Studio
		-- in the header; with a picture, in a row under it, where the wand shop has its turn buttons
		local below=opts.picture
		self.dev=if below then frame(self.stage,"Dev",.03,.91,.94,.07) else frame(header,"Dev",.64,.06,.16,.88)
		local function dev(name,text,i)
			local b=UI.button({Name=name,Position=if below then unit((i-1)*.34,0) else unit(0,(i-1)*.52),
				Size=if below then unit(.32,1) else unit(1,.48)},self.dev)
			label(b,"Text",text,0,0,1,1,T.Regular,13,muted,center)
			return b
		end
		self.devReset=dev("Reset","DEV: reset progress",1)
		self.devCoins=dev("Coins","DEV: +1,000 coins",2)
		if below then self.devUnlock=dev("Unlock","DEV: unlock all",3) end
	end

	-- TextScaled clamps in physical pixels, so scale its cap along with the design canvas.
	local textCaps = {}
	for _, child in shell:GetDescendants() do
		if child:IsA("UITextSizeConstraint") then textCaps[child] = child.MaxTextSize end
	end
	local function layout()
		local sz=safe.AbsoluteSize
		if sz.X<=0 or sz.Y<=0 then return end
		local portrait=sz.X < sz.Y*1.03
		local compact=not portrait and sz.Y<475
		local w,h=1280,655
		if portrait then w,h=490,780 elseif compact then w,h=895,385 end
		shell.Size=UDim2.fromOffset(w,h)
		scale.Scale=math.min(sz.X/w,sz.Y/h)*.96
		for constraint, cap in textCaps do
			constraint.MaxTextSize = math.clamp(math.round(cap * scale.Scale), 8, 100)
		end
		if self.dev then self.dev.Visible=not portrait end
		local hh=if portrait then 72 elseif compact then 41 else 66
		position(header,0,0,w,hh)
		position(rule,0,hh+7,w,1)
		if portrait then
			title.Position,title.Size=unit(.05,0),unit(.52,.46)
			for i,tab in self.tabs do
				tab.Position,tab.Size=unit((i-1)*(if many then .25 else .275),.52),unit(if many then .24 else .26,.48)
			end
			purse.Position,purse.Size=unit(.65,.02),unit(.23,.44)
			self.close.Position,self.close.Size=unit(.91,0),unit(.09,.5)
			position(self.list,0,96,238,350)
			position(self.stage,245,88,245,365)
			position(self.detail,10,470,470,302)
		else
			title.Position,title.Size=unit(.05,0),unit(if many then .22 else .29,1)
			for i,tab in self.tabs do
				tab.Position,tab.Size=if many then unit(.285+(i-1)*.128,.10) else unit(.366+(i-1)*.134,.10),unit(if many then .12 else .125,.80)
			end
			purse.Position,purse.Size=unit(.81,.17),unit(.12,.66)
			self.close.Position,self.close.Size=unit(.95,.12),unit(.05,.76)
			local top=hh+(if compact then 18 else 38)
			local body=h-top-12
			position(self.list,0,top,w*.28,body)
			position(self.stage,w*.287,top-5,w*.355,body+5)
			position(self.detail,w*.665,top,w*.335,body)
		end
	end
	self.resized=safe:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	View.takeOver(self, Players.LocalPlayer) -- last: a view that fails to build must not leave the prompts and walking off
	return self
end

function View.destroy(view)
	view.resized:Disconnect()
	view.safe:Destroy()
	view.gui:Destroy()
	Prompts.Enabled = view.prompts
	if view.controls then view.controls:Enable() end
	if view.focus and view.focus:IsDescendantOf(Players.LocalPlayer.PlayerGui) then GuiService.SelectedObject = view.focus end
end

return View
