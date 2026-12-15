---
type: concept
tags: [spells, architecture]
aliases: [Spell system, Modular spells, Spell = Element + Behavior + Modifier, Forging, Spell config]
updated: 2026-12-15
reviewed: true
---
# Spell system

A spell is three independent runes: one of the [[elements]], one of the [[behaviors]] and one of the [[modifiers]]. Ten of each give 1,000 spells, and none of them is coded individually. Twenty [[ready-spells]] (ten more, the mythic spells, since 2026-12-14) are recipes of the same runes with numbers of their own. This is the game's core idea. A new player owns three runes (Fire, Projectile and None); every other rune and every ready spell is bought once, for good, in the [[spells-market]]. Forging is free. Spells are stored in the player's wand or staff, which also makes them stronger ([[equipment]]).

## Current design

A spell is stored as a config: a forged spell `{ ElementId, BehaviorId, ModifierId }` or a ready spell `{ SpellId }`. Everything else is derived.

**Data** (`src/ReplicatedStorage/Spellsmith/SpellDefinitions/`): `init.luau` holds what is shared (the free runes `Defs.free`, the signature names, `Defs.Categories`, `Defs.find`, `Defs.byKind`) and requires one module per kind: `Elements`, `Behaviors`, `Modifiers` and `Spells`. Every entry has its price and level; level 0 means owned from the start.

**Stats** (`SpellFactory.luau`, shared by server and client so the preview always equals the real spell):

| Stat | Formula |
|---|---|
| Damage (per hit, or per tick, bolt, drop or pulse) | behavior damage × element damage multiplier × modifier damage multiplier (Rapid 0.75, Overcharge 1.4, the others 1) × a ready spell's bonus, rounded. In a cast, × the damage multiplier of the item in hand ([[equipment]]) |
| Cooldown | behavior cooldown × modifier cooldown multiplier × a ready spell's cooldown factor (only the mythic spells set one), to 0.01 s. In a cast, × (1 − the cooldown reduction of the item in hand) |
| Mana | behavior mana × element mana multiplier × modifier mana multiplier × a ready spell's mana factor (only the mythic spells set one), rounded |
| Tier (1-6) | a ready spell's own (4 to 6); otherwise the behavior's (1-3), one more with Overcharge, 4 at most. It sets how heavy the spell looks, sounds and feels, and a spell of tier 5 or 6 is invoked before it is cast ([[spell-tiers]]) |
| Status | the element's; a ready spell may name its own in its place (`status`) and a second one beside it (`also`), since 2026-12-14 ([[status-effects]]) |
| Name | a ready spell's own; otherwise the signature name if listed, otherwise modifier prefix + element adjective + behavior noun (for example "Echoing Thunder Nova") |
| Description | a ready spell's own; otherwise behavior text + element text + modifier text |
| Damage text | what the shop and the forge show: the damage, with the count of a multi-hit behavior's hits ("9 x 8 ticks", "11 x 5 bolts", "14 x 15 drops", "8 a pulse"), then the element's status ("+ burn"). `Factory.hits` writes the first part, for the shop's Behaviors tab too |

For a ready spell the factory copies the behavior's and the modifier's numbers and lays the spell's signature numbers over the copies ([[ready-spells]]). Signature numbers may also switch on shapes no forged spell has (seeking bolts, a cone, a storm's last blast, a wave that carries: [[behaviors]]).

**Signature names**

| Element | Behavior | Modifier | Name |
|---|---|---|---|
| Fire | Projectile | None | Fireball |
| Frost | Projectile | None | Ice Bolt |
| Lightning | Projectile | Chain | Chain Lightning |
| Fire | Burst | Echo | Double Inferno |
| Frost | Burst | None | Frost Nova |
| Fire | Vortex | Chain | Infernal Storm |
| Frost | Vortex | Echo | Frozen Maelstrom |
| Lightning | Vortex | Chain | Thunderstorm |

**Execution** (`SpellService/`, server only: `init.luau` validates casts and holds `impact`, the projectile simulation and the pieces the executors share; `Behaviors.luau` has one executor per behavior; `Modifiers.luau` one per modifier that acts after an impact):

1. The client sends only "slot N, aimed here", and since 2026-12-14 the enemy or wizard its aim rested on, which the server looks up among what the caster may hit (`Targets.find`) and aims bolts and beams at ([[combat-and-controls]]); while its beam fires it also sends its aim ten times a second (the `Aim` remote). The server takes the spell from that slot of the item in hand and checks ownership (a forged spell needs its three runes, a ready spell must be owned), cooldown and mana ([[mana-and-cooldowns]]). Without an item nothing is cast.
2. The behavior's executor decides where and when impacts happen. It reads the built spell's numbers, so a ready spell's signature numbers apply.
3. Every impact goes through one `impact()` function: damage each target (the spell's damage × the cast's power × the item's multiplier), apply the spell's status, and its second one if it has one ([[status-effects]]), send one batched hit event to clients. An impact that hits no enemy does nothing more.
4. After a primary impact that hit something, the modifier's executor runs.

**Targets** (since 2026-12-12): the executors ask `SpellService/Targets.luau` for what is in a circle or along a line. It answers with the enemies and, in the [[battle-arena]], the other players in its ring while the caster stands there too; a hit on a player goes to `ArenaService` (0.75 of the damage since 2026-12-14, less their defense, resistance and shield), a hit on an enemy to `EnemyService`. It also answers where a target's middle is and whether a line in three dimensions touches it (`Targets.centre`, `Targets.onLine`, since 2026-12-14).

**Persistent spells.** Vortexes, orbs, beams, rains and Lingering's pools keep acting after the cast. One tracker starts and ends them: per player and kind at most a set number act at once, and a new one ends the oldest. Each ends exactly once, with its end event, whether it ran out, was cut short or its caster left. Each tick, pulse or drop, and each frame of a wave, runs guarded: an error in one is logged with its stack (`[Spellsmith] spell step failed`) and the spell still runs to its end. A delayed impact (a meteor landing, a bolt in flight) starts no persistent spell for a caster who has left.

**Safety limits** (`Config.luau`)

| Limit | Value |
|---|---|
| Modifier impacts per cast: chain jumps, echoes, enemies struck by shards, pools, explosions | 12 (`MaxModifierImpacts`) |
| Targets of a Burst, Nova, Meteor, echo, pool tick or explosion | 12 (`MaxBurstTargets`) |
| Targets of a Vortex tick, Beam tick, Orb pulse, Rain drop | 8, 8, 6, 6 |
| Targets of one Wave | 12 in all |
| Alive per player | 2 vortexes, 2 orbs, 1 beam, 1 rain, 4 pools |
| How far a placed spell (Burst, Vortex, Meteor, Rain) lands from the caster | 60 studs (`MaxCastRange`) |

Impacts created by a modifier are flagged secondary and never trigger a modifier again.

**Adding a rune or a ready spell**

- Element: data in `SpellDefinitions/Elements.luau`, with a status kind `EnemyService` knows or none. It works with every behavior and modifier at once. An entry in the client's `STYLE` table gives it particles of its own, and stages in the [[vfx-library]] its own look; without them it uses generic particles in its colours ([[effects-and-audio]]).
- Behavior: data, one server executor in `SpellService/Behaviors.luau`, one client effect handler.
- Modifier: data, and one executor in `SpellService/Modifiers.luau` if it acts after an impact (Rapid and Overcharge are data only).
- Ready spell: data only, in `SpellDefinitions/Spells.luau`.

`SpellFactory.selfCheck()` builds all 1,000 combinations and the twenty ready spells when the server starts in Studio (1,020 spells) and fails loudly if any does not build. `studio/check_spells.luau` runs it and checks the data in Edit mode ([[architecture]]).

**Wands, staffs and forging** (the rules and numbers are on [[equipment]])

| Rule | Value |
|---|---|
| Items at the start | None: a new player buys the first wand ([[onboarding]]) |
| Spell slots | 3 in a wand, 4 in a staff, each holding a forged spell or a ready spell |
| Changing an item's spells | Forge again, or equip a ready spell: either writes into a slot of the item in hand |
| Cost of forging | Free, as often as the player likes. Runes and ready spells are bought once and kept ([[progression]]) |
| Role | Items are presets: from level 8 a player carries two and swaps between them instead of re-forging |

The runes give a spell's base damage and cooldown; the item in hand multiplies the damage and shortens the cooldown, and its defense applies when the wielder is hit. The Spell Forge shows the base damage with the item's multiplier beside it, and the cooldown as it will be with that item.

## Decisions

- **2026-12-07 — Three independent rune kinds, data-driven.** *Why:* the brief's core requirement; adding a rune must not mean rewriting others. *Instead of:* a list of predefined spells.
- **2026-12-07 — All damage goes through one impact function.** *Why:* it is the single place where elements and modifiers attach, so any behavior composes with any of them. *Instead of:* each behavior applying damage itself.
- **2026-12-07 — One data module for all three rune kinds.** *Why:* the tables fit on a screen. *Instead of:* the brief's example of separate Element, Behavior and Modifier definition modules. Split when they outgrow one file. Superseded on 2026-12-09 by "One module per kind" below.
- **2026-12-07 — Secondary flag plus a per-cast budget of 12.** *Why:* the brief requires no recursive chains or echoes and a cap on generated impacts.
- **2026-12-07 — Modifiers on area spells.** Chain jumps only to enemies the impact did not already hit, so it extends reach. Echo on a Projectile repeats as a small burst (radius 6) at the impact point, so it still matters if the target died. On a Vortex both modifiers trigger on every tick, within the budget. *Instead of:* triggering once per cast.
- **2026-12-07 — Projectiles fly horizontally and hits are tested in 2D.** *Why:* the map is flat and it makes aiming forgiving. *Known ceiling:* this breaks if the map gains height; see [[mission-1-forest-path]].
- **2026-12-07 — Wands hold the forged spells.** Every player starts with 2 wands of 4 spell slots; more wands come later. To use other spells a player forges again, and each forge uses one charge of that spell, so forging is not infinite and wands act as presets. *Why:* the owner's design: "wands will help and act as a pre-set of different spells" ([[feedback-2026-12-07-lobby-decisions]]). *Instead of:* three saved spells that can be re-forged freely. Not built. The counts were superseded on 2026-12-08 by "Spells are stored in the item: three in a wand, four in a staff" and "Carry one; two from level 8" on [[equipment]]; that items hold the spells and act as presets stands, and so does the charge, still not built. The charge was superseded on 2026-12-08 by "Purchases are permanent" on [[progression]]: forging stays free and was never charged.
- **2026-12-08 — The item's bonuses are applied in the cast, not in the spell.** `SpellFactory` still derives a spell from its runes alone; `SpellService` multiplies damage and cooldown by the item in hand. *Why:* a spell's numbers stay a pure function of its three runes, shared and cached by server and client, and the same spell in a wand and a staff is one spell. *Instead of:* building a different spell for every item.
- **2026-12-08 — Ten runes of each kind, and every combination playable.** Seven new elements, behaviors and modifiers make 1,000 spells, and no rune is barred from another. *Why:* the owner asked for seven more of each. Asked whether to limit the combinations to about 100, they agreed with Claude to keep all 1,000 and to paint one picture per element and behavior (100), with the modifier as a badge ([[feedback-2026-12-08-spells-market]], [[gui-art]]). *Instead of:* rules that forbid some runes together.
- **2026-12-08 — Ready spells are configs of their own kind.** A slot holds `{ SpellId }` or a forged config; `SpellFactory` builds both, and a ready spell's signature numbers override its behavior's and modifier's numbers for that spell alone. *Why:* the owner chose approach A ("go with A"), so every ready spell reuses the executors and their rules ([[ready-spells]]). *Instead of:* approach B, a script for each ready spell.
- **2026-12-08 — Forging stays free; runes are bought once.** The decision and its reasons are on [[progression]] ("Purchases are permanent"); it supersedes the charge in "Wands hold the forged spells" above.
- **2026-12-08 — A modifier can change damage.** `SpellFactory` multiplies by the modifier's `damageMult` (default 1): Rapid 0.75 and Overcharge 1.4, both data only. *Why:* the two new modifiers trade damage for speed or cost; a factor keeps them data. *Instead of:* executors for them.
- **2026-12-09 — One module per kind.** `SpellDefinitions` became a folder module with `Elements`, `Behaviors`, `Modifiers` and `Spells`, and `SpellService` one with `Behaviors` and `Modifiers` beside `init`, which builds the executors with a shared context. *Why:* 30 runes, ten ready spells and ten behavior executors no longer fit on a screen, the condition the 2026-12-07 decision set for a split; `require` paths did not change. *Instead of:* one file each.
- **2026-12-09 — A persistent spell always reaches its end.** Each tick runs guarded, Rain's drops are timed from its start (a late wake-up does not delay the rest), and a delayed impact refuses a caster who has left. *Why:* a spell stopped by an error would leave its ground circle and its place under the per-player cap behind, and the pools that Lingering adds depend on all three. Claude's ruling during the build (ruling R15). *Instead of:* plain loops.
- **2026-12-12 — The factory derives a tier.** `spell.tier`, from data (`tier` on behaviors and ready spells, `tierUp` on Overcharge), checked by `Factory.selfCheck` for all 1,010 spells; the server sends it with every spell event and casts a tier 5 spell after its invoke ([[spell-tiers]]). *Why:* the owner asked for tiers 1 to 5 ([[feedback-2026-12-12-spell-impact-and-tiers]]), and as a stat of the factory it is the same on server and client, like the rest of a spell. *Instead of:* the client working the tier out on its own.
- **2026-12-14 — The server aims at what the caster aimed at.** A cast names the model its aim rested on; the server finds it among the caster's possible targets and aims the bolt or beam at its body, and a firing beam follows the aim its caster's client keeps sending. *Why:* level flight missed anything above or below the caster's line ([[combat-and-controls]]). The server still trusts nothing: a model it does not know as a target is ignored, an aim is only a direction, and every hit is its own test. *Instead of:* the client telling the server what it hit.
- **2026-12-14 — A ready spell can carry its own status and a second one.** `status` and `also` in its data; `impact()` applies both. *Why:* the mythic spells' control (a deep freeze, a long stun, a root beside a poison) without touching the elements every forged spell uses ([[status-effects]], [[ready-spells]]). *Instead of:* new elements.

## Open questions

- All balance numbers are first guesses. See [[open-questions]].

## Related

[[elements]] · [[behaviors]] · [[modifiers]] · [[ready-spells]] · [[spell-tiers]] · [[spells-market]] · [[equipment]] · [[mana-and-cooldowns]] · [[status-effects]] · [[combat-and-controls]] · [[battle-arena]] · [[architecture]]
