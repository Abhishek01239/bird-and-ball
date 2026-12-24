"""Draws the surfaces of the Japanese town: roof tiles, timber, plaster, lattice, paper screens, shop signs, leaf clusters.
Greys around .5 are coloured by the palette in scripts/mats.gd. Signs are pictures of everyday words, drawn with the IPA Gothic font."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter as G
O = "assets/tex/"; r = np.random.default_rng(7); N = 512
def save(a, n): Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(O + n + "_c.jpg", quality=90)
def blot(s, k=1.): a = G(r.random((N, N)), s, mode="wrap"); a = (a - a.mean()) / a.std(); return np.clip(a * .5, -1, 1) * k
Y, X = np.mgrid[0:N, 0:N] / N
def step(a, x, w=.01): t = np.clip((x - a) / w * .5 + .5, 0, 1); return t * t * (3 - 2 * t)

# rounded roof tiles, 8 across, 6 rows
u, v = X * 8 % 1, Y * 6 % 1; tone = r.random((6, 8))[(Y * 6).astype(int) % 6, (X * 8).astype(int) % 8]
rib = np.exp(-((u - .5) / .20) ** 2); a = .44 + .10 * (tone > .72) - .05 * (tone < .2) + .20 * step(.55, rib, .10) + .10 * step(.90, rib, .06) - .20 * step(.12, .12 - np.minimum(abs(u - .16), abs(u - .84)) + .06, .05); lip = v + .10 * np.cos((u - .5) * 6.28) ; a -= .26 * step(.93, lip, .04); a += .12 * step(.80, lip, .03) * (1 - step(.90, lip, .03)); save(a, "kawara")
# dark timber boards, upright
u = X * 6 % 1; i = (X * 6).astype(int) % 6; a = .5 + (r.random(6)[i] - .5) * .18; g = G(r.random((N, N)), (40, 1.6), mode="wrap"); g = (g - g.mean()) / g.std(); a += .10 * step(.9, g, .3) - .09 * step(.9, -g, .3); a -= .30 * step(.5, .5 - np.minimum(u, 1 - u) + .015, .02); a -= .1 * step(.0, blot(18) - .75, .1); save(a, "timber")
# plaster with a few soft brush washes
a = .52 + .07 * step(.45, blot(34), .25) - .06 * step(.55, blot(24), .2) - .10 * step(.62, G(r.random((N, N)), (2.2, 14), mode="wrap") * 1.1, .02); save(a, "plaster")
# upright lattice in front of a warm room
u = X * 14 % 1; a = np.where(abs(u - .5) < .24, .26, .74); v = Y * 2 % 1; a = np.where(abs(v - .5) < .035, .24, a); a = np.where((abs(u - .5) < .24) & (u < .34), .36, a); save(G(a, .7, mode="wrap"), "koshi")
# paper screen: dark frame, warm paper
u, v = X * 4 % 1, Y * 3 % 1; a = .78 + blot(40) * .05; a = np.where((u < .055) | (u > .945) | (v < .04) | (v > .96), .22, a); a = np.where((X < .03) | (X > .97), .16, a); save(G(a, .7, mode="wrap"), "shoji")
# storehouse wall: dark square tiles, raised white joints set as diamonds
u, v = (X + Y) * 4 % 1, (X - Y) * 4 % 1; m = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)); a = np.where(m < .11, .86, .22 + .06 * (blot(20) > .2)); a = np.where((m > .11) & (m < .15), .12, a); save(G(a, .8, mode="wrap"), "namako")
# dressed stone blocks
a = np.full((N, N), .5)
for row in range(4):
    w = 3 if row % 2 else 4; off = .5 / w * (row % 2); u = (X + off) * w % 1; i = ((X + off) * w).astype(int) % w; v = Y * 4 % 1; M = (Y * 4).astype(int) == row; q = np.minimum(np.minimum(u, 1 - u) / w, np.minimum(v, 1 - v) / 4); b = .50 + (r.random(w)[i] - .5) * .16 + .10 * step(.03, .045 - np.minimum(v / 4, 1), .01); b -= .30 * step(.0, .010 - q, .006); a = np.where(M, b, a)
save(a + .07 * step(.4, blot(12), .15) - .07 * step(.5, blot(9), .12), "ishi")

# signs: 4 x 4 cells of 256, coloured
F = "/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf"; im = Image.new("RGB", (1024, 1024)); d = ImageDraw.Draw(im)
W = [("ラーメン", "c9281f", "fff3dc"), ("和菓子", "f4e6cb", "3a2a26"), ("お茶", "2f7d4a", "fdf6e0"), ("そば", "24365e", "f6ecd6"), ("本屋", "f0b531", "33261f"), ("さかな", "2370b8", "ffffff"), ("花", "f3a9bf", "7a1f3c"), ("薬", "ffffff", "1f8a5b"), ("写真", "1f2340", "ffd45e"), ("電気", "ffd23c", "b3221d"), ("ゆ", "2b4f9e", "ffffff"), ("氷", "eaf8ff", "d3302a"), ("市場", "e4572e", "fff6df"), ("水", "19a0b5", "ffffff"), ("空", "7ec3ee", "ffffff"), ("川", "f7efdc", "2459a8")]
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
for i, (t, bg, fg) in enumerate(W):
    x, y = i % 4 * 256, i // 4 * 256; d.rectangle((x, y, x + 255, y + 255), hx(bg)); d.rectangle((x + 9, y + 9, x + 246, y + 246), outline=hx(fg), width=5); n = len(t)
    if n == 4: s = 100; P = [(j % 2, j // 2, c) for j, c in enumerate(t)]; at = [(28 + a * 100, 28 + b * 100, c) for a, b, c in P]
    elif n == 3: s = 78; at = [(89, 12 + j * 77, c) for j, c in enumerate(t)]
    elif n == 2: s = 112; at = [(72, 14 + j * 114, c) for j, c in enumerate(t)]
    else: s = 196; at = [(30, 30, t)]
    f = ImageFont.truetype(F, s)
    for a, b, c in at: d.text((x + a, y + b), c, hx(fg), f, stroke_width=max(2, s // 26), stroke_fill=hx(fg))
im.save(O + "signs_c.jpg", quality=92)

# leaf clusters with a soft round outline: alpha = shape, grey = light and dark leaves
def leaves(n, k, sz, asp, petal):
    big = 1024; im = Image.new("LA", (big, big), (128, 0)); c = big / 2
    for i in range(k):
        q = np.sqrt(r.random()) ** .8; t = r.random() * 6.283; R = q * big * .40 * (1 + .10 * np.sin(t * 5)); x, y = c + np.cos(t) * R, c + np.sin(t) * R; s = sz * r.uniform(.75, 1.2) * (1.15 - .4 * q)
        l = Image.new("LA", (int(s * 2.4),) * 2, (0, 0)); dd = ImageDraw.Draw(l); m = s * 1.2; g = int(np.clip(112 + 95 * (-np.sin(t) * q * .0 + (c - y) / big * 1.1) + r.uniform(-46, 46), 40, 235))
        if petal:
            for p in range(5): a = p * 1.2566 + r.random(); px, py = m + np.cos(a) * s * .42, m + np.sin(a) * s * .42; dd.ellipse((px - s * .40, py - s * .40, px + s * .40, py + s * .40), (g, 255))
        else: dd.polygon([(m - s, m), (m - s * .35, m - s * asp), (m + s * .4, m - s * asp * .8), (m + s, m), (m + s * .4, m + s * asp * .8), (m - s * .35, m + s * asp)], (g, 255))
        l = l.rotate(r.random() * 360 if not petal else 0, Image.BICUBIC); im.alpha_composite(l.convert("LA"), (int(x - l.width / 2), int(y - l.height / 2))) if im.mode == "RGBA" else im.paste(l, (int(x - l.width / 2), int(y - l.height / 2)), l.getchannel("A"))
    a = np.asarray(im.getchannel("A"), float) / 255; g = np.asarray(im.getchannel("L"), float); w = G(a, 24); gg = np.where(a > .5, g, G(g * a, 24) / np.maximum(w, 1e-3)); o = Image.merge("RGBA", [Image.fromarray(np.clip(gg, 0, 255).astype(np.uint8))] * 3 + [Image.fromarray((a * 255).astype(np.uint8))]); o.resize((256, 256), Image.LANCZOS).save(O + n + ".webp", quality=92)
leaves("leaf_round", 360, 62, .52, False); leaves("leaf_blossom", 400, 46, 1, True); leaves("leaf_long", 380, 78, .26, False)
# cel droplets and puffs for spray, 2 x 2 frames
big = 1024; im = Image.new("RGBA", (big, big), (255, 255, 255, 0)); d = ImageDraw.Draw(im)
for f in range(4):
    x0, y0 = f % 2 * 512, f // 2 * 512
    for c, off, sc in (((176, 226, 243, 255), 0, 1.), ((255, 255, 255, 255), -14, .82)):
        rr = np.random.default_rng(f)
        for i in range(9): t, q = rr.random() * 6.283, rr.random() ** .6; s = (118 - 70 * q) * sc; x, y = x0 + 256 + np.cos(t) * q * 128 + off * .4, y0 + 256 + np.sin(t) * q * 128 + off; d.ellipse((x - s, y - s, x + s, y + s), c)
im.resize((256, 256), Image.LANCZOS).save(O + "spray.png")
# foam: red = drawn web of cells (bright lines), green = soft blobs, both tiling
from scipy.spatial import cKDTree
def web(n, warp):
    p = r.random((n, 2)); q = np.concatenate([p + (i, j) for i in (-1, 0, 1) for j in (-1, 0, 1)]); wx, wy = (G(r.random((N, N)), 26, mode="wrap") for _ in "ab"); wx = (wx - wx.mean()) / wx.std() * warp; wy = (wy - wy.mean()) / wy.std() * warp
    d, _ = cKDTree(q).query(np.stack([X + wx, Y + wy], -1).reshape(-1, 2), k=2); return (d[:, 1] - d[:, 0]).reshape(N, N) * n ** .5
a, b = web(70, .016), web(260, .008); R = np.clip(1 - a / .62, 0, 1) ** 1.15 * .85 + np.clip(1 - b / .6, 0, 1) ** 1.6 * .28; g = G(r.random((N, N)), 15, mode="wrap") + G(r.random((N, N)), 34, mode="wrap") * 1.6; g = np.argsort(np.argsort(g.ravel())).reshape(N, N) / N / N
Image.fromarray((np.clip(np.stack([G(R, 1.2, mode="wrap"), g, R * 0], -1), 0, 1) * 255).astype(np.uint8)).save(O + "foam.jpg", quality=95, subsampling=0)
