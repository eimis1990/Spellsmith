---
type: concept
tags: [effects, workflow]
aliases: [Audio, Sound effects, SFX, Music, Sound sheet, fal.ai audio]
updated: 2026-12-09
reviewed: true
---
# Audio

Every sound effect and both music tracks are generated with fal.ai's sonilo models, cleaned up by scripts in `tools/audio/`, uploaded to Roblox and listed in the generated module `AudioAssets`. The sound effects travel as one uploaded sound sheet, each sound a stretch of it, so the game needs three audio uploads in all.

## Current design

**Where the audio comes from (use these next time)**

| What | fal.ai model |
|---|---|
| Sound effects | [sonilo v1.1 text-to-sound-effects](https://fal.ai/models/sonilo/v1.1/text-to-sound-effects) (`sonilo/v1.1/text-to-sound-effects`): a prompt and a duration of 0.5–180 s; WAV, MP3, AAC or FLAC |
| Music | [sonilo v1.1 text-to-music](https://fal.ai/models/sonilo/v1.1/text-to-music) (`sonilo/v1.1/text-to-music`): a prompt, a duration up to 600 s, 1–3 takes; AAC (m4a); billed per second per take |

Every prompt is in `tools/audio/make_audio.py` (`SFX` and `MUSIC`). The effects share a style line: bright cartoon fantasy game sound, clean and punchy, no music, no voice. The key is read from the `FAL_KEY` environment variable and never stored in the repo.

**Sound effects**

Code: `sfx()` in `SpellEffectsController.luau`; regions in `AudioAssets.luau`.

| Sound | Plays on | Versions |
|---|---|---|
| cast | Every cast, at the wand tip | Fire, Frost, Lightning |
| impact | A projectile hitting | Fire, Frost, Lightning |
| burst | A Burst or an Echo (Echo at 1.25× pitch, quieter); the boss's death (Fire, low) | Fire, Frost, Lightning |
| vortex | A Vortex opening | Fire, Frost, Lightning |
| zap | Chain arcs; Lightning's flair on area spells | one |
| shatter | Frost's flair on area spells | one |
| pop | An enemy dying | one |
| slam | A golem or boss slam landing | one |
| unlock | The boss's death. It also marked a rune discovered, until runes came to be bought on 2026-12-08 | one |
| click, equip, deny | Interface: buttons, equipping a spell, not enough mana | one each |
| dash | Dashing | one |
| hurt | The player taking damage | one |
| portal | The lobby portal moving a player: for that player at full volume, and for everyone else at the portal (`portalFlash`, volume 0.5) | one |

| coin | Coins earned from a defeat, for the player who earned them (slight random pitch) | one |
| swap | Another wand or staff taken in hand: a swap, or equipping at the merchant | one |
| levelup | A level gained | one |
| reveal | Something presented by the [[item-reveal]]: a wand or staff just bought, or a rune or ready spell learned in the [[spells-market]] | one |
| stash | The item reveal putting the item away into the hotbar | one |

- 28 sounds in all: 23 on the first sheet and the last five on a second one (see "Uploaded audio"). Casts, impacts, bursts and chain zaps get a slight random pitch (0.94–1.06) so repeats do not sound identical.
- An element with no sounds of its own borrows Fire's, re-pitched by its style table entry, so a new element plays something before it has its own sounds. The seven elements of 2026-12-08 do so until checkpoint 2 of the Spells Market brings their own; the new behaviors reuse the element's four spell sounds ([[effects-and-audio]]).
- `make_audio.py sheet` trims each effect's silence, takes out DC offset, levels it (the loudest 100 ms to about −14 dBFS RMS, peaks under −1 dBFS), fades its ends, and joins them with 0.3 s of silence into `sfx_sheet.wav` (mono, 44.1 kHz). `sheet.json` records where each sound starts and ends.
- The game plays a sound by pointing a new `Sound` at its sheet with `PlaybackRegionsEnabled` and the sound's `PlaybackRegion`. `AudioAssets` lists the first sheet's sounds in `regions` and the second's in `regions2`; `sfx()` looks in both. Both sheets are preloaded once at start, so first plays are not late.

**Music**

Code: `MusicController.luau`, called every frame from `init.client.luau`.

| Track | Where | Loop | Prompt in short |
|---|---|---|---|
| lobby | The lobby (z ≥ −40) | 79.6 s | Cozy, whimsical fantasy village: plucked harp, pizzicato strings, flute, light percussion, glockenspiel |
| mission1 | Mission 1 (z < −40, past the gate wall) | 85.0 s | Adventurous enchanted forest: bouncy percussion, plucked strings, woodwinds, a hopeful brass motif |

- Both play looped at volume 0.3 and crossfade over 2.5 s when the player crosses z = −40 (`GATE_Z` in `studio/build_map.luau`), with 1 stud of margin each side so standing on the line never flickers. A track that fades out pauses, and resumes where it was.
- Once missions are their own places, each place plays its own track ([[level-structure]]).
- `tools/audio/music_loop.py`, run in headless Blender (its `aud` module reads m4a and writes Ogg, so no ffmpeg is needed), cuts the track before its closing fade, crossfades its last 3 s into its start (equal power) so the loop wraps without a gap, levels it to about −18 dBFS RMS and writes Ogg Vorbis at 160 kbps.
- fal.ai made two 90 s takes of each track. Take 2 of both is in the game: take 1 of the lobby track drops to near silence (−43 dB) for a few seconds, and take 2 of each holds a steadier level. The choice was made from level profiles, not by ear.

**Uploaded audio**

| File | Asset | Length |
|---|---|---|
| `sfx_sheet.wav` | `rbxassetid://120619419469021` | 37.2 s |
| `sfx_sheet2.wav` (coin, swap, levelup, reveal, stash; second version, 2026-12-08) | `rbxassetid://82748829800357` | 6.9 s |
| `lobby.ogg` (take 2) | `rbxassetid://140723515476775` | 79.6 s |
| `mission1.ogg` (take 2) | `rbxassetid://95412653232070` | 85.0 s |

Uploaded on 2026-12-07 as audio owned by the owner's Roblox account, through the Studio MCP's Open Cloud tool; the folder `assets/audio/` had to be approved first in Studio's Assistant Settings → MCP Permissions. The second sheet was uploaded the same way on 2026-12-08 from the Mac, by calling the tool directly (`tools/audio/upload_audio.py` reaches the Studio MCP through `tools/ui_art/studio_mcp.py`, which now finds it on macOS too); in a playtest it loaded with its 5.6 s. The same day the sheet was built again, with `reveal` and `stash` added and `purchase` taken out, and uploaded as a new asset (the first version, `rbxassetid://116998646353720`, is no longer used); it loads in a playtest. Nobody has listened to its five sounds.

**Verified in a Studio playtest** (desktop, 2026-12-07): the sheet and both tracks load (37.2 s, 79.6 s, 85.0 s); every cast tried played its own region of the sheet from the region's start (Fire, Frost and Lightning casts; Fire impact; Frost burst with the shatter flair; Lightning vortex with zaps on its ticks; the slot click); the portal sound played on going through; the lobby track played at 0.3 in the lobby and crossfaded to the Mission 1 track after the portal. Nobody listened.

**Making or changing audio**

From the git-ignored working folder `assets/audio/`:

1. `python ../../tools/audio/make_audio.py sfx` generates every missing effect into `sfx/raw/` (`--redo name,name` makes those again); `... music` generates the music takes into `music/raw/`.
2. `python ../../tools/audio/make_audio.py sheet` builds `sfx_sheet.wav` and `sheet.json`.
3. `"<blender.exe>" -b --factory-startup --python ../../tools/audio/music_loop.py -- music/raw/lobby_2.m4a music/lobby.ogg music/raw/mission1_2.m4a music/mission1.ogg` makes the loops.
4. `python ../../tools/audio/upload_audio.py <studio id> <creator user id> sfx_sheet.wav music/lobby.ogg music/mission1.ogg` uploads through the Studio MCP's Open Cloud tool and records the ids in `uploaded.json`. A file already listed there is skipped: remove its entry to upload a new version. Roblox limits how many audio files an account may upload a month, which is why the effects are one sheet.
5. `python ../../tools/audio/build_audio_module.py` rewrites `AudioAssets.luau`. Import `src/` into Studio.

A new sound is a line in `SFX` and a call to `sfx()`; a new element's spell sounds are four lines (`cast_`, `impact_`, `burst_`, `vortex_` plus the element's id).

**The second sheet.** A sheet can only be rebuilt whole, and the first sheet's source files (`sfx/raw/`) exist only on the Windows PC that made them. Sounds added elsewhere go on the second sheet: a line in `SFX2`, then `make_audio.py sfx2` and `make_audio.py sheet2` (which write `sfx_sheet2.wav` and `sheet2.json`), upload, and `build_audio_module.py`. On a machine without `uploaded.json` and `sheet.json`, `build_audio_module.py` first rebuilds them from `AudioAssets.luau`, so the module can be regenerated anywhere.

## Decisions

- **2026-12-07 — Sound effects and music generated with fal.ai's sonilo models.** Owner's request, with both model links, which are kept on this page for next time. *Instead of:* Roblox's built-in sounds, the placeholders until now ([[effects-and-audio]]).
- **2026-12-07 — Spell sounds in one version per element.** Cast, impact, burst and vortex each have a Fire, a Frost and a Lightning sound. *Why:* the element should be heard as well as seen, as the effects mirror the runes. *Instead of:* one sound per kind re-pitched per element.
- **2026-12-07 — All effects in one uploaded sound sheet.** *Why:* Roblox caps audio uploads per account per month; 23 separate effects could use a month's allowance, while one sheet is one upload and a new effect is a new sheet version. *Instead of:* one asset per sound, which is simpler to play but costs an upload each.
- **2026-12-07 — Music follows the player's position while the lobby and Mission 1 share a place.** *Why:* the portal moves players within the place, so there is no place change to switch on. *Instead of:* switching on the portal event, which misses dying in Mission 1 and respawning in the lobby.
- **2026-12-07 — Music takes chosen from their level profiles.** Take 2 of each track, because take 1 of the lobby track dips to near silence for a few seconds. *Why:* the builder cannot listen; the owner can swap takes after listening.

- **2026-12-08 — New sounds go on a second sheet.** Coin, purchase, swap and levelup were made on the Mac, where the first sheet's sources are not. *Why:* rebuilding the first sheet there would mean generating its 23 sounds again, as different sounds. *Instead of:* one sheet. Merge them when the sources are next in one place.
- **2026-12-08 — `reveal` and `stash` replace `purchase`.** The owner asked for a sound when an item is presented and another when it is put away, "like we just took this item into our volt" ([[feedback-2026-12-08-item-acquisition-animation]]). *Why `purchase` went:* buying now shows the [[item-reveal]], and two sounds at once would blur. *Prompts in short:* `reveal`, a shimmering swell that bursts into a bright chord with chimes; `stash`, a fast airy swoosh ending in a soft pop and one small bell.

## Open questions

- Nobody has listened to the audio yet: the volumes (effects 0.18–0.9, music 0.3), how the effects fit the moments they play on, and the loop points are untested by ear. See [[open-questions]].
- No volume or mute setting exists for music or effects.

## Related

[[effects-and-audio]] · [[combat-and-controls]] · [[architecture]] · [[gui-art]] · [[level-structure]] · [[open-questions]]
