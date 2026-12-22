"""Music loops for Knightly Tasks -> assets/audio/music/<name>.ogg

    march  The everyday battle loop: a slow, grim D-minor march (96 BPM).
    boss   Bosses and promotion Trials: faster, heavier drums (126 BPM).
    camp   The camp: a quiet lute over a low drone, no drums (60 BPM).

Each track is written as patterns of (beat, length, note) per instrument, rendered
with synth.py, and wrapped so the reverb tail flows into the start: the file
loops without a seam.

    python3 tools/audio/music.py [march|boss|camp]
"""
import sys
from pathlib import Path

import numpy as np

from synth import RATE, decay, echo, env, freq_curve, highpass, lowpass, note_hz, osc, reverb, save_ogg, t_axis

OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "music"


# --- Instruments: (note or None, seconds) -> samples ------------------------------

def bass(note, dur):
    f = note_hz(note)
    tone = osc("tri", f, dur) * 0.8 + osc("square", f, dur, 0.2) * 0.2
    return lowpass(tone, 700) * env(dur, 0.005, 0.15, 0.6, min(0.08, dur / 3))


def pad(note, dur):
    f = note_hz(note)
    t = t_axis(dur)
    tone = sum(osc("saw", f * (1 + d) * (1 + 0.002 * np.sin(2 * np.pi * 0.3 * t + i)), dur)
               for i, d in enumerate((-0.006, 0.0, 0.006)))
    return lowpass(tone / 3, 1100) * env(dur, min(0.6, dur / 3), 0.3, 0.8, min(0.6, dur / 3)) * 0.5


def lead(note, dur):
    f = note_hz(note)
    t = t_axis(dur)
    vib = f * (1 + 0.007 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.25, 0, 1))
    tone = osc("square", vib, dur, 0.25) * 0.6 + osc("tri", vib, dur) * 0.4
    return lowpass(tone, 2600) * env(dur, 0.02, 0.1, 0.75, min(0.12, dur / 3)) * 0.5


def pluck(note, dur):
    f = note_hz(note)
    return lowpass(osc("square", f, dur, 0.4), 1800) * decay(dur, 9) * 0.45


def lute_string(note, dur):
    """A soft plucked string, its overtones dying first."""
    f = note_hz(note)
    dur = max(dur, 2.0)
    return sum(osc("sine", f * m, dur) * decay(dur, 1.6 + 1.3 * m) * g for m, g in ((1, 1), (2, .5), (3, .3), (4, .14), (5, .08))) \
        * env(dur, 0.004, 0.05, 1.0, 0.2) * 0.5


def kick(_, dur):
    d = min(dur, 0.35)
    return osc("sine", freq_curve(150, 45, d), d) * decay(d, 10)


def snare(_, dur):
    d = min(dur, 0.25)
    return (highpass(lowpass(osc("noise", 0, d), 5000), 700) * decay(d, 18) * 0.6
            + osc("tri", freq_curve(240, 160, d), d) * decay(d, 30) * 0.3)


def hat(_, dur):
    d = min(dur, 0.06)
    return highpass(osc("noise", 0, d), 7000) * decay(d, 70) * 0.35


def tom(note, dur):
    d = min(dur, 0.4)
    f = note_hz(note)
    return osc("sine", freq_curve(f * 1.6, f, d), d) * decay(d, 9)


# --- Sequencing ------------------------------------------------------------------

def render(bpm, beats, tracks, tail=3.0):
    """tracks: [(instrument, gain, [(beat, length_beats, note), ...], fx)], fx in
    {"dry", "echo", "verb"}. Returns a seamless loop of `beats` beats."""
    spb = 60.0 / bpm
    length = int(beats * spb * RATE)
    total = np.zeros(length + int(tail * RATE))
    for inst, gain, notes, fx in tracks:
        bus = np.zeros(len(total))
        for beat, dur, note in notes:
            s = inst(note, dur * spb)
            i = int(beat * spb * RATE)
            bus[i:i + len(s)] += s[:len(bus) - i]
        if fx == "echo":
            bus = echo(bus, delay=spb * 0.75, feedback=0.3, mix=0.25, tail=0)[:len(total)]
        elif fx == "verb":
            bus = reverb(bus, 0.75, 0.35)[:len(total)]
        total += bus * gain
    loop = total[:length].copy()
    loop[:len(total) - length] += total[length:]  # wrap the tail around
    return loop


def seq(pattern, start=0.0):
    """'D3:1 F3:1 -:2' -> [(beat, len, note)]; '-' rests."""
    out, beat = [], start
    for tok in pattern.split():
        note, length = tok.split(":")
        length = float(length)
        if note != "-":
            out.append((beat, length, note))
        beat += length
    return out


def every(n_beats, step, note="x", offset=0.0, length=0.5):
    return [(offset + i * step, length, note) for i in range(int(n_beats / step))]


def repeat(notes, times, span):
    return [(b + k * span, l, n) for k in range(times) for b, l, n in notes]


# --- Tracks ----------------------------------------------------------------------

def march():
    bpm, bars = 96, 32
    beats = bars * 4
    # Dm | Bb | Gm | A, two bars each; twice per 16 bars.
    chords = [("D", ["D3", "F3", "A3"]), ("Bb", ["Bb2", "D3", "F3"]), ("G", ["G2", "Bb2", "D3"]),
              ("A", ["A2", "C#3", "E3"])]
    roots = {"D": "D2", "Bb": "Bb1", "G": "G1", "A": "A1"}
    bass_notes, pad_notes, arp = [], [], []
    for k in range(beats // 8):
        name, tones = chords[k % 4]
        b0 = k * 8
        r = roots[name]
        up = r[:-1] + str(int(r[-1]) + 1)
        bass_notes += seq(f"{r}:1.5 {r}:0.5 {up}:1 {r}:1 {r}:1.5 {r}:0.5 {up}:1 {r}:1", b0)
        pad_notes += [(b0, 8, n) for n in tones]
        if k >= 4:  # plucked arpeggio from the second phrase on
            hi = [n[:-1] + str(int(n[-1]) + 1) for n in tones]
            arp += [(b0 + i * 0.5, 0.5, (tones + hi)[[0, 1, 2, 3, 2, 1][i % 6]]) for i in range(16)]
    melody = seq(
        "-:8 "
        "A4:3 G4:0.5 F4:0.5 E4:2 D4:2 "
        "F4:3 E4:0.5 D4:0.5 C#4:4 "
        "D4:1.5 E4:0.5 F4:1 G4:1 A4:2 Bb4:1 A4:1 "
        "G4:1.5 F4:0.5 E4:2 A3:4 "
        "D5:3 C5:0.5 Bb4:0.5 A4:2 F4:2 "
        "Bb4:3 A4:0.5 G4:0.5 F4:2 D4:2 "
        "G4:1.5 A4:0.5 Bb4:1 A4:1 G4:1 F4:1 E4:2 "
        "D4:6 -:2", 56)
    drums_k = every(beats, 2, offset=0, length=0.5)
    drums_s = every(beats - 16, 4, offset=18, length=0.5) + [(16 + 4 * i + 3.5, 0.25, "x") for i in range((beats - 16) // 8)]
    hats = every(beats - 32, 0.5, offset=32, length=0.25)
    toms = [(b * 8 + 6, 0.5, "A2") for b in range(beats // 8) if b % 2 == 1] + \
           [(b * 8 + 7, 0.5, "D2") for b in range(beats // 8) if b % 2 == 1]
    return render(bpm, beats, [
        (bass, 0.55, bass_notes, "dry"),
        (pad, 0.35, pad_notes, "verb"),
        (pluck, 0.18, arp, "echo"),
        (lead, 0.30, melody, "verb"),
        (kick, 0.55, drums_k, "dry"),
        (snare, 0.30, drums_s, "verb"),
        (hat, 0.18, hats, "dry"),
        (tom, 0.35, toms, "verb"),
    ])


def boss():
    bpm, bars = 126, 16
    beats = bars * 4
    # Phrygian ostinato on D with stabs: Dm | Eb | Dm | C.
    roots = ["D2", "Eb2", "D2", "C2"]
    bass_notes, pad_notes, stabs = [], [], []
    stab_chords = {"D2": ["D4", "F4", "A4"], "Eb2": ["Eb4", "G4", "Bb4"], "C2": ["C4", "E4", "G4"]}
    for k in range(beats // 4):
        r = roots[(k // 2) % 4]
        b0 = k * 4
        bass_notes += [(b0 + i * 0.5, 0.45, r if i % 4 != 3 else r[:-1] + "3") for i in range(8)]
        if k % 2 == 0:
            pad_notes += [(b0, 8, n[:-1] + "3") for n in stab_chords[r]]
            stabs += [(b0, 0.5, n) for n in stab_chords[r]] + [(b0 + 1.5, 0.5, n) for n in stab_chords[r]]
    melody = seq(
        "-:16 "
        "D5:1 D5:0.5 Eb5:0.5 D5:1 C5:1 Bb4:2 A4:2 "
        "Bb4:1 A4:0.5 G4:0.5 A4:2 D4:4 "
        "D5:1 F5:1 Eb5:1 D5:1 C5:1 Bb4:1 C5:2 "
        "D5:6 -:2 "
        "A5:2 G5:1 F5:1 Eb5:2 D5:2 "
        "C5:1 D5:1 Eb5:1 C5:1 D5:4", 0)
    kicks = [(b, 0.5, "x") for b in np.arange(0, beats, 1.0)] + [(b + 0.75, 0.25, "x") for b in range(2, beats, 4)]
    snares = every(beats, 2, offset=1)
    hats = every(beats, 0.5, offset=0.25, length=0.25)
    toms = [(b + i * 0.25, 0.25, n) for b in range(15, beats, 16) for i, n in enumerate(("D3", "C3", "A2", "F2"))]
    return render(bpm, beats, [
        (bass, 0.6, bass_notes, "dry"),
        (pad, 0.28, pad_notes, "verb"),
        (pluck, 0.25, stabs, "verb"),
        (lead, 0.30, melody, "echo"),
        (kick, 0.6, kicks, "dry"),
        (snare, 0.35, snares, "verb"),
        (hat, 0.2, hats, "dry"),
        (tom, 0.4, toms, "verb"),
    ])


def camp():
    bpm, bars = 60, 20
    beats = bars * 4
    # Dm | F | C | Gm | Dm, a bar each: the march's key at rest.
    chords = [("D2", "D3 A3 D4 F4"), ("F2", "F3 A3 C4 F4"), ("C2", "E3 G3 C4 E4"), ("G2", "D3 G3 Bb3 D4"), ("D2", "D3 A3 D4 A3")]
    drone, warm, lute = [], [], []
    for bar in range(bars):
        root, tones = chords[bar % 5]
        tones = tones.split()
        b0 = bar * 4
        drone.append((b0, 4, root))
        warm += [(b0, 4, n) for n in tones[:3]]
        order = (0, 1, 2, 3, 2, 1) if bar % 2 else (0, 2, 1, 3)
        step = 0.5 if bar % 2 else 1
        lute += [(b0 + i * step, 2.5, tones[k]) for i, k in enumerate(order)]
    melody = seq("-:20 A4:2 F4:2 C5:2 A4:2 G4:2 E4:2 D4:2 Bb3:2 A3:3 -:1 "
                 "-:4 F4:1 G4:1 A4:2 G4:2 E4:2 F4:1 D4:1 G4:2 F4:3 -:1")
    return render(bpm, beats, [
        (bass, 0.22, drone, "dry"),
        (pad, 0.16, warm, "verb"),
        (lute_string, 0.42, lute, "verb"),
        (lute_string, 0.55, melody, "verb"),
    ])


TRACKS = {"march": march, "boss": boss, "camp": camp}


def main():
    for name in sys.argv[1:] or list(TRACKS):
        x = TRACKS[name]()
        save_ogg(x, OUT / f"{name}.ogg")
        print(f"wrote {OUT / name}.ogg ({len(x) / RATE:.1f}s)")


if __name__ == "__main__":
    main()
