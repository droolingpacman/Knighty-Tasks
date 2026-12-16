"""Tiny synthesizer for Knightly Tasks' sound effects and music.

Everything is numpy arrays of float samples in -1..1 at RATE Hz (mono). Build
sounds from oscillators, shape them with envelopes and filters, mix, then save.
Like the pixel art, all audio is made by code: rerun the scripts to change it.
"""
import math
import subprocess
import wave
from pathlib import Path

import numpy as np

RATE = 32000
rng = np.random.default_rng(7)


def t_axis(dur):
    return np.arange(int(dur * RATE)) / RATE


def freq_curve(f0, f1, dur, curve="exp"):
    """Per-sample frequency gliding from f0 to f1."""
    n = int(dur * RATE)
    if curve == "exp" and f0 > 0 and f1 > 0:
        return f0 * (f1 / f0) ** np.linspace(0, 1, n)
    return np.linspace(f0, f1, n)


def phase(freq):
    """Integrates a frequency array (or constant) into phase in cycles."""
    return np.cumsum(freq) / RATE


def osc(kind, freq, dur, duty=0.5):
    """kind: sine, square, tri, saw, noise. `freq` may be a number or an array."""
    n = int(dur * RATE)
    if kind == "noise":
        return rng.uniform(-1, 1, n)
    f = np.full(n, float(freq)) if np.isscalar(freq) else np.asarray(freq)[:n]
    ph = phase(f) % 1.0
    if kind == "sine":
        return np.sin(2 * np.pi * ph)
    if kind == "square":
        return np.where(ph < duty, 1.0, -1.0)
    if kind == "tri":
        return 4 * np.abs(ph - 0.5) - 1
    if kind == "saw":
        return 2 * ph - 1
    raise ValueError(kind)


def env(dur, a=0.005, d=0.05, s=0.6, r=0.1, hold=None):
    """ADSR envelope lasting `dur`; sustain holds until dur - r."""
    n = int(dur * RATE)
    out = np.zeros(n)
    na, nd, nr = int(a * RATE), int(d * RATE), int(r * RATE)
    ns = max(n - na - nd - nr, 0)
    parts = [np.linspace(0, 1, na, endpoint=False), np.linspace(1, s, nd, endpoint=False),
             np.full(ns, s), np.linspace(s, 0, nr)]
    seg = np.concatenate(parts)[:n]
    out[:len(seg)] = seg
    return out


def decay(dur, k=8.0):
    """Exponential decay envelope (plucks, hits)."""
    return np.exp(-k * t_axis(dur))


def lowpass(x, cutoff):
    """One-pole low-pass. `cutoff` may be a number (fast, via FFT) or a
    per-sample array (a sweep; slower, for short effects)."""
    if np.isscalar(cutoff):
        a = 1 - math.exp(-2 * math.pi * cutoff / RATE)
        n = len(x) + RATE // 2  # pad so the filter's tail doesn't wrap around
        f = np.fft.rfftfreq(n)
        h = a / (1 - (1 - a) * np.exp(-2j * np.pi * f))
        return np.fft.irfft(np.fft.rfft(x, n) * h, n)[:len(x)]
    c = np.asarray(cutoff)[:len(x)]
    a = 1 - np.exp(-2 * np.pi * c / RATE)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def echo(x, delay=0.12, feedback=0.35, mix=0.35, tail=0.6):
    """Feedback delay; extends the sound by `tail` seconds."""
    y = np.concatenate([x, np.zeros(int(tail * RATE))])
    return (1 - mix) * y + mix * _feedback(y, int(delay * RATE), feedback)


def _feedback(y, d, fb):
    """out[i] = y[i] + fb * out[i - d], a block of d samples at a time."""
    out = y.copy()
    for k in range(d, len(out), d):
        end = min(k + d, len(out))
        out[k:end] += fb * out[k - d:end - d]
    return out


def reverb(x, size=0.6, mix=0.3):
    """A cheap reverb: a few detuned feedback delays."""
    tail = size * 2.5
    y = np.concatenate([x, np.zeros(int(tail * RATE))])
    wet = np.zeros_like(y)
    for dl, fb in ((0.0297, 0.72), (0.0371, 0.7), (0.0411, 0.68), (0.0437, 0.66)):
        wet += _feedback(y, int(dl * RATE * (0.6 + size)), fb * size)
    wet = lowpass(wet / 4, 3500)
    return (1 - mix) * y + mix * wet


def mix(*parts):
    """Sums sounds of different lengths. Each part: array or (array, start_seconds)."""
    items = [(p, 0.0) if isinstance(p, np.ndarray) else p for p in parts]
    n = max(int(s * RATE) + len(a) for a, s in items)
    out = np.zeros(n)
    for a, s in items:
        i = int(s * RATE)
        out[i:i + len(a)] += a
    return out


def note_hz(name):
    """'A4' -> 440.0; also 'C#3', 'Eb5'."""
    names = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    semis = names[name[0]]
    rest = name[1:]
    if rest[0] in "#b":
        semis += 1 if rest[0] == "#" else -1
        rest = rest[1:]
    return 440.0 * 2 ** ((semis + 12 * (int(rest) - 4)) / 12)


def normalize(x, peak=0.9):
    m = np.max(np.abs(x)) or 1.0
    return x * (peak / m)


def fade(x, fin=0.002, fout=0.01):
    x = x.copy()
    a, b = int(fin * RATE), int(fout * RATE)
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def save_wav(x, path, peak=0.9):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    data = (np.clip(normalize(x, peak), -1, 1) * 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data.tobytes())


def save_ogg(x, path, peak=0.85, quality=4):
    """Encodes through ffmpeg (libvorbis). Music only: effects stay WAV."""
    path = Path(path)
    tmp = path.with_suffix(".tmp.wav")
    save_wav(x, tmp, peak)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(tmp), "-c:a", "libvorbis",
                    "-q:a", str(quality), str(path)], check=True)
    tmp.unlink()
