class_name ZoneStorm
## The three disaster routes: an avalanche valley, a flooded railway and a desert under a sandstorm.
const K := Color(1, 1, 1)
const TRK := [-5.6, 0., 5.6] ## track centre lines; every train and wagon stands on one of them
const CAR := 12.6 ## length of a wagon over the couplings
const MUD := Color(1.30, 1.02, .74) ## adobe

## box centred on T
static func bx(g: Geo, m: String, T: Transform3D, s: Vector3, col := K, ao := .7) -> void:
	g.box(m, Transform3D(T.basis, T.origin - T.basis.y * s.y * .5), s, col, ao, "", 63)

static func build(c: WorldGen.Ctx) -> void:
	var q := c.sec
	match q.kind:
		"slope", "narrows", "split":
			ZoneWild.banks(c)
			if q.opt.get("empty", false):
				Zones.ducks(c, q.s0 + 8., 0., 6)
				return
			match q.kind:
				"slope":
					ZoneWild.rocks(c)
					pines(c)
				"narrows":
					narrows(c)
				"split":
					split(c)
		"line", "station", "crossing", "trestle", "railtunnel", "yard":
			rail(c)
		"dunes", "ruins", "pillars":
			ZoneWild.banks(c)
			crests(c)
			if q.opt.get("empty", false):
				Zones.ducks(c, q.s0 + 8., 0., 6)
				return
			match q.kind:
				"dunes":
					ZoneWild.rocks(c)
					drifts(c, 2)
				"ruins":
					ruins(c)
				"pillars":
					pillars(c)
		_:
			ZoneWild.build(c)

# ---------------------------------------------------------------- snow
## snapped pines lying on the banks, crowns pointing downhill
static func pines(c: WorldGen.Ctx) -> void:
	var q := c.sec
	for i in 4:
		var e := 1. if (i + q.sd) % 2 else -1.
		var s := q.s0 + 8. + i * (q.s1 - q.s0 - 12.) / 4.
		var o := c.r.randf_range(4.5, 8.)
		var T := ZoneWild.place(c, s, e, o, q.opt.get("g", 0.), c.r.randf_range(.5, .75), .3)
		T.basis = c.at(s, 0., 0., c.r.randf_range(-.4, .4)).basis * Basis(Vector3.RIGHT, -1.35) * Basis.from_scale(Vector3.ONE * .6)
		c.inst(["t_yuki0", "t_yuki1"][i % 2], T)

static func narrows(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var m := 1. if q.sd % 2 else -1.
	var u := 10.
	var k := q.sd % 3
	while u < q.s1 - q.s0 - 7.:
		var s := q.s0 + u
		var hw := q.hw(s)
		match k % 4:
			0:
				icicle(c, s, m * hw * .42)
				Zones.ducks(c, s - 3., -m * hw * .4, 4)
			1:
				ZoneWild.log_over(c, s, 0.)
				Zones.ducks(c, s - 5., m * .8, 4)
			2:
				ZoneWild.rock(c, s, -m * hw * .5, 1.5)
				icicle(c, s + 7., m * hw * .3)
				Zones.ducks(c, s - 2., m * hw * .45, 3)
			3:
				var half := (hw * 2. - 3.2) * .5
				ZoneWild.low_log(c, s, m * (hw - half), half)
				Zones.arc(c, s - 4., 0., 5, 1.1, 9.)
		k += 1
		m = -m
		u += Zones.step(q)
	# a frozen lip of icicles hangs from the rock on both sides
	for e in [-1., 1.]:
		for i in int((q.s1 - q.s0) / 5.):
			var s := q.s0 + 3. + i * 5. + c.r.randf() * 2.
			var g := lerpf(q.opt.get("g0", 0.), q.opt.get("g", 0.), smoothstep(0., .3, (s - q.s0) / (q.s1 - q.s0)))
			if g < .5:
				continue
			var y := ZoneWild.bank_h(s, e, 1.6, g)
			for j in 3:
				ice(c.o, c.at(s + j * .7, e * (q.hw(s) + 1.5), y), .16 + .1 * c.r.randf(), 1.2 + c.r.randf() * 1.8)

static func ice(g: Geo, T: Transform3D, r: float, h: float) -> void:
	g.lathe("ceramic", T, [Vector2(0, -h), Vector2(r * .35, -h * .6), Vector2(r * .8, -h * .2), Vector2(r, .1), Vector2(0, .3)], 8, Color(.30, .62, .82), Color(.80, .94, 1.))

static func icicle(c: WorldGen.Ctx, s: float, x: float) -> void:
	var g := Geo.new()
	for i in 4:
		var a := i * 1.7
		ice(g, Kit.O(cos(a) * .35 * minf(i, 1), 2.2 - i * .25, sin(a) * .35 * minf(i, 1)), .52 - i * .06, 2.9 - i * .4)
	g.ball("snow", Transform3D(Basis.from_scale(Vector3(1.25, .35, 1.1)), Vector3(0, .05, 0)), 12, 6, K)
	Zones.faller(c, g, s, x, .8, .85, 1.9, 12.)

## a rock island parts the river: the calm side carries the ducks, the fast side carries you further
static func split(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var m := 1. if q.sd % 2 else -1.
	var a := q.s0 + 16.
	var n := 5
	c.piece()
	for i in n:
		ZoneWild.rock(c, a + i * 7.2, sin(i * 1.9) * .5, 1.9 if i in [1, 2, 3] else 1.5)
	c.end()
	Zones.ducks(c, a - 6., m * 4.8, 11, 0., 3.6)
	q.lanes.append([a - 6., a + 36., -m * 5. - 2., -m * 5. + 2., 7.])
	ZoneWild.rock(c, a + 14., -m * q.hw(a + 14.) * .82, 1.2)
	ZoneWild.rock(c, a + 27., -m * 3.6, 1.1)
	ZoneWild.log_over(c, q.s1 - 9., 0.)

# ---------------------------------------------------------------- railway
static func rail(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var L := q.s1 - q.s0
	var th: int = q.opt.get("thru", 1)
	# track panels follow the bends; trains are steered along the same lines
	for t: float in TRK:
		for i in int(ceilf(L / 4.)):
			c.inst("rail4", c.at(q.s0 + i * 4. + 2., t))
	match q.kind:
		"trestle":
			trestle(c)
		"railtunnel":
			tunnel(c)
		_:
			ZoneWild.banks(c)
			trackside(c)
	if q.kind == "station":
		station(c)
	if q.opt.get("empty", false):
		Zones.ducks(c, q.s0 + 8., (TRK[th] + TRK[th + 1 if th < 2 else 1]) * .5, 5)
		return
	if q.kind == "crossing":
		crossing(c)
		return
	var free := [0, 1, 2]
	free.erase(th)
	var u := 9.
	var j: int = q.sd % 2
	var k0 := -1
	while u < L - 17.:
		var s := q.s0 + u
		var t: int = free[j % 2]
		var o: int = free[(j + 1) % 2]
		var x: float = TRK[t]
		var k: int = [0, 1, 2, 3, 4][c.r.randi() % (5 if q.dif > .1 else 4)]
		if k == k0:
			k = (k + 1) % 4
		k0 = k
		if q.kind in ["trestle", "railtunnel"] and k == 1:
			k = 0
		# the aisle on the side of the open track
		var al: float = (x + TRK[th]) * .5 if absf(t - th) == 1 else x + signf(TRK[th] - x) * 2.8
		match k:
			0:
				wagon(c, s + 6., t, "coach" if q.kind == "station" else ["boxcar", "tanker", "hopper"][c.r.randi() % 3])
				Zones.ducks(c, s, al, 5, 0., 3.)
				u += 10.
			1:
				# ride the flat wagon: ramp, deck, drop
				c.piece()
				var kx := Zones.kick(c, s, x, 2.6, 1.2)
				if not is_nan(kx):
					wagon(c, s + 9., t, "flat")
					for i in 4:
						c.sec.loot.append([s + 4. + i * 3., x, 1.7, 2 if i == 3 else 0, null])
				c.end()
				u += 15.
			2:
				barrier(c, s, x)
				Zones.arc(c, s - 4., x, 5, 1.1, 9.)
				barrier(c, s + Zones.step(q) * .55, TRK[o])
				u += Zones.step(q) * .5
			3:
				boom(c, s, x)
				Zones.ducks(c, s - 5., x, 4)
				Zones.soft(c, "drumred", s + 4., TRK[o], .34, .9)
			4:
				wagon(c, s + 6., t, "boxcar")
				wagon(c, s + 22., o, "hopper")
				Zones.ducks(c, s + 8., al, 4)
				u += 24.
		j += 1
		u += Zones.step(q)

static func wagon(c: WorldGen.Ctx, s: float, t: int, key: String) -> void:
	var hl := CAR * .5 - .2
	if s + hl > c.sec.s1 - 1.5 or s - hl < c.sec.s0 + 1.5:
		return
	var top := 1.12 if key == "flat" else 3.7
	var at := Guard.fit(c, s, TRK[t], hl, 1.35, 0, top, 0.)
	if is_nan(at.x):
		return
	c.inst(key, c.at(at.x, TRK[t]), [Color(1, 1, 1), Color(.75, .9, 1.), Color(1., .82, .7)][c.r.randi() % 3])
	c.solid(at.x - hl, at.x + hl, TRK[t] - 1.35, TRK[t] + 1.35, top, top)

## striped sleeper barrier: hop it or go round
static func barrier(c: WorldGen.Ctx, s: float, x: float) -> void:
	var at := Guard.fit(c, s, x, .3, 1.9, 0, .85, 0.)
	if is_nan(at.x):
		return
	var g := c.o if c.sec.dark < .5 else c.i
	for i in 8:
		bx(g, "paint", c.at(s, x - 1.66 + i * .475, .62), Vector3(.475, .34, .12), Color(.86, .08, .04) if i % 2 else Color(.92, .92, .9), .8)
	for e in [-1.5, 1.5]:
		bx(g, "planks", c.at(s, x + e, .38), Vector3(.16, .95, .22), Color(.7, .6, .5))
		bx(g, "glow", c.at(s, x + e, .92), Vector3(.16, .14, .16), Color(1., .30, .05), 1.)
	c.solid(s - .3, s + .3, x - 1.9, x + 1.9, .85, .85)

## lowered barrier arm at head height: slide under
static func boom(c: WorldGen.Ctx, s: float, x: float) -> void:
	var at := Guard.fit(c, s, x, .25, 2.0, WorldGen.LOWBAR, 1.9, 0.)
	if is_nan(at.x):
		return
	var g := c.o if c.sec.dark < .5 else c.i
	for i in 8:
		bx(g, "paint", c.at(s, x - 1.75 + i * .5, 1.52), Vector3(.5, .26, .16), Color(.95, .62, .04) if i % 2 else Color(.05, .05, .06), .8)
	for e in [-1., 1.]:
		bx(g, "rust", c.at(s, x + e * 2.05, .8), Vector3(.16, 1.9, .16), Color(.8, .8, .8))
		bx(g, "glow", c.at(s, x + e * 1.4, 1.74), Vector3(.18, .16, .18), Color(1., .55, .05), 1.)
	c.solid(s - .25, s + .25, x - 2., x + 2., 1.85, 1.85, WorldGen.LOWBAR, 1.08)

static func trackside(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var L := q.s1 - q.s0
	# overhead line: masts with arms high above the route
	for i in int(L / 22.):
		var s := q.s0 + 6. + i * 22.
		if q.opt.has("mid") and absf(s - q.opt.mid) < 10.:
			continue
		for e in [-1., 1.]:
			var T := c.at(s, e * (q.hw0 + 1.15))
			bx(c.o, "rust", T * Kit.O(0, 3.6, 0), Vector3(.22, 7.6, .22), Color(.75, .78, .8), .8)
			bx(c.o, "rust", T * Kit.O(-e * 2., 6.9, 0), Vector3(4.2, .12, .12), Color(.75, .78, .8), .8)
		if i % 2 == 0:
			c.inst("signal", c.at(s + 3., (q.hw0 + .9) * (1. if i % 4 else -1.)))
	for x: float in TRK:
		var P := []
		for i in int(L / 6.) + 2:
			P.append(c.at(minf(q.s0 + i * 6., q.s1), x, 6.4 - .25 * sin(PI * fmod(i * 6., 22.) / 22.)).origin)
		c.o.tube("dark", P, .022, 3, Color(.1, .1, .1))
	# works buildings behind the embankment
	for i in 2 if q.kind != "crossing" else 0:
		var e := 1. if (i + q.sd) % 2 else -1.
		var s := q.s0 + 14. + i * 30. + c.r.randf() * 8.
		if s < q.s1 - 8.:
			var o := 17. + c.r.randf() * 6.
			var T := c.tr.frame(s, e * (q.hw(s) + o), c.tr.y(s) + ZoneWild.bank_h(s, e, o - 6., q.opt.get("g", 0.)) - .8, -e * PI * .5)
			c.inst(["shed", "tank", "chim"][(i + q.sd) % 3], T)

static func station(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var a := q.s0 + 4.
	var b := q.s1 - 4.
	for e in [-1., 1.]:
		var x: float = e * (q.hw0 + 2.6)
		var s := a
		while s < b - .1:
			bx(c.o, "conc", c.at(s + 2., x, .15), Vector3(4.6, 1.9, 4.02), Color(.95, .93, .9), .7)
			bx(c.o, "paint", c.at(s + 2., x - e * 2.08, 1.115), Vector3(.28, .02, 4.02), Color(.95, .78, .12), 1.)
			s += 4.
		var n := int((b - a) / 9.)
		for i in n:
			var T := c.at(a + 4. + i * 9., x + e * .6)
			c.o.lathe("paint", T, [Vector2(.16, 1.1), Vector2(.10, 1.5), Vector2(.09, 4.3), Vector2(.22, 4.6)], 10, Color(.10, .26, .20))
			bx(c.o, "corr", T * Transform3D(Basis(Vector3.BACK, e * .10), Vector3(0, 4.75, 0)), Vector3(4.6, .10, 9.05), Color(.62, .70, .72), .8)
			bx(c.o, "paint", T * Kit.O(-e * 2.25, 4.62, 0), Vector3(.10, .5, 9.05), Color(.10, .26, .20), .9)
			if i % 2 == 0:
				for k in 3:
					bx(c.o, "planks", T * Kit.O(e * .5, 1.62 + (.28 * maxi(0, k - 1)), 2. + (.1 if k > 0 else -.16)), Vector3(1.9, .07, .16), Color(.75, .5, .3))
				bx(c.o, "glow", T * Kit.O(0, 4.5, 0), Vector3(.9, .06, .18), Color(1., .86, .6), 1.)
			else:
				bx(c.o, "paint", T * Kit.O(0, 3.4, 0), Vector3(2.3, .55, .08), Color(.05, .16, .34), 1.)
				bx(c.o, "paint", T * Kit.O(0, 3.4, .045), Vector3(1.7, .10, .01), Color(.92, .92, .9), 1.)
	# the station building stands on one side
	var e := 1. if q.sd % 2 else -1.
	Kit.wall(c.o, c.at((a + b) * .5, e * (q.hw0 + 5.4), 0., -e * PI * .5), b - a - 6., 1.1, 9., 8, 3.8, "plaster", c.lod > 1, c.r)
	var S := c.at((a + b) * .5, e * (q.hw0 + 5.4), 0., -e * PI * .5)
	Japan.gable(c.o, S * Kit.O(0, 9., -3.6), b - a - 6., 7.2, 3.4, 1.5, "kawara", c.lod > 0)
	c.o.box("koshi", S * Kit.O(0, 1.1, .04), Vector3(b - a - 6., 1.1, .10), Color.WHITE, .8, "", 63)
	for i in 5:
		var x := (i - 2) * (b - a - 14.) / 4.
		Japan.board(c.o, S * Kit.O(x, 6.0, .55), 1.7, 1.7, [15, 14, 6, 0, 13][i])
		Japan.lantern(c.o, S * Kit.O(x + 1.8, 7.6, .9), .32, true, c.lod > 0)
		Japan.lantern(c.o, S * Kit.O(x - 1.8, 7.6, .9), .32, false, c.lod > 0)

## the line on a truss bridge, flood water spilling over both sides
static func trestle(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var L := q.s1 - q.s0
	var n := int(L / 7.)
	var st := L / n
	for e in [-1., 1.]:
		var x: float = e * (q.hw0 + .55)
		for i in n:
			var s := q.s0 + i * st
			var a := c.at(s, x).origin
			var b := c.at(s + st, x).origin
			var up := Vector3(0, 7.2, 0)
			c.o.tube("rust", [a, a + up], .20, 6, Color(.85, .55, .42))
			c.o.tube("rust", [a + up, b + up], .24, 6, Color(.85, .55, .42))
			c.o.tube("rust", [a + up, b] if i % 2 else [a, b + up], .13, 5, Color(.85, .55, .42))
			bx(c.o, "rust", c.at(s + st * .5, x, .1), Vector3(.5, 1.1, st + .05), Color(.85, .55, .42), .8)
			if i % 3 == 1:
				Zones.jet(c, c.at(s + st * .5, x + e * .25, -.1, -e * PI * .5), 2., 24., 2.5)
		for i in 3:
			var s := q.s0 + (i + .5) * L / 3.
			for k in 2:
				bx(c.o, "conc", c.at(s, e * (4. + k * 3.), -14.), Vector3(1.4, 27., 2.2), Color(.8, .8, .8), .5)
	for i in n + 1:
		bx(c.o, "rust", c.at(q.s0 + i * st, 0., 7.2), Vector3(q.hw0 * 2. + 1.4, .3, .3), Color(.85, .55, .42), .8)
	bx(c.o, "rust", c.at(q.s0 + L * .5, 0., -1.2), Vector3(q.hw0 * 2. + 1., 1.2, L), Color(.6, .5, .45), .5)
	# valley floor far below with its own woods
	for i in 5:
		var s := q.s0 + L * (i + .5) / 5.
		for e in [-1., 1.]:
			var A := c.at(s, 0., 0.)
			var w := L / 10. + .4
			var P := [[8., -27.], [26., -26.], [60., -14.], [105., 6.]]
			for j in 3:
				var z := Vector3(0, 0, w)
				var p0: Vector3 = A * (Vector3(e * P[j][0], P[j][1], 0) + z)
				var p1: Vector3 = A * (Vector3(e * P[j + 1][0], P[j + 1][1], 0) + z)
				var p2: Vector3 = A * (Vector3(e * P[j + 1][0], P[j + 1][1], 0) - z)
				var p3: Vector3 = A * (Vector3(e * P[j][0], P[j][1], 0) - z)
				if e > 0.:
					c.o.quad("soil", p0, p1, p2, p3, K, K)
				else:
					c.o.quad("soil", p1, p0, p3, p2, K, K)
			for j in 5:
				var x := c.r.randf_range(24., 80.)
				var y := lerpf(-27., -14., clampf((x - 26.) / 34., 0., 1.)) if x < 60. else lerpf(-14., 6., (x - 60.) / 45.)
				var T := c.at(s + c.r.randf_range(-6., 6.), e * x, y - .5, c.r.randf() * TAU)
				T.basis = T.basis * Basis.from_scale(Vector3.ONE * c.r.randf_range(.9, 1.3))
				c.inst(["sakura0", "keyaki0", "t_sugi1"][j % 3], T)

static func tunnel(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var n := int((q.s1 - q.s0) / 3.)
	var st := float(q.s1 - q.s0) / n
	var W := q.hw0 + .3
	var P := [Vector2(W, -.6), Vector2(W, 3.4)]
	for i in 9:
		var a := PI * i / 8.
		P.append(Vector2(cos(a) * W, 3.4 + sin(a) * 4.6))
	P.append(Vector2(-W, 3.4))
	P.append(Vector2(-W, -.6))
	for i in n:
		var A := c.at(q.s0 + i * st, 0.)
		var B := c.at(q.s0 + (i + 1) * st, 0.)
		for j in P.size() - 1:
			var k := .8 if i % 4 else .55
			c.i.quad("brick2" if j in [0, P.size() - 2] else "stone", B * Vector3(P[j].x, P[j].y, 0), A * Vector3(P[j].x, P[j].y, 0), A * Vector3(P[j + 1].x, P[j + 1].y, 0), B * Vector3(P[j + 1].x, P[j + 1].y, 0), Color(k, k, k, .16), Color(k, k, k, .16), Vector2(i * st, j * 2.4))
		if i % 5 == 2:
			for e in [-1., 1.]:
				var T := c.at(q.s0 + i * st, e * (W - .15), 3.3)
				bx(c.i, "glow", T, Vector3(.16, .22, .8), Color(1., .78, .45), 1.)
			Zones.tube_lamp(c, c.at(q.s0 + i * st, 0., 5.6), Color(1., .78, .5), 3.2, 15.)
	# portals set into the hillside
	for e in [[q.s0 + .1, 0.], [q.s1 - .1, PI]]:
		for x in [-1., 1.]:
			bx(c.o, "stone", c.at(e[0], x * (W + 7.)), Vector3(14., 26., .9), Color(.9, .88, .84), .7)
			bx(c.o, "rock", c.at(e[0], x * (W + 24.), 4.), Vector3(26., 40., 6.), Color(.9, .9, .9), .7)
		bx(c.o, "stone", c.at(e[0], 0., 10.6), Vector3(W * 2. + 1., 5.4, .9), Color(.9, .88, .84), .7)
		for i in 9:
			var a := PI * i / 8.
			var T := c.at(e[0], cos(a) * (W + .3), 3.4 + sin(a) * 4.9)
			T.basis = T.basis * Basis(Vector3.BACK, a)
			bx(c.o, "stone", T, Vector3(.9, 2.9, 1.3), Color(1.1, 1.06, 1.), .8)
	var F := c.at((q.s0 + q.s1) * .5, 0., 22.)
	bx(c.o, "rock", F, Vector3(90., 18., q.s1 - q.s0 - 1.), Color(.85, .85, .85), .7)
	# the hill is broken up by crags and carries a wood
	var r := Scenery.rng(q, 3)
	for z in [[q.s0, 1.], [q.s1, -1.]]:
		for i in 26:
			var x := lerpf(-46., 46., (i + r.randf()) / 26.)
			var top := 31. - absf(x) * .10
			var R := r.randf_range(4.5, 8.)
			var y := top - R * r.randf_range(.2, .6) if i % 2 or absf(x) < W + R + 1. else r.randf_range(1., 7.)
			var T := c.at(z[0] + z[1] * R * .55, x, y, r.randf() * TAU)
			c.o.ball("rock", Transform3D(T.basis * Basis(Vector3.RIGHT, r.randf() - .5) * Basis.from_scale(Vector3(R * 1.1, R * .9, R * .8)), T.origin), 9, 6, Color(.95, .95, .95))
			var U := c.at(z[0] + z[1] * r.randf_range(3., 14.), x, top - .4, r.randf() * TAU)
			U.basis = U.basis * Basis.from_scale(Vector3.ONE * r.randf_range(.8, 1.3))
			c.inst(["sakura0", "t_sugi1", "sakura2", "t_sugi0", "keyaki0"][r.randi() % 5], U)

## a line crosses the route on the level; the train on it is steered by the encounter
static func crossing(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var mid: float = q.opt.mid
	var x := -96.
	while x < 96.:
		c.inst("rail4", c.at(mid, x + 2., .06, PI * .5))
		x += 4.
	for e in [-1., 1.]:
		for d in [-1., 1.]:
			var T := c.at(mid + d * 4.6, e * (q.hw0 + .9))
			bx(c.o, "paint", T * Kit.O(0, 1.7, 0), Vector3(.18, 3.6, .18), Color(.9, .9, .9), .9)
			for k in [-.7, .7]:
				bx(c.o, "paint", T * Transform3D(Basis(Vector3.BACK, k), Vector3(0, 3.5, 0)), Vector3(1.7, .2, .06), Color(.95, .95, .93), 1.)
			for k in [-.35, .35]:
				c.o.lathe("glow", T * Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(k, 2.7, .12)), [Vector2(.17, 0), Vector2(.15, .06), Vector2(0, .09)], 12, Color(1., .06, .02))
			bx(c.o, "paint", T * Transform3D(Basis(Vector3.BACK, e * .25), Vector3(-e * .35, 4.6, 0)), Vector3(.14, 5.2, .10), Color(.9, .12, .06), .9)
	barrier(c, q.s0 + 12., TRK[0 if q.sd % 2 else 2])
	Zones.ducks(c, q.s0 + 8., 2.8 if q.sd % 2 else -2.8, 5)

# ---------------------------------------------------------------- desert
## tall dune crests behind the banks
static func crests(c: WorldGen.Ctx) -> void:
	var q := c.sec
	for i in int((q.s1 - q.s0) / 15.):
		var e := 1. if (i + q.sd) % 2 else -1.
		var R := c.r.randf_range(14., 24.)
		var s := q.s0 + i * 15. + 6.
		var T := c.at(s, e * (q.hw(s) + 7. + R * 1.1 + c.r.randf() * 14.), -1., c.r.randf_range(-.4, .4))
		c.o.ball("sand", Transform3D(T.basis * Basis.from_scale(Vector3(R, R * c.r.randf_range(.34, .55), R * 1.4)), T.origin), 26, 12, Color(1.04, 1., .94))

static func drifts(c: WorldGen.Ctx, n: int) -> void:
	var q := c.sec
	for i in n:
		var s := q.s0 + (i + .7) * (q.s1 - q.s0) / (n + .6)
		var x := c.r.randf_range(-.6, .6) * q.hw(s)
		var at := Guard.fit(c, s, x, 2.2, 1.7, WorldGen.GRIT, .4, 5.)
		if is_nan(at.x):
			continue
		var T := c.at(at.x, at.y, -.05)
		c.o.ball("sand", Transform3D(T.basis * Basis.from_scale(Vector3(2.1, .30, 2.8)) * Basis(Vector3.RIGHT, PI * .5), T.origin), 22, 14, K)
		c.solid(at.x - 2.2, at.x + 2.2, at.y - 1.6, at.y + 1.6, .25, .5, WorldGen.GRIT)

static func wall(c: WorldGen.Ctx, s: float, x0: float, x1: float, h: float) -> void:
	if x1 - x0 < .4:
		return
	var n := maxi(1, int((x1 - x0) / 1.1))
	var w := (x1 - x0) / n
	for i in n:
		var hh := h * (1. - .30 * ZoneWild.ns(i * .9 + s, 3.))
		bx(c.o, "stone", c.at(s, x0 + (i + .5) * w, hh * .5 - .4), Vector3(w + .02, hh + .8, .9), MUD, .6)
	c.solid(s - .45, s + .45, x0, x1, h * .7, h * .7)

static func column(c: WorldGen.Ctx, s: float, x: float, h: float) -> void:
	var at := Guard.fit(c, s, x, .6, .6, 0, h, 4.)
	if is_nan(at.x):
		return
	c.o.lathe("stone", c.at(at.x, at.y, -.6), [Vector2(.72, 0), Vector2(.72, .9), Vector2(.52, 1.05), Vector2(.46, h), Vector2(.62, h + .2), Vector2(.62, h + .5), Vector2(0, h + .52)], 14, MUD)
	c.solid(at.x - .6, at.x + .6, at.y - .6, at.y + .6, h, h)

## a drowned town: door gaps to thread, lintels to slide below, a fallen column to hop
static func ruins(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var m := 1. if q.sd % 2 else -1.
	var u := 11.
	var k := q.sd % 4
	while u < q.s1 - q.s0 - 7.:
		var s := q.s0 + u
		var hw := q.hw(s)
		match k % 4:
			0:
				# wall with two doorways
				c.piece()
				wall(c, s, -hw, -hw * .68, 3.6)
				wall(c, s, -hw * .20, hw * .20, 4.2)
				wall(c, s, hw * .68, hw, 3.4)
				c.end()
				for e in [-1., 1.]:
					bx(c.o, "stone", c.at(s, e * hw * .44, 4.), Vector3(hw * .52, .7, .95), MUD, .7)
				Zones.ducks(c, s - 5., m * hw * .44, 6, 0., 2.2)
			1:
				# low lintel between two stubs
				var at := Guard.fit(c, s, m * hw * .3, .4, 3.2, WorldGen.LOWBAR, 2., 0.)
				if not is_nan(at.x):
					bx(c.o, "stone", c.at(s, at.y, 1.62), Vector3(6.4, .66, .7), MUD, .7)
					for e in [-1., 1.]:
						bx(c.o, "stone", c.at(s, at.y + e * 3.3, .7), Vector3(.5, 2.6, .8), MUD, .6)
					c.solid(s - .35, s + .35, at.y - 3.2, at.y + 3.2, 1.95, 1.95, WorldGen.LOWBAR, 1.12)
					Zones.ducks(c, s - 5., at.y, 5, 0., 2.4)
			2:
				for i in 3:
					column(c, s + i * 5., [-.62, .05, .66][i] * hw * m, [3.6, 4.4, 2.6][i])
				Zones.ducks(c, s - 2., -m * hw * .3, 3)
				u += 9.
			3:
				var half := (hw * 2. - 3.6) * .5
				var at := Guard.fit(c, s, m * (hw - half), .55, half, 0, .9, 2.)
				if not is_nan(at.x):
					var T := c.at(at.x, at.y, .42)
					c.o.lathe("stone", Transform3D(T.basis * Basis(Vector3.BACK, PI * .5), T.origin + T.basis.x * half), [Vector2(0, 0), Vector2(.5, .01), Vector2(.5, half * 2. - .01), Vector2(0, half * 2.)], 14, MUD)
					c.solid(at.x - .55, at.x + .55, at.y - half, at.y + half, .92, .92)
					Zones.arc(c, s - 4., m * 1., 5, 1.1, 9.)
		k += 1
		m = -m
		u += Zones.step(q)
	# more of the town on the banks
	for i in 6:
		var e := 1. if i % 2 else -1.
		var s := q.s0 + c.r.randf_range(4., q.s1 - q.s0 - 4.)
		var o := c.r.randf_range(4., 14.)
		var y := ZoneWild.bank_h(s, e, o, q.opt.get("g", 0.))
		var h := c.r.randf_range(2.5, 6.)
		var w := c.r.randf_range(3., 6.)
		var T := c.at(s, e * (q.hw(s) + .4 + o + w * .5), y - .6, c.r.randf_range(-.4, .4))
		bx(c.o, "stone", T * Kit.O(0, h * .5, 0), Vector3(w, h, w * .9), MUD, .6)
		bx(c.o, "stone", T * Kit.O(0, h + .1, 0), Vector3(w + .3, .35, w * .9 + .3), MUD * .92, .8)
		bx(c.o, "dark", T * Kit.O(-e * (w * .5 + .01), h * .55, 0), Vector3(.05, 1., .7), Color(.03, .025, .02), 1.)

## weathered rock towers; some give way as the storm shakes them
static func pillars(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var m := 1. if q.sd % 2 else -1.
	var u := 12.
	var k := 0
	while u < q.s1 - q.s0 - 8.:
		var s := q.s0 + u
		var hw := q.hw(s)
		if k % 2 == 0:
			var g := Geo.new()
			for i in 5:
				var r := 1.05 - i * .13
				g.lathe("redrock", Kit.O(sin(i * 2.) * .12, i * .72 - .3, cos(i * 2.) * .1, i), [Vector2(r * .8, 0), Vector2(r, .2), Vector2(r * .94, .52), Vector2(r * .7, .74), Vector2(0, .75)], 9, Color(1.1, 1., .9))
			Zones.faller(c, g, s, m * hw * .4, 1., 1.05, 3.2, 11.)
			Zones.ducks(c, s - 4., -m * hw * .4, 5)
		else:
			ZoneWild.rock(c, s, m * hw * .6, 1.9)
			ZoneWild.rock(c, s + 5., -m * hw * .5, 1.3)
			Zones.ducks(c, s - 1., m * .4, 4)
		k += 1
		m = -m
		u += Zones.step(q)
	drifts(c, 1)
	for i in 7:
		var e := 1. if i % 2 else -1.
		var s := q.s0 + (i + .5) * (q.s1 - q.s0) / 7.
		var h := c.r.randf_range(7., 17.)
		var o := c.r.randf_range(5., 11.)
		var T := c.at(s, e * (q.hw(s) + o), ZoneWild.bank_h(s, e, o, 0.) - 1.5, c.r.randf() * 6.)
		var P := []
		for j in 9:
			var t := j / 8.
			P.append(Vector2((2.1 - 1.1 * t) * (1. + .22 * sin(j * 2.3 + i)) * (1. if j < 8 else .01), h * t))
		c.o.lathe("redrock", T, P, 11, Color(1.05, 1., .95))

# ---------------------------------------------------------------- rolling stock and trackside pieces
static func _wheels(g: Geo) -> void:
	for z in [-4.6, -3., 3., 4.6]:
		for x in [-.74, .74]:
			g.lathe("metal", Transform3D(Basis(Vector3.BACK, PI * .5), Vector3(x + .07, .58, z)), [Vector2(0, 0), Vector2(.46, 0), Vector2(.46, .14), Vector2(0, .14)], 14, Color(.32, .30, .29))
	for z in [-3.8, 3.8]:
		bx(g, "dark", Kit.O(0, .66, z), Vector3(1.9, .34, 2.5), Color(.06, .06, .065), .8)
	bx(g, "dark", Kit.O(0, .98, 0), Vector3(2.3, .22, 11.9), Color(.07, .07, .075), .8)
	for z in [-6.15, 6.15]:
		bx(g, "dark", Kit.O(0, .92, z), Vector3(.3, .26, .5), Color(.05, .05, .05), .9)

static func library(L: Dictionary) -> void:
	var g := Geo.new()
	for x in [-.72, .72]:
		bx(g, "metal", Kit.O(x, .19, 0), Vector3(.075, .16, 4.03), Color(.55, .50, .46), 1.)
		bx(g, "rust", Kit.O(x, .10, 0), Vector3(.17, .05, 4.03), Color(.8, .7, .6), .9)
	for i in 6:
		bx(g, "planks", Kit.O(0, .02, -1.67 + i * .667), Vector3(2.35, .16, .25), Color(.52, .45, .40), .8)
	L.rail4 = [g.commit()]
	# signal mast: the lamps are lit by the encounter
	g = Geo.new()
	bx(g, "paint", Kit.O(0, 2.4, 0), Vector3(.14, 4.8, .14), Color(.75, .77, .8), .9)
	bx(g, "dark", Kit.O(0, 4.6, .1), Vector3(.5, 1.25, .2), Color(.03, .03, .035), .9)
	g.lathe("glow", Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(0, 4.9, .2)), [Vector2(.14, 0), Vector2(.12, .05), Vector2(0, .08)], 12, Color(1., .07, .03))
	g.lathe("dark", Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(0, 4.35, .2)), [Vector2(.14, 0), Vector2(.12, .05), Vector2(0, .08)], 12, Color(.03, .10, .05))
	L.signal = [g.commit()]
	# boxcar
	g = Geo.new()
	_wheels(g)
	bx(g, "corr", Kit.O(0, 2.32, 0), Vector3(2.62, 2.5, 11.8), Color(.80, .34, .24), .75)
	bx(g, "rust", Kit.O(0, 3.62, 0), Vector3(2.7, .14, 11.9), Color(.7, .6, .55), .9)
	for x in [-1.33, 1.33]:
		bx(g, "rustp", Kit.O(x, 2.3, 0), Vector3(.08, 2.3, 2.8), Color(.85, .45, .32), .8)
		for z in [-5.8, -3., 3., 5.8]:
			bx(g, "rust", Kit.O(x, 2.3, z), Vector3(.07, 2.5, .14), Color(.7, .5, .4), .8)
	L.boxcar = [g.commit()]
	# tanker
	g = Geo.new()
	_wheels(g)
	g.lathe("rustp", Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(0, 2.4, -5.6)), [Vector2(0, 0), Vector2(.8, .06), Vector2(1.18, .35), Vector2(1.26, .7), Vector2(1.26, 10.5), Vector2(1.18, 10.85), Vector2(.8, 11.14), Vector2(0, 11.2)], 22, Color(.82, .86, .88))
	g.lathe("rust", Kit.O(0, 3.5), [Vector2(.5, 0), Vector2(.5, .32), Vector2(.42, .4), Vector2(0, .42)], 14, Color(.8, .8, .8))
	for z in [-3.9, 0., 3.9]:
		g.lathe("dark", Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(0, 2.4, z)), [Vector2(1.29, 0), Vector2(1.29, .14)], 22, Color(.08, .08, .08))
	bx(g, "paint", Kit.O(1.27, 2.4, 0), Vector3(.02, .5, 5.), Color(.95, .55, .05), 1.)
	bx(g, "paint", Kit.O(-1.27, 2.4, 0), Vector3(.02, .5, 5.), Color(.95, .55, .05), 1.)
	L.tanker = [g.commit()]
	# hopper with coal
	g = Geo.new()
	_wheels(g)
	g.hexa("rustp", [Vector3(-.9, 1.1, 5.), Vector3(.9, 1.1, 5.), Vector3(.9, 1.1, -5.), Vector3(-.9, 1.1, -5.), Vector3(-1.3, 3.2, 5.9), Vector3(1.3, 3.2, 5.9), Vector3(1.3, 3.2, -5.9), Vector3(-1.3, 3.2, -5.9)], Color(.42, .52, .60), .7)
	for i in 5:
		g.ball("basalt", Transform3D(Basis.from_scale(Vector3(1.2, .55, 1.6)), Vector3(0, 3.15, -4.4 + i * 2.2)), 12, 6, Color(.35, .35, .36))
	L.hopper = [g.commit()]
	# flat wagon
	g = Geo.new()
	_wheels(g)
	for i in 24:
		bx(g, "planks", Kit.O(0, 1.08, -5.75 + i * .5), Vector3(2.6, .09, .48), Color(.8, .7, .58), .9)
	for x in [-1.31, 1.31]:
		bx(g, "paint", Kit.O(x, 1.0, 0), Vector3(.06, .26, 11.9), Color(.95, .62, .05), .9)
	L.flat = [g.commit()]
	# passenger coach
	g = Geo.new()
	_wheels(g)
	bx(g, "paint", Kit.O(0, 1.62, 0), Vector3(2.64, 1.2, 12.), Color(.06, .22, .44), .8)
	bx(g, "paint", Kit.O(0, 3.18, 0), Vector3(2.64, .55, 12.), Color(.90, .88, .80), .9)
	bx(g, "glass", Kit.O(0, 2.56, 0), Vector3(2.58, .74, 11.9), Color(.05, .07, .09), .9)
	for i in 9:
		bx(g, "paint", Kit.O(0, 2.56, -5.9 + i * 1.475), Vector3(2.65, .76, .26), Color(.90, .88, .80), .9)
	for i in 8:
		for x in [-1.3, 1.3]:
			bx(g, "glow", Kit.O(x, 2.72, -5.16 + i * 1.475), Vector3(.02, .30, 1.0), Color(1., .80, .45) * .5, 1.)
	g.lathe("corr", Transform3D(Basis(Vector3.RIGHT, PI * .5) * Basis.from_scale(Vector3(1., 1., .32)), Vector3(0, 3.44, -6.)), [Vector2(0, 0), Vector2(1.32, 0), Vector2(1.32, 12.), Vector2(0, 12.)], 20, Color(.6, .62, .65))
	L.coach = [g.commit()]
	# diesel locomotive, front toward -Z
	for v in 2:
		var A: Color = [Color(.92, .50, .04), Color(.62, .06, .06)][v]
		var B: Color = [Color(.07, .07, .08), Color(.90, .88, .82)][v]
		g = Geo.new()
		_wheels(g)
		bx(g, "paint", Kit.O(0, 1.35, 0), Vector3(2.7, .55, 12.), B, .8)
		bx(g, "paint", Kit.O(0, 2.4, 1.2), Vector3(2.3, 1.6, 9.4), A, .8)
		bx(g, "dark", Kit.O(0, 3.25, 2.4), Vector3(1.6, .22, 5.), Color(.05, .05, .05), .9)
		for i in 3:
			g.lathe("dark", Kit.O(0, 3.3, .8 + i * 1.6), [Vector2(.5, 0), Vector2(.5, .16), Vector2(0, .17)], 14, Color(.1, .1, .1))
		bx(g, "paint", Kit.O(0, 2.75, -4.5), Vector3(2.6, 2.3, 2.3), A, .8)
		bx(g, "glass", Kit.O(0, 3.2, -5.62), Vector3(2.2, .75, .1), Color(.04, .06, .08), 1.)
		for x in [-1.31, 1.31]:
			bx(g, "glass", Kit.O(x, 3.15, -4.5), Vector3(.05, .7, 1.3), Color(.04, .06, .08), 1.)
			bx(g, "paint", Kit.O(x * .885, 2.4, 1.2), Vector3(.03, .34, 9.3), B, 1.)
		g.hexa("paint", [Vector3(-1.3, .3, -5.6), Vector3(1.3, .3, -5.6), Vector3(1.0, .3, -6.6), Vector3(-1.0, .3, -6.6), Vector3(-1.3, 2., -5.6), Vector3(1.3, 2., -5.6), Vector3(1.05, 1.7, -6.3), Vector3(-1.05, 1.7, -6.3)], A, .8)
		for i in 5:
			bx(g, "paint", Transform3D(Basis(Vector3.BACK, .6), Vector3(-1. + i * .5, 1., -6.50)), Vector3(.2, .9, .05), B, 1.)
		for x in [-.7, .7]:
			g.lathe("glow", Transform3D(Basis(Vector3.RIGHT, -PI * .5), Vector3(x, 1.75, -6.28)), [Vector2(.2, 0), Vector2(.18, .08), Vector2(0, .12)], 14, Color(1., .95, .8) * 1.6)
		g.lathe("glow", Transform3D(Basis(Vector3.RIGHT, -PI * .5), Vector3(0, 3.78, -5.62)), [Vector2(.2, 0), Vector2(.18, .08), Vector2(0, .12)], 14, Color(1., .95, .8) * 1.8)
		L["loco%d" % v] = [g.commit()]
