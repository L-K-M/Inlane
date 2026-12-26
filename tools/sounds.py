#!/usr/bin/env python3
"""Makes Inlane's sounds: python3 tools/sounds.py sounds

A chime unit, a relay, a score reel and a knocker, from sums of decaying sines and filtered
noise. No recordings, so there is no licence to keep. Always the same result."""
import math, random, struct, sys, wave
from pathlib import Path

RATE = 48000


def bar(hertz, seconds, strike=0.35):
    """A struck metal bar: the overtones of a free bar, the high ones die first."""
    parts = [(1.0, 1.0, 1.0), (2.756, 0.45, 0.45), (5.404, 0.22, 0.2), (8.933, 0.1, 0.1)]
    hit = random.Random(int(hertz))
    out = []
    for n in range(int(RATE * seconds)):
        t = n / RATE
        value = sum(a * math.sin(2 * math.pi * hertz * r * t) * math.exp(-t * 6.0 / (seconds * d)) for r, a, d in parts)
        out.append(value + strike * hit.uniform(-1, 1) * math.exp(-t * 900))
    return out


def click(seconds, tone, body, seed, damp=700):
    """A contact closing: a very short noise and the thud of what it is screwed to."""
    noise, low, out = random.Random(seed), 0.0, []
    for n in range(int(RATE * seconds)):
        t = n / RATE
        low += tone * (noise.uniform(-1, 1) - low)
        out.append(low * math.exp(-t * damp) * 1.6 + body[1] * math.sin(2 * math.pi * body[0] * t) * math.exp(-t * damp / 6))
    return out


def put(into, sound, at, gain=1.0):
    start = int(at * RATE)
    into.extend([0.0] * max(0, start + len(sound) - len(into)))
    for i, value in enumerate(sound):
        into[start + i] += value * gain
    return into


def save(folder, name, sound, peak_db):
    top = max(abs(v) for v in sound)
    gain = 10 ** (peak_db / 20) / top
    fade = int(RATE * 0.004)
    data = [v * gain * min(1.0, (len(sound) - i) / fade) for i, v in enumerate(sound)]
    with wave.open(str(folder / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(b"".join(struct.pack("<h", round(v * 32767)) for v in data))
    print(f"{name}.wav  {len(sound) / RATE:.2f} s")


def main():
    folder = Path(sys.argv[1] if len(sys.argv) > 1 else "sounds")
    folder.mkdir(parents=True, exist_ok=True)
    save(folder, "chime_low", bar(698.5, 1.1), -14)
    save(folder, "chime_mid", bar(880.0, 1.0), -14)
    save(folder, "chime_high", bar(1046.5, 0.9), -14)
    relay = click(0.09, 0.45, (190, 0.5), 3)
    save(folder, "relay", put(relay[:], click(0.05, 0.6, (320, 0.3), 4), 0.018, 0.5), -16)
    save(folder, "reel", click(0.06, 0.3, (240, 0.7), 5, 520), -22)
    knock = click(0.22, 0.25, (92, 1.4), 6, 160)
    save(folder, "knocker", put(knock[:], click(0.05, 0.7, (410, 0.4), 7), 0.0, 0.7), -9)
    start = []
    for i in range(5):
        put(start, click(0.06, 0.35, (240, 0.7), 10 + i, 520), 0.11 * i, 0.6)
    put(start, relay, 0.0)
    put(start, bar(698.5, 0.9), 0.60, 0.5)
    save(folder, "start", start, -14)


main()
