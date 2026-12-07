-- Builds the box kit's asset libraries into the place, as Models to copy into Workspace by hand (for example when
-- building the lobby). Each library is a folder in ServerStorage.Spellsmith with two subfolders:
--   MissionGate     Parts: the gate's eight pieces;  Assemblies: mission_gate (wiki/entities/mission-gate.md)
--   TrainingGround  Parts: the lawn, post, rails, dummy, both daisies and the tuft;
--                   Assemblies: training_ground, and training_ring without the dummy (wiki/entities/training-ground.md)
-- Every model's pivot is the ground point under it, and its front faces -Z; its KitAsset attribute names the asset.
-- Run in Studio, Edit mode, after importing src/ (it reads Kit and KitData): through the Roblox Studio MCP
-- `execute_luau` tool, or with tools/studio_bridge.py running, from the command bar:
--   loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/studio/build_kit_libraries.luau"))()
-- The folders are replaced on every run: nothing in them is made by hand, assets/kit/kit.py is the source.
-- They are not Lantern Court families, so Kit.build still builds these assets from KitData, not from the copies.
local ServerStorage = game:GetService("ServerStorage")

-- Studio caches a module's first require for the whole edit session: use a clone so a fresh KitData is read
local Kit = require(ServerStorage.Spellsmith.Kit:Clone())

-- an entry is an asset name, or { model name, asset name, colours } for a recoloured copy
local LIBRARIES = {
	{
		folder = "MissionGate",
		parts = { "gate_stairs", "gate_stringer", "gate_pillar", "gate_portal", "gate_sign_arch", "gate_banner",
			"gate_crystals", "gate_platform" },
		assemblies = { "mission_gate" },
	},
	{
		folder = "TrainingGround",
		parts = { "training_floor", "training_post", "training_rails", "training_dummy", "training_flower",
			{ "training_flower_lilac", "training_flower", { white = "tg_lilac", flower_yellow = "tg_peach" } },
			"training_tuft" },
		assemblies = { "training_ground", "training_ring" },
	},
}

local report = {}
for _, lib in LIBRARIES do
	local old = ServerStorage.Spellsmith:FindFirstChild(lib.folder)
	if old then
		old:Destroy()
	end
	local library = Instance.new("Folder")
	library.Name = lib.folder
	library:SetAttribute("Source", "assets/kit/kit.py, built by studio/build_kit_libraries.luau")
	local counts = {}
	local function fill(folderName, entries)
		local folder = Instance.new("Folder")
		folder.Name = folderName
		for _, entry in entries do
			local modelName, asset, colors = entry, entry, nil
			if type(entry) == "table" then
				modelName, asset, colors = entry[1], entry[2], entry[3]
			end
			local model = Kit.build(asset, CFrame.new(), colors and { colors = colors } or nil)
			model.Name = modelName
			model:SetAttribute("KitAsset", asset)
			model.Parent = folder
			local parts = 0
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					parts += 1
				end
			end
			table.insert(counts, string.format("%s %d", modelName, parts))
		end
		folder.Parent = library
	end
	fill("Parts", lib.parts)
	fill("Assemblies", lib.assemblies)
	library.Parent = ServerStorage.Spellsmith
	table.insert(report, "ServerStorage.Spellsmith." .. lib.folder .. ": " .. table.concat(counts, ", "))
end

game:GetService("ChangeHistoryService"):SetWaypoint("Build the box kit libraries")
return table.concat(report, "\n")
