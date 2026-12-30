#!/usr/bin/env python3
"""Checks that every effect is still heard on a phone's own speaker, at the volumes the game plays it.

    python3 tools/audio/check.py              # every effect
    python3 tools/audio/check.py hit crit     # just these

Small speakers play little below about 400 Hz, so a sound made of bass is gone there however loud it is:
give it something in the middle (a slap, a crack, a ring), not more volume. For each effect it prints
what the phone takes away, and how far it sits from the music there and on headphones, with both volumes in
Settings set alike. Exits with 1 when one loses more than LIMIT. The phone is a rough model and very short
sounds measure too quiet, so a person still has to listen. Needs numpy, and ffmpeg to read the files.

The loudness and the phone model come from sound_check.py in https://github.com/Serion89/gamedev
(MIT, check.LICENSE).
"""
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

from synth import RATE

ROOT = Path(__file__).resolve().parents[2]
PHONE_HZ = 400
LIMIT = 10.0  # dB


def read(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4")


def ear(f):
    """How loud the ear finds each frequency: K weighting of ITU-R BS.1770."""
    s = 1j * f / 38.135
    high = np.abs(s * s / (s * s + s / 0.5003 + 1))
    s, v = 1j * f / 1681.97, 10 ** (3.99984 / 20)
    return high * np.abs((v * s * s + v**0.49967 * s / 0.70718 + 1) / (s * s + s / 0.70718 + 1))


def phone(f):
    r = (f / PHONE_HZ) ** 4
    return r / np.sqrt(1 + r * r)


def loudest(x, curve):
    """Loudness of the loudest 0.4 s, in LUFS, heard through `curve` (a gain per frequency)."""
    n = len(x) + RATE // 2  # room for the filter's tail
    heard = np.fft.irfft(np.fft.rfft(x, n) * curve(np.fft.rfftfreq(n, 1 / RATE)), n)[:len(x)]
    size = int(0.4 * RATE)
    total = np.cumsum(np.concatenate([[0], 2 * heard**2, np.zeros(max(0, size - len(x)))]))  # 2: mono plays on both sides
    return -0.691 + 10 * np.log10(max((total[size:] - total[:-size]).max() / size, 1e-12))


def measure(path):
    """Loudness on headphones and on the phone."""
    x = read(path)
    return np.array([loudest(x, ear), loudest(x, lambda f: ear(f) * phone(f))])


def main():
    script = (ROOT / "scripts/state/sound.gd").read_text(encoding="utf-8")
    volumes = {name: float(db) for name, db in re.findall(r'"(\w+)": \[(-?[\d.]+),', script)}
    unknown = set(sys.argv[1:]) - set(volumes)
    if unknown or not volumes:
        sys.exit(f"not in sound.gd: {', '.join(sorted(unknown)) or 'any effect'}")
    music = {track: measure(ROOT / f"assets/audio/music/{track}.ogg") for track in ("march", "boss", "camp")}
    rows = []
    for name in sys.argv[1:] or volumes:
        track = "camp" if name == "campfire" else "boss" if name.startswith(("boss", "trial", "roar")) else "march"
        full, small = measure(ROOT / f"assets/audio/sfx/{name}.wav") + volumes[name]
        rows.append((full - small, name, small - music[track][1], full - music[track][0], track))
    print(f"{'':24}{'lost':>6}{'phone':>8}{'headphones':>12}   (dB; the last two against the music)")
    for lost, name, small, full, track in sorted(rows, reverse=True):
        print(f"{name:24}{lost:6.1f}{small:+8.1f}{full:+12.1f}   {track}{'   MOSTLY BASS' if lost > LIMIT else ''}")
    bad = sum(row[0] > LIMIT for row in rows)
    print(f"{bad} of {len(rows)} effects lose more than {LIMIT:.0f} dB on a phone")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
