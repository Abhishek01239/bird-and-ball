"""Sculpts the parked and floating cars with the tools of make_riders.py; output build/riders/car<k>.bin, then run tools/import_riders.gd.
Own designs, no real make. Front is -z, wheels stand on y = 0."""
import numpy as np, struct, sys, os
from concurrent.futures import ProcessPoolExecutor
from make_riders import Surf, mesh, smin, ell, TMP

def poly(P):
    P = np.array(P, float); Q = np.roll(P, -1, 0)
    def f(u, v):
        p = np.stack([u, v], 1); d = np.full(len(p), 1e9); s = np.zeros(len(p), bool)
        for a, b in zip(P, Q):
            e = b - a; w = p - a; t = np.clip(w @ e / (e @ e), 0, 1); d = np.minimum(d, np.linalg.norm(w - t[:, None] * e, axis=1))
            c = (a[1] > p[:, 1]) != (b[1] > p[:, 1]); x = a[0] + (p[:, 1] - a[1]) / (e[1] if e[1] else 1e-9) * e[0]; s ^= c & (p[:, 0] < x)
        return np.where(s, -d, d)
    return f
smax = lambda a, b, k: -smin(-a, -b, k)
box = lambda c, r, k=.02: (lambda p: np.linalg.norm(np.maximum(np.abs(p - np.array(c)) - np.array(r) + k, 0), axis=1) + np.minimum((np.abs(p - np.array(c)) - np.array(r) + k).max(1), 0) - k)
mir = lambda f: (lambda p: f(np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1)))

def car(k):
    t = ["hatch", "sedan", "van", "hatch", "sedan"][k]
    col = [(.72, .03, .02), (.90, .50, .02), (.80, .82, .82), (.03, .20, .55), (.10, .42, .33)][k]
    W, ax, az, bz, R = .90, .335, -1.36, 1.34, .335
    if t == "hatch":
        low = [(-2.02, .24), (-2.06, .52), (-1.95, .74), (-1.05, .92), (0, .97), (1.60, 1.0), (1.86, .92), (1.90, .5), (1.84, .24)]; bz = 1.24
        cab = [(-1.02, .88), (-.30, 1.42), (.15, 1.50), (1.25, 1.44), (1.78, .95)]; win = [(-.74, 1.0), (-.24, 1.37), (.18, 1.42), (1.10, 1.36), (1.38, 1.02)]; pil = (.42,)
    elif t == "sedan":
        low = [(-2.30, .24), (-2.34, .54), (-2.22, .74), (-1.10, .90), (0, .94), (1.5, .98), (2.20, .96), (2.32, .82), (2.32, .5), (2.26, .24)]
        cab = [(-1.02, .86), (-.22, 1.38), (.25, 1.45), (.95, 1.40), (1.72, .93)]; win = [(-.74, .97), (-.16, 1.33), (.28, 1.38), (.90, 1.33), (1.30, .99)]; pil = (.38,)
    else:
        W = .97; low = [(-2.30, .24), (-2.34, .56), (-2.24, .84), (-1.62, 1.06), (0, 1.10), (2.3, 1.10), (2.36, .9), (2.36, .5), (2.32, .24)]; bz = 1.46; az = -1.46
        cab = [(-1.66, 1.0), (-.96, 1.90), (-.6, 2.02), (2.24, 2.04), (2.36, 1.0)]; win = [(-1.30, 1.16), (-.86, 1.74), (-.10, 1.76), (-.10, 1.16)]; pil = (9.,)
    LP, CP, WP = poly(low), poly(cab), poly(win); zf, zb = low[1][0], low[-2][0]; top = max(c[1] for c in cab)
    def lower(p):
        x = np.abs(p[:, 0]); y, z = p[:, 1], p[:, 2]
        e = np.clip((np.abs(z - (zf + zb) / 2) / ((zb - zf) / 2) - .55) / .45, 0, 1); w = W - .16 * e ** 2.2 - .05 * np.clip((.5 - y) / .3, 0, 1) - .06 * np.clip((y - .72) / .3, 0, 1) ** 1.5 + .012 * np.exp(-((y - .74) / .03) ** 2)
        return smax(LP(z, y), x - w, .09)
    def cabin(p):
        x = np.abs(p[:, 0]); y, z = p[:, 1], p[:, 2]; b = .95 if t != "van" else 1.05
        w = W - .10 - (.24 if t != "van" else .10) * np.clip((y - b) / (top - b), 0, 1.2) - .05 * np.clip(np.abs(z - .3) / 1.6, 0, 1) ** 3
        return smax(CP(z, y), x - w, .10)
    wheel = lambda p: np.minimum(np.hypot(p[:, 1] - ax, p[:, 2] - az), np.hypot(p[:, 1] - ax, p[:, 2] - bz))
    seam = [(-.80 if t != "van" else -1.0, .30, 9), (pil[0] if pil[0] < 5 else .1, .30, 9)] + ([(1.16, .62, 9)] if t != "van" else [(1.3, .4, 9)])
    def shell(p):
        d = smin(lower(p), cabin(p), .05 if t != "van" else .09); x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        for s0, a, b in seam: d = d + .012 * np.exp(-((z - s0) / .010) ** 2) * (y > a) * (y < 1.0) * (x > W - .3)
        hz = -1.02 if t != "van" else -1.60; d = d + .010 * np.exp(-((z - hz) / .010) ** 2) * (y > .8) * (x < .72)          # bonnet
        return d
    def body(p): return smax(shell(p), np.where(np.abs(p[:, 0]) > .48, .405 - wheel(p), -1), .03)
    strip = lambda g, out: (lambda p: np.maximum(shell(p) - out, g(p)))
    S = [Surf("car", [(body, col, 0, .001)], h=.02)]
    A = lambda p: (np.abs(p[:, 0]), p[:, 1], p[:, 2])
    def side(p): x, y, z = A(p); return np.maximum(np.maximum(WP(z, y) + .012, .5 - x), .032 - np.abs(z - pil[0]))
    gl = (.012, .016, .02); wy = (1.0, 1.36) if t == "hatch" else ((.965, 1.32) if t == "sedan" else (1.14, 1.80))
    ws = lambda p: np.maximum(np.maximum(np.maximum(A(p)[0] - (.66 - .22 * (p[:, 1] - wy[0]) - (0 if t != "van" else -.12)), wy[0] - p[:, 1]), p[:, 1] - wy[1]), p[:, 2] - (-.05 if t != "van" else -.7))
    rs = lambda p: np.maximum(np.maximum(np.maximum(A(p)[0] - (.60 - .2 * (p[:, 1] - wy[0])), wy[0] + .04 - p[:, 1]), p[:, 1] - wy[1]), (.95 if t != "van" else 2.0) - p[:, 2])
    for g in (side, ws, rs): S.append(Surf("glass", [(strip(g, .004), gl, 0, .001)], h=.017))
    dk = (.022, .023, .026); x0 = W - .36
    S.append(Surf("trim", [(strip(lambda p: np.maximum(p[:, 1] - .36, -np.where(np.abs(p[:, 0]) > .48, wheel(p) - .43, 1)), .010), dk, 0, .001)], h=.024))
    gy = .60 if t != "van" else .66
    S.append(Surf("trim", [(strip(lambda p: np.maximum(np.maximum(A(p)[0] - .42, np.abs(p[:, 1] - gy) - .058), p[:, 2] + 1.5), .006), dk, 0, .001)], h=.018))
    S.append(Surf("chrome", [(strip(lambda p: np.maximum(np.maximum(A(p)[0] - .43, np.abs(np.abs(p[:, 1] - gy) - .068) - .010), p[:, 2] + 1.5), .012), (.7, .72, .74), 0, .001)], h=.015))
    S.append(Surf("lampw", [(strip(lambda p: np.maximum(box((x0 + .16, gy + .03, zf + .1), (.17, .070, .32), .03)(np.abs(p) * [1, 1, 0] + p * [0, 0, 1]), p[:, 2] + 1.5), .012), (1., .97, .90), 0, .001)], h=.015))
    S.append(Surf("lampr", [(strip(lambda p: np.maximum(box((W - .17, gy + .14, zb), (.15, .085 if t != "van" else .2, .26), .03)(np.abs(p) * [1, 1, 0] + p * [0, 0, 1]), 1.2 - p[:, 2]), .012), (.80, .02, .015), 0, .001)], h=.015))
    S.append(Surf("cloth", [(strip(lambda p: np.maximum(np.maximum(A(p)[0] - .25, np.abs(p[:, 1] - .50) - .055), 1.2 - p[:, 2]), .012), (.80, .80, .74), 0, .001)], h=.018))
    S.append(Surf("car", [(mir(lambda p: smin(ell((W + .075, 1.0 if t != "van" else 1.2, -.62 if t != "van" else -1.12), (.085, .062, .055))(p), box((W - .02, .96 if t != "van" else 1.14, -.62 if t != "van" else -1.12), (.09, .018, .03))(p), .03)), col, 0, .001)], h=.016))
    hs = [(z, (.80 if t != "van" else .86)) for z in ((.22, 1.0) if t != "van" else (-.1,))]
    S.append(Surf("chrome", [(mir(lambda p: np.min([box((W - .012, y, z), (.030, .013, .075), .012)(p) for z, y in hs], 0)), (.7, .72, .74), 0, .001)], h=.012))
    for z0 in (az, bz):
        def r2(p, z0=z0): return np.hypot(p[:, 1] - ax, p[:, 2] - z0)
        tyre = lambda p, z0=z0: smax(smax(r2(p, z0) - R, np.abs(np.abs(p[:, 0]) - (W - .115)) - .10, .03), .205 - r2(p, z0), .02)
        def rim(p, z0=z0):
            r = r2(p, z0); a = np.arctan2(p[:, 1] - ax, p[:, 2] - z0); sp = np.abs((a * 5 / (2 * np.pi)) % 1 - .5) * 2 * np.pi / 5 * r; dish = np.abs(np.abs(p[:, 0]) - (W - .075)) - .022
            return np.minimum(np.maximum(np.minimum(np.maximum(r - .20, (.034 + .02 * r) * 1.0 - (np.pi / 5 * r - sp) * -1 - np.pi / 5 * r + .0), r - .062), dish), np.maximum(np.abs(r - .200) - .016, np.abs(np.abs(p[:, 0]) - (W - .07)) - .035))
        S += [Surf("trim", [(tyre, (.016, .016, .018), 0, .001)], h=.019), Surf("chrome", [(rim, (.62, .64, .67), 0, .001)], h=.014)]
    if k == 1: S.append(Surf("lampw", [(box((0, 1.52, .3), (.20, .065, .09), .03), (1., .85, .45), 0, .001)], h=.015))
    return S

def job(k):
    S = car(k); o = bytearray(); n = []
    solid = lambda v: np.min([s.d(v) for s in S[:1]], 0); G = lambda v: np.minimum(solid(v), v[:, 1] + .02)
    o += struct.pack("<I", 2)
    for nm, f in (("hi", 1), ("lo", 2.6)):
        use = S if f == 1 else [s for s in S if s.mat not in ("chrome", "cloth") or s.h > .013 and f == 1]
        o += struct.pack("<16s3fI", nm.encode(), 0, 0, 0, len(use)); t = 0
        for s in use:
            h = min(s.h * f, .034) if s.mat != "car" else s.h * f; v, n_, c, ao, L, F = mesh(s, h, G, .955 if f == 1 else .983, None, 2.7); t += len(F)
            o += struct.pack("<16sII", s.mat.encode(), len(v), len(F)) + np.hstack([v, n_, c, ao[:, None], L[:, None]]).astype("<f4").tobytes() + F.astype("<u4").tobytes()
        n.append(t)
    open(os.path.join(TMP, f"car{k}.bin"), "wb").write(o); return f"car{k}: {n} triangles"

if __name__ == "__main__":
    with ProcessPoolExecutor(3) as ex:
        for r in ex.map(job, [int(a) for a in sys.argv[1:]] or range(5)): print(r)
