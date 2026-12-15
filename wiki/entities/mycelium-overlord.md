---
type: entity
tags: [enemies, balance, combat]
aliases: [Mycelium Overlord, Overlord, Mission 2 boss, Mushroom boss]
updated: 2026-12-15
reviewed: true
---
# Mycelium Overlord

Mission 2's boss: a 22-stud giant with a mushroom cap for a head, a tree trunk's body, crystal claws and a glowing heart crystal. It waits on the dais in the middle of the sanctum, past the Boss Gate; defeating it completes the mission ([[missions]]).

## Current design

Code: `Types.MyceliumOverlord` in `EnemyService.luau`, `Brains.MyceliumOverlord` in `EnemyBrains.luau`, `overlord` in `EnemyAnimation.client.luau`. The model and its rig: [[mission-2-enemies]]. Shared rules: [[enemy-behavior]].

| Stat | Value |
|---|---|
| Health | 1,500; full again when a player on the run falls |
| Speed | 6 |
| Aggro radius | 64 (the sanctum's ring) |
| Attack cooldown | 3 s, 2.25 s below half health |
| XP / coins | 350 / 160 ([[progression]]) |
| Crowd control | Durations × 0.25; cannot be pulled or pushed |
| Resists | Nature, 50 % and never poisoned: it is the mire's own growth |
| Body | radius 5, root 10 × 21.6 × 8; colliders: a body 8.5 × 10 × 7 and two legs (none round the cap) |

**Attacks**: a cycle of four, and five below half health

| Pattern | What |
|---|---|
| Claw Sweep | When a player is within 13 studs: on the cycle's first step, and half the time on the others but the Nova. Its right claw winds back for 1.1 s and sweeps across, a circle of 12 centred 8 studs in front of it, 34 damage |
| Spore Rain | Arms raised, head back, the cap shaking out spores: for every player, a pod falls on them (circle of 7, 1.4 s) and two more within 15 studs (circles of 6, 1.7 s), 22 damage each |
| Root Eruption | Claws raised and driven into the ground in a squat: three lines of roots, 6 studs wide and 46 long, towards the player and 24° either side, filling over 1.3 s (the side ones 0.15 s later), then roots burst up along them, 26 damage |
| Summon | Arms spread: two [[venom-spitter|Venom Spitters]] rise from rings of spores 13 studs away (at most four of its minions at once; with four it rains instead) |
| Mycelium Nova | Below half health only: a deep crouch with its arms crossed for 1.8 s while a circle of 26 round it fills, then it flings its arms wide, 30 damage to everyone still inside |
| Roar | Once, at half health: head and cap thrown back, arms out, a violet shockwave and a heavy shake; it calls two [[spore-shaman|Spore Shamans]] and attacks a quarter faster from then on |

Its summoned minions do not count towards the mission's tally and vanish when it falls, as the Guardian's slimes do.

**Motion**: slow, heavy strides; its cap trails on a spring; the heart crystal beats (a double pulse a second or so) and flares during the Nova and the roar.

**The boss reveal**: when a player steps into the sanctum and the gate seals behind them, the cinematic's "NO ESCAPE" shot is followed by a push in on the Overlord as it roars, captioned "MYCELIUM OVERLORD" and "Lord of the Whispering Mire" ([[missions]]). The roar is played on that player's client only.

**In the endless tower** (since 2026-12-15): the boss of stage 20 of each lap; since the evening of 2026-12-15 it walks out of its lair, a big cave in its arena's west wall (mouth 18 × 30), as its three minions, the theme's first enemy, come out of the two caves on the east side, then makes for the middle; at the stage's strength (×1.27 at stage 10, ×1.57 at 20, ×1.87 at 30), owned by the player who entered; its summons are theirs and never take them past 8 enemies ([[endless-tower]]).

## Decisions

- **2026-12-13 — Phases: a roar at half health that adds the Nova and minions.** *Why:* a boss fight should change as it goes; the roar also tells the player they are halfway. *Instead of:* one cycle from start to end, like the [[crystal-guardian]].
- **2026-12-13 — Health 1,500.** *Why:* about 38 s of unbroken casting at Mission 1's rate (40 damage a second from mana); Mission 2 players carry better wands. A first guess ([[open-questions]]). *Instead of:* the Guardian's 1,000.
- **2026-12-13 — Resists Nature.** *Why:* it is the mire's growth ([[enemy-behavior]]).
- **2026-12-13 — A boss reveal in the seal cinematic.** *Why:* the owner: "make sure we show cut scene for boss like we do for mission 1 boss"; Mission 2 had the gate's two cinematics but never showed its boss. *Instead of:* the gate shots alone.
- **2026-12-15 — It is the tower's boss of stage 20 of each lap.** *Why:* the three bosses the game has cover stages 10, 20 and 30 at launch ([[endless-tower]]). *Instead of:* seven new bosses first.
- **2026-12-15 — In the tower it walks out of a lair.** *Why:* the owner wants the enemies to come out of holes in the walls, not appear ([[feedback-2026-12-15-tower-changes]]). *Instead of:* standing in the middle of its arena as the player came in.

## Related

[[mission-2-enemies]] · [[enemy-behavior]] · [[missions]] · [[mission-2-map]] · [[crystal-guardian]]
