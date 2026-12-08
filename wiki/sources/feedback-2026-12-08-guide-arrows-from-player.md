---
type: source
tags: [ui, effects, map]
aliases: [Guide arrows from the player, Guidance beam article]
updated: 2026-12-08
reviewed: true
---
# The tutorial's arrows should start at the player

Three messages from the owner about the tutorial's arrows, with two screenshots and a link to an article, are in `raw/2026-12-08-feedback-guide-arrows-from-player.md`. The owner wanted the arrows to run from the player to the place to go, like the guidance beam of the linked article, and not to lie on the ground as a fixed trail.

## Current design

| What the owner said | What it meant | Outcome |
|---|---|---|
| "arrows should be going always from player and not backwards" | The line should start at the player | First read as the direction the chevrons scroll, which was also wrong and was reversed ([[onboarding]]) |
| "Arrows still just moving on ground... I was talking about smth like this", with the article | A beam from the player's character to the target, with arrows flowing along it | The line starts at the player's waist, floats, and follows the route to the target ([[onboarding]], [[effects-and-audio]]) |

The article (note.com, robloxken) ties one end of a Beam to the `RootAttachment` of the player's `HumanoidRootPart` and the other to an Attachment in a target part, with a scrolling arrow texture; a negative `TextureSpeed` or swapped attachments turn the arrows round.

## Decisions

- **2026-12-08 — Follow the article's idea, along the route.** The line starts at the player as in the article, and runs along the lobby's paths, where the article's runs straight to the target. The reason is on [[onboarding]].

## Related

[[onboarding]] · [[effects-and-audio]] · [[feedback-2026-12-08-equipment-economy-tutorial]]
