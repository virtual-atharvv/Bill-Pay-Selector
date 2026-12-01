#!/usr/bin/env python3
"""Generate 44.1 kHz mono 16-bit WAV sound effects per implementation.md §7."""

import math
import os
import random
import struct
import wave

SAMPLE_RATE = 44100


def _write_wav(path: str, samples: list[float], fade_in_s: float = 0.005, fade_out_s: float = 0.05) -> None:
    n = len(samples)
    fi = min(n, int(fade_in_s * SAMPLE_RATE))
    fo = min(n, int(fade_out_s * SAMPLE_RATE))

    out = list(samples)
    for i in range(fi):
        out[i] *= 0.5 * (1.0 - math.cos(math.pi * i / max(1, fi)))
    for i in range(fo):
        idx = n - 1 - i
        out[idx] *= 0.5 * (1.0 - math.cos(math.pi * i / max(1, fo)))

    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in out:
            clamped = max(-1.0, min(1.0, s))
            frames += struct.pack("<h", int(clamped * 32767))
        wf.writeframes(bytes(frames))


def _sweep(duration_s: float, f0: float, f1: float, wave_fn, vol: float) -> list[float]:
    n = int(duration_s * SAMPLE_RATE)
    phase = 0.0
    out = []
    for i in range(n):
        t = i / max(1, n - 1)
        freq = f0 + (f1 - f0) * t
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        out.append(vol * wave_fn(phase))
    return out


def _sine(p: float) -> float:
    return math.sin(p)


def _triangle(p: float) -> float:
    x = (p / (2.0 * math.pi)) % 1.0
    return 4.0 * abs(x - 0.5) - 1.0


def _square(p: float) -> float:
    return 1.0 if math.sin(p) >= 0.0 else -1.0


def main() -> None:
    out_dir = "assets/sfx"
    # down.wav: 0.09s sine 520 Hz, vol 0.7 (-3 dBFS)
    _write_wav(f"{out_dir}/down.wav", _sweep(0.09, 520, 520, _sine, 0.7), 0.005, 0.05)

    # tick.wav: 0.07s triangle 520 Hz, vol 0.6
    _write_wav(f"{out_dir}/tick.wav", _sweep(0.07, 520, 520, _triangle, 0.6), 0.005, 0.04)

    # boom.wav: 0.45s sub 110->45 Hz + 660 Hz chime (< 50 KB: 0.45s * 88200 = 39.7 KB)
    n_boom = int(0.45 * SAMPLE_RATE)
    sub = _sweep(0.45, 110, 45, _sine, 0.55)
    chime = _sweep(0.45, 660, 660, _sine, 0.25)
    boom = [sub[i] + chime[i] * math.exp(-5.0 * i / n_boom) for i in range(n_boom)]
    _write_wav(f"{out_dir}/boom.wav", boom, 0.01, 0.30)

    # cancel.wav: 0.35s square 300->90 Hz, vol 0.4
    _write_wav(f"{out_dir}/cancel.wav", _sweep(0.35, 300, 90, _square, 0.4), 0.005, 0.25)

    # pop.wav: 0.22s sine 700->180 Hz, vol 0.7
    _write_wav(f"{out_dir}/pop.wav", _sweep(0.22, 700, 180, _sine, 0.7), 0.005, 0.15)

    # thump.wav: 0.12s sine 70 Hz, vol 0.9
    _write_wav(f"{out_dir}/thump.wav", _sweep(0.12, 70, 55, _sine, 0.75), 0.005, 0.09)

    # riser.wav: 0.50s smooth loopable pad (220 + 330 + 440 Hz, integer cycles at 44100 Hz)
    # Wait: 44100 * 0.50 = 22050 samples -> 220 Hz * 0.5s = 110.0 cycles, 440 Hz * 0.5s = 220.0 cycles!
    n_riser = int(0.50 * SAMPLE_RATE)
    riser = [
        0.35 * math.sin(2.0 * math.pi * 220.0 * i / SAMPLE_RATE)
        + 0.20 * math.sin(2.0 * math.pi * 440.0 * i / SAMPLE_RATE)
        for i in range(n_riser)
    ]
    _write_wav(f"{out_dir}/riser.wav", riser, 0.005, 0.005)

    # whoosh.wav: 0.25s rising filtered sweep + soft noise
    rng = random.Random(42)
    n_whoosh = int(0.25 * SAMPLE_RATE)
    sweep_w = _sweep(0.25, 180, 720, _sine, 0.35)
    lp = 0.0
    whoosh = []
    for i in range(n_whoosh):
        lp = lp * 0.85 + (rng.uniform(-1.0, 1.0)) * 0.15
        env = math.sin(math.pi * i / max(1, n_whoosh - 1))
        whoosh.append((sweep_w[i] + 0.5 * lp) * env)
    _write_wav(f"{out_dir}/whoosh.wav", whoosh, 0.005, 0.16)

    for fn in sorted(os.listdir(out_dir)):
        p = os.path.join(out_dir, fn)
        sz = os.path.getsize(p)
        print(f"{fn}: {sz} bytes ({sz / 1024:.1f} KB)")
        assert sz < 50 * 1024, f"{fn} exceeds 50 KB!"


if __name__ == "__main__":
    main()
