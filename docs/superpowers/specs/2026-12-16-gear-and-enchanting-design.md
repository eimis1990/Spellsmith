# The gear screen and enchanting — design

Date: 2026-12-16. Project 2 of the redesign of 2026-12-15 (`docs/superpowers/plans/2026-12-15-redesign-roadmap.md`).
The owner asked for it to be planned and built in one go ("Take your own decisions to get the best result"), with the
two reference pictures of the first conversation (a "Character Equipment" paper doll and a "Rune Forge" upgrade screen)
as inspiration. Their own calls: the staff, wand and cape slots are live; the other slots show dark with a padlock
instead of the word "Coming". Everything else below is Claude's call, made for clarity first: a player should see at a
glance what they wear, what an upgrade costs, and exactly what it adds.

## Goals

- One window for everything a wizard wears: what is equipped, its numbers, changing it, upgrading it.
- An upgrade that is easy to read: one button, the cost in two currencies, every stat it changes shown before and after
  with the gain in green, and a celebration when it lands.
- Power that keeps growing for the endless tower, earned there and never bought with Robux alone.
- Items that look stronger as they are enchanted, for the player and for everyone who sees them.

## The window

The menu's Stats button becomes **Gear** (same picture) and opens the **Wizard Gear** window (`WizardWindow.luau`,
the meta windows' frame, 1500 × 800 design pixels) with three tabs:

| Tab | What it holds |
|---|---|
| Gear | The paper doll: five slots on the left (Head, Cape, Wings, Robe, Boots), the wizard in the middle (their own avatar, turning slowly, draggable, with name, level, Power, health and mana), the weapon slots and Grimoire, Amulet and Ring on the right, and a detail pane for the chosen slot |
| Enchant | The forge: the live slots on the left, the chosen item turning over a spinning magic circle in the middle with its level ("+3 → +4"), and on the right every stat before and after, the cost and the Enchant button |
| Stats | The old Wizard Stats window's content: Power, every stat and the coins and XP multipliers |

Purses for essence and coins sit at the tabs' right end.

**Slots.** Live: the weapon slots (one per wand or staff carried: Weapon I, II and, with the Arcane Holster, III; the
one in hand is tagged IN HAND) and the Cape. A weapon slot that is not open yet (II before level 8) is dark with a
padlock and "Level 8". Head, Wings, Robe, Boots, Grimoire, Amulet and Ring are dark with a padlock; choosing one says it
comes in a future update.

**The detail pane** (Gear tab) shows the chosen slot's item: name, kind and rarity, its enchantment and look ("+7 ·
Glowing"), its numbers, and three buttons: Enchant (to the Enchant tab), Change (the items owned for that slot, each
with its numbers; Equip puts one in) and, for a carried weapon, Hold (puts it in hand). Equipping owned wands, staffs
and capes works anywhere from here; buying still happens at the merchant and in the Cape Hall.

## Enchanting

**The level belongs to the slot.** Weapon I +7 stays +7 when a better staff goes into Weapon I, and the Cape slot's
level stays when another cape is worn. A wizard never loses an upgrade by buying better gear, so enchanting is worth
doing from the first minutes. The window says so in one line.

| Slot | Each level adds |
|---|---|
| A weapon slot | +4% spell damage, +3 mana (while its wand or staff is in hand) |
| Cape | +12 health, +1% defense (while a cape is worn) |

Levels run from +0 to +20 (`Config.Enchant`). Reaching level L costs `40 × L²` coins and `10 × L` essence: +1 costs 40
coins and 10 essence, +5 1,000 and 50, +10 4,000 and 100, +20 16,000 and 200 (114,800 coins and 2,100 essence for a
slot from +0 to +20). An upgrade always succeeds: no success rate (failing feels bad, and a paid chance would fall under
Roblox's rules on paid random items).

**Looks.** Every five levels the item's look steps up, in the window and in the world for every player:

| Levels | Look | Colour | On the item in the world |
|---|---|---|---|
| +1 to +4 | Enchanted | lilac | nothing yet |
| +5 to +9 | Glowing | sky blue | a few sparkles |
| +10 to +14 | Radiant | violet | more sparkles and a soft light |
| +15 to +19 | Blazing | gold | an aura of sparks and a stronger light |
| +20 | Ascended | rose | the strongest aura and light |

A level that reaches a new look gets a bigger celebration with the look's name.

## Essence

A violet crystal currency, earned only in the endless tower (co-op will be the second source) and never sold, so Robux
alone cannot buy enchantments. Saved with progress.

| Source | Essence |
|---|---|
| A tower enemy | 1 × the stage's strength, rounded (at least 1); a boss 20 × strength; summons nothing |
| A stage's first clear | 5 + the stage number, three times as much on a boss stage |

A new wizard has enough for their first +1 after Stage 1 or 2. In the tower an essence counter hangs under the tower bar
and the crystals fly into it; elsewhere essence shows in the Wizard Gear window. When an enchant can be paid for, the
Gear button shows its dot, and the first time (after the tutorial) a hint points at it.

## Server rules

- `Remotes.Gear` gains "enchant" (a slot key: "w1", "w2", "w3", "cape"), "carry" (an owned item into a weapon slot),
  "hold" (a carried weapon slot into hand) and "wear" / "unwear" (an owned cape), all checked on the server.
- `Stats.compute` adds the in-hand weapon slot's and the Cape slot's levels; `Progression.damageMult`, `maxMana` and
  `defense` read the same numbers, so the client's figures and the server's damage agree.
- Saved: `essence` and `enchant = { w = { l1, l2, l3 }, cape = l }`.

## Not now

Rune sockets (perhaps attuning an item to an element rune owned), set bonuses, the seven locked slots, wings against
capes, essence from co-op.
