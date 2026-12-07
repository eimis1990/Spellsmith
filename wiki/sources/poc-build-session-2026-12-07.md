---
type: source
tags: [architecture, workflow, balance]
aliases: [POC build session, First build, Playtest 2026-12-07]
updated: 2026-12-07
reviewed: true
---
# POC build session, 2026-12-07

The session in which the proof of concept was built from the [[poc-brief]] directly inside Roblox Studio by an AI agent, playtested, and then stored in this repo. This page records what was verified, what was changed because of playtesting, and the owner's first reaction.

## Current design

**Built**: every system described in the concept and entity pages of this wiki.

**Verified by playtest**

- New-player flow with real mouse input: kill the greeter slime, Frost rune notification, "Open Spellbook" with Frost preselected as Ice Bolt, Create & Equip into slot 2, cast it.
- All 27 spell combinations cast at the training dummy with no script errors; the start-up self-check passed.
- Boss warning circles, minion summons and boss health bar; golem slam (28 damage); Frost Slime aura (speed 16 to 9) and Frost resistance (Ice Bolt 5, Fireball 22).
- Phone layout in Studio's iPhone 17 Pro emulation; the cast button with aim assist killed slimes.
- Provoking: a slime 26 studs away walked over after being hit.
- No effect objects left behind after combat.

**Changed because of playtesting**

| Finding | Change | Page |
|---|---|---|
| Vortex trails merged into a blown-out wall | Reworked into spiral arms and wisps | [[effects-and-audio]] |
| HUD too small on a high-resolution screen; top elements overlapped | HUD scales with screen height; top elements stacked | [[hud-and-spellbook]] |
| Cast button glyph rendered as an empty box on mobile | Button shows the equipped element's icon | [[hud-and-spellbook]] |
| Idle player died in about 20 seconds; attacked while forging | One greeter slime, short aggro radius, weaker slimes, provoke on hit | [[enemy-behavior]], [[green-slime]] |
| Screen tinted pink under sustained damage | Hurt flash toned down | [[effects-and-audio]] |

**Not verified**: listed in [[open-questions]].

**Owner feedback** (2026-12-07): "In general it feels really good. I think there is a potential here." The owner then asked whether the POC communicates levels and progression. Answer given: only partly; rune discovery is clear, but levels do nothing, the boss gives no reward and nothing follows the 15th defeat. Three small additions were proposed and are not yet decided ([[open-questions]]).

## Decisions

- **2026-12-07 — Build directly in Studio, then mirror to the repo.** *Why:* the owner asked for the POC in the open Studio place, and afterwards asked for code and decisions to be stored on GitHub ([[architecture]]).

## Related

[[poc-brief]] · [[open-questions]] · [[architecture]]
