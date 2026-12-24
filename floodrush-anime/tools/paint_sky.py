"""Paints the anime skies: towering clouds built from hundreds of round dabs with bright rims, over a clean gradient.
python tools/paint_sky.py [name ...] writes assets/sky/<name>.webp. Across = compass, up = elevation stored non-linearly (see shaders/dome.gdshader)."""
import numpy as np, sys
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
from concurrent.futures import ProcessPoolExecutor
W, H = 3072, 768
EL = (1 - (np.arange(H) + .5) / H) ** (1 / .588) * 90; AZ = (np.arange(W) + .5) / W * 360
h = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)]) / 255
# top, middle, horizon | cloud light, half, shadow, foot | sun azimuth from the left edge in degrees | amount, height, streaks, seed
SKY = {
 "city": ("1668d8", "3f9cf0", "bfe6fb", "ffffff", "dcecfb", "9dbce6", "c9e2f7", 48, 1., 1., .5, 3),
 "river": ("0f62cf", "38a4ee", "cdf0f4", "ffffff", "e2f2fa", "98c3e4", "cfeaf2", 312, .9, 1.15, .6, 11),
 "works": ("3d4a9a", "c76f95", "ffc98a", "ffe3b0", "f29a86", "8b5f9d", "e9a58f", 210, 1.1, .8, 1., 5),
 "snow": ("4a93dd", "9fd0f3", "f3f4fb", "ffffff", "edf0fb", "bccdec", "eaeffa", 60, .7, .6, .9, 8),
 "canyon": ("1f86c8", "6cc3dc", "ffe6b8", "fffaf0", "ffe2c0", "d9a7a6", "f6dcbc", 300, .55, .8, .8, 21),
 "tropic": ("0a6fd6", "2bb3f0", "c2f7f3", "ffffff", "e0f5fb", "93cbe8", "cdf3f5", 135, 1.2, 1.4, .3, 34),
 "alien": ("160f4a", "5b2f9e", "ff8fc4", "ffd0f0", "b77be0", "5a3fa8", "d38ad8", 310, .8, 1.1, .8, 13),
 "ember": ("2a0f24", "8a2430", "ff8a3a", "ffb060", "c8503c", "5c2238", "d9653c", 205, 1.2, 1., .6, 17),
 "storm": ("33507e", "6a8db4", "d3dfe2", "e8f0f4", "a9bfd2", "5f7ba2", "b5c6d0", 325, 1.5, .9, .4, 29),
 "dust": ("b8763f", "e3a35e", "ffe0a6", "ffeccb", "f3c48c", "c98a5f", "efc791", 320, .6, .6, 1., 41)}

def noise(r, a, b, o=4):
    s = 0
    for i in range(o): g = r.random((a * 2 ** i + 1, b * 2 ** i)); g = np.concatenate([g, g[:, :1]], 1); s = s + zoom(g, (H / g.shape[0], W / g.shape[1]), order=1)[:H, :W] * .5 ** (i + 1)
    return s

def cloud(im, r, az, el, w, t, P, sun, far):
    """w wide, t tall, in degrees. Painted from the top down: every puff has a crisp bright rim and melts into the shade below it."""
    T = r.integers(2, 5); tc = r.uniform(-.27, .27, T); th = r.uniform(.42, .85, T); th[0] = 1; tw = r.uniform(.13, .22, T) * (1 + .3 * th)
    env = lambda q: np.maximum(np.max([th[i] * np.sqrt(np.clip(1 - ((q - tc[i]) / tw[i]) ** 2, 0, 1)) for i in range(T)], 0), .24 * np.sqrt(np.clip(1 - (2 * q) ** 2, 0, 1)))
    B = []; d = ((sun - az + 540) % 360 - 180); sx = float(np.clip(d / 60, -1, 1))
    for lev, n, r0, r1 in ((0, int(14 + w * .7), .15, .24), (1, int(30 + w * 1.6), .07, .13), (2, int(44 + w * 2.2), .03, .06)):
        q = r.uniform(-.49, .49, n); e = env(q); u = r.random(n) ** (.6, .5, .28)[lev]; rad = r.uniform(r0, r1, n) * t * (.45 + .55 * e)
        y = el + np.maximum(e * t * u - rad * (.8, .55, .3)[lev], 0); B += [(yy + rr * .35, az + qq * w, yy, rr, lev) for qq, yy, rr in zip(q, y, rad)]
    B.sort(key=lambda b: -b[0]); m = t * .3 + 2; c0, c1 = int((az - w * .5 - m) / 360 * W), int((az + w * .5 + m) / 360 * W); ex = np.arange(c0, c1) / W * 360
    i0 = np.searchsorted(-EL, -(el + t * 1.15)); i1 = min(H, np.searchsorted(-EL, -(el - t * .25))); ey = EL[i0:i1]; C = np.zeros((len(ey), len(ex), 3)); A = np.zeros((len(ey), len(ex)))
    for _, x, y, c, lev in B:
        j0, j1 = np.searchsorted(ex, (x - c * 1.1, x + c * 1.1)); k0, k1 = np.searchsorted(-ey, (-y - c * 1.1, -y + c * 1.1))
        if j1 - j0 < 2 or k1 - k0 < 2: continue
        dx = (ex[j0:j1] - x) / c; dy = (ey[k0:k1, None] - y) / c; D = np.sqrt(dx ** 2 + dy ** 2); edge = np.clip((1 - D) / max(.03, .16 / c), 0, 1)
        l = dy * .85 + dx * sx * .45; body = np.clip((l + .75) / .75, 0, 1); a = edge * body ** 1.2 # melts away at the bottom
        h0 = np.clip((y + dy * c - el) / t, 0, 1); lit = np.clip((l + .55 * h0 - .28) / .26, 0, 1)[..., None]; lit = lit * lit * (3 - 2 * lit); mid = np.clip((l + .75 * h0 + .10) / .5, 0, 1)[..., None]
        v = P[2] + (P[1] - P[2]) * mid; v = v + (P[0] - v) * lit; a = a[..., None]; S = np.s_[k0:k1, j0:j1]; C[S] = C[S] * (1 - a) + v * a; A[S] = A[S] * (1 - a[..., 0]) + a[..., 0]
    v = C / np.maximum(A, 1e-4)[..., None]; up = np.clip((ey[:, None] - el) / t, 0, 1); f = (1 - np.clip(up / .42, 0, 1))[..., None] ** 1.4; v = v + (P[3] - v) * f * .85; v = v + (P[4] - v) * far
    a = np.clip(A * 1.3 - .1, 0, 1) * np.clip((ey[:, None] - el + t * .05) / (t * .16), 0, 1); J = np.arange(c0, c1) % W; a = a[..., None]; im[i0:i1, J] = im[i0:i1, J] * (1 - a) + v * a

def sky(n):
    top, mid, hor, *cl, sun, amt, tall, streak, seed = SKY[n]; r = np.random.default_rng(seed); P = [h(c) for c in cl] + [h(hor)]
    e = np.clip(EL / 90, 0, 1)[:, None, None]; g = np.clip(e / .32, 0, 1); im = h(hor) + (h(mid) - h(hor)) * g ** .62; im = im + (h(top) - im) * np.clip((e - .10) / .75, 0, 1) ** .8; im = np.broadcast_to(im, (H, W, 3)).copy()
    # brush streaks high up
    s = noise(r, 26, 5, 3); s = np.clip((s - .56) / .07, 0, 1) * np.clip((noise(r, 3, 7) - .46) / .1, 0, 1) * np.clip((EL[:, None] - 16) / 14, 0, 1) * np.clip((75 - EL[:, None]) / 20, 0, 1); s = gaussian_filter(s, (1.2, 5)); im += (P[0] - im) * s[..., None] * .55 * streak
    for far, k, w, t, lo, hi in ((.62, 26, (16, 34), (3.5, 7), .2, 1.2), (.30, 13, (26, 52), (8, 15), .4, 2.), (.0, 6, (44, 80), (20, 34), 1., 4.)):
        k = int(round(k * amt)); A = (np.arange(k) + r.uniform(-.32, .32, k)) * 360 / k + r.random() * 360; r.shuffle(A)
        for a in A: cloud(im, r, a, r.uniform(lo, hi), r.uniform(*w), r.uniform(*t) * tall, P, sun, far)
    for _ in range(int(9 * amt)): cloud(im, r, r.random() * 360, r.uniform(22, 48), r.uniform(12, 26), r.uniform(3.5, 7), P, sun, .1) # little ones overhead
    Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).resize((2048, 512), Image.LANCZOS).save(f"assets/sky/{n}.webp", quality=90); return n

if __name__ == "__main__":
    with ProcessPoolExecutor(3) as ex:
        for q in ex.map(sky, sys.argv[1:] or list(SKY)): print(q)
