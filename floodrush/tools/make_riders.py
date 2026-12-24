"""Sculpts the five riders from smooth-blended signed distance fields and writes build/riders/rider<k>.bin.
Needs numpy, scikit-image, fast-simplification. Axes as in the game: y up, -z forward. Then run tools/import_riders.gd.
File: parts > surfaces > vertices (pos, normal, rgb + open sky, fur length)."""
import numpy as np, struct, sys, os
from skimage.measure import marching_cubes
from concurrent.futures import ProcessPoolExecutor
import fast_simplification as fs
V = lambda *a: np.array(a, float)
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "rider")

TMP = os.path.join(os.path.dirname(__file__), "..", "build", "riders")

def rot(e):
    x, y, z = e
    X = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    Y = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    Z = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return Y @ X @ Z

def ell(c, r, e=(0, 0, 0)):
    c, r, R = V(*c), V(*r), rot(e)
    def f(p):
        q = (p - c) @ R; a = np.linalg.norm(q / r, axis=1); b = np.linalg.norm(q / r ** 2, axis=1)
        return a * (a - 1) / np.maximum(b, 1e-6)
    return f

def cap(a, b, ra, rb=None):
    a, b = V(*a), V(*b); rb = ra if rb is None else rb
    def f(p):
        t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        return np.linalg.norm(p - a - t[:, None] * (b - a), axis=1) - (ra + (rb - ra) * t)
    return f

def torus(c, R, r, e=(0, 0, 0), sq=(1, 1)):
    c, M = V(*c), rot(e)
    def f(p):
        q = (p - c) @ M; a = np.sqrt((q[:, 0] / sq[0]) ** 2 + (q[:, 2] / sq[1]) ** 2)
        return np.hypot(a - R, q[:, 1]) - r
    return f

def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)

class Surf:
    """prims: (sdf, colour, fur length, blend). paint: (sdf, colour, softness, fur or None)."""
    def __init__(s, mat, prims, paint=(), h=.007, cut=None): s.mat, s.prims, s.paint, s.h, s.cut = mat, prims, paint, h, cut
    def d(s, p):
        o = None
        for q in s.prims: v = q[0](p); o = v if o is None else smin(o, v, q[3])
        if s.cut is not None: o = -smin(-o, s.cut(p), .008)
        return o
    def look(s, p):
        w = np.stack([np.exp(-np.maximum(q[0](p), -.02) / .012) for q in s.prims], 1); w /= w.sum(1, keepdims=True)
        c = w @ np.array([q[1] for q in s.prims], float); f = w @ np.array([q[2] for q in s.prims], float)
        for q in s.paint:
            a = np.clip(.5 - q[0](p) / q[2], 0, 1); a = a * a * (3 - 2 * a); c = c * (1 - a[:, None]) + np.array(q[1]) * a[:, None]
            if len(q) > 3 and q[3] is not None: f = f * (1 - a) + q[3] * a
        return c, f

def mesh(s, h, solid, cut=.86, over=None, span=.62):
    g = np.arange(-span, span, .04 if span < 1 else .07); P = np.stack(np.meshgrid(g, g, g, indexing="ij"), -1).reshape(-1, 3)
    m = .05 if span < 1 else .10; near = P[s.d(P) < m]
    lo, hi = near.min(0) - m, near.max(0) + m
    ax = [np.arange(lo[i], hi[i], h) for i in range(3)]; sh = [len(a) for a in ax]
    D = np.concatenate([s.d(np.stack(np.meshgrid([x], ax[1], ax[2], indexing="ij"), -1).reshape(-1, 3)) for x in ax[0]]).reshape(sh)
    v, f, _, _ = marching_cubes(D, 0, spacing=(h, h, h)); v = v + lo
    v, f = fs.simplify(v.astype(np.float32), f.astype(np.int32), cut, agg=3); v = v.astype(float)
    e = 1.5e-3; n = np.stack([s.d(v + d) - s.d(v - d) for d in np.eye(3) * e], 1); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    t = v[f]; fn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    if (fn * n[f[:, 0]]).sum() < 0: f = f[:, ::-1]
    if over is not None: # what lies under other parts is never seen
        hid = over(v) < -.005; f = f[~hid[f].all(1)]; use = np.unique(f); m = np.zeros(len(v), int); m[use] = np.arange(len(use)); v, n, f = v[use], n[use], m[f]
    c, L = s.look(v)
    ao = np.zeros(len(v)); 
    for i, q in enumerate((.02, .045, .09, .15)): ao += np.clip((q - solid(v + n * q)) / q, 0, 1) * (.38, .28, .2, .14)[i]
    return v, n, c, np.clip(1 - ao * 1.15, .12, 1), L, f

def eyes(x, y, z, r, iris=(.02, .012, .008)):
    o = []
    for s in (-1, 1): o += [("eye", [(ell((s * x, y, z), (r, r * 1.1, r * .8)), iris, 0, .001)]), ("white", [(ell((s * x - s * r * .30, y + r * .42, z - r * .72), (r * .25, r * .28, r * .14)), (1, 1, 1), 0, .001)])]
    return o

def goggles(y, tilt, R, col, lens, sq=(1, 1)):
    """strap round the head, glasses pushed up on the forehead"""
    e = (tilt, 0, 0); M = rot(e); o = [Surf("cloth", [(torus((0, y, 0), R, .017, e, sq), (.035, .035, .042), 0, .004), (torus((0, y + .012, 0), R + .004, .006, e, sq), col, 0, .003)], h=.0055)]
    fr, le = [], []
    for s in (-1, 1):
        p = M @ V(s * .068, .012, -R * sq[1] - .004) + V(0, y, 0); t = (tilt + np.pi / 2, s * .30, 0)
        fr.append((torus(tuple(p), .050, .015, (tilt - 1.42, 0, 0)), col, 0, .01)); le.append((ell(tuple(p), (.050, .046, .018), (tilt, 0, 0)), lens, 0, .001))
    return o + [Surf("gloss", fr, h=.005), Surf("lens", le, h=.0055)]

def rider(k):
    H = V(0, .72, -.005)                       # where the head joins, in body space
    coat, belly, dark = [((.20, .098, .045), (.62, .45, .29), (.045, .026, .018)), ((.125, .43, .045), (.72, .78, .36), (.03, .12, .02)), ((.52, .125, .025), (.055, .030, .024), (.055, .030, .024)),
                         ((.40, .44, .49), (.74, .76, .77), (.10, .11, .125)), ((.235, .235, .24), (.52, .51, .49), (.030, .030, .034))][k]
    vest, trim = [((.93, .30, .012), (.98, .80, .10)), ((.90, .10, .20), (.98, .92, .85)), ((.02, .30, .62), (.98, .78, .10)), ((.95, .52, .02), (.05, .18, .45)), ((.03, .52, .42), (.98, .85, .22))][k]
    cream = (.86, .76, .62)
    fur = [.024, 0, .030, .010, .027][k]
    # --- body
    B = [(ell((0, .33, .05), (.185, .225, .165)), coat, fur, .05), (ell((0, .50, .02), (.150, .150, .130)), coat, fur, .07), (cap((0, .52, .01), (0, .64, 0), .105, .10), coat, fur, .05)]
    for s in (-1, 1): B += [(ell((s * .15, .24, -.05), (.088, .088, .16), (.1, -s * .35, 0)), coat, fur, .04), (cap((s * .19, .30, -.18), (s * .21, .36, -.27), .050, .046), coat if k in (0, 1, 3) else dark, fur * .5, .03),
                               (ell((s * .215, .375, -.31), (.058, .034, .072), (-.5, -s * .3, 0)), coat if k == 1 else dark, fur * .25, .02)]
    body = [Surf("fur", B, [(ell((0, .36, -.14), (.13, .24, .12)), belly, .05)])]
    # --- life vest: a puffy shell with quilted seams, straps, buckle and a grab loop
    pad = [(ell((0, .425, .035), (.206, .170, .182)), vest, 0, .02), (ell((0, .53, .02), (.170, .085, .150)), vest, 0, .05)]
    seam = lambda p: .0045 * np.clip(1 - np.abs(((p[:, 1] - .30) / .062) % 1 - .5) * 2, 0, 1) ** .45
    def v0(p): return np.maximum(pad[0][0](p) * 0 + smin(pad[0][0](p), pad[1][0](p), .05) - seam(p) * 1.6, np.maximum(-(np.hypot(p[:, 0], (p[:, 1] - .635) * .9) - .075), .285 - p[:, 1]))
    arm = lambda p: np.minimum(ell((.215, .515, .01), (.072, .080, .080))(p), ell((-.215, .515, .01), (.072, .080, .080))(p))
    body.append(Surf("cloth", [(v0, vest, 0, .001)], h=.0065, cut=arm))
    strip = lambda g, out: (lambda p: np.maximum(v0(p) - out, g(p)))
    body.append(Surf("cloth", [(strip(lambda p: np.maximum(np.abs(np.abs(p[:, 0]) - .098) - .016, .30 - p[:, 1]), .006), (.05, .05, .06), 0, .001)], h=.0058, cut=arm))
    body.append(Surf("cloth", [(strip(lambda p: np.maximum(np.maximum(np.abs(p[:, 1] - .462) - .019, np.abs(p[:, 0]) - .074), -p[:, 2]), .007), trim, 0, .001)], h=.0055))
    body.append(Surf("cloth", [(strip(lambda p: np.maximum(np.abs(p[:, 0]) - .010, p[:, 2]), .006), trim, 0, .001)], h=.0055))
    body.append(Surf("cloth", [(torus((0, .600, .012), .112, .021, (.12, 0, 0), (1, .92)), vest, 0, .01)], h=.006))
    for y in (.375,): body.append(Surf("cloth", [(torus((0, y, .036), .2145, .010, (0, 0, 0), (1, .885)), (.045, .045, .055), 0, .002)], h=.0055))
    body.append(Surf("gloss", [(ell((0, .375, -.158), (.034, .020, .014)), (.04, .04, .045), 0, .002), (torus((0, .600, .135), .024, .0065, (np.pi / 2, 0, 0)), trim, 0, .002)], h=.004))
    # --- head
    E, G = [], []
    if k == 0:
        h = [(ell((0, .02, 0), (.188, .165, .178)), coat, fur, .05), (ell((0, -.045, -.105), (.122, .082, .095)), cream, fur * .45, .05)]
        for s in (-1, 1): h += [(ell((s * .055, -.052, -.165), (.062, .048, .042)), cream, fur * .35, .03), (ell((s * .155, .105, .02), (.044, .046, .026), (0, 0, -s * .5)), coat, fur * .4, .02)]
        pt = [(ell((0, -.15, -.06), (.17, .10, .16)), cream, .08)] + [(ell((s * .158, .110, -.004), (.026, .028, .02)), (.42, .22, .15), .02, .004) for s in (-1, 1)]
        nose = (0, -.012, -.205); nr = (.042, .027, .022); E = eyes(.088, .045, -.148, .036)
        G = goggles(.098, .34, .186, (.98, .62, .03), (.05, .30, .55), (1, .95))
    elif k == 1:
        h = [(ell((0, -.01, 0), (.215, .128, .180)), coat, 0, .05), (ell((0, -.05, -.06), (.190, .080, .140)), coat, 0, .04)]
        for s in (-1, 1): h += [(ell((s * .125, .105, -.055), (.078, .078, .074)), coat, 0, .035)]
        pt = [(ell((0, -.13, -.05), (.21, .10, .18)), belly, .06), (lambda p: np.maximum(np.abs(p[:, 1] + .047 + .10 * p[:, 0] ** 2 * 8) - .003, p[:, 2] + .06), dark, .005)] + [(ell((x, .06 + .02 * (i % 2), .06 + .05 * (i % 3)), (.030, .05, .030)), dark, .02) for i, x in enumerate((-.12, -.05, .03, .11, .0))]
        nose = None
        for s in (-1, 1): E += [("eye", [(ell((s * .140, .118, -.088), (.056, .058, .046)), (.95, .42, .02), 0, .001)]), ("eye", [(ell((s * .150, .120, -.128), (.030, .020, .013), (0, -s * .3, 0)), (.004, .004, .004), 0, .001)]), ("white", [(ell((s * .134, .142, -.137), (.009, .009, .006)), (1, 1, 1), 0, .001)])]
    elif k == 2:
        h = [(ell((0, .01, 0), (.200, .160, .172)), coat, fur, .05), (ell((0, -.045, -.12), (.082, .058, .080)), cream, fur * .4, .05)]
        for s in (-1, 1): h += [(ell((s * .11, -.04, -.05), (.090, .080, .090)), cream, fur * 1.1, .04), (ell((s * .140, .150, .015), (.062, .082, .030), (0, 0, -s * .42)), cream, fur * .8, .025)]
        pt = []
        for s in (-1, 1): pt += [(ell((s * .138, .150, -.018), (.036, .054, .024), (0, 0, -s * .42)), dark, .02, .008), (ell((s * .105, -.055, -.13), (.018, .075, .05), (0, 0, s * .35)), coat, .03), (ell((s * .070, .088, -.135), (.034, .020, .04)), cream, .02), (ell((s * .15, .11, .06), (.05, .08, .045)), coat, .04)]
        nose = (0, -.018, -.200); nr = (.031, .022, .018); E = eyes(.082, .038, -.142, .033)
        G = goggles(.088, .40, .188, (.10, .45, .85), (.65, .22, .02), (1, .90))
    elif k == 3:
        h = [(ell((0, .01, 0), (.192, .172, .185)), coat, fur, .05), (ell((0, -.05, -.115), (.105, .075, .085)), belly, fur * .5, .05)]
        for s in (-1, 1): h += [(ell((s * .048, -.055, -.165), (.058, .048, .048)), belly, fur * .3, .02)]
        pt = [(ell((0, -.16, -.04), (.19, .10, .18)), belly, .08)] + [(ell((x, y, z), (.030, .024, .030)), dark, .025) for x, y, z in ((-.08, .15, .06), (.05, .17, .04), (.12, .12, .08), (-.13, .08, .11), (.02, .12, .14), (-.03, .05, .18), (.09, .03, .16))]
        nose = (0, -.014, -.198); nr = (.034, .023, .020); E = eyes(.090, .040, -.148, .044)
        G = goggles(.108, .34, .184, (.95, .20, .12), (.04, .38, .42), (1, .98))
    else:
        h = [(ell((0, .01, 0), (.194, .158, .172)), coat, fur, .05), (ell((0, -.045, -.125), (.072, .054, .085)), cream, fur * .4, .05)]
        for s in (-1, 1): h += [(ell((s * .115, -.045, -.045), (.085, .075, .085)), (.50, .49, .47), fur * 1.2, .04), (ell((s * .130, .150, .015), (.054, .066, .028), (0, 0, -s * .38)), (.55, .54, .52), fur * .6, .025)]
        pt = []
        for s in (-1, 1): pt += [(ell((s * .100, .015, -.13), (.078, .046, .07), (0, 0, s * .35)), dark, .025), (ell((s * .098, .085, -.13), (.060, .020, .05), (0, 0, s * .25)), cream, .02), (ell((s * .130, .150, -.012), (.032, .044, .022), (0, 0, -s * .38)), dark, .02, .008)]
        pt += [(ell((0, .07, -.15), (.020, .07, .06)), dark, .02)]
        nose = (0, -.012, -.208); nr = (.029, .022, .019); E = eyes(.080, .028, -.146, .032)
        G = goggles(.090, .40, .186, (.92, .16, .10), (.55, .48, .06), (1, .90))
    head = [Surf("fur", h, pt)] + [Surf(m, p, h=.0042 if m == "eye" else .0032) for m, p in E] + G
    if nose: head.append(Surf("eye", [(ell(nose, nr), (.012, .008, .008) if k != 2 else (.02, .012, .012), 0, .001)], h=.004))
    # --- arm along -z with a bent elbow; paw closes round the grip
    arms = []
    for s in (-1, 1):
        a = [(cap((0, 0, 0), (s * .055, -.045, -.10), .056, .050), coat, fur * .8, .02), (cap((s * .055, -.045, -.10), (s * .035, -.105, -.21), .048, .040), coat, fur * .7, .03), (ell((s * .032, -.118, -.245), (.046, .034, .050), (.4, 0, 0)), coat if k in (1, 3) else dark, fur * .2, .025)]
        for q in (-1, 0, 1): a.append((cap((s * .032 + q * .027, -.115, -.27), (s * .032 + q * .030, -.142, -.300), .0155, .013), coat if k in (1, 3) else dark, 0, .008))
        arms.append([Surf("fur", a, [], h=.006)])
    # --- tail
    rings = []
    if k == 0: t = [(cap((0, -.02, .02), (0, -.03, .20), .066, .055), coat, fur, .03), (cap((0, -.03, .20), (0, .02, .40), .053, .022), coat, fur * .8, .03)]
    elif k in (2, 4):
        P = [V(0, .0 + .30 * (i / 8) ** 1.6, .03 + .30 * np.sin(i / 8 * 1.45)) for i in range(9)]; alt = (.80, .36, .14) if k == 2 else dark
        t = [(cap(P[i], P[i + 1], .080 + .022 * np.sin(i / 8 * 3.1), .080 + .022 * np.sin((i + 1) / 8 * 3.1)), coat if k == 2 else (.42, .41, .40), .038, .012) for i in range(8)]
        rings = [(ell(tuple(P[i]), (.13, .024, .13), (-.2 - np.arctan2(P[min(i + 1, 8)][2] - P[i - 1][2], P[min(i + 1, 8)][1] - P[i - 1][1]) * -1, 0, 0)), alt, .014) for i in (1, 3, 5, 7)]
    elif k == 3: t = [(ell((s * .062, -.03, .13), (.060, .018, .12), (.1, s * .42, 0)), dark, fur * .3, .03) for s in (-1, 1)] + [(ell((0, -.02, .03), (.07, .04, .07)), coat, fur, .03)]
    else: t = [(ell((0, -.02, 0), (.05, .04, .04)), coat, 0, .02)]
    return [("body", body, V(0, 0, 0)), ("head", head, H), ("armL", arms[0], V(-.185, .525, .0)), ("armR", arms[1], V(.185, .525, .0)), ("tail", [Surf("fur", t, rings)], V(0, .26, .19))]

def job(k):
    parts = rider(k); o = bytearray(); tot = 0
    solids = [(p, s) for n, ss, p in parts for s in ss if not n.startswith("arm")]
    o += struct.pack("<I", len(parts))
    for name, ss, at in parts:
        solid = lambda v, at=at: np.min([s.d(v + at - p) for p, s in solids], 0)
        out = []
        for s in ss:
            rest = [(p, q) for p, q in solids if q is not s and q.mat != "lens"]
            over = (lambda v, at=at: np.min([q.d(v + at - p) for p, q in rest], 0)) if not name.startswith("arm") else None
            out.append((s.mat, mesh(s, s.h, solid, .90, over)))
            if s.mat == "fur" and k != 1: out.append(("shell", mesh(s, .010, solid, .89, over)))
        o += struct.pack("<16s3fI", name.encode(), *at, len(out))
        for mat, (v, n, c, ao, L, f) in out:
            tot += len(f)
            o += struct.pack("<16sII", mat.encode(), len(v), len(f)) + np.hstack([v, n, c, ao[:, None], L[:, None]]).astype("<f4").tobytes() + f.astype("<u4").tobytes()
    open(os.path.join(TMP, f"rider{k}.bin"), "wb").write(o); return f"rider{k}: {tot} triangles, {len(o) / 1e6:.2f} MB"

def strands(N=64, C=13):
    """tiling block of hair: r = height of the strand a point lies in, g = its shade"""
    r = np.random.default_rng(4); from scipy.spatial import cKDTree
    q = np.stack(np.meshgrid(*[np.arange(C)] * 3, indexing="ij"), -1).reshape(-1, 3) + r.random((C ** 3, 3)) * .85; q = q / C
    off = np.stack(np.meshgrid(*[(-1, 0, 1)] * 3, indexing="ij"), -1).reshape(-1, 3); T = cKDTree((q[None] + off[:, None]).reshape(-1, 3))
    g = (np.arange(N) + .5) / N; P = np.stack(np.meshgrid(g, g, g, indexing="ij"), -1).reshape(-1, 3); d, i = T.query(P); i %= len(q)
    top = .55 + .45 * r.random(len(q)); tone = r.random(len(q)); h = np.clip(1 - d * C / .72, 0, 1) ** .7 * top[i]
    open(os.path.join(OUT, "strands.bin"), "wb").write((np.stack([h, tone[i]], 1) * 255).astype(np.uint8).tobytes())

if __name__ == "__main__":
    strands()
    with ProcessPoolExecutor(3) as ex:
        for r in ex.map(job, [int(a) for a in sys.argv[1:]] or range(5)): print(r)
