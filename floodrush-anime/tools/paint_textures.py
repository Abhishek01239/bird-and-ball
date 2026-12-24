"""Turns the photographed textures into hand-painted looking ones: brush-like smoothing, few tones, no photographic grain.
python tools/paint_textures.py ../floodrush : reads the photographs from the realistic game, writes assets/tex, scan and prop here."""
import sys, os, glob, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as G, shift
from concurrent.futures import ProcessPoolExecutor
SRC = sys.argv[1] if len(sys.argv) > 1 else "../floodrush"

def brush(a, r, mode="wrap", sharp=6.):
    """edge-keeping brush: each point takes the calmest of eight dabs around it"""
    s = r * .5; m = np.stack([G(a[..., c], s, mode=mode) for c in range(3)], -1); l = a @ (.3, .59, .11); v = G(l * l, s, mode=mode) - G(l, s, mode=mode) ** 2
    num = 0; den = 0
    for k in range(8):
        t = k * np.pi / 4; d = (int(round(np.sin(t) * r * .8)), int(round(np.cos(t) * r * .8)))
        if mode == "wrap": mm, vv = np.roll(m, d, (0, 1)), np.roll(v, d, (0, 1))
        else:
            i = np.clip(np.arange(a.shape[0]) - d[0], 0, a.shape[0] - 1); j = np.clip(np.arange(a.shape[1]) - d[1], 0, a.shape[1] - 1); mm, vv = m[i][:, j], v[i][:, j]
        w = (1. / (1e-5 + np.maximum(vv, 0))) ** (sharp / 2); w = w[..., None]; num = num + mm * w; den = den + w
    return num / den

def tones(l, n, soft=.35):
    """few paint tones with soft borders"""
    q = l * n; f = np.floor(q); t = q - f; t = np.clip((t - .5) / soft + .5, 0, 1); return (f + t * t * (3 - 2 * t)) / n

def tex(p):
    """tiling surface: a grey painting around .5, the colour comes from the palette in scripts/mats.gd"""
    a = np.asarray(Image.open(p).convert("RGB"), float) / 255; n = os.path.basename(p)
    a = brush(brush(a, 9), 5); l = a @ (.3, .59, .11); lo = G(l, 90, mode="wrap"); l = l - lo * .75; s = l.std() + 1e-4
    l = .5 + np.clip((l - l.mean()) / s, -2.6, 2.6) * .105; l = tones(l, 7); l = G(l, .8, mode="wrap")
    im = Image.fromarray((np.clip(l, 0, 1) * 255).astype(np.uint8)); im = im.resize((512, 512 * im.height // im.width), Image.LANCZOS); im.save(f"assets/tex/{n}", quality=88); return n

def scan(p):
    d, n = p.split("/")[-2:]; im = Image.open(p)
    if n.endswith(".webp"): return n
    a = np.asarray(im.convert("RGB"), float) / 255; r = max(3, a.shape[0] // 170); a = brush(brush(a, r * 1.6, "nearest"), r, "nearest")
    l = a @ (.3, .59, .11); g = tones(np.clip(l, 0, 1), 8); a = a * (g / np.maximum(l, .02))[..., None]
    l = (a @ (.3, .59, .11))[..., None]; a = l + (a - l) * 1.25; a = np.clip(a, 0, 1)
    im = Image.fromarray((a * 255).astype(np.uint8)); w = min(512, im.width); im.resize((w, w * im.height // im.width), Image.LANCZOS).save(f"assets/{d}/{n}", quality=86); return n

if __name__ == "__main__":
    with ProcessPoolExecutor(3) as ex:
        A = [p for p in glob.glob(SRC + "/assets/tex/*_c.jpg")]; B = glob.glob(SRC + "/assets/scan/*_c.jpg") + glob.glob(SRC + "/assets/prop/*_c.jpg")
        print(len(list(ex.map(tex, A))), "surfaces", len(list(ex.map(scan, B))), "scans")
