"""Sculpts the original anime riders (5 KAI, 6 MIKA) -> build/riders/rider<k>.bin, then tools/import_riders.gd.
Cloth and skin come from the same signed distance fields as the animals, hair clumps and scarf are swept shapes. Limbs hang along -y from
their joint; scripts/rider_model.gd bends them. For hair and scarf the last value of a vertex is its distance from the root (how far it swings)."""
import struct, sys, os
from concurrent.futures import ProcessPoolExecutor
from make_riders import *
def C(h): c = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]); return tuple(np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4))
LOOK = {5: dict(skin="ffd9bd", hair="2e3f8f", tip="3f6fd0", jacket="f7f4ec", sleeve="28386e", vest="ff7a1c", trim="fff3d0", short="28386e", shoe="e8392c", sock="ffffff", scarf="e02f34", glove="33363f", eye="1b7fe0", gog="ffc21f", lens="7fe0f0"),
        6: dict(skin="ffdfc8", hair="ff7fae", tip="ffb7cf", jacket="fff6ea", sleeve="fff6ea", vest="ffc928", trim="ffffff", short="1f9e96", shoe="ffffff", sock="ff9fc2", scarf="25b3ae", glove="ff7fae", eye="17a884", gog="ffffff", lens="ffc3dc")}
box = lambda c, h, r: (lambda p: np.linalg.norm(np.maximum(np.abs(p - V(*c)) - V(*h) + r, 0), axis=1) - r)
SK, SR = V(0, .172, .0), V(.150, .165, .158) # skull, from the neck joint

def clump(root, mid, tip, w, th, col, tipc, n=9, m=8, centre=SK, w0=.62, tp=.62):
    """tapered lock of hair along a curve, flat side towards the head"""
    root, mid, tip = V(*root), V(*mid), V(*tip); t = np.linspace(0, 1, n); P = (1 - t)[:, None] ** 2 * root + (2 * t * (1 - t))[:, None] * mid + t[:, None] ** 2 * tip
    T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); O = P - centre; O -= (O * T).sum(1, keepdims=True) * T; O /= np.maximum(np.linalg.norm(O, axis=1, keepdims=True), 1e-6); X = np.cross(T, O)
    prof = np.minimum(1, w0 + t * 2.4) * np.clip(1 - t, 0, 1) ** tp; a = np.arange(m) / m * 2 * np.pi; L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    v, nn, c, l = [], [], [], []
    for i in range(n):
        for b in a:
            d = X[i] * np.cos(b) * w * prof[i] + O[i] * np.sin(b) * th * prof[i]; v.append(P[i] + d); q = X[i] * np.cos(b) / w + O[i] * np.sin(b) / th; q = q / np.linalg.norm(q) * .75 + O[i] * .55; nn.append(q / np.linalg.norm(q))
            k = np.clip((t[i] - .45) / .55, 0, 1); c.append(np.array(col) * (1 - k) + np.array(tipc) * k); l.append(L[i])
    f = [];
    for i in range(n - 1):
        for j in range(m): p, q = i * m + j, i * m + (j + 1) % m; f += [[p, q, p + m], [q, q + m, p + m]]
    v, nn, f = np.array(v), np.array(nn), np.array(f); tv = v[f]; fn = np.cross(tv[:, 1] - tv[:, 0], tv[:, 2] - tv[:, 0])
    if (fn * nn[f[:, 0]]).sum() < 0: f = f[:, ::-1]
    return v, nn, np.array(c), np.ones(len(v)), np.array(l), f
def join(L):
    o = [[] for _ in range(6)]; k = 0
    for q in L:
        for i in range(5): o[i].append(q[i])
        o[5].append(q[5] + k); k += len(q[0])
    return tuple(np.concatenate(x) for x in o)
def on(az, el, k=1.0): # point on the skull: az 0 = front, 180 = back
    a, e = np.radians(az), np.radians(el); return SK + SR * k * V(np.sin(a) * np.cos(e), np.sin(e), -np.cos(a) * np.cos(e))

def hair(k, L):
    r = np.random.default_rng(3); c, t = C(L["hair"]), C(L["tip"]); H = []
    def lock(az, el, d, w, up=.35, out=.55, side=0., th=.036):
        p = on(az, el, .97); o = (p - SK) / SR; o /= np.linalg.norm(o); a = np.radians(az); s = V(np.cos(a), 0, np.sin(a)); g = V(0, -1, 0)
        q = p + (o * out + V(0, 1, 0) * up + s * side * .5) * d * .55; e = q + (o * out * .7 + g * (.55 - up) + s * side + V(0, 0, .25)) * d * .75; H.append(clump(p, q, e, w, th, c, t))
    if k == 5: # short and spiky, swept back
        for el, n, d, w, up in ((78, 4, .13, .092, .55), (46, 6, .185, .092, .42), (14, 8, .175, .078, .22), (-20, 7, .13, .066, -.10)):
            for i in range(n):
                az = (i + .5 * (el in (46, -20))) / n * 360 + r.uniform(-8, 8)
                if el < 60 and abs((az + 180) % 360 - 180) < (62 if el > 30 else 78): continue
                lock(az, el, d * r.uniform(.85, 1.2), w, up + r.uniform(-.1, .1), .62, r.uniform(-.25, .25))
        F = [(-60, 40, -80, -16, .062), (-36, 48, -46, -10, .060), (-12, 52, -24, -3, .060), (12, 54, 0, -15, .064), (34, 50, 27, -2, .056), (56, 42, 52, -12, .058), (78, 34, 86, -26, .054), (-82, 30, -96, -34, .050)]
    else: # smooth crown, two long tails
        for el, n, w in ((70, 7, .066), (42, 12, .062), (12, 12, .058), (-14, 10, .054)):
            for i in range(n):
                az = (i + .5 * (el in (42, -14))) / n * 360
                if el < 60 and abs((az + 180) % 360 - 180) < 74: continue
                s = np.sign(np.sin(np.radians(az))) or 1; p = on(az, el, .985); e = p + ((V(s * .150, .205, .055) - p) * .85); H.append(clump(p, (p + e) / 2 + ((p + e) / 2 - SK) * .16, e, w, .018, c, c, w0=.8))
        for s in (-1, 1):
            R = V(s * .168, .222, .062)
            for i in range(9):
                a = i * 2.4; o = V(np.cos(a), .15, np.sin(a)) * .034; ln = .40 + .06 * np.sin(i * 1.7); H.append(clump(R + o * .5, R + V(s * .15, .03, .05) + o * 1.9, R + V(s * (.13 + .03 * np.cos(i)), -ln, .10 + .03 * np.sin(a)) + o * .8, .046, .034, c, t, 12, 8, R + V(s * .09, -.18, .05), .5, .42))
        F = [(-64, 42, -72, -14, .058), (-40, 52, -40, -7, .058), (-16, 57, -18, -4, .058), (6, 58, 2, -14, .056), (30, 54, 24, -4, .058), (54, 46, 48, -10, .058), (-88, 24, -80, -56, .044), (88, 24, 80, -56, .044)]
    for a0, e0, a1, e1, w in F: p, e = on(a0, e0, .985), on(a1, e1, 1.13); H.append(clump(p, on((a0 + a1) / 2, (e0 + e1) / 2 + 14, 1.27), e, w, .026, c, t, 9))
    return join(H)

def scarf(L):
    o = []
    for q, (x, ln, a) in enumerate(((-.030, .44, -.10), (.040, .36, .16))):
        n = 15; v, nn, c, l, f = [], [], [], [], []; col, d2 = np.array(C(L["scarf"])), np.array(C(L["trim"]))
        for i in range(n):
            t = i / (n - 1); p = V(x + a * t, .655 - .10 * t - .03 * np.sin(t * 3), .125 + ln * t); w = .030 + .022 * t
            for j in range(4): u = j / 3 * 2 - 1; v.append(p + V(u * w, .012 * u * u, 0)); nn.append((u * .3, 1, -.2)); c.append(d2 if .80 < t < .90 else col); l.append(t * ln)
        for i in range(n - 1):
            for j in range(3): p = i * 4 + j; f += [[p, p + 4, p + 1], [p + 1, p + 4, p + 5]]
        v, nn, f = np.array(v), np.array(nn, float), np.array(f); nn /= np.linalg.norm(nn, axis=1, keepdims=True); m = len(v)
        o.append((np.concatenate([v, v - nn * .006]), np.concatenate([nn, -nn]), np.array(c * 2), np.ones(m * 2), np.array(l * 2), np.concatenate([f, f[:, ::-1] + m])))
    return join(o)

def kid(k):
    L = LOOK[k]; c = {q: C(L[q]) for q in L}; sk = c["skin"]; ink = (.05, .05, .07)
    tor = lambda p, o=0.: smin(smin(ell((0, .33, .045), (.118, .13, .092))(p), ell((0, .50, .03), (.134, .135, .092))(p), .06), cap((-.115, .585, .025), (.115, .585, .025), .052)(p), .04) - o
    holes = lambda p, r: np.minimum(cap((.13, .575, .02), (.30, .56, .02), r)(p), cap((-.13, .575, .02), (-.30, .56, .02), r)(p))
    body = [Surf("cloth", [(lambda p: np.maximum(tor(p, .010), .27 - p[:, 1]), c["jacket"], 0, .001)], h=.0065),
            Surf("cloth", [(lambda p: np.maximum(tor(p, .0135), np.abs(p[:, 1] - .288) - .013), c["sleeve"], 0, .001)], h=.0058),
            Surf("cloth", [(ell((0, .245, .045), (.128, .078, .112)), c["short"], 0, .03)], h=.007)]
    # life vest: puffed panels with sewn seams, reflective band, straps, buckle, emblem on the back
    seam = lambda p: .010 * np.clip(1 - np.abs(((p[:, 1] - .335) / .068) % 1 - .5) * 2, 0, 1) ** .4
    def v0(p): return np.maximum(np.maximum(tor(p, .040) - 0 + .010 - seam(p) * -1 * -1 + .0, .335 - p[:, 1]), np.maximum(-(np.hypot(p[:, 0], (p[:, 2] - .015) * 1.05) - .083) * (p[:, 1] > .52) - 1 * (p[:, 1] <= .52), p[:, 1] - .652))
    drop = lambda p: np.where(p[:, 2] > 0, smin(ell((0, .485, .15), (.034, .034, .2))(p), cap((0, .50, .15), (0, .545, .15), .024, .002)(p) * 1., .01), 1.)
    arms = lambda p: holes(p, .066); on_ = lambda g, up=.003: Surf("cloth", [(lambda p: np.maximum(v0(p) - up, g(p)), None, 0, .001)], h=.0050, cut=arms)
    def add(col, g, up=.003): q = on_(g, up); q.prims[0] = (q.prims[0][0], col, 0, .001); body.append(q)
    body.append(Surf("cloth", [(v0, c["vest"], 0, .001)], h=.0055, cut=arms))
    add(c["trim"], lambda p: np.abs(p[:, 1] - .402) - .015)
    add(c["trim"], drop, .0035); add(ink, lambda p: np.maximum(np.abs(p[:, 0]) - .006, p[:, 2]), .0035)
    body += [Surf("cloth", [(lambda p: np.maximum(np.abs(np.abs(p[:, 0]) - .075) - .013, np.maximum(tor(p, .040), .34 - p[:, 1])), ink, 0, .001)], h=.0055, cut=lambda p: np.minimum(holes(p, .066), np.hypot(p[:, 0], p[:, 2] - .015) - .085)),
             Surf("gloss", [(box((0, .400, -.092), (.030, .020, .016), .006), c["gog"], 0, .001)], h=.004), Surf("gloss", [(torus((0, .600, .146), .020, .005, (np.pi / 2, 0, 0)), c["gog"], 0, .002)], h=.0036)]
    # scarf wound round the neck, knot behind
    body += [Surf("cloth", [(torus((0, .655, .014), .070, .030, (.10, 0, .05), (1.05, 1)), c["scarf"], 0, .012), (torus((0, .630, .008), .078, .026, (.22, 0, -.08), (1.05, 1)), c["scarf"], 0, .012), (ell((.004, .648, .112), (.036, .032, .026)), c["scarf"], 0, .012)], h=.0062)]
    # head: face, ears, scalp
    face = [(ell(tuple(SK), tuple(SR)), sk, 0, .03), (ell((0, .118, -.040), (.112, .095, .108)), sk, 0, .05), (cap((0, .062, -.092), (0, .070, -.080), .030), sk, 0, .055), (ell((0, .106, -.153), (.008, .010, .012)), sk, 0, .016)]
    ears = [(ell((s * .150, .132, .012), (.017, .036, .025), (0, s * .3, s * .1)), sk, 0, .001) for s in (-1, 1)]
    def cape(p): a = np.abs(p[:, 0]); return np.maximum(ell(tuple(SK), tuple(SR + .010))(p), np.maximum(np.where(p[:, 2] < .02, (.235 - .055 * np.clip((a - .07) / .08, 0, 1)) - p[:, 1], .045 - p[:, 1]), -p[:, 1] + .045))
    head = [Surf("face", face, h=.0062), Surf("skin", ears, [(ell((s * .166, .132, .004), (.014, .022, .014)), tuple(np.array(sk) * (.82, .52, .48)), .006) for s in (-1, 1)], h=.0045), Surf("hair", [(cape, c["hair"], 0, .001)], h=.0062)]
    if k == 5: # goggles pushed up over the fringe
        e = (.42, 0, 0); M = rot(e); at = V(0, .215, .0); R = .176
        head.append(Surf("cloth", [(torus(tuple(at), R, .012, e, (.97, 1.0)), ink, 0, .001)], h=.005)); fr, le = [], []
        for s in (-1, 1): p = M @ V(s * .060, .0, -R - .012) + at; y = (.42, -s * .32, 0); fr.append((lambda q, p=p, y=y: np.maximum(np.abs(ell(tuple(p), (.052, .042, .030), y)(q)) - .010, -1), c["gog"], 0, .006)); le.append((ell(tuple(p), (.046, .036, .022), y), c["lens"], 0, .001))
        head += [Surf("gloss", fr, h=.0044), Surf("lens", le, h=.005)]
    else:
        for s in (-1, 1): head.append(Surf("cloth", [(torus((s * .172, .224, .064), .030, .013, (0, 0, s * 1.1)), c["scarf"], 0, .004), (ell((s * .185, .262, .052), (.020, .040, .030), (.5, 0, s * .6)), c["scarf"], 0, .006), (ell((s * .150, .250, .098), (.020, .040, .030), (-.5, 0, s * .2)), c["scarf"], 0, .006)], h=.0046))
    P = [("body", body, V(0, 0, 0)), ("head", head, V(0, .668, .012))]
    for s, n in ((-1, "L"), (1, "R")):
        up = [Surf("cloth", [(cap((0, .0, 0), (0, -.165, 0), .054, .042), c["sleeve"], 0, .01), (ell((0, .005, 0), (.058, .052, .056)), c["sleeve"], 0, .02)], h=.0058)]
        hand = [(ell((0, -.186, -.004), (.027, .036, .017)), sk, 0, .010)] + [(cap((x, -.205, -.004), (x * 1.12, -.232 + abs(x) * .25, -.012), .0088, .0082), sk, 0, .004) for x in (-.020, -.007, .006, .019)] + [(cap((x * 1.12, -.232 + abs(x) * .25, -.012), (x * 1.1, -.236 + abs(x) * .25, -.034), .0082, .0072), sk, 0, .003) for x in (-.020, -.007, .006, .019)] + [(cap((-s * .022, -.172, -.006), (-s * .040, -.202, -.026), .0098, .0082), sk, 0, .006)]
        fo = [Surf("cloth", [(cap((0, 0, 0), (0, -.128, 0), .043, .035), c["sleeve"], 0, .01)], h=.0056), Surf("cloth", [(torus((0, -.132, 0), .030, .013), c["jacket"] if k == 5 else c["scarf"], 0, .006)], h=.0052), Surf("skin", hand, h=.0036), Surf("cloth", [(lambda p: np.maximum(ell((0, -.180, -.004), (.032, .036, .022))(p), np.maximum(p[:, 1] + .150, -.203 - p[:, 1])), c["glove"], 0, .001)], h=.0042)]
        th = [Surf("skin", [(cap((0, -.13, 0), (0, -.265, 0), .050, .043), sk, 0, .01)], h=.0062), Surf("cloth", [(cap((0, 0, 0), (0, -.150, 0), .070, .066), c["short"], 0, .01)], h=.0066), Surf("cloth", [(torus((0, -.158, 0), .055, .014), c["trim"] if k == 5 else c["scarf"], 0, .008)], h=.0058)]
        sh = [Surf("skin", [(ell((0, 0, 0), (.044, .046, .044)), sk, 0, .02), (cap((0, 0, 0), (0, -.20, .002), .041, .030), sk, 0, .02), (ell((0, -.085, .014), (.037, .062, .034)), sk, 0, .02)], h=.0058), Surf("cloth", [(cap((0, -.160, 0), (0, -.230, 0), .036, .034), c["sock"], 0, .01)], h=.0052), Surf("cloth", [(torus((0, -.158, 0), .034, .009), c["scarf"], 0, .004)], h=.0048)]
        sole = lambda p: np.maximum(ell((0, -.040, -.040), (.052, .050, .102))(p) - .002, p[:, 1] + .036)
        ft = [Surf("cloth", [(ell((0, -.012, -.040), (.046, .046, .094)), c["shoe"], 0, .02), (cap((0, .012, .012), (0, .035, .012), .042, .038), c["shoe"], 0, .02)], h=.0050), Surf("cloth", [(lambda p: np.maximum(sole(p), -.060 - p[:, 1]), (.95, .95, .92), 0, .001)], h=.0052), Surf("cloth", [(lambda p: np.maximum(ell((0, -.012, -.040), (.0485, .0485, .0965))(p), np.minimum(p[:, 2] + .100, np.maximum(np.maximum(np.abs(p[:, 0]) - .016, np.abs(np.abs(p[:, 2] + .055) - .020) - .007), -p[:, 1]))), c["scarf"] if k == 6 else (.95, .95, .95), 0, .001)], h=.0046)]
        P += [("up" + n, up, V(s * .150, .575, .022)), ("fo" + n, fo, V(0, -.165, 0)), ("th" + n, th, V(s * .072, .245, .02)), ("sh" + n, sh, V(0, -.265, 0)), ("ft" + n, ft, V(0, -.235, 0))]
    return P, {"head": [("hair", hair(k, L))], "body": [("scarf", scarf(L))]}

def job(k):
    parts, extra = kid(k); o = bytearray(struct.pack("<I", len(parts))); tot = 0; big = {n: (ss, p) for n, ss, p in parts if n in ("body", "head")}
    for name, ss, at in parts:
        own = [(at, s) for s in ss] if name not in big else [(p, s) for q, p in big.values() for s in q]
        solid = lambda v: np.min([s.d(v + at - p) for p, s in own], 0); out = []
        for s in ss:
            rest = [(p, q) for p, q in own if q is not s and q.mat != "lens"]; over = (lambda v: np.min([q.d(v + at - p) for p, q in rest], 0)) if rest else None
            out.append((s.mat, mesh(s, s.h, solid, .93 if s.mat != "face" else .80, over)))
        out += extra.get(name, []); o += struct.pack("<16s3fI", name.encode(), *at, len(out))
        for mat, (v, n, c, ao, L, f) in out: tot += len(f); o += struct.pack("<16sII", mat.encode(), len(v), len(f)) + np.hstack([v, n, c, ao[:, None], L[:, None]]).astype("<f4").tobytes() + f.astype("<u4").tobytes()
    open(os.path.join(TMP, f"rider{k}.bin"), "wb").write(o); return f"rider{k}: {tot} triangles"
if __name__ == "__main__":
    os.makedirs(TMP, exist_ok=True)
    with ProcessPoolExecutor(2) as ex:
        for r in ex.map(job, [int(a) for a in sys.argv[1:]] or [5, 6]): print(r)
