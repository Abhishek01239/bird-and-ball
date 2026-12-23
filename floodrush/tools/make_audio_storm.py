"""Sounds of the three disaster worlds. Original synthesis: no samples, no third-party audio."""
import numpy as np, os, subprocess
from concurrent.futures import ThreadPoolExecutor
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'audio')
R = np.random.default_rng(77)
T = lambda d: np.arange(int(SR * d)) / SR
jobs = []

def band(n, lo, hi, order=2):
    f = np.fft.rfftfreq(n, 1 / SR); sp = np.fft.rfft(R.standard_normal(n))
    x = np.fft.irfft(sp / (1 + (lo / np.maximum(f, 1)) ** (2 * order)) / (1 + (f / hi) ** (2 * order)), n)
    return x / np.abs(x).max()

def per(n, k, seed):
    t = np.arange(n) / n; r = np.random.default_rng(seed)
    x = sum(np.sin(2 * np.pi * (i + 1) * t + r.uniform(0, 6.28)) / (i + 1) ** .6 for i in range(k)); return x / np.abs(x).max()

def wrap(b, s, x): np.add.at(b, (int(s * SR) + np.arange(len(x))) % len(b), x)

def save(name, x, g=.85, fade=True):
    x = x / np.abs(x).max() * g
    if fade: k = int(.03 * SR); x[-k:] *= np.linspace(1, 0, k)
    jobs.append((name, x))

n = SR * 8
# avalanche: deep roll, tumbling blocks, hiss of powder
b = 1.0 * band(n, 28, 110) * (.7 + .3 * per(n, 24, 1)) + .45 * band(n, 110, 700, 1) * (.6 + .4 * per(n, 60, 2)) + .10 * band(n, 2500, 9000, 1) * (.6 + .4 * per(n, 30, 3))
for _ in range(46):
    t = T(.5); f = R.uniform(48, 120); wrap(b, R.uniform(0, 8), R.uniform(.15, .6) * (np.sin(2 * np.pi * f * t) + .5 * band(len(t), 80, 900)) * np.exp(-t * 13))
save('avalanche', np.tanh(1.3 * b), .9, False)
# ice: dry crack, splinters, ring
t = T(1.4); x = band(len(t), 900, 9000, 1) * np.exp(-t * 55) * 1.5 + .7 * band(len(t), 60, 420) * np.exp(-t * 9)
for _ in range(38):
    s = abs(R.normal(0, .25)) + .01; u = T(.16); f = R.uniform(1200, 5200); i = int(s * SR); q = np.sin(2 * np.pi * (f * u - f * u * u * 1.5)) * np.exp(-u * 45) * R.uniform(.1, .45) * np.exp(-s * 2.2)
    if i < len(x): x[i:i + len(q)] += q[:len(x) - i]
save('ice', x)
# air horn: five detuned reeds with a slow swell and a falling tail
t = T(2.0); e = np.minimum(1, t / .07) * np.minimum(1, (2.0 - t) / .45); x = np.zeros(len(t))
for f in (277.2, 329.6, 415.3, 493.9, 622.3):
    ph = 2 * np.pi * np.cumsum(f * (1 - .02 * np.maximum(0, t - 1.5)) * (1 + .002 * np.sin(2 * np.pi * 5.1 * t + f))) / SR
    x += sum(np.sin(ph * h) / h ** 1.05 for h in range(1, 9))
save('horn', np.tanh(x * .5) * e + .05 * band(len(t), 800, 5000) * e, .8)
# wheels on rails: rolling body, joints in pairs, flange squeal kept low
m = SR * 6; b = .6 * band(m, 45, 240) + .22 * band(m, 600, 2600, 1) * (.7 + .3 * per(m, 20, 5))
for i in range(10):
    for o in (0, .11, .30, .41):
        t = T(.14); wrap(b, i * .6 + o, .55 * (np.sin(2 * np.pi * 92 * t) * np.exp(-t * 32) + .5 * np.sin(2 * np.pi * 940 * t) * np.exp(-t * 60) + .4 * band(len(t), 300, 3000) * np.exp(-t * 70)))
save('rails', b, .85, False)
t = T(.5); save('bell', sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, a, d in ((742, 1, 8), (1190, .6, 12), (1874, .4, 18), (2650, .25, 26))) + .3 * band(len(t), 2000, 7000) * np.exp(-t * 120), .6)
# sandstorm: howling wind with grains rattling past
b = .8 * band(n, 90, 620) * (.55 + .45 * per(n, 14, 6)) + .30 * band(n, 3200, 11000, 1) * (.45 + .55 * np.maximum(0, per(n, 26, 7)))
for h, s in ((430, 8), (610, 9), (845, 10)):
    ph = 2 * np.pi * np.cumsum(h * (1 + .10 * per(n, 7, s))) / SR
    b += .10 * np.sin(ph + (2 * np.pi * np.round(ph[-1] / (2 * np.pi)) - ph[-1]) * np.arange(n) / n) * np.maximum(0, per(n, 9, s + 9))
save('sandstorm', b, .85, False)
# lava: heavy slow bubbles over a furnace murmur
b = .45 * band(n, 30, 160) * (.7 + .3 * per(n, 9, 21))
for _ in range(60):
    f = R.uniform(70, 260); t = T(.22); wrap(b, R.uniform(0, 8), R.uniform(.1, .55) * np.sin(2 * np.pi * (f * t + f * 2.2 * t * t)) * np.sin(np.pi * t / .22) ** .7)
save('lava', b, .8, False)
save('amb_pass', band(n, 220, 760, 3) * (.45 + .55 * per(n, 8, 31)) + .3 * band(n, 30, 90) * np.maximum(0, per(n, 5, 32)) + .12 * band(n, 2500, 7000) * np.maximum(0, per(n, 10, 33)), .7, False)
t = np.arange(n) / SR
b = .30 * sum(np.sin(2 * np.pi * f * t) / (i + 1) for i, f in enumerate((50, 100, 150, 200))) + .3 * band(n, 200, 1300) * (.6 + .4 * per(n, 6, 41))
for s in (1.3, 3.9, 6.6):
    u = T(1.2); wrap(b, s, .25 * sum(np.sin(2 * np.pi * f * u) * np.exp(-u * d) for f, d in ((516, 5), (1033, 8), (1720, 12))))
save('amb_rail', b, .65, False)
save('amb_dune', band(n, 130, 520) * (.5 + .5 * per(n, 7, 51)) + .16 * band(n, 4000, 10000, 1) * np.maximum(0, per(n, 12, 52)), .7, False)
# slide under a bar: wet rubber on water
t = T(.5); save('slide', band(len(t), 700, 5200, 1) * np.sin(np.pi * np.minimum(1, t / .5)) ** .8 * (1 + .3 * np.sin(2 * np.pi * 38 * t)) + .3 * band(len(t), 120, 500) * np.exp(-t * 6), .6)

def enc(j):
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', f'{OUT}/{j[0]}.ogg'], input=(j[1] * 32767).astype('<i2').tobytes(), check=True)
with ThreadPoolExecutor(4) as e: list(e.map(enc, jobs))
print(len(jobs), 'sounds')
