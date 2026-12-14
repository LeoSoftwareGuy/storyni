# Sunkissed placeholder bed (#551): a sunny plucked-ukulele loop, made at
# 86 bpm since #557 (the film's clock, ~0.7 s a beat; `music.py out.wav 86
# 28` = 78.1 s, longer than the 75 s longest film; it was 100 bpm, 32 bars). C - G - Am - F, plucks in 8ths, a soft pad, a shaker on the
# off-beats and a soft low pulse on every beat (stronger on 1 and 3) so the
# film's accents land on audible beats; a small bell on each downbeat.
# Phase: beat 0 = time 0, every beat on the film's grid. 3 s fade at the end.
# A stand-in until a licensed track replaces it (launch blocker).
#   python music.py out.wav [bpm] [bars]
import sys, wave
import numpy as np

out = sys.argv[1]
bpm = float(sys.argv[2]) if len(sys.argv) > 2 else 100
bars = int(sys.argv[3]) if len(sys.argv) > 3 else 32
sr = 44100
beat = 60 / bpm
dur = bars * 4 * beat
n = int(dur * sr) + sr * 3
L = np.zeros(n)
R = np.zeros(n)
rng = np.random.default_rng(551)


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def add(sig, t, pan=0.5):
    i = int(t * sr)
    e = min(n, i + len(sig))
    if i >= n:
        return
    L[i:e] += sig[: e - i] * (1 - pan)
    R[i:e] += sig[: e - i] * pan


def pluck(m, vel, length=1.2):
    # Karplus-Strong string: a noise burst through a damped delay line.
    f = hz(m)
    d = int(sr / f)
    k = int(length * sr)
    buf = rng.uniform(-1, 1, d)
    outv = np.zeros(k)
    for i in range(k):
        outv[i] = buf[i % d]
        buf[i % d] = 0.4975 * (buf[i % d] + buf[(i + 1) % d])
    return outv * vel


def pad(ms, length):
    t = np.arange(int(length * sr)) / sr
    s = sum(np.sin(2 * np.pi * hz(m) * t + k) + 0.5 * np.sin(2 * np.pi * hz(m) * 1.003 * t) for k, m in enumerate(ms))
    env = np.minimum(1, t / 0.8) * np.minimum(1, (length - t) / 0.8)
    return s * env * 0.03


def bell(m, vel):
    t = np.arange(int(3 * sr)) / sr
    f = hz(m)
    s = sum(a * np.sin(2 * np.pi * f * r * t) for r, a in [(1, 1), (2.76, 0.4), (5.4, 0.2)])
    return s * np.exp(-t * 1.4) * vel


def thump(vel, length=0.3):
    t = np.arange(int(length * sr)) / sr
    f = 55 + 45 * np.exp(-t * 30)
    ph = 2 * np.pi * np.cumsum(f) / sr
    return np.sin(ph) * np.exp(-t * 12) * vel


def shaker(vel):
    k = int(0.09 * sr)
    noise = rng.uniform(-1, 1, k)
    hp = noise - np.convolve(noise, np.ones(6) / 6, "same")
    t = np.arange(k) / sr
    return hp * np.exp(-t * 45) * vel


chords = [[60, 64, 67], [55, 59, 62], [57, 60, 64], [53, 57, 60]]  # C G Am F
arp = [0, 1, 2, 1, 0, 2, 1, 2]
for b in range(bars):
    t0 = b * 4 * beat
    ch = chords[b % 4]
    last = b == bars - 1
    add(pad([m for m in ch], 4 * beat + 0.8), t0, 0.5)
    q = 0.6 if b < 2 else 1
    for k in range(4):
        add(thump((0.95 if k % 2 == 0 else 0.6) * q), t0 + k * beat, 0.5)
        if not last:
            add(shaker(0.05 * q), t0 + (k + 0.5) * beat, 0.62)
    add(bell(ch[2] + 24, 0.05 * q), t0, 0.55)
    if last:
        for k, m in enumerate(ch + [ch[0] + 12]):
            add(pluck(m + 12, 0.25, 2.5), t0 + k * 0.09, 0.3 + k * 0.12)
        break
    vel = 0.14 if b < 2 else 0.22
    for k, si in enumerate(arp):
        add(pluck(ch[si] + 12, vel * (1 if k % 2 == 0 else 0.75)), t0 + k * beat / 2, 0.35 + si * 0.15)


def verb(x):
    y = x.copy()
    for d, g in [(0.029, 0.3), (0.041, 0.26), (0.053, 0.22)]:
        D = int(d * sr)
        for i in range(1, 5):
            y[D * i :] += x[: -D * i] * g**i
    return y


L = verb(L)
R = verb(R)
end = int(dur * sr)
fade = int(3 * sr)
env = np.ones(n)
env[end - fade : end] = np.linspace(1, 0, fade)
env[end:] = 0
L *= env
R *= env
peak = max(np.abs(L).max(), np.abs(R).max())
pcm = (np.stack([L, R], 1)[:end] / peak * 0.8 * 32767).astype(np.int16)
with wave.open(out, "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(sr)
    w.writeframes(pcm.tobytes())
print(f"{dur:.3f} s at {bpm} bpm")
