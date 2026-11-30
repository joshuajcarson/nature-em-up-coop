"""Synthesise the game's sound effects (deterministic, no samples, so the audio is ours under CC BY 4.0).

    python tools/audio/make_sfx.py        # writes audio/sfx/*.wav

husk_grind_1..3: the Dust Husk's scrap-iron leg on each step: stick-slip metal scraping, a low clank as the
iron foot lands, and a rusty creak. Three variants so repeated steps don't sound identical.
"""
import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "audio" / "sfx"
RATE = 22050


def write(name: str, samples: list[float]) -> None:
    peak = max(1e-6, max(abs(s) for s in samples))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(32767 * 0.9 * s / peak)) for s in samples))


def grind(seed: int, length: float = 0.42) -> list[float]:
    rng = random.Random(seed)
    n = int(RATE * length)
    out = []
    lp = 0.0  # one-pole low-pass state for the scrape noise
    slip = 0.0
    creak_f = rng.uniform(180, 260)
    partials = [(rng.uniform(140, 170) * r, rng.uniform(0.4, 1.0)) for r in (1.0, 2.76, 5.40)]  # inharmonic: metal
    for i in range(n):
        t = i / RATE
        env = min(1.0, t / 0.01) * math.exp(-t * 6.5)
        # stick-slip: the scrape stutters in bursts as rusted metal catches and releases
        if rng.random() < 0.004:
            slip = rng.uniform(0.6, 1.0)
        slip *= 0.9993
        lp += 0.35 * (rng.uniform(-1, 1) - lp)
        scrape = (rng.uniform(-1, 1) - lp) * slip * 0.55  # high-passed noise
        clank = sum(a * math.sin(math.tau * f * t) for f, a in partials) * math.exp(-t * 18) * 0.5
        creak_f += rng.uniform(-3, 3)
        creak = (2 * ((t * creak_f * (1 + 0.3 * math.sin(math.tau * 7 * t))) % 1) - 1) * 0.12 * math.exp(-t * 4)
        out.append((scrape + clank + creak) * env)
    return out


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for v in (1, 2, 3):
        write(f"husk_grind_{v}", grind(seed=v * 7919))
    print("wrote 3 sounds to", OUT)
