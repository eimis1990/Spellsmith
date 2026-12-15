---
type: concept
tags: [enemies, combat]
aliases: [Enemy behavior, Enemy AI, Aggro, Telegraphs, Safe lobby]
updated: 2026-12-15
reviewed: true
---
# Enemy behavior

The rules every enemy shares. Each type's numbers and special moves are on its own page: [[green-slime]], [[frost-slime]], [[armored-golem]], [[crystal-guardian]], [[training-dummy]], and Mission 2's [[venom-spitter]], [[spore-shaman]], [[mire-brute]] and [[mycelium-overlord]] ([[mission-2-enemies]]).

## Current design

Code: `EnemyService.luau`. The AI runs every 0.15 s on the server.

The server moves invisible collision bodies and timestamps melee, slam, rain and summon. A client poses each nearby rig every simulation frame, blending strides with actual travel and jelly deformation with vertical motion. The existing hit radii, health, cooldowns and server damage drive combat. [[animated-forest-path-enemies-2026-12-08]]

**Territory and targeting**

- Every enemy has a home (its spawn marker) and an aggro radius around it.
- Movement: most walk; slimes hop as they glide; the [[venom-spitter]] leaps (since 2026-12-13: it moves only in the air and stops dead where it lands, `leap` in `moveToward`).
- It targets the nearest living player who is inside that territory. With no target it walks home.
- An enemy hit by a player is provoked for 6 s and chases that player even outside its territory, up to 2.5 × its aggro radius from home.
- **The alarm** (since 2026-12-13, `alarm` in `EnemyService.luau`): an enemy that spots a player, or is hit by one, calls every other enemy within 48 studs of it (and less than 20 above or below) and every guard of the same chest (`GuardKey`), whatever the distance. They are provoked by that player for 10 s and come to fight together. While it keeps fighting it calls again every 3 s, so they stay until the fight ends; each enemy calls at most once a second. Calls chain: a called enemy that reaches the player calls its own neighbours. A called enemy still gives up beyond 2.5 × its aggro radius from home. Mission 1's enemies (Green and Frost Slimes, the Armored Golem, the Crystal Guardian; `gentle` in their `Types`) neither call nor answer, so the first mission stays gentle, and that includes Mission 2's Green Slimes. A sleeping boss is never called.
- The [[lobby]] has no enemies and is walled, so nothing can chase a player into it.
- A spawn marker may carry an `Aggro` attribute that overrides the radius for its first spawn only. Missions 2 and 3's chest guards use it: 40 studs (`build_mission2.luau`, `build_mission3.luau`); the Mycelium Overlord's marker gives its own 64.
- Aggro radii of Missions 2 and 3 since 2026-12-13: Venom Spitter 42, Spore Shaman 44, Mire Brute 44, Crystal Crawler 44, Spore Stalker 44, Crystal Wing-Bat 46 (34 to 38 before).

**Attacks**

- Melee enemies hit when in range, on a per-type cooldown.
- Area attacks are telegraphed: a red disc on the ground with an inner disc that fills during the windup. Players still inside when it fills take the damage. If the attacker dies first, no damage is dealt.
- Since 2026-12-13 a telegraph is drawn and checked on the floor under its spot (a ray from just above it: Mission 2 has terraces from 0 to 16 studs), and it hurts only players within a band of height round that floor, from 4 studs below to 10 above. Until then every telegraph sat at y 0 and hit anyone above or below it. Its inner disc may be tinted by kind: a shot's landing (orange; its impact is the shot's own), a bloom (violet), falling spores (cyan, a pod drops onto it), a nova (pink, a ring sweeps out), roots and a charge on lines.

**Brains** (Missions 2 and 3, since 2026-12-13; `EnemyBrains.luau`)

An enemy type with a `brain` hands its whole turn to it while it has a target and is free to act; the server step still does territory, statuses, pushes and pulls, and walking home. The brains share helpers from `EnemyService.luau`:

| Helper | What |
|---|---|
| Line telegraph | A band `width` wide that fills from its start to its end (`telegraphLine`), then hurts who is on it |
| Lobbed shot | The landing circle shows at once; after the windup the shot leaves the enemy's `muzzle` and arcs there (`enemyShot`: a venom glob, a spore orb, a boulder); it lands even if its enemy fell meanwhile |
| Hazard | A patch that hurts who stands in it every 0.5 s for its time (the venom puddle) |
| Charge | A rush down a line, cut short before a drop or a wall; players hit are shoved aside on their own client (`shove`, as in the Battle Arena) |
| Blink, heal, summon | A move to a clear spot on the same floor with no wall between; a share of an ally's health after a stream of motes; minions in a ring, counted as the summoner's |
| Facing and safe moves | An enemy turns to its target as it attacks; a brain's enemy never walks off a ledge (the floor 2.5 studs past its body must be no more than 3.5 lower), so it cannot be drawn off its terrace; since 2026-12-13 that floor is found through water, so it never wades into a pond (Mission 3's marsh) |
| Spore clouds and slows (since 2026-12-13) | `cloud`: a circle warns, then a cloud hangs for its time, hurting who stands in it every 0.5 s and slowing them for a second after each tick; `slow`: players slowed for a time. A slowed player walks at 13.5 instead of 24 (`Config.SlowedWalkSpeed`; 9 instead of 16 until 2026-12-14), like the Frost Slime's chill, and the HUD shows "Spored" ([[spore-stalker]]) |
| Hits that act after (since 2026-12-13) | A circle or a line can hand the players it hit to the brain (the Spore Stalker's Root Snare holds them) |
| Flyers (since 2026-12-13) | A type with `fly` hangs its model that many studs over its walking root; a collider marked as a ghost is there to be clicked and blocks nobody ([[crystal-wing-bat]]) |
| A guard (since 2026-12-13) | While `guardUntil` lasts, every hit deals the type's `guard` share ([[crystal-crawler]]) |
| A sleeping boss (since 2026-12-13) | A type with `awaken` spawns `Dormant` and does nothing until `EnemyService.awaken` wakes it with its cinematic (immune meanwhile), or a hit wakes it with a short roar; when a player on the run falls it is healed and sleeps again at home ([[crystalline-spore-behemoth]]) |

**Spawning on the floor**: since 2026-12-13 an enemy stands on the floor found under its marker (or a summoner's ring), and its home keeps that height. Until then it was placed as if the ground were at y 0, which Mission 1's is.

**Resistances**

Code: `resist` in each entry of `Types`, `EnemyService.damage` and `EnemyService.applyStatus`.

Every enemy partly resists one element ([[elements]]), by what it is made of. A resisted element deals only a share of its damage and its status effect does not apply at all ([[status-effects]]). Nothing is fully immune.

| Enemy | Resists | Damage taken | Never | Why this element |
|---|---|---|---|---|
| [[green-slime]] | Lightning | 50% | stunned | Wet jelly: the shock runs through it into the ground |
| [[frost-slime]] | Frost | 25% | slowed | It is ice |
| [[armored-golem]] | Fire | 50% | set burning | Stone and plate do not burn |
| [[crystal-guardian]] | Frost | 50% | slowed | Crystal is as cold and hard as ice already; its spines are ice blue |
| [[venom-spitter]] | Water | 50% | soaked | A toad: water runs off it |
| [[spore-shaman]] | Arcane | 50% | – | A mage: raw magic washes over it |
| [[mire-brute]] | Earth | 50% | cracked | It is made of stone |
| [[mycelium-overlord]] | Nature | 50% | poisoned | It is the mire's own growth |
| [[crystal-crawler]] | Earth | 50% | cracked | Granite plates |
| [[spore-stalker]] | Nature | 50% | poisoned | A walking spore garden |
| [[crystal-wing-bat]] | Wind | 50% | pushed by it | It rides the wind |
| [[crystalline-spore-behemoth]] | Earth and Nature | 50% each | cracked or poisoned | Crystal and stone, crowned in spores |

- **Their attacks have elements** (since 2026-12-13, `element` in `Types`, `EnemyService.luau`): Green Slime Nature, Frost Slime Frost, Armored Golem Earth, Crystal Guardian Arcane, Venom Spitter Nature, Spore Shaman Nature, Mire Brute Earth, Mycelium Overlord Nature, Crystal Crawler Earth, Spore Stalker Nature, Crystal-Wing Bat Arcane, Crystalline Spore Behemoth Arcane. Every hit on a player (a bite, a slam, a telegraphed circle or line, a lobbed shot, a puddle's tick, a charge) passes its enemy's element to `ProgressionService.defense`, where the player's [[wizard-capes|wizard cape]] takes its resistance to that element off ([[wizard-capes]]). Without a cape that resists it, nothing changes.
- The player is told three ways: the enemy's plate says "Resists Frost" under its health bar, in the element's colour; a resisted hit's number is grey and says "resist" ([[effects-and-audio]]); and the HUD's boss bar says it under the bar ([[hud-and-spellbook]]).
- Each element has a place in Mission 1. Fire, the only element at the start, is right for both slimes and the Guardian. Frost, unlocked after one defeat, is wrong for the Frost Slimes and the Guardian and right for the golems. Lightning, unlocked after twelve, is right for the golems and the Guardian and wrong for the slimes the Guardian summons.
- A wand stores three spells and there are three elements, so a player can carry one of each and pick by enemy.
- The training dummy resists nothing.

**Health, as time to kill**

Casts and seconds to kill with each element's Projectile and nothing else, cast without a pause by a player with the first wand (damage × 1.00), mana included, no dodging. Computed from the code's numbers, not timed in play.

| Enemy | Health | Fire (22 a hit, burns) | Frost (20) | Lightning (29) |
|---|---:|---|---|---|
| [[green-slime]] | 35 | 2 casts, 0.7 s | 2 casts, 0.7 s | 3 casts, 1.3 s (15 a hit) |
| [[frost-slime]] | 90 | 4 casts, 2.0 s | 18 casts, 11.1 s (5 a hit) | 4 casts, 2.0 s |
| [[armored-golem]] | 200 | 19 casts, 11.7 s (11 a hit) | 10 casts, 5.8 s | 7 casts, 3.9 s |
| [[crystal-guardian]] | 1000 | 40 casts, 25.9 s | 100 casts, 64.3 s (10 a hit) | 35 casts, 22.1 s |

- Mana limits what any spell can do over a long fight: 12 mana a second buys about 40 damage a second, whatever is cast ([[mana-and-cooldowns]]). So a boss's health is close to a fight length: 1000 is about 26 s of unbroken casting, and more once the player dodges and clears the summoned slimes.

**Life cycle**

- Enemies do not respawn. A mission's enemies spawn at their homes when a run of it begins, one for each marker, and one that falls is gone until the next run ([[missions]]). Until 2026-12-08 they came back at home after a per-type delay (4 to 30 s).
- When a player on a run dies and comes back, a boss that is still standing is at full health again.
- The training dummy stands from the moment the server starts and cannot fall ([[training-dummy]]).
- A kill credits every player who damaged the enemy ([[progression]]).
- Enemies move with a Roblox Humanoid owned by the server. Slow and stun are applied through walk speed ([[status-effects]]).
- A plate floats above each enemy (since 2026-12-15, [[feedback-2026-12-15-continue-and-plates]]): its name in white with a dark outline and nothing behind it, and under it a thin rounded bar with "hp / max", green at half its health or more, orange under half, red at a fifth or less (`HEALTH_BANDS`, `showHealth`), and under the bar what the enemy resists, in that element's colour ("Resists Frost"). Its rows in studs: name 0.46 (a boss's 0.62), bar 0.3 (0.42), resists 0.3; 1.15 times the enemy's width, at least 3.6 (a boss's 0.9 times). It scales with the enemy and hides beyond 110 studs (`healthBar` in `EnemyService.luau`). Until then the name sat on a dark pill over a bar half as tall again, red (a boss's violet) whatever the health, 1.6 times the enemy's width, at least 5. In Studio the `Market` action "devHurt" (a share) sets the player's own enemies' health, for the checks. Enemies have no levels, so the concept's "Lv. 1" is not shown ([[gui-concepts-2026-12-07]]).
- **The first-run guide's hold** (2026-12-11 to 2026-12-12, history): enemies neither notice nor hurt a player whose `GuideHold` attribute is set, while Mission 1's first-run guide waits for them to press a button; the server sets it for at most 30 s at a time and never once the guide is done ([[onboarding]]). Removed on 2026-12-12 with the guide's cards: enemies notice every player again ([[onboarding]]).

**Owned enemies** (since 2026-12-15, the [[endless-tower]]): an enemy spawned with an owner (`opts.ownerId`, a player's UserId; the model's `Owner` attribute) chases, hurts, slows, alarms and heals for its owner alone, is hit only by their spells and pays only them, and its summons are its owner's (`EnemyService.shared`, `owned[userId]`, `targets(userId)`, `mine`, `removeOwned`, `onOwnedDeath`, `ownedCap`). Its events go to its owner's client alone, and every other client removes it from its world. A mission's calls (`clear`, `banishMinions`, `healBosses`, `awaken`, the peace after a boss) leave owned enemies alone. **Strength** (`opts.strength`, `e.strength`): multiplies an enemy's health (`e.maxHp`), every hit it deals, and its coins and XP; its summons inherit it; a boss's half-health phase reads `e.maxHp`. Owned enemies' parts are in the collision group `TowerEnemy`, which collides with the map only, and not with `TowerDoor` either, the invisible doors in the tower's cave mouths that keep wizards out (since the evening of 2026-12-15). **Out of a cave**: a tower stage's enemy appears inside its cave and its home is first the point 10 studs out of the cave's mouth, then, 2.6 s later, its place on the ring round the arena's middle (`TowerService`'s `release`), so it walks out before it holds its ground; a player inside its territory meanwhile is chased at once ([[endless-tower]]).

## Decisions

- **2026-12-07 — Humanoid-based enemies.** *Why:* smooth replicated movement and speed-based slow and stun for free. *Instead of:* moving anchored parts from the server, which looks choppy.
- **2026-12-07 — Territory-based aggro.** *Why:* enemies should not chase a player across the map.
- **2026-12-07 — One greeter slime and a short aggro radius for the rest.** In playtest three slimes rushed the spawn pad, an idle player died in about 20 seconds, and players were attacked while using the spellbook. *Instead of:* all starting slimes rushing. Greeter superseded on 2026-12-07: players now spawn in the walled [[lobby]] and the first slimes are visible through its gate; the short aggro radius stays.
- **2026-12-07 — The lobby replaces safe zones.** *Why:* one walled hub is simpler and safer than keeping spots outside every territory ([[level-structure]]).
- **2026-12-07 — Being hit provokes.** *Why:* with short aggro radii, shooting enemies from outside their territory would otherwise be free.
- **2026-12-07 — Enemy plates in the GUI's style.** Name pill plus a rounded bar with hit points as numbers, in the HUD's fonts. *Why:* the owner's HUD concept shows plates like this. *Instead of:* a bare bar. *Superseded on 2026-12-15 by "A compact plate, its bar's colour by health" below.*
- **2026-12-07 — Telegraphed area attacks.** *Why:* the brief asks for clear ground indicators and dodgeable patterns.
- **2026-12-08 — Every enemy partly resists one element.** Green Slime: Lightning. Frost Slime: Frost, as before. Armored Golem: Fire. Crystal Guardian: Frost. The owner asked that each enemy be partly immune to some kind of spell, by what it is, "so players wouldn't just shoot spells randomly", and left the choice to Claude ([[feedback-2026-12-08-enemy-health-and-resistances]]). *Why these:* each follows from what the enemy is made of, and together they give all three elements an enemy to avoid and an enemy to use them on inside Mission 1. The golem resists Fire so that Fireball, which carries a new player through the slimes, stops being the answer and Frost, until then the weaker element, gets its use. The Guardian resists Frost and not Lightning so that the rune unlocked just before it is worth using on it, and Fire, which every player has, still works. *Instead of:* a resistance to behaviors or modifiers; a Guardian that resists Lightning, which would have left Lightning without a target on a first run; weaknesses (extra damage), which were not asked for ([[open-questions]]).
- **2026-12-08 — New resistances are half damage; the Frost Slime keeps its quarter.** *Why:* half is plain in the numbers (11 where 22 was) without making the wrong spell useless, which is what "not full immunity but partly" asks for. The Frost Slime's quarter is the brief's lesson and stays ([[frost-slime]]).
- **2026-12-08 — A resisted element's status effect does not apply.** One rule for every enemy, in place of the per-enemy list of immunities, which only the Frost Slime used. *Why:* "resists Frost" should mean one thing a player can learn: less damage and no slow.
- **2026-12-08 — The plate says what the enemy resists.** *Why:* without it the only way to find out is to waste casts; with it the choice is made before the fight. In the element's colour, so it reads at a glance.
- **2026-12-08 — Health for a first mission: the slimes stay, the golem 260 → 200, the Guardian 1500 → 1000.** The owner asked whether the health suits a first mission, which "shouldn't be too hard to pass" ([[feedback-2026-12-08-enemy-health-and-resistances]]). *Why:* the slimes fall to two and four Fireballs, which is right for the first enemies. The golem now resists the element a new player has used all mission; at 200 it falls to Frost in about as long as it fell to Fireballs at 260 (5.8 s against 6.5 s). The Guardian at 1500 took 39 s of unbroken Fireballs, about a minute with dodging and its slimes, and a death resets it; 1000 is 26 s. Claude's call from the numbers above; not timed with a human player.

- **2026-12-13 — Brains for Mission 2's enemies.** Each new type picks among two or more attacks by distance and state, on shared helpers. *Why:* the owner asked that every enemy have "interesting attacks with at least 2 patterns". *Instead of:* the one melee hit or slam of Mission 1's types, kept for them.
- **2026-12-13 — Telegraphs and spawns follow the floor.** *Why:* Mission 2's terraces: at y 0 a circle was drawn under the terrace and an enemy placed inside it. *Instead of:* the flat-ground assumption.
- **2026-12-13 — Mission 2's enemies never walk off a ledge.** *Why:* a toad backing away or a brute chasing would fall off its terrace and leave its wing. *Instead of:* Mission 1's free walking, on flat ground.

- **2026-12-13 — Enemies' attacks have elements.** Each type's by what it is (slimes and the mire's creatures Nature, frost Frost, stone Earth, the crystal boss Arcane). *Why:* the [[wizard-capes]] resist elements ([[feedback-2026-12-13-ten-capes]]); without elemental attacks their resistances would only count in the Battle Arena. Mission 2's three Nature enemies make the Wildwood Mantle the cape for the mire. *Instead of:* resistances that count only against players' spells.

- **2026-12-13 — Spore clouds slow players; a flyer is a model over a walking root; a boss can sleep.** For Mission 3's enemies ([[mission-3-enemies]]). *Why:* the owner's lineup asked for clouds that "damage and slow", a flyer that dive-bombs, and a boss that shows off in its cinematic; each is a small helper the brains share. *Instead of:* special cases inside one enemy.
- **2026-12-13 — The alarm: enemies fight together.** An enemy that spots or is hit by a player calls the others within 48 studs and its chest's other guards, for 10 s, again every 3 s while it fights; Missions 2 and 3's enemies notice from 42 to 46 studs, chest guards from 40. *Why:* the owner: "when I come to take a key it feels like enemies fights me one at the time or they have small area where I have to go close to them in order them to notice me" ([[feedback-2026-12-13-mission-2-map-rebuild]]). A single call let the others wander home after 10 s while the first still fought; calling again while fighting keeps the group together. Mission 1 keeps its lone, short-sighted enemies for new players. *Instead of:* a much larger aggro radius, which would pull enemies across walls and terraces; and a call to the whole map.
- **2026-12-15 — Enemies can have an owner, and a strength.** *Why:* the endless tower's private stages ("A: tag and hide", the owner's choice) and its stages that grow stronger; every type and boss keeps its behaviour, and missions use the same code ([[endless-tower]]). *Instead of:* numbers on the server and models on each device (approach B), kept as the fallback.
- **2026-12-15 — A tower enemy's home moves: the cave's mouth first, then its place on the ring.** *Why:* the enemies come out of caves ([[feedback-2026-12-15-tower-changes]]); a home straight out of the mouth walks them out through it before they turn for their places. *Instead of:* the ring from the start, which would scrape them along the cave's sides.
- **2026-12-15 — A compact plate, its bar's colour by health.** The name without a pill; a thinner, narrower bar, green from full to half, orange under half, red at a fifth or less. *Why:* the owner: "name wouldn't have that pill background and lifes bar should be more compact and start with green color when it's less than 50% hp left then it becomes orange", then "do red for HP when it's 20% or less" ([[feedback-2026-12-15-continue-and-plates]]); plates of enemies side by side overlapped. *Instead of:* the dark name pill and a red bar whatever the health.

## Related

[[status-effects]] · [[mission-1-forest-path]] · [[mission-2-enemies]] · [[lobby]] · [[combat-and-controls]]
