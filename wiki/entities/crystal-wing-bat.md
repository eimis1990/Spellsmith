---
type: entity
tags: [enemies, balance, combat]
aliases: [Crystal-Wing Bat, Crystal Wing Bat, Bat]
updated: 2026-12-13
reviewed: true
---
# Crystal-Wing Bat

A dark-furred bat with wings of cyan and lilac crystal: Mission 3's flyer. It never holds still, circling the player, and strikes with ultrasound, dives and dropped spore pods.

## Current design

Code: `Types.CrystalWingBat` in `EnemyService.luau`, `Brains.CrystalWingBat` in `EnemyBrains.luau`, `crystalWingBat` in `EnemyAnimation.client.luau`. The model and its rig: [[mission-3-enemies]]. Shared rules: [[enemy-behavior]].

| Stat | Value |
|---|---|
| Health | 100 |
| Speed | 15 |
| Aggro radius | 46 (40 for the chest's guards); the [[enemy-behavior|alarm]] calls it to others' fights |
| Attack range | 26 |
| Attack cooldown | 2.2 s |
| XP / coins | 30 / 13 ([[progression]]) |
| Resists | Wind, 50 % and never pushed by it: it rides the wind. Its attacks are Arcane |
| Body | radius 2.6, root 3 × 3 × 3; its art flies 6.5 studs over the root (`fly`); a collider at the body's height that blocks nobody, there to be clicked ([[combat-and-controls]]) |

**Flying**: the bat's root walks the ground like every enemy (a Humanoid; spells hit by 2D distance, so height does not matter), and its model hangs 6.5 studs above it, bobbing. It moves round the player on a ring of 12 to 20 studs, now and then turning the other way.

**Attacks**

| Pattern | When | What |
|---|---|---|
| Sonic Screech | most casts | Wings spread and held, head thrust out (0.55 s): a band 6 wide and 26 long towards the player fills over 0.75 s, then rings of sound fly down it, 15 damage |
| Dive Bomb | the player 10 to 26 studs away, at most every 7 s | It climbs with its wings high for 0.9 s, then swoops down through the player along a band 5 wide, 20 damage and an 8-stud shove |
| Spore Pods | every third cast | A hard pump of the wings: three glowing pods fall in a row across the player (circles of 4.5 at 1.0, 1.2 and 1.4 s), 12 each |

**Motion**: the wings beat fast (the inner bones lead, the tips follow), the body rises as they come down, and it drifts on the air; it leans into its flight and its tail streams. Its eyes glow cyan and its wings lilac to cyan, with crystal dust trailing from the tips.

Seven in Mission 3: two in the Spore Marsh, three in the Crystal Caverns' halls, two guarding the third key in the rune chamber ([[mission-3-map]]). The [[crystalline-spore-behemoth]] calls two when it roars.

## Decisions

- **2026-12-13 — A flyer as a floating model over a walking root.** *Why:* every enemy's hits, territory and pushes work by 2D distance on the ground; lifting only the art keeps all of that, and the owner's "dive-bombs players from above" is a pose plus a charge. *Instead of:* real flight with its own physics, which nothing else in the game supports.
- **2026-12-13 — Resists Wind.** *Why:* it rides the wind ([[enemy-behavior]]).
- **2026-12-13 — Notices from further, and the alarm calls the others.** Territory 38 → 46 studs, the chest's guards' 30 → 40. *Why:* the owner: enemies "fights me one at the time or they have small area where I have to go close to them in order them to notice me" ([[feedback-2026-12-13-mission-2-map-rebuild]], [[enemy-behavior]]). *Instead of:* each enemy fighting alone from its old radius.

## Related

[[mission-3-enemies]] · [[enemy-behavior]] · [[mission-3-map]] · [[crystalline-spore-behemoth]]
