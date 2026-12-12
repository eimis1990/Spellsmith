---
type: entity
tags: [spells, balance]
aliases: [Ready spells, Premade spells, Signature spells, Defs.Spells, Boulder Crash, Tidal Barrage, Gale Sphere, Thornstorm, Void Lance, Radiant Cannon, Absolute Zero, Meteor Storm, Thunder Judgement, Arcane Cataclysm]
updated: 2026-12-12
reviewed: true
---
# Ready spells

Ten spells sold whole in the [[spells-market]] and never forged. Each is a recipe of three runes, with a damage bonus over the same forged combination and its own shape numbers (its signature numbers) laid over the behavior's. Each costs more than its three runes together, and the bigger its effect and damage, the more it costs. They cast through the same executors as every forged spell ([[spell-system]]). For now they look and sound like their recipe; the ten signature paintings and hotbar crops are in the game, with signature effects and sounds still pending ([[feedback-2026-12-08-spells-market]]).

## Current design

Code: `SpellDefinitions/Spells.luau` (the data), `SpellFactory.build({ SpellId = … })` (the numbers), `Progression.buy` and `Progression.owns` in `ProgressionService.luau` (owning one).

| Spell | Recipe | Tier | Damage × | Signature numbers | Damage | Cooldown | Mana | Level | Price | Its runes cost |
|---|---|---:|---:|---|---|---:|---:|---:|---:|---:|
| Boulder Crash | Earth + Projectile + Shards | 4 | 1.6 | hit radius 2.5, speed 72 (90 × 0.8) | 40 + crack | 0.75 s | 11 | 5 | 1,500 | 850 |
| Tidal Barrage | Water + Barrage + Echo | 4 | 1.5 | 7 bolts, 50° fan | 16 x 7 bolts + soak | 1.8 s | 21 | 6 | 1,800 | 1,300 |
| Gale Sphere | Wind + Orb + Gravity | 4 | 1.5 | orb radius 6, speed 22 | 10 a pulse + knockback | 6 s | 47 | 7 | 2,000 | 1,900 |
| Thornstorm | Nature + Wave + Lingering | 4 | 1.5 | wall 16 wide, 50 long | 41 + poison | 4.2 s | 41 | 8 | 2,400 | 2,050 |
| Void Lance | Shadow + Beam + Siphon | 4 | 1.6 | 2 wide, 60 long, 1.2 s | 21 x 6 ticks + drain | 4 s | 39 | 10 | 3,000 | 2,500 |
| Radiant Cannon | Light + Beam + Overcharge | 5 | 1.8 | charge 0.9 s, 6 wide, 1.4 s | 33 x 7 ticks + daze | 4.8 s | 56 | 12 | 3,600 | 2,800 |
| Absolute Zero | Frost + Nova + Lingering | 5 | 1.6 | ring radius 16; pool radius 8 | 43 + slow | 3.6 s | 35 | 13 | 3,800 | 1,400 |
| Meteor Storm | Fire + Rain + Volatile | 5 | 1.7 | 24 drops over radius 14 in 3.5 s | 24 x 24 drops + burn | 7.7 s | 63 | 15 | 4,500 | 2,400 |
| Thunder Judgement | Lightning + Meteor + Chain | 5 | 1.9 | radius 12; the chain jumps 5 | 173 + stun | 7.5 s | 69 | 17 | 5,500 | 1,600 |
| Arcane Cataclysm | Arcane + Meteor + Echo | 5 | 2.2 | radius 14; lands 1.6 s after the cast | 193 | 7.2 s | 70 | 20 | 7,000 | 2,650 |

Tier: the first five are tier 4 (camera impact effects), the last five tier 5, ultimates: each is invoked for 0.75 s with a cinematic on its caster's camera before it is cast, and breaks the ground where it lands ([[spell-tiers]]). Damage, cooldown and mana are the factory's, before the item in hand: in a cast the damage is multiplied by the item's multiplier and the cooldown shortened by its reduction ([[equipment]]). The damage is written as the shop's Spells tab and the forge show it: one hit's damage with the count of a multi-hit spell's hits, then its status (`SpellFactory.hits`, the same wording as the shop's Behaviors tab). The ten together cost 35,100 coins.

**How each plays**, by the rules of its runes ([[elements]], [[behaviors]], [[modifiers]], [[status-effects]]):

- **Boulder Crash**: a wide, slow bolt (54 studs a second with Earth's 0.75) that cracks what it hits; up to 4 enemies within 10 studs take 40% from its shards.
- **Tidal Barrage**: seven bolts in a 50° fan at 88 studs a second, each soaking what it hits and echoing it 0.6 s later at 60% in a radius of 6.
- **Gale Sphere**: an orb of radius 6 drifting 48 studs at 22 a second, about seven pulses. Each pulse drags enemies within 10 studs in towards the orb. Its Wind never pushes them: a pull beats a push, and the pulse's own pull ends the push its hit starts ([[status-effects]]).
- **Thornstorm**: a wall 16 wide rolling 50 studs, poisoning each enemy once and leaving a pool (radius 5, 15% every 0.5 s for 3 s) where it met them; at most four pools at once.
- **Void Lance**: after 0.35 s, a beam 2 wide and 60 long for 1.2 s; each tick heals the caster 15% of its damage and gives back 2 mana for each enemy hit, 10 at most a cast.
- **Radiant Cannon**: a 0.9 s charge, then a beam 6 wide and 45 long for 1.4 s that dazes what it hits.
- **Absolute Zero**: a ring of radius 16 round the caster that slows and throws back what it hits, then one icy pool of radius 8 at the caster's feet, if the ring hit anything.
- **Meteor Storm**: 24 strikes in 3.5 s, one every 0.15 s, at random over a circle of radius 14; each hits within 3.2 and burns, and every enemy a strike kills explodes for 50% in a radius of 7.
- **Thunder Judgement**: a circle of radius 12; 1.1 s later the strike stuns what it hits and jumps on from the first enemy to 5 more within 22 studs at 60%.
- **Arcane Cataclysm**: a circle of radius 14 held for 1.6 s, then the strike, and 0.6 s later its echo at 60% over the same circle.

**Rules**

- A ready spell is bought, never forged, and owned for good ([[progression]]). Owning its three runes does not give it, and owning it does not give its runes.
- A slot holds a forged spell or a ready spell. Buying one puts it in the first empty slot of the item in hand, if there is one; the shop's Equip and the forge's Ready spells row put it in any slot ([[spells-market]], [[hud-and-spellbook]]). Test Spell casts it too.
- Signature numbers are laid over a copy of the behavior's numbers (and the modifier's, for Absolute Zero's pool and Thunder Judgement's jumps) for that spell alone; the runes' own data never changes. `studio/check_spells.luau` checks both.
- The data allows a mana and a cooldown factor for each spell (default 1). None of the ten sets one, so each costs and recovers like its recipe.
- `SpellDefinitions` refuses to load if a ready spell names an unknown rune or does not cost more than its three runes.
- The server sends the ready-spell ID on casts and behavior events. The client uses its own [[vfx-library|signature stage]] and plays its spatial cast cue from the Mac [[audio]] mixes. Its market painting and square icon are listed in [[gui-art]].

| Ready spell | Signature in flight or at impact |
|---|---|
| Boulder Crash | Oversized tumbling faultstone with a grit trail. A solid hit kicks up local ground chips (its tier's, since 2026-12-12). |
| Tidal Barrage | Each water bolt carries two pale spray crests across the seven-bolt fan. |
| Gale Sphere | Four orbiting stones and mint rays outline the moving gravity orb. |
| Thornstorm | Five tall briar spires and green motes ride the advancing thorn wall. |
| Void Lance | A narrow violet beam draws the scrolling pack texture inward from the target. |
| Radiant Cannon | A gold muzzle halo opens into a broad outward-moving beam. Since 2026-12-12 it tears the ground open down its line, with a crater at its end. |
| Absolute Zero | A crown of twelve ice teeth rises around the caster and fragments fly outward. |
| Meteor Storm | The 24 drops each carry a falling cinder, sparks and a small spray of flying debris. |
| Thunder Judgement | Three stacked electrical forks mark the strike over a ring of thrown stones. |
| Arcane Cataclysm | A six-sided magenta seal holds through the warning, followed by rays and the largest debris burst. |

**Checked in Studio playtests on 2026-12-09**: all ten build and cast ("ok: 1010 spells" from `studio/check_spells.luau`); Boulder Crash bought, put into the first empty slot, equipped, cast for real and by Test Spell; Gale Sphere and Meteor Storm equipped from the shop and the forge; Gale Sphere cast at Green Slimes in Mission 1, where its Wind pushed them out of its own pull. After the fix (a pull beats a push, [[status-effects]]), cast again at a fresh slime 28.6 studs off, with the slime's position and speed read on the server every frame: three pulses hit it, after each it walked towards that pulse's centre (6.8 to 3.3, 3.9 to 0.2, 6.5 to 2.0 studs in 0.3 s), it never moved faster than the pull's 15 studs a second (a push drives at 30), and it stayed within 10 studs of the orb while the pulses lasted, dragged along behind it to at most 36.2 studs from the caster (before the fix: pushed out to 61.6, ahead of the orb). The damage lines of Meteor Storm, Tidal Barrage and Gale Sphere are checked by `studio/check_spells.luau`. The others were not cast at enemies.

In the checkpoint 3 desktop Studio test, the forge cast all ten spells at the training dummy. Each instantiated its named stage and played inside its assigned sound region. The six debris-producing casts emitted 7, 7, 12, 72 (24 drops), 13 and 18 chips respectively. All fragments cleared. Audio balance still needs a listening pass.

## Decisions

- **2026-12-08 — Ready spells are their own, stronger spells.** Bought, never forged, each with its own look and sound (to come). Each costs more than its three runes together, and the bigger its effect and damage, the higher its price. *Why:* the owner: "Make ready spells more expensive than those separate three things of course. Greater the VFX effect and dmg greater the price should be" ([[feedback-2026-12-08-spells-market]]). *Instead of:* named spells that are only forged combinations.
- **2026-12-08 — Ready spells are recipes with signature numbers (approach A).** A ready spell is data: a recipe, a damage bonus and the numbers it changes. *Why:* the owner: "go with A". It works with every rule the runes already follow and needs no code of its own. *Instead of:* B, a script for each spell.
- **2026-12-08 — The ten spells as Claude proposed.** Two projectiles (a boulder, a water barrage), a storm orb, a wall of thorns, two beams in the style the owner named (a thin void lance and a thick radiant cannon), a freezing ring, and three area spells that mark the ground before they land (a meteor rain, a thunder strike, an arcane cataclysm). *Why:* the owner asked for projectiles of different kinds, "a couple beam like" spells and area spells with a circle on the ground and a great effect; they answered "all good" to the list, its levels and its prices. Every number is a first guess.

- **2026-12-09 — Give heavy spells a physical impact.** Surface-coloured chunks rise, tumble and disappear locally. *Why:* the owner wanted force visible in the ground as well as in the light. *Instead of:* changing collision or damaging the map. Superseded on 2026-12-12 by "Ready spells are tier 4 or 5" below: the chunks are thrown by tier, and the tier 5 spells break the ground.
- **2026-12-12 — Ready spells are tier 4 or 5.** Boulder Crash, Tidal Barrage, Gale Sphere, Thornstorm and Void Lance (levels 5-10) are tier 4; Radiant Cannon, Absolute Zero, Meteor Storm, Thunder Judgement and Arcane Cataclysm (levels 12-20) tier 5, the ultimates ([[spell-tiers]]). *Why:* the owner asked for tiers whose fifth has broken ground and a cutscene ([[feedback-2026-12-12-spell-impact-and-tiers]]); the top five are the biggest, dearest spells. Claude's call on the split. *Instead of:* debris by spell name (the 2026-12-09 entry above), or a tier per spell from its damage.

## Open questions

- Every number is a first guess, to tune by play.
- Absolute Zero leaves one pool of radius 8 at the caster's feet, and only when its ring hits an enemy; the design says its pools "ring the caster" ([[open-questions]]).

## Related

[[spells-market]] · [[spell-system]] · [[spell-tiers]] · [[elements]] · [[behaviors]] · [[modifiers]] · [[status-effects]] · [[progression]] · [[hud-and-spellbook]] · [[feedback-2026-12-08-spells-market]]
