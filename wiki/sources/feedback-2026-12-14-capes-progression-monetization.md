---
type: source
tags: [progression, balance, ui, map, effects, workflow]
aliases: [Capes progression monetization request, Twenty capes request, Monetization request, Rebirth request, Cape Hall request]
updated: 2026-12-14
reviewed: true
---
# Feedback 2026-12-14: twenty capes, player stats, rebirths and monetization

The owner asked for a review of the game and three things, as a goal to finish for publishing: better capes (ten more, twenty in all, each adding spell damage, the weakest and simplest first and the strongest and most magical last; from about the eleventh, glowing parts that are the cloth's own gradients and glowing areas, not neon stripes; matched materials, nothing overlapping), a place in the lobby for them (two lines of ten, properly spaced, each cape levitating without turning, a full-screen view with its stats and a buy button when pressed); a real progression (player stats: health, mana, and a "power" number made of everything); and what makes players progress, come back and invite friends, with monetization taken seriously: game passes, rebirths, bundles and more, all easy to see in the lobby with floating presentations, art generated with fal.ai. Saved in `raw/2026-12-14-feedback-capes-progression-monetization.md`. Claude researched what earns on Roblox (passes as the entry, developer products as most of the revenue, nothing paywalled, Roblox's referral system and invite prompts, the paid-random-items rules) and built the whole set without further questions, then asked before making the passes and products on Roblox; the owner answered "Yes, create them" and they were made the same day ([[shop]]).

## Current design

| The owner asked | Built | Page |
|---|---|---|
| Ten more capes, twenty in all, a ladder of damage | Tiers XI to XX: Sakura Mantle, Phoenix Plume, Aurora Veil, Abyssal Leviathan, Dragonscale Mantle, Amethyst Geode, Phantom Veil, Solar Eclipse, Nebula Sovereign, Archmage Regalia. Every cape adds spell damage (+2% at tier I to +75% at XX) and health (+5 to +180); a rarity colours each (Common to Mythic); XIV to XX need rebirths | [[wizard-capes]] |
| Glowing parts that are the cloth's own, not neon stripes | Each new cloth painted by Nano Banana 3 over its own layout, with glow masks in gradients: blossoms brighter towards the hem, feather tips burning gold, aurora curtains, bioluminescent spots growing down tentacles, molten seams between scales, a geode's glowing heart, a soul flame, an eclipse's corona, a galaxy's core, an arcane circle; the Phantom Veil fades to nothing at its hem | [[wizard-capes]] |
| Matched materials, nothing overlapping | New 3D pieces built to sit clear of the cloth, head and arms: layered feather cards riding the cloth's bones, dragon horns and amethyst clusters on the shoulders outside the head's width, a short capelet over the cape, a rayed collar; hoods dropped where they would cover an emblem | [[wizard-capes]] |
| Two lines of ten, spaced, levitating, not spinning | The Cape Hall, the lobby's new east wing: twenty stands facing each other across a carpeted aisle, tiers I to X on one side and XI to XX on the other, each cape floating over its stand in front of a banner, bobbing without turning | [[lobby]], [[wizard-capes]] |
| Pressed: full screen with stats and a buy button | E at a stand, or a click or tap on a cape, opens the cape viewer: the cape large and turnable, its stats with bars, what it changes over the cape worn, what it needs, its price, and Buy, Wear or Take off; arrows step through all twenty | [[wizard-capes]] |
| Player stats: health, mana, power | Health and mana grow with every level and rebirth; damage comes from the item, the cape and rebirths; Power sums them (200 for a new wizard, about 2,640 at level 70 with ten rebirths and the best gear), shown on the HUD, over every head and on two lobby leaderboards; a Wizard Stats window | [[player-stats]] |
| Rebirths | From level 25 (and 5 more each time) a wizard can be reborn: level back to 1, everything else kept, +10% damage, +25% coins, +20% XP, +25 health and +10 mana each time, up to 10; the top capes need them; the Rebirth Altar at the hall's end | [[rebirths]] |
| Passes, bundles and more, easy to see, floating presentations | The Shop (Featured bundles, Passes, Potions, Coins) in the Coin Shop's style; five passes (VIP, 2x Coins, 2x XP, Arcane Holster, Sky Walker), three potions, three bundles (Starter Pack first); floating, bobbing displays of all of them in the hall's entrance plaza; a Shop button that beats on the HUD; a Starter Pack word a minute after loading; all their pictures generated with Nano Banana 3 | [[shop]] |
| Reasons to come back, to invite friends | A 7-day login streak, playtime gifts every visit, three daily quests with a bonus, codes, +10% coins and XP per friend in the server, invite rewards through Roblox's referral system, Premium and group bonuses, server-wide announcements of rebirths and top capes, name plates and leaderboards | [[daily-rewards]], [[player-stats]] |

Checked in Studio playtests on 2026-12-14 (desktop and an emulated iPhone 14; a throwaway save key, deleted after): see [[wizard-capes]], [[player-stats]], [[rebirths]], [[shop]] and [[daily-rewards]].

## Decisions

- **2026-12-14 — Twenty capes, the new ten the most magical.** The owner's request; the designs, numbers and rarities are Claude's. Details on [[wizard-capes]].
- **2026-12-14 — A hall of capes in a new east wing.** Claude's placement for the owner's two lines of ten. Details on [[lobby]].
- **2026-12-14 — Stats, Power and rebirths that keep everything but the level.** Claude's design for the owner's request. Details on [[player-stats]] and [[rebirths]].
- **2026-12-14 — Passes, potions and bundles, sold for speed, nothing locked behind Robux.** Claude's. Details on [[shop]].
- **2026-12-14 — The passes and products are not made on Roblox yet.** They need the owner's word (a developer product cannot be deleted); until then Studio grants them for testing and live servers say "Coming soon!". Details on [[shop]]. Superseded on 2026-12-14 by "The passes and products are made" below.
- **2026-12-14 — The passes and products are made.** At the owner's word ("Yes, create them"), the same day: five game passes and six developer products at the prices proposed, their ids in `Config`. Details on [[shop]].

## Related

[[wizard-capes]] · [[lobby]] · [[player-stats]] · [[rebirths]] · [[shop]] · [[daily-rewards]] · [[coin-store]] · [[hud-and-spellbook]] · [[gui-art]] · [[architecture]] · [[open-questions]]
