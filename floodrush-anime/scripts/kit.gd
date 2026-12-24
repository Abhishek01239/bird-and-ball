class_name Kit
## Architecture and street furniture, modelled at real scale. x right, y up, +z faces the approaching rider.
const RED := Color(1., 1., 1.)
const SOOT := Color(.80, .78, .76)
const WHITE := Color(.72, .70, .65)
const DARK := Color(.030, .034, .038)
const YEL := Color(.70, .085, .035)

static func O(x := 0., y := 0., z := 0., yaw := 0.) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))

## paper or glass window in a timber frame; T at the sill centre on the wall face
static func window(g: Geo, T: Transform3D, w: float, h: float, hi: bool, r: RandomNumberGenerator, _trim := "coping") -> void:
	var paper := r.randf() < .6
	var K := Color.WHITE
	g.quad("shoji" if paper else "glass", T * Vector3(-w * .5, 0, .02), T * Vector3(w * .5, 0, .02), T * Vector3(w * .5, h, .02), T * Vector3(-w * .5, h, .02), K if paper else Color(.10, .22, .34), K if paper else Color(.10, .22, .34))
	if hi:
		for e in [-1., 1.]:
			g.box("timberd", T * O(e * w * .5, -.06, .04), Vector3(.10, h + .12, .14), K, .9, "", 15)
		for y in [-.08, h]:
			g.box("timberd", T * O(0, y, .06), Vector3(w + .24, .10, .22), K, .9, "", 63)
		g.box("timberd", T * O(0, 0, .04), Vector3(.05, h, .05), K, .9, "", 15)

## brick wall with real window openings
static func wall(g: Geo, T: Transform3D, w: float, y0: float, y1: float, cols: int, fh: float, mat: String, hi: bool, r: RandomNumberGenerator, tint := Color.WHITE, ww := 1.15, wh := 1.85) -> void:
	var x := T.basis.x
	var y := T.basis.y
	var z := T.basis.z
	var o := T.origin - x * w * .5
	var P := func(a: float, b: float) -> Vector3: return o + x * a + y * b
	var Q := func(a0: float, b0: float, a1: float, b1: float) -> void:
		var ao := Color(tint.r, tint.g, tint.b)
		g.quad(mat, P.call(a0, b0), P.call(a1, b0), P.call(a1, b1), P.call(a0, b1), ao, ao, Vector2(a0, -b0))
	if cols == 0:
		Q.call(0., y0, w, y1)
		return
	var rows := maxi(1, int((y1 - y0) / fh))
	var bw := w / cols
	var cur := y0
	for i in rows:
		var s := y0 + i * fh + (fh - wh) * .45
		Q.call(0., cur, w, s)
		for j in cols + 1:
			var a := 0. if j == 0 else (j - .5) * bw + ww * .5
			var b := w if j == cols else (j + .5) * bw - ww * .5
			Q.call(a, s, b, s + wh)
			if j < cols:
				window(g, T * O(-w * .5 + (j + .5) * bw, s), ww, wh, hi, r, "coping" if mat != "stone" else "stone")
		cur = s + wh
	Q.call(0., cur, w, y1)
	if hi:
		for i in range(1, rows):
			g.box("coping", T * O(0, y0 + i * fh - .1, .02), Vector3(w, .16, .10), Color(.9, .88, .84), .9)

## a roofed piece of wall; `n` and the material are kept so the route's dice stay in step
static func chimney(g: Geo, T: Transform3D, w: float, d: float, h: float, n: int, hi: bool, r: RandomNumberGenerator, _mat := "brick") -> void:
	Japan.screen(g, T, w, d, h, hi, r)

## copings along a rectangle
static func coping(g: Geo, T: Transform3D, w: float, d: float, y: float, t := .34) -> void:
	for e in [[0., d * .5, w + t, t], [0., -d * .5, w + t, t], [-w * .5, 0., t, d - t], [w * .5, 0., t, d - t]]:
		g.box("coping", T * O(e[0], y, e[1]), Vector3(e[2], .13, e[3]), Color(.95, .92, .88), .8, "", 63)

## vermilion launch ramp with pale chevrons: steel frame, painted deck
static func kicker(g: Geo, T: Transform3D, w := 3.2, l := 3.4, h := 1.15) -> void:
	g.wedge("paint", T, Vector2(w, l), .03, h, YEL)
	for q in 3:
		var a := .12 + q * .29
		var P := func(x: float, t: float) -> Vector3: return T * Vector3(x * w, lerpf(.03, h, t) + .025, l * (.5 - t))
		var c := Color(.95, .84, .58)
		g.quad("paint", P.call(-.40, a), P.call(0., a + .13), P.call(0., a + .27), P.call(-.40, a + .14), c, c)
		g.quad("paint", P.call(0., a + .13), P.call(.40, a), P.call(.40, a + .14), P.call(0., a + .27), c, c)
	for s in [-1., 1.]:
		g.tube("metal", [T * Vector3(s * w * .5, .05, l * .5), T * Vector3(s * w * .5, h + .02, -l * .5)], .045, 6, Color(.35, .33, .3))

## skylight hatch: brick kerb, stone coping, lead or glazed sloping lid. Rideable.
static func hatch(g: Geo, T: Transform3D, w: float, l: float, hf: float, hb: float, glazed: bool) -> void:
	g.wedge("timber", T, Vector2(w, l), hf - .06, hb - .06)
	var a := atan2(hb - hf, l)
	var L := sqrt(l * l + (hb - hf) * (hb - hf))
	var P := T * Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, (hf + hb) * .5 - .08, 0))
	for e in [[0., L * .5, w + .3, .42], [0., -L * .5, w + .3, .42], [-w * .5, 0., .42, L - .4], [w * .5, 0., .42, L - .4]]:
		g.box("verm", P * O(e[0], 0, e[1]), Vector3(e[2], .13, e[3]), Color.WHITE, .8, "", 63)
	g.box("planks", P * O(0, -.02, 0), Vector3(w - .3, .08, L - .3), Color.WHITE, 1.)
	var n := maxi(2, int(w / .9))
	for q in range(1, n):
		g.box("timber", P * O(-w * .5 + q * w / n, .05, 0), Vector3(.09, .05, L - .4), Color.WHITE, 1.)
	if glazed:
		g.box("glass", P * O(0, .055, 0), Vector3(w * .72, .02, L * .72), Color(.08, .1, .11), 1.)

static func wheelie(g: Geo, c := Color(.022, .026, .028)) -> void:
	var p := [Vector3(-.24, .12, .27), Vector3(.24, .12, .27), Vector3(.24, .12, -.27), Vector3(-.24, .12, -.27), Vector3(-.29, .96, .36), Vector3(.29, .96, .36), Vector3(.29, .96, -.32), Vector3(-.29, .96, -.32)]
	g.hexa("plastic", p, c, .8)
	g.box("plastic", O(0, .94, .02), Vector3(.64, .06, .78), c * 1.5, 1., "", 63)
	g.wedge("plastic", O(0, 1.0, .02), Vector2(.60, .72), .02, .10, c * 1.7)
	g.tube("plastic", [Vector3(-.25, .98, -.40), Vector3(.25, .98, -.40)], .022, 6, c * 1.6)
	for s in [-1., 1.]:
		g.lathe("rubber", Transform3D(Basis(Vector3.BACK, PI * .5), Vector3(s * .27 + .03, .11, -.25)), [Vector2(.02, -.0), Vector2(.11, 0), Vector2(.11, .06), Vector2(.02, .06)], 12, Color(.02, .02, .02))

static func grit(g: Geo) -> void:
	g.hexa("plastic", [Vector3(-.6, 0, .38), Vector3(.6, 0, .38), Vector3(.6, 0, -.38), Vector3(-.6, 0, -.38), Vector3(-.68, .62, .46), Vector3(.68, .62, .46), Vector3(.68, .78, -.46), Vector3(-.68, .78, -.46)], Color(.36, .17, .008), .75)
	g.hexa("plastic", [Vector3(-.72, .61, .52), Vector3(.72, .61, .52), Vector3(.72, .79, -.5), Vector3(-.72, .79, -.5), Vector3(-.6, .74, .4), Vector3(.6, .74, .4), Vector3(.6, .90, -.4), Vector3(-.6, .90, -.4)], Color(.42, .20, .010), .9)

static func cone(g: Geo) -> void:
	g.box("rubber", O(), Vector3(.38, .04, .38), Color(.05, .05, .05))
	g.lathe("plastic", O(0, .04), [Vector2(.14, 0), Vector2(.105, .2)], 12, Color(.75, .12, .02))
	g.lathe("plastic", O(0, .24), [Vector2(.105, 0), Vector2(.075, .16)], 12, Color(.85, .85, .85))
	g.lathe("plastic", O(0, .40), [Vector2(.075, 0), Vector2(.03, .24), Vector2(0, .245)], 12, Color(.75, .12, .02))

## roof plant: ducts, condenser box
static func plant(g: Geo, T: Transform3D, w: float, h: float, d: float) -> void:
	g.box("metal", T, Vector3(w, h, d), Color(.42, .44, .45), .6)
	for q in int(w / .5):
		g.box("metal", T * O(-w * .5 + .25 + q * .5, h * .15, d * .5 + .01), Vector3(.38, h * .7, .04), Color(.20, .21, .22), .7)
	var n := maxi(1, int(w / 1.3))
	for q in n:
		var o := T * O(-w * .5 + (q + .5) * w / n, h, 0)
		g.lathe("metal", o, [Vector2(.5, 0), Vector2(.5, .14), Vector2(.42, .14), Vector2(.42, .03), Vector2(0, .03)], 16, Color(.3, .31, .32))
		for e in 5:
			g.box("dark", o * O(0, .10, 0, e * PI / 5.), Vector3(.9, .02, .03), DARK, 1.)

static func vent(g: Geo, T: Transform3D) -> void:
	g.lathe("metal", T, [Vector2(.22, 0), Vector2(.16, .06), Vector2(.16, .8), Vector2(.34, .86), Vector2(.30, 1.0), Vector2(.05, 1.12)], 12, Color(.40, .42, .43))

static func pipe_shell(c: WorldGen.Ctx, s0: float, s1: float, R: float, mat: String, inner: Color, outer := true, step := 2.0, lift := 0.) -> void:
	var n := maxi(1, int((s1 - s0) / step))
	const SEG := 20
	for pass_ in (2 if outer else 1):
		var g: Geo = c.i if pass_ == 0 else c.o
		var B := g.buf(mat)
		var base := B.v.size()
		var rr := R if pass_ == 0 else R + .28
		for i in n + 1:
			var s := lerpf(s0, s1, float(i) / n)
			var sk := lerpf(c.sec.sky0, c.sec.sky1, 0.)
			var u := minf(s - s0, s1 - s)
			var open := exp(-maxf(u, 0.) / 7.) * .85
			var tint := Color(inner.r, inner.g, inner.b, maxf(open, .02)) if pass_ == 0 else Color(.9, .9, .9, sk)
			if pass_ == 0 and i % 3 == 0:
				tint = Color(tint.r * .7, tint.g * .7, tint.b * .7, tint.a)
			for j in SEG + 1:
				var a := TAU * j / SEG - PI * .5
				var p := Vector2(cos(a), sin(a))
				var F := c.at(s, 0, R + lift)
				g.vert(B, F * Vector3(p.x * rr, p.y * rr, 0), F.basis * Vector3(p.x, p.y, 0) * (-1. if pass_ == 0 else 1.), F.basis.z, tint, Vector2(s - s0, a * R))
		for i in n:
			for j in SEG:
				var a := base + i * (SEG + 1) + j
				var b := a + SEG + 1
				if pass_ == 0:
					B.ix.append_array([a, b, a + 1, a + 1, b, b + 1])
				else:
					B.ix.append_array([a, a + 1, b, a + 1, b + 1, b])
	# rims
	if outer:
		for e in [s0, s1]:
			var F := c.at(e, 0, R + lift)
			for j in SEG:
				var a0 := TAU * j / SEG
				var a1 := TAU * (j + 1) / SEG
				var f := F.basis.z * (.02 if e == s0 else -.02)
				var q := [Vector3(cos(a0), sin(a0), 0), Vector3(cos(a1), sin(a1), 0)]
				if e == s0:
					c.o.quad(mat, F * (q[0] * R) + f, F * (q[0] * (R + .28)) + f, F * (q[1] * (R + .28)) + f, F * (q[1] * R) + f, Color(.9, .9, .9), Color(.9, .9, .9))
				else:
					c.o.quad(mat, F * (q[0] * (R + .28)) + f, F * (q[0] * R) + f, F * (q[1] * R) + f, F * (q[1] * (R + .28)) + f, Color(.9, .9, .9), Color(.9, .9, .9))

static func sink(g: Geo, T: Transform3D) -> void:
	var c := Color(.80, .80, .77)
	g.box("ceramic", T * O(0, .78, 0), Vector3(1.0, .06, .55), c, .9, "", 63)
	g.hexa("ceramic", [T * Vector3(-.38, .55, .2), T * Vector3(.38, .55, .2), T * Vector3(.38, .55, -.24), T * Vector3(-.38, .55, -.24), T * Vector3(-.48, .8, .27), T * Vector3(.48, .8, .27), T * Vector3(.48, .8, -.27), T * Vector3(-.48, .8, -.27)], c, .7)
	g.lathe("ceramic", T, [Vector2(.16, 0), Vector2(.09, .15), Vector2(.09, .5), Vector2(.17, .56)], 12, c)
	g.tube("metal", [T * Vector3(0, .82, -.2), T * Vector3(0, 1.08, -.2), T * Vector3(0, 1.12, -.12), T * Vector3(0, 1.06, -.02)], .02, 6, Color(.6, .6, .6))
	for s in [-1., 1.]:
		g.lathe("metal", T * O(s * .22, .84, -.2), [Vector2(.02, 0), Vector2(.05, .05), Vector2(.05, .08), Vector2(0, .09)], 8, Color(.6, .6, .6))

static func table(g: Geo, T: Transform3D, w: float, l: float, h: float) -> void:
	g.box("table", T * O(0, h - .09, 0), Vector3(w, .09, l), Color.WHITE, .8, "", 63)
	g.box("table", T * O(0, h - .24, 0), Vector3(w - .3, .15, l - .3), Color(.7, .7, .7), .7)
	for a in [-1., 1.]:
		for b in [-1., 1.]:
			g.lathe("table", T * O(a * (w * .5 - .18), 0, b * (l * .5 - .2)), [Vector2(.05, 0), Vector2(.07, h * .3), Vector2(.05, h * .5), Vector2(.09, h - .2)], 8, Color(.8, .8, .8))

static func canister() -> ArrayMesh:
	var g := Geo.new()
	var c := Color(.03, .42, .55)
	g.lathe("plastic", O(0, -.45), [Vector2(.05, 0), Vector2(.26, .03), Vector2(.28, .12), Vector2(.28, .62), Vector2(.18, .76), Vector2(.10, .80)], 18, c)
	g.lathe("glow", O(0, -.12), [Vector2(.285, 0), Vector2(.285, .12)], 18, Color(.15, .8, .9))
	g.lathe("metal", O(0, .34), [Vector2(.08, 0), Vector2(.08, .10), Vector2(.14, .11), Vector2(.14, .16), Vector2(0, .17)], 12, Color(.6, .6, .6))
	return g.commit()

## everything instanced or used as a moving part
static func library(low: bool) -> Dictionary:
	var L := {}
	Japan.library(L)
	for k: String in PropIndex.P:
		var n := 0
		for d: Dictionary in PropIndex.P[k]:
			var ms := []
			for l in 2:
				var a: ArrayMesh = load("res://assets/prop/%s_%d_%d.res" % [k, n, l])
				for q in a.get_surface_count():
					a.surface_set_material(q, Mats.of(d.t[q]))
				ms.append(a)
			L[k if n == 0 else "%s%d" % [k, n]] = ms
			n += 1
	L["stones"] = [L.stones[0]]
	for q in ["1", "2", "3", "4"]:
		L["stones" + q] = [L["stones" + q][0]]
	var W := {wheelie = wheelie, grit = grit, cone = cone}
	for k: String in W:
		var g := Geo.new()
		W[k].call(g)
		L[k] = [g.commit()]
	for q in 5:
		L["car%d" % q] = Vehicles.car(q)
	var g := Geo.new()
	L["canister"] = [canister()]
	# collectibles read clearly at speed: the scanned duck at twice its real size
	for q in [["duck", 1.75], ["golden", 3.1]]:
		L[q[0]] = []
		for far in [false, true]:
			var st := SurfaceTool.new()
			var src := Japan.duck(q[0] == "golden", far)
			var out := ArrayMesh.new()
			for i in src.get_surface_count():
				st.clear()
				st.append_from(src, i, Transform3D(Basis().scaled(Vector3.ONE * q[1]), Vector3(0, -.32 * (q[1] / 1.75), 0)))
				st.set_material(src.surface_get_material(i))
				st.commit(out)
			L[q[0]].append(out)
	for k: String in ScanIndex.SCAN:
		var n := 0
		for e: Dictionary in ScanIndex.SCAN[k]:
			var ms := []
			for l in 2:
				var a: ArrayMesh = load("res://assets/scan/%s_%d.res" % [e.n, l])
				var names: Array = e.hi if l == 0 else e.lo
				for q in a.get_surface_count():
					a.surface_set_material(q, Mats.of("s:" + names[q]))
				ms.append(a)
			L[k if n == 0 else "%s%d" % [k, n]] = ms
			n += 1
	L.merge(ZoneWild.library(low))
	ZoneFar.library(L)
	ZoneStorm.library(L)
	Powers.library(L)
	ZoneDress.library(L)
	Scenery.library(L)
	return L
