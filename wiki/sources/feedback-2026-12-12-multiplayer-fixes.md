---
type: source
tags: [combat, effects, map, architecture]
aliases: [Multiplayer fixes, Friend playtest 2026-12-12]
updated: 2026-12-12
reviewed: true
---
# Feedback 2026-12-12: multiplayer fixes

The owner played the live game with a friend for the first time and reported three problems. Saved unchanged in `raw/2026-12-12-feedback-multiplayer-fixes.md`, with a screenshot of the third described there.

## Current design

| Problem | Fix | Page |
|---|---|---|
| Each player's spells shook the other's camera | Every camera and screen effect of a spell plays only for its caster; the effects, sounds and broken ground stay for everyone (`SpellImpact.land`, the invoke's shake) | [[spell-tiers]] |
| Entering Mission 1 after the friend put the owner in the friend's run | A live trip teleports the player alone to a reserved server of the same place, and back to the lobby server they came from (`MissionService`, `Config.missionHere`) | [[missions]] |
| The friend's damage numbers in Mission 1 showed over the lobby wall | Damage numbers, burn ticks included, show only for the player whose hit it was (`hits` events name their player) | [[effects-and-audio]] |

**Checked in a Studio playtest** (one client, an unsaved test save): another player's tier 5 burst, faked by sending its events to the client, moved the camera 0.02° with no blur and no damage number; the player's own moved it 0.77° with a 13.9 px blur and a number; a Fireball and its burn showed 7 numbers; the Studio trip to Mission 1 and back still works; no errors on client or server. **Not checked:** two real players, and the private-server trip, which runs only on a live server.

## Decisions

- **2026-12-12 — Three fixes as reported.** Decided on the pages above. *Why:* each was a plain multiplayer bug the one-client Studio tests could not show. *Instead of:* settings to turn others' shakes down.

## Related

[[spell-tiers]] · [[missions]] · [[effects-and-audio]] · [[level-structure]] · [[open-questions]]
