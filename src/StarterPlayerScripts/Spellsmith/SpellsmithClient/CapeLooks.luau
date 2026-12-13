-- What the higher capes have besides their cloth (wiki/entities/wizard-capes.md): moving parts that Capes.luau places
-- and turns every frame, on every client, round every cape it sees (worn, and on the podium). Particles are not here:
-- they are in ReplicatedStorage.SpellsmithCapeFX (studio/build_cape_fx.luau).
--
-- Positions are in the cape's own space, in studs, before it is stretched to its wearer: the origin on the top-back
-- edge of the torso, X to the wearer's right, Y up, Z out of their back (the torso's middle is about (0, -0.8, -0.5)).
--   orbit    props circling a centre: plane "back" (upright behind the back, facing out) or "ground" (level round the
--            body); period seconds a turn (negative: the other way); count spread evenly; scale studs across;
--            spin turns a prop about itself; bob studs up and down; prop is a mesh in SpellsmithCapeFX.Props or a
--            built one ("Orb", "VoidOrb")
--   surface  props lying on the cloth and riding its bones: at (cape space, on the sheet), bone (the one it rides),
--            period of its turn about the cloth's normal; the Chrono Mantle's gears turn over the sockets painted on
--            it and its hands over its dial (assets/models/capes/paint.py's CHRONO_GEARS and CHRONO_DIAL)
--   arcs     forks of lightning between random points of the cloth, redrawn every `every` seconds
--   tendrils beams of shadow hanging from the hem's bones, `length` long, waving
--   shimmer  the cloth's glow cycles through the hues
local C = Color3.fromRGB

return {
	Astral = {
		orbit = {
			{ prop = "Star", count = 5, centre = Vector3.new(0, -0.95, 0.75), radius = 1.2, plane = "back", period = 9,
				scale = 0.34, spin = 1.6, color = C(255, 214, 120), material = Enum.Material.Neon, twinkle = true },
		},
	},
	Storm = {
		arcs = { count = 3, every = 0.09, width = 0.07, color = C(200, 232, 255) },
	},
	Tide = {
		orbit = {
			{ prop = "Orb", count = 3, centre = Vector3.new(0, -1.9, -0.5), radius = 1.9, plane = "ground", period = 6,
				scale = 0.55, bob = 0.3, color = C(70, 200, 230) },
		},
	},
	Holo = {
		shimmer = true,
		orbit = {
			{ prop = "Shard", count = 4, centre = Vector3.new(0, -1.0, -0.5), radius = 1.75, plane = "ground", period = 7,
				scale = 0.62, spin = 2.2, bob = 0.15, prism = true },
			{ prop = "Shard", count = 3, centre = Vector3.new(0, -2.8, -0.5), radius = 1.55, plane = "ground", period = -9,
				scale = 0.45, spin = -1.8, bob = 0.15, prism = true },
		},
	},
	Void = {
		tendrils = { bones = { "L4", "M4", "R4", "L3", "R3" }, length = 3.2, color = C(170, 90, 255) },
		orbit = {
			{ prop = "VoidOrb", count = 3, centre = Vector3.new(0, -1.3, -0.5), radius = 2.0, plane = "ground", period = 10,
				scale = 0.5, bob = 0.2, color = C(170, 90, 255) },
		},
	},
	Chrono = {
		surface = {
			{ prop = "Gear", at = Vector3.new(-0.561, -1.670, 0.105), bone = "L2", size = 0.64, period = 6, color = C(240, 196, 92) },
			{ prop = "Gear", at = Vector3.new(0.557, -2.070, 0.133), bone = "R3", size = 0.8, period = -7.5, color = C(214, 164, 70) },
			{ prop = "Gear", at = Vector3.new(-0.371, -2.620, 0.175), bone = "M3", size = 0.54, period = 5, color = C(240, 196, 92) },
			{ prop = "Gear", at = Vector3.new(0.384, -3.070, 0.236), bone = "M4", size = 0.6, period = -5.6, color = C(214, 164, 70) },
			{ prop = "HandLong", at = Vector3.new(0, -1.020, 0.099), bone = "M2", size = 0.62, period = 6, color = C(70, 44, 20) },
			{ prop = "HandShort", at = Vector3.new(0, -1.020, 0.099), bone = "M2", size = 0.44, period = 60, color = C(70, 44, 20) },
		},
		orbit = { -- a dial and a gear turning against each other above and behind the head, a halo of time: 1.7 studs
			-- behind the back, clear of a wide hat's brim (about 1.5 round the head), and high enough that from the usual
			-- camera behind the player it frames the hat instead of covering the head
			{ prop = "Dial", count = 1, centre = Vector3.new(0, 2.2, 1.7), radius = 0, plane = "back", period = 40,
				scale = 2.2, color = C(255, 214, 120), material = Enum.Material.Neon, transparency = 0.45 },
			{ prop = "Gear", count = 1, centre = Vector3.new(0, 2.2, 1.75), radius = 0, plane = "back", period = -24,
				scale = 1.0, color = C(214, 164, 70), material = Enum.Material.Metal, transparency = 0.15 },
		},
	},
}
