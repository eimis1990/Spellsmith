---
type: concept
tags: [progression, ui, map]
aliases: [Onboarding, Tutorial, First minutes, Guide arrows, Arrow trail, First wand]
updated: 2026-12-08
reviewed: true
---
# Onboarding

A new player's first minutes. They spawn in the [[lobby]] with 100 coins and no wand. A line of gold arrows that starts at the player leads them to Wands & Staffs, where the coins buy exactly the first wand. The arrows then lead to the training ground, where five casts that hit the dummy teach casting and raise the player to level 2, and then to the mission portal; the first trip through it ends the tutorial. The point is that every player has seen the market, bought something and cast a spell before their first fight.

## Current design

Code: `tutorial`, `trainHits` and `Progression.trainingHit` in `ProgressionService.luau` (the step), `Config.TrainingHits`, `GuideArrows.luau` (the arrows), the banner in `HUDController.luau`, `Portal.refusal` in `PortalService.luau` (the portal's lock).

| Step | The player has | Arrows | Banner (in the lobby) | Ends when |
|---|---|---|---|---|
| `wand` | 100 coins, no wand, no hotbar | From the player, over the bridge, right at the crossroads, to the counter of Wands & Staffs; an arrow hovers over the Wand Merchant, labelled "Wands & Staffs" | "Get your first wand!" · "Follow the arrows to Wands & Staffs" | A wand is bought |
| `train` | Set Spark with Fireball in slot 1 | From the player back over the bridge, across the spawn circle and in through the training ground's gap onto its lawn; an arrow hovers over the dummy, labelled "Training dummy" | Off the lawn: "Learn to cast!" · "Follow the arrows to the training ground". On it: "Hit the training dummy!" · "Click to throw a Fireball · N / 5" | Five casts have hit the dummy: the player is level 2 |
| `portal` | The wand, level 2 | From the player over the bridge to the crossroads and north to the foot of the gate's stairs; an arrow hovers before the portal, labelled "Mission portal" | "Adventure awaits!" · "Follow the arrows and step into the portal", on the lawn too | The portal lets the player through, into their first mission run ([[missions]]) |
| `done` | | None | None | |

- The step is part of the saved progress ([[progression]]), so a player who leaves halfway continues where they were, and a returning player never sees it again.
- **Training**: a cast that hits the [[training-dummy]] counts once, whatever it does after (a burn's ticks do not count again), and only real casts count, not Test Spell from the forge. Each of the five hits (`Config.TrainingHits`) pays 12 XP, a fifth of the 60 from level 1 to level 2, so the XP bar fills with every hit and the fifth brings the "LEVEL UP" notification and its sound. Until then the portal refuses with "Hit the training dummy 5 times first".
- **Without a wand** nothing can be cast, the hotbar is not shown, the Spell Forge does not open, and the portal does not let the player through: each says "Buy your first wand at Wands & Staffs" (the portal at most every 2 s; a cast only on the training ground, where it would otherwise work).
- **The first wand** is Set Spark, 100 coins, which is the whole starting purse (`Config.StartCoins`). It comes with Fireball in slot 1, so the player can fight at once; the forge is taught as before, by the first rune discovered ([[hud-and-spellbook]]).
- **Buying it** shows the [[item-reveal]]: "WAND ACQUIRED", Set Spark turning over a sunburst, then the wand dropping into the hotbar, which appears with Fireball in it. The banner and the arrows of the next step are there when the reveal ends.
- **After the tutorial**, on the training ground or in a mission with a wand in hand, the banner is "Cast your spell!" until the first cast, as before.
- A save from before the training step existed goes straight on to the portal.

**The arrows** ([[effects-and-audio]])

- A line of gold chevrons that starts at the player's waist, follows them, and floats 2.6 studs above the ground along the route to the place to go: over the bridge's deck, along the path. The chevrons are 4 studs apart and 2.8 wide, face the camera from every side, point away from the player and flow that way at two a second (8 studs a second).
- The route is a fixed chain of beams. One more beam, the lead, runs from the player to the route point after the one nearest to them, and the chain before that point is switched off. So the line always begins at the player, shortens as they walk, and reaches back to them when they wander off the path. Within 3 studs of the route's end the lead goes out and the hovering arrow takes over.
- The line is built on the player's own client: only they see it.
- Seen from the camera straight behind a player who faces along the route, the first stretch of the line is behind their own character; it shows as soon as they or the camera turn.
- The hovering arrow bobs, keeps its size on screen and shows through everything in front of it, so it is seen from the spawn through the trees and the stall's awning.
- The routes are coordinates in `GuideArrows.luau`, taken from `studio/build_map.luau`: for the wand, from the spawn over the bridge and right at the crossroads to the counter; for the training, from the counter back to the crossroads, over the bridge, across the spawn circle and through the training ground's gap at (−17.8, 57.2) onto the lawn; for the portal, that way back to the crossroads and north to the foot of the gate's stairs. If the lobby's paths or the training ground move, they must follow.

**The training step, checked in a Studio playtest on 2026-12-08** (one player, desktop): after buying, the banner "Learn to cast!" and the arrow over the dummy; the line from the crossroads over the bridge towards the training ground, by eye; the portal refusing with its message; on the lawn the banner counting 0 / 5 to 4 / 5; the fifth hit giving level 2, the level-up event, the portal's banner and the arrow over the portal; no script errors. Not checked: walking the whole route by hand, phones.

**The first build, checked in a Studio playtest on 2026-12-08** (one player, desktop): a new player's HUD, banner and trail; the trail from the spawn camera, from above and at the market; the chevrons pointing towards the market; buying the wand, the banner and trail changing to the portal; the portal moving a player with a wand and the arrows going; a player without a wand walking into the portal and staying in the lobby with the message; the forge staying shut without a wand; the step surviving a rejoin. After the rebuild of the same day (the line from the player): the lead beam from the player's waist to the route, 16 studs long at the spawn, and the whole line seen from beside it, floating over the bridge and along the market's path with the chevrons pointing away from the player; no script errors. Its flow follows the rule measured on the first build and was not measured again. The first build's flow was measured after the owner saw it running backwards: with the texture slowed 500 times, two captures 8.8 s apart showed the chevrons 0.09 of a chevron further from the player, as the speed predicts. The hovering arrow was seen only with "shows through everything" turned off, because Studio's screen capture leaves such overlays out. Not checked: phones, how it reads to a real new player, a second player.

## Decisions

- **2026-12-08 — New players buy their first wand.** They get no wand at spawn, and just enough coins for the first one. *Why:* the owner: "we will have them to buy first one, so they would see the market during the tutorial" ([[feedback-2026-12-08-equipment-economy-tutorial]]). *Instead of:* a free wand in hand at spawn, as before.
- **2026-12-08 — Moving arrows on the ground lead the way.** *Why:* the owner asked for "nice and dynamic moving arrows guiding player to the market". *Instead of:* a text instruction alone.
- **2026-12-08 — The first wand comes with Fireball.** *Why:* the brief's first kill within seconds of arriving in the mission; the forge already has its own lesson at the first rune. Claude's proposal, approved by the owner. *Instead of:* an empty wand and a second tutorial stop at the Spell Forge.
- **2026-12-08 — After the wand, the training ground.** Five casts that hit the dummy raise the player to level 2, and only then do the arrows lead to the portal. *Why:* the owner: "after buying player first directed to training ground to train how to shoot, make it easy, like 5 or 10 shots that hits dummy levels up player to lvl2 and then arrows guides player to mission1" ([[feedback-2026-12-08-training-step-and-cast]]). Five, the easier of the two numbers. *Instead of:* going from the market straight to the portal, which this supersedes in "A second step leads to the portal" below.
- **2026-12-08 — The level comes from XP paid per hit.** Each hit pays a fifth of the XP to level 2. *Why:* the bar fills with every hit, and the level arrives through the game's ordinary level-up. Claude's call. *Instead of:* setting the level at the fifth hit.
- **2026-12-08 — The portal is shut until the training is done.** *Why:* the step exists so that nobody meets their first slime without having cast; a portal that lets them skip it would undo that. Claude's call.
- **2026-12-08 — The portal is shut without a wand.** *Why:* a player in Mission 1 without a wand cannot do anything. Claude's proposal, approved by the owner.
- **2026-12-08 — A second step leads to the portal.** *Why:* after buying, a new player stands at the market with no next thing to do; the portal is behind them. Claude's proposal, approved by the owner.
- **2026-12-08 — The arrows flow away from the player.** The first build's chevrons pointed forward but slid back towards the player, four times faster than meant: a beam's `TextureSpeed` runs from `Attachment0` to `Attachment1`, and in Stretch mode it counts texture lengths, not studs. It is now −2. *Why:* the owner: "arrows should be going always from player and not backwards". The direction had been judged by eye from two screenshots, which a fast repeating pattern defeats.
- **2026-12-08 — The line starts at the player and floats.** A lead beam ties the line to the player's waist and the route before them is switched off; the chevrons float at waist height and face the camera. *Why:* the owner: "Arrows still just moving on ground... I was talking about smth like this", with an article on a guidance beam that runs from the player's `RootAttachment` to a target ([[feedback-2026-12-08-guide-arrows-from-player]]). Their earlier "arrows should be going always from player" meant this, and Claude had read it as the direction of the scroll. *Instead of:* the fixed trail lying on the ground from the spawn, which this supersedes together with "Moving arrows on the ground lead the way" above, as far as the ground goes.
- **2026-12-08 — The line follows the route, not a straight line to the target.** *Why:* the article's beam runs straight from player to target, which from the spawn would cross the stream beside the bridge; along the route it leads over the bridge. Claude's call. *Instead of:* one straight beam.
- **2026-12-08 — The chevron is drawn by script, the hovering arrow by fal.ai.** *Why:* the trail's tile must repeat cleanly and have a clean transparent edge, which generated images do not give; the arrow is a single icon like the others ([[gui-art]]).

## Open questions

- Straight behind a player who faces along the route, their own character hides the first stretch of the line. Starting it beside the player, or lifting it, would show it at once.
- Whether the tutorial should also stop at the Spell Forge once spell charges exist ([[open-questions]]).

## Related

[[equipment]] · [[progression]] · [[lobby]] · [[hud-and-spellbook]] · [[effects-and-audio]]
