# Spells Market, 30 runes and ten ready spells — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the Spells Market into a four-tab shop for runes and ready spells, grow the rune set from 9 to 30, add ten ready spells, and teach the market and the forge in the tutorial.

**Architecture:** Runes stay data (`SpellDefinitions`), each new behavior and modifier gets one server executor and one client handler, and every combination composes. A ready spell is data: a recipe of three runes plus a damage bonus, signature parameters that override the behavior's numbers, and its own effect set; `SpellFactory` builds both kinds. Purchases, levels and ownership live on the server in `ProgressionService`; the client only asks.

**Tech Stack:** Roblox Luau (server/client), Rojo layout in `src/`, Roblox Studio MCP for syncing (`tools/push_src.py`) and checks (`execute_luau`), fal.ai (images and sounds, checkpoints 2–3).

**Spec:** `docs/superpowers/specs/2026-12-08-spells-market-design.md` (approved 2026-12-08). Read it first: the tables of runes, ready spells, prices, levels and tutorial steps there are the values this plan uses.

## Global Constraints

- Follow `AGENTS.md`. The wiki changes with the game; `src/` must equal the place (`python3 tools/push_src.py d0e5acf5-e0e3-447f-b926-5de865279eb4` then `--check` reports 0 differences) before each commit; `python3 tools/wiki_lint.py` reports 0 problems.
- One commit per checkpoint (code and wiki together), on the branch `spells-market` made from the current branch `enemy-resistances-and-vfx`. Commit messages say what changed in the game and end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Never push.
- Balance numbers live in `SpellDefinitions` (runes, ready spells, prices, levels) and `Config.luau` (limits, start coins, shop range). Copy every value from the spec's tables.
- The server decides prices, levels, ownership, coins, damage and statuses; a client sends only ids, slots and aim.
- No combination is implemented individually: a ready spell may only add data (damage, params, effect set name).
- The owner's save is live. Any playtest that buys, unlocks or levels runs with saving switched off in the **Studio copy** of `ProgressionService` (make `save` return at its first line) and ends with `python3 tools/push_src.py <id>` so the place equals `src/` again. Never edit `src/` for a test.
- Effects come only through `studio/build_vfx.luau` and `ServerStorage.Spellsmith.VFXSource`; nothing from the packs goes into the repo.
- Studio scripts that check module data in Edit mode must require a clone (Studio caches the first `require`): clone the whole `ReplicatedStorage.Spellsmith` folder so `script.Parent` lookups work.

## Review Focus

1. **Old saves** (slots holding `{ ElementId, BehaviorId, ModifierId }`, runes unlocked by milestones, `tutorial` in `wand|train|portal|done`) load with nothing lost and nothing invented — Task 5's restore test.
2. **Bad purchases**: unknown id, wrong kind, below level, not enough coins, already owned, far from the merchant, two buys in the same frame — refused without charging, at most one charge — Task 5's purchase test.
3. **A slot holding something no longer owned or no longer existing** (after DEV reset or a removed rune) is refused at cast and dropped on load — Task 5's cast-refusal test.
4. **Persistent spells piling up** (Beam, Orb, Rain, Lingering pools cast repeatedly; the caster leaving or dying mid-effect; targets dying mid-tick) — limits respected, no errors — Task 3's spam test.
5. **The tutorial interrupted**: closing the shop without buying, opening the forge before buying, rejoining mid-step, buying a rune at `forge` — the step and its banner stay right — Task 9's tutorial test.

---

## Checkpoint 1 — Systems (detailed)

### File map

| File | Change |
|---|---|
| `src/ReplicatedStorage/Spellsmith/SpellDefinitions/init.luau` (was `SpellDefinitions.luau`) | The `Defs` API as today (`Elements`, `Behaviors`, `Modifiers`, `Names`, `Categories`, `find`, `sorted`) plus `Defs.Spells`, `Defs.free`, `Defs.byKind`; data from the four child modules |
| `.../SpellDefinitions/Elements.luau`, `Behaviors.luau`, `Modifiers.luau`, `Spells.luau` | The data tables (10, 10, 10, 10) |
| `src/ReplicatedStorage/Spellsmith/SpellFactory.luau` | `damageMult` on modifiers, ready spells, params, self-check |
| `src/ReplicatedStorage/Spellsmith/Config.luau` | `StartCoins = 250`, `Milestones` removed, new limits, `SpellShopRange` |
| `src/ServerScriptService/Spellsmith/EnemyService.luau` | Six new status kinds and their damage factors |
| `src/ServerScriptService/Spellsmith/SpellService/init.luau` (was `SpellService.luau`), `Behaviors.luau`, `Modifiers.luau` | Casting and `impact` in init; executors split out |
| `src/ServerScriptService/Spellsmith/ProgressionService.luau` | Ownership, buying, equipping ready spells, migration, tutorial steps, mana gain |
| `src/ServerScriptService/Spellsmith/Main.server.luau`, `Salesmen.server.luau` | `Market` remote; the Spell Merchant's prompt |
| `default.project.json` | RemoteEvent `Market` |
| `src/StarterPlayerScripts/Spellsmith/SpellsmithClient/SpellEffectsController.luau` | Handlers for the new behaviors, modifiers and statuses (plain or tinted looks) |
| `.../SpellsmithClient/RuneArt.luau` (new) | Icons, paintings and the fallback card for runes and spells |
| `.../SpellsmithClient/MarketView.luau` | Options for title, tabs and a picture panel |
| `.../SpellsmithClient/SpellMarketController.luau` (new) | The Spells Market shop |
| `.../SpellsmithClient/SpellbookController.luau` | Ten runes per row, ownership, Ready spells row, tutorial glow |
| `.../SpellsmithClient/ItemReveal.luau` | Image reveal for "RUNE LEARNED" / "SPELL LEARNED" |
| `.../SpellsmithClient/HUDController.luau`, `GuideArrows.luau`, `init.client.luau` | Banners, Runes popover, notifications, Spellbook glow, the `rune` route, wiring |
| `studio/check_spells.luau` (new) | Edit-mode data check |
| `studio/check_casts.luau` (new) | Playtest cast check (Client) |
| `studio/build_map.luau` | No forge prompt on the anvil |
| Wiki: see Task 10 | |

### Task 1: Rune and ready-spell data, Factory and the data check

**Files:**
- Create: `src/ReplicatedStorage/Spellsmith/SpellDefinitions/{init,Elements,Behaviors,Modifiers,Spells}.luau` (move today's `SpellDefinitions.luau` into `init.luau`; delete the old file)
- Modify: `src/ReplicatedStorage/Spellsmith/SpellFactory.luau`, `src/ReplicatedStorage/Spellsmith/Config.luau`
- Create: `studio/check_spells.luau`

**Interfaces:**
- Produces (every rune): `id, name, order, icon, price: number (0 = free), level: number (0 = owned from the start), blurb`; elements also `adj, color, color2, damageMult, manaMult, speedMult, status?, statusText`; behaviors also `noun, damage, cooldown, mana` and their shape fields; modifiers also `prefix, damageMult (default 1), manaMult, cooldownMult` and their effect fields.
- Status shapes: `burn {duration, dpsFraction}`, `slow {duration, factor}`, `stun {duration}`, `crack {duration=4, factor=1.2}`, `knockback {distance=8}`, `soak {duration=3, factor=0.75, lightningMult=1.5}`, `poison {duration=5, dpsFraction=0.2}`, `daze {duration=2}`, `drain {fraction=0.15}`; Arcane `status = nil`.
- Behavior shape fields: Barrage `count=5, spread=36, speed=80, range=70, hitRadius=1.5`; Nova `radius=12, knock=10`; Wave `width=12, length=42, speed=45`; Orb `speed=18, range=48, radius=4.5, pulse=0.3`; Beam `charge=0.35, duration=1, tick=0.2, length=45, width=3`; Meteor `radius=9, delay=1.1`; Rain `radius=10, duration=3, drops=15, dropRadius=3.2`.
- Modifier effect fields: Rapid none; Shards `count=4, range=10, power=0.4`; Siphon `mana=2, maxMana=10`; Gravity `radius=10, time=0.6`; Lingering `radius=5, duration=3, tick=0.5, power=0.15`; Overcharge none; Volatile `radius=7, power=0.5`.
- `Defs.Spells[id] = { id, name, order, recipe = {ElementId, BehaviorId, ModifierId}, damageMult, manaMult (default 1), cooldownMult (default 1), params = {<behavior field> = value}, level, price, blurb }` with these ids, damage factors and params (`params.modifier` overrides the modifier's fields):

  | id | damageMult | params |
  |---|---:|---|
  | BoulderCrash | 1.6 | `{hitRadius=2.5, speed=72}` |
  | TidalBarrage | 1.5 | `{count=7, spread=50}` |
  | GaleSphere | 1.5 | `{radius=6, speed=22}` |
  | Thornstorm | 1.5 | `{width=16, length=50}` |
  | VoidLance | 1.6 | `{width=2, length=60, duration=1.2}` |
  | RadiantCannon | 1.8 | `{charge=0.9, width=6, duration=1.4}` |
  | AbsoluteZero | 1.6 | `{radius=16, modifier={radius=8}}` (one wide pool on the caster) |
  | MeteorStorm | 1.7 | `{drops=24, radius=14, duration=3.5}` |
  | ThunderJudgement | 1.9 | `{radius=12, modifier={jumps=5}}` |
  | ArcaneCataclysm | 2.2 | `{radius=14, delay=1.6}` |

  Recipes, levels and prices as in the spec's ready-spell table.
- `Defs.free = { Fire=true, Projectile=true, None=true }`; `Defs.byKind(kind)` returns the sorted list for `"Element" | "Behavior" | "Modifier" | "Spell"`.
- `Factory.build(config)` accepts `{ElementId, BehaviorId, ModifierId}` or `{SpellId}`; the result has today's fields plus `SpellId` (nil when forged), `behavior` (for a ready spell: a copy with `params` applied), `modifier` (copy with `params.modifier` applied), damage `round(behavior.damage × element.damageMult × modifier.damageMult × (spell.damageMult or 1))`, mana and cooldown with the ready spell's factors, `name` = the ready spell's name. `Factory.isValid(config)` accepts both forms. `Factory.selfCheck() -> number` (count built).
- `Config.StartCoins = 250`; `Config.Milestones` removed; `Config.MaxBeamsPerPlayer = 1`, `MaxOrbsPerPlayer = 2`, `MaxRainsPerPlayer = 1`, `MaxPoolsPerPlayer = 4`, `MaxWaveTargets = 12`, `MaxOrbTargets = 6`, `MaxBeamTargets = 8`, `MaxRainTargets = 6`, `SpellShopRange = 24`.

- [ ] **Step 1: Write `studio/check_spells.luau`** — clones `ReplicatedStorage.Spellsmith` into `ServerStorage`, requires the copy's `SpellFactory` and `SpellDefinitions`, runs these assertions, destroys the copy, returns `"ok: N spells"`:
  - `selfCheck()` returns `1010` (1,000 combinations + 10 ready spells)
  - `#Defs.byKind("Element") == 10` (and Behavior, Modifier, Spell)
  - `build({ElementId="Fire",BehaviorId="Projectile",ModifierId="None"}).damage == 22` and `.name == "Fireball"`
  - `build({ElementId="Fire",BehaviorId="Projectile",ModifierId="Rapid"}).cooldown == 0.39`
  - `build({SpellId="RadiantCannon"}).damage == 33` (12 × 1.1 × 1.4 × 1.8 = 33.26) and `.behavior.width == 6` while `Defs.Behaviors.Beam.width == 3`
  - for every ready spell: `price > price(element) + price(behavior) + price(modifier)`
  - `Defs.Elements.Frost.level == 1 and .price == 150`, same for `Behaviors.Burst` and `Modifiers.Chain`; the three free runes have `price == 0 and level == 0`
- [ ] **Step 2: Run it before the data exists** — push with `python3 tools/push_src.py <id>`; run the file through `execute_luau` (Edit). Expected: an error (counts 9/27, no `Spells`).
- [ ] **Step 3: Split the definitions, add the 21 runes and the 10 ready spells, extend the Factory and Config** with the values above and in the spec.
- [ ] **Step 4: Run the check again.** Expected: `ok: 1010 spells`. Start a playtest once and read the server line `[Spellsmith] spell self-check passed: 1010 combinations` (update the wording in `Main.server.luau` to "spells").

### Task 2: Status effects for the new elements

**Files:** Modify `src/ServerScriptService/Spellsmith/EnemyService.luau`

**Interfaces:**
- Consumes: element `status` shapes (Task 1).
- Produces: `EnemyService.applyStatus(e, element, hitDamage, player)` handles all nine kinds; `EnemyService.damage(e, amount, elementId, player)` multiplies by `crack.factor` while cracked and by `lightningMult` for Lightning while soaked; `EnemyService.knock(e, dir, distance?)`; per-enemy fields `crackUntil, soakUntil, poison {dps, untilT, nextTick, elementId, player}, dazeUntil`; a dazed enemy does not start attacks; knockback distance and every duration × `ccMult`; unpullable enemies are not knocked back; `drain` heals the caster's Humanoid by `fraction × damage`, capped at max health. Status emitters named `Crack`, `Soak`, `Poison`, `Daze` from `Status.<name>` in the library when present, else a plain emitter in the element's colours (same pattern as today's `statusEmitter`).

- [ ] **Step 1: Add assertions to `studio/check_casts.luau`'s status section** (written in Task 3's step 1; create the file here with this section): during a playtest (saving off, DEV unlock), Test Spell `Earth|Burst|None` at the dummy then `Fire|Burst|None` within 4 s: the second hit's damage equals `round(38 × 1.2 × item.damage)`; `Water|Burst|None` then `Lightning|Burst|None`: Lightning hit equals `round(49 × 1.5 × item.damage)` (49 = round(38 × 1.3)); `Light|Burst|None` sets the dummy's attribute `Dazed` true for 2 s (the dummy cannot attack, so check the attribute the server sets on `e.model`: add `Cracked`, `Soaked`, `Poisoned`, `Dazed` attributes, true while active).
- [ ] **Step 2: Run; expected FAIL** (statuses absent).
- [ ] **Step 3: Implement the kinds and attributes** in `applyStatus`, `damage`, the AI step (poison ticks like burn ticks, dazed skips attacks), and `knock`.
- [ ] **Step 4: Run; expected PASS.**

### Task 3: Server executors for the seven behaviors

**Files:** Create `src/ServerScriptService/Spellsmith/SpellService/init.luau` (move today's `SpellService.luau` in), `.../SpellService/Behaviors.luau`; modify `studio/check_casts.luau`

**Interfaces:**
- `Behaviors.luau` returns `function(ctx) -> { [behaviorId]: (cast, origin, dir, aim) -> () }` where `ctx = { impact, targetPoint, wallHit, flat, ground, nextId: () -> number, spawnProjectile(cast, origin, dir, speed, range, hitRadius), Fx, Config, Enemy }`. `init.luau` builds ctx and merges with the existing three executors (Projectile, Burst, Vortex stay, moved into `Behaviors.luau`).
- Every new Fx event carries `element`, `spell` (= `cast.spell.SpellId` or nil) and `player`:
  - Barrage: `count` projectiles through `spawnProjectile`, directions spread evenly over `spread` degrees; each sends today's `projectile` / `projectileEnd`.
  - Nova: `nova {pos, radius}`; `impact` on `Enemy.inRadius(root, radius, MaxBurstTargets)`, then `Enemy.knock(e, away, knock)`.
  - Wave: `wave {id, origin, dir, width, length, speed}`; Heartbeat moves a segment; each enemy within `width/2` of the line and between last and current front gets one `impact`; ends at `length`.
  - Orb: `orb {id, origin, dir, speed, range, radius, pulse}`, `orbEnd {id, pos}`; every `pulse` seconds `impact` on `Enemy.inRadius(pos, radius, MaxOrbTargets)`; stops at a wall or range; `MaxOrbsPerPlayer` (oldest ends).
  - Beam: `beam {id, dir, length, width, charge, duration, tick}`, `beamEnd {id}`; after `charge`, every `tick` until `duration`: origin = caster root + dir × 2, length cut at `wallHit`; targets = enemies within `width/2 + e.def.radius` of the segment (≤ `MaxBeamTargets`); `impact` each tick; ends early if the caster dies or leaves; `MaxBeamsPerPlayer`.
  - Meteor: `meteor {pos, radius, delay}`; after `delay`, `burst {pos, radius, meteor=true}` and `impact` (≤ `MaxBurstTargets`).
  - Rain: `rain {id, pos, radius, duration, drops}`; drops spaced evenly over `duration`, each at a random point within `radius`: `drop {pos, radius=dropRadius}` and `impact` (≤ `MaxRainTargets`); `MaxRainsPerPlayer`.
- `cast` Fx gains `spell`.

- [ ] **Step 1: Write the cast checks** in `studio/check_casts.luau` (Client, playtest): record `Fx` events; for each of `Fire|Barrage|None`, `Fire|Nova|None` (cast at the dummy from 6 studs), `Fire|Wave|None`, `Fire|Orb|None`, `Fire|Beam|None`, `Fire|Meteor|None`, `Fire|Rain|None`, fire `TestSpell` and wait 5 s; assert the behavior's event arrived and at least one `hits` event with `dmg > 0`; Barrage: 5 `projectile` events; Beam: 5 `hits` events; Rain: 15 `drop` events. Spam case (Review Focus 4): Test Spell `Fire|Beam|None` 6 times 0.7 s apart and `Fire|Rain|Lingering` 3 times; assert no server errors in `LogService` mentioning Spellsmith and that `beamEnd` arrives for every `beam`.
- [ ] **Step 2: Run (saving off, DEV unlock all); expected FAIL.**
- [ ] **Step 3: Split SpellService and implement the executors** with the shapes above.
- [ ] **Step 4: Run; expected PASS.**

### Task 4: Server executors for the modifiers

**Files:** Create `src/ServerScriptService/Spellsmith/SpellService/Modifiers.luau`; modify `.../SpellService/init.luau`, `ProgressionService.luau` (mana gain), `studio/check_casts.luau`

**Interfaces:**
- `Modifiers.luau` returns `function(ctx) -> { [modifierId]: (cast, pos, targets, power, firstPos) -> () }` (Chain and Echo move here unchanged).
  - Shards: `shards {from, points}`; up to `count` enemies within `range` of `pos` not in `targets`, each `impact(..., power × 0.4, secondary)`; costs 1 budget each.
  - Siphon: `Progression.gainMana(player, n)` with `n = min(mana × #targets, maxMana − cast.siphoned)`; `siphon {from = pos, amount}`.
  - Gravity: `gravity {pos, radius}`; `Enemy.pull(e, pos, time)` for pullable enemies within `radius`.
  - Lingering: `pool {id, pos, radius, duration}`, `poolEnd {id}`; every `tick` an `impact` (secondary, `power × 0.15`) on enemies in radius; ≤ `MaxPoolsPerPlayer`; spends 1 budget per pool, not per tick.
  - Volatile: for each target that died from this impact, a secondary `impact` at its position (`radius`, `power × 0.5`) and `burst {pos, radius, element, volatile=true}`.
  - Rapid, Overcharge: no executor.
- Produces: `Progression.gainMana(player, amount)` (clamps to max, sends the mana sync).

- [ ] **Step 1: Add modifier checks** to `check_casts.luau`. At the training dummy: `Fire|Projectile|Siphon` raises the client's mana attribute after the hit; `Fire|Burst|Lingering` produces `pool`, then `poolEnd` 3 s later, with ≥ 4 extra `hits` events; `Fire|Burst|Gravity` produces `gravity`. Checks that need real enemies run in a Mission 1 run (step into the portal, cast at the first group of slimes by the trail head with the spells saved into slots through `SaveSpell`): `Fire|Projectile|Shards` produces a `shards` event with ≥ 1 point; `Fire|Burst|Volatile` produces a `burst` with `volatile=true` after a slime dies (Burst's 38 kills a 35-HP Green Slime).
- [ ] **Step 2: Run; expected FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run; expected PASS.**

### Task 5: Ownership, buying, migration and the `Market` remote

**Files:** Modify `ProgressionService.luau`, `Main.server.luau`, `Salesmen.server.luau`, `default.project.json`; create the RemoteEvent `Market` in the place's `ReplicatedStorage.Spellsmith.Remotes`

**Interfaces:**
- Data: `data.unlocked` (rune ids), `data.spells` (ready-spell ids, set), slot entries in either form; `data.tutorial ∈ {"wand","rune","forge","train","portal","done"}`.
- `fresh()`: `Defs.free` runes only, `coins = Config.StartCoins`, `spells = {}`, `tutorial = "wand"`.
- `restore(data, saved)`: keeps saved runes and spells that still exist; slots validated with `Factory.isValid` (both forms) and ownership; `tutorial` kept as saved when it is one of the six; no carried item → `"wand"` and `coins = max(coins, Config.StartCoins)`.
- `Progression.owns(data, config)`: forged → all three runes unlocked; ready → `data.spells[SpellId]`.
- `Progression.buy(player, kind, id)`: refuse unless `kind ∈ {"Element","Behavior","Modifier","Spell"}`, the id exists in that kind, not owned, `data.level ≥ def.level`, `data.coins ≥ def.price`, the character within `Config.SpellShopRange` of the Spell Merchant's root, and no purchase from this player in the last 0.3 s. On success: spend, grant, `changed`, `Fx:FireClient(player, "learned", {kind, id})`, and for a ready spell put it into the first empty slot of the item in hand; tutorial `rune` → `forge` on the first rune bought.
- `Progression.equipSpell(player, spellId, slot)`: owned spell into a slot of the item in hand (1..slots).
- `Progression.saveSpell` (existing): tutorial `forge` → `train` after a successful save.
- `Progression.onDefeat`: milestone unlocks removed (defeats still counted).
- `Progression.push` also sends `spells` (list) and `tutorial`.
- Gear purchase of the first wand: tutorial `wand` → `rune` (was `train`).
- Remote `Market` (client → server): `("buy", kind, id)`, `("equip", spellId, slot)`; Studio only: `("devCoins")`, `("devReset")` delegate to the existing DEV functions, and `("devRestore", savedTable)` runs `restore` on a fresh record for this player as a join would (for the migration test); `DevUnlockAll` also grants every ready spell. The server refuses all Studio-only actions outside Studio.
- `Salesmen.server.luau` gives the Spell Merchant a ProximityPrompt `SpellMarketPrompt` ("Browse spells", E, 13 studs), like `WandMarketPrompt`.

- [ ] **Step 1: Write the progression checks** as a section of `check_casts.luau` driven from the Client (saving off): a restore test through `Market:FireServer("devRestore", savedTable)` with an old save `{unlocked={"Fire","Projectile","None","Frost","Burst"}, tutorial="portal", owned={Wand01={spells={{ElementId="Frost",BehaviorId="Burst",ModifierId="None"}}}}, ...}` → State shows Frost and Burst unlocked, the slot kept, tutorial `portal`; a slot `{ElementId="Nope",...}` dropped; purchase refusals (Review Focus 2): unknown id, below level, too poor, owned, 30 studs from the merchant, two buys in one frame → coins change at most once; success at the merchant with DEV coins → coins drop by the price, `learned` arrives; cast refusal (Review Focus 3): after `devReset`, a cast from a stale slot does nothing.
- [ ] **Step 2: Run; expected FAIL.**
- [ ] **Step 3: Implement**, add `Market` to `default.project.json` and create it in the place (`Instance.new("RemoteEvent")` named `Market` under `ReplicatedStorage.Spellsmith.Remotes`, through `execute_luau`).
- [ ] **Step 4: Run; expected PASS.**

### Task 6: Client effects for the new behaviors, modifiers and statuses (plain looks)

**Files:** Modify `SpellEffectsController.luau`

**Interfaces:**
- Consumes the Fx events of Tasks 3–5.
- `STYLE` entries for the seven new elements (texture, accel, speed, life, size, pitch, spin), using built-in textures (`fire_main`, `sparkles_main`, `smoke_main`).
- Handlers: `nova`, `wave`, `orb`/`orbEnd`, `beam`/`beamEnd`, `meteor`, `rain`/`drop`, `shards`, `pool`/`poolEnd`, `gravity`, `siphon`, `learned` (passes to the reveal). Each draws with the element's library stages when they exist (`Bolt`, `Impact`, `Burst`, `Ground`, `Strike`, and new `Beam`, `Wave` from checkpoint 2) and otherwise with today's plain parts and `emitter()`. A Beam's plain look: a Roblox `Beam` between two attachments in the element's colours, width `width`, plus a growing ball for the charge. Meteor: the `Ground` stage (or a ring) held for `delay`, then the burst handler. Rain: a ring on the ground for `duration`, each `drop` a small burst. Sounds: today's `sfx` names with the element (an element without sounds borrows Fire's re-pitched by `STYLE.pitch`).
- Every temporary part is removed after its effect (checked as in the VFX playtest: `workspace.Effects` holds only `Anchor` and `PortalEffects` afterwards).

- [ ] **Step 1: Add to `check_casts.luau`**: after each behavior's cast, wait 6 s and assert `#workspace.Effects:GetChildren() == 2`.
- [ ] **Step 2: Run; expected FAIL** (no handlers: events ignored, but the assertion on drawn effects is read from a recorded `Effects.ChildAdded` count > 0 per event kind).
- [ ] **Step 3: Implement the handlers.**
- [ ] **Step 4: Run; expected PASS; capture one screenshot per behavior for the record.**

### Task 7: Rune art fallbacks and the reveal

**Files:** Create `RuneArt.luau`; modify `ItemReveal.luau`

**Interfaces:**
- `RuneArt.icon(def) -> (image: string, tint: Color3?)`: `UIAssets.Images["rune_"..id]` when present, else the frame image `frame_rune` tinted with the element's colour (or gold for behaviors, lilac for modifiers) with the rune's first letter drawn by the caller.
- `RuneArt.picture(spell) -> string?`: ready spell `spell_<id>`; forged: `paint_<element>_<behavior>`, else `preview_<e>_<b>_<m>`, else nil (caller draws the card).
- `RuneArt.card(parent, spell) -> Frame`: the fallback card — a gradient in the element's colours with the three rune icons in a row and the spell's name.
- `Reveal.showImage({ image, tint?, title = "RUNE LEARNED" | "SPELL LEARNED", name, line })`: the item reveal with a picture instead of the 3D model; same timings, sounds and stash animation.

- [ ] **Step 1: Check by eye** in a playtest: send `Fx:FireClient(player, "learned", {kind="Element", id="Earth"})` and `{kind="Spell", id="RadiantCannon"}` from the Server datamodel; capture both mid-reveal. Expected: the card or icon, the title, the name; no errors.
- [ ] **Step 2: Implement; run step 1 again until both read well.**

### Task 8: The Spells Market shop

**Files:** Modify `MarketView.luau`; create `SpellMarketController.luau`; modify `init.client.luau`

**Interfaces:**
- `MarketView.new(rows, stats, opts)` with `opts = { title: string?, tabs: {string}?, picture: boolean? }` (defaults keep the Wands & Staffs view exactly as it is); `opts.picture` replaces the 3D model area with an `ImageLabel` (`view.picture`) and a holder for `RuneArt.card`.
- `SpellMarket.init(context)`, `SpellMarket.open(tab: string?, selectId: string?)`, `SpellMarket.isOpen() -> boolean`, `SpellMarket.refresh()`; opened by `SpellMarketPrompt` under "Spell Merchant"; tabs `Spells, Elements, Behaviors, Modifiers`; rows from `Defs.byKind`; row status "Owned", the price, or a lock with "Level N"; detail numbers per the spec's "Numbers shown"; the button per the spec ("Buy · N coins", "Need N more coins", "Reaches level N", "Equip to slot N", "Owned · open the forge" which closes the shop and opens the forge on that rune); sends `Remotes.Market:FireServer(...)` and redraws from `State`. During tutorial `rune` it opens on Elements with Frost selected and the three level-1 runes glow.
- The Wands & Staffs shop must look and work exactly as before.

- [ ] **Step 1: Check by eye** (saving off): open each tab, a locked row, an affordable rune, a ready spell; buy Frost with the tutorial at `rune`; capture each. And the Wands & Staffs shop unchanged (capture both tabs).
- [ ] **Step 2: Implement; repeat step 1 until right.**

### Task 9: The forge, HUD, arrows and the tutorial's new steps

**Files:** Modify `SpellbookController.luau`, `HUDController.luau`, `GuideArrows.luau`, `init.client.luau`, `studio/build_map.luau`

**Interfaces:**
- Forge: three rows of ten buttons (icon only, name under the row for the chosen one); unowned runes dimmed with a lock, click → toast "Learn it at the Spells Market · Level N"; a fourth row "Ready spells" (owned only; empty text "Buy ready spells at the Spells Market"); choosing one shows its picture and stats, and the button reads "Equip" (sends `Market:FireServer("equip", id, slot)`); preview from `RuneArt.picture` or `RuneArt.card`; Test Spell sends `{SpellId}` for a chosen ready spell (the server's `test` already accepts any valid, owned config); `Book.open(slot?, runeId?)` unchanged. The anvil's `ForgePrompt` is no longer created by `build_map.luau`, the client no longer opens the forge from it, and the existing prompt is deleted from the place once (record it in the wiki).
- HUD: Runes popover "Runes X / 30" and "Next in the Spells Market: <name> at level N"; banner texts for `rune` and `forge` from the spec; during `forge` the Spellbook button glows and bobs; the level notification lists newly available market items; "NEW RUNE LEARNED" follows a purchase (`learned`), with Open Spellbook.
- Arrows: `STEPS.rune` — route from the spawn over the bridge and left at the crossroads to the Spells Market counter (mirror of `STEPS.wand` in x), marker over the Spell Merchant, text "Spells Market".
- Forge during `forge`: opens preselecting the newest rune, target slot = first empty, Create & Equip glows.

- [ ] **Step 1: Write the tutorial check** (Review Focus 5) as a `check_casts.luau` section run with a fresh test player (saving off, `devReset`): steps go `wand → rune → forge → train`; closing the shop without buying keeps `rune` and its banner; opening the forge at `rune` does not advance; a rejoin (`devRestore` of the saved table) at `forge` shows the forge banner; buying a second rune at `forge` stays at `forge`; Create & Equip moves to `train`.
- [ ] **Step 2: Run; expected FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run; expected PASS; walk the whole new-player tutorial by hand in a playtest and capture each step's banner and arrows.**

### Task 10: Checkpoint 1 wiki, final check and commit

**Files:** `raw/2026-12-08-feedback-spells-market.md` (already saved), `wiki/sources/feedback-2026-12-08-spells-market.md` (new), `wiki/entities/spells-market.md` (new: the shop, tabs, prices, levels), `wiki/entities/ready-spells.md` (new: the ten, recipes, params, prices), updates to `spell-system`, `elements`, `behaviors`, `modifiers`, `status-effects`, `progression` (charges superseded; milestones superseded; level gates; start coins), `onboarding` (new steps), `hud-and-spellbook` (forge rows, Ready spells, popover, notifications), `lobby` (Spell Merchant prompt, anvil prompt gone), `effects-and-audio` (new handlers), `architecture` (module splits, `Market` remote, check scripts), `open-questions`, `index`, `log`; `AGENTS.md` (`studio/check_spells.luau`, `studio/check_casts.luau` in the repo map).

- [ ] **Step 1: Write the pages** with dated decision entries for each owner decision in the spec's "Decisions taken with the owner".
- [ ] **Step 2: Run** `python3 tools/wiki_lint.py` (0 problems), `python3 tools/push_src.py <id> --check` (0 differences), `studio/check_spells.luau` (ok), and `check_casts.luau` in a final playtest (all pass); restore the place with `push_src.py` after the saving-off test.
- [ ] **Step 3: Commit** on `spells-market`: "Turn the Spells Market into a shop for 30 runes and ten ready spells, and teach it in the tutorial".

---

## Checkpoint 2 — Effects and sounds (coarse)

- **Task 11: More VFX sources.** Extend the transfer (scratch scripts, not in the repo) to MeshParts (`AssetService:CreateMeshPartAsync(MeshId)` plus `TextureID`, size and material) and Beams; copy the chosen pieces into `VFXSource` (candidates from the review and the `VFX` mesh folder: spikes and ground spikes, tornado and wind meshes, leaf, beam and shockwave meshes, water spray and splash, holy and power effects, black holes, auras). Check: each new source shows correctly in an Edit-mode preview.
- **Task 12: Library stages.** In `build_vfx.luau`: every element gets `Cast, Bolt, Impact, Burst, Ground, Vortex, Strike, Beam, Wave`; status sets `Crack, Soak, Poison, Daze` (and a drain wisp); modifier looks (`Shards`, `Pool`, `Gravity`, `Volatile`, `Siphon`). Earth's rocks and Nature's leaves and thorns from meshes or parts where no particle fits. Daylight rule: big sprites' Brightness ≤ 2.5. Check: an Edit-mode stage preview per element (contact sheet), then a playtest recording of every behavior for three elements.
  Carried from checkpoint 1: the client's beam is not cut at walls (the server's ray stops at the first wall); the Beam and Wave stage formats (ruling R22); the Strike stage's scale for Rain's drops (radius ÷ 4, tried only on a Lightning copy).
- **Task 13: Sounds.** A third sheet: per new element `cast, impact, burst, vortex` (28); behaviors `beam_charge, beam_loop, meteor_fall, rain, nova, wave, orb, barrage` (8); `learned_rune, learned_spell` (2). Prompts in `tools/audio/make_audio.py` (`SFX3`), `make_audio.py sfx3` and `sheet3`, upload with `upload_audio.py`, `build_audio_module.py` writes `AudioAssets` with `regions3`; `sfx()` looks in sheets 1, 2, 3. Check: a playtest plays each without errors (by ear: the owner).
- **Task 14: Wiki, playtest, commit** ("Give the new elements and behaviors their own effects and sounds").

## Checkpoint 3 — Ready spells' signatures and art (coarse)

- **Task 15: Signature effects and sounds.** `build_vfx.luau` builds `Signatures.<SpellId>` overriding stages (Radiant Cannon's charge sphere and thick gold beam, Meteor Storm's burning rocks, Arcane Cataclysm's giant rune, Thunder Judgement's sky bolt, and so on); the client prefers `Signatures[spell]` over the element's stage when the Fx event carries `spell`. Ten signature sounds on the third sheet (it is rebuilt and uploaded once more). Check: a recording of each ready spell at real speed.
- **Task 16: Art.** `tools/ui_art/add_icons.py`: 21 `rune_<id>` icons; 100 `paint_<element>_<behavior>` paintings (the 9 existing pairs reuse their `None` previews); 10 `spell_<id>` paintings and icons; upload through the Studio MCP; `build_assets_module.py`; `RuneArt` then finds them. Check: the shop and forge show every picture (capture each tab).
- **Task 17: Wiki, playtest, commit** ("Give the ten ready spells their own look, sound and painting").
