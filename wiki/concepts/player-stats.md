---
type: concept
tags: [progression, combat, balance, ui]
aliases: [Player stats, Stats, Power, Health, Max health, Mana stat, Mana regen, Damage multiplier, Coin multiplier, XP multiplier, Name plates, Leaderboards, Stats.luau, Wizard Stats]
updated: 2026-12-16
reviewed: true
---
# Player stats

Since 2026-12-14 every wizard has stats that grow as they progress: health and mana from their level and rebirths, spell damage from the item in hand, the cape worn and rebirths, defense from the item and resistances from the cape, and one number for all of it, **Power**. Coins and XP earned in play are multiplied by passes, potions, VIP, rebirths, friends in the server, Roblox Premium and the group. Since 2026-12-16 the enchantments of the weapon slot in hand and the Cape slot add to damage, mana, health and defense ([[gear-and-enchanting]]). The numbers are worked out by one shared module on the server, which uses them, and on the client, which shows them: on the HUD (a Power badge, the HP and MP bars), in the Wizard Gear window (its Stats tab and its forge's before and after; a window of its own, Wizard Stats, until 2026-12-16), over every wizard's head and on the lobby's leaderboards ([[feedback-2026-12-14-capes-progression-monetization]]).

## Current design

Code: `Stats.luau` (shared, `Stats.compute`), `Config.Stats`, `Config.Rebirth`, `Config.Social`; `ProgressionService` (`profile`, `stats`, `damageMult`, `applyHealth`, `maxMana`, `regen`, `earn`, the State's `stats` and `bonusLines`); `StatsWindow.luau` (the Wizard Gear window's Stats tab), `GearInfo.luau` (the forge's before and after), `MetaHUD.luau`, `NamePlates.luau` (client); `LeaderboardService.luau` (server).

**The stats** (`Stats.compute`; L is the level, R the rebirths)

| Stat | Rule | A new wizard | Level 50, 5 rebirths, Staff V, Archmage Regalia |
|---|---|---:|---:|
| Health (the character's MaxHealth) | 100 + 4 × (L − 1) + 25 × R + the cape's health + 12 a Cape slot level (a cape worn) | 100 | 601 |
| Mana | 100 (`MaxMana`) + the item's mana + 2 × (L − 1) + 10 × R + 3 a level of the weapon slot in hand | 100 | 298 |
| Mana a second | 12 (`ManaRegen`) + 0.1 × (L − 1) | 12 | 16.9 |
| Spell damage | the item's multiplier × (1 + the cape's damage %) × (1 + 10% × R) × (1 + 4% a level of the weapon slot in hand) | ×1.00 | ×5.25 |
| Defense | the item's percent off every hit + 1% a Cape slot level (a cape worn) | 0% | 26% |
| Resistance | the cape's share of each element's damage ([[wizard-capes]]), averaged over the ten | 0% | 45% |
| **Power** | health + mana + 200 per whole of damage over 1 + 5 per defense percent + a quarter of the resistances summed over the ten elements, rounded | 200 | 1,992 |

At level 70 with ten rebirths and the same gear Power is about 2,640. The right column has no enchantments; both slots at +20 would add 240 health, 60 mana, ×1.8 damage and 20% defense (Power about 3,230). The levels count only with something in the slot (`Config.Enchant`, [[gear-and-enchanting]]). The numbers in the right column are worked out from the rules with Staff V's ×2.00 damage, 26% defense and +50 mana ([[equipment]]) and the Archmage Regalia's +75% damage, +180 health and 45% against everything ([[wizard-capes]]).

- Health is set on the character when it spawns (full) and whenever the stats change: a higher maximum adds the difference to the current health, a lower one only caps it (`Progression.applyHealth`). The HUD's HP bar shows it. Enemy attacks were not changed, so a stronger wizard takes the same hits with more health.
- Mana is the server's and the client's own prediction alike (the State's `stats.mana` and `stats.regen`; `init.client.luau` uses them).
- Spell damage: every cast and Test Spell use `Progression.damageMult` (SpellService), where only the item's multiplier counted until 2026-12-14; since 2026-12-16 it includes the weapon slot's enchantment, and `Progression.defense` the Cape slot's (at most 90% from the item and the enchantment together, before the cape's resistance and the shield).

**Coins and XP** (`Progression.earn`, for every coin and XP earned in play: enemies, mission bonuses, the Reward Vault, quests)

| | Coins | XP |
|---|---|---|
| Doubled by | the 2x Coins pass, a coin potion (×4 with both) | the 2x XP pass, an XP potion |
| Then + percent | VIP 25, rebirths 25 each, friends in the server 10 each (up to 4), Premium 10, the group 10 | VIP 25, rebirths 20 each, friends 10 each, Premium 10 |

So coins go from ×1 to ×17.4 (both doubles, VIP, ten rebirths, four friends, Premium, the group). Daily rewards, gifts, codes and bought coins are not multiplied (nor, until 2026-12-15, the tutorial's training hits). The Wizard Stats window lists each bonus a player has (`Stats.bonusLines`).

**Where they show**

- **HUD**: the Power pill in the player panel, where the player's name stood until the evening of 2026-12-14 (`HUDController.luau`; a larger badge beside the panel before, `MetaHUD.luau`'s): the power icon and the number ("1,287") with "Rebirth 5" at its right end once reborn, in line with the HP and MP bars; a tap opens the Wizard Gear window on its Stats tab (the Wizard Stats window until 2026-12-16). Beside the panel a pill for each running potion with its time left ("2x Coins 29:41", `MetaHUD.luau`) ([[hud-and-spellbook]]).
- **The Wizard Gear window's Stats tab** (`StatsWindow.luau`; until 2026-12-16 the Wizard Stats window, with the "Wizard Stats" lettering, [[gui-art]]): Power large; the level and rebirths, health, mana, mana a second, spell damage, defense, the average resistance, the cape worn and the item in hand, each with its slot's enchant level ("Jeweled Crescent +7"); under "Earning" the coins and XP multipliers and every bonus that makes them; what the next rebirth gives; buttons "Boost in the Shop" (its Passes tab) and "Rebirth".
- **Name plates** (`NamePlates.luau`): over every wizard's head, drawn by each client from the attributes the server keeps (`Level`, `Rebirths`, `Power`, `VIP`): a gold crown for VIP, the display name (gold for VIP), "Lv 23 · Rebirth II · ⚡ 1,287". Roblox's own name over the head is hidden for that client. A player's own plate shows only with the camera pulled back past 14 studs; plates are not drawn past 90 studs.
- **Leaderboards** (`LeaderboardService.luau`): "MOST POWERFUL" (Power) and "TOP REBIRTHS" (rebirths, then level) in the lobby, either side of the walk from the bridge, facing the spawn ([[lobby]]). The top 10 of everyone who has played, from the OrderedDataStores `SpellsmithPower_v1` and `SpellsmithRebirths_v1` (key `u_<UserId>`); each player's scores are written every 90 s while they play and when they leave, only from a loaded save; the boards are drawn again every 90 s (`Config.Boards`) on a SurfaceGui the server makes on each board's Screen part.

**Checked in Studio playtests on 2026-12-14** (a throwaway save key, deleted after, and the test scores taken off the boards): at level 30 health 216 and mana 158 (Power 374); the Sakura Mantle bought: health 276, damage ×1.29, Power 562; reborn: health 185, mana 110, damage ×1.42, coins ×1.25, XP ×1.20; VIP coins ×1.50, a Mega Potion and VIP ×3.00; at level 50 with 5 rebirths and the Archmage Regalia health 601, damage ×2.62, Power 1,287 (no item in hand), each as the rules above give. The Power badge, potion pills, Wizard Stats window and a name plate seen; the boards drawn with entries. Not checked: two players (friend bonus, others' plates), Premium, a group, a live server's boards over time.

**Highest Stage** (since 2026-12-15): a third leaderboard, "HIGHEST STAGE", the middle of three along the lobby's south wall (Power at (−32, 150), Highest Stage at (0, 150), Rebirths at (32, 150)): each player's `tower.best` ([[endless-tower]]), in the OrderedDataStore `SpellsmithStage_v1` (`LeaderboardService.luau`); a score of 0 is not written.

## Decisions

- **2026-12-14 — Stats from levels, rebirths, the item and the cape; Power as their sum.** Health +4 and mana +2 a level, +25 and +10 a rebirth; damage multiplied by item, cape and rebirths; Power = health + mana + damage, defense and resistance points. *Why:* the owner asked for health and mana that increase and "a general power number which could be all stats combined"; levels gave nothing past level 20 before. One shared module keeps the server's numbers and the client's display equal. *Instead of:* a separate stat point system to spend (more UI, little gain), or Power as a level-only number.
- **2026-12-14 — Multipliers: doubles multiply, bonuses add.** The 2x passes and potions multiply; VIP, rebirths, friends, Premium and the group add percents. *Why:* doubling is what players expect a "2x" to do, while stacking every percent multiplicatively would run away. *Instead of:* everything multiplying.
- **2026-12-14 — Name plates and two leaderboards.** *Why:* progress others can see is a reason to progress (status), and boards near the spawn invite competition. *Instead of:* Roblox's leaderstats list only.
- **2026-12-16 — The Wizard Stats window becomes the Wizard Gear window's Stats tab; enchantments join the stats.** *Why:* gear, its upgrades and the stats they change belong together, and the menu has no room for another button ([[gear-and-enchanting]]). *Instead of:* a separate window for each.
- **2026-12-15 — A third leaderboard, Highest Stage, between the other two along the south wall.** *Why:* the tower's design: the highest stage is what the tower is played for. *Instead of:* two boards by the walk to the bridge (2026-12-14), which the new lobby moved.

## Related

[[progression]] · [[rebirths]] · [[wizard-capes]] · [[equipment]] · [[mana-and-cooldowns]] · [[shop]] · [[daily-rewards]] · [[hud-and-spellbook]] · [[lobby]] · [[architecture]]
