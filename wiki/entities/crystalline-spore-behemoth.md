---
type: entity
tags: [enemies, balance, combat]
aliases: [Crystalline Spore Behemoth, Behemoth, Mission 3 boss, SporeBehemoth]
updated: 2026-12-15
reviewed: true
---
# Crystalline Spore Behemoth

Mission 3's boss: a 26-stud colossus of stone plates, cyan and lilac crystals, moss and spotted mushrooms, with a crown of crystals over its skull and a glowing heart crystal in its chest. It sleeps in the middle of the Boss Arena until a player passes the Ancient Runic Gate; then it wakes in a cinematic that shows off its strength. Defeating it opens the Reward Vault ([[missions]]).

## Current design

Code: `Types.SporeBehemoth` in `EnemyService.luau` (and `EnemyService.wake`, `EnemyService.awaken`), `Brains.SporeBehemoth` in `EnemyBrains.luau`, `behemoth` in `EnemyAnimation.client.luau`, the seal cinematic in `Cutscene.luau`. The model and its rig: [[mission-3-enemies]]. Shared rules: [[enemy-behavior]].

| Stat | Value |
|---|---|
| Health | 2,400; full again (and asleep at home) when a player on the run falls |
| Speed | 6 |
| Aggro radius | 96 (the arena and its stairs) |
| Attack range | 14 |
| Attack cooldown | 2.9 s, 2.175 s below half health |
| XP / coins | 500 / 220 ([[progression]]) |
| Crowd control | Durations × 0.25; cannot be pulled or pushed |
| Resists | Earth and Nature, 50 % each: crystal and stone, crowned in spores. Its attacks are Arcane |
| Body | radius 6, root 12 × 25.6 × 9; colliders: a body 11 × 12 × 8 and two legs 4.2 × 9.6 × 4.6 |

**Asleep**: it spawns kneeling on its circle, head bowed, its crystals and heart dark (the `Dormant` attribute; the painted glow is dimmed on each client). It does nothing until it wakes. Hit in its sleep (a spell through the gate's bars, say), it wakes at once with a short roar.

**The awakening** (the boss reveal): 2.1 s after the gate seals behind a player, as the cinematic's camera reaches it, the server wakes it (`EnemyService.awaken`, `MissionService`'s `AWAKEN_AT`). For 7.2 s it takes no damage and does nothing else, and the clients see it play out: its eyes and heart ignite (0.8 s, a flash and a chime), it rises, roars with its arms spread (3.0 s: a deep boom, shockwaves across the arena, a heavy shake), crystal spikes burst up in two rings round it (3.3 s), it raises both fists and slams the arena (5.8 s: a quake, a shockwave, a field of spikes, the heaviest shake). The world's effects come from the server's `awaken` events, so every player sees them; the cinematic's shots and captions are on [[missions]].

**Attacks**: a cycle of five, and seven below half health

| Pattern | What |
|---|---|
| Crystal Slam | When a player is within 16: on the cycle's first step, and 45 % of the time on the others but the Nova. Both fists overhead for 1.2 s, then down in a squat: a circle of 15 centred 7 studs in front, 38 damage, crystals bursting up across it |
| Crystal Rain | Arms to the sky, a shudder: for every player, a shard falls on them (circle of 6, 1.4 s) and three more within 16 studs (circles of 5, 1.5 to 2 s), 24 each |
| Shard Lances | The right fist raised and punched into the ground: five lines of crystal spikes fan out towards the player (5 wide, from 5 to 54 studs, 17° apart), filling over 1.15 s (0.12 s later each step out), 28 damage |
| Spore Clouds | Hunched, shoulders shaking: three spore globs per player from its back, the first on them, the others within 12 studs (circles of 6, 0.9 s flight, 10 damage), each bursting into a cloud of 8 for 5 s that hurts 5 every 0.5 s and slows |
| Summon | Arms spread: two [[crystal-crawler|Crystal Crawlers]] 15 studs away (at most three minions at once; with three it rains instead) |
| Shatter Nova | Below half health only: a deep crouch with its arms crossed and its heart blazing for 2 s while a circle of 28 round it fills, then its crystals explode outward, 34 damage to everyone still inside |
| Prism Beam | Below half health only: chest thrust out, heart blazing, it sweeps from its left to its right: three beams of light from its heart down lines 5 wide and 56 long, 18° apart, at 1.0, 1.35 and 1.7 s, 30 each |
| Roar | Once, at half health: head back, arms out, shockwaves and a heavy shake; it calls two [[crystal-wing-bat|Crystal-Wing Bats]] and attacks a quarter faster from then on |

Its summoned minions do not count towards the mission's tally and vanish when it falls.

**Motion**: slow, heavy strides with its arms swinging; the heart crystal beats with light; the crown glints; spores drift from its shoulders' mushrooms and crystal dust from its claws.

**In the endless tower** (since 2026-12-15): the boss of stage 30 of each lap, woken at once there (it sleeps until a mission's gate seals); since the evening of 2026-12-15 it walks out of its lair, a big cave in its arena's west wall (mouth 18 × 30: it is 12 × 25.6), as its three minions, the theme's first enemy, come out of the two caves on the east side, then makes for the middle; at the stage's strength (×1.27 at stage 10, ×1.57 at 20, ×1.87 at 30), owned by the player who entered; its summons are theirs and never take them past 8 enemies ([[endless-tower]]).

## Decisions

- **2026-12-13 — It sleeps until the gate seals, and its awakening is the server's.** *Why:* the owner: the boss should have a cinematic like every mission's and "show off somehow during that cut scene so it would show how strong he is"; a server-timed awakening shows every player the same rise, roar, spikes and slam, and keeps it from attacking during the cinematic. *Instead of:* Mission 2's roar played on the watching client only, while the boss could already act.
- **2026-12-13 — Health 2,400, two phases.** *Why:* Mission 3's players carry better wands than Mission 2's (the Overlord has 1,500); the second phase adds two new patterns, as the Overlord's does. A first guess ([[open-questions]]). In a playtest, the owner's level-40 save brought it from 2,400 to 106 in 16 s of casting.
- **2026-12-13 — Resists Earth and Nature.** *Why:* it is crystal on stone, crowned in spores ([[enemy-behavior]]).
- **2026-12-13 — Its glow at 1.4.** *Why:* at 2.2 it looked white all over when awake. *Instead of:* the Overlord's strength.
- **2026-12-15 — It is the tower's boss of stage 30 of each lap.** *Why:* the three bosses the game has cover stages 10, 20 and 30 at launch ([[endless-tower]]). *Instead of:* seven new bosses first.
- **2026-12-15 — In the tower it walks out of a lair.** *Why:* the owner wants the enemies to come out of holes in the walls, not appear ([[feedback-2026-12-15-tower-changes]]); the lair is sized for it, the biggest boss. *Instead of:* standing in the middle of its arena as the player came in.

## Related

[[mission-3-enemies]] · [[enemy-behavior]] · [[missions]] · [[mission-3-map]] · [[mycelium-overlord]]
