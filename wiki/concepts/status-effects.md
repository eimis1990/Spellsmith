---
type: concept
tags: [spells, enemies, combat]
aliases: [Status effects, Burn, Slow, Stun, Crack, Knockback, Soak, Poison, Daze, Drain, Crowd control]
updated: 2026-12-09
reviewed: true
---
# Status effects

Each element but Arcane applies one status to the enemies it damages. Status kinds are generic, so a new element reuses them through data alone.

## Current design

Code: `EnemyService.applyStatus`, `EnemyService.damage`, `EnemyService.knock`, `EnemyService.pull` and the AI step in `EnemyService.luau`; each element's status numbers in `SpellDefinitions/Elements.luau` ([[elements]]).

| Kind | Applied by | Effect |
|---|---|---|
| burn | Fire | Damage each second equal to 30% of the hit that applied it, for 3 s, in six ticks every 0.5 s |
| slow | Frost | Movement speed × 0.5 for 3 s |
| stun | Lightning | Cannot move or attack for 0.5 s |
| crack | Earth | Takes 1.2 × the damage of every hit and tick for 4 s |
| knockback | Wind | Pushed 8 studs straight away from the caster, unless it is being pulled |
| soak | Water | Movement speed × 0.75 for 3 s, and Lightning hits it for 1.5 × meanwhile |
| poison | Nature | Damage each second equal to 20% of the hit, for 5 s, in ten ticks every 0.5 s; it runs beside a burn |
| daze | Light | Starts no attack for 2 s; it still moves |
| drain | Shadow | Heals the caster 15% of the damage dealt, up to their maximum, a killing blow included |

- Burn and poison each keep the stronger one: a weaker one only refreshes the timer. Their ticks credit the caster for the kill and never trigger modifiers, Volatile included ([[modifiers]]).
- Burn and poison ticks keep a schedule of one every 0.5 s from the hit. The AI step that deals them runs every 0.15 s, so a tick lands up to 0.15 s late, and the next one is still due 0.5 s after the last was due; the tick due as the status ends lands too. A burn deals its full 90% of the hit and a poison its full 100%.
- Each enemy type can shorten crowd control (`ccMult`: the golem 0.5, the Guardian 0.25): slow, stun, crack, soak and daze last that much of their time, and a knockback goes that much of its distance. Burn and poison always last their full time. See [[armored-golem]], [[crystal-guardian]].
- An enemy that resists an element is not touched by that element's status at all: the Frost Slime and the Guardian are never slowed, the golem never burns, the Green Slime is never stunned ([[enemy-behavior]]). No enemy resists the seven new elements yet.
- **Soak** also slows. It never loosens a stronger chill: on a Frost-slowed enemy the speed stays at half.
- **Knockback** is a forced move. The enemy is driven at 30 studs a second for distance × `ccMult` ÷ 30 seconds (Wind: 0.27 s), facing as it faced, and its AI leaves it alone until it stops: no steering and no attack. Only enemies that can be pulled move: golems, the Guardian and the dummy never do. The push is away from the caster, not from the point of the hit. A projectile's hit also shoves its enemy 1 stud along the bolt's flight, whatever the element, and Nova throws enemies 10 studs outward ([[behaviors]]). A newer push replaces one under way only if it would end later, so a bolt's 1-stud shove never cuts a Wind or Nova push short.
- **Pull**: a Vortex tick and the Gravity modifier make enemies walk to a point at speed 15, and pulled enemies cannot attack. Golems and the boss cannot be pulled.
- **A pull beats a push.** An enemy being pulled is not pushed at all, by a knockback, a Nova or a bolt's shove. A pull that starts ends a push under way at once and the enemy walks to the pull's point. An impact applies its status before its modifier, so with Wind and Gravity the push starts and the pull ends it in the same moment. Wind with Gravity or Vortex therefore only drags enemies in, never out first; Gale Sphere is one ([[ready-spells]]). Enemies a Wind spell hits outside its pull are pushed as usual.
- **Checked in Mission 1 on 2026-12-09**, after the change, with the slimes' positions read on the server: a Gale Sphere's slime walked towards each pulse's centre and never moved faster than the pull's 15 studs a second ([[ready-spells]]); a plain Wind bolt still pushed a slime 8.0 studs at 30 studs a second; a Lightning Nova pushed two slimes 11.0 and 9.8 studs, and a third, hit by a bolt during the Nova's push, still went 11.0. Burn and poison: the status check now counts exactly ten poison ticks in 5 s, together 20% of the hit a second.
- Each status shows as particles over the enemy's whole body, switched on and off by the server. Burn (flames and sparks), Chill (cold mist, frost sparkle and glints) and Shock (violet crackle and white stars) come from the [[vfx-library]] and grow with the enemy, up to 2.6 times on the Guardian. Crack, Soak, Poison and Daze have no library sets yet and show plain sparkles in the element's colours, as does every status in a place without the library. While they last, the enemy's model has the attributes `Cracked`, `Soaked`, `Poisoned` and `Dazed`.

The Frost Slime's aura that slows players is separate from these; see [[frost-slime]].

**Known limitations**

- A soak lengthens a stronger chill: a Water hit on a Frost-slowed enemy keeps it at half speed until the later of the two ends.
- A push has no ground or ledge check.

## Decisions

- **2026-12-07 — Generic status kinds instead of per-element code.** *Why:* a new element should need only data ([[spell-system]]).
- **2026-12-07 — Burn scales with the hit and does not stack.** *Why:* keeps big single hits and many small ticks both meaningful without runaway damage.
- **2026-12-07 — Tough enemies resist crowd control.** Golem × 0.5, boss × 0.25, neither can be pulled. *Why:* a mini boss that can be stun-locked or dragged around is not a fight.
- **2026-12-07 — Pulled enemies cannot attack.** *Why:* gives Vortex a clear defensive use that other behaviors lack.
- **2026-12-08 — Status effects drawn with the owner's VFX packs.** *Why:* part of the request for effects with "the most epic look" ([[feedback-2026-12-08-vfx-for-items-and-spells]]). *Instead of:* one plain sparkle emitter per status.
- **2026-12-08 — Resisting an element means its status does not apply.** *Why:* one rule a player can learn, in place of a list of immunities for each enemy ([[enemy-behavior]]). *Instead of:* `immune = { slow = true }` on the Frost Slime alone.
- **2026-12-08 — Six new status kinds: crack, knockback, soak, poison, daze and drain.** As Claude proposed them with the new elements; `ccMult` shortens crack, soak and daze and the knockback's distance, the way it shortens slow and stun. *Why:* each new element needed a reason to be chosen; the owner answered "all good" ([[feedback-2026-12-08-spells-market]]). *Instead of:* reusing burn, slow and stun.
- **2026-12-09 — Knockback is a forced move at a set speed.** The enemy walks at 30 studs a second for the push's length while its AI pauses, its speed set at the start and at the stop. *Why:* the Humanoid's own controller cancelled a physics impulse within a tenth of a second, so a Wind hit moved a slime 3 to 5 studs instead of 8; measured after the change: 8.5 studs. Claude's ruling during the build (ruling R16). *Instead of:* `ApplyImpulse` on the enemy.
- **2026-12-09 — Burn and poison are not shortened by `ccMult`; drain heals on a killing blow.** *Why:* burn and poison are damage, not crowd control; and the hit that kills is often the biggest, so losing its heal would punish finishing an enemy. Fixed after the review of the build.
- **2026-12-09 — A pull beats a push.** An enemy being pulled ignores new pushes, and a pull that starts ends a push under way at once. *Why:* Gale Sphere is sold as "A large storm orb that drags enemies in as it drifts", but its Wind knocked them out of its own pull on every pulse; one rule settles every forged Wind with Gravity or Vortex too. Claude's ruling after the final review of the checkpoint (ruling R31), for the owner to confirm. *Instead of:* a push that overrides a pull, as built; or only ignoring pushes during a pull, which would still have let each spell's first hit push enemies out before its own pull began.
- **2026-12-09 — A weaker push never cuts a stronger one short.** A push that would end sooner than the one under way is ignored. *Why:* a bolt's 1-stud shove landing during a Nova's or a Wind hit's push stopped it after a stud or two. Part of ruling R31. *Instead of:* the newest push always winning.

## Related

[[elements]] · [[enemy-behavior]] · [[spell-system]] · [[modifiers]] · [[vfx-library]]
