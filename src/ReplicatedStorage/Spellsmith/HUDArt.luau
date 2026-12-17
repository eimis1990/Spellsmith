-- Gameplay HUD sprite rectangles from tools/ui_art/build_hud.py.
local pages = { [0] = "rbxassetid://114600746628270", [1] = "rbxassetid://99443103444719" }
local sprites = {
	HPEmpty = { 1, 2, 519, 510, 72 },
	HPFull = { 1, 2, 595, 510, 72 },
	MPEmpty = { 1, 2, 671, 480, 67 },
	MPFull = { 1, 486, 671, 480, 67 },
	Quests = { 1, 625, 422, 88, 91 },
	Runes = { 1, 717, 422, 88, 88 },
	Spellbook = { 1, 809, 422, 92, 83 },
	XPEmpty = { 1, 66, 742, 380, 36 },
	XPFull = { 1, 450, 742, 380, 36 },
	cast = { 1, 306, 225, 160, 159 },
	compass = { 0, 2, 2, 325, 378 },
	dash = { 1, 586, 2, 200, 200 },
	heart = { 1, 2, 742, 60, 55 },
	mana = { 1, 905, 422, 40, 75 },
	menu = { 1, 470, 225, 145, 147 },
	nameplate = { 1, 306, 422, 315, 92 },
	parchment = { 1, 2, 225, 300, 193 },
	plus = { 1, 516, 595, 68, 68 },
	portrait = { 0, 331, 2, 230, 284 },
	scroll = { 1, 2, 2, 580, 219 },
	selected = { 1, 619, 225, 142, 141 },
	staff = { 0, 2, 384, 680, 242 },
	wallet = { 1, 2, 422, 300, 93 },
	wand = { 0, 2, 630, 520, 241 },
}

local Art = {
	minimap = "rbxassetid://100954490597398",
	minimapLobby = "rbxassetid://133675763183929", -- baked 2026-12-15 (the new lobby and the tower's first arena, again after its walls of brown blocks and grass) by tools/ui_art/bake_hud_map.py --region -256 -112 240 224
	minimapMission1 = "rbxassetid://106474689442330",
	minimapMission1B = "rbxassetid://88874377712854",
	minimapMission2 = "rbxassetid://129380227845992", -- baked 2026-12-13 (the rebuilt map) by tools/ui_art/bake_hud_map.py --region 5680 -3440 6320 -2640, cut to 819 x 1024
	minimapMission3 = "rbxassetid://140624127161566", -- baked 2026-12-13 by tools/ui_art/bake_hud_map.py --region 8640 -3336 9360 -2584, cut to 980 x 1024
	minimapMission4 = "rbxassetid://116538039749830", -- baked 2026-12-17 by tools/ui_art/bake_hud_map.py --region 11576 -3368 12424 -2576, 1,696 x 1,584 cut to 1,024 x 956
	minimapArena = "rbxassetid://87096739898493", -- baked 2026-12-13 (the reworked cover) by tools/ui_art/bake_hud_map.py --region -3256 -256 -2744 256, the ring wall (radius 130) drawn on in lilac with Pillow
	keyEngraved = "rbxassetid://131730554470722",
	keyGolden = "rbxassetid://134119527423470",
	missionCompletePanel = "rbxassetid://109152918947285",
	missionCompleteButton = "rbxassetid://134940403967439",
	-- the goals panel's parchment (tools/ui_art/gen_ui.py goals, 1024 x 654), nine-sliced at goalsSlice: also the
	-- mission's and the Battle Arena's name bar (PlaceBar.luau)
	goalsPanel = "rbxassetid://92902771586561",
	goalsSlice = Rect.new(160, 160, 864, 494),
}
function Art.set(image, name)
	local rect = sprites[name]
	image.Image = pages[rect[1]]
	image.ImageRectOffset = Vector2.new(rect[2], rect[3])
	image.ImageRectSize = Vector2.new(rect[4], rect[5])
	image.ScaleType = Enum.ScaleType.Stretch
end
return Art
