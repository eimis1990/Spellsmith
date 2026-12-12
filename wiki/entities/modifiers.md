---
type: entity
tags: [spells, balance]
aliases: [Modifiers, None, Chain, Echo, Rapid, Shards, Siphon, Gravity, Lingering, Overcharge, Volatile]
updated: 2026-12-12
reviewed: true
---
# Modifiers

The third of a spell's three runes. A modifier changes a spell's power and cost, or adds something after an impact lands, and makes the spell cost more. There are ten: None is owned from the start, and the other nine are bought in the [[spells-market]] from their level.

## Current design

Code: `SpellDefinitions/Modifiers.luau` (the numbers); `SpellService/Modifiers.luau` (one executor for each modifier that acts after an impact); `MaxModifierImpacts` in `Config.luau`.

| Modifier | Damage × | Mana × | Cooldown × | Effect | Price | Level |
|---|---:|---:|---:|---|---:|---:|
| None | 1.0 | 1.0 | 1.0 | Nothing extra | free | start |
| Chain | 1.0 | 1.4 | 1.25 | From the first enemy hit, jumps to up to 3 enemies within 22 studs that the impact did not hit, at 60% power | 150 | 1 |
| Echo | 1.0 | 1.3 | 1.2 | Repeats the impact at the same spot after 0.6 s at 60% power | 250 | 3 |
| Rapid | 0.75 | 0.8 | 0.6 | Faster and weaker: numbers only | 350 | 4 |
| Shards | 1.0 | 1.3 | 1.15 | Up to 4 enemies within 10 studs of the impact that it did not hit, nearest first, take 40% | 450 | 5 |
| Siphon | 1.0 | 1.1 | 1.0 | Each enemy a primary impact hits gives the caster 2 mana, 10 at most a cast | 500 | 6 |
| Gravity | 1.0 | 1.3 | 1.2 | Enemies within 10 studs of the impact walk to it for 0.6 s and cannot attack meanwhile | 600 | 7 |
| Lingering | 1.0 | 1.35 | 1.2 | A pool of the element (radius 5) stays 3 s where the impact landed, hitting everything in it for 15% every 0.5 s | 700 | 8 |
| Overcharge | 1.4 | 1.6 | 1.2 | More power: numbers only, and one tier heavier (4 at most; [[spell-tiers]]) | 900 | 10 |
| Volatile | 1.0 | 1.25 | 1.1 | Every enemy the spell's impacts kill explodes where it fell: 50% in radius 7 | 1,000 | 12 |

**Rules**

- A modifier acts after a primary impact that hit at least one enemy, never on empty ground. Behaviors that land several impacts trigger it on each.
- What a modifier hits is a secondary impact: it applies the element's status but never triggers a modifier again.
- One cast makes at most 12 modifier impacts (`Config.MaxModifierImpacts`). Each chain jump, echo, enemy struck by a shard, pool and explosion spends one. Siphon and Gravity make no impact and spend none; Siphon has its own cap of 10 mana a cast.
- **Echo** repeats over the behavior's own area: a Rain's drop radius (3.2), else the behavior's radius (Burst 10, Vortex 12, Nova 12, Orb 4.5, Meteor 9), else 6 (Projectile, Barrage, Wave, Beam). Up to 12 enemies.
- **Shards** are drawn after every hit while the cast has budget left, also when no other enemy is near; they strike the enemies picked above in one impact.
- **Siphon**'s mana reaches the caster at once (`Progression.gainMana`), up to their maximum.
- **Gravity** moves only enemies that can be pulled: golems, the Guardian and the dummy ignore it. Enemies walk at speed 15 for 0.6 s, about 9 studs, so one at the edge of the 10-stud circle stops 3 to 4 studs short of the centre (measured: 11.7 studs out to 3.7). A pull beats a push: the pull ends a push its own hit started (Wind's knockback lands first) and no push moves the enemy while it is pulled ([[status-effects]]).
- **Lingering**: a pool's six ticks hit up to 12 enemies each; a caster keeps at most 4 pools (`MaxPoolsPerPlayer`), and a new one ends the oldest. Absolute Zero's pool has radius 8 ([[ready-spells]]).
- **Volatile** explodes the enemies killed by the spell's direct impacts, not those killed by its burn or poison ticks, nor by the explosions themselves.
- Thunder Judgement's chain jumps 5 times instead of 3 ([[ready-spells]]).

How Chain and Echo combine with the first three [[behaviors]]:

| | Projectile | Burst | Vortex |
|---|---|---|---|
| Chain | Jumps from the enemy hit | Jumps from the enemy nearest the center to enemies outside the blast | Jumps on every tick to enemies outside the vortex |
| Echo | A small burst (radius 6) at the impact point | The burst again, same radius | Each tick repeats |

Name prefixes for generated names: "Chain ", "Echoing ", "Rapid ", "Shard ", "Siphon ", "Gravity ", "Lingering ", "Overcharged ", "Volatile ".

## Decisions

- **2026-12-07 — None counts as a rune.** *Why:* the brief counts 27 combinations including the neutral modifier.
- **2026-12-07 — Chain picks enemies the impact missed.** *Why:* on area spells it extends reach instead of hitting the same enemies twice.
- **2026-12-07 — Echo on a Projectile is a small area burst.** *Why:* it stays useful when the first hit killed the target, and gives the single-target spell a little splash.
- **2026-12-07 — 60% power for modifier impacts.** First guess.
- **2026-12-08 — Seven new modifiers: Rapid, Shards, Siphon, Gravity, Lingering, Overcharge and Volatile.** The numbers are Claude's proposal. *Why:* the owner asked for seven more modifiers ([[feedback-2026-12-08-spells-market]]) and answered "all good". Rapid and Overcharge are numbers only, through a modifier damage factor ([[spell-system]]). First guesses.
- **2026-12-08 — Modifiers are bought, from a level.** None is free; Chain costs 150 at level 1, and so on up to Volatile at 1,000 from level 12 ([[progression]]). *Instead of:* unlocks by defeats (Chain at the fifth, Echo at the fifteenth), which this supersedes.
- **2026-12-09 — Every modifier impact spends the budget.** A chain jump, an echo, each enemy a shard strikes, a pool and an explosion each spend one of the cast's 12. *Why:* the design keeps every modifier impact within the cast's budget; a pool spends one however many ticks it lands. *Instead of:* uncounted pools and explosions.
- **2026-12-09 — Echo repeats over the behavior's own area.** The drop radius on a Rain, the behavior's radius on an area, otherwise 6. *Why:* repeating a Rain's whole 10-stud circle for every drop that hit made each echo strike the entire rain. Claude's ruling during the build (ruling R14). *Instead of:* the behavior's radius alone.
- **2026-12-09 — Modifiers act only after an impact that hit an enemy.** No pool, pull or shards on empty ground. *Why:* every modifier keeps the meaning "after a hit", and Vortex and Rain ticks on nothing do not spend the budget. Claude's ruling (ruling R17), to revisit with the owner: a Lingering ready spell that misses shows no pool ([[open-questions]]). *Instead of:* acting after every impact.
- **2026-12-09 — Volatile explodes only the spell's direct kills.** Enemies killed by its burn or poison ticks do not explode. *Why:* damage-over-time ticks do not carry the cast. Meteor Storm explodes a little less than it could. Claude's ruling (ruling R18). *Instead of:* tracking the cast through the statuses.
- **2026-12-12 — Overcharge makes a spell one tier heavier.** `tierUp = 1`, to tier 4 at most: an overcharged Meteor, Rain, Vortex or Beam is the only forged tier 4 ([[spell-tiers]]). *Why:* Overcharge is the modifier that pours in power, and it gives a forged spell a way to the camera impact effects. Claude's call. *Instead of:* tiers that modifiers never change.

## Related

[[spell-system]] · [[spell-tiers]] · [[elements]] · [[behaviors]] · [[ready-spells]] · [[spells-market]] · [[mana-and-cooldowns]]
