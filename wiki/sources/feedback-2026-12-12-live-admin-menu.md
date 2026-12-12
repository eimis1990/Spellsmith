---
type: source
tags: [ui, progression, workflow]
aliases: [Live admin menu request, Admin menu feedback, Give coins request]
updated: 2026-12-12
reviewed: true
---
# Feedback 2026-12-12: the admin menu in the real game

The owner's request that their own account get the admin menu on live servers, and that it act on other players in the same server. Stored unchanged in `raw/2026-12-12-feedback-live-admin-menu.md`. Until then the menu existed only in Studio and changed only the player who opened it, for that play session.

## Current design

**What was asked**

- The owner's account gets the admin menu "in real game too", not only in Studio.
- The menu can give coins and change the level of other players in the server.

**What came of it**: the [[admin-menu]]. The owner's user id (11776523082, the place's `CreatorId`) is the first entry of `Config.Admins`. The server checks the sender's UserId on every request. A player list picks the target, coins can be given, taken or set, and the level set. On live servers the edits save like normal progress.

## Decisions

The decisions are on [[admin-menu]].

## Related

[[admin-menu]] · [[progression]] · [[hud-and-spellbook]] · [[architecture]]
