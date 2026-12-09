# Spells Market, 30 runes and ten ready spells — design

Date: 2026-12-08. Owner: the repo owner (Spellsmith). Approved approach: **A, extend the rune system**.

## Intent

The Spells Market in the lobby has a salesman and a counter but sells nothing: pressing E there opens the Spell Forge. The owner wants it to be a real shop, in the same full-screen style as Wands & Staffs, selling runes and ready-made spells for coins, so that coins have a second use and spells become something players save for and look forward to. At the same time the game grows from 9 runes to 30 (10 elements, 10 behaviors, 10 modifiers) and gains ten ready spells that look and sound spectacular: different projectiles (rocks, wind balls), beams in the style of a Kamehameha, and huge area spells that mark the ground with a circle first. The owner's words are in `raw/2026-12-08-feedback-spells-market.md`.

Success: a player walks up to the Spell Merchant, browses four tabs, buys what their level allows, forges with what they own (or equips a ready spell), and the new spells look and sound like a step up from everything before.

## Decisions taken with the owner (2026-12-08)

- **Purchases are permanent.** A rune or a ready spell is bought once and owned for good, like a wand. Forging stays free. The unbuilt "spell charges" decision of 2026-12-07 is dropped.
- **Three free runes, the rest bought.** Every player owns Fire, Projectile and None. Every other rune (including today's Frost, Lightning, Burst, Vortex, Chain and Echo) and every ready spell is bought with coins.
- **Progress opens the shelves.** Each rune and ready spell has a level; below it the shop shows it locked with "Level N". Defeats no longer unlock runes.
- **Players keep what they have.** Runes unlocked by defeats before this change stay owned.
- **The market's E opens the shop; the forge opens from the HUD's Spellbook button** (and B, and an empty slot), anywhere, as today.
- **Every combination stays playable** (10 × 10 × 10 = 1,000). Art is one painting per element × behavior (100), with the modifier as a badge, instead of one per combination.
- **Ready spells are their own, stronger spells** with their own look and sound. They are bought, never forged. Each costs more than its three runes together, and the bigger its effect and damage, the higher its price.
- **The content and the numbers below** were proposed by Claude and accepted by the owner ("all good"). Every number is a first guess to tune by play.
- **The tutorial teaches the market and the forge.** After the first wand, the arrows lead to the Spells Market to buy one rune, then the player is guided to open the forge and combine a new spell, then to the training ground (the owner: "extra step after buying wand direct player to buy one spell or element and then next step player should press and open forge and guide him to combine new spell in forge and then guide to training ground").

## Goals

1. The Spells Market shop: full screen, four tabs (Spells, Elements, Behaviors, Modifiers), purse, buying, levels, server-authoritative.
2. 21 new runes that work with every other rune, with server logic, client effects, status effects and sounds.
3. Ten ready spells built on the runes, each with a signature look, sound and painting.
4. A forge that fits ten runes per row and can put an owned ready spell into a slot.
5. Saves that carry the new ownership and keep every existing player's runes, items and spells.

## Non-goals

- Spell charges, selling back, trading, gifting, refunds.
- Rune levels or upgrades; per-player rune stats.
- New missions or enemies. Balancing by play (numbers are first guesses).
- A phone-specific shop layout beyond the scaling the Wands & Staffs shop already uses.

## Anti-goals (would make it a failure even if it "works")

- Any existing player losing runes, coins, items or forged spells when this ships.
- The client deciding a price, a purchase, ownership, damage or a level.
- A combination that errors or does nothing (every one of the 1,000 and every ready spell must build and cast).
- Effects so heavy that a Rain or Beam visibly drops the frame rate, or brightness that washes the screen out (see the VFX library's daylight rule).
- Pack VFX content or anything made from it landing in the repo.

## Constraints

- AGENTS.md rules: the wiki changes with the game (every decision above gets a wiki entry), `src/` equals the place, balance numbers live in `Config.luau` / `SpellDefinitions.luau` / `EnemyService` `Types`, the server decides everything, playtests must not change the owner's save (or reset it afterwards), no combination coded individually.
- The two VFX places stay open in Studio; pack copies live only in `ServerStorage.Spellsmith.VFXSource`; `studio/build_vfx.luau` is the only route into `ReplicatedStorage.SpellsmithVFX`.
- Sounds: fal.ai sonilo (`tools/audio/`), one new uploaded sheet for the batch (Roblox limits audio uploads a month).
- Images: fal.ai (`tools/ui_art/`), uploaded through the Studio MCP; ids in the generated `UIAssets.luau`.
- Saves are live: the DataStore `SpellsmithPlayer_v1` is read and written by Studio playtests too.

## The content

### Elements (data in `Defs.Elements`)

| Element | Colours | Damage × | Mana × | Speed × | Status (kind) | Price | Level |
|---|---|---:|---:|---:|---|---:|---:|
| Fire | orange/red | 1.0 | 1.0 | 1.0 | burn (existing) | free | — |
| Frost | blue/white | 0.9 | 1.0 | 1.0 | slow (existing) | 150 | 1 |
| Lightning | violet/pale | 1.3 | 1.1 | 2.4 | stun (existing) | 250 | 3 |
| Earth | amber/brown | 1.15 | 1.05 | 0.75 | **crack**: takes +20% damage for 4 s | 400 | 4 |
| Wind | white/mint | 0.85 | 0.95 | 1.6 | **knockback**: pushed 8 studs from the hit | 500 | 5 |
| Water | blue/teal | 0.95 | 1.0 | 1.1 | **soak**: slowed to 75% for 3 s; Lightning hits on it ×1.5 | 600 | 6 |
| Nature | green/lime | 0.9 | 1.0 | 1.0 | **poison**: 20% of the hit per second for 5 s, separate from burn | 700 | 7 |
| Light | gold/white | 1.1 | 1.1 | 1.3 | **daze**: cannot attack for 2 s, still moves | 900 | 9 |
| Shadow | dark violet/black | 1.1 | 1.1 | 1.0 | **drain**: heals the caster 15% of the damage | 1,000 | 10 |
| Arcane | pink/magenta | 1.25 | 1.2 | 1.0 | none | 1,200 | 12 |

Resistance rules stay as today: an enemy that resists an element takes its share of the damage and none of its status. Bosses' and golems' `ccMult` applies to crack, soak, daze durations and knockback distance the way it does to slow and stun. Knockback and daze never apply to an unpullable enemy beyond `ccMult`.

### Behaviors (data in `Defs.Behaviors`, one server executor and one client handler each)

| Behavior | What it does | Damage | Cooldown | Mana | Price | Level |
|---|---|---|---:|---:|---:|---:|
| Projectile | (existing) | 22 | 0.65 | 8 | free | — |
| Burst | (existing) | 38 | 2.5 | 25 | 150 | 1 |
| Vortex | (existing) | 9 × 8 ticks | 5 | 40 | 300 | 3 |
| Barrage | 5 bolts in a 36° fan, speed 80, range 70; each hits the first enemy in its path | 11 each | 1.5 | 16 | 450 | 4 |
| Nova | a ring bursting out from the caster, radius 12, enemies knocked outward | 30 | 3 | 26 | 550 | 5 |
| Wave | a wall 12 wide rolls forward 42 studs at 45 studs/s, hitting each enemy once; passes through enemies | 30 | 3.5 | 30 | 650 | 6 |
| Orb | a slow orb (18 studs/s, range 48) that passes through enemies and every 0.3 s hits all within 4.5; stops at walls | 8 per pulse | 5 | 38 | 800 | 8 |
| Beam | a charge of 0.35 s, then a ray 45 long and 3 wide from the wand for 1 s, hitting everything on it every 0.2 s; stops at the first wall; the origin follows the caster, the direction is fixed at the cast | 12 × 5 ticks | 4 | 32 | 1,000 | 9 |
| Meteor | a circle (radius 9) appears at the aimed spot (≤ 60 studs), then 1.1 s later a strike lands there; up to 12 enemies | 70 | 6 | 45 | 1,200 | 11 |
| Rain | for 3 s, 15 strikes fall at random points within radius 10 of the aimed spot, each hitting radius 3.2; a circle marks the area | 14 each | 7 | 50 | 1,400 | 13 |

Multi-impact behaviors (Barrage bolts, Beam ticks, Orb pulses, Rain drops) trigger their modifier on each primary impact, within the per-cast budget of 12 modifier impacts, as Vortex ticks do today. Persistent behaviors respect limits in `Config` (alive per player, targets per tick) like `MaxVortexPerPlayer`.

### Modifiers (data in `Defs.Modifiers`; one server executor each where it acts after an impact)

| Modifier | Effect | Damage × | Mana × | Cooldown × | Price | Level |
|---|---|---:|---:|---:|---:|---:|
| None | (existing) | 1 | 1 | 1 | free | — |
| Chain | (existing) | 1 | 1.4 | 1.25 | 150 | 1 |
| Echo | (existing) | 1 | 1.3 | 1.2 | 250 | 3 |
| Rapid | faster and weaker | 0.75 | 0.8 | 0.6 | 350 | 4 |
| Shards | the hit sprays 4 shards outward along the ground (10 studs), each hitting the first enemy not already hit at 40% | 1 | 1.3 | 1.15 | 450 | 5 |
| Siphon | each enemy hit by a primary impact gives back 2 mana (10 at most per cast) | 1 | 1.1 | 1 | 500 | 6 |
| Gravity | enemies within 10 of the impact (pullable ones) are dragged to it over 0.6 s | 1 | 1.3 | 1.2 | 600 | 7 |
| Lingering | a pool of the element (radius 5) stays 3 s, hitting everything in it for 15% every 0.5 s | 1 | 1.35 | 1.2 | 700 | 8 |
| Overcharge | more power | 1.4 | 1.6 | 1.2 | 900 | 10 |
| Volatile | every enemy the spell kills explodes: 50% in radius 7 | 1 | 1.25 | 1.1 | 1,000 | 12 |

`SpellFactory` gains a modifier `damageMult` (default 1). Rapid and Overcharge are data only.

### Ready spells (data in a new `Defs.Spells`)

A ready spell is a recipe (element, behavior, modifier), a damage bonus over the forged combination, optional mana and cooldown factors, **signature parameters** that override the behavior's numbers for this spell, its own effect set and sounds, a level and a price.

| Spell | Recipe | Damage × | Signature parameters | Level | Price |
|---|---|---:|---|---:|---:|
| Boulder Crash | Earth + Projectile + Shards | 1.6 | big slow boulder: hit radius 2.5, speed × 0.8 | 5 | 1,500 |
| Tidal Barrage | Water + Barrage + Echo | 1.5 | 7 bolts, 50° fan | 6 | 1,800 |
| Gale Sphere | Wind + Orb + Gravity | 1.5 | orb radius 6, speed 22 | 7 | 2,000 |
| Thornstorm | Nature + Wave + Lingering | 1.5 | wall 16 wide, travels 50 | 8 | 2,400 |
| Void Lance | Shadow + Beam + Siphon | 1.6 | thin (2) and long (60), 1.2 s | 10 | 3,000 |
| Radiant Cannon | Light + Beam + Overcharge | 1.8 | charge 0.9 s, thick (6), 1.4 s | 12 | 3,600 |
| Absolute Zero | Frost + Nova + Lingering | 1.6 | radius 16, pools ring the caster | 13 | 3,800 |
| Meteor Storm | Fire + Rain + Volatile | 1.7 | 24 meteors over radius 14 in 3.5 s | 15 | 4,500 |
| Thunder Judgement | Lightning + Meteor + Chain | 1.9 | radius 12, chain jumps 5 | 17 | 5,500 |
| Arcane Cataclysm | Arcane + Meteor + Echo | 2.2 | radius 14, a 1.6 s rune before the blast | 20 | 7,000 |

Each costs more than its three runes bought separately (checked when the data loads). A slot can hold either a forged config `{ ElementId, BehaviorId, ModifierId }` or a ready spell `{ SpellId }`; `SpellFactory` builds both, and the self-check covers all 1,000 combinations and every ready spell.

### Economy context

Mission 1 pays about 250 coins a run (350 the first time). All runes together cost about 17,000 coins and the ready spells 36,000; that is meant to span later missions. Levels: XP for the next level stays 40 + 20 × level (level 8 is about two clears, level 20 about ten).

## The shop

- **Opening**: the Spell Merchant gets a "Browse spells" prompt (E), like the Wand Merchant's "Browse shop". The forge prompt on the counter goes. The server checks distance on every purchase (as `Config.ShopRange` does for Wands & Staffs).
- **Look**: the Wands & Staffs view (`MarketView`), titled "Spells Market": header with purse and close; four tabs (Spells, Elements, Behaviors, Modifiers); a list of rows (picture, name, and "Owned", the price, or "Level N" with a lock); a detail panel with the large picture, the description, the numbers, and one button.
- **Numbers shown**: elements — damage, mana, speed factors and the status; behaviors — damage, cooldown, mana, and its shape in words; modifiers — the effect and the three factors; ready spells — damage (with the item in hand's multiplier, as the forge shows it), cooldown, mana, what it does, and its three runes.
- **The button**: "Buy · N coins", "Need N more coins", "Reaches level N" (disabled), or for an owned ready spell "Equip to slot N" (puts it in the first empty slot of the item in hand, or the forge's target slot; no wand → "Buy your first wand at Wands & Staffs"). For an owned rune: "Owned · open the forge".
- **After buying**: a short reveal in the style of the item reveal (rune icon or spell painting, "RUNE LEARNED" / "SPELL LEARNED") and a sound; buying a ready spell also equips it into the first empty slot when there is one.
- **Server**: a new `Shop` action on the existing `Gear` remote, or a new remote `Market` (`buy`, kind, id); the server checks the id exists, the level, the coins, not owned, and the distance; it spends the coins, grants, saves, and sends `State`. DEV buttons in Studio as in Wands & Staffs ("DEV: unlock all", "+1,000 coins", reset).

## The forge

- Opens from the Spellbook button, B and an empty slot, anywhere (not from the market any more).
- Three rune rows of ten small buttons (icons; the chosen one framed, with its name under the row). Runes not owned are dimmed with a lock and "Spells Market · Level N" on hover / when clicked; they cannot be chosen.
- A fourth row: **Ready spells**, owned ones only (empty state "Buy ready spells at the Spells Market"). Choosing one shows its painting, stats and description, and the button becomes "Equip" with the same target-slot badge.
- Preview: the painting for the element × behavior (100), with the modifier's rune as a badge; the 27 existing paintings stay as they are for their exact combinations. Ready spells show their own painting.
- Test Spell works for ready spells too.

## Onboarding (the tutorial's new steps)

| Step | Arrows | Banner (lobby) | Ends when |
|---|---|---|---|
| `wand` | to Wands & Staffs (as today) | "Get your first wand!" | a wand is bought |
| `rune` (new) | from the player to the Spells Market's counter; the hovering arrow over the Spell Merchant, "Spells Market" | "Learn your first rune!" · "Follow the arrows to the Spells Market" | any rune is bought |
| `forge` (new) | none; the HUD's Spellbook button glows and bobs | "Forge a new spell!" · "Open your Spellbook (B) and combine your new rune" | a spell is saved with Create & Equip |
| `train` | to the training ground (as today) | "Learn to cast!" / "Hit the training dummy! · N / 5" | five hits: level 2 |
| `portal` | to the portal (as today) | "Adventure awaits!" | the first trip through the portal |

- The starting purse becomes 250 (`Config.StartCoins`): 100 for Set Spark and 150 for the first rune. Frost, Burst and Chain cost 150 and need level 1, so a new player can buy any one of them; the other runes keep the levels above.
- During `rune`, the shop opens on the Elements tab with Frost selected; the three affordable runes glow in their tabs.
- Buying the first rune shows "RUNE LEARNED"; when it closes, the forge step's banner and the Spellbook button's glow appear. Opening the forge then preselects the new rune and targets the first empty slot (slot 2), and Create & Equip glows. Test Spell works as always near the dummy.
- The training step counts hits from any spell, the new one included.
- Existing saves: only players still at `wand` get the new steps. A save at `train`, `portal` or `done` goes on as before (the owner's own save included). A save with no carried item is put back to `wand` with a purse of at least 250, as the current rule does with 100.

## HUD and notifications

- Runes popover: "Runes X / 30" and "Next in the Spells Market: <name> at level N".
- On a level-up that opens shelves, the level notification lists what is new in the Spells Market, with a button that says where (no "Open Spellbook").
- The "NEW RUNE DISCOVERED" notification now follows a purchase instead of a defeat, with "Open Spellbook" as before (this keeps the forge's lesson for a new player).

## Saving and migration

- `data.unlocked` (rune set) stays; `data.spells` is the new set of owned ready-spell ids; slot contents may be `{ SpellId }`.
- `fresh()`: only Fire, Projectile, None. `restore()`: keeps every saved rune that still exists (existing players keep milestone runes), keeps owned spells that exist, drops unknown ids, validates slot contents of both kinds.
- The defeat milestones (`Config.Milestones`) are removed; `defeats` stays counted (it may be shown or used later).
- No DataStore key change (`SpellsmithPlayer_v1`, `v = 1` packs stay readable; new fields are optional).

## Effects and sounds (the VFX library and the audio sheet)

- Every element supplies library stages: Cast, Bolt, Impact, Burst, Ground, Vortex, Strike, and two new ones, **Beam** (a beam body: a Roblox `Beam` with a pack texture plus particles along the line, and a muzzle and end glow) and **Wave** (the wall's particles). Fire, Frost and Lightning gain Beam, Wave and (Fire, Frost) Strike.
- Behaviors draw with those stages: Barrage = several Bolts; Orb = a Bolt scaled up with a pulse ring; Nova = Burst from the caster with a ground ring; Wave = the Wave stage moving; Beam = the Beam stage; Meteor = Ground circle (held for the delay) + Strike falling + Burst; Rain = Ground circle + Strikes at the drops + small Impacts.
- Modifiers that act get visuals: Shards (shards flying out), Lingering (a pool from the element's Vortex floor scaled down), Gravity (an inward swirl), Volatile (a small Burst on each death), Siphon (a mana wisp to the caster).
- New statuses get Status sets (Crack, Soak, Poison, Daze, Drain heals with a green-gold wisp on the caster; knockback has a puff).
- Ready spells get a `Signatures.<id>` set that overrides the element's stages for that spell (for example Radiant Cannon's charge sphere and thick gold beam, Meteor Storm's flaming rocks, Arcane Cataclysm's giant rune).
- Sources: the two VFX places first (they have lightning, water, smoke, holy, power, black holes, auras, fire, rings, arcs, meshes such as shockwaves and spikes); recoloured and resized in `build_vfx.luau`; where nothing fits (rocks for Earth, leaves and thorns for Nature, beam bodies), built from parts, meshes or generated textures, still in the build script or as library pieces made in Studio.
- Sounds (sonilo, one new sheet, a slight random pitch as today): per new element cast / impact / burst / vortex (28), behaviors (beam charge and loop, meteor fall, rain, nova, wave, orb hum, barrage volley: about 8), ready spells' signature sounds (10), and shop sounds (rune learned, spell learned: 2).

## Art (fal.ai, `tools/ui_art/`)

- 21 rune icons (`rune_<id>`) in the existing style.
- 100 paintings `paint_<element>_<behavior>` at the preview size (the existing 9 element × behavior pairs can reuse their `None` previews); hotbar spell icons are cut from them (256 px).
- 10 ready-spell paintings `spell_<id>` and their icons.
- Tab icons for the shop if needed (`cat_spell`).

## Delivery in three checkpoints (each playtested, with the wiki updated and committed)

1. **Systems**: data for all runes and ready spells, executors, statuses, Factory, saving and migration, shop and forge UI, prompts, HUD texts, notifications, the tutorial's two new steps. New elements and behaviors draw with simple tinted effects (existing stages tinted to the element's colours) and the existing sounds re-pitched.
2. **Effects and sounds** for every new element, behavior, modifier and status, from the VFX places; the new sound sheet.
3. **Ready spells' signatures** (effects, sounds), the 21 rune icons and the 110 paintings.

## What is left to the builder

- Exact layout of the shop's and forge's panels within the existing style; the reveal's wording.
- Which pack effect makes each stage, and how it is tuned (by eye, in daylight, in the lobby and Mission 1).
- The sound and image prompts.
- Small numbers not listed here (projectile hit radii, pulse ring sizes, particle rates), and adjusting any listed number where play shows it is broken, recorded in the wiki.
