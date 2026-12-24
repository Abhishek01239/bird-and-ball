class_name ZoneDress
## What makes a street look lived in: shop fronts, awnings, banners, flower boxes, bunting, hoardings, water tanks.
const RED := Color(.72, .035, .02)
const BLUE := Color(.02, .16, .52)
const GOLD := Color(.88, .46, .02)
const TEAL := Color(.01, .36, .32)
const CREAM := Color(.84, .79, .68)
const COLS := [RED, BLUE, GOLD, TEAL]

static func library(L: Dictionary) -> void:
	for q in 4:
		L["awn%d" % q] = [_awning(COLS[q], true), _awning(COLS[q], false)]
		L["shop%d" % q] = [_shop([TEAL, RED, BLUE, GOLD][q], q, true), _shop([TEAL, RED, BLUE, GOLD][q], q, false)]
		L["banner%d" % q] = [_banner(COLS[q], CREAM if q != 2 else BLUE, true), _banner(COLS[q], CREAM if q != 2 else BLUE, false)]
		var k: Color = [Color(.85, .06, .12), Color(.92, .42, .62), Color(.95, .62, .04), Color(.48, .14, .72)][q]
		L["flowers%d" % q] = [_flowers(k, true), _flowers(k, false)]
	for q in 2:
		L["hoard%d" % q] = [_hoarding(q)]
	L["tank"] = [_tank()]
	L["bunting"] = [_bunting()]

static func _awning(col: Color, hi: bool) -> ArrayMesh:
	var g := Geo.new()
	const N := 10
	var w := 3.4 / N
	for i in N:
		var x := -1.7 + (i + .5) * w
		var k := col if i % 2 == 0 else CREAM
		g.hexa("fabric", [Vector3(x - w * .5, 0, 1.35), Vector3(x + w * .5, 0, 1.35), Vector3(x + w * .5, .95, 0), Vector3(x - w * .5, .95, 0), Vector3(x - w * .5, .04, 1.37), Vector3(x + w * .5, .04, 1.37), Vector3(x + w * .5, 1.0, 0), Vector3(x - w * .5, 1.0, 0)], k, .8, "", 63)
		g.box("fabric", Kit.O(x, -.24, 1.35), Vector3(w, .27, .03), k, .9, "", 63)
		if hi:
			g.lathe("fabric", Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(x, -.24, 1.335)), [Vector2(w * .5, 0), Vector2(w * .5, .03), Vector2(0, .03)], 12, k)
	for s in ([-1., 1.] if hi else []):
		g.tube("metal", [Vector3(s * 1.68, 0, 1.34), Vector3(s * 1.68, .10, 0)], .022, 6, Color(.5, .5, .5))
	return g.commit()

static func _shop(col: Color, q: int, hi: bool) -> ArrayMesh:
	var g := Geo.new()
	g.box("paint", Kit.O(0, -.5, .10), Vector3(3.7, 1.05, .24), col, .7, "", 63)
	g.box("paint", Kit.O(0, 2.45, .14), Vector3(3.9, .62, .30), col, .9, "", 63)
	g.box("paint", Kit.O(0, 3.05, .18), Vector3(4.0, .10, .42), CREAM, .9, "", 63)
	g.box("paint", Kit.O(0, 2.60, .30), Vector3(3.3, .32, .02), CREAM, 1., "", 63)
	# a row of shapes stands in for the name
	for i in (7 if hi else 0):
		var x := -1.2 + i * .4
		if (i + q) % 3 == 0:
			g.ball("paint", Transform3D(Basis().scaled(Vector3(.09, .09, .02)), Vector3(x, 2.76, .32)), 12, 7, col)
		else:
			g.box("paint", Kit.O(x, 2.68, .315), Vector3(.17 if i % 2 else .09, .16, .02), col, 1., "", 63)
	for x in [-1.8, -.35, .55, 1.8]:
		g.box("paint", Kit.O(x, .5, .12), Vector3(.12, 1.98, .22), col, .9)
	g.box("glow", Kit.O(0, .55, .02), Vector3(3.5, 1.9, .02), Color(.36, .22, .10), .55)
	for i in 6: # goods in the window
		var k: Color = COLS[(i + q) % 4]
		g.box("plastic", Kit.O(-1.55 + i * .22 + (1.0 if i > 4 else 0.), .56, .05), Vector3(.17, .30 + .18 * ((i * 7 + q) % 4), .06), k)
	g.box("glass", Kit.O(0, .5, .09), Vector3(3.5, 1.98, .02), Color(.03, .04, .05, .9), 1.)
	return g.commit()

static func _banner(col: Color, mark: Color, hi: bool) -> ArrayMesh:
	var g := Geo.new()
	g.tube("metal", [Vector3(0, 0, 0), Vector3(0, .10, 1.25)], .028, 8, Color(.6, .5, .25))
	g.ball("metal", Transform3D(Basis().scaled(Vector3.ONE * .06), Vector3(0, .10, 1.28)), 8 if hi else 4, 5 if hi else 2, Color(.8, .6, .2))
	var N := 8 if hi else 3
	for i in N:
		var a := float(i) / N
		var b := float(i + 1) / N
		var f := func(t: float) -> float: return sin(t * 5.) * .07 * t
		var y := func(t: float) -> float: return .02 - t * 2.1
		var P := [Vector3(f.call(b), y.call(b), 1.15), Vector3(f.call(b) + .025, y.call(b), 1.15), Vector3(f.call(b) + .025, y.call(b), .12), Vector3(f.call(b), y.call(b), .12), Vector3(f.call(a), y.call(a), 1.15), Vector3(f.call(a) + .025, y.call(a), 1.15), Vector3(f.call(a) + .025, y.call(a), .12), Vector3(f.call(a), y.call(a), .12)]
		g.hexa("fabric", P, col if i not in [0, N - 1] or not hi else mark, .95, "", 63)
	for s in [-1., 1.]:
		g.ball("fabric", Transform3D(Basis().scaled(Vector3(.05, .27, .27)), Vector3(sin(2.5) * .035 + .012 + s * .008, -1.02, .63)), 14 if hi else 8, 6 if hi else 2, mark)
	return g.commit()

static func _flowers(col: Color, hi: bool) -> ArrayMesh:
	var g := Geo.new()
	g.box("paint", Kit.O(0, 0, .17), Vector3(1.5, .22, .30), Color(.30, .13, .05), .7, "", 63)
	for i in (22 if hi else 8):
		var x := -.68 + fmod(i * .618, 1.) * 1.36
		var z := .06 + fmod(i * .381, 1.) * .30
		var r := (.07 + .05 * fmod(i * .27, 1.)) * (1. if hi else 1.6)
		g.ball("skin", Transform3D(Basis().scaled(Vector3(r, r * .8, r)), Vector3(x, .24 + .08 * fmod(i * .77, 1.) - .20 * smoothstep(.24, .36, z), z)), 6 if hi else 4, 4 if hi else 2, Color(.05, .20, .025) * (.7 + .6 * fmod(i * .43, 1.)))
	for i in (26 if hi else 10):
		var x := -.70 + fmod(i * .618 + .2, 1.) * 1.40
		var z := .10 + fmod(i * .381 + .3, 1.) * .30
		g.ball("skin", Transform3D(Basis().scaled(Vector3(.045, .038, .045) * (1. if hi else 1.5)), Vector3(x, .33 + .08 * fmod(i * .53, 1.) - .24 * smoothstep(.22, .38, z), z + .03)), 5 if hi else 4, 3 if hi else 2, col * (.8 + .4 * fmod(i * .91, 1.)))
	return g.commit()

## a line of pennants, one metre long along x with its sag built in; placed scaled to the width it spans
static func _bunting() -> ArrayMesh:
	var g := Geo.new()
	var P := []
	for i in 25:
		var u := i / 24. * 2. - 1.
		P.append(Vector3(u * .5, u * u - 1., 0))
	for i in 24:
		var a: Vector3 = P[i]
		var b: Vector3 = P[i + 1]
		var B := g.buf("fabric")
		var k: Color = [RED, CREAM, BLUE, GOLD][i % 4]
		for s in [1., -1.]:
			var v0 := g.vert(B, a, Vector3(0, 0, s), Vector3.RIGHT, k, Vector2(0, 0))
			g.vert(B, b, Vector3(0, 0, s), Vector3.RIGHT, k, Vector2(.4, 0))
			g.vert(B, (a + b) * .5 + Vector3(0, -.42, .05 * sin(i * 1.7)), Vector3(0, 0, s), Vector3.RIGHT, k, Vector2(.2, .4))
			B.ix.append_array([v0, v0 + 1, v0 + 2] if s > 0. else [v0, v0 + 2, v0 + 1])
	return g.commit()

## advertising board on a steel frame: painted waves with a duck, or a sun over hills
static func _hoarding(q: int) -> ArrayMesh:
	var g := Geo.new()
	for x in [-2.6, 0., 2.6]:
		g.tube("metal", [Vector3(x, -9., -.25), Vector3(x, 3.4, -.25)], .09, 8, Color(.20, .21, .22))
		g.tube("metal", [Vector3(x, -4., -1.9), Vector3(x, 2.6, -.3)], .06, 6, Color(.20, .21, .22))
	g.box("paint", Kit.O(0, 0, -.06), Vector3(6.6, 3.5, .16), Color(.10, .11, .12), .8, "", 63)
	g.box("fabric", Kit.O(0, .14, .03), Vector3(6.32, 3.22, .02), Color(.95, .62, .10) if q == 0 else Color(.10, .42, .72), 1., "", 63)
	var D := func(x: float, y: float, rx: float, ry: float, c: Color, z: float) -> void:
		g.ball("fabric", Transform3D(Basis().scaled(Vector3(rx, ry, .012)), Vector3(x, y, z)), 18, 4, c)
	if q == 0:
		D.call(-.2, 1.42, .95, .62, Color(1., .78, .08), .06)
		D.call(.62, 2.30, .50, .48, Color(1., .78, .08), .065)
		D.call(1.16, 2.24, .30, .13, Color(.85, .16, .02), .07)
		D.call(.76, 2.42, .07, .08, Color(.01, .01, .01), .08)
		D.call(-.45, 1.52, .52, .30, Color(.92, .60, .03), .075)
		for i in 9:
			D.call(-2.72 + i * .68, .62, .38, .30, Color(.02, .22, .58) if i % 2 == 0 else Color(.03, .34, .70), .085)
		g.box("fabric", Kit.O(0, .16, .07), Vector3(6.3, .48, .05), Color(.02, .22, .58), 1., "", 63)
	else:
		D.call(1.5, 2.15, .62, .62, Color(1., .80, .20), .06)
		for i in 4:
			D.call(-2.0 + i * 1.33, .75, .82, .62 + .3 * (i % 2), Color(.04, .34, .14) * (1. + .35 * (i % 2)), .07 + .01 * (i % 2))
		g.box("fabric", Kit.O(0, .16, .08), Vector3(6.3, .60, .05), Color(.03, .26, .11), 1., "", 63)
		for i in 5:
			g.box("fabric", Kit.O(-2.4 + i * .52, 2.35, .05), Vector3(.34, .44, .03), CREAM, 1., "", 63)
	for x in [-2., 0., 2.]:
		g.tube("metal", [Vector3(x, 3.5, 0), Vector3(x, 3.75, .7)], .025, 6, Color(.2, .2, .2))
		g.ball("glow", Transform3D(Basis().scaled(Vector3(.14, .06, .10)), Vector3(x, 3.70, .74)), 8, 5, Color(.9, .8, .6))
	return g.commit()

static func _tank() -> ArrayMesh:
	var g := Geo.new()
	for a in 4:
		var d := Vector3(cos(a * PI * .5 + .78), 0, sin(a * PI * .5 + .78)) * 1.1
		g.tube("metal", [d * 1.15 + Vector3(0, -9, 0), d], .08, 6, Color(.16, .15, .14))
	g.lathe("planks", Kit.O(), [Vector2(1.45, 0), Vector2(1.52, 1.4), Vector2(1.45, 2.8)], 24, Color(1.1, .74, .50))
	for y in [.25, .95, 1.75, 2.5]:
		g.lathe("metal", Kit.O(0, y), [Vector2(1.50, 0), Vector2(1.545, .03), Vector2(1.50, .06)], 24, Color(.22, .20, .19))
	g.lathe("lead", Kit.O(0, 2.75), [Vector2(1.70, 0), Vector2(0, 1.0)], 24, Color(.75, .80, .88))
	g.lathe("dark", Kit.O(0, -.1), [Vector2(1.6, 0), Vector2(1.6, .12)], 16, Color(.1, .1, .1))
	return g.commit()

## front of the block on side e, whose wall stands at x: decorate it from s0 to s1
static func front(c: WorldGen.Ctx, s0: float, s1: float, e: float, x: float, street: bool) -> void:
	var L := s1 - s0
	var r := RandomNumberGenerator.new() # own dice: the route itself must not change
	r.seed = hash([c.sec.sd, int(s0), e])
	var turn := -e * PI * .5
	if street:
		for i in int(L / 5.):
			var s := s0 + (i + .5) * L / int(L / 5.)
			if r.randf() < .72:
				c.inst("shop%d" % (r.randi() % 4), c.at(s, x - e * .06, 0., turn))
				if r.randf() < .8:
					c.inst("awn%d" % (r.randi() % 4), c.at(s, x - e * .34, 2.35, turn))
			if r.randf() < .45:
				c.inst("flowers%d" % (r.randi() % 4), c.at(s + r.randf_range(-1., 1.), x - e * .05, 4.3, turn))
	if r.randf() < (.8 if street else .4):
		c.inst("banner%d" % (r.randi() % 4), c.at(lerpf(s0, s1, r.randf_range(.1, .9)), x - e * .05, 5.8, turn))

static func roof(c: WorldGen.Ctx, s: float, e: float, x: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([c.sec.sd, int(s), e, 3])
	var k := r.randf()
	if k < .5:
		c.inst("hoard%d" % (r.randi() % 2), c.at(s, x + e * 3.2, 2.2, -e * .42))
	elif k < .85:
		c.inst("tank", c.at(s, x + e * 3.6, 2.4))
	for i in 3:
		if r.randf() < .7:
			c.inst("flowers%d" % (r.randi() % 4), c.at(s - 4. + i * 4., x - e * .16, 1.02, -e * PI * .5))

static func lines(c: WorldGen.Ctx, s: float, hw: float, y: float) -> void:
	var T := c.at(s, 0., y)
	T.basis = T.basis * Basis.from_scale(Vector3(hw * 2., 1.1, 1.))
	c.inst("bunting", T)
