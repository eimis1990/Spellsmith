---
type: source
tags: [map, combat, ui]
aliases: [Lobby wall request, No casting in the lobby, Market fix request, Bigger trees request]
updated: 2026-12-07
reviewed: true
---
# Feedback: markets, a lobby wall, no casting in the lobby, bigger trees, 2026-12-07

The owner's next requests after the map-pack lobby, sent with a screenshot of the Spells Market beside the path on its paved apron. Stored unchanged at `raw/2026-12-07-feedback-lobby-wall-and-casting.md` (the screenshot is not stored).

## Current design

**What the owner asked for**

- Tidy both market stalls ("some parts not aligned"), turn them to the path, let the path reach them instead of ending in front of them, and stand them on grass without the paving.
- A wall round the lobby that players cannot jump over, "nice and clean".
- No aim ("target") and no casting in the lobby except inside the training ground.
- The map pack's trees about twice as large.

**What changed because of it**

| Request | Change | Page |
|---|---|---|
| Tidy stalls | `market_stall` reworked (kit version 6): the counter fills the space between the front posts, the front posts rise through the awning and carry the sign, the valance ends in points | [[asset-kit]] |
| Turn to the path, path reaches them, on grass | Stalls at (∓43.4, −8) square to their branch of the path, whose last piece runs in under the counter; the aprons, lantern posts and the crates' old spots are gone | [[lobby]] |
| Wall | New `lobby_wall` (9.8 high) and `lobby_wall_pier` (12.9) down both sides and along the south edge; a jump reaches about 7.2. It replaces the east parapet. The training ground moved 1 stud east to clear it | [[lobby]], [[asset-kit]], [[training-ground]] |
| No aim or casting in the lobby | Spells work in the lobby only on the training ground's lawn: no crosshair or circle elsewhere, a click gives a toast, the server ignores the cast, the tutorial banner steps away. Test Spell from the forge still works; its range went to 75 | [[combat-and-controls]], [[hud-and-spellbook]], [[training-dummy]] |
| Bigger trees | The maples and the willow at scale 2.6 instead of 1.3, their leaves walk-through | [[studded-map-pack]] |

## Decisions

- **2026-12-07 — Ingested.** The resulting decisions are on [[lobby]], [[asset-kit]], [[combat-and-controls]], [[hud-and-spellbook]], [[training-ground]], [[training-dummy]] and [[studded-map-pack]].

## Related

[[lobby]] · [[asset-kit]] · [[combat-and-controls]] · [[hud-and-spellbook]] · [[training-ground]] · [[training-dummy]] · [[studded-map-pack]] · [[open-questions]]
