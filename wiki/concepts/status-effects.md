---
type: concept
tags: [spells, enemies, combat]
aliases: [Status effects, Burn, Slow, Stun, Crowd control]
updated: 2026-12-08
reviewed: true
---
# Status effects

Each element applies one status to enemies it damages. Status kinds are generic, so a new element reuses them through data alone.

## Current design

Code: `EnemyService.applyStatus` and the AI step in `EnemyService.luau`.

| Kind | Applied by | Effect |
|---|---|---|
| burn | Fire | Damage each second equal to 30% of the hit that applied it, for 3 s, in ticks every 0.5 s |
| slow | Frost | Movement speed × 0.5 for 3 s |
| stun | Lightning | Cannot move or attack for 0.5 s |

- Burn does not stack. A stronger burn replaces a weaker one; a weaker one only refreshes the timer.
- Burn ticks credit the caster for the kill and never trigger modifiers.
- Each enemy type can shorten crowd control (`ccMult`): see [[armored-golem]], [[crystal-guardian]].
- An enemy that resists an element is not touched by that element's status at all: the Frost Slime and the Guardian are never slowed, the golem never burns, the Green Slime is never stunned ([[enemy-behavior]]).
- A Vortex pull is also crowd control: pulled enemies walk to its center at speed 15 and cannot attack. Golems and the boss cannot be pulled.
- Each status shows as particles over the enemy's whole body, switched on and off by the server: Burn flames and sparks, Chill cold mist, frost sparkle and glints, Shock violet crackle and white stars. They come from the [[vfx-library]] and grow with the enemy, up to 2.6 times on the Guardian; a place without the library shows plain fire, frost and purple sparkles.

The Frost Slime's aura that slows players is separate from these; see [[frost-slime]].

## Decisions

- **2026-12-07 — Generic status kinds instead of per-element code.** *Why:* a new element should need only data ([[spell-system]]).
- **2026-12-07 — Burn scales with the hit and does not stack.** *Why:* keeps big single hits and many small ticks both meaningful without runaway damage.
- **2026-12-07 — Tough enemies resist crowd control.** Golem × 0.5, boss × 0.25, neither can be pulled. *Why:* a mini boss that can be stun-locked or dragged around is not a fight.
- **2026-12-07 — Pulled enemies cannot attack.** *Why:* gives Vortex a clear defensive use that other behaviors lack.
- **2026-12-08 — Status effects drawn with the owner's VFX packs.** *Why:* part of the request for effects with "the most epic look" ([[feedback-2026-12-08-vfx-for-items-and-spells]]). *Instead of:* one plain sparkle emitter per status.
- **2026-12-08 — Resisting an element means its status does not apply.** *Why:* one rule a player can learn, in place of a list of immunities for each enemy ([[enemy-behavior]]). *Instead of:* `immune = { slow = true }` on the Frost Slime alone.

## Related

[[elements]] · [[enemy-behavior]] · [[spell-system]] · [[vfx-library]]
