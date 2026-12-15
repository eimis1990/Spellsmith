-- The Cape Hall (wiki/entities/lobby.md, wiki/entities/wizard-capes.md, since 2026-12-14): the lobby's east wing, built
-- from the box kit's hall pieces (assets/kit/kit.py). Required (as a clone, as Studio caches modules) by
-- studio/build_map.luau, which builds the whole lobby, and by studio/lobby_cape_hall.luau, which added the hall to the
-- live place once. The wing's walls, ground tiles, trees and invisible walls are the map script's; this builds what
-- stands in it:
--   * the arch at the entrance in the lobby's east wall, "Hall of Capes", its front to the spawn
--   * twenty stands in two rows of ten facing each other across the aisle: tiers I to X along the north row, XI to XX
--     along the south row, tier I and XI by the entrance; each stand's top plate is Stand_<cape id> (CapeService floats
--     the cape over it), its name plate the cape's name; the fancy stands (crystals) for XI to XX
--   * a purple carpet down the aisle to the Rebirth Altar at the far end (its AltarCore takes the prompt)
--   * the two leaderboards (in Map.Lobby.Leaderboards, not the hall's model): either side of the walk from the spawn to
--     the bridge, facing the spawn, where everyone passes (LeaderboardService draws on their Screen)
--   * the shop's displays in the entrance plaza: the five game passes on the north side, the bundles and potions on the
--     south side (ShopDisplays.luau floats each item's picture over its plinth; its prompt opens the Shop there)
local CapeHall = {}

-- The wing (x, z in studs; -Z is north): its box, the aisle's line, the stands' rows and steps.
CapeHall.X0, CapeHall.Z0, CapeHall.X1, CapeHall.Z1 = 64, 32, 192, 96
CapeHall.AISLE_Z = 64 -- the aisle's centre line, the spawn's z: the spawn looks straight down it to the altar
CapeHall.ENTRY_Z0, CapeHall.ENTRY_Z1 = 48, 80 -- the opening in the lobby's east wall, between the arch's piers
CapeHall.ROW = 13 -- the rows' distance from the aisle's line (the stands at z 51 and 77)
CapeHall.FIRST_X, CapeHall.STEP = 98, 8 -- the first stand's x, and the step between stands along a row
CapeHall.ALTAR_X = 180

-- yaw (degrees) that turns a box-kit piece's front (-Z) towards (tx, tz)
local function frontYaw(x, z, tx, tz)
	return math.deg(math.atan2(-(tx - x), -(tz - z)))
end
CapeHall.frontYaw = frontYaw

local function at(x, z, yaw, y)
	return CFrame.new(x, y or 0, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end

-- The stand of the cape at tier n (1 to 20): its position and yaw.
function CapeHall.standAt(n)
	local north = n <= 10
	local i = (n - 1) % 10
	local x = CapeHall.FIRST_X + i * CapeHall.STEP
	local z = CapeHall.AISLE_Z + (if north then -CapeHall.ROW else CapeHall.ROW)
	return x, z, frontYaw(x, z, x, CapeHall.AISLE_Z)
end

-- The shop's displays in the entrance plaza: { tab, item, x, z } (the passes north of the carpet, the bundles and
-- potions south of it), each turned to the carpet's middle.
CapeHall.DISPLAYS = {
	{ "Passes", "VIP", 70, 43 }, { "Passes", "Coins2x", 76.5, 40.5 }, { "Passes", "XP2x", 83, 39.5 },
	{ "Passes", "Holster", 89.5, 40.5 }, { "Passes", "SkyWalker", 94.5, 44 },
	{ "Featured", "Starter", 71, 85 }, { "Featured", "Hero", 78, 88 }, { "Featured", "Legend", 85, 88.5 },
	{ "Potions", "Coins30", 91.5, 87.5 }, { "Potions", "XP30", 95.5, 83 }, { "Potions", "Mega", 91, 80 },
}
-- the leaderboards: { board, x, z }, on the lawn across the stream, either side of the walk from the bridge, facing the
-- spawn (south); at 0.8 size. Placed so the spawn's view of the gate (the line through x 10 there) and of both markets
-- (x -28 and 39) stays clear. (Outside the hall's entrance, then by the bridge's south end, both on 2026-12-14: the
-- first behind the willow's and the maple's leaves, the second in front of the gate.)
CapeHall.BOARDS = { { "Power", -16, 8 }, { "Rebirths", 20, 8 } }
CapeHall.BOARD_SCALE = 0.8

-- The two leaderboards into a Folder "Leaderboards" under `parent` (Map.Lobby), replacing one there.
function CapeHall.buildBoards(Kit, parent)
	local old = parent:FindFirstChild("Leaderboards")
	if old then
		old:Destroy()
	end
	local boards = Instance.new("Folder")
	boards.Name = "Leaderboards"
	for _, b in CapeHall.BOARDS do
		local m = Kit.build("leaderboard", at(b[2], b[3], frontYaw(b[2], b[3], b[2], b[3] + 10)), { scale = CapeHall.BOARD_SCALE })
		m.Name = b[1]
		m.Parent = boards
	end
	boards.Parent = parent
	return boards
end

-- Builds the hall's pieces into a Model "CapeHall" under `parent` (Map.Lobby). Kit: a clone of the Kit module; capes:
-- Config.Capes. put(model) is the caller's way of placing a piece (it counts and yields); it returns the model.
function CapeHall.build(Kit, capes, parent)
	local hall = Instance.new("Model")
	hall.Name = "CapeHall"
	local function piece(name, cf, opts)
		local m = Kit.build(name, cf, opts)
		m.Parent = hall
		return m
	end
	-- the arch: its front (-Z) to the spawn, west
	piece("hall_arch", at(CapeHall.X0, CapeHall.AISLE_Z, frontYaw(CapeHall.X0, CapeHall.AISLE_Z, 0, CapeHall.AISLE_Z))).Name = "Arch"
	-- the stands
	for n, cape in ipairs(capes) do
		local x, z, yaw = CapeHall.standAt(n)
		local stand = piece(if n > 10 then "hall_stand_fancy" else "hall_stand", at(x, z, yaw), { text = cape.tier .. "  " .. cape.name })
		stand.Name = "Stand" .. n
		local top = stand:FindFirstChild("Stand", true)
		if top then
			top.Name = "Stand_" .. cape.id
		end
	end
	-- the carpet down the aisle, from the arch to the altar's dais
	for i = 0, 6 do
		piece("hall_carpet", at(CapeHall.X0 + 8 + 16 * i, CapeHall.AISLE_Z, 0)).Name = "Carpet"
	end
	-- the Rebirth Altar at the far end, facing down the aisle
	local altar = piece("rebirth_altar", at(CapeHall.ALTAR_X, CapeHall.AISLE_Z, frontYaw(CapeHall.ALTAR_X, CapeHall.AISLE_Z, 0, CapeHall.AISLE_Z)))
	altar.Name = "RebirthAltar"
	-- the leaderboards, by the walk to the bridge, facing the spawn (south)
	CapeHall.buildBoards(Kit, parent)
	-- the shop's displays
	local shop = Instance.new("Folder")
	shop.Name = "ShopDisplays"
	shop.Parent = hall
	for _, d in CapeHall.DISPLAYS do
		local m = Kit.build("shop_plinth", at(d[3], d[4], frontYaw(d[3], d[4], 82, CapeHall.AISLE_Z)))
		m.Name = d[2]
		m:SetAttribute("ShopTab", d[1])
		m:SetAttribute("ShopItem", d[2])
		m.Parent = shop
		game:GetService("CollectionService"):AddTag(m, "SpellsmithShopDisplay")
	end
	hall.Parent = parent
	return hall
end

return CapeHall
