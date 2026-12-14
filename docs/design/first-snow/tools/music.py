# First Snow placeholder bed (#508): a quiet winter music box at 92 bpm
# (the film's clock), 30 bars = 78.26 s, longer than the 75 s longest film.
# Am - F - C - G, a music-box arpeggio in 8ths, a soft pad, a sleigh-bell
# shimmer from bar 5 and a low bell every 4 bars; 3 s fade at the end.
# v2 (#544): the visual accents land on the beat, so the bed has a soft low
# pulse on every beat (stronger on 1 and 3), off-beat ticks and a small bell
# on each downbeat — phase: beat 0 = time 0, every beat on the film's grid.
# A stand-in until a licensed track replaces it.
#   python music.py out.wav [bpm] [bars]
import sys, wave
import numpy as np

out = sys.argv[1]
bpm = float(sys.argv[2]) if len(sys.argv) > 2 else 92
bars = int(sys.argv[3]) if len(sys.argv) > 3 else 30
sr = 44100
beat = 60 / bpm
dur = bars * 4 * beat
n = int(dur * sr) + sr * 3
L = np.zeros(n)
R = np.zeros(n)
rng = np.random.default_rng(508)


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def add(sig, t, pan=0.5):
    i = int(t * sr)
    e = min(n, i + len(sig))
    if i >= n:
        return
    L[i:e] += sig[: e - i] * (1 - pan)
    R[i:e] += sig[: e - i] * pan


def box(m, vel, length=1.6):
    # Music-box tine: a sine with a bright inharmonic partial, fast decay.
    t = np.arange(int(length * sr)) / sr
    f = hz(m)
    s = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 3.98 * t) * np.exp(-t * 9)
    return s * np.exp(-t * 2.6) * vel


def pad(ms, length):
    t = np.arange(int(length * sr)) / sr
    s = sum(np.sin(2 * np.pi * hz(m) * t + k) + 0.5 * np.sin(2 * np.pi * hz(m) * 1.003 * t) for k, m in enumerate(ms))
    env = np.minimum(1, t / 1.2) * np.minimum(1, (length - t) / 1.2)
    return s * env * 0.035


def bell(m, vel):
    t = np.arange(int(4 * sr)) / sr
    f = hz(m)
    s = sum(a * np.sin(2 * np.pi * f * r * t) for r, a in [(1, 1), (2.76, 0.4), (5.4, 0.2)])
    return s * np.exp(-t * 1.1) * vel


def thump(vel, length=0.32):
    # A soft low pulse: a sine that settles from 92 Hz to 52 Hz.
    t = np.arange(int(length * sr)) / sr
    f = 52 + 40 * np.exp(-t * 28)
    ph = 2 * np.pi * np.cumsum(f) / sr
    return np.sin(ph) * np.exp(-t * 11) * vel


def tick(vel):
    k = int(0.05 * sr)
    t = np.arange(k) / sr
    return np.sin(2 * np.pi * 3100 * t) * np.exp(-t * 90) * vel


def shimmer(length, vel):
    k = int(length * sr)
    noise = rng.uniform(-1, 1, k)
    hp = noise - np.convolve(noise, np.ones(8) / 8, "same")
    t = np.arange(k) / sr
    return hp * np.exp(-t * 30) * vel


chords = [[57, 60, 64], [53, 57, 60], [48, 55, 64], [55, 59, 62]]  # Am F C G
arp = [0, 1, 2, 1, 2, 1, 0, 1]
for b in range(bars):
    t0 = b * 4 * beat
    ch = chords[b % 4]
    last = b == bars - 1
    add(pad([m - 12 for m in ch], 4 * beat + 1.2), t0, 0.5)
    if b % 4 == 0:
        add(bell(ch[0] - 12, 0.12), t0, 0.45)
    # The pulse: every beat, stronger on 1 and 3; ticks on the off-beats; a
    # small bell on each downbeat (the opening's two bars a little quieter).
    q = 0.6 if b < 2 else 1
    for k in range(4):
        add(thump((0.34 if k % 2 == 0 else 0.2) * q), t0 + k * beat, 0.5)
        if not last:
            add(tick(0.05 * q), t0 + (k + 0.5) * beat, 0.62)
    add(bell(ch[2] + 12, 0.05 * q), t0, 0.55)
    if last:
        for k, m in enumerate(ch + [ch[0] + 12]):
            add(box(m + 12, 0.18, 3.5), t0 + k * 0.09, 0.3 + k * 0.12)
        break
    vel = 0.10 if b < 2 else 0.16
    for k, si in enumerate(arp):
        add(box(ch[si] + 12, vel * (1 if k % 2 == 0 else 0.75)), t0 + k * beat / 2, 0.35 + si * 0.15)
    if b >= 4:
        for k in range(4):
            add(shimmer(0.25, 0.05 if k % 2 else 0.03), t0 + (k + 0.5) * beat, 0.6)


def verb(x):
    y = x.copy()
    for d, g in [(0.031, 0.35), (0.043, 0.3), (0.057, 0.27), (0.071, 0.22)]:
        D = int(d * sr)
        for i in range(1, 6):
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
