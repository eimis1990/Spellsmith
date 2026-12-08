"""Spellsmith sound effects and music, generated with fal.ai (wiki/concepts/audio.md).

Run from the git-ignored working folder assets/audio/ (FAL_KEY must be set in the environment):

    cd assets/audio
    python ../../tools/audio/make_audio.py sfx            # generate every missing sound effect into sfx/raw/
    python ../../tools/audio/make_audio.py sfx --redo cast_Fire,pop   # generate those again
    python ../../tools/audio/make_audio.py music          # generate the missing music tracks into music/raw/
    python ../../tools/audio/make_audio.py sheet          # trim, level and pack the effects into sfx_sheet.wav + sheet.json
    python ../../tools/audio/make_audio.py sfx2           # the same for the second sheet's effects (SFX2)
    python ../../tools/audio/make_audio.py sheet2         # pack them into sfx_sheet2.wav + sheet2.json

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

MUSIC = {
    "lobby": (90, "Cozy whimsical fantasy village theme for the hub of a cartoon magic adventure game: warm plucked harp "
                  "and pizzicato strings, soft flute melody, light hand percussion and glockenspiel sparkles, playful and "
                  "magical, relaxed medium-slow tempo, steady and loopable, instrumental, no vocals"),
    "mission1": (90, "Adventurous enchanted forest exploration music for a cartoon magic action game: bouncy light "
                     "percussion, plucked strings, woodwinds and a hopeful brass motif, mysterious but upbeat, a sense of "
                     "discovery with gentle tension, medium tempo, steady and loopable, instrumental, no vocals"),
}
MUSIC_SAMPLES = 2  # two takes of each track, so the owner can pick by ear

RATE = 44100
GAP = 0.3  # seconds of silence between effects in the sheet, so a region never bleeds into its neighbour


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
    data = data[start:end].copy()
    # level: RMS of the loudest 100 ms towards -14 dBFS, never peaking above -1 dBFS
    win = 4410
    rms = np.sqrt(np.convolve(data ** 2, np.ones(win) / win, mode="same")).max()
    gain = min(10 ** (-14 / 20) / max(rms, 1e-6), 10 ** (-1 / 20) / max(np.abs(data).max(), 1e-6))
    data *= gain
    fade_in = min(110, len(data) // 4)
    data[:fade_in] *= np.linspace(0, 1, fade_in)
    fade = min(int(0.08 * RATE), len(data) // 3)
    data[-fade:] *= np.linspace(1, 0, fade) ** 2
    return data


def build_sheet(table, wav, book):
    clips, regions, t = [], {}, GAP
    silence = np.zeros(int(GAP * RATE), dtype=np.float32)
    clips.append(silence)
    for name in table:
        data = tidy(read_wav(Path("sfx/raw") / f"{name}.wav"), name)
        start = t
        t += len(data) / RATE
        regions[name] = [round(start, 4), round(t, 4)]
        clips += [data, silence]
        t += GAP
        print(f"{name:18s} {start:7.3f} - {regions[name][1]:7.3f}  ({len(data) / RATE:.2f} s)")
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
    else:
        print(__doc__)
