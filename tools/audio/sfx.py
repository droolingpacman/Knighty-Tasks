"""Sound effects for Knightly Tasks -> assets/audio/sfx/<name>.wav

Gritty dark fantasy, not chiptune: filtered noise for steel and impacts,
plucked strings (Karplus-Strong) for the lute-like task sounds, inharmonic
bells and metal rings, breathy horns, and a little reverb for the ruined-city
mood. Short and quiet at the edges so they can repeat many times a second.
A phone's speaker plays little below 400 Hz, so a deep sound needs a part above it
too (`smack`, a ring, a brighter horn): check.py says which ones a phone loses.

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


def smack(f=650, dur=0.1, amp=0.5):
    """The middle of a blow, the part of a thud or drum that a phone's speaker can play: struck hide and wood."""
    body = osc("sine", freq_curve(f * 1.25, f, dur), dur) + 0.5 * osc("sine", f * 1.59, dur)
    skin = highpass(lowpass(osc("noise", 0, dur), 2600), 500)
    return (body * 0.5 + skin) * decay(dur, 4 / dur) * amp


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
    return mix(thud(70, 0.2, 0.9), smack(560, 0.13, 0.7), grunt, (ring(840, 0.18, 20, 0.2), 0.01))


def hero_died():
    d = 1.4
    fall = lowpass(osc("noise", 0, d), freq_curve(700, 80, d)) * env(d, 0.01, 0.2, 0.7, 0.8) * 0.6
    fall += osc("sine", freq_curve(98, 41, d), d) * env(d, 0.01, 0.2, 0.6, 0.8) * 0.4
    armor = mix(smack(480, 0.2, 0.7), (ring(610, 0.5, 9, 0.16), 0.02), (smack(620, 0.12, 0.35), 0.3), (ring(830, 0.35, 12, 0.1), 0.31))
    return reverb(mix(thud(55, 0.5, 1.0), fall, armor), 0.7, 0.4)


def boss():
    """Boss approaches: war drum and low horns."""
    return reverb(mix(drum(0.5, 55, 0.85), (drum(0.5, 55, 0.85), 0.28), (horn("D2", 1.3, 0.6, 1900), 0.3),
                      (horn("A2", 1.0, 0.4, 2400), 0.45), (horn("A3", 1.0, 0.32, 2400), 0.45), smack(420, 0.16, 0.6), (smack(420, 0.16, 0.6), 0.28)), 0.8, 0.35)


def boss_windup():
    """A boss draws itself up for its special: a low growl that swells and climbs."""
    d = 0.95
    growl = lowpass(osc("saw", freq_curve(48, 78, d), d) * (0.7 + 0.3 * osc("sine", 27, d)), freq_curve(420, 1700, d)) * env(d, 0.6, 0.05, 0.9, 0.2) * 0.5
    air = lowpass(osc("noise", 0, d), freq_curve(300, 1800, d)) * env(d, 0.7, 0.02, 0.9, 0.15) * 0.16
    return reverb(mix(growl, air), 0.35, 0.2)


def roar():
    """A Trial monster roars: a torn, deep voice that opens and falls away, with a rumble under it."""
    d = 1.15
    rough = 0.6 + 0.4 * osc("saw", 31, d)
    voice = (osc("saw", freq_curve(118, 58, d), d) + osc("saw", freq_curve(125, 61, d), d) * 0.7) * rough
    voice = lowpass(voice, freq_curve(1900, 420, d)) * env(d, 0.09, 0.2, 0.75, 0.5) * 0.4
    breath = highpass(lowpass(osc("noise", 0, d), freq_curve(2600, 700, d)), 250) * env(d, 0.05, 0.25, 0.5, 0.5) * 0.26
    return reverb(mix(voice, breath, thud(40, 0.7, 0.6)), 0.6, 0.3)


def boss_break():
    """Its special is broken: a hard crack, something splitting, and a bright ring over a thud."""
    crack = highpass(osc("noise", 0, 0.12), 1200) * env(0.12, 0.001, 0.04, 0.2, 0.06) * 0.7
    return reverb(mix(thud(70, 0.28, 0.9), crack, (crack * 0.5, 0.07), (ring(1180, 0.6, 7, 0.22), 0.02), (ring(1770, 0.5, 8, 0.12), 0.05)), 0.45, 0.28)


def boss_throw():
    """The knight is thrown: a deep blow, a rush of air and armor hitting the road."""
    air = lowpass(osc("noise", 0, 0.3), freq_curve(2400, 400, 0.3)) * env(0.3, 0.02, 0.1, 0.5, 0.16) * 0.3
    return reverb(mix(thud(48, 0.34, 1.0), smack(520, 0.16, 0.6), air, (thud(130, 0.1, 0.4), 0.24), (ring(520, 0.14, 22, 0.1), 0.25)), 0.35, 0.22)


def boss_failed():
    return reverb(mix(horn("A2", 0.5, 0.45, 1900), horn("A3", 0.5, 0.2, 1900), (horn("F2", 0.9, 0.45, 1700), 0.35),
                      (horn("F3", 0.9, 0.2, 1700), 0.35)), 0.7, 0.35)


def trial():
    """A duel is called: steel rasp, drum and a rising horn."""
    rasp = highpass(lowpass(osc("noise", 0, 0.5), freq_curve(2000, 7000, 0.5)), 1500) * env(0.5, 0.05, 0.1, 0.6, 0.3) * 0.3
    return reverb(mix(rasp, (drum(0.5, 60), 0.4), (horn("D3", 0.5, 0.5), 0.55), (horn("A3", 1.0, 0.5), 0.85)), 0.8, 0.35)


def trial_failed():
    return boss_failed()


# One sound per skill (Sound plays "skill_<id>" on each cast or proc).

def _noise(dur, lo, hi):
    return highpass(lowpass(osc("noise", 0, dur), hi), lo)


def skill_cleave():
    """A wide sweep: a long low swish, a steel ring and a wet chop."""
    return reverb(mix(swish(0.22, 6000, 700, 0.7), (thud(100, 0.18, 0.6), 0.12),
                      (ring(700, 0.3, 12, 0.18), 0.12)), 0.35, 0.25)


def skill_lunge():
    """A thrust: a quick rising rush of air into a hard stab."""
    d = 0.12
    rush = lowpass(osc("noise", 0, d), freq_curve(800, 6000, d)) * env(d, 0.9, 0.02, 0.9, 0.02) * 0.5
    stab = mix(thud(130, 0.12, 0.9), highpass(osc("noise", 0, 0.03), 3000) * decay(0.03, 80) * 0.5)
    return reverb(mix(rush, (stab, d), (ring(1100, 0.2, 18, 0.15), d)), 0.3, 0.2)


def skill_heavy_blow():
    """A ground-shaking smash: a deep thud, the crack of the ground, rumble and a few stones."""
    rumble = lowpass(osc("noise", 0, 0.5), freq_curve(600, 80, 0.5)) * decay(0.5, 7) * 0.6
    stones = mix(*[(smack(f, 0.07, a), at) for f, a, at in ((900, 0.3, 0.09), (700, 0.24, 0.16), (1050, 0.16, 0.24))])
    return reverb(mix(thud(55, 0.35, 0.9), smack(430, 0.2, 0.9), rumble, stones), 0.4, 0.3)


def skill_thrown_dagger():
    """A light flick of steel through the air and a small thunk."""
    return reverb(mix(swish(0.1, 7000, 2500, 0.4), (thud(190, 0.08, 0.5), 0.1), (ring(1600, 0.15, 24, 0.1), 0.1)), 0.2, 0.15)


def skill_second_wind():
    """A gust and a rising breath of air, with a soft chime."""
    d = 0.8
    gust = lowpass(osc("noise", 0, d), freq_curve(400, 3000, d)) * env(d, 0.35, 0.1, 0.7, 0.3) * 0.4
    return reverb(mix(gust, (chime(["E4", "B4", "E5"], 0.09, 0.7, "bell", 0.3, 4), 0.25)), 0.6, 0.35)


def skill_whirlwind():
    """Four turns of a heavy blade, each swish quicker and louder than the last."""
    return reverb(mix(*[(swish(0.13, 4200 + i * 900, 1300, 0.28 + i * 0.07), i * 0.14) for i in range(4)],
                      (ring(950, 0.3, 10, 0.12), 0.46)), 0.35, 0.2)


def skill_shoulder_bash():
    """Armor rammed into a body: a deep thud and a short clank."""
    return reverb(mix((thud(85, 0.22, 0.9), 0.05), (thud(170, 0.1, 0.4), 0.05), (ring(620, 0.2, 18, 0.14), 0.06)), 0.25, 0.15)


def skill_vigil():
    """The watch begins: a low candle-warm bell."""
    return reverb(bell(392, 1.0, 3.5, 0.35), 0.6, 0.35)


def skill_battle_cry():
    """A roar: a growling horn blast with a drum hit."""
    d = 0.6
    growl = lowpass(osc("saw", 110 * (1 + 0.03 * np.sin(2 * np.pi * 30 * t_axis(d))), d), 1900) \
        * env(d, 0.03, 0.1, 0.8, 0.3) * 0.35
    return reverb(mix(drum(0.4, 60, 0.7), smack(480, 0.14, 0.5), growl, (horn("A2", 0.6, 0.4, 2200), 0.02), (horn("A3", 0.6, 0.2, 2200), 0.02)), 0.6, 0.35)


def skill_rend():
    """Armor split in one blow: a short harsh scrape and a cracking clang."""
    d = 0.25
    scrape = _noise(d, 1500, 6000) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 70 * t_axis(d)))) \
        * env(d, 0.02, 0.05, 0.7, 0.1) * 0.4
    return reverb(mix(scrape, (thud(80, 0.25, 1.0), 0.02), (ring(620, 0.5, 8, 0.3), 0.02),
                      (ring(1480, 0.3, 14, 0.15), 0.03)), 0.45, 0.3)


def skill_riposte():
    """A parry: a bright clash and a quick counter-swish."""
    return mix(ring(1800, 0.25, 16, 0.3), highpass(osc("noise", 0, 0.03), 4000) * decay(0.03, 90) * 0.4,
               (swish(0.08, 8000, 2500, 0.4), 0.09))


def skill_battle_tempo():
    """A beat of the war drum: two quick low taps, the sticks heard on the hide."""
    return reverb(mix(drum(0.18, 95, 0.4), smack(720, 0.08, 0.5), (drum(0.22, 75, 0.5), 0.11), (smack(560, 0.11, 0.7), 0.11)), 0.25, 0.15)


def skill_breakthrough():
    """A charge: boots and armor picking up speed under a rush of air, into one blunt crash."""
    d = 0.3
    rush = lowpass(osc("noise", 0, d), freq_curve(500, 3200, d)) * env(d, 0.2, 0.03, 0.8, 0.07) * 0.4
    steps = mix(*[(thud(120, 0.07, 0.35 + 0.1 * i), i * 0.075) for i in range(3)])
    return reverb(mix(rush, steps, (thud(80, 0.22, 0.8), 0.22), (ring(740, 0.2, 18, 0.12), 0.23)), 0.3, 0.2)


def skill_moon_flurry():
    """One draw, a held breath, then the cuts open one after another (Combat's "beat" and CUT_GAP) and the last bites."""
    draw = mix(swish(0.16, 9000, 1800, 0.55), (ring(2100, 0.5, 9, 0.12), 0.02))
    cuts = mix(*[(swish(0.06, 8000 + 300 * i, 3000, 0.28), i * 0.08) for i in range(6)])
    last = mix(swish(0.1, 7000, 1500, 0.5), thud(85, 0.2, 0.7), (chime(["A5", "E6"], 0.05, 0.6, "bell", 0.22, 5), 0.01))
    return reverb(mix(draw, (cuts, 0.3), (last, 0.78)), 0.5, 0.3)


def skill_frenzy():
    """Fury let loose: two heavy heartbeats under a rough, rising growl."""
    beats = mix(thud(62, 0.2, 0.9), smack(430, 0.12, 0.5), (thud(74, 0.22, 1.0), 0.17), (smack(500, 0.13, 0.6), 0.17))
    d = 0.5
    growl = lowpass(osc("saw", freq_curve(85, 150, d) * (1 + 0.04 * np.sin(2 * np.pi * 27 * t_axis(d))), d), 2100) \
        * env(d, 0.06, 0.1, 0.8, 0.2) * 0.3
    return reverb(mix(beats, growl), 0.4, 0.25)


def skill_moonwell():
    """Water and moonlight: drops into a pool, a soft rising chord."""
    drops = mix(*[(osc("sine", freq_curve(1800 - i * 200, 600, 0.06), 0.06) * decay(0.06, 50) * 0.3, i * 0.11)
                  for i in range(4)])
    return reverb(mix(drops, (chime(["D5", "A5", "D6"], 0.12, 0.9, "bell", 0.25, 3), 0.1)), 0.7, 0.4)


def skill_full_moon():
    """The moon is full: one clear, soft bell with a glassy fifth over it."""
    return reverb(mix(bell(587, 1.0, 3.5, 0.3), (bell(880, 0.9, 4.0, 0.18), 0.09)), 0.7, 0.4)


def skill_ember_wave():
    """A wave of fire let go along the road: a low sweep, then a roar that rolls away."""
    d = 0.8
    roar = lowpass(osc("noise", 0, d), freq_curve(1900, 350, d)) * env(d, 0.08, 0.15, 0.7, 0.5) * 0.6
    crackle = highpass(osc("noise", 0, d), 3000) * (rng.random(int(d * RATE)) > 0.996) * 1.5
    return reverb(mix(roar, crackle, (thud(60, 0.3, 0.7), 0.05)), 0.5, 0.3)


def skill_bloodrite():
    """A blood rite: a low heartbeat under a dark ringing note."""
    beat = mix(thud(50, 0.16, 0.9), (thud(45, 0.16, 0.7), 0.18))
    return reverb(mix(beat, (bell(233, 1.0, 3, 0.3), 0.05), (ring(466, 0.6, 6, 0.1), 0.05)), 0.6, 0.35)


def skill_cinderbrand():
    """The blade takes more heat: a soft breath of fire and one small tick of hot metal."""
    d = 0.35
    breath = lowpass(osc("noise", 0, d), freq_curve(500, 1800, d)) * env(d, 0.12, 0.05, 0.7, 0.18) * 0.35
    return reverb(mix(breath, (ring(1750, 0.12, 28, 0.08), 0.16)), 0.3, 0.2)


def skill_heartfire():
    """A blade driven home: a short thrust of air, a dull stab and a hiss that stays in the wound."""
    d = 0.4
    hiss = highpass(osc("noise", 0, d), 3500) * env(d, 0.02, 0.08, 0.4, 0.28) * 0.2
    return reverb(mix(swish(0.08, 6000, 1500, 0.45), (thud(95, 0.2, 0.9), 0.06), (hiss, 0.08)), 0.35, 0.2)


def ember_burst():
    """Heartfire's ember goes off: a deep thump with a short burst of flame and crackle."""
    d = 0.5
    fire = lowpass(osc("noise", 0, d), freq_curve(3200, 300, d)) * env(d, 0.01, 0.1, 0.55, 0.35) * 0.55
    crackle = highpass(osc("noise", 0, d), 3000) * (rng.random(int(d * RATE)) > 0.996) * 1.2
    return reverb(mix(thud(58, 0.35, 1.0), fire, (crackle, 0.05)), 0.45, 0.3)


def skill_cinder_step():
    """He goes up in embers: a soft catch of flame, then a long streak of fire racing off."""
    d = 0.7
    streak = lowpass(osc("noise", 0, d), freq_curve(700, 4200, d)) * env(d, 0.12, 0.1, 0.7, 0.35) * 0.45
    crackle = highpass(osc("noise", 0, d), 3500) * (rng.random(int(d * RATE)) > 0.995) * 1.1
    return reverb(mix((thud(70, 0.16, 0.5), 0.0), streak, (crackle, 0.05)), 0.45, 0.3)


def cinder_burst():
    """Cinder Step ends: a low thump and a fan of fire thrown out over the road, falling away in crackle."""
    d = 0.6
    fan = lowpass(osc("noise", 0, d), freq_curve(2600, 250, d)) * env(d, 0.01, 0.12, 0.5, 0.42) * 0.55
    crackle = highpass(osc("noise", 0, d), 3000) * (rng.random(int(d * RATE)) > 0.995) * 1.1
    return reverb(mix(thud(52, 0.32, 0.95), fan, (crackle, 0.12)), 0.45, 0.3)


def skill_void_rend():
    """The air cut open: a slow blade, a long tearing drop, and a low hum left hanging in the tear."""
    d = 0.45
    tear = lowpass(osc("noise", 0, d), freq_curve(5500, 300, d)) * env(d, 0.01, 0.1, 0.6, 0.28) * 0.5
    hum = osc("sine", freq_curve(58, 72, 0.9), 0.9) * env(0.9, 0.2, 0.1, 0.8, 0.3) * 0.35
    return reverb(mix(swish(0.1, 5000, 900, 0.4), (tear, 0.04), (hum, 0.1), (ring(311, 0.6, 6, 0.1), 0.05)), 0.6, 0.3)


def void_close():
    """The tear slams shut: a snatch of air sucked in, then a boom with a crack on top."""
    d = 0.16
    suck = lowpass(osc("noise", 0, d), freq_curve(500, 5000, d)) * np.linspace(0, 1, int(d * RATE)) ** 2 * 0.4
    sub = osc("sine", freq_curve(85, 32, 0.6), 0.6) * decay(0.6, 5) * 0.8
    return reverb(mix(suck, (thud(48, 0.4, 1.0), 0.14), (sub, 0.14), (smack(520, 0.18, 0.9), 0.14), (ring(830, 0.45, 8, 0.2), 0.14)), 0.6, 0.35)


def skill_black_sun():
    """A black sun opens: a low chord that sinks and swells while everything is drawn toward it."""
    d = 2.0
    drone = sum(osc("sine", note_hz(nn) * freq_curve(1.0, 0.89, d) * (1 + 0.004 * np.sin(2 * np.pi * 4 * t_axis(d) + i)), d)
                for i, nn in enumerate(("D2", "A2", "D#3", "D4", "A4", "D#5")))
    drone = drone * env(d, 0.5, 0.2, 0.9, 0.3) * 0.16
    wind = lowpass(osc("noise", 0, d), freq_curve(250, 1600, d)) * np.linspace(0.1, 1, int(d * RATE)) ** 2 * 0.3
    return reverb(mix((thud(50, 0.3, 0.6), 0.0), drone, wind), 0.6, 0.3)


def sun_fall():
    """The black sun comes down: one deep blow, and the light closing over it."""
    sub = osc("sine", freq_curve(75, 26, 0.9), 0.9) * decay(0.9, 4) * 0.9
    d = 0.4
    crack = lowpass(osc("noise", 0, d), freq_curve(4000, 250, d)) * env(d, 0.005, 0.08, 0.4, 0.28) * 0.5
    return reverb(mix(thud(42, 0.5, 1.0), sub, crack, smack(440, 0.25, 0.8), (ring(466, 0.8, 5, 0.22), 0.05)), 0.8, 0.4)


def skill_abyssal_pact():
    """A pact sealed: a dark descending choir of tones and a heavy pulse."""
    d = 1.0
    choir = sum(osc("sine", note_hz(nn) * (1 + 0.006 * np.sin(2 * np.pi * 5 * t_axis(d) + i)), d)
                for i, nn in enumerate(("D3", "F3", "G#3", "C4", "F4", "G#4", "C5")))
    choir = lowpass(choir * freq_curve(1, 0.85, d), 2400) * env(d, 0.15, 0.2, 0.7, 0.4) * 0.2
    return reverb(mix(choir, thud(48, 0.4, 0.8), smack(420, 0.16, 0.4), (thud(48, 0.4, 0.5), 0.45), (smack(420, 0.16, 0.3), 0.45)), 0.8, 0.4)


def skill_void_heart():
    """The void heart beats once under a big hit: a soft, low double thump with a dull knock in it."""
    deep = lowpass(mix(thud(44, 0.18, 0.7), (thud(38, 0.2, 0.5), 0.17)), 240)
    return reverb(mix(deep, lowpass(mix(smack(460, 0.12, 0.6), (smack(410, 0.14, 0.45), 0.17)), 1300)), 0.3, 0.2)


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
    """Can't do that: a dull double knock on wood."""
    return mix(knock(140, 0.1, 0.5), smack(520, 0.07, 0.5), (knock(120, 0.12, 0.45), 0.09), (smack(430, 0.09, 0.5), 0.09))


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


def hoot():
    """Alistair says hello: two soft, round notes, the second longer and falling a little."""
    def note(f0, f1, dur, amp):
        t = t_axis(dur)
        f = np.interp(t, [0, 0.05, dur], [f0 * 0.93, f0, f1]) * (1 + 0.008 * np.sin(2 * np.pi * 7 * t))
        tone = osc("sine", f, dur) + 0.12 * osc("sine", f * 2, dur)
        breath = lowpass(highpass(osc("noise", 0, dur), 300), 900) * 0.08
        return (tone + breath) * env(dur, a=0.05, d=0.08, s=0.8, r=dur * 0.4) * amp
    return reverb(mix(note(430, 420, 0.17, 0.4), (note(415, 370, 0.42, 0.5), 0.24)), 0.5, 0.25)


def wings():
    """An owl coming down: four soft wing beats, slower as it lands."""
    parts = []
    for at, amp in ((0.0, 0.5), (0.17, 0.6), (0.36, 0.55), (0.58, 0.4)):
        d = 0.15
        beat = lowpass(highpass(osc("noise", 0, d), 120), 900) * env(d, a=0.05, d=0.05, s=0.4, r=0.05) * amp
        parts.append((beat, at))
    return mix(parts[0][0], *parts[1:])


def campfire():
    """The camp's fire, looped (LOOPS): a low breathing roar, with crackles and now and then a loud snap."""
    dur = 12.0
    t = t_axis(dur)
    out = lowpass(osc("noise", 0, dur), 260) * (0.7 + 0.3 * np.sin(2 * np.pi * t * 3 / dur) * np.sin(2 * np.pi * t * 7 / dur)) * 0.5
    for i in range(130):
        loud = 0.9 if i % 13 == 0 else rng.uniform(0.08, 0.35)
        d = rng.uniform(0.006, 0.03) * (2 if loud > 0.5 else 1)
        snap = highpass(lowpass(osc("noise", 0, d), rng.uniform(2500, 7000)), 700) * decay(d, 4 / d) * loud
        at = int(rng.uniform(0, dur - 0.1) * RATE)
        out[at:at + len(snap)] += snap
    return out


LOOPS = ("campfire",)  # These run on without a gap: no fades at the ends, nothing trimmed.
SOUNDS = {name: fn for name, fn in list(globals().items())
          if callable(fn) and fn.__module__ == __name__ and name not in
          ("swish", "thud", "ring", "chime", "horn", "drum", "main", "string", "bell", "knock", "smack", "_voice", "_noise")}


def main():
    names = sys.argv[1:] or list(SOUNDS)
    for name in names:
        x = np.asarray(SOUNDS[name](), dtype=float)
        if name in LOOPS:
            save_wav(x, OUT / f"{name}.wav", peak=0.8)
            continue
        x = fade(x)
        # Trim trailing near-silence left by reverb tails.
        loud = np.nonzero(np.abs(x) > 0.002 * np.max(np.abs(x)))[0]
        x = fade(x[:loud[-1] + 1], 0.0, 0.02) if len(loud) else x
        save_wav(x, OUT / f"{name}.wav", peak=0.8)
    print(f"wrote {len(names)} effects to {OUT}")


if __name__ == "__main__":
    main()
