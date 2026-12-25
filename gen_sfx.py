#!/usr/bin/env python3
"""Procedural SFX for Luli v0.3 — pure stdlib synthesis, 22050 Hz mono 16-bit WAV."""
import math, random, struct, wave, os

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "audio")
os.makedirs(OUT, exist_ok=True)
random.seed(42)

def save(name, samples):
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        frames = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples)
        w.writeframes(frames)
    print(name, len(samples) / SR, "s")

def noise(n):
    return [random.uniform(-1.0, 1.0) for _ in range(n)]

def lowpass(x, win):
    if win <= 1: return x[:]
    out, acc = [], 0.0
    buf = [0.0] * win
    for i, v in enumerate(x):
        acc += v - buf[i % win]; buf[i % win] = v
        out.append(acc / win)
    return out

def env_exp(n, tau, attack=0.0):
    out = []
    for i in range(n):
        t = i / SR
        a = 1.0 if attack <= 0 else min(1.0, t / attack)
        out.append(a * math.exp(-t / tau))
    return out

def mix(*tracks):
    n = max(len(t) for t in tracks)
    return [sum(t[i] if i < len(t) else 0.0 for t in tracks) for i in range(n)]

def sine_glide(n, f0, f1, curve="exp"):
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        f = f0 * (f1 / f0) ** t if curve == "exp" else f0 + (f1 - f0) * t
        phase += 2 * math.pi * f / SR
        out.append(math.sin(phase))
    return out

# --- gunshot: crack + thump
n = int(0.28 * SR)
nz = lowpass(noise(n), 3)
e1 = env_exp(n, 0.045)
crack = [nz[i] * e1[i] * 0.9 for i in range(n)]
thump_g = sine_glide(n, 130, 55)
e2 = env_exp(n, 0.09)
thump = [thump_g[i] * e2[i] * 0.7 for i in range(n)]
save("sfx_shot.wav", mix(crack, thump))

# --- footsteps (two variants)
for name, win in (("sfx_step1.wav", 26), ("sfx_step2.wav", 34)):
    n = int(0.07 * SR)
    nz = lowpass(noise(n), win)
    e = env_exp(n, 0.02)
    save(name, [nz[i] * e[i] * 0.55 for i in range(n)])

# --- jump: soft rising whoosh-tone
n = int(0.18 * SR)
g = sine_glide(n, 260, 640)
e = env_exp(n, 0.07, attack=0.015)
save("sfx_jump.wav", [g[i] * e[i] * 0.32 for i in range(n)])

# --- land: dull thud
n = int(0.10 * SR)
nz = lowpass(noise(n), 30)
e = env_exp(n, 0.03)
s = sine_glide(n, 95, 60)
save("sfx_land.wav", mix([nz[i] * e[i] * 0.5 for i in range(n)], [s[i] * e[i] * 0.4 for i in range(n)]))

# --- enemy death pop
n = int(0.25 * SR)
g = sine_glide(n, 300, 45)
e = env_exp(n, 0.06)
nz = lowpass(noise(n), 8)
save("sfx_pop.wav", mix([g[i] * e[i] * 0.65 for i in range(n)], [nz[i] * e[i] * 0.3 for i in range(n)]))

# --- spider hiss
n = int(0.5 * SR)
raw = noise(n)
lp = lowpass(raw, 40)
hp = [raw[i] - lp[i] for i in range(n)]
out = []
for i in range(n):
    t = i / SR
    am = 0.7 + 0.3 * math.sin(2 * math.pi * 22 * t)
    env = min(1.0, t / 0.06) * math.exp(-t / 0.22)
    out.append(hp[i] * am * env * 0.30)
save("sfx_hiss.wav", out)

# --- ghost wail
n = int(1.3 * SR)
out, phase = [], 0.0
for i in range(n):
    t = i / SR
    if t < 0.45: f = 520 * (860 / 520) ** (t / 0.45)
    else: f = 860 * (420 / 860) ** ((t - 0.45) / 0.85)
    phase += 2 * math.pi * f / SR
    am = 0.75 + 0.25 * math.sin(2 * math.pi * 5.5 * t)
    env = min(1.0, t / 0.12) * min(1.0, max(0.0, (1.3 - t) / 0.35))
    out.append((math.sin(phase) + 0.3 * math.sin(2 * phase)) * am * env * 0.26)
save("sfx_wail.wav", out)

# --- splash
n = int(0.5 * SR)
raw = noise(n)
out, win = [], 4.0
lp = lowpass(raw, 6)
lp2 = lowpass(raw, 60)
for i in range(n):
    t = i / SR
    w = t / 0.5
    src = lp[i] * (1 - w) + lp2[i] * w
    env = min(1.0, t / 0.05) * math.exp(-t / 0.16)
    out.append(src * env * 0.6)
save("sfx_splash.wav", out)

# --- box scrape (loopable)
n = int(0.9 * SR)
nz = lowpass(noise(n), 46)
out = []
for i in range(n):
    t = i / SR
    am = 0.8 + 0.2 * math.sin(2 * math.pi * 7 * t)
    out.append(nz[i] * am * 0.5)
# crossfade ends for a clean loop
m = int(0.08 * SR)
for i in range(m):
    k = i / m
    out[i] = out[i] * k + out[n - m + i] * (1 - k)
save("sfx_scrape.wav", out[: n - m])

# --- level-complete music-box sting
n = int(1.5 * SR)
out = [0.0] * n
for j, (f, start) in enumerate(((659.25, 0.0), (783.99, 0.16), (987.77, 0.32))):
    s0 = int(start * SR)
    for i in range(s0, n):
        t = (i - s0) / SR
        v = (math.sin(2 * math.pi * f * t) + 0.25 * math.sin(4 * math.pi * f * t)) * math.exp(-t / 0.35)
        out[i] += v * 0.30
save("sfx_sting.wav", out)
print("done")
