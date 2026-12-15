---
type: source
tags: [combat, balance, spells, effects, ui]
aliases: [Arena combat feedback, PvP feels slow, Ten more spells, Mythic spells request, Land from levitation, Teleport spam, Stun request]
updated: 2026-12-15
reviewed: true
---
# Feedback 2026-12-14: fights in the Battle Arena, and ten more spells

On the night of 2026-12-14 the owner asked for a review of the abilities and the battle mechanics: missions are fine, but in the [[battle-arena]] "our spells and in general fighting mechanics feels bad, feels too slow". Three things were named: a caped wizard cannot land before the float ends; the teleport's cooldown is so short "it's impossible to hit them"; beams feel "a bit out of line" and bolts fly "in straight line even if other player or enemy is above that line". The owner also asked for wider attacks and longer ones, for "10 more amazing spells … most powerful ones and most epic looking I want insane VFX effects" with four reference videos, and for "maybe stunt effect or spell". Saved unchanged in `raw/2026-12-14-feedback-arena-combat-and-mythic-spells.md`.

## Current design

**Why fights felt slow** (worked out from the code before anything changed)

| What | The numbers then | What it did to a fight |
|---|---|---|
| Damage against health | a hit on a player did half a spell's damage, against health that grows with level, rebirths and the cape ([[player-stats]]), then less the item's defense, the cape's resistance and the shield | two new wizards needed about 10 Fire bolts each; two in top gear about 25; a top staff, cape and shield together took 87% off a hit |
| Landing a hit | bolts flew level along the ground at the height they left; a wizard walks at 24 studs a second | anyone floating over the line could not be hit by a bolt or a beam; anyone walking sideways was missed from about 12 studs |
| Escapes | a teleport of 22 studs every 1.2 s; a float that could not be ended | a wizard could stay out of reach for as long as they liked, and one who floated was stuck in the air |
| Crowd control | a stun lasted half its time, 0.25 s; a pull dragged at 15 studs a second, slower than walking | nothing ever held a wizard in place long enough to land a slow spell |
| Area spells | a meteor's warning circle shows 1.1 to 1.6 s ahead | every one could be walked out of |
| Beams | a beam kept the line it was fired along | a step to the side ended its damage |

**What was asked and what was built**

| The owner asked | Built | Page |
|---|---|---|
| Land when wanted | Jump pressed again while afloat lands (from 0.45 s after lift-off) | [[combat-and-controls]] |
| The teleport cannot be chained | In the arena its cooldown is 5 s (`Config.Arena.teleportCooldown`); 1.2 s everywhere else | [[battle-arena]], [[combat-and-controls]] |
| Bolts go to the body | A bolt or a beam cast at a target goes to the middle of its body, up or down to 60°; a bolt at a moving target is led by up to 0.75 s; hits are tested in three dimensions | [[combat-and-controls]], [[spell-system]] |
| Beams feel out of line | A firing beam swings after its caster's aim (70° a second, or the spell's own) and the caster turns with it | [[behaviors]], [[combat-and-controls]] |
| Faster, more satisfying fights | Hits on players at 0.75 of a spell's damage (0.5 before); defense, cape and shield together take at most 70% off; a pull drags at 22 studs a second; the healing pads wait 5 s after a fight | [[battle-arena]] |
| A stun | A stun on a player now lasts its spell's whole time, 2 s at most, and stops moving, jumping, casting, teleporting and floating; 4 s without stuns follow. Lightning already stuns; the new Thunder Cage stuns for 1.6 s | [[status-effects]], [[battle-arena]] |
| Ten more spells, the most powerful and the most epic, wider and longer | Ten mythic spells (tier VI), one an element: a 46-stud cone of fire, a 150-stud lance, a 46-stud wide tidal wave, a 110-stud fissure, novas and circles of 15 to 26 studs, nine seeking comets, a black hole that detonates. Level 22 to 50, 8,000 to 30,000 coins | [[ready-spells]], [[spell-tiers]] |
| Insane effects, like the videos | A new show player on the client with its own textures, mesh pieces and recipes: sky sigils and rays, pillars, hoops of wind, walls of water, eruptions of spires and thorns | [[mythic-effects]] |
| With images and sound effects | A fifth sound sheet (ten signature cues and the stun's sound); a painting and an icon each, cut from shots of the spells in the game | [[audio]], [[gui-art]] |

**The reference videos** (looked at in the built-in browser; nothing of them is kept): "Roblox VFX: Chromatic Opus", "Enkidu: Enuma Elish", "Roblox VFX | Astral Shot | Ishtar(HSR)-inspired" and "VFX Pack 2 Showcase". What they share, and what the shows took from them: a moment of gathering before the hit, huge scale, sigils and rings on the ground and in the sky, pillars and rays of light, mesh shapes (crescents, domes, spikes) with scrolling textures, a white frame at the impact and a shock that runs out over the ground.

**Checked on the night of 2026-12-14** in Studio playtests on the Windows PC (one player, saving switched off in the place's copy, a level 50 test state): every mythic spell cast at the training dummy and in the Battle Arena, recorded and looked at frame by frame; landing from a float; the arena's teleport cooldown; the stun's rules on the client; `check_spells.luau` ("ok: 1020 spells") and `check_casts.luau`'s behavior, modifier, drawn, progression, tier, sound, drain, crack, soak and poison sections. **Not checked:** two real players. The stun's time and immunity, the 70% cap, the pads' wait, the pull's speed, a led bolt on a moving wizard and the damage between players were read in the code, not felt; a phone; the sounds by ear.

## Decisions

- **2026-12-14 — Fix what makes hits land before raising damage far.** Details and numbers on [[battle-arena]]. Claude's calls; first guesses, to be tuned once two players have fought.
- **2026-12-14 — Ten mythic spells as a sixth tier.** Details on [[ready-spells]] and [[spell-tiers]].
- **2026-12-14 — Their pictures are shots of the spells in the game.** fal.ai's balance had run out, so no paintings could be generated. Details on [[gui-art]].

## Open questions

Listed on [[open-questions]]: a stun, the damage share and the escapes felt by two players; whether an ultimate's invoke should still make its caster safe from other players; painted art for the ten spells.

## Related

[[battle-arena]] · [[combat-and-controls]] · [[status-effects]] · [[ready-spells]] · [[spell-tiers]] · [[mythic-effects]] · [[behaviors]] · [[audio]] · [[gui-art]] · [[feedback-2026-12-12-battle-arena]] · [[feedback-2026-12-13-wizard-capes-and-levitation]]
