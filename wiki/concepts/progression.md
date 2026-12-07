---
type: concept
tags: [progression]
aliases: [Progression, Rune unlocks, Levels, XP]
updated: 2026-12-07
reviewed: true
---
# Progression

In the proof of concept, progression means discovering runes. Defeating enemies unlocks them at fixed milestones. Levels and XP exist on screen but do nothing yet.

## Current design

Code: `ProgressionService.luau`, milestones in `Config.luau`.

**Rune milestones** (total enemy defeats)

| Defeats | Unlock |
|---|---|
| 0 (start) | Fire, Projectile, None |
| 1 | Frost |
| 3 | Burst |
| 5 | Chain |
| 8 | Vortex |
| 12 | Lightning |
| 15 | Echo |

**XP and levels**

| Enemy | XP |
|---|---|
| [[green-slime]] | 10 |
| [[frost-slime]] | 20 |
| [[armored-golem]] | 45 |
| [[crystal-guardian]] | 200 |

- XP needed for the next level: 40 + 20 × current level.
- A level grants nothing: no stats, no unlocks, no level-up message.

**Rules**

- A defeat counts once for every player who damaged the enemy.
- Each unlock shows a notification with the rune's icon, name, explanation and an "Open Spellbook" button ([[hud-and-spellbook]]).
- The HUD always shows "Runes X / 9" and the next rune with how many defeats remain.
- Progress lasts for the session only. Nothing is saved.
- In Studio only, the spellbook has "DEV: unlock all runes". The server refuses it outside Studio.

## Decisions

- **2026-12-07 — Guaranteed milestones by defeats.** *Why:* the brief wants every rune within 3–5 minutes with no grinding. *Instead of:* random drops.
- **2026-12-07 — Credit every contributing player once.** *Why:* the brief; shared enemies in multiplayer.
- **2026-12-07 — Session-only progress.** *Why:* the brief allows it for the POC; saving comes later.
- **2026-12-07 — Levels are display-only for now.** They were built because the brief's HUD lists them, but given no effect.

## Open questions

- Levels do nothing, the boss gives no reward, and nothing follows the 15th defeat, so the POC does not yet show long-term progression. A proposal exists but is not decided. See [[open-questions]].

## Related

[[spell-system]] · [[hud-and-spellbook]] · [[open-questions]]
