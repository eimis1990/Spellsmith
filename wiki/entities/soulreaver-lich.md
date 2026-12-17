---
type: entity
tags: [enemies, balance, combat]
aliases: [Soulreaver Lich, SoulreaverLich, Lich, Crypt boss, stage 60 boss, last boss, Crypt Wraith, CryptWraith]
updated: 2026-12-17
reviewed: true
---
# Soulreaver Lich (and the Crypt Wraith)

The endless tower's last boss, of stage 60 (the Crypt's tenth arena, [[endless-tower]]): a 24-stud horned skeleton lord in a tattered violet robe that ends in green ghost-flame, chains looped from its shoulders to its wrists and two soul lanterns hanging from its pauldrons. It floats. Its great attack is the one the owner asked for: huge green fireballs. Its lesser kin, the **Crypt Wraith**, is the same lich at a third of the size (8 studs): the Crypt's caster, keeping its distance and throwing bolts of soulfire.

## Current design

Code: `Types.SoulreaverLich` and `Types.CryptWraith` in `EnemyService.luau`, `Brains.SoulreaverLich` and `Brains.CryptWraith` in `EnemyBrains.luau`, `soulLich` in `EnemyAnimation.client.luau` (the Wraith is posed by it too: its rig's `ArtKind`), the soulfire effects in `SpellEffectsController.luau` (`soul`, `graves`, `soulnova`, `soulbeam`, the `greenfire` and `soulbolt` shots, the `soulfire` patch, `enemyCharge`). The model, rig and materials: [[tower-enemies]]. Shared rules: [[enemy-behavior]]. First guesses, to be tuned ([[open-questions]]).

| Stat | Soulreaver Lich | Crypt Wraith |
|---|---|---|
| Health | 5,600 (×2.77 at stage 60: 15,512) | 340 |
| Speed | 6.5 | 10 |
| Aggro / attack range | 96 / 18 | 48 / 30 (it backs off inside 11) |
| Attack cooldown | 2.6 s, 1.95 s below half health | 2.4 s (its slash 1.92 s) |
| XP / coins | 1,000 / 420 | 70 / 28 |
| Crowd control | durations × 0.25; cannot be pulled or pushed | full |
| Resists | Shadow and Frost (takes 50 % of each): undead, the grave's cold its own | Shadow (50 %) |
| Its attacks | Shadow | Shadow |
| Body | radius 5.5, root 9 × 23.6 × 7; colliders: the robe 9 × 11 × 7, the body 10 × 11 × 6 | radius 2.2, root 3.4 × 8 × 3 |

**The Lich's attacks**: a cycle of five, six below half health

| Pattern | What |
|---|---|
| Reaper's Sweep | A player within 14: on the cycle's second step, and 40 % of the time on the others but the Requiem. The right claw drawn back for 0.9 s and raked across: a circle of 11 centred 7 in front, 40 |
| Soulfire Orb | Both hands raised while a huge green fireball swells over them for 1.4 s; then it falls on the player (1.1 s flight, a circle of 9), 44, in a great burst with two shockwaves and a heavy shake, and leaves soulfire burning (radius 7) for 4 s, 5 a tick. Below half health three at once: the player and 12 studs to either side, 0.25 s apart |
| Grasping Graves | Hands raised, then driven down, claws open: for every player, bony hands claw up under them (circle of 6, 1.3 s), holding (slowed 1.5 s), and under two spots within 14 studs (circles of 5, 1.5 to 1.9 s), 32 each |
| Soul Beam | Chest thrust out, arms back, sweeping from its left to its right: three beams of soulfire from its chest down lines 5 wide and 54 long, 17° apart, at 1.0, 1.35 and 1.7 s, 34 each |
| Raise | Arms lifted palms up: two Crypt Wraiths 14 studs away (at most three minions; with three it sends graves instead) |
| Requiem | Below half health only: hunched, arms crossed, for 2 s while a circle of 30 round it fills, then souls burst out of it in a ring, 46 |
| Blink | A player within 8 (at most every 9 s): it vanishes in green fire and reappears 26 studs away |
| Roar | Once, at half health: head back, arms out; it raises two more Crypt Wraiths and attacks a quarter faster from then on |

**The Wraith's attacks**: Soul Bolt (within 30: the right hand thrust out, a bolt of green soulfire, 0.6 s, 0.5 s flight, a circle of 3.5, 20); Grave Slash (within 7: a quick rake of the right claw, 0.5 s, a circle of 5 centred 4 in front, 22).

**Motion**: it floats a little off the floor, bobbing slowly; its robe trails behind as it drifts and ripples; its lanterns swing from their hooks and flicker; green wisps rise from its hem and its horns; its eyes and ribs blaze when it casts.

**In Mission 4** (since 2026-12-17, [[mission-4-map]]): the mission's goal, at strength 1 (5,600 health): its fall completes the run (`Config.Missions[4].boss`). It waits asleep in its circle in the sanctum (its marker's `Asleep`) until the gate seals behind a player; the seal's cinematic pushes in on it as the server wakes it with a roar (`roarColor`, soul green: a green shock ring) and the client poses the roar with a green burst; it holds still until the camera is back with the player, and attacks from then on. After a wipe it sleeps again in its circle. Its summoned wraiths vanish when it falls; a boss pays 20 essence.

## Decisions

- **2026-12-16 — The last boss, of stage 60.** *Why:* the owner's six bosses ("then last boss could just shoot epic green fire bals"); the Crypt closes the tower's first lap. Recorded on [[endless-tower]].
- **2026-12-16 — Epic green fireballs as its signature.** *Why:* the owner asked for exactly that; it gathers in its hands first (the swelling orb), so a player sees it coming, and its landing is the tower's biggest. *Instead of:* the scythe of the concept art, which the model does not hold.
- **2026-12-16 — The Crypt Wraith is the Lich at a third, not a seventh model.** *Why:* the concept sheet's Crypt Skitterer came without a model; a lesser lich in the same robe reads as its servant. *Instead of:* a Mission enemy in the Crypt.
- **2026-12-16 — The orb a deeper green, its burst lighter.** The swelling ball and the flying orb are a deep green (50, 215, 110) more see-through, their flames' hearts pale green, and a big burst's flames add up less. *Why:* in the first playtest the orb read as a white disc and its landing whited out the screen: a large bright Neon ball and many near-white flame tongues bloom to white; the owner asked for green fireballs. *Instead of:* the pale green ball with a white heart.
- **2026-12-17 — Mission 4's goal, asleep until the seal.** *Why:* the owner wanted the new bosses in Mission 4, and the Lich, the strongest, ends it; asleep, it is in its circle when the cinematic shows it, and does not attack a player the cinematic holds still. *Instead of:* awake from the start of the run, which beamed the player during the cinematic in the first test.

## Related

[[tower-enemies]] · [[endless-tower]] · [[enemy-behavior]] · [[cinder-scamp]] · [[frost-shardling]] · [[feedback-2026-12-16-tower-to-sixty]] · [[mission-4-map]]
