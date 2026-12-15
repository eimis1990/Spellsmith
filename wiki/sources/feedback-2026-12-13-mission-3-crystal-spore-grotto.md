---
type: source
tags: [enemies, map, effects, workflow]
aliases: [Mission 3 request, Crystal Spore Grotto request]
updated: 2026-12-13
reviewed: true
---
# Owner request, 2026-12-13: Mission 3, the Crystal Spore Grotto

The owner sent a top-down layout of Mission 3 (`raw/2026-12-13-art-mission-3-map.webp`), a lineup of three enemies (`raw/2026-12-13-art-mission-3-enemies.jpg`) and four Tripo models (the three enemies and the boss, about 150 MB each, not kept), and asked for Mission 3: a map in stud style, very close to the reference, large and interesting to walk; enemies with nice movements, glowing where it makes sense, and at least two attack patterns each; a boss that shows off its strength in a cinematic; keys to collect as in the other missions, and one easy logical puzzle. Saved unchanged as `raw/2026-12-13-feedback-mission-3-crystal-spore-grotto.md`.

## What was built

| Asked | Built |
|---|---|
| A map close to the reference, in stud style, large and interesting | `studio/build_mission3.luau`: the outpost, marsh, quarry, courtyard, caverns, arena and vault where the reference puts them, about 690 by 750 studs, on stud tiles with terraces, bridges, crags, ponds, a chasm and props from the map pack ([[mission-3-map]]) |
| The models as enemies, moving nicely and glowing | Four skinned rigs through Mission 2's pipeline, each with its own animation (a trotting tortoise, a lurching treant, a beating-winged flyer, a colossus) and an emissive mask from its own texture ([[mission-3-enemies]]) |
| At least two attack patterns each | [[crystal-crawler]]: Crystal Charge, Shard Volley, Crushing Bite, Crystal Guard. [[spore-stalker]]: Spore Spit, Root Claw, Toxic Exhale, Root Snare. [[crystal-wing-bat]]: Sonic Screech, Dive Bomb, Spore Pods. [[crystalline-spore-behemoth]]: Crystal Slam, Crystal Rain, Shard Lances, Spore Clouds, Summon, and below half health a roar, Shatter Nova and Prism Beam |
| A boss cinematic that shows its strength | It sleeps until the Runic Gate seals; then it ignites, rises, roars as crystal spikes burst round it, and slams the arena, played by the server for everyone, under a four-shot cinematic ([[missions]]) |
| Keys, and an easy logical puzzle | Three Golden Keys (the marsh's island, the quarry's ledge, the caverns' rune chamber), each guarded; the Prism Seal: three prisms carry a beam of light to the caverns' door ([[mission-3-map]]) |

Also: a checkpoint in the courtyard, the Reward Vault with a chest and the exit portal ending the run, Mission 3's own night look, its loading wallpaper (Nano Banana 3, [[gui-art]]) and minimap ([[hud-and-spellbook]]), and Mission Select's rows made compact to fit four choices.

## Checked

In Studio playtests on the Windows PC with saving switched off in the place's copy: see [[mission-3-map]] and [[mission-3-enemies]]. The Studio window had been minimized, which stops it rendering (every capture came back black); it was restored behind the other windows.

## Related

[[mission-3-map]] · [[mission-3-enemies]] · [[missions]] · [[enemy-behavior]]
