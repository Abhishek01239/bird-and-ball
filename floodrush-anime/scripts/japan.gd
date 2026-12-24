class_name Japan
## The flooded Japanese town: timber and plaster fronts under curved tiled roofs, shops, gardens, shrine gates, bridges, cherry trees.
## Same axes as Kit: x right, y up, +z faces the approaching rider. All shapes are original and modelled at real scale.
const VERM := Color("d8442c")
const INK := Color("2c2734")
const PAPER := Color("fff1cf")
const TIMB := Color("6a4231")
const GOLD := Color("f2b632")
const O := Vector3.ZERO

static func lin(c: Color, k := 1.) -> Color:
	var q := c.srgb_to_linear() * k
	q.a = 1.
	return q

## grid of points -> smooth surface; F(u, v) in 0..1, UV in metres: u along, v down from the first row
static func sheet(g: Geo, m: String, T: Transform3D, nu: int, nv: int, F: Callable, col: Color, flip := false) -> void:
	var P := []
	for j in nv + 1:
		var row := []
		for i in nu + 1:
			row.append(T * (F.call(i / float(nu), j / float(nv)) as Vector3))
		P.append(row)
	var B := g.buf(m)
	var base := B.v.size()
	var up := 0.
	for j in nv + 1:
		if j > 0:
			up += (P[j][nu / 2] as Vector3).distance_to(P[j - 1][nu / 2])
		var L := (P[j][0] as Vector3).distance_to(P[j][nu])
		for i in nu + 1:
			var dx: Vector3 = P[j][mini(i + 1, nu)] - P[j][maxi(i - 1, 0)]
			var dy: Vector3 = P[mini(j + 1, nv)][i] - P[maxi(j - 1, 0)][i]
			var n := dx.cross(dy).normalized() * (-1. if flip else 1.)
			g.vert(B, P[j][i], n, dx.normalized(), col, Vector2((i / float(nu) - .5) * L, -up))
	for j in nv:
		for i in nu:
			var a := base + j * (nu + 1) + i
			var b := a + nu + 1
			B.ix.append_array([a, b, a + 1, a + 1, b, b + 1] if not flip else [a, a + 1, b, a + 1, b + 1, b])

## tiled gable roof, ridge along x; T stands on the wall tops in the middle of a w x d building
static func gable(g: Geo, T: Transform3D, w: float, d: float, rise: float, over: float, mat := "kawara", hi := true, side := "plaster", end := .45) -> void:
	var W := w * .5 + end
	var D := d * .5 + over
	var low := -rise * over / (d * .5) * .55
	var yy := func(x: float, t: float) -> float: return lerpf(low, rise, .72 * t + .28 * t * t) + .30 * pow(absf(x) / W, 5.) * (1. - t * .5) * minf(1., w / 6.)
	var nu := 8 if hi else 2
	var nv := 4 if hi else 1
	for s in [1., -1.]:
		var B := T * Kit.O(0, 0, 0, 0. if s > 0. else PI)
		sheet(g, mat, B, nu, nv, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-W, W, u), yy.call(lerpf(-W, W, u), v), D * (1. - v)), Color.WHITE)
		# thick eave edge with its shadow, boards underneath
		sheet(g, "coping", B, nu, 1, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-W, W, u), yy.call(lerpf(-W, W, u), 0.) - .20 * (1. - v), D - .02), lin(Color("6f7f9c")))
		g.quad("timberd", B * Vector3(W, low - .16, D), B * Vector3(-W, low - .16, D), B * Vector3(-W, -.02, d * .5 - .1), B * Vector3(W, -.02, d * .5 - .1), Color(.75, .75, .85), Color(.6, .6, .7))
		if hi:
			var n := int(w / .62)
			for i in n:
				var x := lerpf(-w * .5 + .1, w * .5 - .1, i / float(n - 1))
				g.hexa("timber", [B * Vector3(x - .05, low - .26, D - .12), B * Vector3(x + .05, low - .26, D - .12), B * Vector3(x + .05, -.16, d * .5 - .1), B * Vector3(x - .05, -.16, d * .5 - .1), B * Vector3(x - .05, low - .14, D - .12), B * Vector3(x + .05, low - .14, D - .12), B * Vector3(x + .05, -.02, d * .5 - .1), B * Vector3(x - .05, -.02, d * .5 - .1)], Color.WHITE, .7, "", 11)
	# gable ends: plaster triangle, barge boards
	for s in [1., -1.]:
		var B := g.buf(side)
		var i0 := B.v.size()
		for p: Vector3 in [Vector3(s * w * .5, 0, d * .5), Vector3(s * w * .5, 0, -d * .5), Vector3(s * w * .5, rise * .96, 0)]:
			g.vert(B, T * p, T.basis.x * s, T.basis.z * -s, Color(.95, .95, .95), Vector2(-p.z, -p.y))
		B.ix.append_array([i0, i0 + 2, i0 + 1] if s > 0. else [i0, i0 + 1, i0 + 2])
		for e in [1., -1.]:
			var x: float = s * (W - .10)
			g.tube("timberd", [T * Vector3(x, yy.call(W, 0.) - .14, e * D), T * Vector3(x, yy.call(W, .5) - .14, e * D * .5), T * Vector3(x, yy.call(W, 1.) - .14, 0)], .10, 4, Color.WHITE)
	# ridge: stacked tiles, end ornaments turned up
	var R := []
	for i in (7 if hi else 2):
		var x := lerpf(-W, W, i / (6. if hi else 1.))
		R.append(T * Vector3(x, yy.call(x, 1.) + .16, 0))
	g.tube("coping", R, .19, 8 if hi else 4, lin(Color("5a6d90")))
	if hi:
		for s in [-1., 1.]:
			var q: Vector3 = R[0] if s < 0. else R[-1]
			g.ball("coping", Transform3D(T.basis * Basis(Vector3.BACK, s * .5).scaled(Vector3(.16, .34, .22)), q + T.basis.y * .10), 10, 7, lin(Color("4c5c7c")))
			g.ball("coping", Transform3D(T.basis * Basis().scaled(Vector3(.05, .13, .13)), q + T.basis.x * s * .15), 8, 5, lin(Color("c9b98c")))

## four-sided roof with lifted corners, for pagodas, gates and lanterns
static func hip(g: Geo, T: Transform3D, w: float, d: float, rise: float, over: float, top := .12, mat := "kawara", lift := .5, hi := true) -> void:
	for e in 4:
		var a := w if e % 2 == 0 else d
		var b := d if e % 2 == 0 else w
		var B := T * Kit.O(0, 0, 0, e * PI * .5)
		var f := func(u: float, v: float) -> Vector3:
			var x := u * 2. - 1.
			var k := 1. - v * (1. - top)
			var y := rise * (.55 * v + .45 * v * v) + lift * pow(absf(x), 4.) * (1. - v) * (1. - v)
			return Vector3(x * (a * .5 + over) * k, y, (b * .5 + over) * k)
		sheet(g, mat, B, 8 if hi else 4, 4 if hi else 2, f, Color.WHITE)
		sheet(g, "coping", B, 8 if hi else 4, 1, func(u: float, v: float) -> Vector3: return (f.call(u, 0.) as Vector3) - Vector3(0, .16 * (1. - v), .02), lin(Color("6f7f9c")))
		g.quad("timberd", B * Vector3(a * .5 + over, -.12, b * .5 + over), B * Vector3(-a * .5 - over, -.12, b * .5 + over), B * Vector3(-a * .5, -.05, b * .5 - .05), B * Vector3(a * .5, -.05, b * .5 - .05), Color(.8, .7, .8), Color(.6, .55, .65))
		if hi:
			var P := []
			for i in 5:
				P.append(B * (f.call(1., i / 4.) + Vector3(0, .05, 0)))
			g.tube("coping", P, .09, 5, lin(Color("5a6d90")))

## picture of a word (tools/paint_japan.py draws 16), facing +z
static func word(g: Geo, T: Transform3D, w: float, h: float, k: int) -> void:
	var B := g.buf("signs")
	var i := B.v.size()
	var u := Vector2(k % 4, k / 4) * .25
	for q in [[-1, 0, 0., 1.], [1, 0, 1., 1.], [1, 1, 1., 0.], [-1, 1, 0., 0.]]:
		g.vert(B, T * Vector3(q[0] * w * .5, q[1] * h, 0), T.basis.z, T.basis.x, Color.WHITE, u + Vector2(q[2] * .242 + .004, q[3] * .242 + .004))
	B.ix.append_array([i, i + 2, i + 1, i, i + 3, i + 2])

## sign with a frame, readable from both sides of the way
static func board(g: Geo, T: Transform3D, w: float, h: float, k: int) -> void:
	g.box("timberd", T, Vector3(w + .12, h + .12, .10), Color.WHITE, .9, "", 63)
	word(g, T * Kit.O(0, .06, .056), w, h, k)
	word(g, T * Kit.O(0, .06, -.056, PI), w, h, k)

## round paper lantern hanging from T.origin
static func lantern(g: Geo, T: Transform3D, r := .24, red := true, hi := true) -> void:
	var c := lin(Color("ff5a3c") if red else Color("ffe9b8"), .62)
	g.ball("glow", T * Transform3D(Basis().scaled(Vector3(r, r * 1.25, r)), Vector3(0, -r * 1.45, 0)), 12 if hi else 6, 8 if hi else 4, c, c * .72)
	for y in [-.18, -2.72]:
		g.lathe("dark", T * Kit.O(0, y * r - .03, 0), [Vector2(r * .45, 0), Vector2(r * .45, .07), Vector2(0, .07)], 8 if hi else 5, lin(INK))

## one storey of a front, w wide, from y to y + h, split in bays
static func storey(g: Geo, T: Transform3D, w: float, h: float, kind: String, hi: bool, r: RandomNumberGenerator) -> void:
	var n := maxi(1, roundi(w / 2.3))
	var b := w / n
	var P := func(x0: float, x1: float, y0: float, y1: float, z: float, m: String, c := Color.WHITE) -> void:
		g.quad(m, T * Vector3(x0, y0, z), T * Vector3(x1, y0, z), T * Vector3(x1, y1, z), T * Vector3(x0, y1, z), c * Color(.88, .88, .92), c, Vector2(0, -y0))
	match kind:
		"modern", "glass":
			var wall := "plasterb" if kind == "modern" else "conc2"
			var top := h - .45
			P.call(-w * .5, w * .5, 0., .75 if kind == "modern" else .35, 0., wall)
			P.call(-w * .5, w * .5, top, h, 0., wall)
			P.call(-w * .5, w * .5, .75 if kind == "modern" else .35, top, -.16, "glass", Color(.10, .22, .34) * (.7 + .6 * r.randf()))
			for i in n + 1:
				g.box(wall if kind == "modern" else "metal", T * Kit.O(-w * .5 + i * b, 0, -.05), Vector3(.55 if kind == "modern" else .10, h, .30), Color(.95, .97, 1.), .9, "", 15)
			for i in n:
				var x := -w * .5 + (i + .5) * b
				if r.randf() < .35:
					P.call(x - .6, x + .5, .8, top - .02, -.13, "shoji", Color(1., .93, .8))
				if hi:
					g.box("frame", T * Kit.O(x, .7, -.10), Vector3(.06, h - 1.1, .06), lin(Color("e8edf2")), .9, "", 15)
			if hi and kind == "modern":
				# balcony with rail, washing and a cooling unit
				g.box("conc2", T * Kit.O(0, -.10, .52), Vector3(w, .16, 1.05), Color.WHITE, .8, "", 63)
				g.box("frame", T * Kit.O(0, .98, 1.0), Vector3(w, .07, .07), lin(Color("7d93a8")), 1., "", 63)
				for i in int(w / .42):
					g.box("frame", T * Kit.O(-w * .5 + .2 + i * .42, .05, 1.0), Vector3(.035, .95, .035), lin(Color("7d93a8")), 1., "", 15)
				var x := r.randf_range(-w * .35, w * .35)
				g.box("ceramic", T * Kit.O(x, .06, .45), Vector3(.8, .62, .34), lin(Color("e9ecec")))
				g.lathe("dark", T * Kit.O(x - .1, .37, .60) * Transform3D(Basis(Vector3.RIGHT, PI * .5), O), [Vector2(.24, 0), Vector2(.24, .03), Vector2(0, .03)], 12, lin(Color("5d6b78")))
				for i in 4:
					var k: Color = [Color("f27059"), Color("fdf4e3"), Color("4ba3c7"), Color("f7c548")][(i + n) % 4]
					g.box("fabric", T * Kit.O(-x + (i - 1.5) * .55, 1.05, .8), Vector3(.42, .8, .03), lin(k), .9, "", 63)
				g.tube("metal", [T * Vector3(-x - 1.3, 1.88, .8), T * Vector3(-x + 1.3, 1.88, .8)], .02, 5, lin(Color("9fb0bd")))
		_:
			P.call(-w * .5, w * .5, 0., h, -.10, "plaster" if kind != "inn" else "plasterp")
			for i in n:
				var x := -w * .5 + (i + .5) * b
				var c := b * .5 - .10
				var pick := r.randi() % 4
				match kind:
					"shop":
						P.call(x - c, x + c, 0., h - .55, -.05, "koshi" if pick < 2 else "shoji")
						P.call(x - c, x + c, 0., .42, -.03, "timber")
					"kura":
						P.call(x - c - .1, x + c + .1, 0., h * .45, -.04, "namako")
						if i % 2 == 0:
							P.call(x - .5, x + .5, h * .52, h - .7, -.05, "koshi", Color(.5, .5, .6))
							g.box("plaster", T * Kit.O(x, h * .52 - .14, .02), Vector3(1.3, .12, .22), Color.WHITE, .9, "", 63)
					_:
						if pick < 3:
							P.call(x - c + .1, x + c - .1, .62 if kind == "town" else .10, h - .62, -.05, "shoji" if pick < 2 else "koshi")
							if hi:
								g.box("timber", T * Kit.O(x, .52 if kind == "town" else .0, .06), Vector3(b - .24, .10, .26), Color.WHITE, .9, "", 63)
			if kind != "kura":
				for i in n + 1:
					g.box("timberd", T * Kit.O(-w * .5 + i * b, 0, 0), Vector3(.18, h, .16), Color.WHITE, .9, "", 15)
				for y in ([.44, h - .52, h - .16] if hi else [h - .52]):
					g.box("timberd", T * Kit.O(0, y, .0), Vector3(w, .14, .13), Color.WHITE, .9, "", 63)
			if kind == "inn" and hi:
				# gallery with a red rail
				g.box("timber", T * Kit.O(0, -.10, .50), Vector3(w + .3, .12, 1.1), Color.WHITE, .8, "", 63)
				rail(g, T * Kit.O(0, .02, .98), w + .2, .85)
				for i in n:
					if i % 2 == 0:
						lantern(g, T * Kit.O(-w * .5 + (i + .5) * b, h - .12, .75), .21, i % 4 == 0, hi)

## vermilion rail with rounded caps, along x
static func rail(g: Geo, T: Transform3D, w: float, h: float, posts := true) -> void:
	for y in [h, h * .62, h * .18]:
		g.box("verm", T * Kit.O(0, y - .05, 0), Vector3(w, .10 if y == h else .07, .10 if y == h else .06), Color.WHITE, .95, "", 63)
	var n := maxi(2, roundi(w / 1.6) + 1)
	for i in n:
		var x := lerpf(-w * .5, w * .5, i / float(n - 1))
		g.box("verm", T * Kit.O(x, 0, 0), Vector3(.12, h + .10, .12), Color.WHITE, .8)
		if posts:
			g.lathe("metal", T * Kit.O(x, h + .10, 0), [Vector2(.07, 0), Vector2(.09, .05), Vector2(.075, .12), Vector2(.02, .19), Vector2(0, .22)], 8, lin(GOLD))

## the eight buildings beside the route (same size and heights as the space kept for them)
static func block(v: int, hi: bool) -> ArrayMesh:
	var g := Geo.new()
	var r := RandomNumberGenerator.new()
	r.seed = 100 + v
	const W := 13.8
	const D := 12.
	const BASE := -14.4
	var H: float = [9.6, 6.4, 3.4, 12.8, -.5, 3.2, 13.2, 6.4][v]
	var low: String = ["plasterb", "ishi", "ishi", "conc2", "ishi", "ishi", "ishi", "ishi"][v]
	if low == "ishi":
		low = "stone"
	var K := Color.WHITE
	var flank := func(y0: float, y1: float, m: String, z0 := 0.) -> void:
		for s in [-1., 1.]:
			var T := Kit.O(s * W * .5, 0, 0, s * PI * .5)
			var a := z0 if s > 0. else D
			var b := D if s > 0. else z0
			g.quad(m, T * Vector3(a if s > 0. else -a * -1. * -1., y0, 0), T * Vector3(b if s > 0. else -b, y0, 0), T * Vector3(b if s > 0. else -b, y1, 0), T * Vector3(a if s > 0. else -a, y1, 0), Color(.8, .8, .86), Color(.92, .92, .95), Vector2(0, -y0))
	# what stands in the water below: stone banks, or more floors of a modern house
	if v in [0, 3]:
		for i in 4:
			storey(g, Kit.O(0, -3.2 * (i + 1), 0), W, 3.2, "glass", false, r)
		g.quad(low, Vector3(-W * .5, BASE, 0), Vector3(W * .5, BASE, 0), Vector3(W * .5, -12.8, 0), Vector3(-W * .5, -12.8, 0), K, K)
	else:
		g.quad("stone", Vector3(-W * .5, BASE, .06), Vector3(W * .5, BASE, .06), Vector3(W * .5, minf(H, 0.), .0), Vector3(-W * .5, minf(H, 0.), .0), Color(.7, .75, .85), K)
	match v:
		0: # flats with balconies
			flank.call(BASE, H, "plasterb")
			for i in 3:
				storey(g, Kit.O(0, i * 3.2, 0), W, 3.2, "modern", hi, r)
			_flat(g, W, D, H, "conc2", hi, r)
			_hang(g, r, 5, H, hi)
		1: # town house, two floors under a big roof
			flank.call(BASE, H, "plaster")
			storey(g, Kit.O(0, 0, 0), W, 3.2, "shop", hi, r)
			storey(g, Kit.O(0, 3.2, 0), W, 3.2, "town", hi, r)
			_pent(g, Kit.O(0, 3.1, 0), W, hi)
			gable(g, Kit.O(0, H, -D * .5), W - .6, D, 3.4, 1.0, "kawara", hi, "plaster", .30)
		2: # tea house set back behind a strip of garden
			g.quad("soil", Vector3(-W * .5, -.12, 0), Vector3(W * .5, -.12, 0), Vector3(W * .5, -.12, -D), Vector3(-W * .5, -.12, -D), K, K)
			flank.call(BASE, -.12, "stone")
			var T := Kit.O(0, .3, -4.6)
			g.box("timber", T * Kit.O(0, -.45, -2.4), Vector3(11.2, .40, 7.4), K, .7)
			storey(g, T, 9.6, 2.9, "shop", hi, r)
			for s in [-1., 1.]:
				storey(g, T * Kit.O(s * 4.8, 0, -3., s * PI * .5), 6., 2.9, "town", hi, r)
			gable(g, T * Kit.O(0, 2.9, -3.), 9.6, 6., 2.5, 1.3, "kawarag", hi, "plaster", .8)
			for i in 5:
				g.ball("mrock", Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3(.45 + .1 * (i % 3), .26, .38)), Vector3(-5.6 + i * 2.7, -.05, -1.9 - .7 * (i % 2))), 9, 6, K)
			for i in 4:
				if hi:
					lantern(g, T * Kit.O(-3.4 + i * 2.27, 2.85, .9), .23, true, hi)
		3: # office house with glass front and stacked signs
			flank.call(BASE, H, "conc2")
			for i in 4:
				storey(g, Kit.O(0, i * 3.2, 0), W, 3.2, "glass", hi, r)
			_flat(g, W, D, H, "conc2", hi, r)
			_hang(g, r, 9, H, hi)
		4: # garden terrace: lawn, stone lantern, small shrine
			g.quad("soil", Vector3(-W * .5, H, 0), Vector3(W * .5, H, 0), Vector3(W * .5, H, -D), Vector3(-W * .5, H, -D), K, K)
			flank.call(BASE, H, "stone")
			for i in 6:
				g.lathe("stone", Kit.O(-4.9 + i * 1.1, H + .01, -3.4 - 1.1 * sin(i * .9)), [Vector2(.42, 0), Vector2(.40, .06), Vector2(0, .07)], 9, K)
			toro(g, Kit.O(4.4, H, -2.1), 1.)
			var T := Kit.O(2.6, H, -7.6)
			g.box("stone", T, Vector3(3.6, .5, 3.2), K)
			storey(g, T * Kit.O(0, .5, .9), 2.6, 2.1, "inn", false, r)
			for s in [-1., 1.]:
				g.quad("plaster", T * Vector3(s * 1.3, .5, .9 * s), T * Vector3(s * 1.3, .5, -.9 * s), T * Vector3(s * 1.3, 2.6, -.9 * s), T * Vector3(s * 1.3, 2.6, .9 * s), K, K)
			hip(g, T * Kit.O(0, 2.6, 0), 2.6, 1.8, 1.3, .8, .1, "kawarag", .3, hi)
			torii(g, Kit.O(-2.6, H, -5.4), 3., 3.3, hi)
		5: # temple wall with gate roof, trees behind
			g.quad("soil", Vector3(-W * .5, .2, -.7), Vector3(W * .5, .2, -.7), Vector3(W * .5, .2, -D), Vector3(-W * .5, .2, -D), K, K)
			flank.call(BASE, .2, "stone")
			g.box("stone", Kit.O(0, -.3, -.35), Vector3(W, 1.1, .74), K, .8, "", 15)
			g.box("plaster", Kit.O(0, .8, -.35), Vector3(W, 1.9, .60), K, .85, "", 15)
			for i in 7:
				g.box("timberd", Kit.O(-W * .5 + .1 + i * (W - .2) / 6., .8, -.35), Vector3(.20, 1.9, .68), K, .9, "", 15)
			for y in [1.15, 1.45, 1.75]:
				g.box("plaster", Kit.O(0, y, -.04), Vector3(W, .06, .02), lin(Color("c9b896")), 1., "", 63)
			gable(g, Kit.O(0, 2.7, -.35), W - .8, .8, .62, .42, "kawara", hi, "plaster", .3)
		6: # inn, three galleries
			flank.call(BASE, 9.6, "plasterp")
			for i in 3:
				storey(g, Kit.O(0, i * 3.2, 0), W, 3.2, ["shop", "inn", "inn"][i], hi, r)
				if i < 2:
					_pent(g, Kit.O(0, 3.2 * (i + 1) - .12, 0), W, hi)
			var T := Kit.O(0, 9.6, -D * .5)
			gable(g, T, W - .6, D, 2.6, 1.1, "kawarar", hi, "plasterp", .3)
			# little watch room on the ridge
			for s in 4:
				storey(g, T * Kit.O(0, 1.7, 0, s * PI * .5) * Kit.O(0, 0, 1.7), 3.4, 1.9, "town", false, r)
			hip(g, T * Kit.O(0, 3.6, 0), 3.4, 3.4, 1.7, .9, .05, "kawarar", .45, hi)
		7: # storehouse
			flank.call(BASE, H, "namako")
			storey(g, Kit.O(0, 0, 0), W, H, "kura", hi, r)
			gable(g, Kit.O(0, H, -D * .5), W - .6, D, 3., .7, "kawara", hi, "plaster", .30)
			g.ball("timberd", Transform3D(Basis().scaled(Vector3(.62, .62, .06)), Vector3(0, 5.3, .02)), 18, 5, K)
			word(g, Kit.O(0, 4.92, .09), .76, .76, 15)
	return g.commit()

## narrow tiled roof between two floors
static func _pent(g: Geo, T: Transform3D, w: float, hi: bool) -> void:
	sheet(g, "kawara", T, 6 if hi else 1, 2 if hi else 1, func(u: float, v: float) -> Vector3: return Vector3((u - .5) * (w + .2), -.12 + .62 * v + .12 * v * v, 1.25 * (1. - v)), Color.WHITE)
	g.quad("timberd", T * Vector3(w * .5, -.26, 1.22), T * Vector3(-w * .5, -.26, 1.22), T * Vector3(-w * .5, -.02, 0), T * Vector3(w * .5, -.02, 0), Color(.7, .7, .8), Color(.6, .6, .7))
	g.box("coping", T * Kit.O(0, -.27, 1.24), Vector3(w + .2, .16, .05), lin(Color("6f7f9c")), 1., "", 63)

## flat roof with rim, tank, aerials and pots
static func _flat(g: Geo, w: float, d: float, y: float, m: String, hi: bool, r: RandomNumberGenerator) -> void:
	g.box("lead", Kit.O(0, y - .3, -d * .5), Vector3(w, .1, d), Color.WHITE, 1.)
	for e in [[0., -.15, w, .30], [0., -d + .15, w, .30], [-w * .5 + .15, -d * .5, .30, d], [w * .5 - .15, -d * .5, .30, d]]:
		g.box(m, Kit.O(e[0], y - .05, e[1]), Vector3(e[2], .75, e[3]), Color.WHITE, .95, "", 31)
	g.box("conc2", Kit.O(-2.6, y, -7.), Vector3(4.2, 2.4, 3.4), Color.WHITE)
	var T := Kit.O(3.2, y, -5.5)
	for q in 4:
		g.box("metal", T * Kit.O((q % 2 - .5) * 1.7, 0, (q / 2 - .5) * 1.7), Vector3(.12, 1.5, .12), lin(Color("7f8fa0")))
	g.lathe("ceramic", T * Kit.O(0, 1.5), [Vector2(1.2, 0), Vector2(1.25, .1), Vector2(1.25, 1.7), Vector2(.9, 2.1), Vector2(0, 2.2)], 14 if hi else 7, lin(Color("d9e8ee")))
	if hi:
		g.tube("metal", [Vector3(-3.6, y + 2.4, -6.), Vector3(-3.6, y + 5., -6.)], .04, 5, lin(Color("8897a5")))
		for q in 5:
			g.tube("metal", [Vector3(-3.6, y + 3.6 + q * .28, -6.6 + q * .06), Vector3(-3.6, y + 3.6 + q * .28, -5.4 - q * .06)], .02, 4, lin(Color("8897a5")))
		for q in 5:
			bush(g, Vector3(-w * .4 + q * w * .2, y + .72, -.8), .45, r.randi() % 3)

## upright signs standing out from the wall
static func _hang(g: Geo, r: RandomNumberGenerator, k: int, h: float, hi: bool) -> void:
	for s in [-1., 1.]:
		var n := 3 if h > 10. else 2
		var x: float = s * 5.4
		for i in n:
			board(g, Kit.O(x, h - 1.9 - i * 1.32, .85, PI * .5), 1.15, 1.15, (k + i * 3 + (4 if s > 0. else 0)) % 16)
		if hi:
			for y in [h - .7, h - 1.9 - (n - 1) * 1.32]:
				g.tube("metal", [Vector3(x, y, 0), Vector3(x, y, .9)], .03, 5, lin(Color("5d6b78")))

static func bush(g: Geo, p: Vector3, s: float, k := 0) -> void:
	var c := [Color("5fae3f"), Color("4a9a52"), Color("86bf45")][k] as Color
	for i in 5:
		var a := i * 2.4
		g.ball("skin", Transform3D(Basis().scaled(Vector3(.62, .52, .58) * s), p + Vector3(cos(a) * .42, .16 * (i % 2), sin(a) * .42) * s), 8, 5, lin(c, 1.05), lin(c, .62))

## stone lantern
static func toro(g: Geo, T: Transform3D, s := 1.) -> void:
	var c := Color(1.05, 1.05, 1.05)
	g.lathe("stone", T, [Vector2(.42, 0), Vector2(.42, .14), Vector2(.28, .24), Vector2(.15, .32), Vector2(.13, .95), Vector2(.18, 1.02), Vector2(.36, 1.16), Vector2(.36, 1.24)].map(func(p: Vector2) -> Vector2: return p * s), 12, c)
	g.box("stone", T * Kit.O(0, 1.24 * s), Vector3(.38, .40, .38) * s, c, .9, "", 15)
	for e in 4:
		var B := T * Kit.O(0, 1.30 * s, 0, e * PI * .5)
		g.box("glow", B * Kit.O(0, 0, .185 * s), Vector3(.20, .26, .02) * s, lin(Color("ffd98a"), .8), 1., "", 63)
	hip(g, T * Kit.O(0, 1.64 * s), .40 * s, .40 * s, .30 * s, .24 * s, .1, "coping", .10 * s, false)
	g.ball("stone", T * Transform3D(Basis().scaled(Vector3(.10, .15, .10) * s), Vector3(0, 2.0 * s, 0)), 8, 6, c)

## shrine gate, w between the posts, h to the lower beam
static func torii(g: Geo, T: Transform3D, w: float, h: float, hi := true) -> void:
	var r := .05 * h ** .85 + .03
	for s in [-1., 1.]:
		g.tube("verm", [T * Vector3(s * (w * .5 + h * .035), -3., 0), T * Vector3(s * w * .5, h * 1.16, 0)], r, 14 if hi else 6, Color.WHITE)
		g.lathe("dark", T * Kit.O(s * (w * .5 + h * .03), -.1), [Vector2(r * 1.25, 0), Vector2(r * 1.2, h * .10), Vector2(r * .9, h * .11)], 14 if hi else 6, lin(INK))
	g.box("verm", T * Kit.O(0, h - r * .8, 0), Vector3(w + h * .34, r * 1.5, r * 1.0), Color.WHITE, .9, "", 63)
	var L := w * .5 + h * .30
	for q in [["verm", 1.16, 1.5, 1.5, Color.WHITE], ["coping", 1.16 + r * 1.55 / h, 1.1, 2.1, lin(Color("34405e"))]]:
		var y: float = q[1] * h
		var th: float = r * q[2]
		var dp: float = r * q[3]
		var f := func(u: float) -> Vector3: return Vector3((u * 2. - 1.) * L * (1. + .03 * q[2]), y + h * .055 * pow(absf(u * 2. - 1.), 3.), 0)
		var n := 10 if hi else 4
		for i in n:
			var a: Vector3 = f.call(i / float(n))
			var b: Vector3 = f.call((i + 1.) / n)
			g.hexa(q[0], [T * (a + Vector3(0, 0, dp)), T * (b + Vector3(0, 0, dp)), T * (b - Vector3(0, 0, dp)), T * (a - Vector3(0, 0, dp)), T * (a + Vector3(0, th, dp)), T * (b + Vector3(0, th, dp)), T * (b + Vector3(0, th, -dp)), T * (a + Vector3(0, th, -dp))], q[4], .85, "", 63)
	g.box("verm", T * Kit.O(0, h, 0), Vector3(r * 1.6, h * .17, r * .8), Color.WHITE, 1., "", 15)
	word(g, T * Kit.O(0, h * 1.0 + .02, r * .9), h * .13, h * .13, 13)
	if hi and w > 8.: # straw rope with paper streamers
		var P := []
		for i in 17:
			var u := i / 16. * 2. - 1.
			P.append(T * Vector3(u * w * .5, h - r - .15 - (1. - u * u) * .8, r))
		g.tube("fabric", P, .16, 8, lin(Color("e8cf92")))
		for i in 5:
			var p: Vector3 = P[2 + i * 3]
			for k in 3:
				g.box("fabric", Transform3D(T.basis, p) * Kit.O(.10 * (k % 2) - .05, -.42 - k * .30, .05), Vector3(.26, .32, .02), lin(Color("ffffff")), 1., "", 63)

## arched footbridge across the whole way; deck underside at least h above it
static func bridge(g: Geo, T: Transform3D, w: float, h: float) -> void:
	var f := func(u: float) -> float: return h + 1.5 * (1. - pow(u * 2. - 1., 2.))
	const N := 18
	for i in N:
		var a := i / float(N)
		var b := (i + 1.) / N
		var x0 := (a - .5) * w
		var x1 := (b - .5) * w
		var y0: float = f.call(a)
		var y1: float = f.call(b)
		g.hexa("planks", [T * Vector3(x0, y0 - .05, 1.5), T * Vector3(x1, y1 - .05, 1.5), T * Vector3(x1, y1 - .05, -1.5), T * Vector3(x0, y0 - .05, -1.5), T * Vector3(x0, y0 + .12, 1.5), T * Vector3(x1, y1 + .12, 1.5), T * Vector3(x1, y1 + .12, -1.5), T * Vector3(x0, y0 + .12, -1.5)], Color.WHITE, .7, "", 63)
		for z in [1.45, -1.45]:
			g.hexa("verm", [T * Vector3(x0, y0 - .42, z + .12), T * Vector3(x1, y1 - .42, z + .12), T * Vector3(x1, y1 - .42, z - .12), T * Vector3(x0, y0 - .42, z - .12), T * Vector3(x0, y0 - .02, z + .12), T * Vector3(x1, y1 - .02, z + .12), T * Vector3(x1, y1 - .02, z - .12), T * Vector3(x0, y0 - .02, z - .12)], Color.WHITE, .85, "", 63)
			for y in [.55, 1.0]:
				g.tube("verm", [T * Vector3(x0, y0 + y, z), T * Vector3(x1, y1 + y, z)], .055, 6, Color.WHITE)
			if i % 2 == 0:
				g.box("verm", T * Kit.O(x0, y0, z), Vector3(.14, 1.15, .14), Color.WHITE, .9)
				g.lathe("metal", T * Kit.O(x0, y0 + 1.15, z), [Vector2(.08, 0), Vector2(.11, .06), Vector2(.08, .15), Vector2(0, .27)], 8, lin(GOLD))
	for i in 5:
		lantern(g, T * Kit.O((i - 2) * w * .16, f.call(.5 + (i - 2) * .16) - .42, 1.62), .30, i % 2 == 0)
	for s in [-1., 1.]:
		g.box("stone", T * Kit.O(s * (w * .5 + .6), -6., 0), Vector3(1.6, h + 6.3, 3.6), Color.WHITE)

## utility pole with transformer and cross arms
static func pole(g: Geo) -> void:
	var c := lin(Color("8f939c"))
	g.lathe("conc2", Kit.O(0, -4.), [Vector2(.19, 0), Vector2(.13, 13.)], 9, Color.WHITE)
	for y in [8.4, 7.6]:
		g.box("metal", Kit.O(0, y, 0), Vector3(.10, .10, 2.2), c, 1., "", 63)
		for z in [-.95, -.35, .35, .95]:
			g.lathe("ceramic", Kit.O(0, y + .10, z), [Vector2(.06, 0), Vector2(.07, .07), Vector2(.03, .16), Vector2(0, .17)], 7, lin(Color("f0f0ea")))
	g.lathe("metal", Kit.O(.34, 6.0, 0), [Vector2(.24, 0), Vector2(.26, .06), Vector2(.26, .78), Vector2(.18, .88), Vector2(0, .9)], 10, lin(Color("aeb6bf")))
	g.box("paint", Kit.O(0, 1.4, .16), Vector3(.30, .9, .04), lin(Color("ffd23c")), 1., "", 63)

## street lamp: timber post with a paper lantern under a small roof
static func lamp(g: Geo) -> void:
	g.box("timberd", Kit.O(0, -2.), Vector3(.18, 5.6, .18), Color.WHITE, .8)
	g.box("stone", Kit.O(0, -2.), Vector3(.46, 2.25, .46), Color.WHITE)
	g.box("timberd", Kit.O(0, 3.3, .28), Vector3(.10, .10, .75), Color.WHITE, .9, "", 63)
	hip(g, Kit.O(0, 3.62, .1), .30, .60, .26, .26, .15, "coping", .08, false)
	lantern(g, Kit.O(0, 3.28, .52), .22, false)

## wall piece with its own little roof: the solid things standing in the way
static func screen(g: Geo, T: Transform3D, w: float, d: float, h: float, hi: bool, r: RandomNumberGenerator) -> void:
	if d > w:
		T = T * Kit.O(0, 0, 0, PI * .5)
		var t := w
		w = d
		d = t
	var rh := minf(.55, h * .22)
	var y := h - rh - .16
	g.box("stone", T, Vector3(w, .55, d), Color.WHITE, .7, "", 15)
	g.box("plaster", T * Kit.O(0, .55, 0), Vector3(w - .12, y - .55, d - .16), Color.WHITE, .82, "", 15)
	var n := maxi(1, roundi(w / 1.35))
	for i in n + 1:
		g.box("verm", T * Kit.O(lerpf(-w * .5 + .09, w * .5 - .09, i / float(n)), .5, 0), Vector3(.18, y - .5, d), Color.WHITE, .85, "", 15)
	g.box("verm", T * Kit.O(0, y - .18, 0), Vector3(w, .18, d + .02), Color.WHITE, .9, "", 63)
	var k := r.randi() % 16
	for s in [0., PI]:
		var B := T * Kit.O(0, 0, 0, s)
		if n > 1:
			for i in n:
				var x := lerpf(-w * .5, w * .5, (i + .5) / n)
				if i % 2 == k % 2:
					g.quad("shoji", B * Vector3(x - .48, .75, d * .5 - .06), B * Vector3(x + .48, .75, d * .5 - .06), B * Vector3(x + .48, y - .3, d * .5 - .06), B * Vector3(x - .48, y - .3, d * .5 - .06), Color.WHITE, Color.WHITE)
				else:
					word(g, B * Kit.O(x, 1.15, d * .5 - .06), .8, .8, (k + i) % 16)
		if hi:
			for e in [-1., 1.]:
				lantern(g, B * Kit.O(e * (w * .5 - .1), y - .02, d * .5 + .12), .15, true, hi)
	gable(g, T * Kit.O(0, y, 0), w - .1, d, rh, .26, "kawara", hi, "plaster", .16)

## five-roofed pagoda and a castle keep for the skyline
static func tower(v: int) -> ArrayMesh:
	var g := Geo.new()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	if v == 0:
		g.box("stone", Kit.O(0, -10), Vector3(19, 13, 19), Color.WHITE)
		var y := 3.
		for i in 5:
			var w := 13. - i * 1.7
			for e in 4:
				var T := Kit.O(0, y, 0, e * PI * .5) * Kit.O(0, 0, w * .5)
				g.quad("plaster", T * Vector3(-w * .5, 0, 0), T * Vector3(w * .5, 0, 0), T * Vector3(w * .5, 6.4, 0), T * Vector3(-w * .5, 6.4, 0), Color.WHITE, Color.WHITE)
				for q in 4:
					g.box("verm", T * Kit.O(lerpf(-w * .5, w * .5, q / 3.), 0, .1), Vector3(.5, 6.4, .5), Color.WHITE, 1., "", 15)
				g.quad("shoji", T * Vector3(-w * .13, .4, .1), T * Vector3(w * .13, .4, .1), T * Vector3(w * .13, 4.6, .1), T * Vector3(-w * .13, 4.6, .1), Color.WHITE, Color.WHITE)
				g.box("verm", T * Kit.O(0, 1.5, 1.2), Vector3(w + 2.6, .25, .2), Color.WHITE, 1., "", 63)
				g.box("verm", T * Kit.O(0, -.2, .8), Vector3(w + 2.4, .4, 1.6), Color.WHITE, 1., "", 63)
			hip(g, Kit.O(0, y + 6.2), w, w, 2.7, 3.6, .55, "kawarag", 1.5)
			y += 8.4
		hip(g, Kit.O(0, y - .8), 5., 5., 3.4, .4, .02, "kawarag", .6)
		g.tube("metal", [Vector3(0, y + 1., 0), Vector3(0, y + 12., 0)], .28, 8, lin(GOLD))
		for i in 7:
			g.lathe("metal", Kit.O(0, y + 3.4 + i * .95), [Vector2(1.25 - i * .10, 0), Vector2(1.25 - i * .10, .28), Vector2(.2, .28)], 14, lin(GOLD))
	else:
		g.hexa("stone", [Vector3(-26, -10, 20), Vector3(26, -10, 20), Vector3(26, -10, -20), Vector3(-26, -10, -20), Vector3(-19, 10, 14), Vector3(19, 10, 14), Vector3(19, 10, -14), Vector3(-19, 10, -14)], Color.WHITE)
		var y := 10.
		for i in 4:
			var w := 32. - i * 7.
			var d := 22. - i * 4.4
			for e in 4:
				var a := w if e % 2 == 0 else d
				var b := d if e % 2 == 0 else w
				var T := Kit.O(0, y, 0, e * PI * .5) * Kit.O(0, 0, b * .5)
				g.quad("plaster", T * Vector3(-a * .5, 0, 0), T * Vector3(a * .5, 0, 0), T * Vector3(a * .5, 7., 0), T * Vector3(-a * .5, 7., 0), Color.WHITE, Color.WHITE)
				g.box("timberd", T * Kit.O(0, 0, .1), Vector3(a, 1.6, .2), Color.WHITE, 1., "", 15)
				for q in int(a / 3.4):
					g.box("dark", T * Kit.O((q - (int(a / 3.4) - 1) * .5) * 3.4, 3.2, .06), Vector3(1.1, 1.9, .2), lin(INK), 1., "", 15)
			if i < 3:
				hip(g, Kit.O(0, y + 6.6), w, d, 3., 3., .72, "kawara", 1.2)
			else:
				gable(g, Kit.O(0, y + 7.), w, d, 5., 2.6, "kawara", true, "plaster", 1.6)
			if i == 1:
				for s in [0., PI]:
					gable(g, Kit.O(0, y + 7.2, 0, s) * Kit.O(0, 0, d * .5 + .4, PI * .5), 5.5, 9., 4., 1.2, "kawara", true, "plaster", .8)
			y += 8.6
		for s in [-1., 1.]:
			g.ball("metal", Transform3D(Basis(Vector3.BACK, s * -.5).scaled(Vector3(.5, 1.5, .5)), Vector3(s * 6.4, y + 3.6, 0)), 10, 7, lin(GOLD))
	return g.commit()

# ---- trees
## tree from bent limbs and round clouds of painted leaf cards. kind: 0 cherry, 1 round green, 2 pine in flat layers, 3 bamboo
static func tree(kind: int, seed_: int, hi: bool, leaf_ := "", bark_ := Color.BLACK) -> ArrayMesh:
	var g := Geo.new()
	var r := RandomNumberGenerator.new()
	r.seed = 40 + seed_ * 7 + kind
	var bark := lin([Color("6b4652"), Color("7a5440"), Color("80503c"), Color("6f9a44")][kind])
	var leaf: String = ["leaf_p", "leaf_g", "leaf_d", "leaf_b"][kind] if leaf_ == "" else leaf_
	if bark_ != Color.BLACK:
		bark = lin(bark_)
	var puffs := [] # centre, radius, squash
	if kind == 3:
		for i in 7:
			var a := i * 2.4
			var p := Vector3(cos(a), 0, sin(a)) * (.25 + .10 * i)
			var top := p * 2.4 + Vector3(0, r.randf_range(5.5, 8.), 0)
			g.tube("skin", [p, p.lerp(top, .5) + p * -.2, top], .06, 6, bark)
			puffs.append([top - Vector3(0, .7, 0), .95, 1.2])
			puffs.append([p.lerp(top, .62), .7, .8])
	else:
		var h: float = [3.3, 3.8, 3.6][kind]
		var bend := Vector3(r.randf_range(-.8, .8), 0, r.randf_range(-.5, .5))
		var P := [Vector3(0, -.4, 0), Vector3(0, h * .25, 0) + bend * .4, Vector3(0, h * .62, 0) + bend * .9, Vector3(0, h, 0) + bend * .6]
		for i in 3:
			g.tube("skin", [P[i], P[i].lerp(P[i + 1], .5), P[i + 1]], [.26, .19, .13][i], 9 if hi else 5, bark)
		var n: int = [7, 6, 6][kind]
		for i in n:
			var a := i * 2.4 + r.randf() * .5
			var t := (i + .5) / n
			var from: Vector3 = P[1].lerp(P[3], .25 + .7 * t)
			var R: float = [2.1, 1.7, 1.9 * (1.15 - t)][kind]
			var to := from + Vector3(cos(a) * R, [1.1, .9, .15][kind] * (1. - t * .3) + .3, sin(a) * R)
			g.tube("skin", [from, from.lerp(to, .5) + Vector3(0, .22, 0), to], .07, 6 if hi else 4, bark)
			puffs.append([to + Vector3(0, .25, 0), [1.45, 1.35, 1.15][kind] * r.randf_range(.85, 1.15), [.78, .85, .34][kind]])
		puffs.append([P[3] + Vector3(0, .7, 0), [1.7, 1.75, 1.0][kind], [.8, .9, .4][kind]])
	var mid := Vector3.ZERO
	for p in puffs:
		mid += p[0] / puffs.size()
	var B := g.buf(leaf)
	for p in puffs:
		var c: Vector3 = p[0]
		var R: float = p[1]
		var n := (15 if hi else 6) if kind != 3 else (8 if hi else 4)
		for i in n:
			var y := 1. - 2. * (i + .5) / n
			var a := i * 2.39996 + r.randf()
			var d := Vector3(cos(a) * sqrt(1. - y * y), y, sin(a) * sqrt(1. - y * y))
			var at := c + d * Vector3(R, R * p[2], R) * .62
			var nn := (d * Vector3(1, 1.3, 1) + (at - mid).normalized() * .6 + Vector3(0, .25, 0)).normalized()
			var s := R * (.80 if hi else 1.05) * r.randf_range(.85, 1.15)
			var x := d.cross(Vector3(r.randf() - .5, 1, r.randf() - .5)).normalized().rotated(d, r.randf() * TAU)
			var z := x.cross(d).normalized().lerp(Vector3(r.randf() - .5, r.randf() - .5, r.randf() - .5), .35).normalized()
			var k := clampf(.86 + .16 * y + .10 * (at.y - mid.y) + r.randf_range(-.06, .06), .62, 1.2)
			var i0 := B.v.size()
			for q in [[-1., -1., 0., 1.], [1., -1., 1., 1.], [1., 1., 1., 0.], [-1., 1., 0., 0.]]:
				g.vert(B, at + (x * q[0] + z * q[1]) * s, nn, x, Color(k, k, k, clampf(.25 + .10 * at.y, 0., .9)), Vector2(q[2], q[3]))
			B.ix.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
	return g.commit()

static func library(L: Dictionary) -> void:
	for v in 8:
		L["block%d" % v] = [block(v, true), block(v, false)]
	for v in 2:
		L["spire%d" % v] = [tower(v)]
	for q in 3:
		L["sakura%d" % q] = [tree(0, q, true), tree(0, q, false)]
	for q in 2:
		L["keyaki%d" % q] = [tree(1, q, true), tree(1, q, false)]
		L["matsu%d" % q] = [tree(2, q, true), tree(2, q, false)]
	L["take"] = [tree(3, 0, true), tree(3, 0, false)]
	var W := {pole = pole, lamp = lamp}
	for k: String in W:
		var g := Geo.new()
		W[k].call(g)
		L[k] = [g.commit()]
	var g := Geo.new()
	toro(g, Kit.O(), 1.15)
	L["toro"] = [g.commit()]

# ---- placed per section with own dice: the route itself never changes
static func dress(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var r := RandomNumberGenerator.new()
	r.seed = hash([q.sd, 77])
	if q.kind in ["roof", "street"] and q.s1 - q.s0 > 34:
		var s := lerpf(q.s0, q.s1, r.randf_range(.42, .58))
		var hw := q.hw(s)
		var k := r.randf()
		if k < .40:
			torii(c.o, c.at(s, 0.), hw * 2. + .5, 9.5)
			q.over.append([s - .8, s + .8, 8.2])
		elif k < .72:
			bridge(c.o, c.at(s, 0.), hw * 2. + 1.2, 7.)
			q.over.append([s - 1.8, s + 1.8, 6.4])
	if q.kind == "street":
		# poles down one side, wires sagging between them
		var e := 1. if q.sd % 2 else -1.
		var P := []
		var u := 5.
		while u < q.s1 - q.s0:
			P.append(q.s0 + u)
			c.inst("pole", c.at(q.s0 + u, e * (q.hw(q.s0 + u) + 1.05), 0., 0.))
			u += 21.
		for i in P.size() - 1:
			for o in [[-.5, 8.55], [.0, 8.55], [.5, 8.55], [.25, 7.7]]:
				var W := []
				for j in 9:
					var t := j / 8.
					var ss := lerpf(P[i], P[i + 1], t)
					W.append(c.at(ss, e * (q.hw(ss) + 1.05 + o[0]), o[1] - 3. * t * (1. - t)).origin)
				c.o.tube("dark", W, .025, 4, lin(INK))

## bath duck; the big golden one wears a crown
static func duck(gold: bool, far := false) -> ArrayMesh:
	var g := Geo.new()
	var c := lin(Color("ffd21f") if not gold else Color("ffb300"))
	var e := func(m: String, p: Vector3, r: Vector3, col: Color, x := 0.) -> void: g.ball(m, Transform3D(Basis(Vector3.RIGHT, x).scaled_local(r), p), (8 if far else 14) if r.z > .13 else (5 if far else 8), (5 if far else 9) if r.z > .13 else (3 if far else 5), col)
	e.call("vinyl", Vector3(0, .16, .02), Vector3(.215, .165, .27), c)
	e.call("vinyl", Vector3(0, .24, .235), Vector3(.10, .075, .13), c, -.7)
	e.call("vinyl", Vector3(0, .415, -.115), Vector3(.160, .150, .155), c)
	e.call("vinyl", Vector3(0, .385, -.275), Vector3(.080, .028, .075), lin(Color("ff7a1c")))
	e.call("vinyl", Vector3(0, .362, -.262), Vector3(.062, .022, .060), lin(Color("e85d12")))
	for s in ([] if far else [-1., 1.]):
		e.call("vinyl", Vector3(s * .205, .20, .06), Vector3(.040, .085, .135), c, -.25)
		e.call("wetblack", Vector3(s * .085, .455, -.232), Vector3(.026, .036, .022), lin(INK))
		e.call("ceramic", Vector3(s * .080, .470, -.250), Vector3(.010, .012, .008), Color.WHITE)
	if gold:
		g.lathe("metal", Kit.O(0, .54, -.10), [Vector2(.085, 0), Vector2(.10, .06), Vector2(.09, .06), Vector2(.075, 0)], 10, lin(Color("fff0a0")))
		for i in 5:
			var a := i * TAU / 5.
			g.ball("glow", Transform3D(Basis().scaled(Vector3(.022, .05, .022)), Vector3(cos(a) * .095, .62, -.10 + sin(a) * .095)), 8, 6, lin(Color("fff0a0")))
	var m := g.commit()
	for i in m.get_surface_count():
		if m.surface_get_material(i) == Mats.of("vinyl") and not far:
			m.surface_set_material(i, RiderModel.material("vinyl"))
	return m
