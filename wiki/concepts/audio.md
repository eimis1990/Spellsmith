---
type: concept
tags: [effects, workflow]
aliases: [Audio, Sound effects, SFX, Music, Sound sheet, fal.ai audio, Sheet 4, ElevenLabs]
updated: 2026-12-12
reviewed: true
---
# Audio

Every sound effect and both music tracks are generated on fal.ai (sonilo for the first three sheets and the music, ElevenLabs sound effects v3 for the fourth), cleaned up by scripts in `tools/audio/`, uploaded to Roblox and listed in the generated module `AudioAssets`. The sound effects travel as four uploaded sound sheets, each sound a stretch of one, so the game needs six audio uploads in all. Since 2026-12-12 the fourth sheet's heavier spell sounds, magic mixed with physical layers made in numpy, take the place of the older sheets' and add the tier layers of [[spell-tiers]].

## Current design

**Where the audio comes from (use these next time)**

| What | fal.ai model |
|---|---|
| Sound effects (sheets 1-3) | [sonilo v1.1 text-to-sound-effects](https://fal.ai/models/sonilo/v1.1/text-to-sound-effects) (`sonilo/v1.1/text-to-sound-effects`): a prompt and a duration of 0.5–180 s; WAV, MP3, AAC or FLAC |
| Sound effects (sheet 4, since 2026-12-12) | [ElevenLabs sound effects v3](https://fal.ai/models/elevenlabs/sound-effects/v3) (`elevenlabs/sound-effects/v3`): `text`, `duration_seconds` 0.5–30 s, `prompt_influence` (0.5 used); MP3; $0.002 a second. Also tried: [Mirelo SFX 2.0](https://fal.ai/models/mirelo-ai/sfx2.0/text-to-audio) (`mirelo-ai/sfx2.0/text-to-audio`, a negative prompt, two takes a call) |
| Music | [sonilo v1.1 text-to-music](https://fal.ai/models/sonilo/v1.1/text-to-music) (`sonilo/v1.1/text-to-music`): a prompt, a duration up to 600 s, 1–3 takes; AAC (m4a); billed per second per take |

Every prompt is in `tools/audio/make_audio.py` (`SFX`, `SFX2`, `SFX3` and `MUSIC`) and `tools/audio/make_impact_audio.py` (`SFX4`). The first three sheets' effects share a style line: bright cartoon fantasy game sound, clean and punchy, no music, no voice. The fourth's: cinematic fantasy action game sound effect, weighty, powerful and punchy, one-shot, no music, no voice; each prompt names the physical events in order ("a sharp crack, a deep heavy boom, a roaring blast of flame, then dirt and embers raining down"). The key is read from the `FAL_KEY` environment variable and never stored in the repo.

**Sound effects**

Code: `sfx()` and `sfxLoop()` in `SpellEffectsController.luau`; regions in `AudioAssets.luau`.

| Sound | Plays on | Versions |
|---|---|---|
| cast | Every cast, at the wand tip | All ten elements; the fourth sheet's since 2026-12-12 |
| impact | A projectile or a Barrage's bolt hitting; quieter, each drop of a Rain, each pulse of an Orb and a Shards hit | All ten elements; the fourth sheet's |
| burst | A Burst, an Echo (at 1.25× pitch, quieter) or a Meteor landing; the boss's death (Fire, low) | All ten elements; the fourth sheet's |
| vortex | A Vortex opening; a Gravity swirl | All ten elements |
| zap | Chain arcs; Lightning's flair on area spells | one |
| shatter | Frost's flair on area spells | one |
| pop | An enemy dying | one |
| slam | A golem or boss slam landing | one |
| unlock | The boss's death; the Coin Shop opening (since 2026-12-12, [[coin-store]]). It also marked a rune discovered, until runes came to be bought on 2026-12-08 | one |
| click, equip, deny | Interface: every button pressed (since 2026-12-12, below), equipping a spell, not enough mana | one each |
| dash | Teleporting (the dash's sound, kept) | one |
| hurt | The player taking damage | one |
| portal | The lobby portal moving a player: for that player at full volume, and for everyone else at the portal (`portalFlash`, volume 0.5) | one |
| coin | Coins earned from a defeat, for the player who earned them (slight random pitch); each coin landing in a purse, a little higher each time (also a Coin Shop pack's) | one |
| swap | Another wand or staff taken in hand: a swap, or equipping at the merchant. At volume 1.0 since 2026-12-12 (0.45 before, like every interface sound) | one |
| levelup | A level gained | one |
| reveal | A wand or staff just bought, or a Coin Shop pack, presented by the [[item-reveal]] | one |
| stash | The item reveal putting the item away into the hotbar | one |
| learned_rune, learned_spell | The item reveal of a rune or of a ready spell learned in the [[spells-market]] | one each |
| barrage, nova, wave, orb, beam_charge, beam_loop, meteor_fall, rain | The new behaviors, one sound each whatever the element; who plays what is below. barrage, nova, wave, beam_charge and meteor_fall are the fourth sheet's since 2026-12-12 | one each |
| cast_heavy, sub_thump, sub_drop, heavy_boom, shock_wave, quake, rock_rise, ground_crack, debris, suck, invoke, cine_whoosh, ring | The tier layers, whatever the element ([[spell-tiers]]): a deep launch under a tier 4-5 cast; under a landing a sub thump (tier 2), a sub drop (3), a boom and a blast wave (4), a quake, a blast wave, slabs grinding up, the ground cracking and debris falling (5); a breath sucked in 0.38 s before a tier 4-5 meteor lands; the ultimate's rising invoke; a swoosh as its cinematic cuts; the ring in the caster's ears after a tier 5 landing | one each, fourth sheet |

**Interface sounds** (`Effects.ui` in `SpellEffectsController.luau`): 0.45, except the swap at 1.0 (`UI_VOLUME`). Since 2026-12-12 every button on the player's screens clicks when pressed: `ButtonSounds.luau` watches the PlayerGui and plays the click on any button's `Activated`, so a button made later clicks too. A button that is part of the game rather than a menu, or has its own sound, carries the attribute `Silent`: the touch Cast button, Teleport, Shield, Swap, the item reveal's skip, the shop turntable's drag, and the Coin Shop's window behind its cards. The same interface sound asked for twice within 0.06 s is one press (the watcher and a button's own code, as on the Spellbook's tabs, the hotbar's slots and the Runes and Quests buttons): it plays once. Checked in a Studio playtest on 2026-12-12 by recording each sheet sound the client played: Runes and Quests twice each, the purse, the Coin Shop's Close, a shop tab, a row and Buy each played one click; the reveal's skip none; the swap played at 1.00.

**The behaviors' own sounds** (the third sheet). Each plays with the element's own sounds, which tell the element: its cast at the wand on every cast, its impacts and its bursts ([[effects-and-audio]]).

| Sound | Plays | Length on the sheet | Volume | Prompt in short |
|---|---|---|---|---|
| barrage | A Barrage's volley, on the caster, when the server's cast event comes (for the caster too: the bolts appear then) | 0.93 s | 0.5 | A volley of rapid whooshes fanning out together |
| nova | A Nova's ring, where it bursts | 1.49 s | 0.6 | A punchy whoomp with a bright whoosh sweeping outward |
| wave | A Wave, where it starts | 1.46 s | 0.5 | A rushing surge that sweeps past and rolls away |
| orb | An Orb, on the orb: looped until it ends | 2.24 s loop | 0.35 | A steady low humming throb of swirling energy with soft sparkles |
| beam_charge | A Beam's charge, on the charge ball, pitched to last the charge (0.7–1.5×: 1.5× for a 0.35 s charge, 0.82× for Radiant Cannon's 0.9 s) | 0.74 s | 0.5 | A quick rising whine of gathering energy |
| beam_loop | A Beam firing, on the charge ball: looped from firing to the beam's end | 2.13 s loop | 0.4 | A continuous bright humming roar of energy with a soft crackle |
| meteor_fall | A Meteor's fall, where it will land, pitched to last the delay (1.05× for 1.1 s, 0.72× for Arcane Cataclysm's 1.6 s); the element's burst follows as it lands | 1.15 s | 0.6 | A rising whistling whoosh that rushes in louder and lower, stopping before the impact |
| rain | A Rain, on its circle: looped until it ends | 2.68 s loop | 0.35 | Steady magical rainfall: an even shower of pattering drops and soft sparkles |

- 124 regions in all: 23 on the first sheet, 5 on the second, 48 on the third (its 38 sounds and the ten signature mixes) and 48 on the fourth (see "Uploaded audio"). Casts, impacts, bursts, chain zaps and the barrage, nova and wave get a slight random pitch (0.94–1.06) so repeats do not sound identical, and so do the tier layers (0.95-1.05).
- **The seven elements' own sounds** (the third sheet), each as Fire, Frost and Lightning have theirs, in short: Earth a heavy stony whoosh, a dull stony thud, a rocky boom with gravel, a whirl of grinding stones; Wind an airy whoosh with a whistle, a puff of air, an outward gust, a howling tornado; Water a wet bubbly whoosh, a splash, a big splash with falling droplets, a churning whirlpool; Nature a leafy whoosh with a woody snap, a woody thwack, vines whipping up, a whirl of leaves and creaking vines; Light a shimmering whoosh with a chime, a sparkling ping, a radiant blast with a bell-like shimmer, a whirl of chimes; Shadow a low eerie whoosh, a muffled dark thump, a hollow boom, a ghostly drone; Arcane a sparkling whoosh with a zing, a magical zap, a shimmering boom with twinkles, a pulsing magical whirl.
- **Looked up in order:** for an element's spell sound, `name_<element>` on the fourth sheet, then the first, the second and the third; then `name` on the fourth, first, second and third sheets; then Fire's, re-pitched by the element's style table entry, as before 2026-12-09, now only for a sound a sheet lacks. A behavior sound a sheet lacks falls back to the element's sound the behavior played before ([[effects-and-audio]]).
- **The fourth sheet: magic mixed with physics** (`make_impact_audio.py`).
  - Each element's cast, impact and burst is generated (two takes, and the take that peaks soonest and stands out most from its own tail is kept: `pick`), then layered in numpy from its transient:
    - a cast gets a click and a small sub kick;
    - an impact gets a click and a sub thump (a sine falling 125 → 48 Hz);
    - a burst gets a click, a sub drop (95 → 33 Hz), an air blast (a Friedlander wave, the push of air and the suck after it) and a short decaying-noise tail (RT60 1 s);
    - the booms get a longer drop and tail.
  - Every sub is saturated (tanh) and its 120-420 Hz harmonics kept, so phones and laptops, which cannot play a sub, still hear its weight.
  - Sounds are levelled by kind, not alike: the loudest 100 ms measured above 120 Hz (what small speakers play) at −17 dBFS for a cast, −14 an impact or a layer, −12 a burst, −11 a boom, −24 the ring. Peaks over −1 dBFS are rounded off (tanh) rather than turning a sound down.
  - Measured on 2026-12-12 against the first sheet: Fire's burst is 5 dB louder above 120 Hz (−13.1 against −18.1) and peaks at 0.09 s instead of 0.29 s; a cast now sits 4 dB under a burst.
- **Playback** (`newSound` in `SpellEffectsController.luau`).
  - Every effect plays with `InverseTapered` roll-off. Its minimum distance is the spell's tier's `reachSound` (24-70 studs) for a landing and 14 for a cast at the wand, and it fades out by 8 times that. Until 2026-12-12 every sound used the default Inverse roll-off from 14 studs, which played a landing 30-60 studs ahead of a camera 15 behind the player 10-15 dB under the cast.
  - Effects play through the `SpellsmithSFX` SoundGroup, whose equaliser muffles them after a tier 5 landing of the player's own, and the music through `SpellsmithMusic`, which `Music.duck` lowers under heavy landings ([[spell-tiers]]).
- `make_audio.py sheet` trims each effect's silence, takes out DC offset, levels it (the loudest 100 ms to about −14 dBFS RMS, peaks under −1 dBFS), fades its ends, and joins them with 0.3 s of silence into `sfx_sheet.wav` (mono, 44.1 kHz). `sheet.json` records where each sound starts and ends; since the third sheet, to 6 decimals, which is to the sample.
- **The loops** (`LOOPS` in `make_audio.py`: beam_loop, orb, rain) are made seamless instead of trimmed and faded: 0.15 s cut off each end (sonilo fades them), DC out, its length picked among the longest it could have (0.3 s of them) where what follows its end runs most like its start, then what follows the end crossfaded over 0.4 s into the start (equal power), and levelled like the others. In the sheet each loop has 50 ms of its own wrap written on either side of its region, so a play head a little off either end still hears the loop. `sheet3` prints how far apart the loudest and quietest 100 ms of each loop are, its wrap included: 2.0 dB (beam_loop), 2.2 (orb), 3.4 (rain), about what each texture varies anyway. The first take of rain decayed instead of holding (54 dB), so it was made again with a firmer prompt; the orb's hum first cancelled itself 10 dB in the crossfade, until the length was chosen to meet its start in step.
- The game plays a sound by pointing a new `Sound` at its sheet with `PlaybackRegionsEnabled` and the sound's `PlaybackRegion`. `AudioAssets` lists each sheet's sounds: `regions` for `sheet`, `regions2` for `sheet2`, `regions3` for `sheet3`. All three sheets are preloaded once at start, so first plays are not late.
- A loop (`sfxLoop`) also sets `LoopRegion` to the same stretch and `Looped`, fades in over 0.1 s (it starts partway through its wave) and plays on the part it belongs to. Its spell ends it with `hush()`, which fades it out over 0.15 s and removes it: a beam at its end (`endBeam`: the server's end, the next beam, the caster's death, or the backup), an orb when it is retired (its `orbEnd`, or its range flown on the client), a rain at its `rainEnd`; and the part's own removal takes it along if no end ever comes.

**Music**

Code: `MusicController.luau`, called every frame from `init.client.luau`. Both tracks play through the `SpellsmithMusic` SoundGroup, which a heavy spell ducks (`Music.duck`: to 55% under a tier 4 landing, 30% under a tier 5 one, 40% through an ultimate's invoke) without touching the crossfade.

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
| `sfx_sheet3_signatures.wav` (the seven elements' spell sounds, the behaviors' sounds, learned_rune, learned_spell and ten signature mixes; 2026-12-09) | `rbxassetid://85745761906180` | 90.0854 s |
| `sfx_sheet4.wav` (the ten elements' heavier cast, impact and burst, five behaviors' heavier sounds, the tier layers; 2026-12-12) | `rbxassetid://114889941775157` | 70.6 s |
| `lobby.ogg` (take 2) | `rbxassetid://140723515476775` | 79.6 s |
| `mission1.ogg` (take 2) | `rbxassetid://95412653232070` | 85.0 s |

Uploaded on 2026-12-07 as audio owned by the owner's Roblox account, through the Studio MCP's Open Cloud tool; the folder `assets/audio/` had to be approved first in Studio's Assistant Settings → MCP Permissions. The second sheet was uploaded the same way on 2026-12-08 from the Mac, by calling the tool directly (`tools/audio/upload_audio.py` reaches the Studio MCP through `tools/ui_art/studio_mcp.py`, which now finds it on macOS too); in a playtest it loaded with its 5.6 s. The same day the sheet was built again, with `reveal` and `stash` added and `purchase` taken out, and uploaded as a new asset (the first version, `rbxassetid://116998646353720`, is no longer used); it loads in a playtest. Nobody has listened to its five sounds. The third sheet was uploaded on 2026-12-09 from the Mac with `upload_audio.py`, as "Spellsmith SFX sheet 3", owned by the owner's account (user 11776523082, the Spellsmith place's `game.CreatorId`; the place is owned by that user, not a group). It loaded in a playtest while still in moderation review, at 71.4508 s, its WAV's length to the sample, and moderation approved it within the hour. Checkpoint 3 appended ten named cast cues on Windows using the transferred Mac sources. The original 38 regions and their PCM samples are identical. The superseded asset ID is 127153346165922.

**Verified in a Studio playtest** (desktop, 2026-12-07): the sheet and both tracks load (37.2 s, 79.6 s, 85.0 s); every cast tried played its own region of the sheet from the region's start (Fire, Frost and Lightning casts; Fire impact; Frost burst with the shatter flair; Lightning vortex with zaps on its ticks; the slot click); the portal sound played on going through; the lobby track played at 0.3 in the lobby and crossfaded to the Mission 1 track after the portal. Nobody listened.

**Verified in a Studio playtest** (desktop, 2026-12-09, a `devRestore` session that never saves), through the "sound:" section of `studio/check_casts.luau` (`tools/run_checks.py <id> "sound:"`): the third sheet lists the 38 sounds, the client preloads it and it loads, as long as its last sound's end; each new behavior cast with a new element starts its own sound on the third sheet, with the element's own where the cast plays one (Earth Barrage: barrage and impact_Earth; Wind Nova: nova; Water Wave: wave; Nature Orb: orb and impact_Nature; Light Beam: beam_charge and beam_loop; Shadow Meteor: meteor_fall and burst_Shadow; Arcane Rain: rain and impact_Arcane); a beam, an orb and a rain cut short by the next one, and the last one at its own end, leave none of their loops playing 0.5 s later. Before the sheet existed the section failed all three. Sent from the server, a rune learned played learned_rune, a ready spell learned_spell and a wand bought reveal, each followed by stash. In an earlier probe the engine kept a looped region of the second sheet within its stretch (2 loops in 4.5 s). Nobody listened. Run again in the checkpoint's final playtest the same day: 3 of 3. The owner's reel of that playtest (in the git-ignored `assets/vfx/review/`, [[vfx-library]]) carries the game's sound, the music and every effect of each element's ten casts, so the third sheet's sounds can be heard there in play.

**Making or changing audio**

From the git-ignored working folder `assets/audio/`:

1. `python ../../tools/audio/make_audio.py sfx` generates every missing effect into `sfx/raw/` (`--redo name,name` makes those again); `... music` generates the music takes into `music/raw/`.
2. `python ../../tools/audio/make_audio.py sheet` builds `sfx_sheet.wav` and `sheet.json`.
3. `"<blender.exe>" -b --factory-startup --python ../../tools/audio/music_loop.py -- music/raw/lobby_2.m4a music/lobby.ogg music/raw/mission1_2.m4a music/mission1.ogg` makes the loops.
4. `python ../../tools/audio/upload_audio.py <studio id> <creator user id> sfx_sheet.wav music/lobby.ogg music/mission1.ogg` uploads through the Studio MCP's Open Cloud tool and records the ids in `uploaded.json`. A file already listed there is skipped: remove its entry to upload a new version. Roblox limits how many audio files an account may upload a month, which is why the effects travel as sheets.
5. `python ../../tools/audio/build_audio_module.py` rewrites `AudioAssets.luau`. Import `src/` into Studio.

A new sound is a line in `SFX3` and a call to `sfx()` (or `sfxLoop()` for a loop, with its name in `LOOPS`); a new element's spell sounds are four lines (`cast_`, `impact_`, `burst_`, `vortex_` plus the element's id).

**Making the fourth sheet.** In `assets/audio/`: `python ../../tools/audio/make_impact_audio.py gen` generates every missing take into `sfx/raw4/` (`--redo name,name` again), `... sheet` picks the takes, mixes the physics, levels and packs `sfx_sheet4.wav` and `sheet4.json` (which also records the take picked for each sound), then upload it with `upload_audio.py` and run `build_audio_module.py`. A new heavier version of any sound is a line in `SFX4`: the game looks in the fourth sheet first. Uploaded on 2026-12-12 from the Windows PC, as "Spellsmith SFX sheet 4 (impacts and tiers)", owned by the owner's account.

**Rebuilding the third sheet.** In the local `assets/audio/` folder, run `python ../../tools/audio/build_signature_sheet.py` over the Mac raw WAVs, base sheet and region book. It writes `sfx_sheet3_signatures.wav` and `sheet3_signatures.json`. Upload that WAV with the audio uploader, then run `python ../../tools/audio/build_audio_module.py` to install its ID and all 48 regions. The module retains the first two sheets.

## Decisions

- **2026-12-07 — Sound effects and music generated with fal.ai's sonilo models.** Owner's request, with both model links, which are kept on this page for next time. *Instead of:* Roblox's built-in sounds, the placeholders until now ([[effects-and-audio]]).
- **2026-12-07 — Spell sounds in one version per element.** Cast, impact, burst and vortex each have a Fire, a Frost and a Lightning sound. *Why:* the element should be heard as well as seen, as the effects mirror the runes. *Instead of:* one sound per kind re-pitched per element.
- **2026-12-07 — All effects in one uploaded sound sheet.** *Why:* Roblox caps audio uploads per account per month; 23 separate effects could use a month's allowance, while one sheet is one upload and a new effect is a new sheet version. *Instead of:* one asset per sound, which is simpler to play but costs an upload each.
- **2026-12-07 — Music follows the player's position while the lobby and Mission 1 share a place.** *Why:* the portal moves players within the place, so there is no place change to switch on. *Instead of:* switching on the portal event, which misses dying in Mission 1 and respawning in the lobby.
- **2026-12-07 — Music takes chosen from their level profiles.** Take 2 of each track, because take 1 of the lobby track dips to near silence for a few seconds. *Why:* the builder cannot listen; the owner can swap takes after listening.

- **2026-12-08 — New sounds go on a second sheet.** Coin, purchase, swap and levelup were made on the Mac, where the first sheet's sources are not. *Why:* rebuilding the first sheet there would mean generating its 23 sounds again, as different sounds. *Instead of:* one sheet. Merge them when the sources are next in one place. Partly superseded on 2026-12-09: those sounds stay on the second sheet, and the sounds made since go on the third (the entry below).
- **2026-12-08 — `reveal` and `stash` replace `purchase`.** The owner asked for a sound when an item is presented and another when it is put away, "like we just took this item into our volt" ([[feedback-2026-12-08-item-acquisition-animation]]). *Why `purchase` went:* buying now shows the [[item-reveal]], and two sounds at once would blur. *Prompts in short:* `reveal`, a shimmering swell that bursts into a bright chord with chimes; `stash`, a fast airy swoosh ending in a soft pop and one small bell.
- **2026-12-09 — The Spells Market's sounds go on a third sheet.** 38 sounds: the seven new elements' cast, impact, burst and vortex, one sound for each new behavior, and a reveal sound for a rune and one for a ready spell. *Why:* the first sheet's sources are on the Windows PC, a sheet can only be rebuilt whole, and Roblox limits audio uploads a month, so one new sheet is one upload. From the plan of checkpoint 2, which also has checkpoint 3 rebuild this sheet with the ten ready spells' signature sounds. *Instead of:* rebuilding the first sheet (its 23 sounds generated again, as different sounds) or the second (its five sounds would change too).
- **2026-12-09 — The seven elements stop borrowing Fire's sounds.** Each has its own four spell sounds, as Fire, Frost and Lightning have ([[elements]]). The borrowing stays as the fallback for a sound a sheet lacks. *Why:* the 2026-12-07 decision: the element should be heard as well as seen. *Instead of:* Fire's sounds re-pitched, which this supersedes for every sound the sheets have.
- **2026-12-09 — One sound per new behavior, heard with the element's.** *Why:* the behavior's shape is the same for every element, and the element is heard in its cast, impacts and bursts ([[effects-and-audio]]). *Instead of:* a sound per behavior and element (70).
- **2026-12-09 — Beam, Orb and Rain hum and patter in loops.** Each loops over its stretch of the sheet from when it starts (a beam: from firing) until its spell ends, however it ends, and fades out over 0.15 s. *Why:* they last from 1 s (a beam) to 3.5 s (Meteor Storm's rain), and a ready spell changes the length; a one-shot would end too early or run on. From the plan of checkpoint 2. *Instead of:* one-shots, as the borrowed vortex and cast sounds were.
- **2026-12-09 — A loop's length is chosen to meet its start in step, and its wrap is written on either side of it.** *Why:* the orb's hum crossfaded out of step with itself dipped 10 dB once a loop; and a play head a little off a region's end would otherwise read the sheet's silence and click. Claude's call. *Instead of:* a fixed crossfade at the clip's end, and lengths in whole 10 ms steps (which leave almost no room to bring a tone in step).
- **2026-12-09 — A beam's charge and a meteor's fall are pitched to last their time.** Within 0.7–1.5×, so the charge peaks as the beam fires and the fall ends as the meteor lands, for every ready spell's charge (0.35–0.9 s) and delay (1.1–1.6 s). *Why:* the plan of checkpoint 2 has the fall play over the meteor's delay, and the delays differ by spell. Claude's call on the range. *Instead of:* a fixed length, early or late for most spells.
- **2026-12-09 — A Barrage's sound plays when the server sends the cast, for the caster too.** *Why:* the volley is heard as its bolts appear, which is when the server's events come; the element's cast sound still plays at once on the caster's click. Claude's call. *Instead of:* playing it with the cast sound at the click, before the bolts are there.
- **2026-12-09 — A rune and a ready spell get their own reveal sounds.** `learned_rune` (a mystical hum rising into a resonant chime) and `learned_spell` (a grand swell of rising chimes bursting into a triumphant chord); a wand or staff keeps `reveal` ([[item-reveal]]). From the plan of checkpoint 2. *Instead of:* `reveal` for everything the reveal presents.
- **2026-12-12 — A fourth sheet of heavier spell sounds, magic mixed with physics, made with ElevenLabs v3.** Its 48 sounds take the place of the older sheets' cast, impact and burst for all ten elements and of five behavior sounds, and add the tier layers ([[spell-tiers]]). *Why:* the owner: the attacks "feel very weak even though VFX looks good", wanting sounds "more deep and epic", "the magic kinda mixed with real physics" ([[feedback-2026-12-12-spell-impact-and-tiers]]). The research found weight in a layered low end with harmonics small speakers can play, and the payoff louder than the wind-up; the cartoon style line asked for the opposite. ElevenLabs v3 was picked over sonilo v1.1 and Mirelo SFX 2.0 in a two-prompt trial: its impacts peaked in the first 0.15 s and decayed, sonilo's swelled in late. Picked from spectra and envelopes, not by ear. *Instead of:* rebuilding the older sheets (their sources would be generated again, as different sounds) or sonilo with a new style line.
- **2026-12-12 — Sounds are levelled by kind, measured above 120 Hz.** *Why:* every sound at the same −14 dBFS made a cast as loud as an explosion; measured over the whole band, the new sub layers would have spent each sound's level on frequencies a laptop never plays. *Instead of:* one level for all.
- **2026-12-12 — Spell sounds use InverseTapered roll-off with a reach by tier.** *Why:* with Inverse from 14 studs, the landing a player is looking at played 10-15 dB under the cast at their own wand. *Instead of:* the default roll-off.
- **2026-12-09 — `build_audio_module.py` copies the first two sheets from the module.** *Why:* their books are on two machines, and the module is the one record both share. *Instead of:* rebuilding `sheet.json` from the module when it is missing and reading `sheet2.json`, which this supersedes.
- **2026-12-12 — Every button clicks, from one watcher.** `ButtonSounds` clicks any button pressed; game buttons opt out with `Silent`; a sound asked for twice in one instant plays once. *Why:* the owner heard the click only on the Spellbook's tabs ("make sure all our buttons has that nice button click sound", [[feedback-2026-12-12-coin-shop-and-sounds]]); one watcher covers the 20 or so files that make buttons, and the ones still to come. Claude's call. *Instead of:* a click call beside every `Activated`, which a new button would forget.
- **2026-12-12 — The swap plays at 1.0.** About 7 dB over the 0.45 of the other interface sounds; its region is no quieter than equip's (−20 dB RMS on the sheet), so the level it played at was the reason. *Why:* the owner: "Wand to staff switch sound also feels very silent, could be a bit louder". *Instead of:* a new sound.

## Open questions

- Nobody has listened to the audio yet: the volumes (effects 0.18–0.9, music 0.3), how the effects fit the moments they play on, and the loop points are untested by ear. The third sheet's 38 sounds are untested by ear too: the behaviors' volumes (0.35–0.6) and how they layer with the element's own sounds are first guesses, to be set by ear in a playtest. So are the fourth sheet's 48 (its takes were picked from spectra), the tier layers' volumes, the muffle and the ring. See [[open-questions]].
- No volume or mute setting exists for music or effects.

## Related

[[effects-and-audio]] · [[spell-tiers]] · [[combat-and-controls]] · [[architecture]] · [[gui-art]] · [[level-structure]] · [[coin-store]] · [[open-questions]]
