#!/usr/bin/env python3
"""Luli v0.7.7: seamless-loop sad piano music (A minor), rendered with
wraparound tails so the loop point is click-free. Output: music_loop.wav
(encode to .ogg with ffmpeg afterwards)."""
import math
import wave
import numpy as np

SR = 44100
BAR = 4.4  # seconds per bar (slow)
BARS = 16
N = int(SR * BAR * BARS)
buf = np.zeros(N, dtype=np.float64)

# chord table: name -> (pad midi tones, bass midi)
CH = {
    "Am": ([57, 60, 64], 45),
    "F": ([53, 57, 60], 41),
    "C": ([55, 60, 64], 48),
    "G": ([55, 59, 62], 43),
    "Em": ([52, 55, 59], 40),
}
PROG = ["Am", "Am", "F", "F", "C", "C", "G", "G",
        "Am", "F", "C", "G", "Am", "Em", "F", "G"]
# melody per bar: list of (beat_offset, midi, beats_long, velocity)
MEL = [
    [(0, 76, 2, .9), (2, 72, 2, .7)],
    [(0, 69, 4, .8)],
    [(0, 77, 2, .85), (2, 72, 2, .65)],
    [(0, 69, 4, .75)],
    [(0, 76, 2, .85), (2, 79, 2, .7)],
    [(0, 76, 4, .8)],
    [(0, 74, 2, .8), (2, 71, 2, .65)],
    [(0, 67, 4, .7)],
    [(0, 76, 2, .9), (2, 72, 2, .7)],
    [(0, 77, 2, .8), (2, 76, 2, .65)],
    [(0, 72, 2, .75), (2, 76, 2, .7)],
    [(0, 74, 4, .8)],
    [(0, 81, 2, .55), (2, 76, 2, .7)],
    [(0, 71, 2, .7), (2, 67, 2, .6)],
    [(0, 72, 2, .75), (2, 69, 2, .65)],
    [(0, 71, 4, .8)],
]

def freq(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))

def add_tone(start_s: float, midi: float, dur_s: float, vel: float,
             tau: float, harmonics=(1.0, 0.5, 0.24, 0.11, 0.05)):
    """Piano-ish decaying tone, wrapped around the loop buffer."""
    f = freq(midi)
    n = int(SR * dur_s)
    t = np.arange(n) / SR
    env = np.exp(-t / tau) * np.minimum(1.0, t / 0.006)
    sig = np.zeros(n)
    for i, h in enumerate(harmonics):
        sig += h * np.sin(2 * np.pi * f * (i + 1) * t + 0.0)
    sig *= env * vel
    start = int(start_s * SR) % N
    idx = (start + np.arange(n)) % N
    np.add.at(buf, idx, sig)

def add_pad(start_s: float, midis, dur_s: float, vel: float):
    """Soft sustained chord pad with slow attack/release, wrapped."""
    n = int(SR * dur_s)
    t = np.arange(n) / SR
    env = np.minimum(1.0, t / 1.2) * np.minimum(1.0, (dur_s - t) / 1.2)
    sig = np.zeros(n)
    for m in midis:
        f = freq(m)
        sig += np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2 * t)
    sig *= env * vel / max(1, len(midis))
    start = int(start_s * SR) % N
    idx = (start + np.arange(n)) % N
    np.add.at(buf, idx, sig)

rng = np.random.default_rng(7)
for bar, name in enumerate(PROG):
    t0 = bar * BAR
    tones, bass = CH[name]
    add_pad(t0, tones, BAR, 0.16)
    add_tone(t0, bass, BAR * 0.9, 0.34, 2.6, (1.0, 0.4, 0.15))
    # gentle arpeggio: one chord tone per beat
    arp = [tones[0] + 12, tones[1] + 12, tones[2] + 12, tones[1] + 12]
    for beat, m in enumerate(arp):
        add_tone(t0 + beat * (BAR / 4) + rng.uniform(-0.015, 0.015),
                 m, 2.2, 0.20, 1.5)
    # melody
    for beat_off, midi, beats, vel in MEL[bar]:
        add_tone(t0 + beat_off * (BAR / 4) + rng.uniform(-0.01, 0.01),
                 midi, beats * (BAR / 4) * 1.6, 0.5 * vel, 2.1)

# soft-clip + normalize
buf = np.tanh(buf * 1.1)
peak = np.max(np.abs(buf))
buf = buf / peak * 0.78
# light stereo width: pad-ish delayed copy on the right
right = np.roll(buf, int(0.008 * SR)) * 0.92
stereo = np.stack([buf, right], axis=1)
pcm = (stereo * 32767).astype(np.int16)
with wave.open("/home/hatch/workspace/luli-game/audio/music_loop.wav", "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(pcm.tobytes())
print("wrote music_loop.wav", N / SR, "seconds")
