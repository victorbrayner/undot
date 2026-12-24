"""Synthesizes the sound effects as 8-bit style WAV files. Standard library only.

Usage: python tools/build_sounds.py
"""

import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
FOLDER = Path(__file__).resolve().parent.parent / "audio"


def synth(seconds, start_hz, end_hz, noise, decay=5.0, hold=1, volume=0.8, seed=1):
    """A square wave sliding in pitch, mixed with sample-and-hold noise.

    `noise` goes from 0 (pure tone) to 1 (pure noise); a larger `hold` makes it rumble.
    """
    rng = random.Random(seed)
    samples, phase, grain = [], 0.0, 0.0
    total = int(seconds * RATE)
    for i in range(total):
        t = i / total
        phase += start_hz * (end_hz / start_hz) ** t / RATE
        if i % hold == 0:
            grain = rng.uniform(-1, 1)
        tone = 1.0 if phase % 1 < 0.5 else -1.0
        envelope = math.exp(-decay * t) * min(1.0, i / 40) * min(1.0, (total - i) / 200)
        samples.append((tone * (1 - noise) + grain * noise) * envelope * volume)
    return samples


def notes(*pitches, each=0.07):
    return [s for hz in pitches for s in synth(each, hz, hz, 0.0, decay=2.0, volume=0.45)]


SOUNDS = {
    "pistol": synth(0.09, 520, 140, 0.55, decay=6),
    "smg": synth(0.06, 640, 220, 0.6, decay=6, volume=0.6),
    "shotgun": synth(0.26, 210, 50, 0.85, decay=6, hold=3),
    "flamethrower": synth(0.14, 90, 70, 0.96, decay=2, hold=5, volume=0.35),
    "rifle": synth(0.24, 980, 70, 0.4, decay=7),
    "launcher": synth(0.16, 180, 90, 0.35, decay=5),
    "explosion": synth(0.55, 100, 30, 0.9, decay=5, hold=9, volume=1.0),
    "splat": synth(0.12, 170, 60, 0.75, decay=6, hold=6, volume=0.6),
    "hurt": synth(0.2, 260, 90, 0.35, decay=4),
    "death": synth(0.8, 300, 35, 0.5, decay=3.5, hold=7, volume=0.9),
    "pickup": notes(440, 660, 880),
    "horde": synth(1.1, 62, 48, 0.35, decay=1.5, hold=24, volume=0.7),
    "freeze": notes(1760, 1480, 1175, 988, each=0.06),
    "shield": notes(330, 392, 494, 659, each=0.08),
    "spit": synth(0.13, 210, 420, 0.4, decay=5, hold=4, volume=0.6),
    "charge": synth(0.3, 120, 300, 0.6, decay=3, hold=5, volume=0.8),
    "boss": synth(1.5, 90, 38, 0.45, decay=2, hold=16, volume=1.0),
    "clear": notes(523, 659, 784, 1047, 784, 1047, each=0.09),
    "wipeout": synth(0.9, 60, 900, 0.35, decay=1.5, hold=3, volume=0.9),
}

if __name__ == "__main__":
    FOLDER.mkdir(exist_ok=True)
    for name, samples in SOUNDS.items():
        with wave.open(str(FOLDER / f"{name}.wav"), "wb") as file:
            file.setnchannels(1)
            file.setsampwidth(2)
            file.setframerate(RATE)
            file.writeframes(
                b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 30000)) for s in samples)
            )
