"""Sounds of the power-ups, goals and boss chases. Original synthesis: no samples, no third-party audio."""
import numpy as np, os, subprocess
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'audio')
R = np.random.default_rng(91)
T = lambda d: np.arange(int(SR * d)) / SR

def band(n, lo, hi):
    f = np.fft.rfftfreq(n, 1 / SR); sp = np.fft.rfft(R.standard_normal(n))
    x = np.fft.irfft(sp / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4), n); return x / np.abs(x).max()

def save(name, x, g=.8):
    x = x / np.abs(x).max() * g; k = int(.03 * SR); x[-k:] *= np.linspace(1, 0, k)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', f'{OUT}/{name}.ogg'], input=(x * 32767).astype('<i2').tobytes(), check=True)

def notes(d, L, dec=7., harm=((1, 1), (2, .35), (3, .12), (4.02, .08))):
    x = np.zeros(int(SR * d))
    for s, f, a in L:
        t = T(d - s); e = np.minimum(1, t / .006) * np.exp(-t * dec); i = int(s * SR); q = a * e * sum(b * np.sin(2 * np.pi * f * h * t) for h, b in harm); x[i:i + len(q)] += q[:len(x) - i]
    return x
# power-up: bubble pop into a rising fifth
t = T(.9); x = notes(.9, [(0, 523.3, .7), (.07, 784, .8), (.14, 1046.5, 1.), (.21, 1568, .6)]); p = T(.09); x[:len(p)] += .6 * np.sin(2 * np.pi * (300 * p + 4200 * p * p)) * np.exp(-p * 30); save('power', x)
# shield: elastic burst and a falling shimmer
t = T(.9); x = .9 * np.sin(2 * np.pi * (520 * t - 330 * t * t)) * np.exp(-t * 9) + .8 * band(len(t), 900, 8000) * np.exp(-t * 26) + notes(.9, [(.03, 1661, .3), (.09, 1245, .3), (.16, 932, .3)]); save('shield', x)
# spark: electric tick with a bright ring
t = T(.6); x = band(len(t), 1800, 11000) * np.exp(-t * 34) + .6 * np.sin(2 * np.pi * (880 * t + 1300 * t * t)) * np.exp(-t * 8) + .25 * np.sin(2 * np.pi * 2637 * t) * np.exp(-t * 10); save('spark', x, .7)
# boss_hit: thunderclap on thick hide
t = T(1.1); x = np.tanh(2.2 * (np.sin(2 * np.pi * (105 * t - 38 * t * t)) * np.exp(-t * 5.5) + .7 * band(len(t), 150, 1600) * np.exp(-t * 11) + .5 * band(len(t), 2000, 9000) * np.exp(-t * 30))); save('boss_hit', x, .9)
# boss: low brass swell on a minor second, with drums underneath
d = 3.2; t = T(d); e = np.minimum(1, t / .5) * np.minimum(1, (d - t) / .9); x = np.zeros(len(t))
for f, s in ((55, 0), (82.4, 0), (110, .4), (116.5, 1.1), (164.8, 1.1)):
    v = np.clip((t - s) / .25, 0, 1); ph = 2 * np.pi * f * t + .6 * np.sin(2 * np.pi * 4.7 * t) * .3; x += v * sum(np.sin(ph * h) / h ** (1.5 - .5 * np.minimum(1, t / 2.)) for h in range(1, 10))
x = np.tanh(x * .35) * e
for s in (0, .55, 1.1, 1.38, 1.65):
    u = T(.8); q = 1.1 * np.sin(2 * np.pi * (62 * u + 6 * (1 - np.exp(-u * 30)))) * np.exp(-u * 6) + .3 * band(len(u), 100, 900) * np.exp(-u * 24); i = int(s * SR); x[i:i + len(q)] += q
save('boss', np.tanh(x), .9)
# boss_down: long fall, impact, major resolution
d = 3.6; t = T(d); x = .6 * band(len(t), 40, 260) * np.exp(-np.abs(t - 1.5) * 2.2)
L = [(1.7, f, .5) for f in (130.8, 196, 261.6, 329.6)] + [(2.0, 392, .5), (2.2, 523.3, .6), (2.4, 659.3, .5)]
save('boss_down', x + notes(d, L, 1.9), .9)
save('goal', notes(1.3, [(0, 659.3, .8), (.1, 830.6, .8), (.2, 987.8, .9), (.34, 1318.5, 1.)], 4.5), .75)
print('7 sounds')
