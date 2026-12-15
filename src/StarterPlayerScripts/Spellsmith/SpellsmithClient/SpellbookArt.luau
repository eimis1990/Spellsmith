-- Sprite rectangles produced by tools/ui_art/build_spellbook.py (wiki/concepts/gui-art.md).
-- Shares common library backdrop, tabs, rows, wallet, seals and stat icons with MarketBookArt
-- so the Spellbook and Spells Market look like twin volumes from the same wizard's library.
local ContentProvider = game:GetService("ContentProvider")
local MarketArt = require(script.Parent.MarketBookArt)

local Art = {
	images = {
		atlas0 = "rbxassetid://93916170569224",
		bookLeft = "rbxassetid://77810698137744",
		bookRight = "rbxassetid://135137209855586",
		library = MarketArt.images.library,
	},
	rects = {
		previewFrame = { "atlas0", 6, 6, 560, 357 },
		title = { "atlas0", 6, 369, 520, 234 },
		formulaMedallion = { "atlas0", 532, 369, 196, 196 },
		slotActive = { "atlas0", 734, 369, 180, 180 },
		runeTile = { "atlas0", 6, 609, 160, 160 },
		runeTileGold = { "atlas0", 172, 609, 160, 160 },
		btnGold = { "atlas0", 338, 609, 460, 109 },
		btnPurple = { "atlas0", 6, 775, 460, 109 },
	},
}

-- Applies either a Spellbook sprite or a shared MarketBook sprite to an ImageLabel / ImageButton.
function Art.skin(gui, key)
	local rect = Art.rects[key]
	if rect then
		gui.Image = Art.images[rect[1]]
		gui.ImageRectOffset = Vector2.new(rect[2], rect[3])
		gui.ImageRectSize = Vector2.new(rect[4], rect[5])
		return
	end
	if Art.images[key] then
		gui.Image = Art.images[key]
		gui.ImageRectOffset = Vector2.zero
		gui.ImageRectSize = Vector2.zero
		return
	end
	local mRect = MarketArt.rects[key]
	gui.Image = MarketArt.images[mRect and mRect[1] or key]
	gui.ImageRectOffset = if mRect then Vector2.new(mRect[2], mRect[3]) else Vector2.zero
	gui.ImageRectSize = if mRect then Vector2.new(mRect[4], mRect[5]) else Vector2.zero
end

function Art.preload()
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, {
			Art.images.atlas0,
			Art.images.bookLeft,
			Art.images.bookRight,
			Art.images.library,
			MarketArt.images.atlas0,
			MarketArt.images.atlas1,
		})
	end)
end

return Art
