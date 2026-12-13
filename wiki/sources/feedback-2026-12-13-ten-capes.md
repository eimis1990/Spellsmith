---
type: source
tags: [progression, combat, effects, balance]
aliases: [Ten capes request, Cape upgrades, Cape tiers request]
updated: 2026-12-13
reviewed: true
---
# Feedback 2026-12-13: ten capes as upgrades

After the first three [[wizard-capes]], the owner asked for more, with a concept image of five (a transparent holographic mantle, a leafy one, a storm cloak, a void shroud with an eye and tendrils, a golden clockwork mantle): all of them a ladder of upgrades from the simplest to the most amazing, moving parts and particles from the fifth on (looking in their VFX place "VFX Effects 2"), and differences that matter: faster or longer floating, stronger trails, resistance to an element's magic, the last two resisting nearly everything, so players want to buy them. Saved in `raw/2026-12-13-feedback-ten-capes.md`; the image is described there and not kept, since it shows the licensed map pack's willow ([[studded-map-pack]]).

Claude asked two things. 3 capes existed, so "8 more" would make 11: the owner chose **10 in all, 7 new**. And capes become **bought with coins, rising by tier**, tier I free, capes already taken kept.

## Current design

| The owner asked | Built | Page |
|---|---|---|
| Very different designs, some like the reference, one holographic | Seven new capes: the Wanderer's Cloak (plain wool), the Wildwood Mantle (3D leaves, vines, flowers, a moss collar), the Stormcaller Cloak (storm cloud, glowing lightning, a hood, a jagged hem), the Tidecaller Cape (waves, foam, a shell spiral, a wave collar), the Holo Mantle (see-through, iridescent glass facets, a hood, two long tails), the Void Shroud (black-violet, glowing runes and an eye, a deep hood, a tattered hem), the Chrono Mantle (gold clockwork, a clock dial, gold pauldrons) | [[wizard-capes]] |
| Ten as upgrades, simplest to most amazing | Tiers I to X: Wanderer, Ember, Frostweave, Wildwood, Astral, Stormcaller, Tidecaller, Holo, Void, Chrono; prices 0 to 12,500 coins, levels 1 to 20 | [[wizard-capes]] |
| Moving parts in and around them from number 5, particles | Every cape but the first has particles (from the owner's packs, tuned); from tier V moving parts: orbiting stars (Astral), lightning forking over the cloth (Stormcaller), water orbs (Tidecaller), floating prisms and a hue-shifting glow (Holo), shadow tendrils and void orbs (Void), turning gears, clock hands and a dial halo (Chrono) | [[wizard-capes]], [[vfx-library]] |
| Faster floating, longer floating, more visible trails | Per cape: float 4 to 8 s, speed afloat ×1.0 to ×1.5, cooldown 9 to 5 s, a trail from none to strong | [[wizard-capes]], [[combat-and-controls]] |
| Magic resistance by element, the last two nearly everything | Per cape: a share off the damage of that element's spells (Battle Arena) and of enemies' attacks, which now have elements; the Void Shroud 50% Shadow and 20% the rest, the Chrono Mantle 35% everything | [[wizard-capes]], [[enemy-behavior]], [[battle-arena]] |
| Something that makes players want to buy them | Each stand on the podium shows a card (tier, name, price or owned, float, speed, cooldown, resistances) and its prompt says Buy and the price; buying one plays the item reveal | [[wizard-capes]] |

## Decisions

- **2026-12-13 — Ten capes, seven new.** The owner's answer. Details on [[wizard-capes]].
- **2026-12-13 — Capes are bought with coins, tier I free.** The owner's answer; supersedes "Free for now, saved" on [[wizard-capes]].
- **2026-12-13 — The ladder's numbers.** Claude's: prices, levels, float, speed, cooldown, trails and resistances. Details on [[wizard-capes]].
- **2026-12-13 — Enemies' attacks have elements.** Claude's, so the resistances count in missions. Details on [[enemy-behavior]].

## Related

[[wizard-capes]] · [[feedback-2026-12-13-wizard-capes-and-levitation]] · [[combat-and-controls]] · [[enemy-behavior]] · [[vfx-library]]
