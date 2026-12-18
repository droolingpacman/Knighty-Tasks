"""Sound effects for Knightly Tasks -> assets/audio/sfx/<name>.wav

Gritty dark fantasy, not chiptune: filtered noise for steel and impacts,
plucked strings (Karplus-Strong) for the lute-like task sounds, inharmonic
bells and metal rings, breathy horns, and a little reverb for the ruined-city
mood. Short and quiet at the edges so they can repeat many times a second.

    python3 tools/audio/sfx.py            # write every effect
    python3 tools/audio/sfx.py hit crit   # just these
"""
import sys
from pathlib import Path

import numpy as np

from synth import (RATE, rng, decay, echo, env, fade, freq_curve, highpass, lowpass, mix, note_hz, osc,
                   reverb, save_wav, t_axis)

OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "sfx"


def swish(dur=0.12, f0=6000, f1=1500, amp=0.5):
    """Air cut by a blade: band of noise sweeping down."""
    n = osc("noise", 0, dur)
    sweep = freq_curve(f0, f1, dur)
    return highpass(lowpass(n, sweep), 400) * np.sin(np.pi * t_axis(dur) / dur) ** 1.5 * amp


def thud(f=90, dur=0.18, amp=1.0):
    """Body impact: a pitched-down sine knock plus a noise slap."""
    body = osc("sine", freq_curve(f * 2.2, f, dur), dur) * decay(dur, 22)
    slap = lowpass(osc("noise", 0, 0.05), 1800) * decay(0.05, 60)
    return mix(body * amp, slap * 0.7 * amp)


def ring(f, dur=0.5, k=7.0, amp=0.3):
    """Metallic ring: inharmonic partials decaying."""
    t = dur
    parts = [osc("sine", f * m, t) * decay(t, k * (1 + i * 0.6)) * g
             for i, (m, g) in enumerate(((1, 1), (2.76, 0.5), (5.4, 0.25), (8.93, 0.12)))]
    return sum(parts) * amp


def string(f, dur=0.8, damp=0.996, bright=0.5):
    """Plucked string (Karplus-Strong): a lute or harp note."""
    period = max(int(RATE / f), 2)
    n = int(dur * RATE)
    buf = lowpass(rng.uniform(-1, 1, period), 2000 + 6000 * bright)
    out = np.empty(n)
    for i in range(n):
        j = i % period
        out[i] = buf[j]
        buf[j] = damp * 0.5 * (buf[j] + buf[(j + 1) % period])
    return highpass(out, 60)


def bell(f, dur=1.0, k=4.0, amp=0.4):
    """Bell: inharmonic partials, the high ones dying first."""
    parts = ((0.5, 0.35), (1.0, 1.0), (1.19, 0.5), (1.56, 0.35), (2.0, 0.45), (2.66, 0.25), (3.01, 0.2))
    return sum(osc("sine", f * m, dur) * decay(dur, k * (0.6 + m * 0.5)) * g for m, g in parts) * amp / 2


def chime(notes, step=0.07, dur=0.6, kind="string", amp=0.5, k=6.0):
    """A run of notes: plucked strings by default, or bells."""
    def voice(n):
        f = note_hz(n)
        if kind == "bell":
            return bell(f, dur, k, amp)
        return string(f, dur, 0.997 - k * 0.0004) * amp
    return mix(*[(voice(n), i * step) for i, n in enumerate(notes)])


def knock(f=180, dur=0.08, amp=0.6):
    """Wood or leather: a short damped resonance on a noise tap."""
    tap = lowpass(osc("noise", 0, 0.012), 3000) * decay(0.012, 200)
    body = osc("sine", freq_curve(f * 1.3, f, dur), dur) * decay(dur, 45)
    return mix(tap * 0.6, body) * amp


def horn(note, dur=0.9, amp=0.5, bright=1400):
    f = note_hz(note)
    vib = f * (1 + 0.006 * np.sin(2 * np.pi * 5 * t_axis(dur)))
    # Brass: a few harmonics through a soft filter, plus breath noise.
    tone = sum(osc("sine", vib * h, dur) / h ** 1.1 for h in range(1, 8)) + osc("sine", vib / 2, dur) * 0.3
    breath = lowpass(osc("noise", 0, dur), bright * 1.5) * 0.06
    return lowpass(tone + breath, bright) * env(dur, a=0.08, d=0.2, s=0.7, r=0.3) * amp


def drum(dur=0.4, f=60, amp=1.0):
    return mix(osc("sine", freq_curve(f * 2.5, f, dur), dur) * decay(dur, 9) * amp,
               lowpass(osc("noise", 0, 0.12), 900) * decay(0.12, 30) * 0.5 * amp)


# --- Battle --------------------------------------------------------------------

def hit():
    return mix(swish(0.09, 7000, 2000, 0.35), (thud(110, 0.14, 0.8), 0.045),
               (highpass(osc("noise", 0, 0.04), 2500) * decay(0.04, 70) * 0.35, 0.045))


def crit():
    return reverb(mix(swish(0.11, 9000, 1500, 0.5), (thud(80, 0.22, 1.0), 0.05),
                      (ring(1250, 0.35, 10, 0.35), 0.05)), 0.3, 0.25)


def kill():
    """Enemy collapses: a low groan of noise falling away."""
    d = 0.45
    groan = lowpass(osc("noise", 0, d), freq_curve(1400, 120, d)) * decay(d, 5)
    tone = osc("sine", freq_curve(160, 55, d), d) * decay(d, 6) * 0.5
    return reverb(mix(groan, tone), 0.35, 0.25)


def hero_hit():
    grunt = lowpass(osc("noise", 0, 0.14), freq_curve(900, 250, 0.14)) * decay(0.14, 18) * 0.5
    return mix(thud(70, 0.2, 1.0), grunt, (ring(420, 0.15, 25, 0.12), 0.01))


def hero_died():
    d = 1.4
    fall = lowpass(osc("noise", 0, d), freq_curve(700, 80, d)) * env(d, 0.01, 0.2, 0.7, 0.8) * 0.6
    fall += osc("sine", freq_curve(98, 41, d), d) * env(d, 0.01, 0.2, 0.6, 0.8) * 0.4
    return reverb(mix(thud(55, 0.5, 1.0), fall), 0.7, 0.4)


def boss():
    """Boss approaches: war drum and a low horn."""
    return reverb(mix(drum(0.5, 55), (drum(0.5, 55), 0.28), (horn("D2", 1.3, 0.6, 900), 0.3),
                      (horn("A2", 1.0, 0.35, 1100), 0.45)), 0.8, 0.35)


def boss_failed():
    return reverb(mix(horn("A2", 0.5, 0.45, 800), (horn("F2", 0.9, 0.45, 700), 0.35)), 0.7, 0.35)


def trial():
    """A duel is called: steel rasp, drum and a rising horn."""
    rasp = highpass(lowpass(osc("noise", 0, 0.5), freq_curve(2000, 7000, 0.5)), 1500) * env(0.5, 0.05, 0.1, 0.6, 0.3) * 0.3
    return reverb(mix(rasp, (drum(0.5, 60), 0.4), (horn("D3", 0.5, 0.5), 0.55), (horn("A3", 1.0, 0.5), 0.85)), 0.8, 0.35)


def trial_failed():
    return boss_failed()


def skill_slash():
    return reverb(mix(swish(0.16, 9000, 900, 0.7), (ring(900, 0.4, 9, 0.25), 0.08), (thud(90, 0.2, 0.7), 0.1)),
                  0.4, 0.3)


def skill_burst():
    """Arcane blast: a bright rising zap into a boom."""
    d = 0.18
    zap = highpass(lowpass(osc("noise", 0, d), freq_curve(600, 7000, d)), 300) * env(d, 0.1, 0.02, 0.9, 0.02) * 0.4
    boom = lowpass(osc("noise", 0, 0.6), freq_curve(3000, 150, 0.6)) * decay(0.6, 6)
    return reverb(mix(zap, (boom, d), (osc("sine", freq_curve(120, 40, 0.5), 0.5) * decay(0.5, 7), d)), 0.6, 0.35)


def skill_aura():
    """A buff: shimmering chord swelling up."""
    d = 0.9
    chord = sum(osc("sine", note_hz(n) * (1 + 0.004 * np.sin(2 * np.pi * 6 * t_axis(d) + i)), d)
                + osc("sine", note_hz(n) * 2.01, d) * 0.3 for i, n in enumerate(("D4", "A4", "D5", "F5")))
    sparkle = highpass(osc("noise", 0, d), 6000) * 0.15
    return reverb((chord * 0.25 + sparkle) * env(d, 0.25, 0.2, 0.7, 0.4), 0.7, 0.4)


def heal():
    return reverb(chime(["A4", "C#5", "E5", "A5"], 0.07, 0.8, "bell", 0.4, 4), 0.6, 0.35)


def promoted():
    """Fanfare: horns rising to a held major chord over a drum roll."""
    roll = mix(*[(drum(0.2, 70, 0.4 + 0.05 * i), i * 0.07) for i in range(8)])
    seq = mix((horn("D3", 0.3, 0.45), 0.55), (horn("A3", 0.3, 0.45), 0.8),
              (horn("D4", 1.4, 0.4), 1.05), (horn("F#4", 1.4, 0.3), 1.05), (horn("A4", 1.4, 0.3), 1.05))
    return reverb(mix(roll, seq, (ring(1760, 1.2, 3, 0.15), 1.05)), 0.8, 0.35)


def stage_clear():
    return reverb(chime(["D3", "A3", "D4", "F4", "A4"], 0.06, 0.9, "string", 0.45, 3), 0.5, 0.3)


def level_up():
    """Hero level up: a quick rising arpeggio with a bright bell on top, lighter than a promotion."""
    run = chime(["G4", "B4", "D5", "G5"], 0.06, 0.7, "string", 0.4, 3)
    return reverb(mix(run, (bell(1568, 0.9, 3.5, 0.3), 0.2), (ring(2349, 0.6, 6, 0.12), 0.22)), 0.6, 0.3)


def coin():
    """Coins: two small metal clinks."""
    return mix(ring(2600, 0.18, 22, 0.3), (ring(3300, 0.25, 18, 0.25), 0.05))


# --- Menus ---------------------------------------------------------------------

def click():
    """Buttons: a soft leather-and-wood tap."""
    return knock(320, 0.05, 0.6)


def task_check():
    """Checking off a real-life task: a warm, satisfying two-note pluck."""
    return reverb(chime(["G3", "D4", "G4"], 0.05, 0.9, "string", 0.55, 3), 0.4, 0.25)


def task_uncheck():
    return chime(["D4", "G3"], 0.05, 0.35, "string", 0.35, 10)


def chest():
    """Daily chest: lid creak, thunk, glittering arpeggio."""
    # Creak: a slowly rising, rough resonance on friction noise.
    grain = osc("noise", 0, 0.3) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * freq_curve(40, 70, 0.3).cumsum() / RATE)))
    creak = lowpass(highpass(grain, 300), 1400) * env(0.3, 0.02, 0.05, 0.6, 0.05) * 0.35
    glitter = chime(["D5", "F#5", "A5", "D6", "F#6"], 0.05, 0.7, "bell", 0.3, 5)
    return reverb(mix(creak, (thud(100, 0.15, 0.8), 0.22), (glitter, 0.3)), 0.6, 0.35)


def summon():
    """A pull: a rising whoosh."""
    d = 0.4
    w = lowpass(osc("noise", 0, d), freq_curve(300, 5000, d)) * env(d, 0.25, 0.05, 0.8, 0.1) * 0.5
    return reverb(w, 0.4, 0.3)


def summon_rare():
    """A high-grade drop: bell and sparkle."""
    return reverb(mix(bell(880, 1.4, 2.5, 0.5), (chime(["A5", "C#6", "E6", "A6"], 0.06, 0.8, "bell", 0.25, 4), 0.05)),
                  0.8, 0.4)


def upgrade():
    """Level up a stat or enhance an item: a short hammer on an anvil."""
    return mix(ring(1500, 0.3, 14, 0.3), thud(160, 0.08, 0.3))


def merge():
    return mix(ring(700, 0.25, 12, 0.3), (ring(1050, 0.4, 9, 0.3), 0.08), (thud(120, 0.1, 0.4), 0.08))


def awaken():
    d = 0.8
    rise = lowpass(osc("noise", 0, d), freq_curve(400, 6000, d)) * env(d, 0.5, 0.1, 0.8, 0.2) * 0.35
    hum = osc("sine", freq_curve(220, 440, d), d) * env(d, 0.4, 0.1, 0.8, 0.3) * 0.2
    return reverb(mix(rise, hum, (bell(660, 1.2, 3, 0.5), 0.6)), 0.8, 0.4)


def equip():
    return mix(highpass(osc("noise", 0, 0.06), 3000) * decay(0.06, 50) * 0.3, (ring(600, 0.2, 18, 0.25), 0.02))


def unlock():
    """Outfit unlocked: a bright little fanfare."""
    return reverb(mix(chime(["D4", "A4", "D5", "F#5", "A5"], 0.07, 1.0, "string", 0.4, 2),
                      (bell(1175, 1.0, 3, 0.3), 0.3)), 0.6, 0.35)


def deny():
    """Can't do that: a dull double knock."""
    return mix(knock(140, 0.1, 0.7), (knock(120, 0.12, 0.6), 0.09))


def _voice(points, dur, bright=2400, purr=0.0):
    """A small cat's voice: a reedy tone gliding through `points` [(t, hz)], shaped
    by a nasal formant, with a little vibrato (and optional trill)."""
    t = t_axis(dur)
    f = np.interp(t, [p[0] for p in points], [p[1] for p in points])
    f = f * (1 + 0.012 * np.sin(2 * np.pi * 6.5 * t))
    tone = osc("saw", f, dur) * 0.6 + osc("sine", f, dur) * 0.4
    tone = highpass(lowpass(tone, bright), 450)
    if purr:
        tone *= 1 - purr * (0.5 + 0.5 * np.sin(2 * np.pi * 28 * t))
    return tone


def meow():
    """A cat beside the road: a small, soft "mew"."""
    dur = 0.42
    v = _voice([(0, 560), (0.13, 860), (0.3, 700), (dur, 520)], dur)
    return reverb(v * env(dur, a=0.04, d=0.1, s=0.75, r=0.16) * 0.55, 0.25, 0.15)


def mrrp():
    """A startled cat: a quick rising trill."""
    dur = 0.2
    v = _voice([(0, 420), (0.12, 900), (dur, 980)], dur, bright=3000, purr=0.7)
    return reverb(v * env(dur, a=0.01, d=0.05, s=0.8, r=0.06) * 0.6, 0.2, 0.12)


SOUNDS = {name: fn for name, fn in list(globals().items())
          if callable(fn) and fn.__module__ == __name__ and name not in
          ("swish", "thud", "ring", "chime", "horn", "drum", "main", "string", "bell", "knock", "_voice")}


def main():
    names = sys.argv[1:] or list(SOUNDS)
    for name in names:
        x = fade(np.asarray(SOUNDS[name](), dtype=float))
        # Trim trailing near-silence left by reverb tails.
        loud = np.nonzero(np.abs(x) > 0.002 * np.max(np.abs(x)))[0]
        x = fade(x[:loud[-1] + 1], 0.0, 0.02) if len(loud) else x
        save_wav(x, OUT / f"{name}.wav", peak=0.8)
    print(f"wrote {len(names)} effects to {OUT}")


if __name__ == "__main__":
    main()
