"""Spellsmith's fourth sound sheet (2026-12-12): heavier, cinematic spell sounds and the tier layers
(wiki/concepts/audio.md, wiki/concepts/spell-tiers.md).

Each element's cast, impact and burst is made again, as magic mixed with real physics: a generated sound (ElevenLabs
sound effects v3 on fal.ai) for the element's character, with layers made here in numpy under it for the weight: a
click on the transient, a sub thump or sub drop whose pitch falls (saturated, so phone and laptop speakers, which
cannot play the sub itself, still hear its harmonics), a blast of air pressure (a Friedlander wave) and a short
decaying tail. The tier layers (booms, a quake, falling debris, cracking ground, rising slabs, the ultimate's invoke,
the suck before an impact, the camera's swoosh, the ring in the ears) are element-free and play over the element's
sounds by tier. The sheet's names that the first and third sheets also have (cast_Fire, burst_Earth, nova) take their
place: the game looks in this sheet first.

Run from the git-ignored working folder assets/audio/ (FAL_KEY must be set in the environment):

    cd assets/audio
    python ../../tools/audio/make_impact_audio.py gen            # generate every missing take into sfx/raw4/
    python ../../tools/audio/make_impact_audio.py gen --redo burst_Fire,quake
    python ../../tools/audio/make_impact_audio.py sheet          # pick takes, mix, level, pack sfx_sheet4.wav + sheet4.json
    python ../../tools/audio/upload_audio.py <studio id> <creator user id> sfx_sheet4.wav
    python ../../tools/audio/build_audio_module.py

Levels are set by kind, not all alike as on the first three sheets: a cast sits about 5 dB under an impact, an impact
under a burst, and a tier 5 boom loudest of all, so the payoff is louder than the wind-up.

Model: https://fal.ai/models/elevenlabs/sound-effects/v3 (chosen on 2026-12-12 over sonilo v1.1 and Mirelo SFX 2.0 in a
two-prompt trial: its impacts peak in the first 0.15 s and decay, where sonilo's swelled in late).
"""
import json
import sys
import wave
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "ui_art"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from fal import download, run  # noqa: E402

MODEL = "elevenlabs/sound-effects/v3"
STYLE = "cinematic fantasy action game sound effect, weighty, powerful and punchy, one-shot, no music, no voice"
RATE = 44100
GAP = 0.3
RAW = Path("sfx/raw4")
TAKES = 2  # takes of each sound; the sheet uses the one that hits hardest and soonest (pick())

# name: (seconds asked for, prompt, kind). kind sets the physics mixed in and the level:
#   cast    a click and a small sub kick
#   impact  a click and a sub thump
#   burst   a click, a sub drop, an air blast and a tail
#   boom    a big sub drop and a long tail
#   layer   as generated
SFX4 = {
    # the ten elements: cast, impact (a bolt hitting), burst (an area spell landing)
    "cast_Fire": (1.0, "a powerful fire spell launched from a magic wand: a sharp ignition snap and a deep roaring whoosh of flame surging forward", "cast"),
    "impact_Fire": (1.2, "a fireball smashing into a creature: a hard punchy thud, a crackling burst of flame and sizzling embers", "impact"),
    "burst_Fire": (2.5, "a magic fireball exploding on the ground: a sharp crack, a deep heavy boom, a roaring blast of flame, then dirt and embers raining down", "burst"),
    "cast_Frost": (1.0, "an ice spell launched from a magic wand: a crisp crystalline snap and a cold rushing whoosh of freezing wind", "cast"),
    "impact_Frost": (1.2, "an ice bolt shattering against a creature: a hard glassy crunch, ice splintering and shards tinkling down", "impact"),
    "burst_Frost": (2.5, "a magic frost explosion on the ground: a sharp icy crack, a deep cold boom, ice shattering into shards and a freezing gust", "burst"),
    "cast_Lightning": (1.0, "a lightning spell fired from a magic wand: a violent electric crackle and a bright snapping zap", "cast"),
    "impact_Lightning": (1.2, "a lightning bolt striking a creature: a violent electric snap, a sharp crack of thunder and buzzing sparks", "impact"),
    "burst_Lightning": (2.5, "a lightning bolt striking the ground: a deafening thunder crack, a deep rolling boom and crackling electricity fading", "burst"),
    "cast_Earth": (1.0, "an earth spell hurling a boulder from a magic wand: a deep heavy whoosh and grinding, cracking stone", "cast"),
    "impact_Earth": (1.2, "a heavy magic boulder smashing into a creature: a hard stony crunch with a deep thud, rock shattering and gravel scattering", "impact"),
    "burst_Earth": (2.5, "a magic earthquake slam on the ground: a massive deep boom, rock breaking apart, stones and gravel thrown up and raining down", "burst"),
    "cast_Wind": (1.0, "a wind spell fired from a magic wand: a sharp rushing gust with a whistling whoosh", "cast"),
    "impact_Wind": (1.2, "a blast of wind hitting a creature: a punchy whump of air pressure and a rushing gust", "impact"),
    "burst_Wind": (2.5, "a magic wind blast on the ground: a deep pressure whoomp, a violent gust blowing outward, dust and leaves swept away", "burst"),
    "cast_Water": (1.0, "a water spell launched from a magic wand: a surging wet whoosh with a splashing burst", "cast"),
    "impact_Water": (1.2, "a ball of water smashing into a creature: a heavy wet slap and a big splash", "impact"),
    "burst_Water": (2.5, "a magic water explosion on the ground: a deep heavy boom, a huge crashing splash and a torrent of water raining down", "burst"),
    "cast_Nature": (1.0, "a nature spell from a magic wand: a woody crack and a rushing rustle of leaves and vines", "cast"),
    "impact_Nature": (1.2, "thorny vines whipping into a creature: a hard woody thwack, wood splintering and leaves rustling", "impact"),
    "burst_Nature": (2.5, "a magic burst of thorny vines from the ground: a deep woody crack, roots tearing up through soil, vines whipping and branches snapping", "burst"),
    "cast_Light": (1.0, "a holy light spell fired from a magic wand: a bright radiant shimmering whoosh with a clear resonant tone", "cast"),
    "impact_Light": (1.2, "a bolt of holy light striking a creature: a bright punchy impact with a ringing radiant shimmer", "impact"),
    "burst_Light": (2.5, "a magic explosion of holy light on the ground: a deep radiant boom and a bright resonant bell-like ring that shimmers away", "burst"),
    "cast_Shadow": (1.0, "a dark shadow spell fired from a magic wand: a low ominous whoosh with a hollow hiss", "cast"),
    "impact_Shadow": (1.2, "a bolt of dark shadow magic striking a creature: a deep muffled thump with a dark distorted hiss", "impact"),
    "burst_Shadow": (2.5, "a magic shadow explosion on the ground: a deep hollow boom, a dark rushing implosion and a ghostly echoing rumble", "burst"),
    "cast_Arcane": (1.0, "an arcane spell fired from a magic wand: a sharp magical surge with a shimmering zing", "cast"),
    "impact_Arcane": (1.2, "an arcane bolt striking a creature: a punchy magical impact with a crystalline zap and shimmer", "impact"),
    "burst_Arcane": (2.5, "a magic arcane explosion on the ground: a deep shimmering boom, a burst of crackling magical energy and a ringing tail", "burst"),
    # the behaviors' own sounds, heavier (their loops, beam_loop, orb and rain, stay on the third sheet)
    "nova": (1.6, "a magic shockwave ring bursting outward from the caster: a deep punchy whoomp and a powerful rush of air sweeping outward", "burst"),
    "wave": (1.8, "a magic wall of force rolling forward: a deep rumbling surge that crashes past and rolls away into the distance", "layer"),
    "barrage": (1.0, "a volley of magic bolts fired at once: several sharp rapid whooshes fanning out together with a punchy launch", "cast"),
    "beam_charge": (0.8, "a powerful magic beam charging up: a quick rising whine of gathering energy swelling brighter, building tension", "layer"),
    "meteor_fall": (1.3, "a magic meteor plunging from the sky: a rising roaring whistle that rushes in louder and lower, stopping right before the impact", "layer"),
    # the tier layers, whatever the element
    "heavy_boom": (2.5, "a heavy cinematic explosion boom: a deep powerful thud with a sub-bass drop and a rolling rumble tail", "boom"),
    "quake": (3.5, "a colossal earth-shattering magic impact: a massive deep boom, the ground fracturing, a long heavy rumble of rock and earth", "boom"),
    "debris": (2.5, "rocks, stones and gravel thrown into the air raining down onto the ground and settling, heavy and gritty", "layer"),
    "ground_crack": (1.5, "the ground splitting open: deep stony cracking and crunching, rock fissures tearing apart", "layer"),
    "rock_rise": (1.0, "heavy stone slabs bursting up out of the ground: a fast grinding crunch of breaking rock", "layer"),
    "invoke": (1.0, "an ultimate spell being gathered: deep magical energy rising in a fast swelling surge with a low drone and shimmering sparks, building tension", "layer"),
    "suck": (0.6, "air sucked violently inward into a vacuum just before a huge explosion: a fast reversed whoosh rising sharply and cutting off", "layer"),
    "cine_whoosh": (0.7, "a fast cinematic swoosh as the camera swings past, airy and powerful", "layer"),
    "shock_wave": (1.3, "an outward blast wave: a powerful whoosh of air and dust rushing outward after an explosion", "layer"),
    "cast_heavy": (1.0, "a deep powerful magical launch: a low heavy whoomp and a surge of raw energy", "cast"),
}
SYNTH = ("ring", "sub_thump", "sub_drop")  # made here alone, no generated part

# loudest 100 ms RMS each kind is levelled to, in dBFS (peaks always under -1)
LEVEL = {"cast": -17, "impact": -14, "burst": -12, "boom": -11, "layer": -14, "ring": -24, "sub_thump": -13, "sub_drop": -12}


# ------------------------------------------------------------------ generation

def gen(redo=()):
    RAW.mkdir(parents=True, exist_ok=True)
    jobs = []
    for name, (secs, prompt, _) in SFX4.items():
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

    with ThreadPoolExecutor(6) as ex:
        list(ex.map(go, jobs))


# ------------------------------------------------------------------ physics, made here

def t_axis(secs):
    return np.arange(int(secs * RATE)) / RATE


def lowpass(x, hz, order=4):
    return sosfilt(butter(order, hz, "low", fs=RATE, output="sos"), x)


def highpass(x, hz, order=2):
    return sosfilt(butter(order, hz, "high", fs=RATE, output="sos"), x)


def bandpass(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, hi], "band", fs=RATE, output="sos"), x)


def sweep(f0, f1, fall, secs, decay):
    """A sine whose pitch falls from f0 to f1 (time constant `fall`) under an exponential decay: a kick drum's body."""
    t = t_axis(secs)
    freq = f1 + (f0 - f1) * np.exp(-t / fall)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    env = np.exp(-t / decay) * np.minimum(1, t / 0.003)
    return np.sin(phase) * env


def saturate(x, drive):
    """tanh drive: the sub's harmonics, so small speakers hear a low note they cannot play."""
    return np.tanh(x * drive) / np.tanh(drive)


def sub_thump(secs=0.5):
    body = sweep(125, 48, 0.035, secs, 0.16)
    harmonics = bandpass(saturate(body, 4.0), 140, 420)  # what a laptop or phone hears of it
    return highpass(body * 0.6 + harmonics * 0.9, 25)


def sub_drop(secs=1.6):
    body = sweep(95, 33, 0.09, secs, 0.45)
    harmonics = bandpass(saturate(body, 4.5), 120, 380)
    return highpass(body * 0.6 + harmonics * 0.8, 22)


def click(secs=0.03, seed=1):
    rng = np.random.default_rng(seed)
    t = t_axis(secs)
    return bandpass(rng.standard_normal(len(t)), 1800, 7000) * np.exp(-t / 0.004)


def air_blast(secs=0.5, tstar=0.03, seed=2):
    """A Friedlander wave (P = e^(-t/t*) (1 - t/t*)): the push of air and the suck after it, made audible with noise."""
    rng = np.random.default_rng(seed)
    t = t_axis(secs)
    p = np.exp(-t / tstar) * (1 - t / tstar)
    rumble = lowpass(rng.standard_normal(len(t)), 220) * np.exp(-t / 0.12)
    return lowpass(p, 160) * 0.8 + rumble * 0.25


def tail(x, secs, rt60, seed=3, wet=0.25):
    """A short decaying-noise reverb (Moorer): the space the blast rings out in."""
    rng = np.random.default_rng(seed)
    t = t_axis(secs)
    ir = rng.standard_normal(len(t)) * np.exp(-6.91 * t / rt60)
    ir = lowpass(ir, 3500)
    ir /= np.sqrt((ir ** 2).sum())
    wetx = fftconvolve(x, ir)[: len(x) + len(t)]
    out = np.zeros(len(wetx))
    out[: len(x)] += x
    return out + wetx * wet


def ring(secs=1.8):
    """The ring in the ears after a tier 5 impact: two close high tones beating slowly, fading in and out."""
    t = t_axis(secs)
    tone = np.sin(2 * np.pi * 3800 * t) + 0.6 * np.sin(2 * np.pi * 3807 * t)
    env = np.minimum(1, t / 0.08) * np.exp(-t / 0.7)
    return tone * env


# ------------------------------------------------------------------ choosing a take, mixing, levelling

def read(path):
    x, sr = sf.read(str(path), always_2d=True)
    x = x.mean(axis=1).astype(np.float64)
    if sr != RATE:
        t = np.arange(int(len(x) * RATE / sr)) * sr / RATE
        x = np.interp(t, np.arange(len(x)), x)
    return x - x.mean()


def envelope(x, ms=10):
    n = max(1, int(RATE * ms / 1000))
    return np.sqrt(np.convolve(x ** 2, np.ones(n) / n, mode="same"))


def onset(x):
    env = envelope(x, 5)
    return int(np.argmax(env > env.max() * 0.3))


def score(x, kind):
    """How well a take serves as an impact: it should peak soon after it starts and stand out from its own tail."""
    env = envelope(x)
    peak = env.argmax() / RATE
    crest = 20 * np.log10(np.abs(x).max() / (np.sqrt((x ** 2).mean()) + 1e-9))
    if kind in ("layer",):
        return crest  # risers and beds peak where they like
    return crest - 12 * max(0.0, peak - 0.18)


def pick(name, kind):
    takes = sorted(RAW.glob(f"{name}_*.mp3"))
    if not takes:
        raise FileNotFoundError(f"no takes of {name} in {RAW}")
    scored = [(score(read(p), kind), p) for p in takes]
    best = max(scored)[1]
    return read(best), best.name


def place(dst, src, at, gain):
    end = min(len(dst), at + len(src))
    if end > at:
        dst[at:end] += src[: end - at] * gain


def mix(x, kind):
    """Lays the physics under a generated sound, from its transient."""
    if kind == "layer":
        return x
    on = onset(x)
    out = np.concatenate([x, np.zeros(int(RATE * 1.0))])
    peak = np.abs(x).max()
    if kind == "cast":
        place(out, click(0.02, 4), on, peak * 0.35)
        place(out, sweep(110, 55, 0.03, 0.25, 0.07), on, peak * 0.35)
    elif kind == "impact":
        place(out, click(0.03, 5), on, peak * 0.5)
        place(out, sub_thump(0.5), on, peak * 0.45)
    elif kind == "burst":
        place(out, click(0.03, 6), on, peak * 0.55)
        place(out, sub_drop(1.4), on, peak * 0.5)
        place(out, air_blast(0.5, 0.03, 7), on, peak * 0.45)
        out = tail(out, 1.2, 1.0, 8, 0.18)
    elif kind == "boom":
        place(out, sub_drop(2.2), on, peak * 0.6)
        place(out, air_blast(0.7, 0.05, 9), on, peak * 0.4)
        out = tail(out, 2.0, 1.8, 10, 0.22)
    return out


def loudness(x):
    """The loudest 100 ms, measured above 120 Hz: what small speakers play, so a strong sub cannot spend a sound's
    level on what a laptop never sounds."""
    return envelope(highpass(x, 120, 2), 100).max()


def tidy(x, name, kind):
    """Trim silence (keeping 5 ms before the onset), level by kind, fade the ends. Peaks over -1 dBFS are rounded off
    (tanh) rather than turning the whole sound down."""
    env = envelope(x, 10)
    loud = np.nonzero(env > max(env.max() * 0.015, 1e-5))[0]
    x = x[max(0, loud[0] - 220): min(len(x), loud[-1] + 2205)]
    target = 10 ** (LEVEL[kind] / 20)
    x = x * target / max(loudness(x), 1e-9)
    ceiling = 10 ** (-1 / 20)
    if np.abs(x).max() > ceiling:
        x = ceiling * np.tanh(x / ceiling)
    fade_in = min(110, len(x) // 4)
    x[:fade_in] *= np.linspace(0, 1, fade_in)
    fade = min(int(0.12 * RATE), len(x) // 3)
    x[-fade:] *= np.linspace(1, 0, fade) ** 2
    return x


def sheet():
    silence = np.zeros(int(GAP * RATE))
    clips, regions, at, picked = [silence], {}, len(silence), {}
    names = list(SFX4) + list(SYNTH)
    for name in names:
        if name in SFX4:
            kind = SFX4[name][2]
            raw, take = pick(name, kind)
            picked[name] = take
            data = tidy(mix(raw, kind), name, kind)
        else:
            kind = name
            data = tidy({"ring": ring, "sub_thump": sub_thump, "sub_drop": sub_drop}[name](), name, kind)
        regions[name] = [round(at / RATE, 6), round((at + len(data)) / RATE, 6)]
        clips += [data, silence]
        at += len(data) + len(silence)
        print(f"{name:18s} {regions[name][0]:8.3f} - {regions[name][1]:8.3f}  ({len(data) / RATE:.2f} s, {kind}{', ' + picked[name] if name in picked else ''})")
    out = np.concatenate(clips)
    pcm = (np.clip(out, -1, 1) * 32767).astype("<i2")
    with wave.open("sfx_sheet4.wav", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    Path("sheet4.json").write_text(json.dumps({"length": round(len(out) / RATE, 6), "regions": regions, "takes": picked}, indent=1), encoding="utf-8")
    print(f"sfx_sheet4.wav: {len(out) / RATE:.1f} s, {len(regions)} sounds")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    redo = set(sys.argv[sys.argv.index("--redo") + 1].split(",")) if "--redo" in sys.argv else set()
    if cmd == "gen":
        gen(redo)
    elif cmd == "sheet":
        sheet()
    else:
        print(__doc__)
