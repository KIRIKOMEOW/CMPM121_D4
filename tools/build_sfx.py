"""Synthesize the mechanical snake's three cues as mono 16-bit PCM WAV files."""

import math
from pathlib import Path
import random
import struct
import wave


SAMPLE_RATE = 44100
OUTPUT = Path(__file__).resolve().parents[1] / "sfx"


def power_on(t):
    # An accelerating motor whine with a second harmonic.
    phase = math.tau * (90 * t + 490 * t * t)
    return (0.7 * math.sin(phase) + 0.3 * math.sin(2 * phase)) * math.exp(-3 * t)


def recharge(t):
    # Two overlapping bell tones a fifth apart.
    value = 0.62 * math.sin(math.tau * 660 * t) * math.exp(-15 * t)
    if t >= 0.065:
        age = t - 0.065
        value += 0.7 * math.sin(math.tau * 990 * age) * math.exp(-13 * age)
    return value


def impact(t, noise):
    # A short metallic rattle over a falling low thud.
    rattle = noise.uniform(-1, 1) * math.exp(-18 * t)
    thud = math.sin(math.tau * (135 * t - 100 * t * t)) * math.exp(-9 * t)
    return 0.48 * rattle + 0.52 * thud


def write_cue(name, duration, sample):
    frames = bytearray()
    for index in range(round(duration * SAMPLE_RATE)):
        t = index / SAMPLE_RATE
        fade = min(1.0, t / 0.003, (duration - t) / 0.012)
        frames.extend(struct.pack("<h", round(22000 * fade * sample(t))))
    with wave.open(str(OUTPUT / name), "wb") as wav:
        wav.setparams((1, 2, SAMPLE_RATE, 0, "NONE", "not compressed"))
        wav.writeframes(frames)


if __name__ == "__main__":
    OUTPUT.mkdir(exist_ok=True)
    noise = random.Random(121)
    write_cue("power_on.wav", 0.36, power_on)
    write_cue("recharge.wav", 0.30, recharge)
    write_cue("crash.wav", 0.42, lambda t: impact(t, noise))
