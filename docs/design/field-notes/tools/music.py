# Calm acoustic/folk bed at 96 bpm: Karplus-Strong fingerpicking G-D-Em-C, soft bass, room reverb.
import sys, numpy as np, wave
dur = float(sys.argv[1]); out = sys.argv[2]; bpm = float(sys.argv[3]) if len(sys.argv) > 3 else 96
sr = 44100; beat = 60 / bpm; n = int((dur + 3) * sr); L = np.zeros(n); R = np.zeros(n)
rng = np.random.default_rng(7)
def ks(freq, length, bright=0.5, decay=0.996):
    N = int(sr / freq); buf = rng.uniform(-1, 1, N) * 0.5
    buf = np.convolve(buf, np.ones(3) / 3, 'same')
    out = np.zeros(int(length * sr)); 
    for i in range(len(out)):
        out[i] = buf[i % N]
        buf[i % N] = decay * (bright * buf[i % N] + (1 - bright) * buf[(i + 1) % N])
    return out
def note(m): return 440 * 2 ** ((m - 69) / 12)
cache = {}
def pluck(m, length=2.4, vel=0.5, pan=0.5, t=0):
    key = (m, length)
    if key not in cache: cache[key] = ks(note(m), length, 0.5, 0.9965)
    s = cache[key] * vel; s = s * np.exp(-np.linspace(0, 3.2, len(s)))
    i = max(0, int(t * sr)); e = min(n, i + len(s)); L[i:e] += s[:e - i] * (1 - pan); R[i:e] += s[:e - i] * pan
chords = [[43, 50, 55, 59, 62, 67], [42, 50, 54, 57, 62, 66], [40, 47, 52, 55, 59, 64], [36, 48, 52, 55, 60, 64]]  # G D/F# Em C
pattern = [0, 3, 2, 4, 1, 3, 2, 5]   # string order per 8th note
bars = int(dur / (beat * 4)) + 1
for b in range(bars):
    ch = chords[b % 4]; t0 = b * beat * 4
    last = b == bars - 1
    if t0 > dur - beat * 4 - 0.01 and not (len(sys.argv) > 4 and sys.argv[4] == 'loop'):   # final bar: one strummed G chord that rings out
        for k, m in enumerate(chords[0]): pluck(m, 3.0, 0.32, 0.3 + k * 0.08, t0 + k * 0.03)
        break
    vel = 0.22 if b == 0 else 0.34
    pluck(ch[0] - 12 if ch[0] > 40 else ch[0], 2.4, 0.5, 0.45, t0)          # bass on 1
    pluck(ch[1] - 12 if b % 2 else ch[1], 1.6, 0.28, 0.5, t0 + beat * 2)       # bass on 3
    for k, si in enumerate(pattern):
        jitter = rng.uniform(-0.008, 0.008)
        pluck(ch[si], 1.8, vel * (1.0 if k % 2 == 0 else 0.8), 0.35 + si * 0.07, t0 + k * beat / 2 + jitter)
# reverb: a few feedback delays
def verb(x):
    y = x.copy()
    for d, g in [(0.029, 0.32), (0.037, 0.3), (0.041, 0.28), (0.053, 0.25)]:
        D = int(d * sr); buf = np.zeros_like(x)
        for i in range(D, len(x), D): pass
        z = np.zeros_like(x); z[D:] = x[:-D]
        for _ in range(5): z[D:] += g * z[:-D]
        y += 0.12 * z
    return y
L = verb(L); R = verb(R)
loop = len(sys.argv) > 4 and sys.argv[4] == 'loop'
cut = int(dur * sr)
if loop:   # wrap the tail into the head for a seamless loop
    tail = n - cut; L[:tail] += L[cut:cut + tail]; R[:tail] += R[cut:cut + tail]
L = L[:cut]; R = R[:cut]
fade = np.ones(cut); fl = int(2.5 * sr); fade[-fl:] = np.linspace(1, 0, fl) ** 1.5; fi = int(0.6 * sr); fade[:fi] = np.linspace(0, 1, fi)
if not loop: L *= fade; R *= fade
peak = max(np.abs(L).max(), np.abs(R).max()); L = L / peak * 0.6; R = R / peak * 0.6
st = np.stack([L, R], 1); st = (st * 32767).astype(np.int16)
with wave.open(out, 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(sr); w.writeframes(st.tobytes())
print('ok', dur)
