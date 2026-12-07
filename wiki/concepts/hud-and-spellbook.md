---
type: concept
tags: [ui]
aliases: [HUD, Spellbook, Spell Forge window, Hotbar, Unlock notification]
updated: 2026-12-07
reviewed: true
---
# HUD and spellbook

A compact HUD that keeps the screen center clear, and one forging window where spells are made.

## Current design

Code: `HUDController.luau`, `SpellbookController.luau`, `UIKit.luau`. All UI is built in code.

**HUD**

| Area | Contents |
|---|---|
| Top center | Level and XP bar. Below it, the boss health bar when within 80 studs of the [[crystal-guardian]], and rune-unlock notifications |
| Left | Spellbook button; rune panel ("Runes X / 9" and the next rune with defeats remaining) |
| Bottom center | A hint line, three spell slots with cooldown overlays, health bar, mana bar |
| Bottom right (touch only) | Cast button showing the equipped element's icon, and dash button, placed up-left of Roblox's jump button |

- The HUD scales with screen height: height ÷ 720, limited to 0.6–1.7, with a floor of 0.75 on touch screens so slots stay tappable.
- The hint line shows "Cast your spell!" until the first cast, then short messages such as "Not enough mana".
- Roblox's own health bar and backpack are turned off.
- Style: dark translucent panels, purple and gold accents, each element in its own color.

**Spellbook** (opened with B, the Spellbook button, the forge prompt, or an unlock notification)

- Three rows of rune buttons (Element, Behavior, Modifier) generated from the rune data.
- Locked runes stay visible with a lock and "N more defeats".
- A preview shows the icon, name, damage, cooldown, mana and description, and updates the moment a rune is clicked.
- "Save to slot" picks one of the three slots; "Create & Equip" saves there and selects it.
- "Test Spell" casts the unsaved spell at the [[training-dummy]] for free when within 45 studs of it.
- The window is docked left of center so the world stays visible.

**Rules**

- A player has three saved spells, and they are the three hotbar slots.
- Opening from an unlock notification preselects the new rune.
- The default save target is the first empty slot, so nothing is overwritten by accident.
- Pressing an empty slot opens the spellbook for that slot.
- Icons are emoji placeholders: an element-colored disc with the behavior glyph, plus element and modifier badges.

## Decisions

- **2026-12-07 — Saved spells and hotbar slots are the same three things.** *Why:* simplest reading of "save up to three spells and equip them in the hotbar". *Instead of:* a separate spell library.
- **2026-12-07 — Spellbook docked left, not centered.** *Why:* the player can watch a test cast and keep an eye on enemies.
- **2026-12-07 — Locked runes are shown with their unlock distance.** *Why:* the brief wants curiosity about future combinations.
- **2026-12-07 — Notification preselects the new rune.** *Why:* gets a new player to their first custom spell in two clicks.
- **2026-12-07 — HUD scale raised and tied to screen height.** At a fixed size it was too small on high-resolution screens, and boss bar and notification overlapped the XP bar. They now sit in one scaled stack.
- **2026-12-07 — Emoji as placeholder icons.** *Why:* no art assets needed. One glyph without font support rendered as an empty box on the cast button, which is why that button shows the element icon.

## Open questions

- On a phone the spellbook covers the hotbar and its rune buttons are small. See [[open-questions]].

## Related

[[combat-and-controls]] · [[progression]] · [[spell-system]]
