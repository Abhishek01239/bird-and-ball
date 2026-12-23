"""Synthesises every sound in the game. Original work: no samples, no third-party audio."""
import numpy as np, os, subprocess
from concurrent.futures import ThreadPoolExecutor
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'audio')
os.makedirs(OUT, exist_ok=True)
R = np.random.default_rng(11)
T = lambda d: np.arange(int(SR * d)) / SR
jobs = []

def band(n, lo, hi, r=R, order=2):
    f = np.fft.rfftfreq(n, 1 / SR)
    sp = np.fft.rfft(r.standard_normal(n))
    m = 1 / (1 + (lo / np.maximum(f, 1)) ** (2 * order)) / (1 + (f / hi) ** (2 * order))
    x = np.fft.irfft(sp * m, n)
    return x / np.abs(x).max()

def per(n, k, seed):
    t = np.arange(n) / n
    r = np.random.default_rng(seed)
    x = sum(np.sin(2 * np.pi * (i + 1) * t + r.uniform(0, 6.28)) / (i + 1) ** .6 for i in range(k))
    return x / np.abs(x).max()

def save(name, x, g=.85, fade=True):
    x = x / np.abs(x).max() * g
    if fade:
        k = int(.02 * SR); x[-k:] *= np.linspace(1, 0, k)
    jobs.append((name, x))

def wrap(b, s, x):
    i = (int(s * SR) + np.arange(len(x))) % len(b)
    np.add.at(b, i, x)

def bubbles(n, count, seed, f0=350, f1=1500, a=.3):
    """rising sine chirps: the sound of trapped air ringing in water"""
    r = np.random.default_rng(seed); b = np.zeros(n)
    for _ in range(count):
        f = np.exp(r.uniform(np.log(f0), np.log(f1))); d = r.uniform(.03, .09) * (700 / f) ** .4; t = T(d * 5)
        wrap(b, r.uniform(0, n / SR), a * r.uniform(.2, 1) * np.sin(2 * np.pi * (f * t + f * r.uniform(.3, 1.5) * t * t * 2)) * np.exp(-t / d) * np.minimum(1, t / .003))
    return b

n = SR * 6
save('w_calm', .5 * band(n, 180, 1300) * (.75 + .25 * per(n, 9, 1)) + bubbles(n, 420, 2), .8, False)
save('w_rush', band(n, 90, 2600, order=1) * (.8 + .2 * per(n, 30, 3)) + .35 * band(n, 2500, 9000, order=1) * (.6 + .4 * per(n, 60, 4)) + .5 * bubbles(n, 500, 5, 200, 900), .85, False)
save('hiss', band(SR * 3, 1800, 8500, order=1) * (.8 + .2 * per(SR * 3, 40, 6)) + .3 * band(SR * 3, 250, 700), .7, False)
save('wind', band(n, 160, 900) * (.65 + .35 * per(n, 12, 7)), .8, False)
save('fall', band(n, 45, 900, order=1) + .5 * band(n, 900, 6000, order=1) * (.8 + .2 * per(n, 50, 8)), .85, False)

def birds(n, seed, k):
    r = np.random.default_rng(seed); b = np.zeros(n)
    for _ in range(k):
        s = r.uniform(0, n / SR); f = r.uniform(2300, 4300)
        for j in range(r.integers(2, 6)):
            t = T(.11); wrap(b, s + j * .15, r.uniform(.3, 1) * np.sin(2 * np.pi * (f * t + r.uniform(-4000, 5000) * t * t)) * np.sin(np.pi * t / .11) ** 2)
    return b
def drips(n, seed, k):
    r = np.random.default_rng(seed); b = np.zeros(n)
    for _ in range(k):
        s = r.uniform(0, n / SR); f = r.uniform(700, 1900); t = T(.12)
        x = np.sin(2 * np.pi * (f * t + 2600 * t * t)) * np.exp(-t * 45)
        for j in range(5): wrap(b, s + j * .19, x * .5 ** j)
    return b
m = SR * 10
save('amb_city', .5 * band(m, 60, 420) * (.8 + .2 * per(m, 5, 9)) + .12 * birds(m, 10, 7), .7, False)
save('amb_drain', .5 * band(m, 35, 170) + .5 * drips(m, 11, 26), .8, False)
save('amb_hills', .35 * band(m, 200, 1500) * (.6 + .4 * per(m, 6, 12)) + .25 * birds(m, 13, 16), .7, False)
t = np.arange(m) / SR
cl = np.zeros(m)
for i in range(10):
    u = T(.5); wrap(cl, i + .1, sum(np.sin(2 * np.pi * f * u) * np.exp(-u * d) for f, d in ((311, 14), (742, 19), (1210, 26), (1893, 34))) * (.5 if i % 2 else .3))
save('amb_mill', .4 * sum(np.sin(2 * np.pi * f * t + 1.5 * np.sin(2 * np.pi * 2 * t)) / (i + 1) for i, f in enumerate((50, 100, 150, 250))) + .25 * band(m, 300, 1800) * (.5 + .5 * per(m, 20, 14)) + .22 * cl, .75, False)
save('amb_snow', band(m, 260, 900, order=3) * (.5 + .5 * per(m, 7, 15)) + .25 * band(m, 1500, 5000) * np.maximum(0, per(m, 9, 16)), .7, False)

def splash(d, lo, hi, seed):
    r = np.random.default_rng(seed); t = T(d); k = len(t)
    x = band(k, lo, hi, r, 1) * np.minimum(1, t / .012) * np.exp(-t * 5.5 / d) + .8 * band(k, 40, 260, r) * np.exp(-t * 14)
    b = bubbles(k, int(90 * d), seed + 1, 300, 1600, .5) * np.exp(-t * 3 / d) * np.minimum(1, t / .08)
    return x + .8 * b
save('splash', splash(1.3, 280, 6500, 20))
t = T(.55); save('whoosh', band(len(t), 350, 2600, order=1) * np.sin(np.pi * np.minimum(1, t / .55)) ** 2, .7)
def glass():
    t = T(1.5); x = band(len(t), 2500, 14000, order=1) * np.exp(-t * 24) * 1.3; r = np.random.default_rng(21)
    for _ in range(85):
        s = abs(r.normal(0, .22)) + .004; f = r.uniform(2200, 9500); u = T(.3); q = np.sin(2 * np.pi * f * u) * np.exp(-u * r.uniform(18, 60)) * r.uniform(.05, .35) * np.exp(-s * 2)
        i = int(s * SR); e = min(len(x) - i, len(q)); x[i:i + e] += q[:e]
    return x + .5 * band(len(t), 80, 500) * np.exp(-t * 30)
save('glass', glass())
t = T(.3); save('knock', sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) * a for f, d, a in ((190, 26, 1), (412, 34, .6), (873, 50, .3))) + .5 * band(len(t), 400, 3000) * np.exp(-t * 80))
t = T(.4); save('bump', np.sin(2 * np.pi * (75 * t - 5 * np.exp(-t * 22))) * np.exp(-t * 11) + .35 * np.sin(2 * np.pi * (310 * t - 160 * t * t)) * np.exp(-t * 17) + .4 * band(len(t), 60, 600) * np.exp(-t * 20))
def quack(f0, d):
    t = T(d); f = f0 * (1 + .5 * np.sin(np.pi * np.minimum(1, t / d * 1.2))); ph = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(ph) + .55 * np.sin(2 * ph) + .35 * np.sin(3 * ph) + .2 * np.sin(5 * ph)) * np.minimum(1, t / .008) * np.exp(-t * 3.2 / d)
save('duck', quack(760, .12), .5)
x = np.zeros(int(.9 * SR))
for i, f in enumerate((784, 988, 1175, 1568)):
    q = quack(f, .16) * .6; t = T(.6); c = np.sin(2 * np.pi * f * t) * np.exp(-t * 7) * .6; o = int(i * .085 * SR); x[o:o + len(q)] += q; e = min(len(c), len(x) - o); x[o:o + e] += c[:e]
save('golden', x, .7)
t = T(.8); save('boost', band(len(t), 250, 3800, order=1) * np.minimum(1, t / .09) * np.exp(-t * 3.5) + .5 * np.sin(2 * np.pi * (110 * t + 330 * t * t)) * np.exp(-t * 4))
t = T(1.1); save('pop', np.concatenate([band(int(.05 * SR), 200, 9000) * np.exp(-T(.05) * 60) * 1.4, .4 * band(len(t), 900, 5500) * np.exp(-t * 3.2) * (1 + .7 * np.sin(2 * np.pi * (34 * t - 10 * t * t)))]))
t = T(.07); save('click', np.sin(2 * np.pi * (520 * t + 1800 * t * t)) * np.exp(-t * 55), .5)
x = splash(1.0, 350, 5000, 30) * .5
for i, f in enumerate((392, 523, 659)):
    u = T(.6); o = int(i * .1 * SR); q = (np.sin(2 * np.pi * f * u) + .3 * np.sin(8 * np.pi * f * u) * np.exp(-u * 20)) * np.exp(-u * 7) * .5; e = min(len(q), len(x) - o); x[o:o + e] += q[:e]
save('start', x)
t = T(1.2); save('crash', np.tanh(2.5 * band(len(t), 40, 1600, order=1) * np.exp(-t * 5)) + splash(1.2, 200, 4000, 40)[:len(t)] * .5)
x = np.zeros(int(1.2 * SR))
for i, f in enumerate((523, 659, 784, 1047, 1319)):
    u = T(.7); o = int(i * .07 * SR); q = (np.sin(2 * np.pi * f * u) + .35 * np.sin(2 * np.pi * 4 * f * u) * np.exp(-u * 22)) * np.exp(-u * 6); x[o:o + len(q)] += q
save('unlock', x, .6)

# music: two sample-locked 32 s layers, 120 bpm, G major. calm = marimba + bass; hot = drums, plucked chords, horn line
N = SR * 32
calm = np.zeros(N); hot = np.zeros(N)
G = lambda k: 98.0 * 2 ** (k / 12)
prog = [(0, 4, 7), (-3, 4, 9), (5, 9, 12), (7, 11, 14), (0, 4, 7), (4, 7, 11), (5, 9, 12), (2, 7, 11)] * 2
root = [0, -3, 5, 7, 0, 4, 5, 7] * 2
def mar(f, a):
    t = T(.55); return a * (np.sin(2 * np.pi * f * t) * np.exp(-t * 8) + .28 * np.sin(2 * np.pi * 3.93 * f * t) * np.exp(-t * 24) + .1 * np.sin(2 * np.pi * 9.2 * f * t) * np.exp(-t * 50))
mel = [[12, None, 16, 19, None, 16, 14, None], [21, None, 19, 16, None, 14, 12, None], [17, 21, None, 24, None, 21, 19, None], [19, None, 23, None, 26, 23, 19, None],
       [24, None, 23, 19, None, 16, 19, None], [16, 19, None, 23, None, 19, 16, None], [17, None, 21, 24, 26, None, 24, 21], [23, None, 21, None, 19, None, 14, None]]
r = np.random.default_rng(50)
for b in range(16):
    s = b * 2.0; c = prog[b]
    for i, p in enumerate((0, 1, 2, 1, 0, 2, 1, 2)): wrap(calm, s + i * .25 + (.02 if i % 2 else 0), mar(G(12 + c[p]), .32))
    for i, k in enumerate(mel[b % 8]):
        if k is not None and (b < 8 or i % 3 != 1): wrap(calm, s + i * .25 + (.02 if i % 2 else 0), mar(G(12 + k), .5))
    for i, (o, l) in enumerate(((0, .7), (.75, .3), (1., .5), (1.5, .4))):
        t = T(l); f = G(root[b] - (12 if root[b] > 4 else 0)) * (1.5 if i == 3 else 1)
        wrap(calm, s + o, (np.sin(2 * np.pi * f * t) + .25 * np.sin(4 * np.pi * f * t)) * np.minimum(1, t / .01) * np.minimum(1, (l - t) / .04) * np.exp(-t * 2) * .6)
    for i in range(4):
        t = T(.32); wrap(hot, s + i * .5, np.sin(2 * np.pi * (48 * t - 26 * np.exp(-t * 30) / 6)) * np.exp(-t * 11) * .95)
        if i % 2:
            t = T(.2); wrap(hot, s + i * .5, band(len(t), 900, 5200, r) * np.exp(-t * 22) * .5)
    for i in range(16):
        t = T(.05); wrap(hot, s + i * .125 + (.015 if i % 2 else 0), band(len(t), 5500, 14000, r) * np.exp(-t * 70) * (.2 if i % 4 == 2 else .1))
    for i in (1, 3, 4, 6):
        for k in c:
            t = T(.3); f = G(24 + k); wrap(hot, s + i * .25, sum(np.sin(2 * np.pi * f * h * t) / h * np.exp(-t * (9 + 5 * h)) for h in range(1, 6)) * .13)
    if b >= 8:
        for i, k in enumerate((c[2], c[1], c[2], c[0] + 12)):
            t = T(.46); f = G(12 + k) * (1 + .004 * np.sin(2 * np.pi * 5.5 * t)); ph = 2 * np.pi * np.cumsum(f) / SR
            wrap(hot, s + i * .5, sum(np.sin(ph * h) / h ** 1.3 for h in range(1, 7)) * np.minimum(1, t / .04) * np.minimum(1, (.46 - t) / .08) * .15)
save('music_calm', np.tanh(calm * .9), .75, False)
save('music_hot', np.tanh(hot * .9), .8, False)

def enc(j):
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', f'{OUT}/{j[0]}.ogg'], input=(j[1] * 32767).astype('<i2').tobytes(), check=True)
with ThreadPoolExecutor(4) as e:
    list(e.map(enc, jobs))
print(len(jobs), 'sounds')
