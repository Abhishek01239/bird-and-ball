class_name Kit
## Architecture and street furniture, modelled at real scale. x right, y up, +z faces the approaching rider.
const RED := Color(1., 1., 1.)
const SOOT := Color(.80, .78, .76)
const WHITE := Color(.72, .70, .65)
const DARK := Color(.030, .034, .038)
const YEL := Color(.56, .27, .008)

static func O(x := 0., y := 0., z := 0., yaw := 0.) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))

## sash window in a reveal; T at the sill centre on the wall face
static func window(g: Geo, T: Transform3D, w: float, h: float, hi: bool, r: RandomNumberGenerator, trim := "coping") -> void:
	var d := .16
	var x := T.basis.x
	var y := T.basis.y
	var z := T.basis.z
	var o := T.origin
	var c := [Color(.10, .115, .125), Color(.30, .28, .24), Color(.07, .08, .09), Color(.46, .42, .34)][r.randi() % 4] as Color
	var a := o - x * w * .5
	var b := o + x * w * .5
	if hi:
		var W := Color(.62, .60, .56)
		g.quad("coping", a, a - z * d, a - z * d + y * h, a + y * h, W * .6, W * .7)
		g.quad("coping", b - z * d, b, b + y * h, b - z * d + y * h, W * .6, W * .7)
		g.quad("coping", a - z * d + y * h, b - z * d + y * h, b + y * h, a + y * h, W * .45, W * .45)
		g.box("coping", T * O(0, -.10, .03), Vector3(w + .22, .11, .26), Color(.95, .95, .95))
		var F := WHITE
		for e in [-1., 1.]:
			g.box("frame", T * O(e * (w * .5 - .035), 0, -d + .03), Vector3(.07, h, .06), F, .9, "", 15)
		for q in [0., h * .49, h - .07]:
			g.box("frame", T * O(0, q, -d + (.03 if q != 0. else .04)), Vector3(w, .07, .06), F, .9, "", 21)
		g.box("frame", T * O(0, 0, -d + .025), Vector3(.03, h, .03), F, .9, "", 11)
		for q in [.25, .75]:
			g.box("frame", T * O(0, h * q, -d + .025), Vector3(w, .03, .03), F, .9, "", 17)
		g.box(trim, T * O(0, h, .015), Vector3(w + .36, .26, .10), Color(.98, .95, .9), 1.)
	else:
		d = -.01
		g.quad("frame", a + z * .015 - y * .06, b + z * .015 - y * .06, b + z * .015 + y * (h + .05), a + z * .015 + y * (h + .05), WHITE * .8, WHITE * .8)
		d = -.03
	g.quad("glass", a - z * d, b - z * d, b - z * d + y * h, a - z * d + y * h, c, c * .5 if r.randf() < .5 else c)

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

static func pots(g: Geo, T: Transform3D, L: float, n: int, hi: bool, r: RandomNumberGenerator) -> void:
	for i in n:
		var h := r.randf_range(.65, 1.05)
		var c := Color(1, 1, 1) * r.randf_range(.75, 1.15)
		c.a = 1.
		var q := T * O(-L * .5 + (i + .5) * L / n, 0, r.randf_range(-.06, .06))
		if hi:
			g.lathe("clay", q, [Vector2(.19, 0), Vector2(.185, .10), Vector2(.15, .16), Vector2(.135, h - .14), Vector2(.17, h - .10), Vector2(.17, h), Vector2(.12, h), Vector2(.11, h - .25)], 9, c)
		else:
			g.lathe("clay", q, [Vector2(.18, 0), Vector2(.15, h)], 6, c)

## chimney stack with corbelled head, lead flashing and clay pots
static func chimney(g: Geo, T: Transform3D, w: float, d: float, h: float, n: int, hi: bool, r: RandomNumberGenerator, mat := "brick") -> void:
	var t := Color.WHITE * r.randf_range(.85, 1.08)
	t.a = 1.
	g.box(mat, T, Vector3(w, h, d), t, .62, "", 15)
	if hi:
		g.box("lead", T * O(0, -.02, 0), Vector3(w + .10, .30, d + .10), Color(.9, .9, .95), .7)
		g.box(mat, T * O(0, h - .52, 0), Vector3(w + .14, .16, d + .14), t * .95, .8, "", 47)
		g.box(mat, T * O(0, h - .22, 0), Vector3(w + .26, .22, d + .26), t, .8, "", 47)
	g.box("coping", T * O(0, h, 0), Vector3(w + .16, .13, d + .16), Color(.62, .60, .56), .8, "", 63)
	pots(g, T * O(0, h + .12, 0), w * .94, n, hi, r)
	if hi and r.randf() < .45:
		var a := T * O(w * .5 - .1, h, d * .5)
		g.tube("dark", [a.origin, a * Vector3(0, 2.0, 0)], .022, 4, DARK)
		g.tube("dark", [a * Vector3(-.5, 1.9, 0), a * Vector3(.5, 1.9, 0)], .014, 4, DARK)
		for q in 5:
			g.tube("dark", [a * Vector3(-.4 + q * .2, 1.9, -.28 + q * .03), a * Vector3(-.4 + q * .2, 1.9, .28 - q * .03)], .01, 3, DARK)

## copings along a rectangle
static func coping(g: Geo, T: Transform3D, w: float, d: float, y: float, t := .34) -> void:
	for e in [[0., d * .5, w + t, t], [0., -d * .5, w + t, t], [-w * .5, 0., t, d - t], [w * .5, 0., t, d - t]]:
		g.box("coping", T * O(e[0], y, e[1]), Vector3(e[2], .13, e[3]), Color(.95, .92, .88), .8, "", 63)

## terrace block for the sides of the route. Front at z = 0 facing +z, deck level at y = 0, foundations far below.
static func block(v: int, hi: bool) -> ArrayMesh:
	var g := Geo.new()
	var r := RandomNumberGenerator.new()
	r.seed = 100 + v
	var W := 13.8
	var D := 12.
	var br: String = ["brick", "brick2", "brick", "stone", "brick2", "brick", "brick", "stone"][v]
	var tint: Color = Color.WHITE * [1., .95, .85, 1.05, 1.1, .95, 1.1, .9][v]
	tint.a = 1.
	var H: float = [9.6, 6.4, 3.4, 12.8, -1.6, 3.2, 13.2, 6.4][v]
	var base := -14.4
	var mid := O(0, 0, -D * .5)
	var c := 5 if v in [0, 3, 6] else 4
	var fr := O(0, 0, 0)
	if v == 5: # party wall, deck side blank with a long stack
		wall(g, fr, W, base, H, 0, 3.2, br, hi, r, tint)
		wall(g, O(W * .5, 0, -.6, PI * .5), 1.2, base, H, 0, 3.2, br, hi, r, tint)
		wall(g, O(-W * .5, 0, -.6, -PI * .5), 1.2, base, H, 0, 3.2, br, hi, r, tint)
		g.box("coping", O(0, H, -.6), Vector3(W + .2, .14, 1.4), Color(.9, .88, .84), .8, "", 63)
		chimney(g, O(-3.2, H, -.6), 3.4, .95, 2.4, 6, hi, r, br)
		chimney(g, O(3.6, H, -.6), 2.6, .95, 2., 5, hi, r, br)
		g.box("lead", O(0, -2.6, -6.6), Vector3(W, .2, 10.8), Color(.7, .7, .75), 1.)
		if hi:
			g.tube("dark", [Vector3(5.6, H, .12), Vector3(5.6, .1, .12)], .06, 6, DARK)
		return g.commit()
	var top := H
	var y0 := base
	wall(g, fr, W, 0. if H > 2. else base, H, c if H > 2. else 0, 3.2, br, hi, r, tint)
	if H > 2.:
		wall(g, fr, W, base, 0., c, 3.6, br, false, r, tint * Color(.8, .8, .8, 1))
	for s in [-1., 1.]:
		wall(g, O(s * W * .5, 0, -D * .5, s * PI * .5), D, y0, H, 0 if v % 3 == 1 else 0, 3.2, br, hi, r, tint * Color(.92, .92, .92, 1))
		if hi and H > 2.:
			for q in int(H / 3.2):
				window(g, O(s * W * .5 + s * .01, q * 3.2 + .7, -D * .32, s * PI * .5), .9, 1.6, false, r)
	if v in [1, 6, 4]:
		# mansard: steep slate slopes with dormers, lead flat on top
		var mh := 3.1
		var ins := 1.5
		var a := [Vector3(-W * .5, H, 0), Vector3(W * .5, H, 0), Vector3(W * .5, H, -D), Vector3(-W * .5, H, -D)]
		var b := [Vector3(-W * .5 + ins * .5, H + mh, -ins), Vector3(W * .5 - ins * .5, H + mh, -ins), Vector3(W * .5 - ins * .5, H + mh, -D + ins), Vector3(-W * .5 + ins * .5, H + mh, -D + ins)]
		for q in 4:
			g.quad("slate", a[q], a[(q + 1) % 4], b[(q + 1) % 4], b[q], Color(.9, .9, .9), Color.WHITE)
		g.quad("lead", b[0], b[1], b[2], b[3], Color(.8, .8, .8), Color(.8, .8, .8))
		g.box("coping", O(0, H - .22, .08), Vector3(W + .3, .3, .5), Color.WHITE, .7, "", 63)
		for q in 3:
			var o := O((q - 1) * 4.2, H + .45, -.12)
			g.box("lead", o * O(0, 0, -.9), Vector3(1.75, 2.15, 1.9), Color(.55, .58, .62), .7)
			g.box("lead", o * O(0, 2.15, -.85), Vector3(2.05, .12, 2.1), Color(.7, .72, .78), .8, "", 63)
			window(g, o * O(0, .28, .08), 1.1, 1.6, hi, r)
			g.box("frame", o * O(0, .14, .055), Vector3(1.55, 1.95, .04), WHITE * .8, .9) if not hi else null
		top = H + mh
	elif v == 2:
		var rh := 3.4
		var m := -D * .5
		g.quad("slate", Vector3(-W * .5, H - .1, .35), Vector3(W * .5, H - .1, .35), Vector3(W * .5, H + rh, m), Vector3(-W * .5, H + rh, m), Color(.9, .9, .9), Color.WHITE)
		g.quad("slate", Vector3(W * .5, H, -D), Vector3(-W * .5, H, -D), Vector3(-W * .5, H + rh, m), Vector3(W * .5, H + rh, m), Color.WHITE, Color.WHITE)
		for s in [-1., 1.]:
			var B := g.buf(br)
			var i := B.v.size()
			for p: Vector3 in [Vector3(s * W * .5, H, 0), Vector3(s * W * .5, H, -D), Vector3(s * W * .5, H + rh, m)]:
				g.vert(B, p, Vector3(s, 0, 0), Vector3(0, 0, -s), tint, Vector2(-p.z, -p.y))
			if s > 0:
				g.tri(B, i, i + 1, i + 2)
			else:
				g.tri(B, i, i + 2, i + 1)
		g.tube("lead", [Vector3(-W * .5, H + rh, m), Vector3(W * .5, H + rh, m)], .12, 6, Color(.7, .7, .75))
		if hi:
			g.tube("dark", [Vector3(-W * .5, H - .12, .42), Vector3(W * .5, H - .12, .42)], .075, 6, DARK)
			g.tube("dark", [Vector3(W * .5 - .5, H - .15, .1), Vector3(W * .5 - .5, 0, .1)], .05, 6, DARK)
		top = H + rh - 1.
	else:
		# parapet and lead flat
		g.box("lead", O(0, H - .4, -D * .5), Vector3(W, .1, D), Color(.8, .8, .85), 1.)
		for e in [[0., -.17, W, .34], [0., -D + .17, W, .34], [-W * .5 + .17, -D * .5, .34, D], [W * .5 - .17, -D * .5, .34, D]]:
			g.box(br, O(e[0], H - .05, e[1]), Vector3(e[2], .85, e[3]), tint, .95, "", 15)
		coping(g, O(0, 0, -D * .5), W - .3, D - .3, H + .8, .42)
		if v in [3, 7]:
			g.box("stone", O(0, H - .55, .12), Vector3(W + .5, .34, .7), Color(1, 1, 1), .6, "", 63)
			if hi:
				for q in 24:
					g.box("stone", O(-W * .5 + (q + .5) * W / 24., H - .78, .16), Vector3(.2, .24, .3), Color(.95, .95, .95), .6)
		if hi:
			g.tube("dark", [Vector3(-W * .5 + .35, H, .09), Vector3(-W * .5 + .35, 0, .09)], .055, 6, DARK)
	if v == 3:
		for q in 3:
			var o := O((q - 1) * (W / 5.) * 2., 3.2 * (1 + q % 2) + .52, .45)
			g.box("stone", o, Vector3(2., .14, .95), Color.WHITE, .7, "", 63)
			if hi:
				for e in 11:
					g.box("dark", o * O(-.92 + e * .184, .14, .42), Vector3(.022, .85, .022), DARK)
				g.box("dark", o * O(0, .97, .42), Vector3(1.94, .045, .05), DARK, 1., "", 63)
	chimney(g, O(-W * .5 + 1.9, top - 1.2, -D * .5), 1.0, 2.9, 4.2, 2, hi, r, br if br != "stone" else "brick")
	chimney(g, O(W * .5 - 2.1, top - 1.2, -D * .38), 2.7, .95, 3.7, 6, hi, r, br if br != "stone" else "brick2")
	return g.commit()

## original clock tower and minster silhouettes for the skyline
static func spire(v: int) -> ArrayMesh:
	var g := Geo.new()
	var st := Color(.95, .88, .74)
	if v == 0:
		g.box("stone", O(), Vector3(11, 62, 11), st, .8)
		for e in 4:
			var B := O(0, 0, 0, e * PI * .5)
			for q in [-4.2, -1.4, 1.4, 4.2]:
				g.box("stone", B * O(q, 4, 5.6), Vector3(.8, 56, .6), st * .9, .8)
			g.lathe("ceramic", B * Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(0, 53, 5.9)), [Vector2(3.6, 0), Vector2(3.6, .3), Vector2(0, .32)], 24, Color(.9, .88, .78))
			g.box("stone", B * O(5.4, 60, 5.4), Vector3(1.6, 8, 1.6), st)
			g.lathe("lead", B * O(5.4, 68, 5.4), [Vector2(1., 0), Vector2(.05, 5)], 6, Color(.7, .75, .8))
		g.box("stone", O(0, 60, 0), Vector3(12.4, 2., 12.4), st)
		g.lathe("lead", O(0, 62, 0, PI * .25), [Vector2(7.6, 0), Vector2(4.6, 7), Vector2(4.4, 11), Vector2(.3, 27), Vector2(.1, 32)], 4, Color(.6, .66, .72))
	else:
		g.box("stone", O(0, 0, 0), Vector3(74, 20, 20), st * .9, .8)
		for q in 13:
			g.box("stone", O(-36 + q * 6., 0, 10.4), Vector3(1.4, 24, 1.6), st)
			g.lathe("stone", O(-36 + q * 6., 24, 10.4), [Vector2(.9, 0), Vector2(.05, 5)], 5, st)
			if q < 12:
				g.box("glass", O(-33 + q * 6., 5, 9.95), Vector3(2.6, 11, .3), Color(.08, .09, .1))
		var p := [Vector3(-37, 20, 10), Vector3(37, 20, 10), Vector3(37, 20, -10), Vector3(-37, 20, -10), Vector3(-37, 30, .1), Vector3(37, 30, .1), Vector3(37, 30, -.1), Vector3(-37, 30, -.1)]
		g.hexa("slate", p, Color(.9, .95, 1), 1.)
		g.box("stone", O(-28, 0, 0), Vector3(15, 48, 15), st)
		for e in 4:
			g.lathe("stone", O(-28, 0, 0, e * PI * .5) * O(7, 46, 7), [Vector2(1.5, 0), Vector2(1.5, 7), Vector2(.05, 15)], 6, st)
	return g.commit()

## yellow chevron launch ramp: steel frame, painted deck
static func kicker(g: Geo, T: Transform3D, w := 3.2, l := 3.4, h := 1.15) -> void:
	g.wedge("paint", T, Vector2(w, l), .03, h, YEL)
	for q in 3:
		var a := .12 + q * .29
		var P := func(x: float, t: float) -> Vector3: return T * Vector3(x * w, lerpf(.03, h, t) + .025, l * (.5 - t))
		var c := Color(.012, .012, .012)
		g.quad("paint", P.call(-.40, a), P.call(0., a + .13), P.call(0., a + .27), P.call(-.40, a + .14), c, c)
		g.quad("paint", P.call(0., a + .13), P.call(.40, a), P.call(.40, a + .14), P.call(0., a + .27), c, c)
	for s in [-1., 1.]:
		g.tube("metal", [T * Vector3(s * w * .5, .05, l * .5), T * Vector3(s * w * .5, h + .02, -l * .5)], .045, 6, Color(.35, .33, .3))

## skylight hatch: brick kerb, stone coping, lead or glazed sloping lid. Rideable.
static func hatch(g: Geo, T: Transform3D, w: float, l: float, hf: float, hb: float, glazed: bool) -> void:
	g.wedge("brick", T, Vector2(w, l), hf - .06, hb - .06, Color(.95, .95, .95))
	var a := atan2(hb - hf, l)
	var L := sqrt(l * l + (hb - hf) * (hb - hf))
	var P := T * Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, (hf + hb) * .5 - .08, 0))
	for e in [[0., L * .5, w + .3, .42], [0., -L * .5, w + .3, .42], [-w * .5, 0., .42, L - .4], [w * .5, 0., .42, L - .4]]:
		g.box("coping", P * O(e[0], 0, e[1]), Vector3(e[2], .13, e[3]), Color(1, .97, .92), .7, "", 63)
	g.box("lead", P * O(0, -.02, 0), Vector3(w - .3, .08, L - .3), Color(.75, .77, .8), 1.)
	var n := maxi(2, int(w / .9))
	for q in range(1, n):
		g.box("lead", P * O(-w * .5 + q * w / n, .05, 0), Vector3(.05, .05, L - .4), Color(.8, .8, .85), 1.)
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

static func lamp_post(g: Geo, T: Transform3D) -> void:
	var c := Color(.018, .022, .024)
	g.lathe("paint", T, [Vector2(.22, -2.), Vector2(.22, .0), Vector2(.13, .25), Vector2(.09, .5), Vector2(.065, 3.4), Vector2(.11, 3.5), Vector2(.05, 3.6), Vector2(.05, 4.)], 10, c)
	for e in 4:
		g.quad("glow", T * O(0, 0, 0, e * PI * .5) * Vector3(-.13, 4.05, .13), T * O(0, 0, 0, e * PI * .5) * Vector3(.13, 4.05, .13), T * O(0, 0, 0, e * PI * .5) * Vector3(.21, 4.55, .21), T * O(0, 0, 0, e * PI * .5) * Vector3(-.21, 4.55, .21), Color(.45, .34, .18), Color(.45, .34, .18))
	g.lathe("paint", T * O(0, 4.55, 0, PI * .25), [Vector2(.34, 0), Vector2(.16, .22), Vector2(.03, .28), Vector2(.03, .45)], 4, c)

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
	for v in 8:
		L["block%d" % v] = [block(v, not low), block(v, false)]
	for v in 2:
		L["spire%d" % v] = [spire(v)]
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
	lamp_post(g, O())
	L["lamp"] = [g.commit()]
	L["canister"] = [canister()]
	# collectibles read clearly at speed: the scanned duck at twice its real size
	var st := SurfaceTool.new()
	for q in [["duck", 2.3], ["golden", 4.2]]:
		st.clear()
		st.append_from(L.duck[0] if q[0] == "golden" else load("res://assets/prop/duck_0_0.res"), 0, Transform3D(Basis().scaled(Vector3.ONE * q[1]), Vector3(0, -.32 * (q[1] / 2.3), 0)))
		var a := st.commit()
		a.surface_set_material(0, Mats.of(PropIndex.P.duck[0].t[0]))
		L["_" + q[0]] = [a]
	L["duck"] = L._duck
	L["golden"] = L._golden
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
	return L
