class_name ZoneCity
## Rooftops, houses, passages, flooded streets and the drains underneath.
const K := Color(1, 1, 1)

static func build(c: WorldGen.Ctx) -> void:
	var q := c.sec
	if q.zone == 0:
		Japan.dress(c)
	match q.kind:
		"roof":
			sides(c)
			call_tpl(c, q.opt.tpl)
		"ridge":
			sides(c)
			ridge(c)
		"gap", "weir":
			gap(c)
		"room":
			room(c)
		"passage":
			passage(c)
		"pipe":
			pipe(c)
		"half":
			half(c)
		"chute":
			chute(c)
		"street":
			street(c)
		"tunnel":
			tunnel(c)
		"fork":
			fork(c)
		"cistern":
			cistern(c)
		"drop":
			drop(c)

## continuous rows of terrace blocks either side, more roofs behind them
static func sides(c: WorldGen.Ctx, dy := 0., tall := false, off := 0.) -> void:
	var q := c.sec
	var n := maxi(1, roundi((q.s1 - q.s0) / 13.8))
	var L := float(q.s1 - q.s0) / n
	for e in [-1., 1.]:
		var lastv := -1
		for i in n:
			var s := q.s0 + (i + .5) * L
			var pool := [0, 1, 2, 3, 4, 5, 6, 7, 2, 5, 4, 1] if not tall else [0, 1, 3, 6, 7, 1]
			var v: int = pool[c.r.randi() % pool.size()]
			if v == lastv:
				v = pool[c.r.randi() % pool.size()]
			lastv = v
			var hw := q.hw(s) + off
			var T := c.at(s, e * hw, dy, -e * PI * .5)
			T.basis = T.basis * Basis.from_scale(Vector3(L / 13.8 + .02, 1, 1))
			c.inst("block%d" % v, T)
			if not tall and v in [2, 4]:
				# the deck edge needs its own parapet where the neighbour is lower
				Kit_parapet(c, s - L * .5, s + L * .5, e * (hw - .2), 1.0)
				ZoneDress.roof(c, s, e, e * hw)
			else:
				ZoneDress.front(c, s - L * .5, s + L * .5, e, e * hw, tall and dy == 0.)
			for row in (2 if c.lod > 0 else 1):
				if c.r.randf() < .85:
					var v2: int = [0, 1, 2, 3, 6, 7][c.r.randi() % 6]
					c.inst("block%d" % v2, c.at(s + c.r.randf_range(-3, 3), e * (hw + 17. + row * 19.), dy + c.r.randf_range(-7., -1.) - row * 2., [0., PI * .5, -PI * .5][c.r.randi() % 3]))

static func Kit_parapet(c: WorldGen.Ctx, s0: float, s1: float, x: float, h: float, t := .4, _mat := "brick") -> void:
	var n := maxi(1, roundi((s1 - s0) / 5.))
	for i in n:
		var a := lerpf(s0, s1, float(i) / n)
		var b := lerpf(s0, s1, float(i + 1) / n)
		var p := c.tr.pos(a, x, c.tr.y(a) - .1)
		var q := c.tr.pos(b, x, c.tr.y(b) - .1)
		var d := q - p
		var X := d.normalized()
		var Z := X.cross(Vector3.UP).normalized()
		var T := Transform3D(Basis(X, Z.cross(X), Z), (p + q) * .5)
		c.o.box("stone", T * Kit.O(0, -.2, 0), Vector3(d.length() + .05, .42, t), K, .7, "", 31)
		Japan.rail(c.o, T * Kit.O(0, .2, 0), d.length(), h - .1)

## plaster wall with a tiled cap across part of the way
static func cross(c: WorldGen.Ctx, s: float, x0: float, x1: float, h: float, _mat := "brick") -> void:
	Japan.screen(c.o, c.at(s, (x0 + x1) * .5), absf(x1 - x0), .5, h + .12, c.lod > 0, RandomNumberGenerator.new())
	c.solid(s - .3, s + .3, x0, x1, h + .1, h + .1)

static func stack(c: WorldGen.Ctx, s: float, x: float, w: float, d: float, h: float, n: int) -> void:
	var at := Guard.fit(c, s, x, d * .5 + .1, w * .5 + .1, 0, h, 3.)
	if is_nan(at.x):
		return
	s = at.x
	x = at.y
	Kit.chimney(c.o, c.at(s, x), w, d, h, n, c.lod > 0, c.r, ["brick", "brick2"][c.r.randi() % 2])
	c.solid(s - d * .5, s + d * .5, x - w * .5, x + w * .5, h, h)

static func hatch(c: WorldGen.Ctx, s: float, x: float, w: float, l: float, hf: float, hb: float) -> float:
	var at := Guard.fit(c, s, x, l * .5, w * .5, WorldGen.KICK, hb, 3.)
	if is_nan(at.x):
		return NAN
	s = at.x
	x = at.y
	Kit.hatch(c.o, c.at(s, x), w, l, hf, hb, c.r.randf() < .5)
	c.solid(s - l * .5, s + l * .5, x - w * .5, x + w * .5, hf, hb)
	return x

static func bits(c: WorldGen.Ctx, s0: float, s1: float, n: int, xs: Array) -> void:
	for i in n:
		var s := lerpf(s0, s1, (i + c.r.randf()) / n)
		var x: float = xs[c.r.randi() % xs.size()] + c.r.randf_range(-.8, .8)
		var a := c.r.randf() * TAU
		match c.r.randi() % 9:
			0, 1:
				Zones.soft(c, "cone", s, x, .22, .6, a)
			2:
				Zones.soft(c, "wheelie", s, x, .35, 1.0, a)
			3:
				Zones.soft(c, "bucket", s, x, .2, .35, a)
			4:
				Zones.soft(c, "bag", s, x, .3, .5, a)
			5:
				Zones.soft(c, "wetsign", s, x, .22, .6, a * .1)
			6:
				Zones.soft(c, "crate", s, x, .36, .35, a)
			7:
				Zones.soft(c, "drumblue", s, x, .3, .85, a)
			8:
				Zones.soft(c, "basket", s, x, .28, .25, a)

static func call_tpl(c: WorldGen.Ctx, t: String) -> void:
	var q := c.sec
	var a := float(q.s0)
	var L := float(q.s1 - q.s0)
	var m := 1. if c.r.randf() < .5 else -1.
	var d := q.dif
	var P := func(f: float) -> float: return a + L * f
	match t:
		"clear":
			Zones.ducks(c, P.call(.15), m * 3., 5, -m * .5)
			Zones.ducks(c, P.call(.6), -m * 3., 5, m * .5)
			bits(c, P.call(.2), P.call(.9), 4, [-10.5, 10.5, -10.])
		"open":
			stack(c, P.call(.62), -8.6 * m, 3.4, 1.2, 3.6, 7)
			hatch(c, P.call(.5), 6.6 * m, 4.4, 4.6, .3, 1.25)
			Zones.pebbles(c, P.call(.4), -8.8 * m)
			Zones.ducks(c, P.call(.35), 0., 6)
			bits(c, P.call(.2), P.call(.9), 5, [-10., 9.8, -9.2])
		"stacks":
			stack(c, P.call(.22), -3.6 * m, 4.6, 1.5, 3.7, 9)
			stack(c, P.call(.46), 5.2 * m, 5.6, 1.6, 3.2, 10)
			stack(c, P.call(.74), -5.6 * m, 3.2, 1.4, 4.2, 6)
			if d > .25:
				stack(c, P.call(.80), 3.8 * m, 2.6, 1.2, 3.0, 5)
			Zones.arc(c, P.call(.60) + 2., hatch(c, P.call(.60), -1.6 * m, 4.2, 4.4, .25, 1.2), 5, 1.2, 11.)
			Zones.pebbles(c, P.call(.33), 8.4 * m)
			Zones.ducks(c, P.call(.10), 3. * m, 5, 0.)
			Zones.ducks(c, P.call(.38), -2.6 * m, 4, -.5 * m)
			c.sec.lanes.append([P.call(.05), P.call(.5), minf(1.2 * m, 4.6 * m), maxf(1.2 * m, 4.6 * m), 5.])
			bits(c, P.call(.1), P.call(.95), 5 + int(d * 4), [-10., 10., 8. * m, 0.])
		"hatches":
			Zones.kick(c, P.call(.14), 0.)
			hatch(c, P.call(.30), -4.6 * m, 5.4, 5.6, 1.15, 1.35)
			hatch(c, P.call(.32), 4.4 * m, 5., 4.4, .3, 1.4)
			hatch(c, P.call(.56), 0., 5.6, 5.4, .3, 1.7)
			Zones.arc(c, P.call(.14) + 2., 0., 6, 2., 13.)
			Zones.arc(c, P.call(.56) + 3., 0., 6, 2.1, 14., true)
			stack(c, P.call(.60), -8.2 * m, 3.6, 1.3, 3.5, 7)
			stack(c, P.call(.80), 7. * m, 4.4, 1.4, 3.8, 8)
			Zones.pebbles(c, P.call(.70), 9. * m, 1.5)
			bits(c, P.call(.1), P.call(.95), 6 + int(d * 4), [-9.8, 9.8, -5. * m])
		"walls":
			var g := lerpf(7.5, 5., d)
			var x1 := 5. * m
			var x2 := -4.6 * m
			cross(c, P.call(.26), -12., x1 - g * .5, 1.35)
			cross(c, P.call(.26), x1 + g * .5, 12., 1.35)
			cross(c, P.call(.62), -12., x2 - g * .5, 1.35, "stone")
			cross(c, P.call(.62), x2 + g * .5, 12., 1.35, "stone")
			if d < .5 or c.r.randf() < .5:
				Zones.arc(c, P.call(.62) - 2., Zones.kick(c, P.call(.62) - 3.6, 4.6 * m), 5, 1.8, 13., true)
			Zones.ducks(c, P.call(.20), x1, 5)
			Zones.ducks(c, P.call(.56), x2, 5)
			stack(c, P.call(.84), 1.5 * m, 4.4, 1.4, 3.3, 8)
			Zones.pebbles(c, P.call(.44), 8.6 * m)
			bits(c, P.call(.32), P.call(.9), 5, [-9.8, 9.8, 2.])
		"yard":
			for e in [[.18, 5.], [.24, -6.], [.46, 0.], [.68, 7.2], [.72, -4.]]:
				var s: float = P.call(e[0])
				var x: float = e[1] * m
				if e[0] == .46:
					Kit.plant(c.o, c.at(s, x), 4.2, 1.5, 1.8)
					c.solid(s - .9, s + .9, x - 2.1, x + 2.1, 1.6, 1.6)
				else:
					Zones.arc(c, s + 2., hatch(c, s, x, 3.8, 3.8, .35, .9 + c.r.randf() * .7), 4, 1., 9.)
			for i in 9:
				Zones.soft(c, ["cone", "wheelie", "grit", "cone", "drumred", "tote"][i % 6], P.call(.08 + i * .1), c.r.randf_range(-9.5, 9.5), .34 if i % 6 != 2 else .55, .7, c.r.randf() * 3.)
			Zones.kick(c, P.call(.86), -2.4 * m)
			Zones.pebbles(c, P.call(.36), -8.8 * m)
			Zones.pebbles(c, P.call(.58), 9.2 * m, 1.4)
		"plant":
			for i in 3:
				var s: float = P.call(.2 + i * .27)
				var x := (4.8 if i % 2 else -4.8) * m
				Kit.plant(c.o, c.at(s, x), 5.2, 1.7, 2.2)
				c.solid(s - 1.1, s + 1.1, x - 2.6, x + 2.6, 1.8, 1.8)
				# duct run overhead: duck or go round
				var T := c.at(s + 7., -x * .55, 1.12)
				c.o.box("metal", T, Vector3(8., .7, .8), Color(.45, .47, .48), .8, "", 63)
				for e in [-3.8, 3.8]:
					c.o.box("metal", c.at(s + 7., -x * .55 + e), Vector3(.14, 1.2, .14), Color(.2, .2, .2))
				c.solid(s + 6.6, s + 7.4, -x * .55 - 4., -x * .55 + 4., 1.85, 1.85, WorldGen.LOWBAR, 1.0)
				Zones.ducks(c, s + 2., -x * .55, 4)
			for i in 5:
				Kit.vent(c.o, c.at(P.call(.1 + i * .19), (10.4 if i % 2 else -10.2)))
			hatch(c, P.call(.93), 0., 5., 4., .3, 1.1)
			bits(c, P.call(.1), P.call(.9), 5, [-9.5, 9.5])

static func ridge(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var s := q.s0 + (q.s1 - q.s0) * .5
	# standing seams on the lead slopes
	for i in 11:
		var x := -11. + i * 2.2
		var P := []
		for u in 15:
			var a := lerpf(q.s0 + .5, s - .1, u / 14.)
			P.append(c.tr.pos(a, x, c.tr.y(a) + q.off(a, x) + .02))
		c.o.tube("lead", P, .045, 4, Color(.7, .7, .75))
	stack(c, q.s0 + 6., -9.6, 2.4, 1.2, 4.6, 4)
	Zones.arc(c, s, 0., 7, 1.6, 15., true)
	Zones.ducks(c, q.s0 + 4., 0., 4)

static func gap(c: WorldGen.Ctx) -> void:
	var q := c.sec
	sides(c, -1., true, 0. if q.kind == "gap" else 3.6)
	var y := c.tr.y(q.g1)
	var hw := q.hw(q.g1)
	# the building we land on: windows facing the drop, stone lip
	var F := c.at(q.g1, 0.)
	Kit.wall(c.o, F * Kit.O(0, -.02, 0), hw * 2. + 1., -13.5, 0., 7, 3.3, "brick", c.lod > 0, c.r)
	c.o.box("coping", F * Kit.O(0, -.22, .08), Vector3(hw * 2., .24, .5), Color(.95, .92, .88), .8, "", 47)
	var N := c.at(q.g0, 0.)
	c.o.box("coping", N * Kit.O(0, -.26, .12), Vector3(q.hw(q.g0) * 2., .24, .3), Color(.95, .92, .88), .8, "", 63)
	c.o.box("brick2", N * Kit.O(0, -14., .5), Vector3(q.hw(q.g0) * 2., 13.8, .8), K, .5, "", 15)
	# flooded lane below with stranded cars
	var B := c.f.buf("~street")
	var fl := y - 11.
	var b0 := B.v.size()
	for i in 2:
		for j in 9:
			var s := q.g0 - 1. if i == 0 else q.g1 + .5
			var x := lerpf(-44., 44., j / 8.)
			c.f.vert(B, c.tr.pos(s, x, fl), Vector3.UP, F.basis.x, Color(.95, .25, .12, .8), Vector2(s - q.s0, x))
	for j in 8:
		B.ix.append_array([b0 + j, b0 + 9 + j, b0 + j + 1, b0 + j + 1, b0 + 9 + j, b0 + 10 + j])
	for i in 2:
		c.inst("car%d" % (c.r.randi() % 5), Transform3D(Basis(Vector3.UP, -c.tr.yaw(q.g0) + PI * .5 + c.r.randf_range(-.3, .3)), c.tr.pos((q.g0 + q.g1) * .5, -6. + i * 11., fl - .75)))
	if q.kind == "gap" and c.r.randf() < .6:
		Zones.kick(c, q.g0 - 2.6, c.r.randf_range(-4., 4.), 4., 1.0)
	Zones.arc(c, q.g0, 0., 7, 1.2, q.g1 - q.g0 + 4., c.r.randf() < .4)
	if q.kind == "gap":
		bits(c, q.g1 + 5., q.s1, 3, [-9., 9., 5.])

## frosted window -> tiled scullery -> drain
static func room(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var hw := q.hw0
	var gw := 2.9
	var H := 4.4
	# street face of the house
	var F := c.at(q.s0, 0.)
	for e in [-1., 1.]:
		Kit.wall(c.o, F * Kit.O(e * (gw + 13.) * .5, 0, 0), 13. - gw, 0., 8.6, 3, 4.2, "brick2", c.lod > 0, c.r)
		c.solid(q.s0 - .1, q.s0 + .5, e * gw, e * 14., 8., 8.).gate = 0.
		c.o.box("coping", F * Kit.O(e * gw, 0, .04), Vector3(.34, 3.7, .34), Color(.95, .92, .88), .7)
	Kit.wall(c.o, F * Kit.O(0, 0, 0), gw * 2., 3.6, 8.6, 0, 4., "brick2", true, c.r)
	Kit.wall(c.o, F * Kit.O(0, 0, -19), 26., 4.4, 8.6, 0, 4., "brick2", true, c.r)
	c.o.box("coping", F * Kit.O(0, 3.6, .06), Vector3(gw * 2. + .7, .34, .42), Color(.95, .92, .88), .8, "", 63)
	c.o.box("lead", F * Kit.O(0, 8.5, -9.5), Vector3(26.6, .4, 19.4), Color(.7, .7, .75), .8)
	Kit.coping(c.o, F * Kit.O(0, 0, -9.5), 26., 19., 8.9, .5)
	Kit.chimney(c.o, F * Kit.O(-7.5, 8.8, -3.), 4.4, 1.2, 3., 8, c.lod > 0, c.r)
	Kit.chimney(c.o, F * Kit.O(8.4, 8.8, -7.), 1.2, 3.4, 3.4, 3, c.lod > 0, c.r)
	for e in [-1., 1.]:
		c.o.box("brick2", F * Kit.O(e * 13., -14., -9.5), Vector3(.5, 23., 19.), K, .6, "", 15)
	# the glass itself
	var g := Geo.new()
	for e in [-1., 0., 1.]:
		g.box("frame", Kit.O(e * (gw - .05), 0, 0), Vector3(.10, 3.6, .10), Kit.WHITE)
	for e in [0., 1.75, 3.5]:
		g.box("frame", Kit.O(0, e, 0), Vector3(gw * 2., .10, .10), Kit.WHITE)
	g.quad("frosted", Vector3(-gw, 0, 0), Vector3(gw, 0, 0), Vector3(gw, 3.6, 0), Vector3(-gw, 3.6, 0), K, K)
	var b := c.solid(q.s0, q.s0 + .3, -gw, gw, 9., 9., WorldGen.GLASS)
	c.dyn.append([b, g, F * Kit.O(0, 0, -.12)])
	# interior: tiled walls, plaster ceiling, fittings
	var G := c.i
	G.sky = .30
	var L := float(q.s1 - q.s0)
	for e in [-1., 1.]:
		for i in 5:
			var s := q.s0 + (i + .5) * L / 5.
			var o := .75 if i == 0 else .32
			var T := c.at(s, e * hw, 0., -e * PI * .5)
			G.quad("tile", T * Vector3(-L * .1, 0, 0), T * Vector3(L * .1, 0, 0), T * Vector3(L * .1, H, 0), T * Vector3(-L * .1, H, 0), Color(o, o, o) * .8, Color(1, 1, 1), Vector2(i * 3.8, 0))
	var T2 := c.at(q.s0 + L * .5, 0.)
	G.quad("coping", T2 * Vector3(-hw, H, -L * .5), T2 * Vector3(hw, H, -L * .5), T2 * Vector3(hw, H, L * .5), T2 * Vector3(-hw, H, L * .5), Color(.6, .6, .58), Color(.6, .6, .58))
	for i in 3:
		G.box("frame", T2 * Kit.O(0, H - .3, -6. + i * 6.), Vector3(hw * 2., .3, .3), Color(.45, .43, .40), .9, "", 63)
	# far wall with the drain mouth
	wall_with_hole(G, c.at(q.s1, 0.), hw, H, 3.4, "tile")
	for i in 2:
		var T := c.at(q.s0 + 5. + i * 8., 0., H - .5)
		G.box("glow", T, Vector3(.35, .12, 1.4), Color(1., .92, .78), 1., "", 63)
		c.sec.lamps.append([T.origin - Vector3(0, .5, 0), Color(1., .90, .74), 2.2, 9.])
	var m := 1. if c.r.randf() < .5 else -1.
	Kit.sink(G, c.at(q.s0 + 12.5, m * (hw - .4), 0., -m * PI * .5))
	Kit.sink(G, c.at(q.s0 + 10.2, m * (hw - .4), 0., -m * PI * .5))
	c.solid(q.s0 + 9.5, q.s0 + 13.2, m * (hw - .9), m * hw, 1., 1.)
	c.inst("stove", c.at(q.s0 + 6.6, m * (hw - .4), 0., -m * PI * .5), Color(1, 1, 1, .3))
	c.inst("cabinet", c.at(q.s0 + 5., -m * (hw - .36), 0., m * PI * .5), Color(1, 1, 1, .3))
	# a door left ajar
	G.box("dark", c.at(q.s0 + 14.5, -m * (hw - .05), 0., m * PI * .5), Vector3(1.3, 2.5, .06), Color(.02, .02, .02))
	G.box("paint", c.at(q.s0 + 14., -m * (hw - .65), 0., m * .5), Vector3(1.2, 2.45, .06), Color(.10, .13, .14), .8)
	# the long table: hop on for the golden duck
	var ts := q.s0 + 9.
	var tx := -m * 2.2
	Kit.table(G, c.at(ts, tx), 2.3, 6.2, .78)
	c.solid(ts - 3.1, ts + 3.1, tx - 1.15, tx + 1.15, .78, .78)
	G.wedge("table", c.at(ts - 4.2, tx), Vector2(1.7, 2.2), .02, .76, K)
	c.solid(ts - 5.3, ts - 3.1, tx - .85, tx + .85, .02, .78, WorldGen.KICK)
	c.sec.loot.append([ts + 1.5, tx, 1.15, 2, null])
	G.box("metal", c.at(ts - 1.2, tx, .78, .2), Vector3(.9, .04, .6), Color(.5, .5, .5))
	c.dyn.append([_soft(c, ts + 5.4, m * 1.4, .22, .4), "bucket", c.at(ts + 5.4, m * 1.4)])
	G.sky = 1.

static func _soft(c: WorldGen.Ctx, s: float, x: float, hs: float, h: float) -> WorldGen.Box:
	var b := c.solid(s - hs, s + hs, x - hs, x + hs, h, h, WorldGen.SOFT)
	return b

## flat wall with a round opening of radius R sitting on the floor
static func wall_with_hole(G: Geo, T: Transform3D, hw: float, H: float, R: float, mat: String, up := 0.) -> void:
	var n := 20
	var P := []
	var Q := []
	for i in n + 1:
		var a := -PI * .5 + TAU * i / n
		var d := Vector2(cos(a), sin(a))
		P.append(Vector2(d.x * R, d.y * R + R + up))
		# project out to the rectangle
		var cx := Vector2(0, R + up)
		var k := 1e9
		if absf(d.x) > .001:
			k = minf(k, hw / absf(d.x))
		if d.y > .001:
			k = minf(k, (H + 3. - cx.y) / d.y)
		if d.y < -.001:
			k = minf(k, (cx.y + .3) / -d.y)
		Q.append(cx + d * maxf(k, R))
	for i in n:
		var a: Vector2 = P[i]
		var b: Vector2 = P[i + 1]
		var e: Vector2 = Q[i + 1]
		var f: Vector2 = Q[i]
		var B := G.buf(mat)
		var i0 := B.v.size()
		for p: Vector2 in [a, b, e, f]:
			G.vert(B, T * Vector3(p.x, p.y, 0), T.basis.z, T.basis.x, Color(.75, .75, .75, G.sky), p * Vector2(1, -1))
		B.ix.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
		G.quad("lead", T * Vector3(a.x, a.y, .12), T * Vector3(b.x, b.y, .12), T * Vector3(b.x + (b.x) * .08, b.y + (b.y - R - up) * .08, .12), T * Vector3(a.x + a.x * .08, a.y + (a.y - R - up) * .08, .12), Color(.35, .35, .35), Color(.35, .35, .35))

## eroded rock face around a tunnel mouth
static func cliff_hole(c: WorldGen.Ctx, R: float) -> void:
	var T := c.at(c.sec.s0, 0., R - .02)
	var rad := [R, R + .5, R + 1.4, R + 2.8, R + 5., R + 8., R + 12., R + 18., R + 27., R + 40., R + 60.]
	const N := 40
	var P := []
	for k in rad.size():
		var row := []
		for i in N + 1:
			var a := TAU * (i % N) / N
			var x: float = cos(a) * rad[k]
			var y: float = maxf(sin(a) * rad[k] * .72 if k > 3 else sin(a) * rad[k], -R - 2.)
			var o: float = rad[k] - R
			var z := (ZoneWild.ns(x * .16 + 7., y * .16) - .25) * minf(o * .8, 5.) + (ZoneWild.ns(x * .55, y * .55 + 5.) - .3) * minf(o, 1.6) - maxf(0., y - 9.) * .75
			var crag := (ZoneWild.ns(x * .055 + 11., 4.) * 1.5 + ZoneWild.ns(x * .19, 9.) * .45 - .75) * smoothstep(8., 40., o) * maxf(y, 0.) * .75
			row.append(T * Vector3(x, y + ZoneWild.ns(x * .1, 3.) * minf(o * .3, 6.) + crag, z - maxf(0., crag) * .5))
		P.append(row)
	# a wood on its ledges and a gate before the mouth
	var r := Scenery.rng(c.sec, 4)
	var W0: Array = {soil = ["t_sugi0", "t_sugi1", "sakura0", "t_sugi2"], snow = ["t_yuki0", "t_yuki1", "t_yuki2"], sand = ["t_acacia", "t_momiji1", "t_momiji0"], beach = ["t_palm0", "t_palm1"], xsoil = ["t_lum0", "t_lum1"], ash = ["t_burn0", "t_burn1"]}.get(c.sec.opt.portal, [])
	for i in 46 if not W0.is_empty() else 0:
		var p: Vector3 = P[r.randi_range(6, 10)][r.randi_range(2, 18)]
		c.inst(W0[r.randi() % W0.size()], Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(.7, 1.15)), p - Vector3(0, .5, 0)))
	Japan.torii(c.o, c.at(c.sec.s0 - .7, 0.), R * 2. + 5.5, 9.6)
	var B := c.o.buf(c.sec.opt.face)
	var B2 := c.o.buf(c.sec.opt.portal)
	for k in rad.size() - 1:
		for i in N:
			var q := [P[k][i], P[k][i + 1], P[k + 1][i + 1], P[k + 1][i]]
			var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized() * -1.
			var W := B2 if k > 8 else B
			var i0 := W.v.size()
			var ao := .55 if k == 0 else .95
			for p: Vector3 in q:
				var l := T.affine_inverse() * p
				c.o.vert(W, p, n, T.basis.x, Color(ao, ao, ao), Vector2(l.x, -l.y - l.z * .7))
			W.ix.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])

static func passage(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var hw := q.hw0
	var H := 4.8
	var L := float(q.s1 - q.s0)
	var F := c.at(q.s0, 0.)
	for e in [-1., 1.]:
		Kit.wall(c.o, F * Kit.O(e * (hw + 13.) * .5, 0, 0), 13. - hw, 0., 9.6, 2, 3.2, "stone", c.lod > 0, c.r)
		c.solid(q.s0 - .1, q.s0 + .5, e * hw, e * 14., 8., 8.).gate = 0.
		c.o.box("stone", F * Kit.O(e * (hw - .15), 0, .1), Vector3(.8, H, .7), Color(1.05, 1, .95), .7)
		for s in [-1.]:
			c.o.box("brick", F * Kit.O(e * 13., -14., -L * .5), Vector3(.5, 23.6, L), K, .6, "", 15)
	Kit.wall(c.o, F * Kit.O(0, 0, 0), hw * 2., H, 9.6, 3, 4., "stone", c.lod > 0, c.r)
	c.o.box("stone", F * Kit.O(0, H - .25, .1), Vector3(hw * 2. + 1., .6, .7), Color(1.05, 1, .95), .8, "", 63)
	c.o.box("lead", F * Kit.O(0, 9.4, -L * .5), Vector3(26.6, .4, L), Color(.7, .7, .75), .8)
	Kit.coping(c.o, F * Kit.O(0, 0, -L * .5), 26.4, L, 9.8, .5)
	Kit.chimney(c.o, F * Kit.O(6., 9.7, -5.), 4.4, 1.2, 3., 8, c.lod > 0, c.r)
	Kit.chimney(c.o, F * Kit.O(-8.4, 9.7, -9.), 1.2, 3.4, 3.4, 3, c.lod > 0, c.r)
	var G := c.i
	for e in [-1., 1.]:
		var n := 7
		for i in n:
			var s := q.s0 + (i + .5) * L / n
			var o := .25 + .6 * exp(-minf(s - q.s0, q.s1 - s) / 4.)
			G.sky = o
			var T := c.at(s, e * hw, 0., -e * PI * .5)
			G.quad("stone", T * Vector3(-L * .5 / n, 0, 0), T * Vector3(L * .5 / n, 0, 0), T * Vector3(L * .5 / n, H, 0), T * Vector3(-L * .5 / n, H, 0), Color(.75, .72, .68), Color(.9, .87, .82), Vector2(i * L / n, 0))
			if i % 2:
				G.box("stone", T, Vector3(.7, H, .5), Color(1, .97, .92), .7)
			var U := c.at(s, 0.)
			if e > 0:
				G.quad("conc2", U * Vector3(-hw, H, -L * .5 / n), U * Vector3(hw, H, -L * .5 / n), U * Vector3(hw, H, L * .5 / n), U * Vector3(-hw, H, L * .5 / n), Color(.7, .7, .7), Color(.7, .7, .7))
				if i % 2:
					G.box("conc2", U * Kit.O(0, H - .4, 0), Vector3(hw * 2., .4, .5), Color(.8, .8, .8), .9, "", 63)
	G.sky = 1.
	for i in 2:
		var T := c.at(q.s0 + 7. + i * 11., 0., H - .16)
		G.box("glow", T, Vector3(.8, .12, .5), Color(1., .92, .8), 1., "", 63)
		c.sec.lamps.append([T.origin - Vector3(0, .5, 0), Color(1, .88, .70), 2.6, 10.])
	var m := 1. if c.r.randf() < .5 else -1.
	for i in 3:
		Zones.soft(c, "wheelie", q.s0 + 7. + i * 1.1, m * (hw - .6), .33, 1., -m * PI * .5)
	Zones.soft(c, "bag", q.s0 + 12., m * (hw - .7), .3, .5)
	Zones.kick(c, q.s0 + 17., -m * 1.8, 2.8, .95)
	Zones.arc(c, q.s0 + 18.5, -m * 1.8, 5, 1.2, 10.)
	Zones.ducks(c, q.s0 + 3., m * 1., 4)
	c.o.box("stone", c.at(q.s1, 0.) * Kit.O(0, H - .2, -.1), Vector3(hw * 2. + 1., .6, .5), Color(1, 1, 1), .8, "", 63)

static func pipe(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var out := q.zone == 0
	var mat: String = {sewer = "sewer", rust = "rust", conc = "conc"}.get(q.flow, "conc")
	Kit.pipe_shell(c, q.s0, q.s1, q.R + .03, mat, Color(.85, .85, .85), out)
	var n := int((q.s1 - q.s0) / 9.)
	for i in range(1, n):
		var s := q.s0 + i * 9.
		# joint collar
		var T := c.at(s, 0., q.R + .03)
		for j in 20:
			var a0 := TAU * j / 20.
			var a1 := TAU * (j + 1) / 20.
			var r0 := q.R - .10
			if sin(a0) > -.55:
				c.i.quad("verm" if q.zone == 1 else mat, T * Vector3(cos(a0) * q.R, sin(a0) * q.R, .15), T * Vector3(cos(a1) * q.R, sin(a1) * q.R, .15), T * Vector3(cos(a1) * r0, sin(a1) * r0, .15), T * Vector3(cos(a0) * r0, sin(a0) * r0, .15), Color(.9, .9, .9, .05), Color(.9, .9, .9, .05))
				c.i.quad("verm" if q.zone == 1 else mat, T * Vector3(cos(a0) * r0, sin(a0) * r0, .15), T * Vector3(cos(a1) * r0, sin(a1) * r0, .15), T * Vector3(cos(a1) * r0, sin(a1) * r0, -.15), T * Vector3(cos(a0) * r0, sin(a0) * r0, -.15), Color(.6, .6, .6, .05), Color(.6, .6, .6, .05))
		if i % 2 == 0:
			var L := c.at(s + 2., 0., q.R * 2. - .25)
			c.i.box("glow", L, Vector3(.5, .12, .5), Color(1., .72, .42), 1., "", 63)
			q.lamps.append([L.origin - Vector3(0, .7, 0), Color(1, .70, .44), 6.5, 15.])
		if i % 3 == 1:
			var e := 1. if i % 2 else -1.
			Zones.jet(c, c.at(s + 4., e * q.R * .72, q.R * 1.72, -e * PI * .5), .7, q.R * 1.2, 1.2)
			q.falls.append(s + 4.)
		Zones.ducks(c, s, sin(i * 1.9) * q.R * .6, 3, 0., 2.4)
	if q.opt.has("portal"):
		var pm: String = q.opt.portal
		if pm == "conc":
			wall_with_hole(c.o, c.at(q.s0, 0., -.02), 30., 12., q.R, pm)
		else:
			cliff_hole(c, q.R)
		c.o.lathe("conc", c.at(q.s0, 0., q.R) * Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(0, 0, -.2)), [Vector2(q.R + .9, 0), Vector2(q.R + .9, .8), Vector2(q.R + .02, .8), Vector2(q.R + .02, 0)], 28, Color(.8, .8, .8))
		for e in [-1., 1.]:
			c.solid(q.s0 - .2, q.s0 + .4, e * (q.R - .1), e * 40., 9., 9.).gate = 0.
	elif out:
		sides(c, 0., false, 9.)

static func half(c: WorldGen.Ctx) -> void:
	var q := c.sec
	sides(c, 0., false, 6.7)
	for e in [-1., 1.]:
		var P := []
		var n := 20
		for i in n + 1:
			var s := lerpf(q.s0 + .1, q.s1 - .1, float(i) / n)
			P.append(c.tr.pos(s, e * q.hw0, c.tr.y(s) + q.off(s, q.hw0) + .02))
		c.o.tube("metal", P, .09, 6, Color(.35, .35, .36))
		for i in n:
			var a: Vector3 = P[i]
			var b: Vector3 = P[i + 1]
			var d := Vector3(0, -7, 0)
			if e > 0:
				c.o.quad("conc", b + d, a + d, a, b, Color(.7, .7, .7), Color(.9, .9, .9))
			else:
				c.o.quad("conc", a + d, b + d, b, a, Color(.7, .7, .7), Color(.9, .9, .9))
	# deck of the roof either side of the trough, lower down
	for e in [-1., 1.]:
		var T := c.at((q.s0 + q.s1) * .5, e * 9.)
		c.o.box("lead", c.at((q.s0 + q.s1) * .5, e * 9.4, -3.2), Vector3(8., .2, q.s1 - q.s0), Color(.6, .62, .68), 1.)
	for i in 4:
		var s := q.s0 + 5. + i * 7.
		# expansion joints across the trough
		var P := []
		for j in 13:
			var x := lerpf(-q.hw0, q.hw0, j / 12.)
			P.append(c.tr.pos(s, x, c.tr.y(s) + q.off(s, x) + .005))
		c.o.tube("rust", P, .035, 4, Color(.5, .4, .35))
	Zones.ducks(c, q.s0 + 6., -3.4, 5, 1.1)
	Zones.ducks(c, q.s0 + 24., 2.8, 4, -.8)
	Zones.kick(c, q.s1 - 3., 0., 3.4, 1.1)

static func chute(c: WorldGen.Ctx) -> void:
	var q := c.sec
	# a collapsed terrace: the slope runs down between broken walls into the street
	for e in [-1., 1.]:
		var n := 9
		for i in n:
			var s := q.s0 + (i + .5) * (q.s1 - q.s0) / n
			var hw := q.hw(s)
			var h := 4.6 - 3. * sin(i * 2.1) * .5
			var T := c.at(s, e * (hw + .35))
			c.o.box("brick", T * Kit.O(0, -3, 0), Vector3(.7, h + 3., (q.s1 - q.s0) / n + .1), K, .6)
			c.o.box("coping", T * Kit.O(0, h, 0), Vector3(.9, .14, (q.s1 - q.s0) / n + .1), Color(.9, .9, .85), .8, "", 63)
	var n := 3
	for e in [-1., 1.]:
		for i in n:
			var s := q.s0 + (i + .5) * 13.8
			c.inst("block%d" % [0, 1, 7, 6][c.r.randi() % 4], c.at(s, e * (q.hw(s) + .9), -4., -e * PI * .5))
	Zones.ducks(c, q.s0 + 6., -3., 5, 1.)
	Zones.ducks(c, q.s0 + 25., 3., 4, -.6)
	hatch(c, q.s0 + 9., 4.8, 3.4, 3.4, .2, .8)
	q.lanes.append([q.s0 + 8., q.s1 - 4., -2., 2., 6.])
	Zones.pebbles(c, q.s0 + 20., -6.6, 1.4)

static func street(c: WorldGen.Ctx) -> void:
	var q := c.sec
	sides(c, 0., true, 1.6)
	var L := q.s1 - q.s0
	var m := 1. if c.r.randf() < .5 else -1.
	for i in int(L / 17.):
		ZoneDress.lines(c, q.s0 + 9. + i * 17., q.hw0 + 1.5, 6.6)
	# railings along the flooded pavements
	for i in int(L / 12.):
		var s := q.s0 + 6. + i * 12.
		for e in [-1., 1.]:
			c.inst("lamp", c.at(s + (6. if e > 0 else 0.), e * (q.hw0 + .7), -.4))
	var u := 12.
	var k := 0
	while u < L - 12.:
		var s := q.s0 + u
		match (k + q.sd) % 5:
			0:
				var x := 4.6 * m
				car(c, s, x, c.r.randf_range(-.4, .4))
				Zones.ducks(c, s, -3. * m, 5, .3)
			1:
				# floating planks form a ramp
				var x := -2.4 * m
				c.o.wedge("planks", c.at(s, x), Vector2(3.4, 5.), .02, 1.1, K)
				c.o.wedge("planks", c.at(s - .1, x + .2, .02), Vector2(3.0, 4.6), .02, 1.12, Color(.8, .8, .8))
				c.solid(s - 2.5, s + 2.5, x - 1.7, x + 1.7, .02, 1.1, WorldGen.KICK)
				Zones.arc(c, s + 2., x, 6, 1.7, 13., true)
				car(c, s + 6., x, 1.5)
			2:
				for j in 5:
					floaty(c, ["crate", "drumblue", "tote", "tyre", "drumred"][j], s + j * 2.6, c.r.randf_range(-7., 7.))
			3:
				car(c, s, -5. * m, .2)
				car(c, s + 3., 2.4 * m, 1.2)
			4:
				# fallen lamp and scaffold boards to duck under
				var x := 2. * m
				c.o.tube("metal", [c.at(s, x - 6., 1.35).origin, c.at(s, x + 6., 1.55).origin], .11, 8, Color(.45, .44, .40))
				c.o.tube("metal", [c.at(s + .5, x - 6., 1.9).origin, c.at(s + .5, x + 6., 1.75).origin], .07, 8, Color(.5, .3, .1))
				for e in [-6., 6.]:
					c.o.tube("metal", [c.at(s, x + e, -1.).origin, c.at(s, x + e, 3.6).origin], .08, 8, Color(.45, .44, .40))
				c.solid(s - .2, s + .7, x - 6., x + 6., 1.9, 1.9, WorldGen.LOWBAR, 1.0)
				Zones.ducks(c, s - 5., x, 4)
		k += 1
		u += Zones.step(q) * 1.15
	q.lanes.append([q.s0 + 20., q.s0 + 50., -1.8, 1.8, 6.])

static func car(c: WorldGen.Ctx, s: float, x: float, a: float) -> void:
	var at := Guard.fit(c, s, x, 2.1 * absf(cos(a)) + .9 * absf(sin(a)), .9 * absf(cos(a)) + 2.1 * absf(sin(a)), 0, .85, 4.)
	if is_nan(at.x):
		return
	s = at.x
	x = at.y
	var T := c.at(s, x, -.42, a)
	T.basis = T.basis * Basis(Vector3.RIGHT, .05)
	c.inst("car%d" % (c.r.randi() % 5), T)
	var l := 2.1 * absf(cos(a)) + .9 * absf(sin(a))
	var w := .9 * absf(cos(a)) + 2.1 * absf(sin(a))
	c.solid(s - l, s + l, x - w, x + w, .85, .85)

static func floaty(c: WorldGen.Ctx, key: String, s: float, x: float) -> void:
	var at := Guard.fit(c, s, x, .4, .4, WorldGen.SOFT, .5, 6.)
	if is_nan(at.x):
		return
	s = at.x
	x = at.y
	var b := c.solid(s - .4, s + .4, x - .4, x + .4, .5, .5, WorldGen.SOFT)
	b.tag = key
	b.amp = .001
	b.frq = 1.
	b.pha = c.r.randf() * 6.
	b.vs = c.r.randf_range(.5, 2.5)
	b.bob = -.28
	c.dyn.append([b, key, c.at(s, x)])

# ---------------------------------------------------------------- drains
## brick barrel vault with ledges
static func vault(c: WorldGen.Ctx, s0: float, s1: float, x0: float, x1: float, h: float, lamps := true) -> void:
	var G := c.i
	var n := maxi(1, int((s1 - s0) / 2.))
	var xc := (x0 + x1) * .5
	var hw := (x1 - x0) * .5
	var prof := [Vector2(-hw, -1.), Vector2(-hw, .28), Vector2(-hw - .7, .28), Vector2(-hw - .7, h * .42)]
	for i in range(1, 12):
		var a := PI - PI * i / 12.
		prof.append(Vector2(cos(a) * (hw + .7), h * .42 + sin(a) * h * .58))
	prof.append_array([Vector2(hw + .7, h * .42), Vector2(hw + .7, .28), Vector2(hw, .28), Vector2(hw, -1.)])
	var B := G.buf("sewer")
	for q in prof.size() - 1:
		var a: Vector2 = prof[q]
		var b: Vector2 = prof[q + 1]
		var nn := Vector2(b.y - a.y, -(b.x - a.x)).normalized()
		var base := B.v.size()
		for i in n + 1:
			var s := lerpf(s0, s1, float(i) / n)
			var F := c.at(s, xc)
			var t := .8 + .2 * sin(s * .9 + q)
			for p: Vector2 in [a, b]:
				var w := .55 if p.y < .5 else 1.
				var N := nn
				if q >= 3 and q <= 14:
					N = Vector2(-p.x / (hw + .7), -maxf(0., p.y - h * .42) / (h * .58)).normalized()
				G.vert(B, F * Vector3(p.x, p.y, 0), F.basis * Vector3(N.x, N.y, 0), F.basis.z, Color(t * w, t * w, t * w, maxf(.03, c.sec.sky0)), Vector2(-s + s0, p.y if absf(nn.x) > .5 else p.x + q))
		for i in n:
			var k := base + i * 2
			B.ix.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	var i := 0
	var s := s0 + 4.
	while s < s1 - 2.:
		# ribs and lamps
		var F := c.at(s, xc)
		for q in range(3, 15):
			var a: Vector2 = prof[q]
			var b: Vector2 = prof[q + 1]
			var o := Vector2(0, h * .42)
			var ka := a + (o - a) * .055
			var kb := b + (o - b) * .055
			G.quad("verm", F * Vector3(a.x, a.y, .3), F * Vector3(ka.x, ka.y, .3), F * Vector3(kb.x, kb.y, .3), F * Vector3(b.x, b.y, .3), Color(.9, .9, .9, .05), Color(.9, .9, .9, .05))
			G.quad("verm", F * Vector3(ka.x, ka.y, .3), F * Vector3(ka.x, ka.y, -.3), F * Vector3(kb.x, kb.y, -.3), F * Vector3(kb.x, kb.y, .3), Color(1, 1, 1, .05), Color(1, 1, 1, .05))
		if lamps and i % 2 == 0:
			var e := 1. if i % 4 == 0 else -1.
			var L := c.at(s + 1.5, xc + e * (hw + .45), h * .52)
			G.lathe("dark", L, [Vector2(.02, .32), Vector2(.16, .22), Vector2(.17, .18)], 10, Kit.DARK)
			G.ball("glow", Transform3D(Basis().scaled(Vector3(.11, .15, .11)), L.origin), 10, 6, Color(1., .66, .34))
			c.sec.lamps.append([L.origin - F.basis.x * e * .5, Color(1., .66, .38), 8., 15.])
		i += 1
		s += 6.
	# service pipes
	for e in [-1.]:
		var P := []
		for k in n + 1:
			P.append(c.at(lerpf(s0, s1, float(k) / n), xc + e * (hw + .52), h * .36).origin)
		G.tube("rust", P, .13, 8, Color(.7, .7, .7, .05))

static func outlet(c: WorldGen.Ctx, s: float, e: float, hw: float, y: float) -> void:
	var T := c.at(s, e * (hw + .75), y, -e * PI * .5)
	c.i.lathe("rust", T * Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3.ZERO), [Vector2(.48, 0), Vector2(.48, .5), Vector2(.56, .5), Vector2(.56, .62), Vector2(.40, .62), Vector2(.40, .1), Vector2(0, .1)], 14, Color(.7, .7, .7, .06))
	Zones.jet(c, T * Kit.O(0, .05, .55), .75, y + .1, 1.6)
	c.sec.falls.append(s)

static func tunnel(c: WorldGen.Ctx) -> void:
	var q := c.sec
	vault(c, q.s0, q.s1, -q.hw0, q.hw0, 5.2)
	var L := q.s1 - q.s0
	var u := 12.
	var k := q.sd % 4
	while u < L - 8.:
		var s := q.s0 + u
		var m := 1. if (k + q.sd / 7) % 2 else -1.
		match k % 4:
			0:
				# brick pier in the channel
				c.i.box("sewer", c.at(s, m * 1.8, -1.), Vector3(1.9, 6.5, 1.4), Color(1, 1, 1, .04), .6)
				c.i.box("stone", c.at(s, m * 1.8, -.2), Vector3(2.1, .8, 1.6), Color(.6, .6, .6, .04), .6)
				c.solid(s - .8, s + .8, m * 1.8 - 1.05, m * 1.8 + 1.05, 6., 6.)
				Zones.ducks(c, s - 5., -m * 2.2, 5)
			1:
				low_pipe(c, s, q.hw0)
				Zones.ducks(c, s - 4., 0., 4)
			2:
				outlet(c, s, m, q.hw0, 2.2)
				for j in 3:
					floaty(c, ["drumred", "crate", "tyre"][j], s + 2. + j * 2.4, c.r.randf_range(-3., 3.))
			3:
				var x := Zones.kick(c, s, m * 1.6, 2.8, 1.)
				if not is_nan(x):
					Zones.arc(c, s + 1.6, x, 5, 1.1, 11., true)
					c.i.box("conc", c.at(s + 4.4, x, -.5), Vector3(3.2, 1.2, 1.2), Color(1, 1, 1, .05), .6)
					c.solid(s + 3.8, s + 5., x - 1.6, x + 1.6, .7, .7)
		k += 1
		u += Zones.step(q)

static func low_pipe(c: WorldGen.Ctx, s: float, hw: float) -> void:
	c.i.tube("rust", [c.at(s, -hw - .7, 1.55).origin, c.at(s, hw + .7, 1.55).origin], .42, 12, Color(.9, .85, .8, .06))
	for e in [-hw * .5, hw * .5]:
		c.i.tube("rust", [c.at(s, e - .1, 1.55).origin, c.at(s, e + .1, 1.55).origin], .55, 12, Color(.7, .6, .5, .06))
	c.solid(s - .42, s + .42, -hw - .5, hw + .5, 2., 2., WorldGen.LOWBAR, 1.05)

static func fork(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var a := q.s0 + 14.
	var b := q.s1 - 9.
	vault(c, q.s0, a, -q.hw0, q.hw0, 6.8)
	vault(c, b, q.s1, -q.hw0, q.hw0, 6.8, false)
	vault(c, a, b, -q.hw0, -1.4, 5.)
	vault(c, a, b, 1.4, q.hw0, 5.)
	# wall between big and small bores
	for z in [a, b]:
		var T := c.at(z, 0.) if z == a else c.at(z, 0., 0., PI)
		c.i.box("sewer", T * Kit.O(0, 4.2, -.3), Vector3(19., 4., .4), Color(1, 1, 1, .04), .8, "", 63)
	c.i.box("stone", c.at(a + .4, 0., -1.), Vector3(2.8, 6., 1.2), Color(.85, .85, .85, .05), .6)
	c.piece()
	c.solid(a - .2, b, -1.4, 1.4, 7., 7.).gate = 4.9 if q.sd % 2 else -4.9
	var m := 1. if q.sd % 2 else -1.
	# calm side: ducks. fast side: strong current, obstacles, golden duck
	Zones.ducks(c, a + 2., m * 4.9, 11, 0., 3.2)
	q.lanes.append([a - 6., b, minf(-m * 1.4, -m * 8.4), maxf(-m * 1.4, -m * 8.4), 8.])
	c.grp = q.boxes[-1].grp
	low_half(c, a + 12., -m * 4.9)
	c.end()
	Zones.kick(c, a + 22., -m * 4.9, 3., 1.)
	Zones.arc(c, a + 23.5, -m * 4.9, 5, 1.2, 12., true)
	c.sec.loot.append([b - 3., -m * 4.9, .5, 1, null])
	for e in [-4.9, 4.9]:
		q.lamps.append([c.at(a - 3.5, e, 4.6).origin, Color(1., .72, .45), 6., 11.])
	# sign over the split
	c.i.box("paint", c.at(a, -m * 4.9, 3.6), Vector3(2.6, .7, .08), YEL_, 1., "", 63)

const YEL_ := Color(.80, .42, .02)
static func low_half(c: WorldGen.Ctx, s: float, x: float) -> void:
	c.i.tube("rust", [c.at(s, x - 4.1, 1.5).origin, c.at(s, x + 4.1, 1.5).origin], .36, 12, Color(.9, .85, .8, .06))
	c.solid(s - .4, s + .4, x - 3.5, x + 3.5, 1.9, 1.9, WorldGen.LOWBAR, 1.05)

static func cistern(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var G := c.i
	var hw := q.hw0
	var H := 8.6
	var L := float(q.s1 - q.s0)
	for e in [-1., 1.]:
		var T := c.at(q.s0 + L * .5, e * hw, 0., -e * PI * .5)
		G.quad("sewer", T * Vector3(-L * .5, -1., 0), T * Vector3(L * .5, -1., 0), T * Vector3(L * .5, H, 0), T * Vector3(-L * .5, H, 0), Color(.6, .6, .6, .05), Color(.9, .9, .9, .05))
	# entrance and exit walls round the vault openings
	for z in [[q.s0 + .05, 0.], [q.s1 - .05, 0.]]:
		var T := c.at(z[0], 0., 0., PI if z[0] < q.s0 + 1. else 0.)
		for e in [-1., 1.]:
			G.quad("sewer", T * Vector3(e * 9.25 - 3.75, -1., 0), T * Vector3(e * 9.25 + 3.75, -1., 0), T * Vector3(e * 9.25 + 3.75, H, 0), T * Vector3(e * 9.25 - 3.75, H, 0), Color(.6, .6, .6, .05), Color(.9, .9, .9, .05))
		G.quad("sewer", T * Vector3(-5.6, 5., 0), T * Vector3(5.6, 5., 0), T * Vector3(5.6, H, 0), T * Vector3(-5.6, H, 0), Color(.8, .8, .8, .05), Color(.9, .9, .9, .05))
	for e in [-1., 1.]:
		c.solid(q.s1 - .5, q.s1 + .2, e * 5.2, e * 14., 8., 8.).gate = 0.
	# columns and groined arches
	var rows := 6
	var xs := [-9.6, -3.2, 3.2, 9.6]
	for i in rows:
		var s := q.s0 + 8. + i * (L - 14.) / (rows - 1)
		for x: float in xs:
			var skip := (i + int(x > 0) + q.sd) % 3 == 0 and absf(x) < 4.
			if skip and i < rows - 1:
				Zones.ducks(c, s - 3., x, 3)
				continue
			var T := c.at(s, x, -1.)
			G.box("stone", T, Vector3(1.7, 1.5, 1.7), Color(.55, .55, .55, .06), .5)
			G.lathe("stone", T * Kit.O(0, 1.5, 0), [Vector2(.70, 0), Vector2(.62, .2), Vector2(.58, 3.6), Vector2(.64, 3.8), Vector2(.95, 4.4)], 14, Color(.8, .8, .8, .06))
			G.box("stone", T * Kit.O(0, 5.9, 0), Vector3(1.9, .35, 1.9), Color(.8, .8, .8, .06), .8, "", 63)
			c.solid(s - .8, s + .8, x - .8, x + .8, 7., 7.)
		for j in 5:
			# transverse arches
			var x0: float = [-13., -9.6, -3.2, 3.2, 9.6][j]
			var x1: float = [-9.6, -3.2, 3.2, 9.6, 13.][j]
			arch(G, c.at(s, (x0 + x1) * .5, 5.2), (x1 - x0) * .5, H - 5.2, .8)
	# ceiling bays with light wells
	for i in 6:
		var s := q.s0 + (i + .5) * L / 6.
		var T := c.at(s, 0., H)
		var l := L / 12.
		var well := i in [1, 3, 4]
		var wx: float = [0., -6.4, 6.4][i % 3]
		if well:
			for e in [[-13., wx - 1.3], [wx + 1.3, 13.]]:
				G.quad("sewer", T * Vector3(e[0], 0, -l), T * Vector3(e[1], 0, -l), T * Vector3(e[1], 0, l), T * Vector3(e[0], 0, l), Color(.6, .6, .6, .06), Color(.6, .6, .6, .06))
			for e in [[-l, -1.3], [1.3, l]]:
				G.quad("sewer", T * Vector3(wx - 1.3, 0, e[0]), T * Vector3(wx + 1.3, 0, e[0]), T * Vector3(wx + 1.3, 0, e[1]), T * Vector3(wx - 1.3, 0, e[1]), Color(.6, .6, .6, .06), Color(.6, .6, .6, .06))
			for e in 4:
				var W := T * Kit.O(wx, 0, 0, e * PI * .5)
				G.quad("sewer", W * Vector3(-1.3, 0, -1.3), W * Vector3(1.3, 0, -1.3), W * Vector3(1.3, 3.5, -1.3), W * Vector3(-1.3, 3.5, -1.3), Color(.8, .8, .8, .4), Color(1, 1, 1, 1.))
			G.quad("glow", T * Vector3(wx - 1.3, 3.5, -1.3), T * Vector3(wx + 1.3, 3.5, -1.3), T * Vector3(wx + 1.3, 3.5, 1.3), T * Vector3(wx - 1.3, 3.5, 1.3), Color(.75, .85, 1.), Color(.75, .85, 1.))
			for e in 5:
				G.box("dark", T * Kit.O(wx - 1.1 + e * .55, .1, 0), Vector3(.07, .1, 2.6), Kit.DARK, 1., "", 63)
			shaft(c, T * Kit.O(wx, 0, 0), 1.25, H, Color(.62, .78, 1.))
			q.lamps.append([T * Vector3(wx, -4.6, 0), Color(.80, .90, 1.), 7., 16.])
			Zones.ducks(c, s - 2., wx, 4)
			if i == 3:
				c.sec.loot.append([s + 11., wx, .5, 2, null])
		else:
			G.quad("sewer", T * Vector3(-13., 0, -l), T * Vector3(13., 0, -l), T * Vector3(13., 0, l), T * Vector3(-13., 0, l), Color(.6, .6, .6, .06), Color(.6, .6, .6, .06))
	for i in 3:
		outlet(c, q.s0 + 14. + i * 18., 1. if i % 2 else -1., hw - .9, 3.4)
		floaty(c, ["drumblue", "crate", "drumred"][i], q.s0 + 20. + i * 13., c.r.randf_range(-8., 8.))

static func arch(G: Geo, T: Transform3D, hw: float, h: float, d: float) -> void:
	var n := 8
	for i in n:
		var a0 := PI - PI * i / n
		var a1 := PI - PI * (i + 1) / n
		var p0 := Vector2(cos(a0) * (hw - .5), sin(a0) * (h - .4))
		var p1 := Vector2(cos(a1) * (hw - .5), sin(a1) * (h - .4))
		for e in [1., -1.]:
			var z: float = e * d * .5
			var q := [Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), Vector3(p1.x, h, z), Vector3(p0.x, h, z)]
			if e < 0:
				q = [q[1], q[0], q[3], q[2]]
			G.quad("sewer", T * q[0], T * q[1], T * q[2], T * q[3], Color(.8, .8, .8, .06), Color(.7, .7, .7, .06))
		G.quad("stone", T * Vector3(p0.x, p0.y, -d * .5), T * Vector3(p1.x, p1.y, -d * .5), T * Vector3(p1.x, p1.y, d * .5), T * Vector3(p0.x, p0.y, d * .5), Color(.6, .6, .6, .06), Color(.6, .6, .6, .06))

## visible beam of light
static func shaft(c: WorldGen.Ctx, T: Transform3D, w: float, h: float, col: Color) -> void:
	for e in 3:
		var a := e * PI / 3.
		var x := Vector3(cos(a), 0, sin(a))
		var B := c.fall.buf("beam")
		var i := B.v.size()
		for p in [[-w, 0., 0.], [w, 0., 1.], [w * 1.9, -h, 1.], [-w * 1.9, -h, 0.]]:
			c.fall.vert(B, T * (x * p[0] + Vector3(0, p[1], 0)), T.basis.z, T.basis.x, Color(col, 1.), Vector2(p[2], -p[1] / h))
		B.ix.append_array([i, i + 1, i + 2, i, i + 2, i + 3])

static func drop(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var G := c.i
	var y0 := c.tr.y(q.g0)
	var y1 := c.tr.y(q.g1 + 2.)
	vault(c, q.s0, q.g0 - 5., -q.hw0, q.hw0, 5.4)
	# round shaft room
	var T := c.at((q.g0 + q.g1) * .5, 0.)
	T.origin.y = y1 - c.tr.oy - 1.
	var top := y0 - y1 + 9.
	var R := 13.
	for i in 24:
		var a0 := TAU * i / 24.
		var a1 := TAU * (i + 1) / 24.
		var p0 := Vector3(cos(a0) * R, 0, sin(a0) * R)
		var p1 := Vector3(cos(a1) * R, 0, sin(a1) * R)
		var front := absf(p0.x + p1.x) * .5 < 6.6
		var lo := 0.
		if front and p0.z > 0.: # inlet side
			G.quad("sewer", T * p0, T * p1, T * (p1 + Vector3(0, y0 - y1 + .9, 0)), T * (p0 + Vector3(0, y0 - y1 + .9, 0)), Color(.6, .6, .6, .06), Color(.8, .8, .8, .06))
			lo = y0 - y1 + 6.
		elif front:
			lo = 6.2
		G.quad("sewer", T * (p0 + Vector3(0, lo, 0)), T * (p1 + Vector3(0, lo, 0)), T * (p1 + Vector3(0, top, 0)), T * (p0 + Vector3(0, top, 0)), Color(.7, .7, .7, .06), Color(1, 1, 1, .25))
	G.lathe("glow", T * Kit.O(0, top, 0), [Vector2(0, 0), Vector2(R, -.05)], 24, Color(.55, .65, .8), null, true)
	for i in 6:
		G.box("dark", T * Kit.O(-7.5 + i * 3., top - .3, 0), Vector3(.25, .3, R * 2.), Kit.DARK, 1., "", 63)
	shaft(c, T * Kit.O(0, top, 0), 3.4, top, Color(.62, .78, 1.))
	q.lamps.append([T * Vector3(0, 5., 0), Color(.80, .90, 1.), 8., 22.])
	q.lamps.append([T * Vector3(0, y0 - y1 + 3., 2.), Color(.80, .90, 1.), 6., 16.])
	vault(c, q.g1 + 5., q.s1, -q.hw0, q.hw0, 5.4)
	Zones.arc(c, q.g0 - 1., 0., 7, 1., 9., true)
	Zones.ducks(c, q.g1 + 8., 0., 4)
