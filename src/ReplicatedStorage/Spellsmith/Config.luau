-- Balance and progression knobs for the Spellsmith POC. All values are starting points.
local Config = {
	MaxMana = 100,
	ManaRegen = 12, -- per second

	DashCooldown = 1.2,
	DashSpeed = 70,
	DashTime = 0.18,

	MaxCastRange = 60, -- how far from the caster a Burst/Vortex can be placed
	MaxBurstTargets = 12,
	MaxVortexTargets = 8,
	MaxVortexPerPlayer = 2,
	MaxModifierImpacts = 12, -- chain jumps + echoes allowed per cast

	TestRange = 80, -- "Test Spell" works within this distance of the training dummy: the Spells Market's anvil is 64.2 from it and the forge opens up to 14 from the anvil

	Starting = { "Fire", "Projectile", "None" }, -- element, behavior, modifier

	-- Guaranteed rune unlocks by total enemy defeats.
	Milestones = {
		{ defeats = 1, rune = "Frost" },
		{ defeats = 3, rune = "Burst" },
		{ defeats = 5, rune = "Chain" },
		{ defeats = 8, rune = "Vortex" },
		{ defeats = 12, rune = "Lightning" },
		{ defeats = 15, rune = "Echo" },
	},
}

function Config.xpNeeded(level)
	return 40 + level * 20
end

return Config
