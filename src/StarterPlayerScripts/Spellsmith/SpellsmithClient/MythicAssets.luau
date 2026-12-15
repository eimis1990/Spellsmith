-- The images of the mythic spells' big effects (wiki/entities/mythic-effects.md), drawn by
-- tools/vfx/mythic_textures.py and uploaded by tools/vfx/upload_mythic.py, which writes this file: do not edit it by
-- hand. All are white on transparent and tinted in the game. flow_* and fissure run along a Beam (their height
-- along it, their width across it: tools/vfx/mythic_textures.py saves them that way) and tile along it; the
-- rest are for the ground (a SurfaceGui) or the camera (a BillboardGui). meshes is the Model the mesh
-- pieces were uploaded as (tools/vfx/mythic_meshes.py), which studio/build_mythic.luau loads into
-- ReplicatedStorage.SpellsmithMythic.Meshes.
return {
	flow_soft = "rbxassetid://74952670323515", -- streaks of energy along a beam: any beam's or wall's body
	flow_fire = "rbxassetid://101975757111756", -- flames along a beam, hot in the middle and ragged at the sides
	flow_water = "rbxassetid://97888735594062", -- rushing water with foam streaks and flecks
	flow_light = "rbxassetid://70923143227670", -- thin bright shafts of light in a glow
	flow_wind = "rbxassetid://75871341311729", -- sparse speed lines
	flow_bolt = "rbxassetid://113711300171118", -- a jagged bolt of lightning with two forks
	flow_dark = "rbxassetid://122198833864064", -- churning smoke, for beams drawn unlit
	flow_briar = "rbxassetid://98533743479145", -- two thorny vines winding round each other, drawn unlit
	fissure = "rbxassetid://125206835255394", -- a jagged crack with side cracks, along a beam
	glow = "rbxassetid://98459389429226", -- a soft round glow
	flare = "rbxassetid://74910836730529", -- a four-pointed star of light
	rays = "rbxassetid://121014302376554", -- uneven rays bursting from a point
	ring_sharp = "rbxassetid://120682510991089", -- a thin crisp ring
	ring_soft = "rbxassetid://117172778140581", -- a thick shock ring with a turbulent wake
	swirl = "rbxassetid://89116982722704", -- spiral arms closing on a middle
	burst = "rbxassetid://100953790374061", -- a flat spiky star of an explosion
	slash = "rbxassetid://108225827367328", -- a crescent stroke
	spark = "rbxassetid://134339545250048", -- a small mote
	meshes = "rbxassetid://87123007670304",
}
