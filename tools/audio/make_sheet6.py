"""Spellsmith's sixth sound sheet (2026-12-15): richer coins and the endless tower's gates (wiki/concepts/audio.md,
wiki/concepts/endless-tower.md), after the owner's word: "When I gather coins I need nicer coins sound effects and
more coins, I want players to feel good like they each time getting a lot of coins!" and "make sound effects for
passing green wall to next stage and for hitting red wall when it's not allow to go further."

    coin          one coin landing in the purse: a bright little ding (it takes the place of sheet 2's "coin")
    coin_burst    coins spilling out where an enemy fell, a jingling shower
    coin_jackpot  a stage's first clear: a cha-ching and a cascade of coins
    gate_pass     walking through an open (green) gate into the next stage: a whoosh through a shimmering field and a
                  rising chime
    gate_bump     walking into a locked (red) gate: a dull thud in a force field and a short low buzz
    gate_break    a locked gate breaking open as its stage unlocks: the wall of light shattering into square blocks
                  that tumble and clatter to the floor, a bright chime over it (added later that evening, the owner:
                  "red wall would like a crash into square pieces that would drop down ... (sound effect is also
                  needed)"; appended, so the five before it keep their places on the sheet)
    enchant       an enchantment landing on a wand, staff or cape in the Wizard Gear window's forge: a crystalline strike
                  on a glowing anvil and a shimmering rise (2026-12-16, wiki/concepts/gear-and-enchanting.md; these three
                  appended after gate_break, so the six before them keep their places)
    enchant_look  an enchantment that gives the item a new look (Glowing, Radiant, Blazing, Ascended): a swelling chord of
                  arcane shimmer bursting into bright chimes
    essence       one crystal of essence landing in the tower bar's counter: a short glassy tinkle

`gen` asks ElevenLabs sound effects v3 on fal.ai for two takes of each (as the fourth and fifth sheets); `sheet` keeps
the take whose sound starts soonest and is loudest, trims and levels it by kind, and packs the five into
sfx_sheet6.wav and sheet6.json. A sound with no takes (fal.ai refused, or `sheet --synth`) is made here instead, from
numpy: metal partials for the coins, filtered noise and sine sweeps for the gates.

Run from the git-ignored working folder assets/audio/ (FAL_KEY must be set in the environment for `gen`):

    cd assets/audio
    python ../../tools/audio/make_sheet6.py gen            # generate every missing take into sfx/raw6/
    python ../../tools/audio/make_sheet6.py gen --redo coin,gate_bump
    python ../../tools/audio/make_sheet6.py sheet          # takes where a sound has them, made here where it has none
    python ../../tools/audio/make_sheet6.py sheet --synth  # all five made here, whatever sfx/raw6/ holds
    python ../../tools/audio/upload_audio.py <studio id> <creator user id> sfx_sheet6.wav
    python ../../tools/audio/build_audio_module.py
"""
import json
import sys
import wave
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "ui_art"))
from fal import download, run  # noqa: E402

MODEL = "elevenlabs/sound-effects/v3"
STYLE = "bright cartoon fantasy game sound effect, clean, crisp and satisfying, one-shot, no music, no voice"
RATE = 44100
GAP = 0.3
RAW = Path("sfx/raw6")
TAKES = 2

# name: (seconds asked for, prompt, kind)
SFX6 = {
    "coin": (0.5, "a single shiny gold coin collected: one bright crisp metallic ding with a tiny sparkle, very short", "coin"),
    "coin_burst": (1.4, "a burst of many gold coins spilling out and jingling on the ground, bright, sparkling and rewarding", "burst"),
    "coin_jackpot": (2.4, "a jackpot reward: a bright cash register cha-ching followed by a cascade of gold coins pouring into a pile, with a sparkling magical chime", "jackpot"),
    "gate_pass": (1.4, "walking through a shimmering magical energy barrier into a new level: a bright airy whoosh with a rising sparkling chime", "pass"),
    "gate_bump": (0.7, "bumping into a solid glowing force field wall: a dull electric thud with a short low buzzing hum of denial", "bump"),
    "gate_break": (1.8, "a glowing magical force field wall shattering into many square crystal blocks that tumble and clatter onto a stone floor, with a bright rising magical chime of victory", "break"),
    "enchant": (1.3, "a magic weapon being enchanted: one bright crystalline hammer strike on a glowing magical anvil, followed by a short shimmering rising sparkle of arcane energy, satisfying and powerful", "enchant"),
    "enchant_look": (2.2, "a big magical power-up: a swelling shimmering arcane chord rising quickly into a bright triumphant sparkling burst with bell chimes, epic and rewarding", "look"),
    "essence": (0.5, "one tiny magical crystal shard collected: a very short bright glassy crystalline tinkle with a soft sparkle", "essence"),
}
# loudest 100 ms RMS each kind is levelled to, in dBFS (peaks always under -1); a coin plays many times in a row
LEVEL = {"coin": -19, "burst": -15, "jackpot": -13, "pass": -15, "bump": -14, "break": -12, "enchant": -13, "look": -12, "essence": -21}
# The generated coins are nearly all sparkle (over 90 % of their energy above 6 kHz, as sheet 2's coin was): under
# them goes the coin made here (its notes at 2 to 4 kHz), so a coin has a body as well as a glint. name: its gain.
LAYER = {"coin": 0.7, "coin_burst": 0.6, "gate_break": 0.55}
# gate_break's take is a short crash (about 0.6 s heard); the made-here clatter of blocks landing and a rising chime go
# under it, so the sound lasts as long as the pieces take to fall.


# ------------------------------------------------------------------ generation

def gen(redo=()):
    RAW.mkdir(parents=True, exist_ok=True)
    jobs = []
    for name, (secs, prompt, _) in SFX6.items():
        for take in range(1, TAKES + 1):
            path = RAW / f"{name}_{take}.mp3"
            if not path.exists() or name in redo:
                jobs.append((name, take, secs, prompt, path))

    def go(job):
        name, take, secs, prompt, path = job
        try:
            res = run(MODEL, {"text": f"{prompt}. {STYLE}", "duration_seconds": secs, "prompt_influence": 0.5})
            audio = res["audio"]
            download(audio["url"] if isinstance(audio, dict) else audio, path)
            print("gen", path.name)
        except Exception as e:  # one failure must not stop the rest
            print("FAILED", name, take, str(e)[:300])

    with ThreadPoolExecutor(5) as ex:
        list(ex.map(go, jobs))


# ------------------------------------------------------------------ reading, picking, levelling

def read(path):
    """An mp3 or wav as mono float at RATE (mp3 through ffmpeg)."""
    import subprocess
    pcm = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "s16le", "-ac", "1", "-ar", str(RATE), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(pcm, "<i2").astype(np.float64) / 32768


def envelope(x, ms=10):
    n = max(1, int(RATE * ms / 1000))
    return np.sqrt(np.convolve(x * x, np.ones(n) / n, mode="same"))


def onset(x):
    env = envelope(x, 5)
    loud = np.nonzero(env > env.max() * 0.25)[0]
    return loud[0] / RATE if len(loud) else 1.0


def pick(name):
    """The take that starts soonest (within 0.15 s), then the louder; None when there is none."""
    takes = [RAW / f"{name}_{k}.mp3" for k in range(1, TAKES + 1) if (RAW / f"{name}_{k}.mp3").exists()]
    best = None
    for path in takes:
        try:
            x = read(path)
        except Exception as e:  # noqa: BLE001
            print("unreadable", path.name, e)
            continue
        if len(x) < RATE * 0.05:
            continue
        score = (onset(x) <= 0.15, envelope(x, 100).max())
        if best is None or score > best[0]:
            best = (score, x, path.name)
    return (best[1], best[2]) if best else (None, None)


def tidy(x, kind):
    """Trim silence (keeping 5 ms before the onset), level by kind, fade the ends; peaks over -1 dBFS rounded off."""
    env = envelope(x, 10)
    loud = np.nonzero(env > max(env.max() * 0.015, 1e-5))[0]
    x = x[max(0, loud[0] - 220): min(len(x), loud[-1] + 2205)].copy()
    target = 10 ** (LEVEL[kind] / 20)
    x = x * target / max(envelope(x, 100).max(), 1e-9)
    ceiling = 10 ** (-1 / 20)
    if np.abs(x).max() > ceiling:
        x = ceiling * np.tanh(x / ceiling)
    fade_in = min(110, len(x) // 4)
    x[:fade_in] *= np.linspace(0, 1, fade_in)
    fade = min(int(0.08 * RATE), len(x) // 3)
    x[-fade:] *= np.linspace(1, 0, fade) ** 2
    return x


# ------------------------------------------------------------------ made here, when there is no take

def t_axis(secs):
    return np.arange(int(secs * RATE)) / RATE


def band(x, lo, hi):
    return sosfilt(butter(2, [lo, hi], "bandpass", fs=RATE, output="sos"), x)


def ding(freq, secs=0.45, decay=9.0, seed=0):
    """A struck coin: a few inharmonic partials of a small metal disc, a click of noise on the strike."""
    rng = np.random.default_rng(seed)
    t = t_axis(secs)
    x = np.zeros_like(t)
    for ratio, amp, dk in ((1.0, 1.0, 1.0), (2.32, 0.55, 1.3), (3.61, 0.35, 1.7), (5.12, 0.22, 2.2), (6.9, 0.12, 2.8)):
        x += amp * np.sin(2 * np.pi * freq * ratio * t + rng.uniform(0, 6.28)) * np.exp(-decay * dk * t)
    click = band(rng.standard_normal(len(t)), 3000, 12000) * np.exp(-t * 400) * 0.6
    return x + click


def place(dst, src, at, gain=1.0):
    i = int(at * RATE)
    n = min(len(src), len(dst) - i)
    if n > 0:
        dst[i:i + n] += src[:n] * gain


def synth(name):
    rng = np.random.default_rng(6)
    if name == "coin":
        x = np.zeros(int(0.5 * RATE))
        place(x, ding(2350, 0.45, 9, 1), 0.0)
        place(x, ding(3520, 0.35, 12, 2), 0.045, 0.6)  # the bright second note of a coin pick-up
        return x
    if name == "coin_burst":
        x = np.zeros(int(1.5 * RATE))
        for k in range(22):
            at = (k / 22) ** 1.6 * 0.9 + rng.uniform(0, 0.05)
            place(x, ding(rng.uniform(1900, 4200), 0.4, rng.uniform(8, 14), k), at, rng.uniform(0.25, 0.7) * (1 - k / 30))
        return x
    if name == "coin_jackpot":
        x = np.zeros(int(2.5 * RATE))
        t = t_axis(0.12)
        place(x, band(rng.standard_normal(len(t)), 800, 5000) * np.exp(-t * 30) * 0.8, 0.0)  # the drawer's clack
        for f, at in ((1568, 0.08), (2093, 0.16)):  # cha-ching: two bright bell notes
            tb = t_axis(1.2)
            bell = sum(a * np.sin(2 * np.pi * f * r * tb) * np.exp(-tb * d) for r, a, d in ((1, 1, 3), (2.0, 0.5, 4), (3.0, 0.25, 6)))
            place(x, bell, at, 0.7)
        for k in range(40):
            at = 0.3 + (k / 40) ** 1.3 * 1.6 + rng.uniform(0, 0.04)
            place(x, ding(rng.uniform(1700, 4400), 0.4, rng.uniform(8, 15), 100 + k), at, rng.uniform(0.2, 0.55))
        return x
    if name == "gate_pass":
        secs = 1.4
        t = t_axis(secs)
        whoosh = band(rng.standard_normal(len(t)), 400, 3500) * np.sin(np.pi * np.clip(t / 0.9, 0, 1)) ** 2 * 0.7
        rise = np.sin(2 * np.pi * np.cumsum(500 + 900 * np.clip(t / 0.8, 0, 1) ** 2) / RATE) * np.exp(-np.clip(t - 0.5, 0, None) * 4) * 0.35
        x = whoosh + rise
        for k, f in enumerate((1318, 1661, 1976, 2637)):  # the chime: E major, up
            place(x, ding(f, 0.8, 4, 50 + k) * 0.5, 0.35 + k * 0.09)
        return x
    if name == "gate_bump":
        secs = 0.7
        t = t_axis(secs)
        thud = np.sin(2 * np.pi * np.cumsum(110 * np.exp(-t * 6) + 55) / RATE) * np.exp(-t * 9)
        buzz = np.sign(np.sin(2 * np.pi * 98 * t)) * (0.5 + 0.5 * np.sin(2 * np.pi * 18 * t)) * np.exp(-t * 7) * 0.25
        zap = band(rng.standard_normal(len(t)), 1500, 6000) * np.exp(-t * 40) * 0.4
        return thud + band(buzz, 80, 2500) + zap
    if name == "gate_break":
        x = np.zeros(int(1.9 * RATE))
        t = t_axis(0.25)
        place(x, band(rng.standard_normal(len(t)), 600, 9000) * np.exp(-t * 18), 0.0)  # the crack
        for k in range(36):  # the blocks landing and clattering
            at = 0.12 + (k / 36) ** 0.8 * 1.1 + rng.uniform(0, 0.05)
            place(x, ding(rng.uniform(700, 2600), 0.25, rng.uniform(16, 26), 200 + k), at, rng.uniform(0.2, 0.5))
        for k, f in enumerate((1047, 1319, 1568, 2093)):  # the chime: C major, up
            place(x, ding(f, 0.9, 4, 300 + k) * 0.45, 0.2 + k * 0.08)
        return x
    if name == "enchant":
        x = np.zeros(int(1.3 * RATE))
        place(x, ding(660, 0.9, 5, 400), 0.0)  # the anvil's strike, low and ringing
        place(x, ding(1320, 0.7, 6, 401) * 0.6, 0.0)
        t = t_axis(0.8)
        shimmer = band(rng.standard_normal(len(t)), 4000, 11000) * np.sin(np.pi * np.clip(t / 0.8, 0, 1)) * 0.25
        place(x, shimmer, 0.15)
        for k, f in enumerate((1568, 1976, 2349, 3136)):  # the rise: G major, up
            place(x, ding(f, 0.6, 6, 410 + k) * 0.4, 0.18 + k * 0.07)
        return x
    if name == "enchant_look":
        x = np.zeros(int(2.3 * RATE))
        t = t_axis(1.0)
        swell = sum(np.sin(2 * np.pi * f * np.cumsum(1 + 0.4 * t) / RATE) for f in (392, 494, 587)) * np.clip(t / 0.9, 0, 1) ** 2 * 0.2
        place(x, swell, 0.0)
        for k, f in enumerate((1047, 1319, 1568, 2093, 2637, 3136)):  # the burst of chimes
            place(x, ding(f, 1.2, 3, 420 + k) * 0.5, 0.9 + k * 0.05)
        return x
    if name == "essence":
        x = np.zeros(int(0.4 * RATE))
        place(x, ding(3136, 0.3, 14, 430), 0.0)
        place(x, ding(4186, 0.25, 16, 431) * 0.5, 0.04)
        return x
    raise KeyError(name)


# ------------------------------------------------------------------ the sheet

def sheet(force_synth=False):
    silence = np.zeros(int(GAP * RATE))
    clips, regions, at, made = [silence], {}, len(silence), {}
    for name, (_, _, kind) in SFX6.items():
        raw, take = (None, None) if force_synth else pick(name)
        if raw is None:
            raw, take = synth(name), "made here"
        elif name in LAYER:  # the made-here coin under the take, struck with it
            under = synth(name)
            under = under / max(envelope(under, 100).max(), 1e-9) * envelope(raw, 100).max() * LAYER[name]
            mixed = np.zeros(max(len(raw), int(onset(raw) * RATE) + len(under)))
            mixed[:len(raw)] += raw
            place(mixed, under, onset(raw))
            raw, take = mixed, take + " + made here"
        data = tidy(raw, kind)
        made[name] = take
        regions[name] = [round(at / RATE, 6), round((at + len(data)) / RATE, 6)]
        clips += [data, silence]
        at += len(data) + len(silence)
        print(f"{name:14s} {regions[name][0]:8.3f} - {regions[name][1]:8.3f}  ({len(data) / RATE:.2f} s, {kind}, {take})")
    out = np.concatenate(clips)
    pcm = (np.clip(out, -1, 1) * 32767).astype("<i2")
    with wave.open("sfx_sheet6.wav", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    Path("sheet6.json").write_text(json.dumps({"length": round(len(out) / RATE, 6), "regions": regions, "takes": made}, indent=1), encoding="utf-8")
    print(f"sfx_sheet6.wav: {len(out) / RATE:.1f} s, {len(regions)} sounds")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    redo = set(sys.argv[sys.argv.index("--redo") + 1].split(",")) if "--redo" in sys.argv else set()
    if cmd == "gen":
        gen(redo)
    elif cmd == "sheet":
        sheet("--synth" in sys.argv)
    else:
        print(__doc__)
