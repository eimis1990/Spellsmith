-- The images of heavy spell impacts (wiki/concepts/spell-tiers.md), drawn by tools/vfx/impact_textures.py and uploaded
-- by tools/vfx/upload_impact.py on 2026-12-12. White images are tinted in the game (ImageColor3, Decal.Color3); dark
-- ones are drawn as they are. The rock pieces are in the place, in ReplicatedStorage.SpellsmithImpact
-- (studio/build_impact.luau).
return {
	crack_dark = "rbxassetid://93321270405614", -- radial fissures, dark, on transparent
	crack_glow = "rbxassetid://140059112381736", -- the same fissures' glowing cores and halo, white
	scorch = "rbxassetid://108735519579339", -- a blast mark with thrown streaks, dark
	shock_ring = "rbxassetid://93587880310399", -- a turbulent ring with a soft wake, white
	vignette = "rbxassetid://72542800969652", -- black at the screen's edges, clear in the middle
	speed_lines = "rbxassetid://73464973781633", -- anime focus lines from the edges, white
}
