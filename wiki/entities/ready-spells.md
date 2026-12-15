---
type: entity
tags: [spells, balance]
aliases: [Ready spells, Premade spells, Signature spells, Defs.Spells, Boulder Crash, Tidal Barrage, Gale Sphere, Thornstorm, Void Lance, Radiant Cannon, Absolute Zero, Meteor Storm, Thunder Judgement, Arcane Cataclysm, Mythic spells, Dragon's Breath, Glacial Lance, Thunder Cage, Worldbreaker, Tempest Ascendant, Tsunami, Briarheart Eruption, Astral Barrage, Singularity, Heaven's Verdict]
updated: 2026-12-15
reviewed: true
---
# Ready spells

Twenty spells sold whole in the [[spells-market]] and never forged: the first ten (tiers IV and V, since 2026-12-08) and the ten mythic spells (tier VI, since 2026-12-14), the most powerful and the largest in the game. Each is a recipe of three runes, with a damage bonus over the same forged combination and its own shape numbers (its signature numbers) laid over the behavior's. Each costs more than its three runes together, and the bigger its effect and damage, the more it costs. They cast through the same executors as every forged spell ([[spell-system]]). Each has its painting, its hotbar icon, its signature look and its sound cue; the mythic spells also have a show of their own ([[mythic-effects]]).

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

**The mythic spells** (tier 6, since 2026-12-14; [[feedback-2026-12-14-arena-combat-and-mythic-spells]])

| Spell | Recipe | Damage × | Mana × | Cooldown × | Signature numbers | Damage | Cooldown | Mana | Level | Price | Its runes cost |
|---|---|---:|---:|---:|---|---|---:|---:|---:|---:|---:|
| Dragon's Breath | Fire + Beam + Lingering | 1.5 | 2 | 2.5 | charge 0.5 s; a cone 5 wide at the wand and 29 wide at its 46-stud end (`flare` 0.26) for 2.4 s, a tick every 0.2 s; swings 110° a second | 18 x 12 ticks + burn | 12.0 s | 86 | 22 | 8,000 | 1,700 |
| Glacial Lance | Frost + Beam + Shards | 14 | 2 | 2.6 | charge 0.6 s; one strike 5 wide and 150 long; swings 40° a second; its own slow: 4 s to × 0.3 | 151 + deep freeze | 11.96 s | 83 | 25 | 9,500 | 1,600 |
| Thunder Cage | Lightning + Meteor + Gravity | 1.3 | 1.3 | 1.7 | radius 15, lands 0.55 s after the cast; Gravity pulls within 15 for 0.8 s; its own stun: 1.6 s | 118 + long stun | 12.24 s | 84 | 28 | 11,000 | 2,050 |
| Worldbreaker | Earth + Wave + Shards | 3.6 | 2 | 2.8 | wall 16 wide, 110 long, 80 studs a second; throws what it hits 10 studs on | 124 + crack | 11.27 s | 82 | 31 | 13,000 | 1,500 |
| Tempest Ascendant | Wind + Nova + Echo | 4.2 | 2.6 | 3 | ring radius 26; throws 34 studs outward | 107 + knockback | 10.8 s | 83 | 34 | 15,000 | 1,300 |
| Tsunami | Water + Wave + Lingering | 3.8 | 2.1 | 2.9 | wall 46 wide, 80 long, 42 studs a second; carries what it hits 28 studs on; pool radius 7 | 108 + soak | 12.18 s | 85 | 37 | 17,500 | 1,950 |
| Briarheart Eruption | Nature + Meteor + Lingering | 2.3 | 1.45 | 1.8 | radius 20, lands 0.7 s after the cast; pool radius 9 for 4 s; a second status: a root, 3 s to × 0.15 | 145 + poison + root | 12.96 s | 88 | 40 | 20,000 | 2,600 |
| Astral Barrage | Arcane + Barrage + Chain | 1.75 | 3.2 | 6.5 | 9 seeking bolts over a 150° fan, lofted 28°, 0.07 s apart, turning 150° a second, to 170 studs at 78 a second, hit radius 1.8 | 24 x 9 bolts | 12.19 s | 86 | 43 | 23,000 | 1,800 |
| Singularity | Shadow + Vortex + Volatile | 2.2 | 1.7 | 3 | radius 22 for 3 s, a tick every 0.5 s; a last blast of 9 ticks' damage over radius 26 | 22 x 6 ticks + 198 blast + drain | 16.5 s | 94 | 46 | 26,000 | 2,300 |
| Heaven's Verdict | Light + Meteor + Overcharge | 2.2 | 1.2 | 2.1 | radius 24, lands 1.4 s after the cast | 237 + daze | 15.12 s | 95 | 50 | 30,000 | 3,000 |

The ten mythic spells together cost 173,000 coins, and the last needs level 50. They are the first ready spells to set a mana and a cooldown factor: each costs 82 to 95 mana and waits 11 to 16.5 s, so one is a fight's big moment, not a spell to hold down. Where the first ten top out at a radius of 16 and a length of 60, these reach 15 to 26 studs round, 46 wide and 150 long: the owner asked for "much wider radius" and "some for longer distances".

**How each mythic spell plays**

- **Dragon's Breath**: after half a second, a cone of fire for 2.4 s that follows the aim faster than any other beam, burning everything in it twelve times and leaving burning pools (at most four at once).
- **Glacial Lance**: after 0.6 s, a single strike down a line 150 studs long, the whole width of the arena's ring: 151 to everything on it, slowed to under a third of its speed for 4 s, with shards flying on from each hit.
- **Thunder Cage**: 0.55 s after the cast (too short to walk out of from its middle), a circle of radius 15: everything in it is stunned for 1.6 s and dragged to the middle. The game's long stun ([[status-effects]]).
- **Worldbreaker**: a wall 16 wide that runs 110 studs in under a second and a half, cracking what it hits and throwing it 10 studs on.
- **Tempest Ascendant**: a ring of radius 26 round the caster that throws everything 34 studs outward, and again 0.6 s later at 60%: room to breathe when surrounded.
- **Tsunami**: a wall 46 wide rolling 80 studs, soaking what it meets and carrying it 28 studs along, with pools where it met them.
- **Briarheart Eruption**: 0.7 s after the cast, a circle of radius 20: poison, and a root that holds what it hits nearly still for 3 s, over a poisoned pool.
- **Astral Barrage**: nine comets leave in a wide fan, arc over and turn onto the target the cast was aimed at (or the one nearest the aimed spot), from as far as 170 studs; each hit arcs on to those nearby.
- **Singularity**: a black hole of radius 22 that drags in and drains for 3 s, then a last blast of 198 over radius 26; whatever dies in it explodes.
- **Heaven's Verdict**: a circle of radius 24 held for 1.4 s, then one overcharged strike of 237 that dazes.

Tier: of the first ten, the first five are tier 4 (camera impact effects), the last five tier 5, ultimates: each is invoked for 0.75 s with a cinematic on its caster's camera before it is cast, and breaks the ground where it lands ([[spell-tiers]]). Damage, cooldown and mana are the factory's, before the item in hand: in a cast the damage is multiplied by the item's multiplier and the cooldown shortened by its reduction ([[equipment]]). The damage is written as the shop's Spells tab and the forge show it: one hit's damage with the count of a multi-hit spell's hits, then its status (`SpellFactory.hits`, the same wording as the shop's Behaviors tab). The first ten together cost 35,100 coins.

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
- The data allows a mana and a cooldown factor for each spell (default 1). None of the first ten sets one, so each costs and recovers like its recipe; every mythic spell sets both.
- Since 2026-12-14 a ready spell may also carry its own status in place of its element's (`status`, `statusText`) and a second status beside it (`also`, `alsoText`), and its behavior numbers may switch on what forged spells never have: a Barrage's `homing`, `loft` and `stagger`, a Beam's `turn` and `flare`, a Vortex's `finale`, a Wave's `push` ([[behaviors]]). Still data: no spell has code of its own.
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

**Checked on the night of 2026-12-14** in Studio playtests (a level 50 test state with Staff V, damage × 2.71; saving switched off): `studio/check_spells.luau` returns "ok: 1020 spells"; all ten mythic spells cast at the training dummy by Test Spell and hit it (Dragon's Breath 12 ticks of 49 and its pools, Glacial Lance 410, Thunder Cage 320 and its pull, Worldbreaker 336, Tempest Ascendant 348 and its echo, Tsunami 293 and a pool, Briarheart Eruption 393 and a pool, Astral Barrage nine seekers launched and 65 a hit, Singularity six ticks of 60 and a blast of 537, Heaven's Verdict 643), with no errors on the server or the client; all ten cast in the Battle Arena and recorded ([[mythic-effects]]); the Spells Market lists them with their pictures under "TIER VI MYTHIC". Not checked: against a player, or enemies in a mission.

**Checked in Studio playtests on 2026-12-09**: all ten build and cast ("ok: 1010 spells" from `studio/check_spells.luau`); Boulder Crash bought, put into the first empty slot, equipped, cast for real and by Test Spell; Gale Sphere and Meteor Storm equipped from the shop and the forge; Gale Sphere cast at Green Slimes in Mission 1, where its Wind pushed them out of its own pull. After the fix (a pull beats a push, [[status-effects]]), cast again at a fresh slime 28.6 studs off, with the slime's position and speed read on the server every frame: three pulses hit it, after each it walked towards that pulse's centre (6.8 to 3.3, 3.9 to 0.2, 6.5 to 2.0 studs in 0.3 s), it never moved faster than the pull's 15 studs a second (a push drives at 30), and it stayed within 10 studs of the orb while the pulses lasted, dragged along behind it to at most 36.2 studs from the caster (before the fix: pushed out to 61.6, ahead of the orb). The damage lines of Meteor Storm, Tidal Barrage and Gale Sphere are checked by `studio/check_spells.luau`. The others were not cast at enemies.

In the checkpoint 3 desktop Studio test, the forge cast all ten spells at the training dummy. Each instantiated its named stage and played inside its assigned sound region. The six debris-producing casts emitted 7, 7, 12, 72 (24 drops), 13 and 18 chips respectively. All fragments cleared. Audio balance still needs a listening pass.

## Decisions

- **2026-12-08 — Ready spells are their own, stronger spells.** Bought, never forged, each with its own look and sound (to come). Each costs more than its three runes together, and the bigger its effect and damage, the higher its price. *Why:* the owner: "Make ready spells more expensive than those separate three things of course. Greater the VFX effect and dmg greater the price should be" ([[feedback-2026-12-08-spells-market]]). *Instead of:* named spells that are only forged combinations.
- **2026-12-08 — Ready spells are recipes with signature numbers (approach A).** A ready spell is data: a recipe, a damage bonus and the numbers it changes. *Why:* the owner: "go with A". It works with every rule the runes already follow and needs no code of its own. *Instead of:* B, a script for each spell.
- **2026-12-08 — The ten spells as Claude proposed.** Two projectiles (a boulder, a water barrage), a storm orb, a wall of thorns, two beams in the style the owner named (a thin void lance and a thick radiant cannon), a freezing ring, and three area spells that mark the ground before they land (a meteor rain, a thunder strike, an arcane cataclysm). *Why:* the owner asked for projectiles of different kinds, "a couple beam like" spells and area spells with a circle on the ground and a great effect; they answered "all good" to the list, its levels and its prices. Every number is a first guess.

- **2026-12-09 — Give heavy spells a physical impact.** Surface-coloured chunks rise, tumble and disappear locally. *Why:* the owner wanted force visible in the ground as well as in the light. *Instead of:* changing collision or damaging the map. Superseded on 2026-12-12 by "Ready spells are tier 4 or 5" below: the chunks are thrown by tier, and the tier 5 spells break the ground.
- **2026-12-12 — Ready spells are tier 4 or 5.** Boulder Crash, Tidal Barrage, Gale Sphere, Thornstorm and Void Lance (levels 5-10) are tier 4; Radiant Cannon, Absolute Zero, Meteor Storm, Thunder Judgement and Arcane Cataclysm (levels 12-20) tier 5, the ultimates ([[spell-tiers]]). *Why:* the owner asked for tiers whose fifth has broken ground and a cutscene ([[feedback-2026-12-12-spell-impact-and-tiers]]); the top five are the biggest, dearest spells. Claude's call on the split. *Instead of:* debris by spell name (the 2026-12-09 entry above), or a tier per spell from its damage.
- **2026-12-14 — Ten mythic spells, a sixth tier.** One an element, levels 22 to 50, 8,000 to 30,000 coins, each with a mana and a cooldown factor of its own. *Why:* the owner: "please create 10 more amazing spells for us (with images and sound effects) but these new 10 should be like most powerful ones and most epic looking", with "much wider radius" and "some for longer distances" ([[feedback-2026-12-14-arena-combat-and-mythic-spells]]). Their shapes answer what fights in the [[battle-arena]] lacked: reach (a 150-stud lance, comets that seek from 170), width (a 46-stud wave, a cone), control (a long stun, a root, a deep freeze, a pull) and room (a nova that throws 34 studs). Long cooldowns and high mana keep each a moment, not a habit. Claude's list and numbers; first guesses. *Instead of:* ten more spells of the first ten's size, or raising the first ten.
- **2026-12-14 — Still recipes: new shapes are numbers on the behavior.** Seeking bolts, a cone, a storm's last blast and a wave that carries are switched on by a ready spell's signature numbers, and a spell's own status by its data. *Why:* approach A (2026-12-08) and the rule that no spell has code of its own ([[spell-system]]). *Instead of:* a script for each mythic spell.

## Open questions

- Every number is a first guess, to tune by play. The mythic spells have not been cast at another player ([[open-questions]]).
- Absolute Zero leaves one pool of radius 8 at the caster's feet, and only when its ring hits an enemy; the design says its pools "ring the caster" ([[open-questions]]).

## Related

[[spells-market]] · [[spell-system]] · [[spell-tiers]] · [[mythic-effects]] · [[battle-arena]] · [[elements]] · [[behaviors]] · [[modifiers]] · [[status-effects]] · [[progression]] · [[hud-and-spellbook]] · [[feedback-2026-12-08-spells-market]] · [[feedback-2026-12-14-arena-combat-and-mythic-spells]]
