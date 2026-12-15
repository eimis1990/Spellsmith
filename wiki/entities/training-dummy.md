---
type: entity
tags: [enemies, ui]
aliases: [Training Dummy, Dummy, Test Spell target]
updated: 2026-12-10
reviewed: true
---
# Training Dummy

A target that cannot die, for measuring forged and owned spells. It stands in the middle of the [[lobby]]'s [[training-ground]] at (−39.8, 56.2), facing the yard's gap and the spawn circle. Players test their equipped spells on it directly from the training ground's lawn.

## Current design

Code: `Types.Dummy` and `updateDummy` in `EnemyService.luau`.

- Takes damage from every spell and status but has no health, no AI and does not move. It cannot be pulled.
- A sign above it shows the last hit, damage per second and total damage, in the GUI's style: dark Nunito Heavy on an illustrated parchment card with gold corners ([[art-style]]).
- Damage per second is total damage divided by the time since the first hit of the current measurement. After 6 s without a hit the next hit starts a new measurement.
- Hitting it gives no XP and no progress toward runes.
- The Spellbook's **Test Spell** button was removed on 2026-12-10 so players cannot test unowned or unforged spells before forging or buying them ([[hud-and-spellbook]]). The underlying `TestSpell` server handler and `Config.TestRange` (80 studs) remain in code for automated checks.
- The lobby has no enemies ([[enemy-behavior]]).
- Its model is built by `buildDummy` in `EnemyService.luau` from the box kit's `training_dummy` (`Kit.build`, [[training-ground]]): a wooden dummy 5.3 tall on a round base, with a cream star on its chest, arms and an octagonal head, after the owner's training ground image. It stands on the ground under the invisible root (3 × 6 × 2, its centre 3.3 up). Its parts are anchored and never move. The sign floats 5.2 above the root's centre, about 1.2 over the dummy's head.

- **In the tutorial**: a new player's five casts that hit it are their training. Each pays 12 XP, the fifth reaches level 2, and then the arrows lead to the portal ([[onboarding]]). Outside that step hitting it pays nothing.

## Decisions

- **2026-12-07 — The dummy is an enemy record with special flags.** *Why:* every spell, modifier and status works on it without any dummy-specific spell code.
- **2026-12-07 — Free test casts, only near the dummy.** *Why:* the brief; lets players compare combinations without spending a slot or mana. Superseded on 2026-12-10 by "Test Spell button removed from Spellbook" below.
- **2026-12-07 — The dummy stands in a practice ring beside the Spells Market.** Its marker moved from (20, 2) to (−44, 26) with the lobby rebuild; it faces the market. *Why:* Test Spell works within 45 studs, and players test from the forge at the market's counter ([[lobby-layout-plan]]). Verified in playtest: Test Spell was available at the counter, 31.2 studs away. *Instead of:* across the plaza from the forge. Superseded on 2026-12-07 by "It stands in the training ground and has its wooden look" below.
- **2026-12-07 — It stands in the training ground and has its wooden look.** The marker moved from (−44, 26) to (−45, 28), the middle of the [[training-ground]], and turns the dummy towards the yard's gap and the spawn. `buildDummy` builds the kit's `training_dummy` instead of the straw dummy, and the sign came down from 6.5 to 5.2 above the root to sit over the shorter head. *Why:* the owner asked for the training ground beside the spawn ([[feedback-2026-12-07-lobby-spawn-area]]), and its dummy belongs with it. Verified in playtest: Test Spell from in front of the counter, 30.5 studs away, and a Fireball through the fence both hit it and the sign counted them. *Instead of:* facing the Spells Market, which would turn its back to the gap. Its spot moved on 2026-12-07 with the training ground, to (−45, 51): see "Test Spell reaches 60 studs" below.
- **2026-12-07 — Test Spell reaches 60 studs.** `Config.TestRange` went from 45 to 60. *Why:* the training ground moved south of the lobby's new stream ([[lobby]]), and the dummy is now 54 to 56 studs from a player at the forge's counter; players test spells from the forge. Verified in playtest: Test Spell from in front of the counter, 54.3 studs away, flew over the stream and hit the dummy. *Instead of:* keeping 45, which would make players walk to the training ground from the forge; or a training ground north of the stream, where there is no room. Superseded on 2026-12-07 by "Test Spell reaches 75 studs" below.
- **2026-12-07 — Test Spell reaches 75 studs.** `Config.TestRange` went from 60 to 75, and the dummy moved with the training ground to (−44, 51). *Why:* the markets moved out to x ±43.4 to face their paths ([[lobby]]). The forge's anvil is now 59.1 studs from the dummy, and the forge opens from up to 14 studs away, so 60 left much of the counter out of reach. Verified in playtest: Test Spell from in front of the counter, 59.8 studs away, hit the dummy. *Instead of:* 66, enough for the front of the counter but not for every spot the forge opens from. Superseded on 2026-12-08 by "Test Spell reaches 80 studs" below.
- **2026-12-08 — Test Spell reaches 80 studs.** `Config.TestRange` went from 75 to 80, and the dummy moved with the training ground to (−39.8, 56.2), the centre the owner gave it ([[training-ground]]). *Why:* the anvil is now 64.2 studs from the dummy and the forge opens up to 14 from the anvil, 78.2 at most. Verified in playtest: Test Spell from 77.7 studs, 13.5 from the anvil on its far side, was cast. *Instead of:* 79, which leaves no margin. Superseded on 2026-12-10 by "Test Spell button removed from Spellbook" below.

- **2026-12-09 — Use the HUD parchment for training feedback.** The same sign switches from the idle instruction to last hit, DPS and total damage. *Why:* the owner’s gameplay reference uses a paper sign above the dummy. *Instead of:* the dark rounded plate.
- **2026-12-10 — Test Spell button removed from Spellbook.** Players test spells by forging or buying them first and casting them at the dummy from the [[training-ground]]'s lawn ([[hud-and-spellbook]]). *Why:* owner asked to remove the Test Spell button so players do not preview-cast spells before forging or buying them. *Instead of:* keeping a free remote preview button in the Spellbook.

## Related

[[lobby]] · [[training-ground]] · [[hud-and-spellbook]] · [[spell-system]]
