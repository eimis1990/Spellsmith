"""Spellsmith's fifth sound sheet (2026-12-14): the ten mythic spells' signature sounds and the stun
(wiki/concepts/audio.md, wiki/entities/ready-spells.md).

A ready spell's cue (sig_<spell id>) plays at its caster when its cast is sent. A mythic spell is invoked first, so
that is Config.UltimateInvoke (0.75 s) before the spell itself; a Beam then charges and a Meteor falls for its delay.
Each cue is therefore a wind-up and a payoff, and the payoff is its loudest part, not its start.

`sheet` makes each sound one of two ways:

    generated   from its takes in sfx/raw5/ (`gen`: ElevenLabs sound effects v3 on fal.ai, two takes of each, as the
                fourth sheet's). The take kept is the one whose loudest part is where the prompt puts it (WHERE), and
                make_impact_audio's physics goes under its payoff, where its level jumps most, not under its first
                sound.
    mixed       when it has no takes: layers of the clips the older sheets were made from (sfx/raw/*.wav and
                sfx/raw4/*.mp3), re-pitched, reversed, swelled and echoed (MIX5), with the same physics under the
                payoff. A mix puts its payoff where the spell's own is: at the invoke's end, or after the charge or
                the delay that follows it.

On 2026-12-14 fal.ai refused the first call ("User is locked. Reason: Exhausted balance"), so the sheet uploaded that
day is the eleven mixes. Nobody has listened to them: they were shaped from envelopes and spectrograms.

Run from the git-ignored working folder assets/audio/ (FAL_KEY must be set in the environment for `gen`):

    cd assets/audio
    python ../../tools/audio/make_sheet5.py gen            # generate every missing take into sfx/raw5/
    python ../../tools/audio/make_sheet5.py gen --redo stun,sig_Tsunami
    python ../../tools/audio/make_sheet5.py sheet          # takes where a sound has them, its mix where it has none
    python ../../tools/audio/make_sheet5.py sheet --mix    # the mixes alone, whatever sfx/raw5/ holds
    python ../../tools/audio/upload_audio.py <studio id> <creator user id> sfx_sheet5.wav
    python ../../tools/audio/build_audio_module.py

Built again on the same machine, the mixes are the same file byte for byte. A sheet with other sounds in it (takes
generated since, a changed recipe) is a new sheet: delete its entry in uploaded.json, upload it and write the module
again, or the module's regions are not the uploaded sheet's.

Levels are the fourth sheet's, by kind (make_impact_audio's LEVEL). sheet5.json also records what each sound was made
from (takes: a take's file, or "mix") and where its payoff is, in seconds from its start (hits).
"""
import json
import sys
import wave
from fractions import Fraction
from pathlib import Path

import numpy as np
from scipy.signal import resample_poly

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_impact_audio as m4  # noqa: E402  (the generator, the physics, the levels by kind)

RATE, GAP = m4.RATE, m4.GAP
RAW = Path("sfx/raw5")
CLIPS = {".wav": Path("sfx/raw"), ".mp3": Path("sfx/raw4")}  # the older sheets' sources, told apart by file type
INVOKE = 0.75  # Config.UltimateInvoke: a mythic spell is cast this long after its cue starts

# name: (seconds asked for, prompt, kind), as make_impact_audio's SFX4; kind sets the physics under the payoff and the
# level. Two are not the kinds first planned:
#   sig_GlacialLance  an impact, not a cast: its payoff is the lance's one strike, the spell's whole damage. A cast's
#                     level (-17, 3 dB under the older signature cues) and small kick would undersell it, and a
#                     burst's sub drop, air blast and tail would make an explosion of a whip-crack.
#   sig_Singularity   a layer, not a boom: a drone that swells has no hit to lay a sub drop under, and held for
#                     seconds at a layer's -14 it is already as loud as a boom that touches -11 for a moment.
SFX5 = {
    "sig_DragonsBreath": (2.6, "a dragon breathing fire: a deep monstrous inhale, then a long roaring torrent of flame blasting forward", "burst"),
    "sig_GlacialLance": (1.7, "a giant ice lance being fired: a quick rising crystalline charge, then a sharp cracking whip-shot of ice that echoes away into the distance", "impact"),
    "sig_ThunderCage": (1.9, "a cage of lightning slamming shut: rapid electric crackles gathering, then one massive thunderclap with a metallic clang", "burst"),
    "sig_Worldbreaker": (2.4, "the ground splitting open: a deep rumbling crack racing away, heavy stone bursting upward in a chain of crunches", "boom"),
    "sig_TempestAscendant": (2.4, "a colossal tornado erupting: a howling wind rising fast into a roaring whirlwind blast", "burst"),
    "sig_Tsunami": (2.6, "a giant tidal wave: deep water drawing back, then a towering wave crashing down with a huge roaring splash", "boom"),
    "sig_BriarheartEruption": (2.0, "giant thorn vines bursting out of the earth: woody creaking and cracking roots tearing upward, leaves rustling, a heavy thud", "burst"),
    "sig_AstralBarrage": (2.0, "a volley of magic star comets: nine bright shimmering whooshes launched in quick succession with sparkling chimes", "cast"),
    "sig_Singularity": (2.8, "a black hole opening: a deep sucking drone pulling inward, low and ominous, swelling stronger", "layer"),
    "sig_HeavensVerdict": (2.8, "a heavenly judgement: a rising bright harmonic shimmer swelling, then a colossal beam of light striking the ground with a deep boom", "boom"),
    "stun": (0.7, "a magic stun landing on a wizard: a sharp electric snap followed by a brief ringing daze", "impact"),
}

# Where in a sound its prompt puts its payoff, as two fractions of its length: the stretch a take's loudest 100 ms
# must be in to be kept (pick) and the stretch its payoff is looked for in (strike). A mix's payoff is at MIX5's
# seconds; these say whether it is where it should be.
WHERE = {
    "sig_DragonsBreath": (0.15, 0.85),       # the torrent, after the inhale
    "sig_GlacialLance": (0.15, 0.8),         # the shot, after the charge and before its echoes
    "sig_ThunderCage": (0.25, 0.85),         # the thunderclap, after the crackles have gathered
    "sig_Worldbreaker": (0.0, 0.6),          # the ground splitting, before the crunches race away
    "sig_TempestAscendant": (0.15, 0.85),    # the blast, after the wind has risen
    "sig_Tsunami": (0.15, 0.85),             # the crash, after the water has drawn back
    "sig_BriarheartEruption": (0.2, 0.9),    # the thud, after the roots have torn upward
    "sig_AstralBarrage": (0.0, 0.75),        # the volley
    "sig_Singularity": (0.4, 1.0),           # it swells stronger: its end
    "sig_HeavensVerdict": (0.3, 0.9),        # the strike, after the shimmer has swelled
    "stun": (0.0, 0.35),                     # the snap, before the ring
}


def L(source, at, speed, gain, length=None, **how):
    """One layer of a mix: a source (clip()), when it enters in seconds, its playback speed (a pair glides from the
    first to the second), its gain, the most seconds of it to keep, and how it is laid (lay()'s other arguments)."""
    return source, at, speed, gain, length, how


# name: (the payoff's time in seconds, the layers). The wind-up runs through the invoke; a payoff after it is the
# spell's own moment, with its numbers from SpellDefinitions/Spells.luau as they were on 2026-12-14.
MIX5 = {
    "sig_DragonsBreath": (INVOKE + 0.5, [  # a Beam: it fires when its 0.5 s charge ends
        # the inhale: air sucked in, slowed an octave, over a growl of flame and a low whoomp played backwards
        L("suck_1.mp3", 1.24, 0.52, 0.4, end=True, fade=(0.25, 0.02)),
        L("cast_heavy_1.mp3", 1.24, 0.6, 0.5, rev=True, end=True, fade=(0.15, 0.02)),
        L("vortex_Fire.wav", 0, 0.6, 0.4, 1.24, skip=0.5, lp=500, swell=(0.4, 1.5), fade=(0.03, 0.03)),
        # the torrent: a fireball's blast to light it, then the roar, long and falling away
        L("burst_Fire_2.mp3", 1.25, 0.85, 1.0, 1.7, hit=True, fade=(0.005, 0.6)),
        L("cast_Fire_1.mp3", 1.25, 0.6, 0.6, 1.5),
        L("vortex_Fire.wav", 1.26, 0.85, 1.0, 2.1, skip=0.4, fade=(0.06, 1.0)),
        L("vortex_Fire.wav", 1.26, 1.45, 0.22, 1.7, skip=0.4, hp=1200, fade=(0.06, 0.9)),
    ]),
    "sig_GlacialLance": (INVOKE + 0.6, [  # a Beam of one strike: it fires when its 0.6 s charge ends
        # the charge: an icy whirl, a shatter and a frost chime played backwards, their pieces gathering, then the
        # rising whine of a beam's charge without its hum
        L("vortex_Frost.wav", 0, 1.3, 0.4, 1.33, skip=0.3, hp=400, swell=(0.6, 1.5), fade=(0.008, 0.02)),
        L("shatter.wav", 1.34, 0.9, 0.5, rev=True, end=True, fade=(0.1, 0.01)),
        L("cast_Frost.wav", 1.34, 0.8, 0.7, rev=True, end=True, fade=(0.2, 0.01)),
        L("beam_charge.wav", 1.345, 1.2, 0.9, end=True, hp=1500, fade=(0.1, 0.008)),
        # the shot: a glassy crack, a lower crunch under it and a frost burst's body; the crack echoes away
        L("impact_Frost_2.mp3", 1.35, 1.0, 1.0, 0.5, hit=True, echo=(0.17, 0.42, 4), tail=(1.2, 0.3)),
        L("impact_Frost_1.mp3", 1.35, 0.72, 0.7, 1.0, hit=True, echo=(0.17, 0.42, 4)),
        L("burst_Frost_1.mp3", 1.35, 1.1, 0.6, 1.1, hit=True, fade=(0.005, 0.5)),
        L("cast_Frost_1.mp3", 1.35, 1.35, 0.5, 0.5),
    ]),
    "sig_ThunderCage": (INVOKE + 0.55, [  # a Meteor: it lands after its 0.55 s delay
        # the crackles gathering: a storm's hiss rising, and seven snaps that come faster, higher and louder
        L("vortex_Lightning.wav", 0, 1.0, 0.45, 1.28, skip=0.5, swell=(0.4, 1.6), fade=(0.008, 0.02)),
        *[L(f"impact_Lightning_{1 + i % 2}.mp3", t, 1 + 0.08 * i, 0.3 + 0.07 * i, 0.16 - 0.012 * i, fade=(0.002, 0.05))
          for i, t in enumerate((0.06, 0.36, 0.62, 0.84, 1.01, 1.13, 1.21))],
        # the cage shut: two thunder cracks as one, a boom under them and struck iron
        L("burst_Lightning_2.mp3", 1.30, 0.9, 1.0, 1.3, hit=True, fade=(0.005, 0.6)),
        L("burst_Lightning_1.mp3", 1.30, 1.1, 0.7, 1.0, hit=True, fade=(0.005, 0.5)),
        L("heavy_boom_1.mp3", 1.30, 0.9, 0.5, 1.2, hit=True),
        L("clang", 1.30, 1.0, 0.5, 1.2),
    ]),
    "sig_Worldbreaker": (INVOKE, [  # a Wave: it starts as the invoke ends and runs 110 studs in 1.4 s
        # the ground straining, then the quake's own boom as it splits
        L("slam.wav", 0, 0.7, 0.45, 0.75, skip=0.2, swell=(0.6, 1.2), fade=(0.005, 0.05)),
        L("quake_2.mp3", 0.75, 0.85, 0.85, 2.8, hit=True, fade=(0.03, 0.8)),  # its rumble swells for 0.75 s first
        L("ground_crack_2.mp3", 0.75, 0.85, 1.0, 1.5, fade=(0.003, 0.5)),
        L("ground_crack_1.mp3", 0.78, 0.7, 0.6, 1.7, fade=(0.003, 0.6)),
        # the chain of crunches racing away: slabs bursting up, each further off, so quieter and duller
        *[L(f"rock_rise_{1 + i % 2}.mp3", 1.0 + 0.24 * i, (0.95, 0.85, 1.0, 0.8, 0.9)[i], 0.5 - 0.07 * i, 0.7, hit=True,
            lp=(None, None, 5000, 3000, 2000)[i]) for i in range(5)],
    ]),
    "sig_TempestAscendant": (INVOKE, [  # a Nova: it erupts as the invoke ends
        # the wind rising fast: a tornado's howl gliding up, a gust played backwards and air rushing in
        L("vortex_Wind.wav", 0, (0.7, 1.3), 0.55, 0.75, skip=0.5, swell=(0.35, 1.8), fade=(0.03, 0.01)),
        L("cast_Wind_1.mp3", 0.745, 0.75, 0.35, 0.74, rev=True, end=True, fade=(0.2, 0.01)),
        L("suck_2.mp3", 0.745, 0.8, 0.3, end=True, fade=(0.1, 0.01)),
        # the blast, and the whirlwind roaring on as it falls away
        L("burst_Wind_2.mp3", 0.75, 0.85, 1.0, 1.8, hit=True),
        L("nova_2.mp3", 0.75, 0.8, 0.8, 1.2, hit=True),
        L("shock_wave_1.mp3", 0.78, 0.8, 0.5, 1.1),
        L("vortex_Wind.wav", 0.76, (1.3, 0.85), 0.9, 2.0, skip=0.9, fade=(0.02, 1.4)),
        L("vortex_Wind.wav", 0.76, 1.7, 0.25, 1.5, skip=0.6, hp=1500, fade=(0.02, 1.0)),
    ]),
    "sig_Tsunami": (INVOKE, [  # a Wave: it starts as the invoke ends and rolls for 1.9 s
        # the water drawing back: a splash and a surge played backwards, slowed, over a churning that rises
        L("burst_Water.wav", 0.745, 0.6, 0.4, 0.74, rev=True, end=True, lp=1200, fade=(0.25, 0.01)),
        L("wave_2.mp3", 0.745, 0.7, 0.35, 0.74, rev=True, end=True, fade=(0.2, 0.01)),
        L("vortex_Water.wav", 0, 0.6, 0.3, 0.75, skip=0.3, lp=1500, swell=(0.5, 1.5), fade=(0.03, 0.01)),
        # the crash: two water bursts slowed for their size, a wide splash and a slap, then the wave roaring on
        L("burst_Water_1.mp3", 0.75, 0.8, 1.0, 2.2, hit=True),
        L("burst_Water_2.mp3", 0.75, 0.7, 0.6, 2.2, hit=True),
        L("burst_Water.wav", 0.76, 0.75, 0.85, 1.9, hit=True, fade=(0.005, 0.8)),
        L("impact_Water_1.mp3", 0.75, 0.6, 0.45, 0.9, hit=True),
        L("vortex_Water.wav", 0.8, 0.8, 0.75, 2.1, skip=0.5, fade=(0.15, 1.4)),
        L("wave.wav", 0.8, 0.8, 0.5, 1.7, fade=(0.15, 0.9)),
    ]),
    "sig_BriarheartEruption": (INVOKE + 0.7, [  # a Meteor: it lands after its 0.7 s delay
        # roots creaking and cracking upward: the vine burst that builds for a second before it breaks, leaves and
        # creaks under it, and three woody cracks on the way
        L("burst_Nature_2.mp3", 1.45, 0.95, 1.0, 2.6, hit=True, fade=(0.03, 0.6)),
        L("vortex_Nature.wav", 0, 0.7, 0.4, 1.45, skip=0.3, swell=(0.5, 1.3), fade=(0.008, 0.03)),
        L("cast_Nature_1.mp3", 0.02, 0.6, 0.5, 1.2),
        L("impact_Nature_2.mp3", 0.55, 0.7, 0.4, 0.5, hit=True),
        L("impact_Nature_1.mp3", 0.95, 0.8, 0.45, 0.5, hit=True),
        L("impact_Nature_2.mp3", 1.2, 0.9, 0.5, 0.4, hit=True),
        # the heavy thud as they break the ground, and leaves settling
        L("impact_Earth_1.mp3", 1.45, 0.65, 0.9, 1.2, hit=True),
        L("burst_Nature_1.mp3", 1.45, 0.8, 0.6, 1.3, hit=True),
        L("vortex_Nature.wav", 1.5, 1.0, 0.3, 1.1, skip=1.2, fade=(0.05, 0.9)),
    ]),
    "sig_AstralBarrage": (INVOKE, [  # a Barrage: its nine comets leave from the invoke's end
        # the stars gathering: an arcane whirl's sparkle rising and a whoosh played backwards
        L("vortex_Arcane.wav", 0, 1.15, 0.45, 0.76, skip=0.4, hp=250, swell=(0.35, 1.8), fade=(0.03, 0.03)),
        L("cast_Arcane.wav", 0.745, 0.7, 0.4, 0.74, rev=True, end=True, fade=(0.2, 0.01)),
        # nine whooshes 70 ms apart, as the comets leave (the spell's stagger), each short, higher and a little softer
        # than the last: a surge's shimmer without its thump, a sparkle over it, and one launch of a volley under all
        *[L("cast_Arcane_1.mp3", INVOKE + 0.07 * i, 0.9 + 0.05 * i, 0.9 - 0.03 * i, 0.16, hp=350, fade=(0.003, 0.1))
          for i in range(9)],
        *[L("cast_Arcane.wav", INVOKE + 0.07 * i, 0.8 + 0.05 * i, 0.6 - 0.02 * i, 0.18, skip=0.05, fade=(0.004, 0.12))
          for i in range(9)],
        L("barrage_1.mp3", INVOKE, 1.0, 0.5, 0.5, hp=200),
        # the sparkling chimes they trail
        L("vortex_Light.wav", 0.85, 1.2, 0.3, 1.25, skip=0.4, fade=(0.2, 0.9)),
    ]),
    "sig_Singularity": (INVOKE, [  # a Vortex: the hole opens as the invoke ends and pulls for 3 s
        # it opens: a shadow burst and a rush of air played backwards into the moment, and a sub drop from it
        L("burst_Shadow_2.mp3", 0.75, 0.75, 0.4, 0.75, rev=True, end=True, lp=2500, fade=(0.05, 0.012)),
        L("suck_2.mp3", 0.75, 0.5, 0.2, 0.75, end=True, fade=(0.1, 0.01)),
        L("sub_drop", 0.75, 1.0, 0.3, 1.6),
        # the drone pulling inward: a shadow whirl slowed and sinking, an orb's hum under it and a hollow hiss over
        # it, all swelling, into a boom played backwards that is cut off at its height
        L("vortex_Shadow.wav", 0.75, (0.62, 0.48), 1.0, 2.2, skip=0.3, swell=(0.3, 1.2), fade=(0.04, 0.25)),
        L("orb.wav", 0.6, 0.8, 0.3, 2.35, skip=0.6, swell=(0.3, 1.5), fade=(0.15, 0.25)),
        L("vortex_Shadow.wav", 0.75, (1.1, 0.8), 0.35, 2.2, skip=0.5, hp=900, swell=(0.2, 2.0), fade=(0.04, 0.25)),
        L("heavy_boom_1.mp3", 2.95, 0.6, 0.9, 1.7, rev=True, end=True, fade=(0.5, 0.08)),
    ]),
    "sig_HeavensVerdict": (INVOKE + 1.4, [  # a Meteor: it lands after its 1.4 s delay
        # the shimmer swelling: chimes gliding up most of an octave, a rising whine slowed to a tone, a warm hum
        L("vortex_Light.wav", 0, (0.55, 1.0), 0.7, 2.13, skip=0.3, swell=(0.5, 1.8), fade=(0.02, 0.02)),
        L("beam_charge.wav", 2.135, 0.42, 0.55, end=True, hp=500, fade=(0.3, 0.01)),
        L("learned_rune.wav", 0.35, (0.8, 1.3), 0.3, 1.75, swell=(0.3, 1.5), fade=(0.1, 0.03)),
        # the pillar striking: two light bursts, the deep boom under them, the beam's roar and its ring falling away
        L("burst_Light_2.mp3", 2.15, 0.8, 1.0, 1.5, hit=True),
        L("heavy_boom_2.mp3", 2.15, 0.85, 0.8, 1.6, hit=True),
        L("burst_Light_1.mp3", 2.15, 1.0, 0.6, 1.1, hit=True),
        L("impact_Light_1.mp3", 2.15, 0.7, 0.45, 1.0, hit=True),
        L("beam_loop.wav", 2.15, 1.3, 0.4, 0.9, skip=0.3, fade=(0.01, 0.75)),
        L("vortex_Light.wav", 2.2, 0.8, 0.25, 1.2, skip=1.0, fade=(0.05, 1.0)),
    ]),
    "stun": (0.0, [  # on the wizard it lands on, at once
        # the snap: a lightning hit and a zap, sped up and cut short; then the ring in the ears, lower and brief
        L("impact_Lightning_1.mp3", 0, 1.3, 1.0, 0.25, fade=(0.002, 0.18)),
        L("zap.wav", 0, 1.5, 0.45, 0.2, fade=(0.002, 0.15)),
        L("ring", 0.03, 0.75, 0.55, 0.68, fade=(0.005, 0.2)),
    ]),
}


# ------------------------------------------------------------------ generation

def gen(redo=()):
    """make_impact_audio's generator, over this sheet's table and into its folder."""
    m4.RAW, m4.SFX4 = RAW, SFX5
    m4.gen(redo)


# ------------------------------------------------------------------ where a sound's payoff is

def span(x):
    """The first and last sample of a sound that are not silence: over 1.5 % of its loudest 10 ms, as tidy() trims."""
    env = m4.envelope(x, 10)
    loud = np.nonzero(env > max(env.max() * 0.015, 1e-5))[0]
    return int(loud[0]), int(loud[-1])


def loudest(x):
    """The middle of a sound's loudest 100 ms, measured as loudness() measures it (above 120 Hz)."""
    return int(m4.envelope(m4.highpass(x, 120, 2), 100).argmax())


def strike(x, where=(0.0, 1.0)):
    """The sample a sound's payoff starts at: within `where` (two fractions of its length, silence not counted), where
    its level jumps most, the 60 ms after against the 60 ms before."""
    n = int(0.06 * RATE)
    total = np.concatenate([[0.0], np.cumsum(x ** 2)])
    t = np.arange(len(x))
    after = total[np.minimum(t + n, len(x))] - total[t]
    before = total[t] - total[np.maximum(t - n, 0)]
    jump = np.sqrt(np.maximum(after, 0) / n) - np.sqrt(np.maximum(before, 0) / n)
    a, b = span(x)
    lo, hi = (a + int(f * (b - a)) for f in where)
    return lo + int(jump[lo:hi + 1].argmax())


def pick(name):
    """The take to keep: one whose loudest 100 ms is where the prompt puts it (WHERE) before one whose is not, then the
    one that stands out most from its own tail. make_impact_audio's pick() wants a take that peaks at once, which of
    a wind-up and a payoff is the wrong one."""
    lo, hi = WHERE[name]

    def worth(path):
        x = m4.read(path)
        a, b = span(x)
        crest = 20 * np.log10(np.abs(x).max() / (np.sqrt((x ** 2).mean()) + 1e-9))
        return lo <= (loudest(x) - a) / max(1, b - a) <= hi, crest

    best = max(sorted(RAW.glob(f"{name}_*.mp3")), key=worth)
    return m4.read(best), best.name


def physics(x, at, kind):
    """make_impact_audio's mix(), from the payoff: the sound before sample `at` is left as it is, and the click, the
    sub, the air and the tail are laid from the first transient after it."""
    at = max(0, at - int(0.005 * RATE))
    return np.concatenate([x[:at], m4.mix(x[at:], kind)])


# ------------------------------------------------------------------ the mixes

def clang(secs=1.3, low=233.0):
    """Struck iron: the bending modes of a free bar (2.76, 5.4, 8.93 and 13.34 times its lowest), each doubled a
    little sharp so it beats, the higher the shorter, and the knock of the blow. A second bar a fourth above lands
    14 ms later: a cage's bars do not close at once. Made here, for the older sheets have no metal in them."""
    t = m4.t_axis(secs)
    out = np.zeros(len(t))
    for start, base, weight in ((0.0, low, 1.0), (0.014, low * 4 / 3, 0.8)):
        bar = np.zeros(len(t))
        for ratio, loud, decay in ((1.0, 0.45, 0.5), (2.76, 1.0, 0.38), (5.40, 0.9, 0.27), (8.93, 0.7, 0.18), (13.34, 0.5, 0.12)):
            hz = base * ratio
            bar += loud * (np.sin(2 * np.pi * hz * t) + 0.7 * np.sin(2 * np.pi * hz * 1.006 * t + 1.0)) * np.exp(-t / decay)
        m4.place(out, bar * np.minimum(1, t / 0.001), int(start * RATE), weight)
    m4.place(out, m4.click(0.03, 12), 0, 2.0)
    return out


MADE = {"clang": clang, "ring": m4.ring, "sub_drop": m4.sub_drop}  # sources made here, with no clip behind them
_clips = {}


def clip(source):
    """A source by name: a clip of the older sheets (CLIPS) or a sound made here (MADE). Its silence is trimmed off
    and its loudest 100 ms set to 1, so a layer's gain is how loud it is in the mix, whatever its file's level."""
    if source not in _clips:
        if source in MADE:
            x = MADE[source]()
        else:
            x = m4.read(CLIPS[Path(source).suffix] / source)
            a, b = span(x)
            x = x[max(0, a - 220): b + 2205]
        _clips[source] = x / m4.envelope(x, 100).max()
    return _clips[source]


def repitch(x, speed, most=None):
    """`x` played `speed` times as fast, and so that much higher. A pair of speeds glides from the first to the second
    over the `most` samples kept (or over all of it)."""
    if not isinstance(speed, tuple):
        f = Fraction(speed).limit_denominator(50)
        return x if f == 1 else resample_poly(x, f.denominator, f.numerator)
    first, last = speed
    n = int(len(x) / ((first + last) / 2))
    n = min(n, most) if most else n
    k = np.arange(n)
    at = first * k + (last - first) * k ** 2 / (2 * n)  # where in x each sample is read
    if max(speed) > 1:
        x = m4.lowpass(x, 0.45 * RATE / max(speed), 8)
    fine = resample_poly(x, 4, 1)  # read between the samples of a copy four times as fine
    return np.interp(at * 4, np.arange(len(fine)), fine)


def lay(track, source, at, speed, gain, length, end=False, hit=False, skip=0.0, rev=False, fade=(0.005, 0.04),
        swell=None, lp=None, hp=None, echo=None, tail=None):
    """Adds one layer to `track`. `at` is where the layer starts; with `end`, where it ends (a riser into the payoff);
    with `hit`, where its own payoff lands (strike()), so several hits land as one.
      skip   seconds of the source to leave out at its start     rev    played backwards (a swell into its own attack)
      fade   seconds of fade in and fade out                      swell  (g, p): its level rises from g to 1 as t^p
      lp, hp low-pass and high-pass cut-offs in Hz                tail   (rt60, wet): make_impact_audio's tail on it
      echo   (seconds apart, each one's level against the one before, how many): repeats, each duller than the last
    """
    x = clip(source)[int(skip * RATE):]
    if rev:
        x = x[::-1]
    most = int(length * RATE) if length else None
    if isinstance(speed, tuple):
        x = repitch(x, speed, most)
    else:
        x = repitch(x, speed)
        x = (x[-most:] if end else x[:most]) if most else x
    x = x.copy()
    if lp:
        x = m4.lowpass(x, lp)
    if hp:
        x = m4.highpass(x, hp)
    if swell:
        x *= swell[0] + (1 - swell[0]) * np.linspace(0, 1, len(x)) ** swell[1]
    before = len(x) if end else strike(x) if hit else 0  # how much of the layer comes before `at`
    a, b = (min(int(f * RATE), len(x) // 2) for f in fade)
    x[:a] *= np.linspace(0, 1, a)
    x[len(x) - b:] *= np.linspace(1, 0, b) ** 2
    if echo:
        gap, ratio, count = echo
        far, rep = np.concatenate([x, np.zeros(int(gap * count * RATE))]), x
        for i in range(1, count + 1):
            rep = m4.lowpass(rep, 6000 / 1.6 ** i) * ratio
            m4.place(far, rep, int(gap * i * RATE), 1)
        x = far
    if tail:
        x = m4.tail(x, tail[0] * 1.1, tail[0], 13, tail[1])
    start = int(at * RATE) - before
    if start < 0:
        x, start = x[-start:], 0
    m4.place(track, x, start, gain)


def build(name):
    """A sound's mix: its layers laid on silence, its payoff at MIX5's seconds. What the slowed clips put under 30 Hz
    is taken out: no speaker in play sounds it, and it would spend the sound's headroom (up to a third of a mix's
    energy was down there)."""
    track = np.zeros(int(6.5 * RATE))
    for source, at, speed, gain, length, how in MIX5[name][1]:
        lay(track, source, at, speed, gain, length, **how)
    return m4.highpass(track, 30, 4)


# ------------------------------------------------------------------ the sheet

def sheet(mixes=False):
    silence = np.zeros(int(GAP * RATE))
    clips, regions, at, takes, hits = [silence], {}, len(silence), {}, {}
    for name, (_, _, kind) in SFX5.items():
        if not mixes and list(RAW.glob(f"{name}_*.mp3")):
            raw, takes[name] = pick(name)
            hit = strike(raw, WHERE[name])
        else:
            raw, takes[name] = build(name), "mix"
            hit = int(MIX5[name][0] * RATE)
        whole = physics(raw, hit, kind)
        cut = max(0, span(whole)[0] - 220)  # what tidy() trims off the start
        data = m4.tidy(whole, name, kind)
        regions[name] = [round(at / RATE, 6), round((at + len(data)) / RATE, 6)]
        hits[name] = round((hit - cut) / RATE, 3)
        clips += [data, silence]
        at += len(data) + len(silence)
        print(f"{name:24s} {regions[name][0]:8.3f} - {regions[name][1]:8.3f}  ({len(data) / RATE:.2f} s, {kind}, {takes[name]}, payoff at {hits[name]:.2f} s)")
    out = np.concatenate(clips)
    pcm = (np.clip(out, -1, 1) * 32767).astype("<i2")
    with wave.open("sfx_sheet5.wav", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    Path("sheet5.json").write_text(json.dumps({"length": round(len(out) / RATE, 6), "regions": regions, "takes": takes, "hits": hits}, indent=1), encoding="utf-8")
    print(f"sfx_sheet5.wav: {len(out) / RATE:.1f} s, {len(regions)} sounds")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    redo = set(sys.argv[sys.argv.index("--redo") + 1].split(",")) if "--redo" in sys.argv else set()
    if cmd == "gen":
        gen(redo)
    elif cmd == "sheet":
        sheet("--mix" in sys.argv)
    else:
        print(__doc__)
