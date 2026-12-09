"""From assets/audio, append the ten ready-spell mixes to an exact copy of sheet 3."""
import json
import wave
from pathlib import Path

import numpy as np

from make_audio import RATE, read_wav, tidy

# Source, entrance (seconds), playback speed, gain, maximum duration.
MIXES = {
    "BoulderCrash": [("cast_Earth", 0, .74, .55, .42), ("slam", .18, .72, .9, .92), ("shatter", .32, .82, .42, .65)],
    "TidalBarrage": [("cast_Water", i * .092, 1.22 - i * .047, .72 - i * .045, .28) for i in range(7)],
    "GaleSphere": [("vortex_Wind", 0, .78, .82, 1.5), ("orb", .17, 1.33, .38, 1.2), ("impact_Wind", .86, .86, .55, .55)],
    "Thornstorm": [("wave", 0, .86, .58, 1.15), ("impact_Nature", .07, .67, .78, .65), ("impact_Nature", .39, 1.28, .52, .55)],
    "VoidLance": [("cast_Shadow", 0, .68, .68, .46), ("beam_loop", .22, .61, .65, 1.18), ("impact_Shadow", .8, 1.34, .42, .58)],
    "RadiantCannon": [("beam_charge", 0, .92, .6, .9), ("burst_Light", .88, .8, .87, 1.18), ("beam_loop", .91, 1.52, .42, 1.22)],
    "AbsoluteZero": [("cast_Frost", 0, 1.3, .65, .34), ("shatter", .12, .69, .85, 1.12), ("nova", .19, .85, .56, .94)],
    "MeteorStorm": [("meteor_fall", 0, 1.15, .55, .64), ("impact_Fire", .43, .71, .87, .92), ("slam", .81, .81, .58, .77), ("impact_Fire", 1.14, 1.05, .48, .65)],
    "ThunderJudgement": [("cast_Lightning", 0, .82, .57, .74), ("zap", .8, .67, .73, .63), ("slam", .87, .62, .83, 1.28)],
    "ArcaneCataclysm": [("vortex_Arcane", 0, .72, .54, 1.6), ("cast_Arcane", .85, 1.28, .63, .67), ("burst_Arcane", 1.6, .64, .88, 1.28), ("impact_Arcane", 1.91, 1.26, .47, .61)],
}


def mix(name, layers):
    track = np.zeros(int(RATE * max(start + length for _, start, _, _, length in layers)) + 1)
    for source, start, speed, gain, length in layers:
        samples = read_wav(Path("sfx/raw") / (source + ".wav"))
        positions = np.arange(0, min(len(samples) - 1, int(length * RATE) * speed), speed)
        clip = np.interp(positions, np.arange(len(samples)), samples)
        fade = min(len(clip) // 2, int(.04 * RATE))
        clip[:fade] *= np.linspace(0, 1, fade)
        clip[-fade:] *= np.linspace(1, 0, fade)
        offset = int(start * RATE)
        track[offset:offset + len(clip)] += gain * clip
    return (tidy(track, name) * 32767).astype("<i2").tobytes()


if __name__ == "__main__":
    book = json.loads(Path("sheet3.json").read_text())
    with wave.open("sfx_sheet3.wav") as original:
        assert (original.getframerate(), original.getnchannels(), original.getsampwidth()) == (RATE, 1, 2)
        samples = bytearray(original.readframes(original.getnframes()))
    for name, layers in MIXES.items():
        start = len(samples) // 2 / RATE
        samples.extend(mix(name, layers))
        book["regions"]["sig_" + name] = [round(start, 6), round(len(samples) // 2 / RATE, 6)]
        samples.extend(bytes(int(.3 * RATE) * 2))
    with wave.open("sfx_sheet3_signatures.wav", "wb") as target:
        target.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        target.writeframes(samples)
    book["length"] = round(len(samples) // 2 / RATE, 6)
    Path("sheet3_signatures.json").write_text(json.dumps(book, indent=1))
