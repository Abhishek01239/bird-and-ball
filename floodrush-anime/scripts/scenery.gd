class_name Scenery
## Painted trees, plants and buildings of the wild places, and what is set up along each route.
## Everything here rolls its own dice (seeded by the section), so the obstacles never move. Nothing placed here can be hit: it stands clear of the way or high above it.
const V := Vector3.ZERO
const FLAGS := [Color("e8452f"), Color("fff4dc"), Color("2f7fd0"), Color("f7b733"), Color("3aa06a")]
## what stands on the banks of each place: [keys, how many per 100 m, nearest and farthest distance from the bank]
const ON := {
	2: [["m_minka", "m_shrine", "m_minka", "m_banner"], 3.2, 7., 17.], 4: [["m_minka", "m_shrine", "toro", "m_banner"], 3., 7., 17.], 5: [["m_gate", "m_banner", "m_shrine", "m_banner"], 2.8, 5., 15.],
	7: [["m_shroom", "m_shroom1"], 6., 4., 20.], 8: [["m_ruin2", "m_gate", "toro", "m_gate"], 3., 5., 15.], 9: [["m_shrine", "m_minka", "m_banner", "toro"], 2.6, 7., 16.],
	10: [["m_minka", "m_banner", "m_shrine", "m_minka"], 3., 11., 20.], 11: [["m_tent", "m_gate", "m_banner", "m_ruin1"], 4., 5., 15.]}

static func rng(q: WorldGen.Sec, k: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([q.sd, q.zone, k])
	return r

# ---------------------------------------------------------------- growing things
static func card(B: Geo.Buf, g: Geo, at: Vector3, x: Vector3, up: Vector3, n: Vector3, k: float, w0: float, w1: float) -> void:
	var i0 := B.v.size()
	for q in [[-1., 0., 0., 1., w0], [1., 0., 1., 1., w0], [1., 1., 1., 0., w1], [-1., 1., 0., 0., w1]]:
		g.vert(B, at + x * q[0] + up * q[1], n, x.normalized(), Color(k, k, k, q[4]), Vector2(q[2], q[3]))
	B.ix.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])

## tall cedar: skirts of hanging boughs, each a jagged cone
static func cedar(sd: int, hi: bool, leaf: String, H := 12., fat := 1.) -> ArrayMesh:
	var g := Geo.new()
	var r := RandomNumberGenerator.new()
	r.seed = 90 + sd
	var bend := Vector3(r.randf_range(-.3, .3), 0, r.randf_range(-.3, .3))
	g.tube("skin", [Vector3(0, -.8, 0), Vector3(0, H * .3, 0) + bend * .5, Vector3(0, H * .8, 0) + bend], .24 * H / 12. + .02, 7 if hi else 4, Japan.lin(Color("7a4a3a")))
	var B := g.buf(leaf)
	var n := 8 if hi else 5
	var m := 9 if hi else 6
	for i in n:
		var t := i / float(n - 1)
		var y0 := lerpf(H * .36, H * 1.03, pow(t, .92))
		var R := (lerpf(2.75, .55, pow(t, .85))) * fat * H / 12. * r.randf_range(.92, 1.08)
		var h := lerpf(3.6, 2.3, t) * H / 12. * (1. if hi else 1.35)
		var a0 := r.randf() * TAU
		var top := Vector3(0, y0, 0) + bend * (y0 / H)
		var k := .80 + .34 * t
		var P := []
		for j in m:
			P.append([a0 + (j + r.randf_range(-.16, .16)) * TAU / m, R * r.randf_range(.84, 1.14), h * r.randf_range(.86, 1.12)])
		for j in m:
			var i0 := B.v.size()
			for q in [[P[j], 0., 0.], [P[(j + 1) % m], 1., 0.], [P[(j + 1) % m], 1., 1.], [P[j], 0., 1.]]:
				var a: float = q[0][0]
				var d := Vector3(cos(a), 0, sin(a))
				var low: bool = q[2] > .5
				var p: Vector3 = top + (d * (q[0][1] as float) - Vector3(0, q[0][2], 0) if low else d * .06 * R)
				g.vert(B, p, (d + Vector3(0, .75 if low else 1.7, 0)).normalized(), Vector3(-d.z, 0, d.x), Color(k, k, k, clampf(p.y / H * (.8 if low else .3), 0., .8)), Vector2(q[1] if j % 2 else 1. - q[1], q[2] * .97 + .02))
			B.ix.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
	return g.commit()

## leaning palm with arched fronds
static func palm(sd: int, hi: bool, leaf := "leaf_palm", H := 7.) -> ArrayMesh:
	var g := Geo.new()
	var r := RandomNumberGenerator.new()
	r.seed = 60 + sd
	var lean := Vector3(r.randf_range(.8, 1.9), 0, r.randf_range(-.7, .7)) * (1. if sd % 2 else -1.)
	var P := []
	for i in 7:
		var t := i / 6.
		P.append(Vector3(0, -.6 + (H + .6) * t, 0) + lean * t * t)
	g.tube("skin", P, .17, 8 if hi else 5, Japan.lin(Color("a57a52")))
	if hi:
		for i in 9:
			var t := (i + 1.) / 10.
			g.tube("skin", [Vector3(0, -.6 + (H + .6) * t - .05, 0) + lean * t * t, Vector3(0, -.6 + (H + .6) * t + .05, 0) + lean * t * t], .195, 8, Japan.lin(Color("7f5a3e")))
	var top: Vector3 = P[-1]
	var B := g.buf(leaf)
	var n := 13 if hi else 8
	var m := 5 if hi else 3
	for i in n:
		var a := i * 2.399 + r.randf() * .3
		var d := Vector3(cos(a), 0, sin(a))
		var x := Vector3(-d.z, 0, d.x)
		var up := lerpf(1.15, -.05, float(i) / n)
		var L := H * r.randf_range(.40, .50)
		var k := lerpf(1.15, .78, float(i) / n)
		var i0 := B.v.size()
		for j in m + 1:
			var t := j / float(m)
			var c := top + d * L * t * (1. - .16 * t) + Vector3(0, L * (up * t * .8 - 1.02 * t * t), 0)
			var nn := (Vector3.UP * .9 + d * (t - .2)).normalized()
			for e in [-1., 0., 1.]:
				g.vert(B, c + x * e * L * .24 - Vector3(0, absf(e) * L * .10, 0), (nn + x * e * .5).normalized(), x, Color(k, k, k, .25 + .6 * t), Vector2(.01 + .97 * t, .5 + .49 * e))
		for j in m:
			for e in 2:
				var q := i0 + j * 3 + e
				B.ix.append_array([q, q + 1, q + 3, q + 1, q + 4, q + 3])
	if hi:
		for i in 5:
			var a := i * 1.26
			g.ball("skin", Transform3D(Basis().scaled(Vector3.ONE * .17), top + Vector3(cos(a) * .24, -.16, sin(a) * .24)), 8, 6, Japan.lin(Color("8a5a34")))
	return g.commit()

## bare branching tree; with `leaf` a few clusters still hang on it
static func bare(sd: int, hi: bool, col: Color, leaf := "", H := 6.) -> ArrayMesh:
	var g := Geo.new()
	var r := RandomNumberGenerator.new()
	r.seed = 20 + sd
	var tips := []
	var stack := [[Vector3(0, -.5, 0), Vector3(r.randf_range(-.2, .2), 1, r.randf_range(-.2, .2)).normalized(), H * .40, H * .034, 0]]
	while not stack.is_empty():
		var q: Array = stack.pop_back()
		var side := Vector3(r.randf() - .5, r.randf() * .3, r.randf() - .5).normalized()
		var mid: Vector3 = q[0] + q[1] * q[2] * .5 + side * q[2] * .10
		var end: Vector3 = q[0] + q[1] * q[2] + side * q[2] * .06
		g.tube("skin", [q[0], mid, end], q[3], (7 if q[4] == 0 else 5) if hi else 3, Japan.lin(col))
		if q[4] == (3 if hi else 2):
			tips.append(end)
			continue
		var n := 3 if q[4] == 0 else 2
		var a0 := r.randf() * TAU
		for i in n:
			var a := a0 + i * TAU / n + r.randf_range(-.4, .4)
			var d := ((q[1] as Vector3) * .75 + Vector3(cos(a), r.randf_range(.0, .35), sin(a)) * .8).normalized()
			stack.append([end - (q[1] as Vector3) * q[2] * .05, d, q[2] * r.randf_range(.62, .80), q[3] * .60, q[4] + 1])
	if leaf != "":
		var B := g.buf(leaf)
		for p: Vector3 in tips:
			for k in 2 if hi else 1:
				var d := (p.normalized() + Vector3(r.randf() - .5, r.randf() - .3, r.randf() - .5)).normalized()
				var x := d.cross(Vector3.UP).normalized() * H * .10 * (1. if hi else 1.5)
				var u := x.normalized().cross(d) * H * .20 * (1. if hi else 1.5)
				card(B, g, p - u * .5, x, u, d, r.randf_range(.8, 1.15), .5, .7)
	return g.commit()

## glowing umbrella tree of the alien reach: cap, gills of light, hanging strings
static func shroom(sd: int, hi: bool, H := 6.) -> ArrayMesh:
	var g := Geo.new()
	var r := RandomNumberGenerator.new()
	r.seed = 70 + sd
	var cap: Color = [Color("5ce0e2"), Color("e07af0"), Color("7f8cff")][sd % 3]
	for i in 3 if hi else 2:
		var h: float = H * [1., .62, .42][i] * r.randf_range(.9, 1.1)
		var R: float = h * r.randf_range(.36, .46)
		var a := i * 2.3 + r.randf()
		var o: Vector3 = Vector3(cos(a), 0, sin(a)) * (.0 if i == 0 else R * 1.1 + .7)
		var b: Vector3 = o + Vector3(r.randf_range(-.6, .6), h, r.randf_range(-.6, .6))
		g.tube("skin", [o - Vector3(0, .5, 0), o.lerp(b, .5) + Vector3(.25, 0, .1), b], h * .040, 8 if hi else 5, Japan.lin(Color("b79cf0")))
		var seg := 18 if hi else 9
		g.lathe("skin", Transform3D(Basis(Vector3.RIGHT, r.randf_range(-.12, .12)), b), [Vector2(R, -.30 * R), Vector2(R * .97, -.14 * R), Vector2(R * .72, .16 * R), Vector2(R * .36, .32 * R), Vector2(0, .37 * R)], seg, Japan.lin(cap.darkened(.34)), Japan.lin(cap))
		g.lathe("glow", Kit.O(b.x, b.y, b.z), [Vector2(h * .04, -.04 * R), Vector2(R * .6, -.10 * R), Vector2(R * .97, -.30 * R)], seg, Japan.lin(cap, .75), Japan.lin(cap, .40))
		for j in (9 if hi else 0):
			var q := j * TAU / 9.
			var p: Vector3 = b + Vector3(cos(q) * R * .86, -.24 * R, sin(q) * R * .86)
			var l: float = R * r.randf_range(.35, .95)
			g.tube("skin", [p, p - Vector3(0, l, 0)], .018, 3, Japan.lin(cap))
			g.ball("glow", Transform3D(Basis().scaled(Vector3(.06, .09, .06)), p - Vector3(0, l, 0)), 6, 4, Japan.lin(Color("fff6c9"), .9))
	return g.commit()

## small plants: 0 grass, 1 fern, 2 round bush, 3 hydrangea, 4 meadow flowers
static func plant(kind: int, hi: bool, leaf: String, bloom := "", sd := 0) -> ArrayMesh:
	var g := Geo.new()
	var r := RandomNumberGenerator.new()
	r.seed = 10 + kind * 5 + sd
	if kind in [0, 4]:
		for i in 3 if hi else 2:
			var a := i * 1.05 + r.randf() * .4
			var x := Vector3(cos(a), 0, sin(a)) * .42
			card(g.buf(leaf), g, Vector3(-x.z, -.05, x.x) * r.randf_range(-.3, .3), x, Vector3(0, r.randf_range(.55, .75), 0), Vector3(0, 1, 0), 1., 0., .5)
	if kind == 1:
		for i in 7 if hi else 4:
			var a := i * 2.399
			var d := Vector3(cos(a), 0, sin(a))
			var x := Vector3(-d.z, 0, d.x)
			var L := r.randf_range(.6, .85)
			var B := g.buf(leaf)
			var i0 := B.v.size()
			for j in 4:
				var t := j / 3.
				for e in [-1., 1.]:
					g.vert(B, d * L * t + Vector3(0, L * (1.1 * t - .95 * t * t), 0) + x * e * .17, (Vector3.UP + d * t * .5).normalized(), x, Color(.8 + .3 * t, .8 + .3 * t, .8 + .3 * t, .5 * t), Vector2(.02 + .95 * t, .5 + .48 * e))
			for j in 3:
				var q := i0 + j * 2
				B.ix.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	if kind in [2, 3]:
		for i in (16 if hi else 7):
			var y := 1. - 1.1 * (i + .5) / (16. if hi else 7.)
			var a := i * 2.399
			var d := Vector3(cos(a) * sqrt(1. - y * y), y, sin(a) * sqrt(1. - y * y))
			var s := .34 if hi else .46
			var x := d.cross(Vector3(r.randf() - .5, 1, r.randf() - .5)).normalized()
			card(g.buf(leaf), g, d * Vector3(.52, .46, .52) + Vector3(0, .12, 0) - x.cross(d) * s, x * s, x.cross(d) * s * 2., (d + Vector3(0, .5, 0)).normalized(), .82 + .28 * y, .2, .3)
	if kind >= 3:
		for i in (9 if hi else 4):
			var a := i * 2.399 + sd
			var p := Vector3(cos(a), 0, sin(a)) * (.16 + .13 * (i % 4)) + Vector3(0, r.randf_range(.42, .72), 0)
			var s := r.randf_range(.10, .16)
			if kind == 3:
				var y := .95 - .75 * i / 9.
				var d := Vector3(cos(a) * sqrt(1. - y * y), y, sin(a) * sqrt(1. - y * y))
				p = d * .60 + Vector3(0, .10, 0)
				s = .19
			for e in 2:
				var b := a + e * 1.57
				card(g.buf(bloom), g, p - Vector3(0, s, 0), Vector3(cos(b), 0, sin(b)) * s, Vector3(0, s * 2., 0), Vector3(0, 1, 0), 1.05, .4, .4)
	return g.commit()

# ---------------------------------------------------------------- built things
static func flag(g: Geo, T: Transform3D, w: float, h: float, c: Color) -> void:
	Japan.sheet(g, "fabric", T, 3, 5, func(u: float, v: float) -> Vector3: return Vector3((u) * w, -v * h, sin(u * 3. + v * 5.) * w * .16 * u), Japan.lin(c))
	Japan.sheet(g, "fabric", T, 3, 5, func(u: float, v: float) -> Vector3: return Vector3((u) * w, -v * h, sin(u * 3. + v * 5.) * w * .16 * u - .01), Japan.lin(c), true)

## upright shrine banner
static func banner(g: Geo, v: int) -> void:
	g.tube("timber", [Vector3(0, -2.5, 0), Vector3(0, 6.2, 0)], .07, 6, Color.WHITE)
	g.tube("timber", [Vector3(-.12, 5.9, 0), Vector3(1.05, 5.9, 0)], .04, 5, Color.WHITE)
	flag(g, Kit.O(.08, 5.85, 0), .92, 4.3, FLAGS[v % 5])
	Japan.word(g, Kit.O(.55, 4.6, .20), .66, .66, [13, 15, 10, 14][v % 4])
	g.ball("metal", Transform3D(Basis().scaled(Vector3.ONE * .13), Vector3(0, 6.3, 0)), 8, 6, Japan.lin(Japan.GOLD))

## farmhouse under a steep thatched roof, lit from inside
static func minka(hi: bool, v := 0) -> ArrayMesh:
	var g := Geo.new()
	var r := RandomNumberGenerator.new()
	r.seed = 3 + v
	var w := 8.6 if v == 0 else 6.4
	var d := 5.6
	g.box("stone", Kit.O(0, -6.), Vector3(w + 1.4, 6.3, d + 1.6), Color.WHITE, .6)
	for e in 4:
		var a := w if e % 2 == 0 else d
		var b := d if e % 2 == 0 else w
		Japan.storey(g, Kit.O(0, .3, 0, e * PI * .5) * Kit.O(0, 0, b * .5), a, 2.9, "town", hi and e != 2, r)
	# boards of the porch
	g.box("planks", Kit.O(0, .22, d * .5 + .5), Vector3(w + .4, .16, 1.0), Color.WHITE, .8, "", 63)
	Japan.gable(g, Kit.O(0, 3.15), w, d, 4.1, 1.15, "thatch", hi, "plaster", .75)
	for i in (5 if hi else 3):
		var x := lerpf(-w * .45, w * .45, i / (4. if hi else 2.))
		for s in [-1., 1.]:
			g.box("timber", Transform3D(Basis(Vector3.RIGHT, s * .72), Vector3(x, 7.25, s * .12)), Vector3(.14, .95, .14), Color.WHITE, 1., "", 63)
	if hi:
		for e in [-1., 1.]:
			Japan.lantern(g, Kit.O(e * w * .34, 3.0, d * .5 + 1.), .24, e > 0.)
	return g.commit()

## wayside shrine: stone base, steps, red posts, curved roof
static func shrine(hi: bool) -> ArrayMesh:
	var g := Geo.new()
	g.box("stone", Kit.O(0, -6.), Vector3(5.2, 6.9, 4.8), Color.WHITE, .6)
	for i in 3:
		g.box("stone", Kit.O(0, -.6 + i * .30, 2.9 - i * .30), Vector3(2.2, .6, .4), Color(.95, .95, 1.), .8)
	g.box("plaster", Kit.O(0, .9, -.4), Vector3(2.6, 2.3, 2.2), Color.WHITE, .8)
	g.quad("shoji", Vector3(-.85, 1.05, .72), Vector3(.85, 1.05, .72), Vector3(.85, 2.85, .72), Vector3(-.85, 2.85, .72), Color.WHITE, Color.WHITE)
	for x in [-1.75, 1.75]:
		for z in [-1.7, 1.5]:
			g.tube("verm", [Vector3(x, .9, z), Vector3(x, 3.35, z)], .13, 8 if hi else 5, Color.WHITE)
	for z in [-1.7, 1.5]:
		g.box("verm", Kit.O(0, 3.05, z), Vector3(4.3, .24, .20), Color.WHITE, 1., "", 63)
	Japan.hip(g, Kit.O(0, 3.3, -.1), 3.7, 3.4, 1.9, .95, .10, "kawarag", .55, hi)
	g.ball("metal", Transform3D(Basis().scaled(Vector3(.2, .32, .2)), Vector3(0, 5.35, -.1)), 8, 6, Japan.lin(Japan.GOLD))
	for x in [-1., 1.]:
		Japan.lantern(g, Kit.O(x, 3.0, 1.62), .22, true, hi)
	if hi:
		g.tube("fabric", [Vector3(-1.7, 2.9, 1.72), Vector3(0, 2.62, 1.78), Vector3(1.7, 2.9, 1.72)], .09, 7, Japan.lin(Color("e8cf92")))
		for x in [-.8, 0., .8]:
			g.box("fabric", Kit.O(x, 2.2, 1.80), Vector3(.18, .42, .02), Color.WHITE, 1., "", 63)
	return g.commit()

## what is left of an old wall and stair
static func ruin(hi: bool, m := "stone", c := Color.WHITE) -> ArrayMesh:
	var g := Geo.new()
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for i in 9:
		var h := 5.4 * (.35 + .65 * absf(sin(i * 1.3 + .6)))
		g.box(m, Kit.O(-4.4 + i * 1.1, -4., 0), Vector3(1.12, h + 4., 1.3), c * r.randf_range(.88, 1.05), .6)
		g.box(m, Kit.O(-4.4 + i * 1.1, h, 0), Vector3(1.3, .26, 1.6), c * .9, .8)
	g.box(m, Kit.O(-4.4, -4., 2.6), Vector3(1.4, 7.2, 1.4), c, .6)
	for i in 4 if hi else 0:
		g.box(m, Kit.O(1.5, -.5, 1.0 + i * .55), Vector3(2.6, 1.7 - i * .38, .56), c, .7)
	return g.commit()

## market awning with rugs and lanterns
static func tent(hi: bool) -> ArrayMesh:
	var g := Geo.new()
	for x in [-2.2, 2.2]:
		for z in [-1.8, 1.8]:
			g.tube("timber", [Vector3(x, -3., z), Vector3(x, 2.7 if z > 0. else 3.4, z)], .07, 6, Color.WHITE)
	for i in 7:
		var x := -2.4 + i * .686
		g.hexa("fabric", [Vector3(x, 2.6, 2.3), Vector3(x + .686, 2.6, 2.3), Vector3(x + .686, 3.5, -2.), Vector3(x, 3.5, -2.), Vector3(x, 2.66, 2.3), Vector3(x + .686, 2.66, 2.3), Vector3(x + .686, 3.56, -2.), Vector3(x, 3.56, -2.)], Japan.lin(Color("e8452f") if i % 2 else Color("fff1d6")), .95, "", 63)
		g.box("fabric", Kit.O(x + .343, 2.2, 2.3), Vector3(.62, .42, .03), Japan.lin(Color("e8452f") if i % 2 else Color("fff1d6")), .9, "", 63)
	g.box("planks", Kit.O(0, -2., .6), Vector3(3.6, 2.9, 1.1), Color.WHITE, .7)
	for i in 5 if hi else 0:
		g.lathe("ceramic", Kit.O(-1.4 + i * .7, .9, .6), [Vector2(.12, 0), Vector2(.22, .2), Vector2(.10, .42), Vector2(.14, .5)], 9, Japan.lin(FLAGS[i]))
	for x in [-1.6, 0., 1.6]:
		Japan.lantern(g, Kit.O(x, 2.55, 2.0), .2, true, hi)
	return g.commit()

## island hanging in the air, with a wood on top
static func isle(sd: int, hi: bool) -> ArrayMesh:
	var g := Geo.new()
	var f := FastNoiseLite.new()
	f.seed = sd
	f.frequency = .22
	var B := g.buf("xrockm")
	var nu := 22 if hi else 12
	var nv := 9 if hi else 5
	var P := []
	for j in nv + 1:
		var t := j / float(nv)
		var row := []
		for i in nu + 1:
			var a := TAU * (i % nu) / nu
			var d := Vector3(cos(a), 0, sin(a))
			var R := 7. * pow(1. - t, .62) * (1. + .35 * f.get_noise_3dv(d * 4. + Vector3(0, t * 7., 0)))
			row.append(d * maxf(R, .05) - Vector3(0, t * 11. + 1.2 * f.get_noise_2d(a * 9., t * 6.) * t, 0))
		P.append(row)
	for j in nv + 1:
		for i in nu + 1:
			var tx: Vector3 = P[j][(i + 1) % nu] - P[j][posmod(i - 1, nu)]
			var ty: Vector3 = P[mini(j + 1, nv)][i] - P[maxi(j - 1, 0)][i]
			g.vert(B, P[j][i], ty.cross(tx).normalized() * -1., tx.normalized(), Color.WHITE, Vector2(i * 42. / nu, j * 11. / nv))
	for j in nv:
		for i in nu:
			var q := j * (nu + 1) + i
			B.ix.append_array([q, q + 1, q + nu + 1, q + 1, q + nu + 2, q + nu + 1])
	var C := g.buf("xsoil")
	g.vert(C, Vector3(0, 1.3, 0), Vector3.UP, Vector3.RIGHT, Color.WHITE, Vector2.ZERO)
	for i in nu + 1:
		var p: Vector3 = P[0][i]
		g.vert(C, p * 1.03, (Vector3.UP * 2. + p.normalized()).normalized(), Vector3.RIGHT, Color.WHITE, Vector2(p.x, p.z))
	for i in nu:
		C.ix.append_array([0, i + 2, i + 1])
	return g.commit()

## fishing boat with a lantern on its bow
static func boat(hi: bool) -> ArrayMesh:
	var g := Geo.new()
	var n := 8 if hi else 4
	for s in [-1., 1.]:
		for i in n:
			var f := func(t: float, y: float) -> Vector3:
				var u := t * 2. - 1.
				return Vector3(s * (1. - pow(absf(u), 2.6)) * (.55 + .35 * y), -.35 + y * .85 + pow(absf(u), 3.) * .7, u * 3.4)
			var a := i / float(n)
			var b := (i + 1.) / n
			var c := Japan.lin(Color("f4e8d0"))
			for q in [[0., .6, "planks", Color.WHITE], [.6, 1., "paint", c]]:
				var p := [f.call(a, q[0]), f.call(b, q[0]), f.call(b, q[1]), f.call(a, q[1])]
				if s > 0.:
					p = [p[1], p[0], p[3], p[2]]
				g.quad(q[2], p[0], p[1], p[2], p[3], q[3] * .85, q[3])
				g.quad("timberd", p[1], p[0], p[3], p[2], Color(.7, .7, .7), Color.WHITE)
	g.box("planks", Kit.O(0, .10, 0), Vector3(1.4, .06, 5.), Color.WHITE, .7)
	g.box("planks", Kit.O(0, .45, 1.2), Vector3(1.5, .08, .5), Color.WHITE, .7, "", 63)
	g.tube("timber", [Vector3(0, .3, -2.6), Vector3(0, 2.1, -2.9)], .05, 6, Color.WHITE)
	Japan.lantern(g, Kit.O(0, 2.1, -3.0), .26, true, hi)
	g.tube("timber", [Vector3(0, .2, .6), Vector3(0, 4.2, .6)], .06, 6, Color.WHITE)
	flag(g, Kit.O(.05, 4.1, .6), 1.3, .8, Color("e8452f"))
	return g.commit()

## hut on stilts over the shallows
static func stilt(hi: bool) -> ArrayMesh:
	var g := Geo.new()
	var r := RandomNumberGenerator.new()
	r.seed = 8
	for x in [-2.6, 0., 2.6]:
		for z in [-2.1, 2.1]:
			g.tube("timberd", [Vector3(x, -4., z), Vector3(x, 2., z)], .14, 6, Color.WHITE)
	g.box("planks", Kit.O(0, 1.9, .3), Vector3(6.6, .2, 5.8), Color.WHITE, .8, "", 63)
	for e in 4:
		var a := 5. if e % 2 == 0 else 3.8
		var b := 3.8 if e % 2 == 0 else 5.
		Japan.storey(g, Kit.O(0, 2.1, -.3, e * PI * .5) * Kit.O(0, 0, b * .5), a, 2.4, "town", hi, r)
	Japan.gable(g, Kit.O(0, 4.45, -.3), 5., 3.8, 2., .9, "thatch", hi, "plaster", .6)
	for i in 4:
		Japan.lantern(g, Kit.O(-2.4 + i * 1.6, 4.1, 2.5), .2, i % 2 == 0, hi)
	return g.commit()

static func library(L: Dictionary) -> void:
	var two := func(k: String, F: Callable) -> void: L[k] = [F.call(true), F.call(false)]
	for v in 3:
		two.call("t_sugi%d" % v, func(hi: bool) -> ArrayMesh: return cedar(v, hi, "leaf_f2" if v == 2 else "leaf_f", [13., 10.5, 7.][v], [1.2, 1.3, 1.4][v]))
		two.call("t_yuki%d" % v, func(hi: bool) -> ArrayMesh: return cedar(v, hi, "leaf_fs", [13., 10.5, 7.][v], [1.2, 1.3, 1.4][v]))
	two.call("t_momiji0", func(hi: bool) -> ArrayMesh: return Japan.tree(1, 3, hi, "leaf_r"))
	two.call("t_momiji1", func(hi: bool) -> ArrayMesh: return Japan.tree(0, 4, hi, "leaf_o"))
	two.call("t_acacia", func(hi: bool) -> ArrayMesh: return Japan.tree(2, 5, hi, "leaf_olive", Color("8a6246")))
	for v in 2:
		two.call("t_palm%d" % v, func(hi: bool) -> ArrayMesh: return palm(v, hi, "leaf_palm", 7. + v))
		two.call("t_date%d" % v, func(hi: bool) -> ArrayMesh: return palm(v + 4, hi, "leaf_date", 6. - v))
		two.call("t_burn%d" % v, func(hi: bool) -> ArrayMesh: return bare(v, hi, Color("3a2a30"), "leaf_e", 6.5 - v))
		two.call("m_shroom" + ("1" if v else ""), func(hi: bool) -> ArrayMesh: return shroom(v, hi, 6.5 - v * 2.5))
		two.call("m_minka" + ("1" if v else ""), func(hi: bool) -> ArrayMesh: return minka(hi, v))
		two.call("m_isle%d" % v, func(hi: bool) -> ArrayMesh: return isle(v + 2, hi))
	two.call("t_bare", func(hi: bool) -> ArrayMesh: return bare(5, hi, Color("8a6a5c"), "", 5.5))
	two.call("t_lum0", func(hi: bool) -> ArrayMesh: return Japan.tree(1, 6, hi, "leaf_x", Color("8f7ad8")))
	two.call("t_lum1", func(hi: bool) -> ArrayMesh: return Japan.tree(0, 7, hi, "leaf_xm", Color("8f7ad8")))
	for q in [["u_grass", 0, "leaf_tuft", ""], ["u_fern", 1, "leaf_fern", ""], ["u_bush", 2, "leaf_g", ""], ["u_hydra", 3, "leaf_d", "leaf_hy"], ["u_hydra1", 3, "leaf_d", "leaf_hv"], ["u_flow", 4, "leaf_tuft", "leaf_w"], ["u_flow1", 4, "leaf_tuft", "leaf_y"], ["u_flow2", 4, "leaf_tuft", "leaf_p"], ["u_hib", 3, "leaf_g", "leaf_hib"],
			["u_dry", 0, "leaf_dry", ""], ["u_scrub", 2, "leaf_olive", ""], ["u_xtuft", 0, "leaf_xt", ""], ["u_xfern", 1, "leaf_xf", ""], ["u_xflow", 4, "leaf_xt", "leaf_xm"], ["u_ash", 0, "leaf_ash", ""]]:
		two.call(q[0], func(hi: bool) -> ArrayMesh: return plant(q[1], hi, q[2], q[3]))
	two.call("u_yuki", func(hi: bool) -> ArrayMesh: return cedar(6, hi, "leaf_fs", 2.4, 1.3))
	two.call("m_shrine", shrine)
	two.call("m_ruin", ruin)
	two.call("m_ruin1", func(hi: bool) -> ArrayMesh: return ruin(hi, "sand", Color(1.05, .92, .80)))
	two.call("m_ruin2", func(hi: bool) -> ArrayMesh: return ruin(hi, "basalt"))
	two.call("m_tent", tent)
	two.call("m_boat", boat)
	two.call("m_stilt", stilt)
	for v in 4:
		var g := Geo.new()
		banner(g, v)
		L["m_banner" if v == 0 else "m_banner%d" % v] = [g.commit()]
	two.call("m_gate", func(hi: bool) -> ArrayMesh:
		var g := Geo.new()
		Japan.torii(g, Kit.O(), 4.2, 4.6, hi)
		return g.commit())

# ---------------------------------------------------------------- set up along the route
## rope over the whole way; returns points along it
static func rope(c: WorldGen.Ctx, s0: float, s1: float, h: float, sag: float, out := 1.2) -> Array:
	var P := []
	for i in 21:
		var u := i / 20. * 2. - 1.
		var s := lerpf(s0, s1, i / 20.)
		P.append(c.at(s, u * (c.sec.hw(s) + out), h - sag * (1. - u * u)).origin)
	c.o.tube("dark", P, .035, 4, Japan.lin(Japan.INK))
	for e in [[s0, -1.], [s1, 1.]]:
		var x: float = e[1] * (c.sec.hw(e[0]) + out)
		c.o.tube("timber", [c.at(e[0], x, -3.).origin, c.at(e[0], x, h + .5).origin], .13, 7, Color.WHITE)
		c.o.ball("metal", Transform3D(Basis().scaled(Vector3.ONE * .2), c.at(e[0], x, h + .6).origin), 8, 6, Japan.lin(Japan.GOLD))
	return P

static func lanterns(c: WorldGen.Ctx, s: float, h: float) -> void:
	var P := rope(c, s - 1.5, s + 1.5, h, 1.0)
	for i in range(2, 19, 2):
		Japan.lantern(c.o, Transform3D(c.at(s, 0.).basis, P[i]), .34, i % 4 == 0, c.lod > 0)
	c.sec.over.append([s - 1.8, s + 1.8, h - 2.4])

static func pennants(c: WorldGen.Ctx, s: float, h: float) -> void:
	var P := rope(c, s - 3., s + 3., h, .9)
	for i in range(1, 20):
		c.o.box("fabric", Transform3D(c.at(s, 0., 0., .3 * sin(i * 2.)).basis * Basis(Vector3.RIGHT, .25 * sin(i * 1.7)), P[i] - Vector3(0, .75, 0)), Vector3(.62, .72, .02), Japan.lin(FLAGS[i % 5]), .95, "", 63)
	c.sec.over.append([s - 3.3, s + 3.3, h - 1.9])

## carp streamers swimming in the wind over the river
static func carps(c: WorldGen.Ctx, s: float, h: float) -> void:
	var P := rope(c, s, s, h, .8)
	var k := 0
	for i in [3, 6, 9, 12, 15, 17]:
		var col: Color = [Color("23304f"), Color("e8452f"), Color("2f7fd0"), Color("f58ab0"), Color("3aa06a"), Color("f7a233")][k]
		var L: float = [3.4, 3.0, 2.7, 2.7, 2.4, 2.2][k]
		var T := Transform3D(c.at(s, 0., 0., .25 * sin(i * 1.3)).basis * Basis(Vector3.RIGHT, .16) * Basis(Vector3.RIGHT, -PI * .5), P[i] - Vector3(0, .35, 0))
		var R := L * .13
		var n := 12 if c.lod > 0 else 7
		c.o.lathe("fabric", T, [Vector2(R * .9, 0), Vector2(R * 1.05, L * .10), Vector2(R * 1.05, L * .22)], n, Japan.lin(Color("fff4dc")))
		for j in 5:
			var a := L * (.22 + j * .12)
			c.o.lathe("fabric", T, [Vector2(R * (1.08 - j * .10), a), Vector2(R * (1.02 - j * .10), a + L * .11), Vector2(R * (.92 - j * .10), a + L * .12)], n, Japan.lin(col.lightened(.16 * (j % 2))))
		for e in [-1., 1.]:
			c.o.hexa("fabric", [T * Vector3(0, L * .80, .02), T * Vector3(e * .10, L * .80, .02), T * Vector3(e * .10, L * .80, -.02), T * Vector3(0, L * .80, -.02), T * Vector3(e * R * .7, L * 1.08, .02), T * Vector3(e * R * 1.7, L * 1.05, .02), T * Vector3(e * R * 1.7, L * 1.05, -.02), T * Vector3(e * R * .7, L * 1.08, -.02)], Japan.lin(col), .95, "", 63)
			c.o.ball("ceramic", Transform3D(T.basis.scaled_local(Vector3(R * .22, R * .40, R * .40)), T * Vector3(e * R * 1.02, L * .12, R * .2)), 8, 6, Color.WHITE)
			c.o.ball("dark", Transform3D(T.basis.scaled_local(Vector3(R * .14, R * .20, R * .20)), T * Vector3(e * R * 1.18, L * .12, R * .2)), 8, 6, Japan.lin(Japan.INK))
		k += 1
	c.sec.over.append([s - .5, s + 4., h - 2.1])

## where a thing of half-width w can stand on the bank; the ground there must be fairly level
static func spot(c: WorldGen.Ctx, s: float, e: float, o: float, turn: float) -> Transform3D:
	var q := c.sec
	var u := (s - q.s0) / float(q.s1 - q.s0)
	var g := lerpf(q.opt.get("g0", 0.), q.opt.get("g", 0.), smoothstep(0., .3, u))
	return c.tr.frame(s, e * (q.hw(s) + .4 + o), ZoneWild.lift(c, u, ZoneWild.base_y(c, s) + ZoneWild.bank_h(s, e, o, g), s), -e * PI * .5 + turn)

## no tree or bush grows through a building
static func clear(c: WorldGen.Ctx, p: Vector3, R: float) -> void:
	for k: String in c.items:
		if k.begins_with("t_") or k.begins_with("u_") or k.begins_with("sakura") or k.begins_with("matsu") or k.begins_with("keyaki") or k == "take":
			var pad := 1.6 if not k.begins_with("u_") else 0.
			c.items[k] = (c.items[k] as Array).filter(func(e: Array) -> bool: return Vector2(e[0].origin.x - p.x, e[0].origin.z - p.z).length() > R + pad)

## the drains: red ribs, paper lanterns under the vault, glowing plants on the ledges
static func under(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var r := rng(q, 9)
	var L := float(q.s1 - q.s0)
	var lit := func(s: float, x: float, y: float, k: float, red: bool) -> void:
		var T := c.at(s, x, y)
		c.i.tube("dark", [T * Vector3(0, .5, 0), T * Vector3(0, -.05, 0)], .015, 3, Japan.lin(Japan.INK))
		Japan.lantern(c.i, T, k, red, c.lod > 0)
	match q.kind:
		"pipe":
			for i in int(L / 9.):
				for e in [-1., 1.]:
					lit.call(q.s0 + 5.5 + i * 9., e * q.R * .62, q.R * 1.72, .20, e > 0.)
		"drop":
			for i in 4:
				for e in [-1., 1.]:
					lit.call(q.s0 + 2. + i * 3.2, e * q.hw0 * .8, 4.2, .26, (i + int(e > 0.)) % 2 == 0)
		"tunnel":
			var i := 0
			var u := 4.
			while u < L - 2.:
				for e in [-1., 1.]:
					var y := 5.2 * .42 + 5.2 * .58 * sqrt(1. - pow(.66 * q.hw0 / (q.hw0 + .7), 2.))
					lit.call(q.s0 + u, e * q.hw0 * .66, y - .45, .26, (i + int(e > 0.)) % 2 == 0)
				i += 1
				u += 6.
		"cistern":
			for i in 6:
				var s := q.s0 + 8. + i * (L - 14.) / 5.
				for x in [-11.3, -6.4, 0., 6.4, 11.3]:
					lit.call(s, x, 7.2, .34, (i + int(x)) % 2 == 0)
				# straw ropes with paper streamers round the columns that stand
				for x: float in [-9.6, -3.2, 3.2, 9.6]:
					if (i + int(x > 0) + q.sd) % 3 == 0 and absf(x) < 4. and i < 5:
						continue
					c.i.lathe("fabric", c.at(s, x, 2.6), [Vector2(.62, 0), Vector2(.78, .08), Vector2(.78, .20), Vector2(.62, .28)], 12, Japan.lin(Color("e8cf92")))
					# glowing caps on the foot of the column
					for j in 2:
						var b := r.randf() * TAU
						var T := c.at(s + sin(b) * .55, x + cos(b) * .55, .48, b)
						T.basis = T.basis * Basis.from_scale(Vector3.ONE * r.randf_range(.10, .17))
						c.inst(["m_shroom", "m_shroom1"][j], T)
					for j in 3:
						c.i.box("fabric", c.at(s, x + (j - 1) * .42, 2.12) * Kit.O(0, 0, .70 - .10 * absf(j - 1)), Vector3(.20, .46, .02), Color.WHITE, 1., "", 63)
	if q.kind in ["tunnel", "fork"]:
		for i in int(L / 3.5):
			var e := 1. if i % 2 else -1.
			var T := c.at(q.s0 + (i + r.randf()) * 3.5, e * (q.hw0 + .38), .24, r.randf() * TAU)
			var k := r.randf()
			T.basis = T.basis * Basis.from_scale(Vector3.ONE * (r.randf_range(.10, .20) if k < .5 else r.randf_range(.7, 1.1)))
			c.inst("m_shroom1" if k < .5 else ["u_xtuft", "u_fern"][i / 2 % 2], T)

## the ironworks quay: small trees in the gaps, strings of lanterns between the pipe racks
static func quay(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var r := rng(q, 6)
	var L := float(q.s1 - q.s0)
	for i in int(L / 9.):
		for e in [-1., 1.]:
			var s := q.s0 + (i + r.randf()) * 9.
			var T := c.tr.frame(s, e * (q.hw(s) + 2.9), ZoneWild.base_y(c, s) + 2.3, r.randf() * TAU)
			T.basis = T.basis * Basis.from_scale(Vector3.ONE * r.randf_range(.50, .68))
			c.inst(["t_momiji0", "matsu0", "t_momiji1", "matsu1"][r.randi() % 4], T)
	if q.kind == "canal":
		for i in int(L / 26.):
			var s := q.s0 + 29. + i * 26.
			if s < q.s1 - 4. and r.randf() < .75:
				if r.randf() < .5:
					lanterns(c, s, 8.8)
				else:
					pennants(c, s, 8.6)

static func dress(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var z: int = q.zone
	var L := float(q.s1 - q.s0)
	if z == 1:
		under(c)
		return
	# lanterns along both sides of the roofed places
	var roofed: Array = {barn = [3.6, 4.7, 5., .24], hall = [9.5, 7.6, 8., .38], railtunnel = [7.0, 5.9, 8., .30]}.get(q.kind, [])
	if not roofed.is_empty():
		for i in int(L / roofed[2]):
			for e in [-1., 1.]:
				var T := c.at(q.s0 + (i + .5) * roofed[2], e * roofed[0], roofed[1])
				c.i.tube("dark", [T.origin, T * Vector3(0, .9, 0)], .02, 3, Japan.lin(Japan.INK))
				Japan.lantern(c.i, T, roofed[3], (i + int(e > 0.)) % 2 == 0, c.lod > 0)
	if z == 3 and q.kind in ["canal", "reach", "outfall"]:
		quay(c)
	var r := rng(q, 5)
	var open: bool = ZoneFar.BK.has(z) and not q.kind in ["sea", "mouth", "outfall", "arch", "trestle", "railtunnel", "hall", "pipe", "barn", "mill", "station"]
	var g: float = maxf(q.opt.get("g", 0.), q.opt.get("g0", 0.))
	# houses, shrines, banners on the banks
	if open and ON.has(z) and g < .3 and q.g0 == INF:
		var W: Array = ON[z]
		var n := int(L * W[1] / 100. + r.randf())
		for i in n:
			var s := q.s0 + (i + r.randf_range(.25, .75)) * L / n
			var e := 1. if (i + q.sd) % 2 else -1.
			if q.opt.has("mid") and absf(s - q.opt.mid) < 14.:
				continue
			var key: String = W[0][r.randi() % (W[0] as Array).size()]
			if key == "m_minka" and r.randf() < .5:
				key = "m_minka1"
			if key == "m_banner":
				# always a small row of them
				for j in 4:
					var ss := s + (j - 1.5) * 3.2
					if ss > q.s0 + 1. and ss < q.s1 - 1.:
						var k := r.randi() % 4
						c.inst("m_banner" + ("" if k == 0 else str(k)), spot(c, ss, e, 2.6, e * PI * .5))
				continue
			var big: float = {m_minka = 5.5, m_minka1 = 4.6, m_shrine = 3.4, m_gate = 2.6, m_ruin1 = 5., m_ruin2 = 5., m_tent = 3.2, toro = .8}.get(key, 2.)
			var o: float = maxf(W[2], big + 1.6) + r.randf() * (W[3] - W[2]) * .6
			if key == "toro":
				o = 2.2
			var T := spot(c, s, e, o, r.randf_range(-.35, .35))
			if key.begins_with("m_shroom"):
				T.basis = T.basis * Basis.from_scale(Vector3.ONE * r.randf_range(.7, 1.3))
				T.origin.y -= .2
			else:
				T.origin.y += .25 if key != "toro" else -.1
				clear(c, T.origin, big)
			if key.begins_with("m_ruin"):
				T.origin.y -= .8
			c.inst(key, T)
	# one thing over the way in the calmer sections
	if open and g < .3 and q.g0 == INF and L > 50. and q.kind in ["river", "valley", "slope", "dunes", "line", "yard"]:
		var s := q.s0 + L * r.randf_range(.34, .66)
		var hw := q.hw(s)
		var k := r.randf()
		match z:
			2:
				if k < .34:
					Japan.bridge(c.o, c.at(s, 0.), hw * 2. + 2.5, 7.2)
					q.over.append([s - 1.8, s + 1.8, 6.6])
				elif k < .62:
					carps(c, s, 9.4)
				elif k < .84:
					Japan.torii(c.o, c.at(s, 0.), hw * 2. + 1.4, 9.5)
					q.over.append([s - .8, s + .8, 8.2])
			4, 9:
				if k < .36:
					Japan.torii(c.o, c.at(s, 0.), hw * 2. + 1.4, 9.5)
					q.over.append([s - .8, s + .8, 8.2])
				elif k < .62:
					lanterns(c, s, 9.4)
				elif k < .84:
					pennants(c, s, 9.4)
			5, 8, 11:
				if k < .45:
					Japan.torii(c.o, c.at(s, 0.), hw * 2. + 1.4, 10.)
					q.over.append([s - .8, s + .8, 8.7])
				elif k < .8 and z != 8:
					pennants(c, s, 9.6)
	if z == 6 and q.kind == "sea":
		sea(c, r)
	if z == 7 and not q.kind in ["outfall"]:
		for i in 2 + int(L / 40.):
			var e := 1. if (i + q.sd) % 2 else -1.
			var s := q.s0 + (i + r.randf()) * L / (2. + int(L / 40.))
			var k := r.randf_range(.7, 1.7)
			var T := c.at(s, e * (q.hw0 + 13. * k + r.randf_range(12., 46.)), r.randf_range(17., 34.), r.randf() * TAU)
			T.basis = T.basis * Basis.from_scale(Vector3.ONE * k)
			c.inst("m_isle%d" % (i % 2), T)
			for j in 5:
				var a := j * 2.4
				var U := T * Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * r.randf_range(.45, .75)), Vector3(cos(a), 0, sin(a)) * 4.6 * sqrt(j / 5.) + Vector3(0, .5, 0))
				c.inst(["t_lum0", "t_lum1", "m_shroom1"][j % 3], U)
	if z == 8 and open and r.randf() < .5:
		var e := 1. if r.randf() < .5 else -1.
		c.inst("spire1", c.at(q.s0 + L * .5, e * (q.hw0 + r.randf_range(75., 95.)), 4., -e * PI * .5))
	if z in [2, 5, 10] and open and r.randf() < .4:
		var e := 1. if r.randf() < .5 else -1.
		var T := c.at(q.s0 + L * .5, e * (q.hw0 + r.randf_range(44., 60.)), 5., r.randf())
		T.basis = T.basis * Basis.from_scale(Vector3.ONE * .62)
		c.inst("spire0", T)

## Tide Isles: gates standing in the sea, huts on stilts, boats at anchor
static func sea(c: WorldGen.Ctx, r: RandomNumberGenerator) -> void:
	var q := c.sec
	var L := float(q.s1 - q.s0)
	if not q.opt.get("arch", false) and not q.opt.get("calm", false) and r.randf() < .6:
		var s := q.s0 + L * r.randf_range(.3, .7)
		Japan.torii(c.o, c.at(s, 0.), q.hw(s) * 2. + 3., 11.5)
		q.over.append([s - .9, s + .9, 10.])
	for i in int(L / 22.):
		var e := 1. if (i + q.sd / 3) % 2 else -1.
		var s := q.s0 + (i + r.randf_range(.2, .8)) * 22.
		if s > q.s1 - 5.:
			continue
		var k := r.randf()
		if k < .4:
			c.inst("m_boat", c.at(s, e * (q.hw(s) + r.randf_range(4., 11.)), .0, r.randf() * TAU))
		elif k < .72:
			c.inst("m_stilt", c.at(s, e * (q.hw(s) + r.randf_range(7., 12.)), 0., -e * PI * .5 + r.randf_range(-.3, .3)))
		else:
			c.inst("m_gate", c.at(s, e * (q.hw(s) + r.randf_range(4., 8.)), -.6, r.randf_range(-.3, .3)))
