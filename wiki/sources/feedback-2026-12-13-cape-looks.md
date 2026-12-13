---
type: source
tags: [effects, progression]
aliases: [Cape looks feedback, Cape materials, Generated cape textures]
updated: 2026-12-13
reviewed: true
---
# Feedback 2026-12-13: the capes' missing parts, the halo, and fancier materials

The owner wore the Chrono Mantle and found its moving parts missing until they put it on again, and then its glowing dial halo standing through their wide hat; and asked for more interesting materials and textures, generated with fal.ai's Nano Banana 3, for fancier capes. Saved in `raw/2026-12-13-feedback-cape-looks.md`; the two screenshots are described there.

The cause of the missing parts: a player's own cape arrives with their character, sometimes before the capes' effect library (`ReplicatedStorage.SpellsmithCapeFX`, with the moving parts' meshes) has reached their client, and the cape was decorated once, on arrival, with nothing to decorate it with. Putting it on again made a new cape, by then with the library there.

## Current design

| The owner asked | Built | Page |
|---|---|---|
| Elements missing | A cape is decorated on its first frame with the library on the client, not on arrival; a cape whose mesh or bones have not all arrived is tried again every half second | [[wizard-capes]] |
| The circle goes over my cap | The Chrono Mantle's dial halo and gear moved from 0.55 to 1.7 studs behind the back and up to 2.2, above the head, 2.2 across: clear of a wide brim from the side, framing the hat from behind | [[wizard-capes]] |
| More interesting materials and textures, generated with Nano Banana 3 | All ten capes' cloth repainted by Nano Banana 3 from their own painted layouts (velvet with silk embroidery, brocade and engraved gold, holographic film, glossy void silk, fur, moss...), with a generated lining and extra-piece material for each; glow, metal and relief maps drawn from the pictures; a roughness per cloth (glossy silk and film, soft wool and velvet) | [[wizard-capes]] |

## Decisions

- **2026-12-13 — The capes' cloth is generated from their painted layouts.** Details on [[wizard-capes]].
- **2026-12-13 — Decorate a cape when the effect library is there.** Details on [[wizard-capes]].
- **2026-12-13 — The Chrono Mantle's halo above and behind the head.** Details on [[wizard-capes]].

## Related

[[wizard-capes]] · [[feedback-2026-12-13-ten-capes]] · [[gui-art]]
