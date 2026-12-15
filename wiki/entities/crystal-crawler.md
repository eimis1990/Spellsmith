---
type: entity
tags: [enemies, balance, combat]
aliases: [Crystal Crawler, Crawler, Crystal tortoise]
updated: 2026-12-13
reviewed: true
---
# Crystal Crawler

A tortoise of granite plates and glowing cyan quartz spines: Mission 3's armoured tank. It charges, fires razor shards, bites up close, and when it is battered it curls behind its spines and then bursts them outward, so a player has to read it and back off rather than stand and trade.

## Current design

Code: `Types.CrystalCrawler` in `EnemyService.luau`, `Brains.CrystalCrawler` in `EnemyBrains.luau`, `crystalCrawler` in `EnemyAnimation.client.luau`. The model and its rig: [[mission-3-enemies]]. Shared rules: [[enemy-behavior]].

| Stat | Value |
|---|---|
| Health | 300 |
| Speed | 8 |
| Aggro radius | 44 (40 for the chest's guards); the [[enemy-behavior|alarm]] calls it to others' fights |
| Attack cooldown | 2.6 s (0.7 of it after a bite) |
| XP / coins | 55 / 24 ([[progression]]) |
| Crowd control | Durations × 0.5; cannot be pulled or pushed |
| Resists | Earth, 50 % and never cracked: granite plates. Its attacks are Earth |
| Body | radius 3.4, root 6.4 × 6.2 × 7.2, one collider 6.2 × 5 × 7 |

**Attacks** (the server picks by distance)

| Pattern | When | What |
|---|---|---|
| Crystal Charge | the player 13 to 30 studs away, at most every 8 s | 0.8 s crouch, head low, then a rush down a line 7 wide through the player (cut short before a drop or a wall), 26 damage and a 12-stud shove |
| Shard Volley | the player within 30 and the attack ready | Back arched and spines blazing for 0.8 s, then three razor shards fly nearly straight at the player and 6 studs either side (circles of 4, 0.45 s flight), 14 each |
| Crushing Bite | the player within 8 | Head drawn back with the jaw open for 0.6 s, then a lunge and a snap: a circle of 5.5, 5 studs in front, 20 damage |
| Crystal Guard | below 80 % health and hit within the last 0.5 s, at most every 11 s | It curls into its shell for 2.4 s, taking 0.3 of every hit, spines blazing brighter, then bursts them outward: a ring of crystal spikes, a circle of 10 round it, 22 damage |

**Motion**: a trot with its legs in diagonal pairs, the shell rocking and the tail swaying; in a charge the legs churn into a gallop. The spines, eyes and mouth glow cyan; the glow pulses with its breath and blazes in the volley, the guard and the burst.

Ten in Mission 3: two in the quarry's yard, two on its terrace, three guarding the second key on the headframe's ledge, one in the courtyard, one in the caverns' west hall and one guarding the third key ([[mission-3-map]]). The [[crystalline-spore-behemoth]] summons them two at a time.

## Decisions

- **2026-12-13 — A tank with a guard that punishes blind attacking.** *Why:* the owner's lineup: "frontline tank, charges players, deflects attacks, shoots razor crystal shards"; a guard that takes a third of each hit and ends in a burst is the "deflect" a player can see coming. *Instead of:* a plain damage-reduction stat.
- **2026-12-13 — Resists Earth.** *Why:* it is granite; every enemy resists one element by what it is ([[enemy-behavior]]).
- **2026-12-13 — Notices from further, and the alarm calls the others.** Territory 36 → 44 studs, the chest's guards' 30 → 40. *Why:* the owner: enemies "fights me one at the time or they have small area where I have to go close to them in order them to notice me" ([[feedback-2026-12-13-mission-2-map-rebuild]], [[enemy-behavior]]). *Instead of:* each enemy fighting alone from its old radius.

## Related

[[mission-3-enemies]] · [[enemy-behavior]] · [[mission-3-map]] · [[crystalline-spore-behemoth]]
