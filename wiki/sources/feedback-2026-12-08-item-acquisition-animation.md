---
type: source
tags: [ui, effects, progression]
aliases: [Item acquisition animation request, Item get effect request]
updated: 2026-12-08
reviewed: true
---
# An item acquisition animation

The owner linked an article about an item-get effect and asked for one like it, "maybe even nicer", for things bought now and things collected in missions later. Their message, and what the article describes, are in `raw/2026-12-08-feedback-item-acquisition-animation.md`.

## Current design

| Request | Outcome | Page |
|---|---|---|
| The item presented in the middle of the screen, with an effect behind it "shining and spinning maybe" | The item itself, in 3D and turning, over two sunbursts that turn against each other, a glow and twinkling sparkles; the screen dims and the world blurs | [[item-reveal]] |
| A title above: the item's name and "acquired" or "collected" | "WAND ACQUIRED" or "STAFF ACQUIRED" over the item's name in the gold title type; what the item gives under it | [[item-reveal]] |
| A sound when it is presented | `reveal` | [[audio]] |
| Another sound when it ends, "like we just took this item into our volt" | `stash`, as the item shrinks and drops into the hotbar | [[audio]] |
| When we buy something | Shown for every wand or staff bought | [[equipment]], [[onboarding]] |
| When we collect something during a mission, later | `Reveal.show` takes a model or a picture, so a pickup can use it; nothing can be collected in a mission yet | [[item-reveal]], [[open-questions]] |

## Decisions

The decisions made while building it are on [[item-reveal]].

## Related

[[item-reveal]] · [[equipment]] · [[audio]] · [[gui-art]] · [[hud-and-spellbook]]
