#!/usr/bin/env python3
"""Luli v0.6 layered SFX — pure-python synthesis (sines, glides, noise, simple reverb)."""
import math, wave, struct, random, os

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "audio")
random.seed(42)

def save(name, samples):
    frames = b"".join(struct.pack("<h", max(-32767, min(32767, int(s * 32767)))) for s in samples)
    w = wave.open(os.path.join(OUT, name), "wb")
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes(frames); w.close()
    print("wrote", name, len(samples))

def env_exp(n, tau=0.35):
    return [math.exp(-i / (SR * tau)) for i in range(n)]

def tone(freq, dur, vol=0.7, glide_to=None, harm=0.3, tau=0.3):
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        f = freq if glide_to is None else freq + (glide_to - freq) * (i / n)
        phase += 2 * math.pi * f / SR
        e = math.exp(-i / (SR * tau)) if tau > 0 else 1.0
        out.append(vol * e * (math.sin(phase) + harm * math.sin(2 * phase)))
    return out

def noise(dur, vol=0.5, sweep=None, tau=0.2):
    n = int(SR * dur)
    out = []
    lp = 0.0
    for i in range(n):
        w = random.uniform(-1, 1)
        a = 0.06 if sweep is None else 0.02 + 0.3 * (i / n if sweep == "up" else 1 - i / n)
        lp += a * (w - lp)
        e = math.exp(-i / (SR * tau)) if tau > 0 else 1.0
        out.append(vol * e * lp * 3.0)
    return out

def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, s in enumerate(t):
            out[i] += s
    peak = max(1e-6, max(abs(s) for s in out))
    if peak > 0.95:
        out = [s * 0.95 / peak for s in out]
    return out

def seq(*parts):
    out = []
    for p in parts:
        out.extend(p)
    return out

def delay_reverb(samples, delay_s=0.09, fb=0.32, wet=0.35):
    d = int(SR * delay_s)
    out = list(samples) + [0.0] * d * 4
    for i in range(len(out)):
        src = out[i - d] if i - d >= 0 else 0.0
        dry = samples[i] if i < len(samples) else 0.0
        out[i] = dry + wet * src * fb / max(0.32, fb) * fb + (src * fb if i >= len(samples) else 0.0)
    return out[:int(len(samples) * 1.6)]

# puzzle tap blip (pitch is varied at runtime)
save("sfx_blip.wav", tone(740, 0.09, 0.65, None, 0.25, 0.05))
# puzzle solved: warm arpeggio + reverb tail
arp = []
for f in (523.25, 659.25, 783.99, 1046.5):
    arp.extend(tone(f, 0.16, 0.5, None, 0.3, 0.5))
save("sfx_win.wav", delay_reverb(arp, 0.08, 0.3, 0.3))
# wrong answer: low buzz glide down
save("sfx_fail.wav", tone(170, 0.3, 0.55, 105, 0.5, 0.4))
# enemy alert: two rising chirps
save("sfx_alert.wav", seq(tone(1180, 0.07, 0.5, 1560, 0.2, 0.2), [0.0] * 900, tone(1180, 0.09, 0.55, 1680, 0.2, 0.25)))
# diamond collect: bright shimmering arpeggio
dia = []
for f in (1318.5, 1568.0, 2093.0):
    dia.extend(tone(f, 0.14, 0.42, None, 0.35, 0.5))
save("sfx_diamond.wav", delay_reverb(dia, 0.07, 0.34, 0.32))
# richer jump: airy sweep + body glide
save("sfx_jump.wav", mix(noise(0.22, 0.5, "up", 0.16), tone(290, 0.22, 0.35, 640, 0.15, 0.14)))
# richer land: low thud
save("sfx_land.wav", mix(tone(95, 0.16, 0.8, 55, 0.2, 0.07), noise(0.1, 0.4, "down", 0.05)))
# climb tick: woody knock
save("sfx_climb.wav", mix(tone(1150, 0.05, 0.3, 700, 0.1, 0.02), noise(0.04, 0.35, None, 0.015)))
