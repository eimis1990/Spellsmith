"""Turn a generated music track (AAC/m4a from fal.ai) into a seamless Ogg Vorbis loop, in headless Blender.

Blender's audio module (aud, built on ffmpeg) reads the m4a and writes Ogg, so no ffmpeg install is needed:

    cd assets/audio
    "<blender.exe>" -b --factory-startup --python ../../tools/audio/music_loop.py -- music/raw/lobby_1.m4a music/lobby.ogg

The loop drops the track's closing fade, then crossfades its last seconds into its first ones, so playback wraps
without a gap or a click. The level is set to about -18 dBFS RMS; the game sets the final volume.
"""
import sys

import aud
import numpy as np

XFADE = 3.0  # seconds of crossfade at the loop point
TARGET_RMS_DB = -18.0
PEAK_DB = -1.0


def main(src, dst):
    sound = aud.Sound(src)
    rate = int(sound.specs[0])
    data = np.array(sound.data(), dtype=np.float32)  # (samples, channels)
    if data.ndim == 1:
        data = data[:, None]
    if data.shape[1] == 1:
        data = np.repeat(data, 2, axis=1)
    data = data[:, :2]
    n = len(data)

    win = rate // 10
    frames = n // win
    rms = np.sqrt((data[: frames * win] ** 2).mean(axis=1).reshape(frames, win).mean(axis=1))
    median = float(np.median(rms))
    loud = np.nonzero(rms >= 0.6 * median)[0]
    start = max(0, int(np.nonzero(rms >= 0.3 * median)[0][0]) - 1) * win  # skip silence before the first note
    end = (int(loud[-1]) + 1) * win  # cut before the closing fade
    xf = int(XFADE * rate)
    if end - start < 4 * xf:
        raise SystemExit(f"{src}: too short to loop ({(end - start) / rate:.1f} s)")

    body = data[start : end - xf].copy()
    t = np.linspace(0, np.pi / 2, xf, dtype=np.float32)[:, None]
    body[:xf] = data[start : start + xf] * np.sin(t) + data[end - xf : end] * np.cos(t)  # equal-power crossfade

    level = float(np.sqrt((body**2).mean()))
    gain = 10 ** (TARGET_RMS_DB / 20) / max(level, 1e-6)
    gain = min(gain, 10 ** (PEAK_DB / 20) / max(float(np.abs(body).max()), 1e-6))
    body *= gain

    out = aud.Sound.buffer(np.ascontiguousarray(body), rate)
    out.write(dst, rate=rate, channels=aud.CHANNELS_STEREO, format=aud.FORMAT_FLOAT32,
              container=aud.CONTAINER_OGG, codec=aud.CODEC_VORBIS, bitrate=160000)

    profile = " ".join(f"{20 * np.log10(max(v, 1e-6)):.0f}" for v in rms[:: max(1, frames // 18)])
    print(f"LOOP {dst}: source {n / rate:.1f} s at {rate} Hz, loop {start / rate:.1f}-{end / rate:.1f} s "
          f"-> {len(body) / rate:.1f} s, gain {20 * np.log10(gain):+.1f} dB, level profile (dB) {profile}")


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1 :]
    for i in range(0, len(args), 2):
        main(args[i], args[i + 1])
