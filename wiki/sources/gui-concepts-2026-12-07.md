---
type: source
tags: [ui]
aliases: [GUI concepts, HUD concept, Spell Forge concept, Forge view concept, Infernal Storm concept]
updated: 2026-12-07
reviewed: true
---
# GUI concepts, 2026-12-07

Two concept images the owner supplied for the game's GUI, with the request: use fal.ai to create "these GUI elements, buttons etc.", "exactly like in these images. I mean just GUI and this forge view." Stored unchanged at `raw/2026-12-07-gui-concept-hud.webp` and `raw/2026-12-07-gui-concept-forge.webp` (1672 × 941 each). The game's GUI was rebuilt to match them ([[hud-and-spellbook]]), with art generated from them ([[gui-art]]).

## Current design

**HUD concept** (a player in a purple stone arena, fighting slimes):

- Top left: a round portrait in a gold ring with a "Lv. 1" badge, the player's name, an HP bar with a heart and a MP bar with a blue crystal, both "100/100".
- Left: Spellbook, Runes and Quests buttons, each a gold-edged square icon with a label.
- Top centre: a banner with a wand: "Cast your spell!" and "Click [mouse icon] to throw a Fireball and defeat the slimes!".
- Bottom centre: a hotbar with a gem on top and three slots: slot 1 holds Fireball with a glow; slots 2 and 3 are locked, labelled "Lv. 3" and "Lv. 5".
- Bottom right: a round Dash button.
- Over the slimes: plates reading "Lv. 1 Slime" with a red bar "100/100".

**Spell Forge concept** (the world blurred behind the window):

- A "Spell Forge" title plaque with a crest and a close X; a compact level and XP bar top left.
- Rows for Element (Fire, Frost, Lightning), Behavior (Projectile, Burst, Vortex) and Modifier (None, Chain, Echo), each rune a framed icon; the chosen ones in gold with a check badge.
- A formula of octagons: Fire + Vortex + Chain, and a "Runes Unlocked" strip.
- Right: a painting of a fire tornado among slimes, the name "Infernal Storm", a description, "Mana Cost 47" and "Cooldown 6.25s", a gold Create & Equip button and a purple Test Spell button.

**Taken from them**: the layout, look and art of both screens, including all icons, frames and buttons ([[gui-art]]).

**Not taken over** (see [[hud-and-spellbook]] decisions): level-locked slots, enemy levels, and the mock-up mana cost of 47 (the game's Infernal Storm costs 56).

**New ideas they raise**: a Quests feature, levels that unlock things, enemy levels. See [[open-questions]].

## Decisions

- **2026-12-07 — The images are kept in raw/ unchanged.** *Why:* they are the reference for the GUI and the inputs of the art pipeline.

## Related

[[hud-and-spellbook]] · [[gui-art]] · [[art-style]]
