"""Draws the foliage of the wild places: cedar boughs, palm fronds, grass tufts, maple leaves, thatch.
Alpha = shape, grey = painted light and dark (coloured by the palette in scripts/mats.gd). All shapes are drawn here, nothing is traced."""
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as G
O = "assets/tex/"; r = np.random.default_rng(11); B = 1024
def new(): im = Image.new("LA", (B, B), (128, 0)); return im, ImageDraw.Draw(im)
def save(im, n, size=(256, 256)):
    a = np.asarray(im.getchannel("A"), float) / 255; g = np.asarray(im.getchannel("L"), float); w = G(a, 24); gg = np.where(a > .5, g, G(g * a, 24) / np.maximum(w, 1e-3))
    o = Image.merge("RGBA", [Image.fromarray(np.clip(gg, 0, 255).astype(np.uint8))] * 3 + [Image.fromarray((a * 255).astype(np.uint8))]); o.resize(size, Image.LANCZOS).save(O + n + ".webp", quality=92)
def blade(d, x, y, a, L, w, g, bend=0.):
    """tapering stroke from (x, y), a = angle, bent on the way"""
    P, Q = [], []
    for i in range(9):
        t = i / 8; b = a + bend * t; x1, y1 = x + np.cos(b) * L * t, y + np.sin(b) * L * t; h = w * (1 - t) ** .7 * (.55 + .45 * min(1, t * 5)); P.append((x1 - np.sin(b) * h, y1 + np.cos(b) * h)); Q.append((x1 + np.sin(b) * h, y1 - np.cos(b) * h))
    d.polygon(P + Q[::-1], (int(np.clip(g, 20, 245)), 255))

# one stretch of a cedar's skirt: solid at the top, pointed boughs hanging at the bottom, light catching the tips
im, d = new(); d.rectangle((0, 0, B, B * .42), (74, 255))
for row, (y, L, g) in enumerate([(.10, .86, 62), (.06, .74, 92), (.02, .60, 122), (-.04, .46, 150), (-.08, .30, 176)]):
    n = 13 - row
    for i in range(n + 1):
        x = (i + r.uniform(-.25, .25) + (row % 2) * .5) / n * B; l = L * r.uniform(.80, 1.12) * B
        blade(d, x, y * B, np.pi / 2 + r.uniform(-.10, .10), l, B / n * .62, g + r.uniform(-14, 14))
        for k in range(7):
            t = r.uniform(.35, .92); blade(d, x, y * B + l * t * .9, np.pi / 2 + (1 if k % 2 else -1) * r.uniform(.25, .6), B * .10 * (1.3 - t), 11, g + r.uniform(-6, 30))
save(im, "leaf_fir")

# palm frond along x: rib in the middle, leaflets sweeping forward
im, d = new()
for s in (-1, 1):
    for i in range(34):
        t = i / 33; x = B * (.02 + .74 * t); L = B * .45 * np.sin(np.pi * (.10 + .84 * t)) ** .7 * r.uniform(.88, 1.06); a = s * (1.18 - .62 * t); blade(d, x, B / 2, a, L, 19, 150 + 60 * (s < 0) - 40 + r.uniform(-22, 26), -s * .22)
blade(d, 0, B / 2, 0, B * .97, 13, 225); save(im, "leaf_frond")

# grass tuft fanned out from the bottom
im, d = new()
for i in range(58):
    u = r.uniform(-1, 1); h = r.uniform(.55, 1.) * (1 - .35 * u * u); z = i / 58; blade(d, B * (.5 + u * .16), B * 1.0, -np.pi / 2 + u * .55, B * .93 * h, 19, 80 + 120 * z + r.uniform(-15, 15), u * r.uniform(.3, .9))
save(im, "leaf_tuft")

# maple leaves in a loose spray
im, d = new()
for i in range(230):
    q = np.sqrt(r.random()); t = r.random() * 6.283; cx, cy = B * (.5 + .39 * q * np.cos(t)), B * (.5 + .39 * q * np.sin(t)); s = B * .098 * r.uniform(.75, 1.2) * (1.15 - .35 * q); a0 = r.random() * 6.283; g = np.clip(118 + 95 * (B / 2 - cy) / B * 1.2 + r.uniform(-48, 48), 40, 235); P = []
    for k in range(7):
        a = a0 + (k - 3) * .72; l = s * [.55, .85, 1.05, 1.2, 1.05, .85, .55][k]; P += [(cx + np.cos(a - .30) * s * .38, cy + np.sin(a - .30) * s * .38), (cx + np.cos(a - .09) * l * .72, cy + np.sin(a - .09) * l * .72), (cx + np.cos(a) * l, cy + np.sin(a) * l), (cx + np.cos(a + .09) * l * .72, cy + np.sin(a + .09) * l * .72)]
    d.polygon(P, (int(g), 255))
save(im, "leaf_maple")

# thatch: reed ends in thick courses, tiles in both directions
N = 512; Y, X = np.mgrid[0:N, 0:N] / N; g = G(r.random((N, N)), (26, 1.3), mode="wrap"); g = (g - g.mean()) / g.std(); v = (Y * 4 + .03 * np.sin(X * 6.283 * 5) + .02 * np.sin(X * 6.283 * 11)) % 1
a = .54 + .09 * (g > .7) - .10 * (g < -.8) + .10 * (v < .5) - .24 * np.exp(-((v - .96) / .05) ** 2); Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(O + "thatch_c.jpg", quality=90)
