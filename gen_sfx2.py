#!/usr/bin/env python3
"""Extra SFX for Luli v0.4: lever clank + stone gate rumble."""
import math, random, struct, wave, os

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "audio")
random.seed(7)

def save(name, samples):
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples))
    print(name, round(len(samples) / SR, 2), "s")

def noise(n):
    return [random.uniform(-1.0, 1.0) for _ in range(n)]

def lowpass(x, win):
    out, acc = [], 0.0
    buf = [0.0] * win
    for i, v in enumerate(x):
        acc += v - buf[i % win]; buf[i % win] = v
        out.append(acc / win)
    return out

# --- clank: metallic lever/gate hit (detuned partials + noise tick)
n = int(0.35 * SR)
out = [0.0] * n
for f, g in ((1244.0, 0.30), (1866.0, 0.22), (2513.0, 0.16), (622.0, 0.26)):
    for i in range(n):
        t = i / SR
        out[i] += math.sin(2 * math.pi * f * t) * math.exp(-t / 0.05) * g
nz = lowpass(noise(n), 2)
for i in range(n):
    t = i / SR
    out[i] += nz[i] * math.exp(-t / 0.012) * 0.5
save("sfx_clank.wav", out)

# --- rumble: stone gate sliding (low noise swell)
n = int(1.1 * SR)
nz = lowpass(noise(n), 90)
out = []
for i in range(n):
    t = i / SR
    env = min(1.0, t / 0.15) * min(1.0, (1.1 - t) / 0.3)
    out.append(nz[i] * env * 0.85 + math.sin(2 * math.pi * 48 * t) * env * 0.2)
save("sfx_rumble.wav", out)
print("done")
