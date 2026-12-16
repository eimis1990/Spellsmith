---
type: concept
tags: [progression, ui, balance, effects]
aliases: [Gear screen, Wizard Gear, Wizard Gear window, Enchanting, Enchant, Enchantment, Enchant level, Essence, Gear slots, Paper doll, WizardWindow, EnchantPage, GearInfo, ItemView, EnchantGlow, Project 2]
updated: 2026-12-16
reviewed: true
---
# Gear and enchanting

Project 2 of the redesign of 2026-12-15, built on 2026-12-16 ([[feedback-2026-12-16-gear-and-enchanting]]): the menu's Stats button became **Gear**, which opens the **Wizard Gear** window, one place for everything a wizard wears. Its Gear tab is a paper doll after the owner's picture: ten slots round the wizard's own avatar, three of them live (the weapon slots and the Cape), seven dark with a padlock until later updates. Its Enchant tab is a forge: one button raises a slot's level for coins and **essence**, a violet currency that drops only in the [[endless-tower]] and is never sold, and every stat the level changes is shown before and after. A level belongs to its slot, not its item, so a better wand, staff or cape never undoes an upgrade. Every five levels the item takes on a new look, in the window and in the world for every player. Its Stats tab is the old Wizard Stats window ([[player-stats]]).

## Current design

Code: the numbers in `Config.Enchant` and `Config.Essence` with `Config.enchantCost`, `enchantGrade`, `enemyEssence` and `clearEssence` (`Config.luau`); the stats in `Stats.luau`; the server's rules in `ProgressionService.luau` (`enchant`, `carry`, `hold`, `addEssence`, `enchantNow`, the Studio-only `devEssence` and `devEnchant`), `CapeService.wear` and `CapeService.glow`, the `Gear` remote's new actions in `Main.server.luau`, the looks in the world in `EnchantGlow.luau`; on the client the window in `WizardWindow.luau`, its forge in `EnchantPage.luau`, its Stats tab in `StatsWindow.luau`, the numbers it shows in `GearInfo.luau`, its pictures in `ItemView.luau`, essence's pops and flying crystals in `Rewards.luau`, the tower bar's counter in `TowerController.luau`, the Gear button and its dot in `MetaHUD.luau`, the first time's pointer in `Tutorial.luau`. Checks: the "gear:" section of `studio/check_casts.luau`.

**The window** (the meta windows' frame, 1500 × 800 design pixels, the "Wizard Gear" lettering over it)

| Tab | What it shows |
|---|---|
| Gear | Left: Head, Cape, Wings, Robe, Boots. Middle: the wizard (a copy of their character standing as in the lobby, a staff carried as it is there, ahead and pointing down, a wand pointing out of the fist; turned 30° to show the staff along its length and swaying 26° either way, the whole figure always in view; a drag turns it all the way round and it eases back) over a magic circle, with name, level and rebirths, Power, health and mana. Right: the weapon slots (two, three with the Arcane Holster) and Grimoire, Amulet, Ring. Far right: the chosen slot's pane |
| Enchant | Left: the live slots, each with its level and a red dot when its next level can be paid for, and one line: a level stays with its slot, and every enchant succeeds. Middle: the slot's item turning over two counter-turning magic circles in the colour of the look it is heading for, "+7 → +8", the look and when the next comes, and five pips up to the next look. Right: what the next level adds (each stat before, after and the gain in green), the cost in essence and coins (red when short, with what the wizard has), and Enchant |
| Stats | Power, health, mana and its refill, spell damage, defense, resistance, the cape and the item in hand with their levels, and the coins and XP multipliers ([[player-stats]]) |

Essence and coins show at the tabs' right end (a press on the coins opens the Coin Shop; on essence a line says where it drops). The window opens on the slot in hand.

**A slot's card** (Gear tab): the item's picture in a tile (a wand or staff in a viewport, drawn whole across the tile; a cape as the generated cape picture in its colours), the slot's name, the item's name and kind (a cape's rarity in its colour), the enchantment's badge under the picture in the look's colour, and IN HAND on the weapon in hand. A locked slot is dark, its picture a silhouette under a padlock, with its name only; Weapon II says "Unlocks at level 8", Weapon III "Arcane Holster pass". The owner chose the padlock over the word "Coming".

**The pane** (Gear tab): the slot, the item's name and kind, its enchantment ("+7", the look, "Radiant at +10"), its numbers (a wand's or staff's spell damage, defense, cooldowns, mana, spell slots; a cape's spell damage, health, levitation and its strongest resistances) with the enchantment's share in green, and the buttons: **Enchant** (to the forge, with the dot when it can be paid), **Change** (the items owned for the slot as tiles with their numbers and where each is; Equip or Wear puts one in, from anywhere; Take off for the cape worn) and, on a carried weapon not in hand, **Hold**. A locked slot shows its picture under a large padlock and why ("This slot opens in a future update.", "Reach level 8 to carry a second wand or staff. Swap between them with R.").

**Slots and their levels**

| Slot | Each level adds (`Config.Enchant`) | Counts while |
|---|---|---|
| A weapon slot (Weapon I, II, III: the places in `carried`) | +4% spell damage, +3 mana | its wand or staff is in hand |
| Cape | +12 health, +1% defense (off every hit) | a cape is worn |

Levels run from +0 to +20. A slot keeps its level whatever goes into it: Change puts an owned item into a weapon slot (one carried in another slot trades places; the levels stay where they are), the merchant's Equip and a purchase fill the slot in hand or the next free one, and wearing another cape keeps the Cape slot's level. Equipping owned gear works anywhere; buying is still at Wands & Staffs ([[equipment]]) and in the Cape Hall ([[wizard-capes]]).

**Cost of a level** (reaching level L: `40 × L²` coins and `10 × L` essence; it always succeeds)

| To | Coins | Essence | From +0, in all |
|---|---|---|---|
| +1 | 40 | 10 | 40 coins, 10 essence |
| +5 | 1,000 | 50 | 2,200 coins, 150 essence |
| +10 | 4,000 | 100 | 15,400 coins, 550 essence |
| +15 | 9,000 | 150 | 49,600 coins, 1,200 essence |
| +20 | 16,000 | 200 | 114,800 coins, 2,100 essence |

**Looks** (`Config.Enchant.grades`, every five levels; in the world by `EnchantGlow.luau`, on the wand's or staff's crown and over the cape's cloth, seen by every player)

| Levels | Look | Colour | In the world |
|---|---|---|---|
| +1 to +4 | Enchanted | lilac | nothing yet |
| +5 to +9 | Glowing | sky blue | a soft orb of light at the crown, sparkles |
| +10 to +14 | Radiant | violet | a bigger orb, more sparkles, a light |
| +15 to +19 | Blazing | gold | as Radiant, stronger, and sparks rising |
| +20 | Ascended | rose | the most of each |

**Enchanting** (the forge's button; the server checks everything): an enchant lands at once with the sixth sound sheet's "enchant", a flash through the circles, the item jumping, sparkles bursting out and the old numbers lit green a moment; a level that reaches a new look adds its name over the circle on turning rays ("GLOWING!") and "enchant_look". A refusal says why ("You need 15 more essence. It drops in the Endless Tower", "You need 600 more coins", "Put a wand or staff in that slot first", "Wear a cape to enchant the Cape slot", "This slot is fully enchanted"); the button itself says "Need 15 more essence" before it is pressed, and the line under it where to get what is short. Two enchants are at least 0.25 s apart.

**Essence** (`Config.Essence`; saved; never multiplied by passes, potions or bonuses, and never sold)

| Source | Essence |
|---|---|
| A tower enemy (one with an owner) | 1 × its stage's strength, rounded, at least 1; a boss 20 × strength; a summons none |
| A tower stage's first clear | 5 + the stage, three times as much on a boss stage (Stage 1: 6; 10: 45; 30: 105) |

A new wizard can pay for their first +1 after Stage 1 or 2. Each enemy's essence pops as "+1" beside a crystal where it fell; in the tower its crystals fly into a counter on the tower bar, between the stage and Lobby, each landing with a tinkle ("essence"). Elsewhere it shows in the window.

**Telling the player**: the Gear button's red dot (on phones the Menu's) while any slot's next level can be paid for, after the tutorial; and once, the first time that happens out of a fight in the lobby, the tutorial's pointer at the Gear button (or the phone's Menu) with ENCHANT ([[onboarding]]).

**Server rules** (`Remotes.Gear`): "enchant" a slot key ("w1" to "w3", "cape"); "carry" an owned wand or staff into a weapon slot (1 to the carry limit, or the next free one); "hold" a carried slot into hand (the swap's cooldown); "wear" / "unwear" an owned cape; in Studio "devEssence" (an amount) and "devEnchant" (a slot, a level). The weapon slot in hand and the Cape slot's levels are in `Stats.compute`'s profile (`Progression.enchantNow`), and `Progression.damageMult`, `maxMana` and `defense` read them too, so the server's damage and the window's numbers agree. Saved: `essence` and `enchant = { w = { l1, l2, l3 }, cape = l }`; a save from before has none and every slot at +0.

**Pictures**: the wands' and staffs' models are copied at start into `ReplicatedStorage.SpellsmithItems` (with their particle effects, which the pictures play as images), so their pictures show anywhere; the wizard is a copy of the local character; the slot pictures, the padlock, the essence crystal, a cape picture in light greys tinted per cape, and the window's lettering are the "gear" set of `tools/ui_art/gen_ui.py`, uploaded into `ShopArt.luau` ([[gui-art]]).

**Checked** (Studio, desktop, the owner's save with saving off and test saves; the ten "gear:" checks all pass, and the progression, HUD, first-minute, owner, tutorial and tower checks again): an enchant's cost and numbers, refusals with their reasons, a better wand keeping its slot's level, a carried wand never leaving a gap, Hold, a cape worn from far away with the Cape slot's level following it, the server's damage at +10 (a Fireball 22 → 31), the glow at +5 and gone at +0, a tower stage's enemies and first clear paying essence and the bar counting it, and the window's Gear button, Enchant tab and button. Looked at: all three tabs on a desktop and an emulated iPhone 16 Pro, the Change list, a celebration and a new look's at real speed, the glow by day. Not verified: a real phone and a thumb, the new sounds by ear, a second player seeing another's glow, a live server.

**Checked on the evening of 2026-12-16** (Studio, desktop, the owner's save with saving off), after the owner's screenshots ([[feedback-2026-12-16-gear-window-and-casting]]): the new "gear:" check clicks a Gear button, an empty Weapon II, Change, a wand and Equip, and the server put the wand in Weapon II; the picture of the owner's wizard holding the Jeweled Crescent matches their wizard in the lobby, seen from the same side (the arm, the staff's angle), and Set Spark points out of the fist; a drag of 110° turned the staff across the view and the camera stood back with nothing cut off. Not verified: a phone.

## Decisions

- **2026-12-16 — Built as the agreed Project 2, with Claude deciding what the outline left open.** The owner: "Take your own decisions to get the best result", with their two reference pictures as inspiration; their own call was the padlock on the slots that open later. *Why:* the roadmap's proposals were waiting on a design conversation the owner handed over. *Instead of:* a design conversation first.
- **2026-12-16 — One window, Wizard Gear, with Gear, Enchant and Stats tabs, in the Stats button's place (now Gear).** *Why:* the menu already has ten buttons; gear, its upgrades and the stats they change belong together, and the Stats window's content keeps a home. *Instead of:* a separate Enchanting window, or a gear window beside the Stats window.
- **2026-12-16 — Locked slots are dark with a padlock and their name, no "Coming".** The owner's call ("maybe lock pad icon would fit better"). A press on one says it opens in a future update.
- **2026-12-16 — An enchant level belongs to the slot, not the item.** *Why:* a player never loses an upgrade by buying better gear, so enchanting pays from the first minutes instead of only once the last staff and cape are bought; the window says so in one line. *Instead of:* a level per item, as the owner's picture showed ("Crystal Spore Staff +3"), which would have made players wait to enchant.
- **2026-12-16 — Each weapon slot (the places in `carried`) has its own level; the Cape slot has one.** *Why:* the two or three weapon slots on the paper doll each mean something, and a player who swaps between two items chooses which to strengthen. *Instead of:* one weapon level shared by every wand and staff, simpler but leaving the second slot without its own upgrade.
- **2026-12-16 — A weapon level adds 4% spell damage and 3 mana; a Cape level 12 health and 1% defense; +20 at most.** *Why:* each level moves Power visibly (a new wizard's +1 adds about 11, a level-55 wizard's about 37), offence on the weapon and survival on the cape, and +20 caps what the arena sees. First guesses. *Instead of:* crit chance and "Magic" from the picture, which the game has no stats for.
- **2026-12-16 — Cost: 40 × L² coins and 10 × L essence; always succeeds.** *Why:* the first levels cost little (+1: 40 coins and 10 essence), the last are an endgame sink (+20: 114,800 coins a slot), and essence ties the climb to the tower. No success rate: failing feels bad, and a paid chance (coins are sold) may fall under Roblox's rules on paid random items. *Instead of:* the picture's "Success Rate: 85%" and two materials (Runestone, Crystal).
- **2026-12-16 — Essence from the tower only, never sold, never multiplied.** *Why:* Robux alone must not buy enchantments, and the tower needs a reason to keep climbing and to farm cleared stages. Co-op will be its second source. *Instead of:* essence from missions too.
- **2026-12-16 — A new look every five levels, in the world for everyone.** *Why:* the owner asked that players see "how items changes"; a look shared with other players is something to show off. *Instead of:* only numbers.
- **2026-12-16 — Owned gear is equipped anywhere from the window; buying stays at the merchant and in the hall.** *Why:* changing what one wears should not need a walk; buying still shows the items in the world. *Instead of:* equipping at the merchant (wands, staffs) and in the Cape Hall (capes) only.
- **2026-12-16 — No rune sockets, set bonuses or drag and drop yet.** *Why:* one clear upgrade first; dragging is poor on phones. Sockets stay the roadmap's later idea.
- **2026-12-16 (evening) — The wizard's picture stands as in the lobby, the whole figure in view.** A staff is carried as the lobby carries it (`CastGestures.restingArm`, the same pose the game holds where spells do not work), a wand points out of the fist; the wizard is turned 30° so the staff shows along its length, sways 26° either way, and the camera stands back far enough for the whole sway, centred on the figure with its staff; while a drag swings the staff across the view it backs off further. *Why:* the owner, of the first picture: "it's broken... you can make avatar a bit zoomed out and holding wand or staff properly as it holds those in a game's safe zone (not fight ready pose)" ([[feedback-2026-12-16-gear-window-and-casting]]). The framing is Claude's: a staff carried ahead reaches far from the body, and a camera fitted to the body alone cut it off as the wizard turned. *Instead of:* the staff stood upright in the bare grip, its crown beside the face, and a slow full turn fitted to the body (the first build).

## Open questions

- Are the numbers right? The levels' gains, the costs, the cap of +20 and essence's rates are first guesses, tried by one player in Studio. Watch how fast a new player reaches their first +1 and whether enchanted wizards make the Battle Arena unfair.
- The seven locked slots (Head, Wings, Robe, Boots, Grimoire, Amulet, Ring): what goes in them, and wings against capes (both on the back, capes already levitate).
- Rune sockets, and set bonuses.
- Essence from co-op, once co-op exists.

## Related

[[equipment]] · [[wizard-capes]] · [[player-stats]] · [[endless-tower]] · [[hud-and-spellbook]] · [[gui-art]] · [[audio]] · [[onboarding]] · [[progression]] · [[feedback-2026-12-16-gear-and-enchanting]] · [[feedback-2026-12-15-endless-tower-coop-gear]] · [[open-questions]]
