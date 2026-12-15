-- The Cape Hall, the shop's annex and the leaderboards (wiki/entities/lobby.md, wiki/entities/wizard-capes.md): built
-- from the box kit's hall pieces (assets/kit/kit.py). Required (as a clone, as Studio caches modules) by
-- studio/build_map.luau, which builds the whole lobby. The walls, ground tiles, trees and invisible walls are the map
-- script's; this builds what stands in them.
--
-- Since 2026-12-15 (the owner's sketch of the new lobby) the hall is the lobby's east end, running north and south:
--   * the arch "Hall of Capes" in the hall's west wall, on the spawn's line (z 96), its front to the spawn
--   * twenty stands in two columns either side of an aisle that runs north and south, each column parted in the middle
--     by the cross aisle from the arch to the altar: tiers I to X in the north half, XI to XX in the south half. In
--     each half the west column holds the first five, from the cross aisle outwards, and the east column the next five,
--     back towards it, so tiers X and XX stand either side of the altar. Each stand's top plate is Stand_<cape id>
--     (CapeService floats the cape over it), its name plate the cape's name; the fancy stands (crystals) for XI to XX
--   * a purple carpet along the cross aisle to the Rebirth Altar, at the hall's east side facing the arch (its
--     AltarCore takes the prompt)
--   * the leaderboards along the lobby's south wall, facing the spawn (LeaderboardService draws on their Screen)
--   * the shop's displays in the annex south of the plaza, in two staggered rows facing the plaza (ShopDisplays.luau
--     floats each item's picture over its plinth; its prompt opens the Shop there)
-- From 2026-12-14 to 2026-12-15 the hall was a wing east of the old lobby (x 64 to 192, z 32 to 96) with its aisle
-- running east to the altar, the displays in its entrance plaza and the boards by the walk to the bridge.
local CapeHall = {}

-- The hall (x, z in studs; -Z is north): its box, the aisles, the stands' columns and steps.
CapeHall.X0, CapeHall.Z0, CapeHall.X1, CapeHall.Z1 = 160, 32, 224, 160
CapeHall.AISLE_X = 192 -- the north-south aisle's centre line
CapeHall.CROSS_Z = 96 -- the cross aisle from the arch to the altar: the spawn's line, so the spawn looks down it
CapeHall.ENTRY_Z0, CapeHall.ENTRY_Z1 = 80, 112 -- the opening in the hall's west wall, between the arch's piers
CapeHall.ROW = 14 -- the columns' distance from the aisle's line (the stands at x 178 and 206)
CapeHall.STEP = 8 -- between stands along a column
CapeHall.NEAR = 20 -- the stand nearest the cross aisle stands this far from its line (z 76 and 116)
CapeHall.ALTAR_X = 212

-- The shop's annex, south of the plaza between the spawn's ground and the hall: open to the plaza on its north side.
CapeHall.ANNEX_X0, CapeHall.ANNEX_Z0, CapeHall.ANNEX_X1, CapeHall.ANNEX_Z1 = 64, 160, 160, 192

-- yaw (degrees) that turns a box-kit piece's front (-Z) towards (tx, tz)
local function frontYaw(x, z, tx, tz)
	return math.deg(math.atan2(-(tx - x), -(tz - z)))
end
CapeHall.frontYaw = frontYaw

local function at(x, z, yaw, y)
	return CFrame.new(x, y or 0, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end

-- The stand of the cape at tier n (1 to 20): its position and yaw, its front to the aisle.
function CapeHall.standAt(n)
	local half = if n <= 10 then -1 else 1 -- north half (tiers I to X) or south half (XI to XX)
	local k = (n - 1) % 10 -- 0 to 9 within the half
	local west = k < 5
	local i = if west then k else 9 - k -- 0 nearest the cross aisle, 4 farthest
	local x = CapeHall.AISLE_X + (if west then -CapeHall.ROW else CapeHall.ROW)
	local z = CapeHall.CROSS_Z + half * (CapeHall.NEAR + i * CapeHall.STEP)
	return x, z, frontYaw(x, z, CapeHall.AISLE_X, z)
end

-- The shop's displays in the annex: { tab, item, x, z }. The five game passes in the front row, the three bundles and
-- three potions in the back row, between them, so every picture shows from the plaza.
CapeHall.DISPLAYS = {
	{ "Passes", "VIP", 80, 170 }, { "Passes", "Coins2x", 96, 170 }, { "Passes", "XP2x", 112, 170 },
	{ "Passes", "Holster", 128, 170 }, { "Passes", "SkyWalker", 144, 170 },
	{ "Featured", "Starter", 72, 182 }, { "Featured", "Hero", 88, 182 }, { "Featured", "Legend", 104, 182 },
	{ "Potions", "Coins30", 120, 182 }, { "Potions", "XP30", 136, 182 }, { "Potions", "Mega", 152, 182 },
}
-- the leaderboards: { board, x, z }, along the lobby's south wall, facing the spawn (north); at 0.8 size. The middle
-- place is the tower's "Highest Stage" board's (LeaderboardService's third board).
CapeHall.BOARDS = { { "Power", -32, 150 }, { "Stage", 0, 150 }, { "Rebirths", 32, 150 } }
CapeHall.BOARD_SCALE = 0.8

-- The leaderboards into a Folder "Leaderboards" under `parent` (Map.Lobby), replacing one there.
function CapeHall.buildBoards(Kit, parent)
	local old = parent:FindFirstChild("Leaderboards")
	if old then
		old:Destroy()
	end
	local boards = Instance.new("Folder")
	boards.Name = "Leaderboards"
	for _, b in CapeHall.BOARDS do
		local m = Kit.build("leaderboard", at(b[2], b[3], frontYaw(b[2], b[3], b[2], b[3] - 10)), { scale = CapeHall.BOARD_SCALE })
		m.Name = b[1]
		m.Parent = boards
	end
	boards.Parent = parent
	return boards
end

-- The shop's plinths into a Model "ShopAnnex" under `parent` (Map.Lobby), each tagged SpellsmithShopDisplay.
function CapeHall.buildDisplays(Kit, parent)
	local annex = Instance.new("Model")
	annex.Name = "ShopAnnex"
	local shop = Instance.new("Folder")
	shop.Name = "ShopDisplays"
	shop.Parent = annex
	for _, d in CapeHall.DISPLAYS do
		local m = Kit.build("shop_plinth", at(d[3], d[4], frontYaw(d[3], d[4], d[3], d[4] - 10)))
		m.Name = d[2]
		m:SetAttribute("ShopTab", d[1])
		m:SetAttribute("ShopItem", d[2])
		m.Parent = shop
		game:GetService("CollectionService"):AddTag(m, "SpellsmithShopDisplay")
	end
	annex.Parent = parent
	return annex
end

-- Builds the hall's pieces into a Model "CapeHall" under `parent` (Map.Lobby), and the boards and the shop's displays
-- beside it. Kit: a clone of the Kit module; capes: Config.Capes.
function CapeHall.build(Kit, capes, parent)
	local hall = Instance.new("Model")
	hall.Name = "CapeHall"
	local function piece(name, cf, opts)
		local m = Kit.build(name, cf, opts)
		m.Parent = hall
		return m
	end
	-- the arch in the west wall: its front (-Z) to the spawn, west
	piece("hall_arch", at(CapeHall.X0, CapeHall.CROSS_Z, frontYaw(CapeHall.X0, CapeHall.CROSS_Z, 0, CapeHall.CROSS_Z))).Name = "Arch"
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
	-- the carpet along the cross aisle, from the arch to the altar's dais (its last 4 studs lie under the dais)
	for i = 0, 2 do
		piece("hall_carpet", at(CapeHall.X0 + 8 + 16 * i, CapeHall.CROSS_Z, 0)).Name = "Carpet"
	end
	-- the Rebirth Altar on the east side, facing the arch
	local altar = piece("rebirth_altar", at(CapeHall.ALTAR_X, CapeHall.CROSS_Z, frontYaw(CapeHall.ALTAR_X, CapeHall.CROSS_Z, 0, CapeHall.CROSS_Z)))
	altar.Name = "RebirthAltar"
	CapeHall.buildBoards(Kit, parent)
	CapeHall.buildDisplays(Kit, parent)
	hall.Parent = parent
	return hall
end

return CapeHall
