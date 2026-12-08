---
type: concept
tags: [progression, ui, map]
aliases: [Onboarding, Tutorial, First minutes, Guide arrows, Arrow trail, First wand]
updated: 2026-12-08
reviewed: true
---
# Onboarding

A new player's first minutes. They spawn in the [[lobby]] with 100 coins and no wand. Gold arrows on the ground lead them to Wands & Staffs, where the coins buy exactly the first wand. The arrows then lead to the mission portal, and the first trip through it ends the tutorial. The point is that every player has seen the market and bought something before their first fight.

## Current design

Code: `tutorial` in `ProgressionService.luau` (the step), `GuideArrows.luau` (the arrows), the banner in `HUDController.luau`, `Portal.allowed` in `PortalService.luau` (the portal's lock).

| Step | The player has | Arrows | Banner (in the lobby) | Ends when |
|---|---|---|---|---|
| `wand` | 100 coins, no wand, no hotbar | From beside the spawn circle, over the bridge, right at the crossroads, to the counter of Wands & Staffs; an arrow hovers over the Wand Merchant, labelled "Wands & Staffs" | "Get your first wand!" · "Follow the arrows to Wands & Staffs" | A wand is bought |
| `portal` | Set Spark with Fireball in slot 1 | From the market back to the crossroads and north to the foot of the gate's stairs, and the same from the spawn circle; an arrow hovers before the portal, labelled "Mission portal" | "Adventure awaits!" · "Follow the arrows and step into the portal" | The portal lets the player through, into their first mission run ([[missions]]) |
| `done` | | None | None | |

- The step is part of the saved progress ([[progression]]), so a player who leaves halfway continues where they were, and a returning player never sees it again.
- **Without a wand** nothing can be cast, the hotbar is not shown, the Spell Forge does not open, and the portal does not let the player through: each says "Buy your first wand at Wands & Staffs" (the portal at most every 2 s; a cast only on the training ground, where it would otherwise work).
- **The first wand** is Set Spark, 100 coins, which is the whole starting purse (`Config.StartCoins`). It comes with Fireball in slot 1, so the player can fight at once; the forge is taught as before, by the first rune discovered ([[hud-and-spellbook]]).
- **On the training ground or in a mission**, with a wand in hand, the banner is "Cast your spell!" until the first cast, as before.

**The arrows** ([[effects-and-audio]])

- A trail of gold chevrons, one every 4 studs and 4.2 wide, lying on whatever the path crosses: the loam, the bridge's deck, the path. They point the way and flow the same way, away from the player, at two chevrons a second (8 studs a second, half a walk), and a wave of light runs down the trail.
- The trail is beams with a scrolling texture, built on the player's own client: only they see it, and it costs nothing per frame but the light wave.
- The trail from the spawn starts beside the sigil and curves onto the path. Straight ahead of a new player, their own character would hide it from the camera behind them.
- The hovering arrow bobs, keeps its size on screen and shows through everything in front of it, so it is seen from the spawn through the trees and the stall's awning.
- The routes are coordinates in `GuideArrows.luau`, taken from `studio/build_map.luau`. If the lobby's paths move, they must follow.

**Checked in a Studio playtest on 2026-12-08** (one player, desktop): a new player's HUD, banner and trail; the trail from the spawn camera, from above and at the market; the chevrons pointing towards the market; buying the wand, the banner and trail changing to the portal; the portal moving a player with a wand and the arrows going; a player without a wand walking into the portal and staying in the lobby with the message; the forge staying shut without a wand; the step surviving a rejoin. The trail's flow was measured after the owner saw it running backwards: with the texture slowed 500 times, two captures 8.8 s apart showed the chevrons 0.09 of a chevron further from the player, as the speed predicts. The hovering arrow was seen only with "shows through everything" turned off, because Studio's screen capture leaves such overlays out. Not checked: phones, how it reads to a real new player, a second player.

## Decisions

- **2026-12-08 — New players buy their first wand.** They get no wand at spawn, and just enough coins for the first one. *Why:* the owner: "we will have them to buy first one, so they would see the market during the tutorial" ([[feedback-2026-12-08-equipment-economy-tutorial]]). *Instead of:* a free wand in hand at spawn, as before.
- **2026-12-08 — Moving arrows on the ground lead the way.** *Why:* the owner asked for "nice and dynamic moving arrows guiding player to the market". *Instead of:* a text instruction alone.
- **2026-12-08 — The first wand comes with Fireball.** *Why:* the brief's first kill within seconds of arriving in the mission; the forge already has its own lesson at the first rune. Claude's proposal, approved by the owner. *Instead of:* an empty wand and a second tutorial stop at the Spell Forge.
- **2026-12-08 — The portal is shut without a wand.** *Why:* a player in Mission 1 without a wand cannot do anything. Claude's proposal, approved by the owner.
- **2026-12-08 — A second step leads to the portal.** *Why:* after buying, a new player stands at the market with no next thing to do; the portal is behind them. Claude's proposal, approved by the owner.
- **2026-12-08 — The arrows flow away from the player.** The first build's chevrons pointed forward but slid back towards the player, four times faster than meant: a beam's `TextureSpeed` runs from `Attachment0` to `Attachment1`, and in Stretch mode it counts texture lengths, not studs. It is now −2. *Why:* the owner: "arrows should be going always from player and not backwards". The direction had been judged by eye from two screenshots, which a fast repeating pattern defeats.
- **2026-12-08 — The chevron is drawn by script, the hovering arrow by fal.ai.** *Why:* the trail's tile must repeat cleanly and have a clean transparent edge, which generated images do not give; the arrow is a single icon like the others ([[gui-art]]).

## Open questions

- The trail's routes are fixed lines from the spawn and the market. A player who wanders sees them from wherever they are, but the trail does not start at their feet.
- Whether the tutorial should also stop at the Spell Forge once spell charges exist ([[open-questions]]).

## Related

[[equipment]] · [[progression]] · [[lobby]] · [[hud-and-spellbook]] · [[effects-and-audio]]
