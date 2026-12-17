"""Spellsmith sound effects and music, generated with fal.ai (wiki/concepts/audio.md).

Run from the git-ignored working folder assets/audio/ (FAL_KEY must be set in the environment):

    cd assets/audio
    python ../../tools/audio/make_audio.py sfx            # generate every missing sound effect into sfx/raw/
    python ../../tools/audio/make_audio.py sfx --redo cast_Fire,pop   # generate those again
    python ../../tools/audio/make_audio.py music          # generate the missing music tracks into music/raw/
    python ../../tools/audio/make_audio.py sheet          # trim, level and pack the effects into sfx_sheet.wav + sheet.json
    python ../../tools/audio/make_audio.py sfx2           # the same for the second sheet's effects (SFX2)
    python ../../tools/audio/make_audio.py sheet2         # pack them into sfx_sheet2.wav + sheet2.json
                                                          # (build_audio_module.py keeps sheets 1 and 2 as they are in
                                                          # AudioAssets.luau and does not read sheet.json or sheet2.json)
    python ../../tools/audio/make_audio.py sfx3           # and the third's (SFX3)
    python ../../tools/audio/make_audio.py sheet3         # pack them into sfx_sheet3.wav + sheet3.json

Then loop the music in Blender (tools/audio/music_loop.py), upload with tools/audio/upload_audio.py and write the
Luau module with tools/audio/build_audio_module.py.

Models (the links are also in the wiki, for next time):
    https://fal.ai/models/sonilo/v1.1/text-to-sound-effects
    https://fal.ai/models/sonilo/v1.1/text-to-music
"""
import json
import sys
import wave
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "ui_art"))
from fal import download, run  # noqa: E402

SFX_MODEL = "sonilo/v1.1/text-to-sound-effects"
MUSIC_MODEL = "sonilo/v1.1/text-to-music"
STYLE = "bright cartoon fantasy game sound effect, clean and punchy, no music, no voice"

# name: (seconds asked for, prompt). Names ending in _Fire/_Frost/_Lightning are picked by the spell's element.
SFX = {
    "cast_Fire": (1.0, "a magic wand launching a small fireball: a quick whoosh with a crackling flame puff"),
    "cast_Frost": (1.0, "a magic wand launching an ice bolt: a crisp airy whoosh with a glassy shimmering chime"),
    "cast_Lightning": (1.0, "a magic wand firing a lightning bolt: a sharp electric crackle and bright snap"),
    "impact_Fire": (1.0, "a small fireball hitting a creature: a soft fiery thump with a short crackle and sizzle"),
    "impact_Frost": (1.0, "an ice bolt hitting a creature: a crunchy frosty crack with tinkling ice shards"),
    "impact_Lightning": (1.0, "a lightning spark hitting a creature: a quick electric snap and buzz"),
    "burst_Fire": (2.0, "a magic fire explosion on the ground: a deep punchy boom with a roaring flame whoosh that fades fast"),
    "burst_Frost": (2.0, "a frost nova bursting on the ground: an icy crystalline blast with a cold wind gust and shimmering ice crackles"),
    "burst_Lightning": (2.0, "a lightning strike hitting the ground: a sharp thunder crack with an electric boom and crackling aftershock"),
    "vortex_Fire": (3.0, "a swirling vortex of fire: a roaring whirlwind of flames spinning round and round"),
    "vortex_Frost": (3.0, "a swirling blizzard vortex: a howling icy whirlwind with tinkling snow crystals spinning round"),
    "vortex_Lightning": (3.0, "a swirling storm vortex: a spinning whirlwind with buzzing electricity and crackling sparks"),
    "zap": (1.0, "chain lightning jumping between targets: a fast electric zap and crackle"),
    "shatter": (1.2, "a frozen creature shattering: a bright glassy ice shatter with tinkling falling pieces"),
    "pop": (0.8, "a cute slime monster defeated: a wet bouncy squelchy pop with a tiny sparkle"),
    "slam": (1.6, "a huge crystal golem slamming the ground: a heavy deep thud with rumbling rocks"),
    "unlock": (2.2, "discovering a new magic rune: a bright rising magical chime with sparkling shimmer, a short rewarding fanfare"),
    "click": (0.5, "a soft wooden menu button click with a tiny magical tick"),
    "equip": (0.8, "equipping a spell: a short magical shimmer ending in a soft bell ding"),
    "deny": (0.6, "not enough mana: a soft low descending magical fizzle that starts at once and quickly fades, a gentle error sound"),
    "dash": (0.7, "a quick magical dash: a fast airy whoosh with a light sparkle trail"),
    "hurt": (0.6, "the hero takes a hit: a short soft padded thump"),
    "portal": (2.0, "stepping into a magic portal: a swirling whoosh rising into a shimmering teleport chime"),
}

# The second sheet (2026-12-08): coins, swapping wands, levelling up and the item reveal. It is a sheet of its own because
# the first sheet's source files exist only on the PC that made them, and a sheet can only be rebuilt whole.
SFX2 = {
    "coin": (0.6, "picking up a gold coin: one bright short metallic coin clink with a tiny sparkle"),
    "swap": (0.8, "swapping to another magic wand: a quick airy whoosh with a soft crystalline shimmer"),
    "levelup": (2.4, "level up: a bright rising magical harp arpeggio ending in a triumphant sparkling chime, a short fanfare"),
    "reveal": (2.0, "a treasure revealed in a blaze of light: a quick shimmering swell that bursts into a bright, wondrous chord with sparkling chimes"),
    "stash": (0.9, "a treasure whisked away into a magic satchel: a fast airy swoosh that ends in a soft, satisfying pop and one tiny bell"),
}

# The third sheet (2026-12-09), made on the Mac like the second: the seven elements of the Spells Market get their own
# spell sounds, the new behaviors one sound each (played with the element's), and the reveal one for a rune and one
# for a ready spell. The names in LOOPS play looped until their spell ends, so they are written as seamless loops.
SFX3 = {
    "cast_Earth": (1.0, "a magic wand launching a chunk of rock: a quick heavy whoosh with a gritty stony crunch"),
    "cast_Wind": (1.0, "a magic wand launching a gust of wind: a quick sharp airy whoosh with a soft breezy whistle"),
    "cast_Water": (1.0, "a magic wand launching a ball of water: a quick wet whoosh with a bubbly splashy gurgle"),
    "cast_Nature": (1.0, "a magic wand launching a thorny seed: a quick leafy rustling whoosh with a crisp woody snap"),
    "cast_Light": (1.0, "a magic wand launching a bolt of holy light: a quick bright shimmering whoosh with a clear radiant chime"),
    "cast_Shadow": (1.0, "a magic wand launching a bolt of dark shadow: a quick low eerie whoosh with a soft hollow hiss"),
    "cast_Arcane": (1.0, "a magic wand launching an arcane bolt: a quick sparkling magical whoosh with a bright twinkly zing"),
    "impact_Earth": (1.0, "a small rock hitting a creature: a solid dull stony thud with a short gravel crumble"),
    "impact_Wind": (1.0, "a gust of wind hitting a creature: a quick puffy whump of air with a short breezy swish"),
    "impact_Water": (1.0, "a ball of water hitting a creature: a short wet splash with a few scattering droplets"),
    "impact_Nature": (1.0, "a thorny seed hitting a creature: a crisp woody thwack with a short rustle of leaves"),
    "impact_Light": (1.0, "a bolt of light hitting a creature: a short bright sparkling ping with a soft glowing shimmer"),
    "impact_Shadow": (1.0, "a bolt of shadow hitting a creature: a short muffled dark thump with a ghostly hiss"),
    "impact_Arcane": (1.0, "an arcane bolt hitting a creature: a short crisp magical zap with a sparkly twinkle"),
    "burst_Earth": (2.0, "a magic earth explosion bursting from the ground: a deep punchy rocky boom with stones cracking and gravel scattering that fades fast"),
    "burst_Wind": (2.0, "a magic wind blast bursting on the ground: a deep punchy whoomp of air with a rushing gust blowing outward that fades fast"),
    "burst_Water": (2.0, "a magic water explosion on the ground: a big punchy splash with a deep watery whoosh and a spray of falling droplets that fades fast"),
    "burst_Nature": (2.0, "a magic burst of thorny vines from the ground: a punchy woody crack with vines whipping up and leaves rustling that fades fast"),
    "burst_Light": (2.0, "a magic burst of holy light on the ground: a bright punchy radiant blast with a ringing bell-like shimmer that fades fast"),
    "burst_Shadow": (2.0, "a magic shadow explosion on the ground: a deep hollow punchy boom with a dark rushing whoosh that fades fast"),
    "burst_Arcane": (2.0, "a magic arcane explosion on the ground: a punchy shimmering boom with a swirl of sparkling twinkles that fades fast"),
    "vortex_Earth": (3.0, "a swirling vortex of rocks and dust: a rumbling whirlwind of grinding stones and gravel spinning round and round"),
    "vortex_Wind": (3.0, "a swirling tornado vortex: a howling whooshing whirlwind of air spinning round and round"),
    "vortex_Water": (3.0, "a swirling whirlpool vortex: a churning rushing whirl of water spinning round and round with bubbling splashes"),
    "vortex_Nature": (3.0, "a swirling vortex of leaves and thorns: a rustling whirlwind of leaves and creaking vines spinning round and round"),
    "vortex_Light": (3.0, "a swirling vortex of radiant light: a humming whirl of bright shimmering chimes and sparkles spinning round and round"),
    "vortex_Shadow": (3.0, "a swirling vortex of dark shadow: a low eerie rushing whirl with a hollow ghostly drone spinning round and round"),
    "vortex_Arcane": (3.0, "a swirling vortex of arcane energy: a humming pulsing magical whirl with twinkling sparkles spinning round and round"),
    "beam_charge": (0.7, "a magic beam charging up: a quick rising whine of gathering energy that swells brighter and brighter"),
    "beam_loop": (3.0, "a magic energy beam firing steadily: a continuous bright humming roar of pure energy with a soft crackle, a seamless loop at one constant level, no start and no end"),
    "meteor_fall": (1.2, "a magic meteor falling from the sky: a rising whistling whoosh that rushes in louder and lower as it plunges down, stopping right before the impact"),
    "rain": (3.5, "steady magical rainfall: a continuous even shower of pattering drops and soft sparkles, like heavy rain on leaves, a seamless loop at one constant level, no start and no end"),
    "nova": (1.5, "a magic shockwave ring bursting outward from the caster: a punchy whoomp with a bright whoosh sweeping outward that fades fast"),
    "wave": (1.6, "a magic wall of force rolling forward: a big rushing surge that sweeps past and rolls away into the distance"),
    "orb": (3.0, "a magic orb of energy floating along: a steady low humming throb of swirling energy with soft sparkles, a seamless loop at one constant level, no start and no end"),
    "barrage": (1.0, "a volley of magic bolts fired at once: a quick burst of several rapid whooshes fanning out together"),
    "learned_rune": (2.0, "a glowing magic rune awakening: a deep mystical hum that rises into a resonant bright chime with sparkling glints"),
    "learned_spell": (2.4, "a powerful new spell mastered: a grand magical swell of rising chimes that bursts into a triumphant shimmering chord"),
}
LOOPS = {"beam_loop", "rain", "orb"}

MUSIC = {
    "lobby": (90, "Cozy whimsical fantasy village theme for the hub of a cartoon magic adventure game: warm plucked harp "
                  "and pizzicato strings, soft flute melody, light hand percussion and glockenspiel sparkles, playful and "
                  "magical, relaxed medium-slow tempo, steady and loopable, instrumental, no vocals"),
    # each mission its own, matched to its map and look (since 2026-12-13, wiki/concepts/audio.md); Mission 1's first
    # track (90 s, "Adventurous enchanted forest exploration music ...") was played in every mission until then
    "mission1": (120, "Bright adventurous woodland journey music for a cartoon magic action game, a sunny forest path "
                      "with blossom trees, a frozen brook and snowy pines: lively pizzicato strings and marimba, a soaring "
                      "flute and recorder melody, warm acoustic guitar strums, playful hand drums, hopeful horn calls, "
                      "sparkling chimes, bright major key, medium-fast tempo around 110 BPM, steady and loopable, "
                      "instrumental, no vocals"),
    "mission2": (120, "Mysterious twilight swamp adventure music for a cartoon magic action game, a misty mire at sunset "
                      "with glowing giant mushrooms, fireflies, a lily pond, a drowned temple and an old crypt: plucky "
                      "marimba and kalimba over a slow swampy groove, bass clarinet and bassoon, soft muted trumpet, "
                      "wooden percussion like guiro and woodblock, shimmering celesta, airy pads, minor key with a "
                      "mischievous whimsical lilt, medium-slow tempo around 90 BPM, steady and loopable, instrumental, "
                      "no vocals"),
    "mission3": (120, "Awe-filled crystal cavern expedition music for a cartoon magic action game, glowing crystal caves "
                      "and spore marshes under a purple starry night, an ancient giant asleep in the deep: glassy celesta "
                      "and glass harmonica arpeggios, glittering harp, deep warm synth pads and low cello drones, echoing "
                      "taiko and frame drums in the distance, a noble horn theme, dreamy and majestic, minor key, medium "
                      "tempo around 100 BPM, steady and loopable, instrumental, no vocals"),
    # Mission 4 (2026-12-17): the Frostfire Necropolis
    "mission4": (120, "Epic frozen necropolis adventure music for a cartoon magic action game, a snowy mountain where a "
                      "glacier meets a volcano under a green aurora night, an undead lich's sanctum on the summit: icy "
                      "celesta and glass bells, airy ethereal pads and low tremolo strings, deep taiko and timpani, a "
                      "heroic brass theme answered by a dark cello motif, crackling fiery percussion accents, minor key, "
                      "dramatic but adventurous, medium tempo around 100 BPM, steady and loopable, instrumental, no "
                      "vocals"),
}
MUSIC_SAMPLES = 2  # two takes of each track, so the owner can pick by ear

RATE = 44100
GAP = 0.3  # seconds of silence between effects in the sheet, so a region never bleeds into its neighbour
XFADE = 0.4  # seconds of a loop's end crossfaded into its start
SEARCH = 0.3  # seconds of lengths a loop's length is chosen from, so its end meets its start in step
PAD = 0.05  # seconds of a loop's wrap written on each side of its region: a play head a little off either end still hears the loop


def first_audio(result):
    audio = result.get("audio") or (result.get("audios") or [None])[0]
    return audio["url"] if isinstance(audio, dict) else audio


def gen_sfx(table, redo=()):
    out = Path("sfx/raw")
    out.mkdir(parents=True, exist_ok=True)
    for name, (secs, prompt) in table.items():
        path = out / f"{name}.wav"
        if path.exists() and name not in redo:
            continue
        result = run(SFX_MODEL, {"prompt": f"{prompt}. {STYLE}", "duration": secs, "audio_format": "wav"})
        download(first_audio(result), path)
        print("sfx", name, path.stat().st_size)


def gen_music(redo=()):
    out = Path("music/raw")
    out.mkdir(parents=True, exist_ok=True)
    for name, (secs, prompt) in MUSIC.items():
        if (out / f"{name}_1.m4a").exists() and name not in redo:
            continue
        result = run(MUSIC_MODEL, {"prompt": prompt, "duration": secs, "num_samples": MUSIC_SAMPLES}, timeout=1200)
        audios = result.get("audios") or [result.get("audio")]
        for i, audio in enumerate(audios, 1):
            url = audio["url"] if isinstance(audio, dict) else audio
            download(url, out / f"{name}_{i}.m4a")
            print("music", name, i)


def read_wav(path):
    """Mono float samples in -1..1 at RATE (resampled linearly when the file differs)."""
    with wave.open(str(path), "rb") as w:
        ch, width, rate, n = w.getnchannels(), w.getsampwidth(), w.getframerate(), w.getnframes()
        raw = w.readframes(n)
    if width == 2:
        data = np.frombuffer(raw, dtype="<i2").astype(np.float32) / 32768
    elif width == 3:
        b = np.frombuffer(raw, dtype=np.uint8).reshape(-1, 3)
        ints = (b[:, 0].astype(np.int32) | (b[:, 1].astype(np.int32) << 8) | (b[:, 2].astype(np.int32) << 16))
        ints = np.where(ints & 0x800000, ints - 0x1000000, ints)
        data = ints.astype(np.float32) / 8388608
    elif width == 4:
        data = np.frombuffer(raw, dtype="<i4").astype(np.float32) / 2147483648
    else:
        raise ValueError(f"{path}: {width * 8}-bit audio")
    data = data.reshape(-1, ch).mean(axis=1)
    if rate != RATE:
        t = np.arange(int(len(data) * RATE / rate)) * rate / RATE
        data = np.interp(t, np.arange(len(data)), data).astype(np.float32)
    return data


def level(data):
    """RMS of the loudest 100 ms towards -14 dBFS, never peaking above -1 dBFS."""
    rms = np.sqrt(np.convolve(data ** 2, np.ones(4410) / 4410, mode="same")).max()
    return data * min(10 ** (-14 / 20) / max(rms, 1e-6), 10 ** (-1 / 20) / max(np.abs(data).max(), 1e-6))


def tidy(data, name):
    """Trim silence, take out DC, level to a common loudness, and fade the tail so nothing clicks."""
    data = data - data.mean()
    env = np.convolve(np.abs(data), np.ones(441) / 441, mode="same")  # 10 ms envelope
    floor = max(env.max() * 0.02, 1e-4)
    loud = np.nonzero(env > floor)[0]
    if len(loud) == 0:
        raise ValueError(f"{name} is silent")
    start = max(0, loud[0] - 220)  # keep 5 ms before the onset
    end = min(len(data), loud[-1] + 2205)  # and 50 ms of tail
    data = level(data[start:end])
    fade_in = min(110, len(data) // 4)
    data[:fade_in] *= np.linspace(0, 1, fade_in)
    fade = min(int(0.08 * RATE), len(data) // 3)
    data[-fade:] *= np.linspace(1, 0, fade) ** 2
    return data


def seamless(data, name):
    """A loop: DC out, the ends the generator fades in and out cut off, and what follows its end crossfaded into its
    start over XFADE seconds (equal power), so its end runs on into its start; levelled like the others, with no fades.
    Of the longest lengths it could have (SEARCH seconds of them) it takes the one where what follows its end runs most
    like its start, since a hum crossfaded out of step with itself cancels."""
    data = data - data.mean()
    data = data[int(0.15 * RATE):len(data) - int(0.15 * RATE)]
    n = int(XFADE * RATE)
    most = len(data) - n
    if most - int(SEARCH * RATE) < 2 * n:
        raise ValueError(f"{name} is too short to loop")
    head = data[:n] / np.linalg.norm(data[:n])
    size = max(range(most - int(SEARCH * RATE), most + 1),
               key=lambda k: np.dot(head, data[k:k + n]) / (np.linalg.norm(data[k:k + n]) + 1e-9))
    t = np.linspace(0, np.pi / 2, n)
    body = data[:size].copy()
    body[:n] = data[:n] * np.sin(t) + data[size:size + n] * np.cos(t)
    return level(body)


def spread(body):
    """How far apart in dB the loudest and quietest 100 ms of a loop are, its wrap included: a loop that swells or
    sags each time round shows here."""
    ring = np.concatenate([body[-2205:], body, body[:2205]])
    rms = np.sqrt(np.convolve(ring ** 2, np.ones(4410) / 4410, mode="valid"))
    return 20 * np.log10(rms.max() / max(rms.min(), 1e-6))


def build_sheet(table, wav, book):
    silence = np.zeros(int(GAP * RATE), dtype=np.float32)
    clips, regions, at = [silence], {}, len(silence)  # at: samples so far
    for name in table:
        data = read_wav(Path("sfx/raw") / f"{name}.wav")
        note = ""
        if name in LOOPS:
            data, pad = seamless(data, name), int(PAD * RATE)
            clip, start = np.concatenate([data[-pad:], data, data[:pad]]), at + pad
            note = f", loop, level within {spread(data):.1f} dB"
        else:
            clip = data = tidy(data, name)
            start = at
        regions[name] = [round(start / RATE, 6), round((start + len(data)) / RATE, 6)]  # to the sample, for the loops
        clips += [clip, silence]
        at += len(clip) + len(silence)
        print(f"{name:18s} {regions[name][0]:7.3f} - {regions[name][1]:7.3f}  ({len(data) / RATE:.2f} s{note})")
    sheet = np.concatenate(clips)
    pcm = (np.clip(sheet, -1, 1) * 32767).astype("<i2")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    Path(book).write_text(json.dumps({"length": round(len(sheet) / RATE, 4), "regions": regions}, indent=1),
                                  encoding="utf-8")
    print(f"{wav}: {len(sheet) / RATE:.1f} s, {len(regions)} sounds")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    redo = set(sys.argv[sys.argv.index("--redo") + 1].split(",")) if "--redo" in sys.argv else set()
    if cmd == "sfx":
        gen_sfx(SFX, redo)
    elif cmd == "sfx2":
        gen_sfx(SFX2, redo)
    elif cmd == "music":
        gen_music(redo)
    elif cmd == "sheet":
        build_sheet(SFX, "sfx_sheet.wav", "sheet.json")
    elif cmd == "sheet2":
        build_sheet(SFX2, "sfx_sheet2.wav", "sheet2.json")
    elif cmd == "sfx3":
        gen_sfx(SFX3, redo)
    elif cmd == "sheet3":
        build_sheet(SFX3, "sfx_sheet3.wav", "sheet3.json")
    else:
        print(__doc__)
