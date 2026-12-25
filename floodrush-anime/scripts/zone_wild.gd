class_name ZoneWild
## Mountain rapids, the abandoned ironworks and the frozen valley.
const K := Color(1, 1, 1)
const OFF := [-1.4, -.3, .5, 1.4, 2.8, 4.8, 7.5, 11., 16., 24., 38., 60., 95.]

static func hsh(x: float, y: float) -> float:
	var v := sin(x * 41.3 + y * 289.1) * 43758.5
	return v - floorf(v)

static func ns(x: float, y: float) -> float:
	var i := floorf(x)
	var j := floorf(y)
	var f := x - i
	var g := y - j
	f = f * f * (3. - 2. * f)
	g = g * g * (3. - 2. * g)
	return lerpf(lerpf(hsh(i, j), hsh(i + 1, j), f), lerpf(hsh(i, j + 1), hsh(i + 1, j + 1), f), g)

static func build(c: WorldGen.Ctx) -> void:
	if c.sec.kind in ["sea", "mouth", "reach", "arch"]:
		ZoneFar.build(c)
		return
	match c.sec.kind:
		"outfall":
			if c.sec.zone == 3:
				canal_sides(c)
			else:
				banks(c)
			portal_back(c)
			Zones.ducks(c, c.sec.s0 + 8., 0., 5)
		"river":
			banks(c)
			ZoneFar.skyline(c)
			rocks(c)
		"gorge":
			banks(c)
			gorge(c)
		"falls":
			banks(c)
			falls(c)
		"bridge":
			banks(c)
			bridge(c)
		"canal":
			canal_sides(c)
			canal(c)
		"hall":
			hall(c)
		"pipe":
			ZoneCity.pipe(c)
		"mill":
			canal_sides(c)
			mill(c)
		"valley":
			banks(c)
			valley(c)
		"barn":
			banks(c, 3.)
			barn(c)

static func bank_h(s: float, e: float, off: float, g: float) -> float:
	var k := e * 37.
	var a := ns(s * .045 + k, off * .06)
	var b := ns(s * .17 + k, off * .23 + 9.)
	var d := ns(s * .55 + k, off * .7 + 3.)
	var soft := -.7 + smoothstep(-1.2, 2.2, off) * 1.35 + (maxf(0., minf(off, 30.) - 1.) + maxf(0., off - 30.) * .22) * (.10 + .30 * a) + b * minf(maxf(off, 0.), 5.) * .45 + d * .35 * smoothstep(0., 2., off)
	soft += smoothstep(20., 60., off) * (ns(s * .07 + k, off * .02 + 5.) * 7. - 3.5) - smoothstep(60., 95., off) * 9. # rolling hills, no tableland
	var cl := off + (b - .5) * 2.4
	var wall := -.7 + smoothstep(-.6, 2.0, cl) * (5. + 3. * b) + smoothstep(2.2, 5.6, cl + d) * (7. + 6. * a) + smoothstep(6.5, 13., cl) * (9. * a + 4. * b) + maxf(0., off - 12.) * .22 + d * 1.1 * smoothstep(0., 1.5, off)
	wall += smoothstep(12., 26., off) * (ns(s * .085 + k * 3., off * .05) * 17. + ns(s * .23 + k, off * .11) * 6. - 7.) - smoothstep(38., 95., off) * 30. # broken skyline, falling away behind
	return lerpf(soft, wall, g)

## natural channel sides: one eroded height function, faces choose rock or ground cover by steepness
static func banks(c: WorldGen.Ctx, extra := 0.) -> void:
	var q := c.sec
	var L := q.s1 - q.s0
	var ds := 2. if c.lod > 0 else 4.
	var n := int(ceilf(L / ds))
	var Q: Dictionary = ZoneFar.BK[q.zone if ZoneFar.BK.has(q.zone) else 2]
	var soft: String = Q.soft
	for e in [-1., 1.]:
		var P := []
		for i in range(-1, n + 2):
			var s := q.s0 + L * float(i) / n
			var u := clampf(float(i) / n, 0., 1.)
			var g := lerpf(q.opt.get("g0", 0.), q.opt.get("g", 0.), smoothstep(0., .3, u))
			var row := []
			for o: float in OFF:
				var sharp := clampf(1. - absf(W_curv(c, s)) * o * 1.2 * e * signf(W_curv(c, s)), .3, 1.) if o > 20. else 1.
				row.append(c.tr.pos(s, e * (q.hw(s) + extra + .4 + o * sharp), lift(c, u, base_y(c, s) + bank_h(s, e, o, g), s)))
			P.append(row)
		var UX := []
		var acc := 0.
		for j in OFF.size():
			if j > 0:
				acc += (P[1][j] as Vector3).distance_to(P[1][j - 1])
			UX.append(acc)
		for j in OFF.size() - 1:
			for i in range(1, n + 1):
				var a: Vector3 = P[i][j]
				var b: Vector3 = P[i + 1][j]
				var d: Vector3 = P[i][j + 1]
				var nn: Vector3 = (b - a).cross(d - a).normalized() * -e
				var B := c.o.buf(soft if absf(nn.y) > Q.st and (j > 1 if g_of(q) < .7 else j > 9) else (Q.low if j < 4 else Q.rock))
				var i0 := B.v.size()
				for t in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var jj: int = t[1]
					var tx: Vector3 = P[t[0] + 1][jj] - P[t[0] - 1][jj]
					var ty: Vector3 = P[t[0]][mini(jj + 1, OFF.size() - 1)] - P[t[0]][maxi(jj - 1, 0)]
					var N: Vector3 = tx.cross(ty).normalized() * -e
					var ao := .62 if jj < 2 else 1.
					c.o.vert(B, P[t[0]][jj], N, tx.normalized(), Color(ao, ao, ao, 1.), Vector2(q.s0 % 1000 + (t[0] - 1) * ds, UX[jj]))
				if e < 0:
					B.ix.append_array([i0, i0 + 2, i0 + 1, i0, i0 + 3, i0 + 2])
				else:
					B.ix.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
		# dressing: rocks at the waterline, forest above
		var dens := [.35, .7, 1.][c.lod] as float
		for i in int(L * .55 * dens):
			var s := c.r.randf_range(q.s0, q.s1)
			var u := (s - q.s0) / L
			var g := lerpf(q.opt.get("g0", 0.), q.opt.get("g", 0.), smoothstep(0., .3, u))
			var sc := c.r.randf_range(.6, 1.7)
			var t := c.r.randf_range(.75, 1.15)
			var key: String = Q.stones[c.r.randi() % (Q.stones as Array).size()]
			# shore stones keep their whole width out of the channel
			var A: AABB = ZoneFar.box[key]
			var o := c.r.randf_range(-.3, 1.6) + maxf(A.size.x, A.size.z) * .5 * sc - .3
			c.inst(key, place(c, s, e, o + extra, g, sc, -(.3 + .9 * smoothstep(.3, .9, g)) * sc), Color(t, t, t))
		for i in int(L * (.50 if g_of(q) < .7 else .34) * dens * Q.td):
			var s := c.r.randf_range(q.s0, q.s1)
			var u := (s - q.s0) / L
			var g := lerpf(q.opt.get("g0", 0.), q.opt.get("g", 0.), smoothstep(0., .3, u))
			var o := 3.8 + 34. * pow(c.r.randf(), 1.7) if g < .5 else 12. + c.r.randf() * 26.
			var key: String = Q.trees[c.r.randi() % (Q.trees as Array).size()]
			if q.opt.has("mid") and absf(s - q.opt.mid) < 11.:
				continue
			c.inst(key, place(c, s, e, o + extra, g, c.r.randf_range(.7, 1.2), -.25), K)
		if c.lod > 0:
			for i in int(L * 1.5 * dens * Q.sd):
				var s := c.r.randf_range(q.s0, q.s1)
				var u := (s - q.s0) / L
				var g := lerpf(q.opt.get("g0", 0.), q.opt.get("g", 0.), smoothstep(0., .3, u))
				if g > .7:
					continue
				var key: String = Q.small[c.r.randi() % (Q.small as Array).size()]
				c.inst(key, place(c, s, e, 1.4 + 9. * c.r.randf() + extra, g, c.r.randf_range(.9, 1.8), -.05), K)
		if c.rich: # its own dice, so the ride itself is the same on every level
			var R := Scenery.rng(q, 900 + e)
			for i in int(L * 1.2 * Q.sd):
				var s := R.randf_range(q.s0, q.s1)
				var g := lerpf(q.opt.get("g0", 0.), q.opt.get("g", 0.), smoothstep(0., .3, (s - q.s0) / L))
				if g <= .7:
					c.inst(Q.small[R.randi() % (Q.small as Array).size()], place(c, s, e, 1.4 + 12. * R.randf() + extra, g, R.randf_range(.8, 1.7), -.05), K)

## headlands: the shore climbs out of the sea at the joint with open water
static func lift(c: WorldGen.Ctx, u: float, h: float, s: float) -> float:
	var q := c.sec
	if q.opt.has("mid"): # the ground lies level where another line crosses
		h = lerpf(h, c.tr.y(s) + .02, smoothstep(26., 10., absf(s - q.opt.mid)))
	if not q.opt.has("rise"):
		return h
	var k := smoothstep(0., .45, u) if q.opt.rise > 0. else smoothstep(1., .55, u)
	return lerpf(c.tr.y(s) - 4., h, k)

static func W_curv(c: WorldGen.Ctx, s: float) -> float:
	return c.tr.curv(s)

static func g_of(q: WorldGen.Sec) -> float:
	return q.opt.get("g", 0.)

## bank altitude: follows the water but steps down more gently than a waterfall does
static func base_y(c: WorldGen.Ctx, s: float) -> float:
	var q := c.sec
	if q.g0 == INF:
		return c.tr.y(s)
	return lerpf(c.tr.y(q.g0), c.tr.y(q.g1), smoothstep(q.g0 - 1., q.g1 + 9., s)) if s > q.g0 - 1. and s < q.g1 + 9. else c.tr.y(s)

static func place(c: WorldGen.Ctx, s: float, e: float, o: float, g: float, sc: float, sink: float) -> Transform3D:
	var T := c.tr.frame(s, e * (c.sec.hw(s) + .4 + o), lift(c, (s - c.sec.s0) / (c.sec.s1 - c.sec.s0), base_y(c, s) + bank_h(s, e, o, g), s) + sink, c.r.randf() * TAU)
	T.basis = T.basis * Basis.from_scale(Vector3.ONE * sc)
	return T

static func portal_back(c: WorldGen.Ctx) -> void:
	var q := c.sec
	for e in [-1., 1.]:
		c.o.box("conc", c.at(q.s0 + .3, e * (q.hw0 + 6.)), Vector3(12., 9., .6), Color(.9, .9, .9), .6)

static func rock(c: WorldGen.Ctx, s: float, x: float, sc: float) -> void:
	var spot := Guard.fit(c, s, x, .62 * sc, .68 * sc, 0, 1.05 * sc, 5.)
	if is_nan(spot.x):
		return
	s = spot.x
	x = spot.y
	var L: Array = ZoneFar.BK[c.sec.zone if ZoneFar.BK.has(c.sec.zone) else 2].stones
	var key: String = L[c.r.randi() % L.size()]
	var A: AABB = ZoneFar.box[key]
	var w := maxf(A.size.x, A.size.z)
	var k := 1.62 * sc / w
	var hy := 1.5 * sc / A.size.y
	var T := c.at(s, x, 0., c.r.randf() * TAU)
	T.origin += Vector3(0, -.42 * sc - A.position.y * hy, 0)
	var o := A.get_center()
	T.basis = T.basis * Basis.from_scale(Vector3(k, hy, k))
	T.origin -= T.basis * Vector3(o.x, 0, o.z)
	c.inst(key, T, Color(.95, .95, .95))
	c.solid(s - .62 * sc, s + .62 * sc, x - .68 * sc, x + .68 * sc, 1.05 * sc, 1.05 * sc)

## a water-worn ledge the river has polished into a ramp
static func ledge(c: WorldGen.Ctx, s: float, x: float, w: float, l: float, h0: float, h1: float) -> void:
	var Q: Dictionary = ZoneFar.BK[c.sec.zone if ZoneFar.BK.has(c.sec.zone) else 2]
	var G := c.o
	var B := G.buf(Q.rock)
	var U := [-.72, -.5, -.3, 0., .3, .5, .72]
	var N := 9
	var P := []
	for i in N + 1:
		var t := float(i) / N
		var row := []
		for j in U.size():
			var e: float = absf(U[j])
			var edge := smoothstep(.48, .72, e)
			var hh := lerpf(h0, h1, t) - edge * (.5 + h1 * t * .9) + (ns(j * 1.7 + s, i * .9) - .5) * .16 * (1. if e > .2 else .35)
			var zz := s - l * .5 + l * t + (.0 if i < N else (ns(j * 2.1, s) - .5) * .5)
			row.append(c.at(zz, x + U[j] * w * (1. + (ns(i * .8, j + s) - .5) * .12), hh).origin)
		P.append(row)
	var F := []
	for j in U.size():
		F.append((P[N][j] as Vector3) - Vector3(0, h1 + 1.2, 0) - c.at(s, 0.).basis.z * .35)
	P.append(F)
	for i in N + 1:
		for j in U.size() - 1:
			var a: Vector3 = P[i][j]
			var b: Vector3 = P[i][j + 1]
			var d: Vector3 = P[i + 1][j]
			var f: Vector3 = P[i + 1][j + 1]
			var n := (b - a).cross(d - a).normalized()
			var i0 := B.v.size()
			for v in [[a, i, j], [b, i, j + 1], [f, i + 1, j + 1], [d, i + 1, j]]:
				var nn := n
				if v[1] < N:
					var tx: Vector3 = P[v[1]][mini(v[2] + 1, U.size() - 1)] - P[v[1]][maxi(v[2] - 1, 0)]
					var ty: Vector3 = P[mini(v[1] + 1, N)][v[2]] - P[maxi(v[1] - 1, 0)][v[2]]
					nn = tx.cross(ty).normalized()
					if i == N:
						nn = n
				G.vert(B, v[0], nn, (b - a).normalized(), Color(.95, .95, .95), Vector2(U[v[2]] * w, v[1] * l / N))
			B.ix.append_array([i0, i0 + 2, i0 + 1, i0, i0 + 3, i0 + 2])

static func log_over(c: WorldGen.Ctx, s: float, x: float) -> void:
	var spot := Guard.fit(c, s, x, .35, 5.6, WorldGen.LOWBAR, 1.95, 0.)
	if is_nan(spot.x):
		return
	# fallen trunk spanning the channel: duck below it
	var g := c.o
	var P := []
	for i in 9:
		P.append(c.tr.pos(s + sin(i * .8) * .15, x + (i - 4) * 1.35, c.tr.y(s) + 1.55 + .05 * sin(i * 1.3)))
	g.tube("planks", P, .36, 10, Color(.62, .52, .42))
	for i in 4:
		g.tube("planks", [P[1 + i * 2], P[1 + i * 2] + Vector3(sin(i * 2.) * .5, .8 + .2 * i, cos(i * 3.) * .5)], .07, 5, Color(.5, .42, .35))
	c.solid(s - .35, s + .35, x - 5.6, x + 5.6, 1.95, 1.95, WorldGen.LOWBAR, 1.08)

## a trunk lying in the water: hop it, or steer for the open end
static func low_log(c: WorldGen.Ctx, s: float, x: float, half: float) -> bool:
	var spot := Guard.fit(c, s, x, .5, half, 0, .92, 2.)
	if is_nan(spot.x):
		return false
	s = spot.x
	x = spot.y
	var P := []
	var n := int(half * 1.6) + 2
	for i in n + 1:
		var u := lerpf(-half, half, float(i) / n)
		P.append(c.at(s + sin(u * .7) * .12, x + u, .44 + .04 * sin(u * 1.9)).origin)
	c.o.tube("planks", P, .46, 11, Color(.62, .52, .42))
	for e in [-1., 1.]:
		var o: Vector3 = P[0 if e < 0. else n]
		c.o.lathe("planks", Transform3D(c.at(s, x).basis * Basis(Vector3.BACK, -e * PI * .5), o), [Vector2(.46, 0), Vector2(.40, .03), Vector2(0, .035)], 11, Color(1.2, 1., .75))
	for i in 3:
		var o: Vector3 = P[1 + i * maxi(1, (n - 2) / 2) if i < 2 else n - 1]
		c.o.tube("planks", [o, o + c.at(s, 0.).basis * Vector3(sin(i * 2.4) * .5, .75 + .15 * i, -.25)], .06, 5, Color(.5, .42, .35))
	if c.sec.zone in [4, 9]:
		c.o.box("snow", c.at(s, x, .84), Vector3(half * 1.8, .14, .5), K, 1.)
	c.solid(s - .5, s + .5, x - half, x + half, .92, .92)
	return true

static func rocks(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var u := 12.
	var m := 1. if q.sd % 2 else -1.
	var hw := q.hw0
	# the pool of patterns grows with difficulty; nothing repeats back to back
	var deck := [0, 1, 2, 3, 4, 6]
	if q.dif > .12:
		deck.append_array([5, 7])
	if q.dif > .4:
		deck.append_array([8, 5])
	var k0 := -1
	while u < q.s1 - q.s0 - 7.:
		var s := q.s0 + u
		hw = q.hw(s)
		var k: int = deck[c.r.randi() % deck.size()]
		if k == k0:
			k = deck[(deck.find(k) + 1) % deck.size()]
		k0 = k
		var need := 0. ## extra length this pattern takes
		match k:
			0:
				rock(c, s, m * hw * .42, c.r.randf_range(1.5, 2.2))
				rock(c, s + 5., -m * hw * .55, c.r.randf_range(1.1, 1.6))
				Zones.ducks(c, s - 1., -m * .5, 5)
			1:
				log_over(c, s, m * 1.5)
				Zones.ducks(c, s - 5., m * .8, 4)
			2:
				# sloping slab, the river's own ramp
				var at := Guard.fit(c, s, -m * hw * .3, 2.7, 2.1, WorldGen.KICK, 1.25, 3.)
				if not is_nan(at.x):
					s = at.x
					var x := at.y
					ledge(c, s, x, 4.2, 5.4, -.1, 1.25)
					c.solid(s - 2.7, s + 2.7, x - 2.1, x + 2.1, -.1, 1.25, WorldGen.KICK)
					Zones.arc(c, s + 2.4, x, 6, 1.6, 13., true)
					rock(c, s + 5., x + .3, 1.3)
					need = 5.
			3:
				q.lanes.append([s - 8., s + 14., -m * 1. - 1.7, -m * 1. + 1.7, 8.])
				rock(c, s, m * hw * .55, 1.7)
				rock(c, s + 5.5, -m * hw * .72, 1.4)
				Zones.ducks(c, s, -m * 1., 6)
			4:
				rock(c, s + 3., 0., 1.25)
				for i in 3:
					ZoneCity.floaty(c, ["crate", "drumred", "tyre"][i] if not q.zone in [5, 7, 8, 11] else "crate", s + i * 2., c.r.randf_range(-hw * .7, hw * .7))
			5:
				# gate of three: two ways through, the narrower one pays
				rock(c, s, 0. + m * .8, 1.5)
				rock(c, s + .4, -hw * .86, 1.7)
				rock(c, s - .3, hw * .86, 1.6)
				Zones.ducks(c, s - 4., m * hw * .52, 6, 0., 2.4)
			6:
				# trunk across all but one side
				var half := (hw * 2. - 3.4) * .5
				if low_log(c, s, m * (hw - half), half):
					Zones.arc(c, s - 4., m * 1.2, 5, 1.1, 9.)
					Zones.ducks(c, s - 4., -m * (hw - 1.6), 3)
			7:
				# slalom
				for i in 3:
					rock(c, s + i * 7.5, (m if i % 2 else -m) * hw * .30, 1.35)
				for i in 3:
					Zones.ducks(c, s - 1. + i * 7.5, (-m if i % 2 else m) * hw * .38, 2, 0., 2.6)
				need = 13.
			8:
				# slide, then hop
				log_over(c, s, 0.)
				var half := (hw * 2. - 3.4) * .5
				low_log(c, s + Zones.step(q) * .95, -m * (hw - half), half)
				Zones.ducks(c, s - 4., m * .5, 4)
				need = Zones.step(q) * .8
		m = -m if c.r.randf() < .7 else m
		u += Zones.step(q) + need

static func gorge(c: WorldGen.Ctx) -> void:
	var q := c.sec
	rocks(c)
	# side falls pouring off the walls, and rocks shaken loose
	for i in 3:
		var s := q.s0 + 20. + i * 20.
		if s > q.s1 - 6.:
			break
		var e := 1. if (i + q.sd) % 2 else -1.
		Zones.jet(c, c.at(s, e * (q.hw(s) + 1.2), 9., -e * PI * .5), 2.4, 9.4, 1.4, "lava" if q.zone == 8 else "fall")
		q.falls.append(s)
	if q.zone == 2:
		for i in 1 + int(q.dif * 2.):
			var s := q.s0 + 34. + i * 17.
			var x := c.r.randf_range(-3.5, 3.5)
			Zones.faller(c, "mossrock%d" % (1 + i), s, x, .8, .85, 1.2, 15.)
	if q.zone in [5, 7, 8]:
		ZoneFar.arch(c, q.s0 + 50.)
		return
	# rope bridge high above
	var s := q.s0 + 48.
	for i in 24:
		var x := -12. + i
		c.o.box("planks", c.at(s, x, 8.4 + x * x * .012), Vector3(.8, .07, 1.5), Color(.8, .74, .66), .8, "", 63)
	for z in [-.75, .75]:
		var P := []
		for i in 13:
			var x := -13. + i * 26. / 12.
			P.append(c.at(s + z, x, 9.4 + x * x * .014).origin)
		c.o.tube("planks", P, .035, 4, Color(.7, .6, .45))

static func falls(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var y1 := c.tr.y(q.g1)
	var hw := q.hw(q.g0)
	# rock step the water leaps from
	var N := c.at(q.g0 - .3, 0.)
	var H := c.tr.y(q.g0) - y1
	for i in 9:
		var x := lerpf(-hw - 2., hw + 2., i / 8.)
		var T := c.at(q.g0 - .9 + sin(i * 2.7) * .5, x, -H - 1.)
		c.o.box(ZoneFar.BK[q.zone].low, T, Vector3(3.4, H + .75 - absf(sin(i * 1.9)) * .3, 1.6 + sin(i * 4.) * .3), Color(.7, .7, .7), .6)
	Zones.arc(c, q.g0 - 2., 0., 8, 1.4, 20., true)
	for i in 3:
		var s := q.g1 + 19. + i * 6.
		if s < q.s1 - 3.:
			rock(c, s, (3.5 if i % 2 else -4.5) + c.r.randf_range(-1, 1), 1.4)
	Zones.kick(c, q.g0 - 2.4, c.r.randf_range(-3., 3.), 3.4, .9) if q.sd % 2 else null

static func bridge(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var s := q.s0 + 24.
	var W := q.hw(s) + 6.
	q.over.append([s - 2.4, s + 2.4, 3.9])
	# trestle road bridge: ride between the piers, some deck planks hang low
	for i in int(W * 2. / .34):
		var x := -W + i * .34
		if absf(x - 2.) < 1. and i % 3:
			continue
		c.o.box("planks", c.at(s, x, 4.3), Vector3(.31, .1, 4.4), K * c.r.randf_range(.7, 1.1), .8, "", 63)
	for z in [-1.9, 1.9]:
		c.o.box("planks", c.at(s + z, 0., 3.95), Vector3(W * 2., .34, .3), Color(.7, .62, .55), .8, "", 63)
		c.o.box("planks", c.at(s + z, 0., 5.3), Vector3(W * 2., .12, .12), Color(.8, .72, .64), .8, "", 63)
		for i in 9:
			c.o.box("planks", c.at(s + z, -W + 1. + i * (W * 2. - 2.) / 8., 4.3), Vector3(.14, 1.05, .14), Color(.7, .62, .55))
	for x in [-5.4, 5.4]: # one clear span: a pier in the middle hides the rider who cuts across behind it
		for z in [-1.9, 1.9]:
			c.o.box("planks", c.at(s + z, x, -1.), Vector3(.45, 5., .45), Color(.6, .54, .48), .5)
		c.o.box("planks", c.at(s, x, 1.9), Vector3(.2, .3, 4.), Color(.6, .54, .48), .7, "", 63)
		c.solid(s - 2.2, s + 2.2, x - .35, x + .35, 4., 4.)
	Zones.ducks(c, s - 5., 2.7, 5)
	# broken jetty ramp, then a log
	var r := q.s0 + 41.
	c.o.wedge("planks", c.at(r, -2.8), Vector2(3.6, 5.), -.1, 1.2, K)
	c.solid(r - 2.5, r + 2.5, -4.6, -1., -.1, 1.2, WorldGen.KICK)
	Zones.arc(c, r + 2., -2.8, 6, 1.8, 13., true)
	log_over(c, r + 9., 5.4)
	rock(c, q.s0 + 10., -4.6, 1.6)

# ------------------------------------------------------------ ironworks
static func library(low: bool) -> Dictionary:
	var L := {}
	for lo in 2:
		var hi := lo == 0 and not low
		var r := RandomNumberGenerator.new()
		r.seed = 5
		var g := Geo.new()
		# north-light shed
		var W := 24.
		var D := 20.
		Kit.wall(g, Kit.O(), W, -3., 7.2, 5, 5.1, "brick2", hi, r, Color(.75, .72, .70), 2.4, 2.9)
		for e in [-1., 1.]:
			g.box("brick2", Kit.O(e * W * .5, -3., -D * .5), Vector3(.4, 10., D), Color(.7, .7, .7))
		for i in 4:
			var x := -W * .5 + i * 6.
			var roof := Japan.lin([Color("4fb0ae"), Color("e2583c"), Color("4fb0ae"), Color("f0b84a")][i], 1.4)
			g.quad("corr", Vector3(x, 7.2, .4), Vector3(x + 5.6, 10., .4), Vector3(x + 5.6, 10., -D), Vector3(x, 7.2, -D), roof, roof)
			g.quad("glass", Vector3(x + 5.6, 10., .4), Vector3(x + 6., 7.2, .4), Vector3(x + 6., 7.2, -D), Vector3(x + 5.6, 10., -D), Color(.1, .12, .12), Color(.1, .12, .12))
			g.quad("brick2", Vector3(x, 7.2, .05), Vector3(x + 6., 7.2, .05), Vector3(x + 5.6, 9.95, .05), Vector3(x, 7.2, .05), Color(.7, .7, .7), Color(.7, .7, .7))
		g.box("verm", Kit.O(0, 7.0, .12), Vector3(W + .5, .34, .3), Color.WHITE, 1., "", 63)
		for i in 3:
			Japan.board(g, Kit.O(-8. + i * 8., 4.75, .5), 2.2, 2.2, [3, 8, 9][i])
		for i in 9:
			Japan.lantern(g, Kit.O(-10. + i * 2.5, 6.9, .75), .30, i % 2 == 0, hi)
		if not L.has("shed"):
			L.shed = []
		L.shed.append(g.commit())
		g = Geo.new()
		g.lathe("rustp", Kit.O(0, -3.), [Vector2(4., 0), Vector2(4., 13.), Vector2(3.9, 13.2), Vector2(.4, 14.6), Vector2(0, 14.6)], 28 if hi else 14, Japan.lin(Color("56b4bd"), 1.5))
		g.lathe("paint", Kit.O(0, 4.2), [Vector2(4.05, 0), Vector2(4.05, 2.4)], 28 if hi else 14, Japan.lin(Color("fff1d6")))
		Japan.word(g, Kit.O(0, 4.35, 4.12), 2., 2., 13)
		for y in [0., 4., 8., 12.6]:
			g.lathe("rust", Kit.O(0, -3. + y), [Vector2(4.02, 0), Vector2(4.12, .05), Vector2(4.12, .25), Vector2(4.02, .3)], 28 if hi else 14, K)
		if hi:
			for e in [-.25, .25]:
				g.tube("rust", [Vector3(e, -2, 4.25), Vector3(e, 10.6, 4.25)], .03, 4, K)
			for i in 26:
				g.tube("rust", [Vector3(-.25, -2 + i * .48, 4.25), Vector3(.25, -2 + i * .48, 4.25)], .02, 4, K)
			g.tube("rust", [Vector3(4.3, -2, 1), Vector3(4.3, 6, 1), Vector3(5.5, 7, 1), Vector3(9, 7, 1)], .25, 8, K)
		if not L.has("tank"):
			L.tank = []
		L.tank.append(g.commit())
		g = Geo.new()
		g.lathe("brick", Kit.O(0, -3.), [Vector2(2.2, 0), Vector2(1.9, 6.), Vector2(1.35, 34.), Vector2(1.6, 34.6), Vector2(1.6, 36.), Vector2(1.2, 36.), Vector2(1., 33.)], 18 if hi else 10, Color(.8, .74, .7))
		for i in 5:
			var y := 18. + i * 3.
			g.lathe("paint", Kit.O(0, -3. + y), [Vector2(lerpf(1.9, 1.35, (y - 6.) / 28.) + .05, 0), Vector2(lerpf(1.9, 1.35, (y - 3.) / 28.) + .05, 3.)], 18 if hi else 10, Japan.lin(Color("e8452f") if i % 2 == 0 else Color("fff4e2")))
		if not L.has("chim"):
			L.chim = []
		L.chim.append(g.commit())
	return L

static func canal_sides(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var L := float(q.s1 - q.s0)
	var n := int(L / 4.)
	for e in [-1., 1.]:
		for i in n:
			var a := q.s0 + L * i / n
			var b := q.s0 + L * (i + 1) / n
			var X := func(s: float, o: float, h: float) -> Vector3: return c.tr.pos(s, e * (q.hw(s) + o), base_y(c, s) + h)
			var t := .8 + .2 * sin(i * 1.7)
			var P := [[X.call(a, .1, -1.2), X.call(b, .1, -1.2), X.call(b, .35, 2.4), X.call(a, .35, 2.4)], [X.call(a, .35, 2.4), X.call(b, .35, 2.4), X.call(b, 1.3, 2.4), X.call(a, 1.3, 2.4)], [X.call(a, 1.3, 2.1), X.call(b, 1.3, 2.1), X.call(b, 60., 2.1), X.call(a, 60., 2.1)]]
			for w in 3:
				var p: Array = P[w]
				if e > 0:
					p = [p[1], p[0], p[3], p[2]]
				c.o.quad(["conc", "conc2", "cobble"][w], p[0], p[1], p[2], p[3], Color(t, t, t) * (.6 if w == 0 else 1.), Color(t, t, t), Vector2(i * 4., 0))
			# railing
			if i % 1 == 0 and c.lod > 0:
				c.o.tube("rustp", [X.call(a, .9, 2.4), X.call(a, .9, 3.5)], .035, 5, Color(.7, .7, .3))
				for h in [3., 3.5]:
					c.o.tube("rustp", [X.call(a, .9, h), X.call(b, .9, h)], .03, 5, Color(.7, .7, .3))
		var u := 8.
		while u < L:
			var s := q.s0 + u
			var k := c.r.randi() % 5
			match k:
				0, 1, 2:
					c.inst("shed", c.tr.frame(s, e * (q.hw(s) + 4.5 + c.r.randf() * 2.), base_y(c, s) + 2., -e * PI * .5))
					u += 24.5
				3:
					c.inst("tank", c.tr.frame(s, e * (q.hw(s) + 7.5), base_y(c, s) + 4., -e * PI * .5))
					u += 11.
				4:
					c.inst("chim", c.tr.frame(s, e * (q.hw(s) + 10.), base_y(c, s) + 4., 0.))
					c.inst("shed", c.tr.frame(s + 4., e * (q.hw(s) + 18.), base_y(c, s) + 2., -e * PI * .5))
					u += 13.
		for i in 3:
			c.inst(["shed", "chim", "block0"][c.r.randi() % 3], c.tr.frame(q.s0 + c.r.randf() * L, e * (q.hw0 + 38. + c.r.randf() * 26.), base_y(c, q.s0) + 3., -e * PI * .5))

static func canal(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var hw := q.hw0
	var L := q.s1 - q.s0
	# pipe racks crossing overhead
	for i in int(L / 26.):
		var s := q.s0 + 16. + i * 26.
		q.over.append([s - .6, s + 2., 6.])
		for z in 3:
			c.o.tube("rust" if z != 1 else "rustp", [c.at(s + z * .7, -hw - 3., 6.4 + z * .12).origin, c.at(s + z * .7, hw + 3., 6.4 + z * .12).origin], .22 + .08 * z, 10, K * (.8 + .1 * z))
		for e in [-1., 1.]:
			c.o.box("rust", c.at(s + .7, e * (hw + 1.8), 2.), Vector3(.35, 4.8, .35), K)
	var u := 13.
	var k := q.sd % 5
	var m := 1. if q.sd % 2 else -1.
	while u < L - 9.:
		var s := q.s0 + u
		match k % 5:
			0:
				Zones.rotor(c, s, m * 2.6, 2.9, 1.5 * m)
				Zones.ducks(c, s - 4., -m * 4.8, 5)
			1:
				# low steam pipe
				c.o.tube("rustp", [c.at(s, -hw - .4, 1.6).origin, c.at(s, hw + .4, 1.6).origin], .4, 12, Color(.8, .8, .8))
				for e in [-3., 0., 3.]:
					c.o.lathe("rust", c.at(s, e, 1.6) * Transform3D(Basis(Vector3.BACK, PI * .5), Vector3.ZERO), [Vector2(.4, -.1), Vector2(.54, -.1), Vector2(.54, .1), Vector2(.4, .1)], 12, K)
				c.solid(s - .4, s + .4, -hw, hw, 2., 2., WorldGen.LOWBAR, 1.08)
				Zones.ducks(c, s - 4., 0., 4)
			2:
				# sunken barge: ride up the bow plate
				var x := m * 2.4
				c.o.wedge("rust", c.at(s, x), Vector2(4., 6.), -.1, 1.35, K)
				c.solid(s - 3., s + 3., x - 2., x + 2., -.1, 1.35, WorldGen.KICK)
				c.o.box("rust", c.at(s + 4., x, -.6), Vector3(4., 1.7, 2.), Color(.8, .8, .8))
				c.solid(s + 3., s + 5., x - 2., x + 2., 1.1, 1.1)
				Zones.arc(c, s + 2.5, x, 6, 1.7, 13., true)
			3:
				# sliding sluice platform
				var b := c.solid(s - .8, s + .8, -1.8, 1.8, .9, .9)
				b.amp = hw - 2.6
				b.frq = 1.1
				b.pha = 0.
				b.bob = 0.
				var g := Geo.new()
				g.box("rustp", Kit.O(0, -.9, 0), Vector3(3.6, 1.8, 1.6), Color(.8, .75, .4), .7)
				g.box("paint", Kit.O(0, .895, 0), Vector3(3.5, .02, 1.5), Kit.YEL, 1.)
				c.dyn.append([b, g, c.at(s, 0.)])
			4:
				for i in 5:
					ZoneCity.floaty(c, ["drumred", "drumblue", "crate", "tote", "tyre"][i], s + i * 1.7, c.r.randf_range(-hw + 1., hw - 1.))
				Zones.jet(c, c.at(s + 3., m * (hw + .2), 2., -m * PI * .5), 1.1, 2.3, 1.8)
				q.falls.append(s + 3.)
		k += 1
		m = -m
		u += Zones.step(q)

static func hall(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var G := c.i
	var hw := q.hw0
	var H := 9.5
	var L := float(q.s1 - q.s0)
	var F := c.at(q.s0, 0.)
	var E := c.at(q.s1, 0., 0., PI)
	for T in [F, E]:
		for e in [-1., 1.]:
			Kit.wall(c.o, T * Kit.O(e * 14.5, 0, 0), 15., -2., 12., 3, 4.6, "brick2", c.lod > 0, c.r, Color(.8, .76, .74), 2., 2.6)
		Kit.wall(c.o, T, 14., 6.5, 12., 0, 4., "brick2", true, c.r, Color(.8, .76, .74))
		c.o.box("rust", T * Kit.O(0, 6.2, .1), Vector3(15., .5, .6), K, .8, "", 63)
	for e in [-1., 1.]:
		c.solid(q.s0 - .1, q.s0 + .5, e * 7., e * 40., 9., 9.).gate = 0.
		c.solid(q.s1 - .5, q.s1 + .1, e * 7., e * 40., 9., 9.).gate = 0.
	G.sky = .32
	var bays := int(L / 8.)
	for e in [-1., 1.]:
		for i in bays:
			var s := q.s0 + (i + .5) * L / bays
			var T := c.at(s, e * hw, 0., -e * PI * .5)
			var w := L / bays
			G.quad("brick2", T * Vector3(-w * .5, -1, 0), T * Vector3(w * .5, -1, 0), T * Vector3(w * .5, 3.4, 0), T * Vector3(-w * .5, 3.4, 0), Color(.5, .5, .5), Color(.8, .8, .8), Vector2(i * w, 0))
			G.quad("brick2", T * Vector3(-w * .5, 6.8, 0), T * Vector3(w * .5, 6.8, 0), T * Vector3(w * .5, H, 0), T * Vector3(-w * .5, H, 0), Color(.7, .7, .7), Color(.7, .7, .7), Vector2(i * w, 0))
			# tall broken windows glowing with daylight
			G.quad("glow", T * Vector3(-w * .5, 3.4, -.1), T * Vector3(w * .5, 3.4, -.1), T * Vector3(w * .5, 6.8, -.1), T * Vector3(-w * .5, 6.8, -.1), Color(.34, .36, .36), Color(.46, .46, .44))
			for j in 6:
				G.box("dark", T * Kit.O(-w * .5 + j * w / 5., 3.4, 0), Vector3(.07 if j % 5 else .9, 3.4, .1), Kit.DARK if j % 5 else Color(.12, .06, .045))
			for h in [4.5, 5.6]:
				G.box("dark", T * Kit.O(0, h, 0), Vector3(w, .06, .1), Kit.DARK)
	# roof: trusses, corrugated sheets with holes
	for i in bays + 1:
		var s := q.s0 + i * L / bays
		var T := c.at(s, 0., H)
		G.box("rust", T, Vector3(hw * 2., .28, .22), K, .8, "", 63)
		G.box("rust", T * Kit.O(0, 1.8, 0), Vector3(hw * 2., .2, .2), K, .8, "", 63)
		for j in 8:
			var x := -hw + j * hw * .25
			G.tube("rust", [T * Vector3(x, .1, 0), T * Vector3(x + hw * .125, 1.9, 0), T * Vector3(x + hw * .25, .1, 0)], .06, 5, K)
		if i == bays:
			break
		for j in 4:
			var U := c.at(s + L / bays * .5, -hw + (j + .5) * hw * .5, H + 2.)
			var w := hw * .25
			var l := L / bays * .5
			if (i * 3 + j + q.sd) % 7 == 0 and i > 0 and i < bays - 1:
				ZoneCity.shaft(c, U, 1.6, H + 2., Color(.85, .86, .80))
				q.lamps.append([U.origin - Vector3(0, 6., 0), Color(1., .92, .80), 4.5, 12.])
				continue
			G.quad("corr", U * Vector3(-w, 0, -l), U * Vector3(w, 0, -l), U * Vector3(w, 0, l), U * Vector3(-w, 0, l), Color(.5, .5, .5, .3), Color(.6, .6, .6, .3))
		c.o.box("corr", c.at(s + L / bays * .5, 0., H + 2.1), Vector3(hw * 2. + 1., .1, L / bays), K, 1., "", 16) if (i * 3 + q.sd) % 7 > 2 else null
	# machinery: columns, spinning flywheels, conveyor, rotors, collapsing beams
	var m := 1. if q.sd % 2 else -1.
	for i in range(1, bays):
		var s := q.s0 + i * L / bays
		for e in [-6.2, 6.2]:
			G.box("rust", c.at(s, e, -1.), Vector3(.42, H + 1., .42), K, .5)
			G.box("conc", c.at(s, e, -1.), Vector3(.9, 1.7, .9), Color(.8, .8, .8), .5)
			c.solid(s - .45, s + .45, e - .45, e + .45, 8., 8.)
	for i in 3:
		var s := q.s0 + 14. + i * 22.
		var e := m if i % 2 else -m
		var g := Geo.new()
		g.lathe("rust", Transform3D(Basis(Vector3.BACK, PI * .5), Vector3(.15, 0, 0)), [Vector2(1.9, 0), Vector2(2.1, 0), Vector2(2.1, .3), Vector2(1.9, .3), Vector2(1.9, 0)], 28, K)
		for j in 6:
			g.box("rust", Transform3D(Basis(Vector3.RIGHT, j * PI / 3.), Vector3.ZERO), Vector3(.14, 1.95, .22), K, .9)
		g.lathe("rust", Transform3D(Basis(Vector3.BACK, PI * .5), Vector3(.5, 0, 0)), [Vector2(0, 0), Vector2(.28, 0), Vector2(.28, 1.), Vector2(0, 1.)], 12, K)
		c.dyn.append([null, g, c.at(s, e * (hw - 1.2), 2.2), [Vector3.RIGHT, 1.8]])
		G.box("rustp", c.at(s, e * (hw - .5), -1.), Vector3(1., 3.2, 2.), Color(.5, .6, .5), .6)
		c.solid(s - 1.6, s + 1.6, e * (hw - 1.9), e * hw, 5., 5.)
	Zones.rotor(c, q.s0 + 22., 0., 3.6, 1.3 * m)
	Zones.ducks(c, q.s0 + 18., m * 4.6, 4)
	var g2 := Geo.new()
	g2.box("rust", Kit.O(0, .2, 0), Vector3(7.5, .4, .35), K, .8, "", 63)
	g2.box("rust", Kit.O(0, .75, 0), Vector3(7.5, .1, .5), K, .8, "", 63)
	g2.box("corr", Kit.O(1.5, .9, .3), Vector3(3., .06, 2.2), K, .8, "", 63)
	Zones.faller(c, g2, q.s0 + 40., -m * 1.6, .5, 3.7, .95, 9.)
	Zones.kick(c, q.s0 + 34.5, -m * 1.6, 3., 1.25)
	Zones.arc(c, q.s0 + 36., -m * 1.6, 5, 1.5, 11., true)
	Zones.rotor(c, q.s0 + 58., m * 2., 3., -1.7 * m)
	Zones.ducks(c, q.s0 + 55., -m * 3.4, 5)
	for i in 5:
		ZoneCity.floaty(c, ["drumred", "crate", "tote", "drumblue", "tyre"][i], q.s0 + 12. + i * 13., c.r.randf_range(-5., 5.))
	for i in 3:
		var T := c.at(q.s0 + 12. + i * 24., -m * 3., H - 1.4)
		c.inst("ilamp", T, Color(1, 1, 1, .3))
		q.lamps.append([T.origin + Vector3(0, -.6, 0), Color(1., .78, .5), 3.6, 11.])
	G.sky = 1.

static func mill(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var N := c.at(q.g0, 0., -.02)
	c.o.box("conc", N * Kit.O(0, -8., .6), Vector3(q.hw(q.g0) * 2. + 1., 7.96, 1.), K, .5)
	# water wheel turning in the race
	var g := Geo.new()
	for x in [-1.2, 1.2]:
		g.lathe("rust", Transform3D(Basis(Vector3.BACK, PI * .5), Vector3(x + .06, 0, 0)), [Vector2(2.5, 0), Vector2(2.9, 0), Vector2(2.9, .12), Vector2(2.5, .12), Vector2(2.5, 0)], 24, K)
	for j in 12:
		g.box("planks", Transform3D(Basis(Vector3.RIGHT, j * PI / 6.), Vector3.ZERO) * Kit.O(0, 2.1, 0), Vector3(2.4, 1., .07), Color(.7, .6, .5), .9, "", 63)
		for x in [-1.2, 1.2]:
			g.box("rust", Transform3D(Basis(Vector3.RIGHT, j * PI / 6.), Vector3(x, 0, 0)), Vector3(.08, 2.6, .10), K, .9)
	g.tube("rust", [Vector3(-2.4, 0, 0), Vector3(2.4, 0, 0)], .16, 8, K)
	var m := 1. if q.sd % 2 else -1.
	var hw := q.hw(q.s0 + 18.)
	c.dyn.append([null, g, c.at(q.s0 + 18., m * (hw - 1.6), 1.6), [Vector3.RIGHT, -1.5]])
	c.solid(q.s0 + 15.2, q.s0 + 20.8, m * (hw - 3.1), m * hw, 5., 5.)
	Zones.ducks(c, q.s0 + 14., -m * 2.5, 5)
	Zones.rotor(c, q.s0 + 9., -m * 3., 2.6, 1.6)
	Zones.kick(c, q.g0 - 2.5, -m * 1.5, 3.4, 1.)
	Zones.arc(c, q.g0 - 1., -m * 1.5, 7, 1.7, 15., true)
	ZoneCity.floaty(c, "crate", q.g1 + 12., 2.)
	ZoneCity.floaty(c, "drumred", q.g1 + 15., -3.)

# ------------------------------------------------------------ frost
static func fence(c: WorldGen.Ctx, s: float, x: float) -> void:
	var spot := Guard.fit(c, s, x, .2, 1.45, WorldGen.SOFT, .95, 0.)
	if is_nan(spot.x):
		return
	var b := c.solid(s - .2, s + .2, x - 1.5, x + 1.5, .95, .95, WorldGen.SOFT)
	b.tag = "fence"
	var g := Geo.new()
	for e in [-1.4, 0., 1.4]:
		g.box("planks", Kit.O(e, -.1, 0), Vector3(.12, 1.15, .1), Color(.8, .75, .7), .8)
	for h in [.3, .62, .92]:
		g.box("planks", Kit.O(0, h, .06), Vector3(3., .14, .045), Color(.95, .9, .85), .9, "", 63)
	g.box("snow", Kit.O(0, 1.05, .06), Vector3(3., .05, .10), K, 1., "", 63)
	c.dyn.append([b, g, c.at(s, x)])

static func hay(c: WorldGen.Ctx, s: float, x: float) -> void:
	var spot := Guard.fit(c, s, x, .75, .75, 0, 1.55, 3.)
	if is_nan(spot.x):
		return
	s = spot.x
	x = spot.y
	c.o.lathe("planks", c.at(s, x, .75) * Transform3D(Basis(Vector3.BACK, PI * .5), Vector3(.7, 0, 0)), [Vector2(0, 0), Vector2(.72, 0), Vector2(.8, .1), Vector2(.8, 1.3), Vector2(.72, 1.4), Vector2(0, 1.4)], 18, Color(1.15, .95, .55))
	c.o.box("snow", c.at(s, x, 1.44), Vector3(1.2, .13, .8), K, 1.)
	c.solid(s - .75, s + .75, x - .75, x + .75, 1.55, 1.55)

static func valley(c: WorldGen.Ctx) -> void:
	var q := c.sec
	if q.opt.get("empty", false):
		Zones.ducks(c, q.s0 + 4., 0., 6)
		for e in [-1., 1.]:
			for i in 4:
				fence(c, q.s0 + 6. + i * 3.2, e * 8.4)
		return
	var u := 11.
	var k := q.sd % 5
	var m := 1. if q.sd % 2 else -1.
	while u < q.s1 - q.s0 - 8.:
		var s := q.s0 + u
		match k % 5:
			0:
				for i in 4:
					fence(c, s, -5.4 + i * 3.6)
				Zones.ducks(c, s + 3., m * 2., 5)
			1:
				c.piece()
				hay(c, s, m * 3.4)
				hay(c, s + .4, m * 5.4)
				c.end()
				hay(c, s + 4., -m * 4.4)
				Zones.ducks(c, s - 2., -m * .5, 5)
			2:
				# snow-packed ramp with chevrons
				var kx := Zones.kick(c, s, -m * 2., 3.6, 1.25)
				Zones.arc(c, s + 1.5, kx, 7, 1.9, 14., true)
				if not is_nan(kx):
					hay(c, s + 5., kx)
			3:
				rock(c, s, m * 2.6, 1.9)
				rock(c, s + 6., -m * 4.6, 1.5)
				q.lanes.append([s - 6., s + 14., -m * 1.4 - 1.6, -m * 1.4 + 1.6, 8.])
				Zones.ducks(c, s, -m * 1.4, 6)
			4:
				# ice sheet lifted by the current: ride over it
				var ix := Guard.fit(c, s, m, 3., 2.5, WorldGen.KICK, .9, 3.)
				if not is_nan(ix.x):
					c.o.wedge("snow", c.at(ix.x, ix.y), Vector2(5., 6.), -.1, .9, Color(.75, .88, 1.))
					c.solid(ix.x - 3., ix.x + 3., ix.y - 2.5, ix.y + 2.5, -.1, .9, WorldGen.KICK)
		k += 1
		m = -m
		u += Zones.step(q)

static func barn(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var hw := q.hw0 + 1.2
	var L := float(q.s1 - q.s0)
	var blue := Color(.15, .36, .625)
	var H := 5.2
	var R := 9.4
	for e2 in [0, 1]:
		var T := c.at(q.s0, 0.) if e2 == 0 else c.at(q.s1, 0., 0., PI)
		for e in [-1., 1.]:
			c.o.box("planks", T * Kit.O(e * 5.6, -.5, -.1), Vector3(2.4, H + .5, .25), blue * 1.6, .8)
			c.o.box("frame", T * Kit.O(e * 4.35, 0, .06), Vector3(.24, 4.7, .12), Color(.8, .8, .78))
			c.o.box("planks", T * Kit.O(e * 6.6, 0, 1.6, e * .5), Vector3(2.2, 4.3, .10), blue * 1.6, .85, "", 63)
			# cross braces on the open doors
			c.o.tube("frame", [T * Kit.O(e * 6.6, 0, 1.6, e * .5) * Vector3(-1, .2, .09), T * Kit.O(e * 6.6, 0, 1.6, e * .5) * Vector3(1, 4.1, .09)], .07, 4, Color(.8, .8, .78))
		c.o.quad("planks", T * Vector3(-6.8, H - .6, .02), T * Vector3(6.8, H - .6, .02), T * Vector3(4.6, 7.6, .02), T * Vector3(-4.6, 7.6, .02), blue * 1.6, blue * 1.6)
		c.o.quad("planks", T * Vector3(-4.6, 7.6, .02), T * Vector3(4.6, 7.6, .02), T * Vector3(.05, R, .02), T * Vector3(-.05, R, .02), blue * 1.6, blue * 1.6)
		c.o.box("frame", T * Kit.O(0, 4.6, .08), Vector3(9., .24, .14), Color(.8, .8, .78), .9, "", 63)
		c.o.box("dark", T * Kit.O(0, 6., .06), Vector3(1.6, 1.6, .1), Color(.03, .03, .03))
	for e in [-1., 1.]:
		c.solid(q.s0 - .2, q.s0 + .3, e * 4.4, e * 16., 7., 7.).gate = 0.
		var A := c.at(q.s0 + L * .5, e * hw)
		c.o.box("planks", A * Kit.O(e * .1, -.5, 0), Vector3(.2, H + .5, L), blue * 1.6, .7)
		c.i.sky = .4
		c.i.box("planks", A * Kit.O(-e * .1, -.5, 0), Vector3(.12, H + .5, L), Color(.62, .5, .4), .5)
		# gambrel roof under snow
		var S := func(x: float, y: float, z: float) -> Vector3: return c.at(q.s0 + L * .5, 0.) * Vector3(e * x, y, z)
		var z0 := L * .5 + .6
		for p in [[hw + .7, H - .5, 4.6, 7.6], [4.6, 7.6, 0., R]]:
			var a: Vector3 = S.call(p[0], p[1], z0)
			var b: Vector3 = S.call(p[0], p[1], -z0)
			var d: Vector3 = S.call(p[2], p[3], -z0)
			var f: Vector3 = S.call(p[2], p[3], z0)
			var up := Vector3(0, .22, 0)
			if e > 0:
				c.o.quad("snow", a + up, b + up, d + up, f + up, K, K)
				c.i.quad("planks", b, a, f, d, Color(.5, .42, .35), Color(.5, .42, .35))
			else:
				c.o.quad("snow", b + up, a + up, f + up, d + up, K, K)
				c.i.quad("planks", a, b, d, f, Color(.5, .42, .35), Color(.5, .42, .35))
	for i in 5:
		var T := c.at(q.s0 + 3. + i * (L - 6.) / 4., 0.)
		c.i.box("planks", T * Kit.O(0, 5.3, 0), Vector3(hw * 2., .28, .28), Color(.6, .5, .4), .8, "", 63)
		for e in [-1., 1.]:
			c.i.box("planks", T * Kit.O(e * (hw - .3), 0, 0), Vector3(.3, 5.4, .3), Color(.6, .5, .4), .6)
	c.i.sky = 1.
	for i in 2:
		var T := c.at(q.s0 + 8. + i * 13., 0., 4.7)
		c.i.ball("glow", Transform3D(Basis().scaled(Vector3.ONE * .13), T.origin), 10, 7, Color(1., .72, .4))
		q.lamps.append([T.origin - Vector3(0, .4, 0), Color(1., .74, .46), 3.8, 12.])
	c.piece()
	hay(c, q.s0 + 11., 3.9)
	hay(c, q.s0 + 12.6, 3.9)
	c.end()
	hay(c, q.s0 + 19., -3.8)
	Zones.kick(c, q.s0 + 24., 1., 3., 1.05)
	Zones.arc(c, q.s0 + 25.5, 1., 5, 1.4, 11., true)
	Zones.ducks(c, q.s0 + 4., -1., 5)
