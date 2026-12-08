---
type: concept
tags: [spells, architecture]
aliases: [Spell system, Modular spells, Spell = Element + Behavior + Modifier]
updated: 2026-12-08
reviewed: true
---
# Spell system

A spell is three independent runes: one of the [[elements]], one of the [[behaviors]] and one of the [[modifiers]]. Nine runes give 27 spells, and none of the 27 is coded individually. This is the game's core idea.

## Current design

A spell is stored as a config `{ ElementId, BehaviorId, ModifierId }`. Everything else is derived.

**Stats** (`SpellFactory.luau`, shared by server and client so the preview always equals the real spell):

| Stat | Formula |
|---|---|
| Damage (per hit, or per tick for Vortex) | behavior damage × element damage multiplier, rounded |
| Cooldown | behavior cooldown × modifier cooldown multiplier |
| Mana | behavior mana × element mana multiplier × modifier mana multiplier, rounded |
| Name | signature name if listed, otherwise modifier prefix + element adjective + behavior noun (for example "Echoing Thunder Nova") |
| Description | behavior text + element text + modifier text |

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

**Execution** (`SpellService.luau`, server only):

1. The client sends only "slot N, aimed here". The server checks ownership, cooldown and mana ([[mana-and-cooldowns]]).
2. The behavior's executor decides where and when impacts happen.
3. Every impact goes through one `impact()` function: damage each target, apply the element's status ([[status-effects]]), send one batched hit event to clients.
4. After a primary impact, the modifier's executor runs.

**Safety limits**

- Impacts created by a modifier are flagged secondary and never trigger modifiers again.
- Each cast has a budget of 12 modifier-generated impacts (`Config.MaxModifierImpacts`).
- Burst hits at most 12 enemies, a Vortex tick at most 8, and a player has at most 2 Vortexes alive.

**Adding a rune**

- Element: add data to `SpellDefinitions.luau`. It works with every behavior and modifier at once. An optional entry in the client's `STYLE` and `FLAIR` tables gives it custom particles; without one it uses generic particles in its colors ([[effects-and-audio]]).
- Behavior: data, one server executor, one client effect handler.
- Modifier: data and one server executor.

`SpellFactory.selfCheck()` runs when the server starts in Studio and fails loudly if any combination does not build.

**Wand inventory and forging** (decided by the owner on 2026-12-07, not built; [[feedback-2026-12-07-lobby-decisions]])

| Rule | Value |
|---|---|
| Wands at the start | 2; more later (from the Wands Market in the [[lobby]]) |
| Spell slots per wand | 4, holding forged spells and only those |
| Changing a wand's spells | Forge again: the forge writes a spell into a wand slot |
| Cost of forging | One charge of the spell; charges are bought ([[progression]]) |
| Role | Wands are presets: a player keeps two sets of four spells and switches between them instead of re-forging |

Today a player has one cosmetic wand (a part welded to the hand, its tip tinted by the equipped spell) and three saved spells, which are the hotbar slots ([[hud-and-spellbook]]).

The five [[wand-upgrades]] are rigged Studio models on the Wands Market rack. The models are ready to clone from ServerStorage. The Wand Merchant’s UI tracks a session-local equipment selection for comparison ([[feedback-2026-12-08-wand-merchant-ui]]). Wiring that choice into the held prop, progression and combat is still pending. Under the proposed equipment rules, runes determine a spell’s base damage and cooldown, then the active wand or staff modifies those values. Its defense bonus applies when the wielder is hit ([[feedback-2026-12-08-market-equipment]]).

## Decisions

- **2026-12-07 — Three independent rune kinds, data-driven.** *Why:* the brief's core requirement; adding a rune must not mean rewriting others. *Instead of:* a list of predefined spells.
- **2026-12-07 — All damage goes through one impact function.** *Why:* it is the single place where elements and modifiers attach, so any behavior composes with any of them. *Instead of:* each behavior applying damage itself.
- **2026-12-07 — One data module for all three rune kinds.** *Why:* the tables fit on a screen. *Instead of:* the brief's example of separate Element, Behavior and Modifier definition modules. Split when they outgrow one file.
- **2026-12-07 — Secondary flag plus a per-cast budget of 12.** *Why:* the brief requires no recursive chains or echoes and a cap on generated impacts.
- **2026-12-07 — Modifiers on area spells.** Chain jumps only to enemies the impact did not already hit, so it extends reach. Echo on a Projectile repeats as a small burst (radius 6) at the impact point, so it still matters if the target died. On a Vortex both modifiers trigger on every tick, within the budget. *Instead of:* triggering once per cast.
- **2026-12-07 — Projectiles fly horizontally and hits are tested in 2D.** *Why:* the map is flat and it makes aiming forgiving. *Known ceiling:* this breaks if the map gains height; see [[mission-1-forest-path]].
- **2026-12-07 — Wands hold the forged spells.** Every player starts with 2 wands of 4 spell slots; more wands come later. To use other spells a player forges again, and each forge uses one charge of that spell, so forging is not infinite and wands act as presets. *Why:* the owner's design: "wands will help and act as a pre-set of different spells" ([[feedback-2026-12-07-lobby-decisions]]). *Instead of:* three saved spells that can be re-forged freely. Not built.

## Open questions

- All balance numbers are first guesses. See [[open-questions]].
- Wands: how a player switches the active wand in play, whether switching has a cooldown, and whether cooldowns belong to the spell or the slot.
- What one "spell" is for charges: the owner's examples, fireball and lightning, are an element's spells, so a charge could belong to the element rune (one Fire charge forges any fire spell) or to one exact combination (27 kinds to buy). Suggested: the element rune, with behaviors and modifiers unlocked for good.

## Related

[[elements]] · [[behaviors]] · [[modifiers]] · [[mana-and-cooldowns]] · [[status-effects]] · [[architecture]]
