---
type: source
tags: [map, enemies, progression]
aliases: [Mission 4 request, Layout B, Essence from missions, Feedback 2026-12-17 Mission 4]
updated: 2026-12-17
reviewed: true
---
# Feedback 2026-12-17: Mission 4, Layout B, and essence from missions

On 2026-12-17 the owner asked for Mission 4's map: first a theme and two layouts to choose from, at least as large as Mission 3, with the tower's new bosses in it. The answer proposed the Frostfire Necropolis in two layouts (A, a one-way climb; B, a hub with wings), and the owner chose "Layout B, but please don't forget that we now have those crystals that we use for item enhancement": missions should pay essence too, Missions 1 to 3 included. Saved unchanged in `raw/2026-12-17-feedback-mission-4.md`.

## Current design

What came of it:

- **Mission 4, the Frostfire Necropolis**, built by `studio/build_mission4.luau` after Layout B ([[mission-4-map]]): a camp and a snowfield in the south, a walled citadel hub with a checkpoint, the glacier wing west with the [[glacial-titan]]'s throne and the first key, the caldera wing east with the [[pyroclastic-djinn]]'s forge and the second, the necropolis south-east with the Lava Sluices puzzle and the Frozen Crypt's third key, and the sanctum north where the [[soulreaver-lich]] waits, with the Reward Vault behind it. Its night look has a green aurora ([[missions]]).
- **Essence from every mission** ([[gear-and-enchanting]]): every enemy now pays essence wherever it falls, a mission's completion pays its own (`firstEssence` the first time, `essence` after) and a Reward Vault's hoard pays `vaultEssence`. The completion view shows it, and the mission's bar has an essence counter the crystals fly to.

## Decisions

- **2026-12-17 — Layout B, the hub.** The owner's choice of the two layouts proposed that day ([[mission-4-map]]). *Instead of:* Layout A, a one-way climb.
- **2026-12-17 — Missions pay essence, all four.** At the owner's word ([[gear-and-enchanting]]). Supersedes "Essence from the tower only" of 2026-12-16.

## Related

[[mission-4-map]] · [[missions]] · [[gear-and-enchanting]] · [[endless-tower]] · [[soulreaver-lich]] · [[glacial-titan]] · [[pyroclastic-djinn]] · [[open-questions]]
