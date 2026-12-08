-- Lists every Spellsmith script in the open place as "path<TAB>bytes<TAB>checksum", using the same paths as
-- studio/export_scripts.luau. Needs no HTTP, so it works where Studio blocks the bridge. Compare the output
-- with the repo:  python3 tools/compare_scripts.py <file with this script's output>
-- Run in Studio, Edit mode, through the Roblox Studio MCP `execute_luau` tool or the command bar.
local roots = {
	{ game:GetService("ReplicatedStorage"):FindFirstChild("Spellsmith"), "ReplicatedStorage/Spellsmith" },
	{ game:GetService("ServerScriptService"):FindFirstChild("Spellsmith"), "ServerScriptService/Spellsmith" },
	{ game:GetService("ServerStorage"):FindFirstChild("Spellsmith"), "ServerStorage/Spellsmith" },
	{ game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("Spellsmith"), "StarterPlayerScripts/Spellsmith" },
}
local SUFFIX = { Script = ".server.luau", LocalScript = ".client.luau", ModuleScript = ".luau" }
local INIT = { Script = "init.server.luau", LocalScript = "init.client.luau", ModuleScript = "init.luau" }

-- FNV-1a, 32-bit. 16777619 = 2^24 + 403, split so no intermediate exceeds 2^53 (Luau numbers are doubles).
local function fnv(s)
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = ((h % 256) * 16777216 + h * 403) % 4294967296
	end
	return h
end

local lines, count = {}, 0
local function visit(parent, path)
	for _, child in ipairs(parent:GetChildren()) do
		if child:IsA("LuaSourceContainer") then
			local p
			if child:FindFirstChildWhichIsA("LuaSourceContainer") then
				p = path .. "/" .. child.Name .. "/" .. INIT[child.ClassName]
				visit(child, path .. "/" .. child.Name)
			else
				p = path .. "/" .. child.Name .. SUFFIX[child.ClassName]
			end
			table.insert(lines, string.format("%s\t%d\t%08x", p, #child.Source, fnv(child.Source)))
			count += 1
			if count % 5 == 0 then
				task.wait() -- big sources: keep Studio responsive
			end
		elseif child:IsA("Folder") then
			visit(child, path .. "/" .. child.Name)
		end
	end
end
for _, root in ipairs(roots) do
	if root[1] then
		visit(root[1], root[2])
	end
end
table.sort(lines)
return table.concat(lines, "\n")
