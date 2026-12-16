---
type: concept
tags: [progression, combat, balance, spells]
aliases: [Equipment, Wands and staffs, Gear, Wands & Staffs, Carry limit, Swap, Item in hand]
updated: 2026-12-16
reviewed: true
---
# Equipment

A player's wand or staff is their equipment. It is bought with coins at Wands & Staffs in the [[lobby]], held in the right hand, makes every spell stronger, and stores the player's spells, forged or bought ready ([[ready-spells]]): three in a wand, four in a staff. Wands are the starting tier and staffs the next one, so the first staff is a little better than the last wand. A new player starts with the first wand, Set Spark, in hand (since 2026-12-15, [[onboarding]]). Since 2026-12-16 the Wizard Gear window shows the items carried as weapon slots, puts owned ones in from anywhere, and enchants each slot for more damage and mana, a level that stays with the slot when a better item goes in ([[gear-and-enchanting]]).

## Current design

Code: `Config.Equipment`, `Config.CarrySlots`, `Config.SwapCooldown`, `Config.ShopRange` and `Config.cooldown` in `src/ReplicatedStorage/Spellsmith/Config.luau`; `ProgressionService.luau` (the inventory, buying, equipping, swapping); `SpellService.luau` and `EnemyService.luau` (the bonuses in combat); `hold` in `Main.server.luau` (the model in hand); `MarketController.luau` (the shop).

**The ten items**

| Item | Price (coins) | Spell damage | Damage taken | Spell cooldown | Max mana | Spell slots |
|---|---:|---:|---:|---:|---:|---:|
| Wand I · Set Spark | 100 | ×1.00 | 0% | 0% | 100 | 3 |
| Wand II · Bound Amethyst | 200 | ×1.08 | −3% | −2% | 100 | 3 |
| Wand III · Suspended Focus | 450 | ×1.16 | −6% | −4% | 100 | 3 |
| Wand IV · Twin Satellites | 800 | ×1.25 | −9% | −6% | 100 | 3 |
| Wand V · Crowned Star | 1,300 | ×1.35 | −12% | −8% | 100 | 3 |
| Staff I · Walnut Crook | 2,000 | ×1.42 | −14% | −9% | 110 | 4 |
| Staff II · Silver Horns | 3,000 | ×1.55 | −17% | −11% | 120 | 4 |
| Staff III · Sunwheel | 4,500 | ×1.70 | −20% | −13% | 130 | 4 |
| Staff IV · Jeweled Crescent | 6,500 | ×1.85 | −23% | −15% | 140 | 4 |
| Staff V · Astral Compass | 9,000 | ×2.00 | −26% | −18% | 150 | 4 |

The models are the [[wand-upgrades]] and the [[wizard-staffs]]. A run of [[mission-1-forest-path]] pays 350 coins the first time and 250 after ([[progression]]).

**What the item in hand does**

| Bonus | Rule |
|---|---|
| Spell damage | Every hit's damage is the spell's damage × the item's multiplier, rounded by the enemy ([[spell-system]]). A Fireball of 22 hits for 31 with Walnut Crook. Test Spell uses it too |
| Damage taken | An enemy's hit is reduced by the item's percentage: a slime's bite of 3 becomes 2.58 with Walnut Crook |
| Spell cooldown | A spell's cooldown × (1 − the percentage): Fireball's 0.65 s becomes 0.59 s with Walnut Crook. Server and client both use `Config.cooldown` ([[mana-and-cooldowns]]) |
| Max mana | Staffs raise the maximum of 100 by 10 to 50. Taking a smaller item in hand clamps the mana to its maximum |
| Spell slots | The hotbar shows the item's slots: three or four ([[hud-and-spellbook]]) |

Only the item in hand counts. A carried item that is not in hand gives nothing.

**Spells live in the item**

- Each owned item keeps its own spells. The Spell Forge writes into a slot of the item in hand; it does not open without one. The Spells Market's Equip writes a ready spell there too, and a ready spell bought goes into the first empty slot of the item in hand ([[spells-market]]).
- The first item a player buys comes with Fireball in slot 1. Every later item starts as a copy of the spells in hand at the moment it is bought, so an upgrade never empties the hotbar; a staff's fourth slot starts empty.
- Each item's slots keep their own cooldowns for the session.

**Owning, carrying and swapping**

- A player owns every item they bought, for good. Owned items and their spells are saved ([[progression]]).
- They carry one item. From level 8 they carry two (`Config.CarrySlots`). Since 2026-12-14 a reborn player keeps carrying two whatever the level (a rebirth takes the level back to 1, [[rebirths]]), and the Arcane Holster pass adds one more place (two below level 8, three from it; [[shop]]); losing the pass sends the extra item back to the inventory (`Config.carryLimit`).
- The item's spell damage multiplier is multiplied by the cape worn and the rebirths since 2026-12-14 ([[player-stats]]); its defense and mana count towards Power.
- Buying puts the new item in hand and presents it with the [[item-reveal]]. Equip, in the shop, does the same for an owned one: an item already carried is switched to; a free carry place is filled; otherwise it takes the place of the item in hand.
- Buying and equipping work only within 24 studs of the Wand Merchant (the shop's prompt reaches 13). Since 2026-12-16 an owned item can also be put into a weapon slot from anywhere with the Wizard Gear window's Change (one carried in another slot trades places), and a carried one put in hand with its Hold ([[gear-and-enchanting]]).
- Since 2026-12-16 each carried place is a weapon slot (Weapon I, II, III) with its own enchant level, +0 to +20: +4% spell damage and +3 mana a level while its item is in hand. The level stays with the slot whatever goes into it ([[gear-and-enchanting]]). Since the night of 2026-12-16 the item in hand wears that level's enchant aura, in the item's own colours and along its whole length, seen by every player ([[gear-and-enchanting]]).
- With two carried, R or the Swap button beside the hotbar takes the other one in hand, at most once a second. The hotbar, the bonuses and the model change with it. Swapping does not work while the forge or the shop is open.

**The shop** (Browse shop at the Wand Merchant; [[lobby]])

The full-screen shop lists five wands and five staffs on two tabs. Since 2026-12-11 it is the Spells Market's book (`MarketBookView.luau` with `cards`, `turntable` and `compare`), after the owner's mock-up: the "Wands & Staffs" lettering, the Wands and Staffs tabs on the leather band; on the left page a card per item (generated parchment cards, the selected one gold) with a turning 3D thumbnail, the name and the price, "Owned", or a green "◆ In hand" / "◆ Carried" pill; in the middle, in the astrolabe, a star chart inside a new ring with the selected item turning on a painted pedestal (drag to turn it, or the two arrow buttons; "Drag to rotate" under them), with its particle effects drawn over it since 2026-12-12, as they show on the rack and in the hand (`PreviewParticles.luau`, [[vfx-library]]); on the right page the tier ("Wand II") with a star, the name with an illuminated capital, and a table "Bonus · In hand · Selected" over the five numbers above, green where the selected one is better and red where it is worse. Until 2026-12-11 it was its own purple panel view (`MarketView.luau`). Below it a line says how many items are carried, and the button reads "Buy · N coins", "Need N more coins", "Equip" or "In hand"; since 2026-12-12 "Need N more coins", which still looks shut, opens the [[coin-store]], and so does the "+" on the purse. The purse shows the player's coins. It opens on the first wand not owned yet. In Studio it also has "DEV: reset progress" and "DEV: +1,000 coins"; the server refuses both elsewhere. On phones in landscape its "Wands & Staffs" lettering stands on its side in the margin left of the book (since 2026-12-12, [[hud-and-spellbook]]).

**Checked in a Studio playtest on 2026-12-11** (one player, desktop, the owner's save, nothing bought): the shop opened at the Wand Merchant on both tabs, the wand and staff thumbnails and the large model on the pedestal, the table's colours, the "In hand" pill, "Need N more coins" with the latch; no errors. Not checked: dragging the model, buying and equipping in the new view (the controller's calls are unchanged), portrait and phones.

**Checked on 2026-12-12** (one player, desktop, the owner's save, nothing bought): Bound Amethyst and Crowned Star in the open shop with their effects over the pedestal, all ten items through the shop's preview code side by side. Not checked: dragging with the effects on, portrait and phones.

**In the hand**

The server clones the item's model from `ServerStorage.Spellsmith.Wands` or `Staffs`, attaches its grip to the right hand and points the wand out of the fist. A staff sits in the palm with its crown angled down, forward and to the player's right in the safe lobby. It lifts upright in front of the right shoulder on entering the training ground or a mission. `CastGestures.luau` blends the change over 0.32 s. It is named `Wand` either way, cannot be touched or hit, and carries an invisible `Tip` at its crown where casts flare. Its crystals keep turning ([[effects-and-audio]]). From Wand II up it carries its tier's particle effects on its grip, the same as on the shop's rack and wall: a little more with every tier, Staff I the least ([[vfx-library]]). A place without the models gets a plain wooden stick instead. The Wizard Gear window's picture of the wizard carries the item as the lobby does (since 2026-12-16, `CastGestures.restingArm`; [[gear-and-enchanting]]).

**Checked in desktop Studio on 2026-12-10.** All five staff models stayed seated in the palm and clear of the head, torso and legs during the change from idle to ready and back. Astral Compass also cleared those body parts during movement and all three casting gestures. Swapping to a wand and back restored each grip. The staff returned to the ready stance after respawning in Mission 1.

**Checked in a Studio playtest on 2026-12-08** (one player, desktop): buying Set Spark with the starting 100 coins and Walnut Crook with DEV coins, by clicking the shop's button; the staff and the wand in the hand; four slots and 110 mana with the staff, three and 100 with the wand; Fireball hitting the dummy for 31 with the staff; a cast 0.35 s after the last refused; a slime's bite taking 2.58; equipping a second item and swapping with R, with a second R 0.3 s later refused (carrying two was tried with the level temporarily set to 1); the forge saving into slot 4; leaving and joining again with the same items, coins and spells. Not checked: phones, a second player, the shop's layout on small screens after its new rows, reaching level 8 by play.

## Decisions

- **2026-12-08 — Wands first, staffs next.** Five wands and five staffs form one ladder of ten; Walnut Crook, the first staff, is a little better than Crowned Star, the last wand. *Why:* the owner: "wands are the starting equipment and staffs like next level, so basically first staff should be a bit more powerful than last wand" ([[feedback-2026-12-08-equipment-economy-tutorial]]). *Instead of:* two parallel families.
- **2026-12-08 — Spells are stored in the item: three in a wand, four in a staff.** *Why:* the owner's design: an item is a preset of spells, and a staff shows a fourth slot. *Instead of:* three slots that belong to the player, or the earlier "two wands of four slots from the start" ([[spell-system]]).
- **2026-12-08 — Carry one; two from level 8.** *Why:* the owner: one wand at the beginning, more "with level once progress enough … maybe two at first". Level 8 is about two clears of Mission 1 (840 XP). It also gives levels a first purpose ([[progression]]). *Instead of:* carrying everything owned.
- **2026-12-08 — Three bonuses on every item, and max mana on staffs.** Damage, damage taken and cooldown rise with each tier; staffs add 10 mana a tier. *Why:* the owner asked for damage and defense, perhaps cooldown, and "maybe smth else would make sense": a fourth spell needs a bigger pool, and it gives staffs a reason beyond bigger numbers. *Instead of:* mana regeneration, which would change how long Fireball can be held ([[mana-and-cooldowns]]).
- **2026-12-08 — First prices and values.** The table above; every number is a first guess in `Config.Equipment`. *Why:* the owner asked that upgrades be "worth upgrading"; they approved the table. To be tuned by playtest ([[open-questions]]).
- **2026-12-08 — A new item copies the spells in hand.** *Why:* buying an upgrade should not leave the player with an empty hotbar in the middle of the lobby; forging is free, so nothing is lost by it. Claude's call. *Instead of:* empty slots on every new item.
- **2026-12-08 — Buying equips.** *Why:* a player who pays for an item wants to hold it; it also makes the tutorial one click. Claude's call. *Instead of:* Buy and then Equip, as in the shop's first preview ([[feedback-2026-12-08-wand-merchant-ui]]).
- **2026-12-08 — Items are changed at the merchant, swapped anywhere.** *Why:* it keeps the market the place for equipment, and the server can check the distance. *Instead of:* an inventory screen that works everywhere. Superseded on 2026-12-16 by [[gear-and-enchanting]]: owned items go into a weapon slot from anywhere in the Wizard Gear window; buying stays at the merchant.
- **2026-12-08 — Swap is R, with a one-second cooldown; each item keeps its own cooldowns.** *Why:* Q is Dash. Two items are two sets of spells; mana still limits how much can be cast, and the cooldown stops rapid flipping. Claude's call. *Instead of:* cooldowns shared between items.
- **2026-12-08 — The real model in the hand, without the coloured tip.** The item's own crystals stay as made; the old stick's tip took the element's colour. *Why:* a glowing ball on the crown would cover the owner's art. *Instead of:* tinting the crystals.
- **2026-12-08 — Better items look more magical.** Every item from Wand II up carries particle effects that grow with its tier, in hand and in the shop; Wand I has none and Staff I very little. *Why:* the owner's request ([[feedback-2026-12-08-vfx-for-items-and-spells]]); an upgrade should be seen as well as felt. The effects themselves are on [[vfx-library]]. *Instead of:* the same look for every tier but the satellites and star of Wands IV and V.
- **2026-12-11 — Wands & Staffs is the Spells Market's book.** *Why:* the owner: "our Wands & Staffs market still has old UI, we need it to have this new style", with a mock-up ([[feedback-2026-12-11-book-tabs-wands-shop]]). The pieces the market's art lacked (item cards, the star chart, ring, pedestal, arrows, tab band, lettering) were generated with Nano Banana 3 ([[gui-art]]). *Instead of:* the purple panel view.
- **2026-12-08 — The shop lists numbers, not descriptions.** The staff descriptions of the inspection build are gone: both tabs show the comparison. *Why:* staffs now have numbers, and five rows fill the panel.

- **2026-12-10 — Carry staffs low and raise them where spells work.** Use the right palm as the grip and turn the shaft with the arm. *Why:* the owner’s [[feedback-2026-12-10-staff-holding-poses|references]] call for two silhouettes, and the long shaft crossed the body during the ordinary arm swing. *Instead of:* a fixed upright weld.
- **2026-12-12 — The shop shows the items' particle effects.** *Why:* the owner: "Make sure wands and staffs shows their particle effects in store too, not just after buying" ([[feedback-2026-12-12-wand-staff-colours]]). The large model and the item reveal show them; the row thumbnails stay plain, small and many. *Instead of:* only on the rack and in the hand.
- **2026-12-12 — Short of coins, the button opens the Coin Shop.** *Why:* that is when a player wants coins ([[coin-store]]). *Instead of:* a button that could not be pressed.
- **2026-12-14 — A third carry place with the Arcane Holster; two kept after a rebirth.** *Why:* the owner asked for passes; a third item is a convenience that does not sell power ([[shop]]). A rebirth must not take away the second place the player had ([[rebirths]]). *Instead of:* a third place from a level.

## Open questions

- Every price and bonus is a first guess. Mission 1 alone pays for the wands (about 11 runs for all five); the staffs are meant for later missions that pay more ([[open-questions]]).
- A third carry place without the pass, and what else levels should give ([[progression]]); since 2026-12-14 levels give health and mana ([[player-stats]]).
- Whether a carried item that is not in hand should show on the character, for example on the back.

## Related

[[progression]] · [[onboarding]] · [[item-reveal]] · [[spell-system]] · [[mana-and-cooldowns]] · [[hud-and-spellbook]] · [[wand-upgrades]] · [[wizard-staffs]] · [[vfx-library]] · [[lobby]]
