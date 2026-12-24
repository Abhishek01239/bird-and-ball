class_name ZoneFar
## Red canyon, tide isles, the alien reach and the ember fields: shares the eroded channel builder with the mountain zone.
const K := Color(1, 1, 1)
## per zone: ground cover, waterline, cliff face, steepness that still holds cover, waterline stones, trees, density, undergrowth, density, obstacle stones
const BK := {
	2: {soft = "soil", low = "mrock", rock = "rock", st = .84, stones = ["mossrock", "mossrock1", "mossrock2", "mossrock3", "mossrock4", "mossrock5", "mossrock6", "mossrock7", "mossrock8"], trees = ["t_sugi0", "t_sugi1", "keyaki0", "t_sugi2", "sakura0", "take"], td = 1., small = ["u_fern", "u_grass", "u_bush", "u_hydra", "u_flow", "u_grass", "u_hydra1", "u_flow1"], sd = 1.},
	4: {soft = "snow", low = "rock", rock = "rock", st = .80, stones = ["mossrock", "mossrock1", "mossrock2", "mossrock3", "mossrock4", "mossrock5", "mossrock6", "mossrock7", "mossrock8"], trees = ["t_yuki0", "t_yuki1", "matsu0", "t_yuki2", "t_yuki1", "t_bare"], td = 1., small = ["u_bush", "u_grass", "u_bush", "u_fern"], sd = 1.},
	5: {soft = "sand", low = "redrock", rock = "redrock", st = .86, stones = ["r_sand0", "r_sand1", "r_sand2"], trees = ["t_momiji1", "t_acacia", "t_momiji0", "matsu1"], td = .42, small = ["u_scrub", "u_dry", "u_dry"], sd = .55},
	6: {soft = "beach", low = "beach", rock = "limestone", st = .72, stones = ["r_sand1", "r_sand0", "r_sand2"], trees = ["t_palm0", "t_palm1", "t_palm0"], td = .7, small = ["u_hib", "u_fern", "u_grass", "u_bush"], sd = .7},
	7: {soft = "xsoil", low = "xrockm", rock = "xrockm", st = .84, stones = ["r_x0", "r_x1", "r_x2", "r_x3"], trees = ["t_lum0", "t_lum1", "xtal", "xtal1"], td = .62, small = ["u_xfern", "u_xflow", "u_xtuft", "u_xtuft"], sd = 1.},
	8: {soft = "ash", low = "basalt", rock = "basalt", st = .90, stones = ["r_e0", "r_e1", "r_e2"], trees = ["t_burn0", "column", "column1", "t_burn1"], td = .42, small = ["r_e0", "u_ash"], sd = .30},
	9: {soft = "snow", low = "snow", rock = "rock", st = .74, stones = ["mossrock", "mossrock1", "mossrock2", "mossrock3", "mossrock4", "mossrock5", "mossrock6"], trees = ["t_yuki0", "t_yuki1", "t_yuki2", "t_yuki0", "t_yuki1"], td = 1.05, small = ["u_yuki", "u_bush", "u_bush"], sd = .10},
	10: {soft = "soil", low = "rock", rock = "rock", st = .80, stones = ["mossrock1", "mossrock3", "mossrock5"], trees = ["sakura1", "keyaki1", "sakura2"], td = .6, small = ["u_grass", "u_flow1", "u_flow", "u_hydra", "u_flow2"], sd = 1.},
	11: {soft = "sand", low = "sand", rock = "redrock", st = .60, stones = ["r_sand0", "r_sand1", "r_sand2"], trees = ["t_date0", "t_acacia", "t_date1"], td = .20, small = ["u_dry", "u_scrub"], sd = .28}}
## styled copies of scanned models: key -> [source mesh keys, scan shader values, foliage shader values, scale]
const ST := {
	r_sand = [["nboulder", "nboulder1", "nboulder2"], {gain = 1.25, tint = Color(1., .82, .68)}, {}, 1.],
	r_quiver = [["quiver2"], {gain = 1.3}, {}, 1.3], r_searsia = [["searsia"], {gain = 1.1}, {gain = 1.2}, 1.1], r_snag = [["snag"], {gain = 1.2}, {}, 1.],
	r_shore = [["crocks"], {gain = 1.35}, {}, .26], r_palm = [["isl_a", "isl_b"], {gain = 1.1}, {gain = 1.35}, 1.],
	r_stack = [["mount"], {gain = 1.4, tint = Color(1., .95, .86), top_amt = .55, top_col = Color(.20, .30, .08)}, {}, .8], r_scliff = [["ccliff", "ccliff1"], {gain = 1.3}, {}, 1.],
	r_mesa = [["mount"], {gain = 1.45, tint = Color(1., .62, .44), gray = .5}, {}, 1.2],
	r_x = [["moonrock", "nboulder", "nboulder1", "moonrock1"], {gray = .7, tint = Color(.86, .70, 1.), gain = 1.1, glow_col = Color(.10, .8, .7), glow = 1.1}, {}, 1.],
	r_xstack = [["mount"], {gray = .7, tint = Color(.86, .64, .95), gain = 1.3, glow_col = Color(.10, .8, .7), glow = .9}, {}, .9],
	r_glow = [["isl_b", "isl_a"], {gray = .8, tint = Color(.8, .7, .9), gain = 1.}, {gray = .8, tint = Color(.50, 1., .92), gain = 1.25, glow_col = Color(.10, .75, .66), glow = .75}, 1.],
	xfern = [["fern", "fern1"], {}, {gray = .8, tint = Color(.85, .55, 1.), gain = 1.5, glow_col = Color(.45, .12, .75), glow = 1.1}, 1.5],
	xgrass = [["grass1", "grass2"], {}, {gray = .8, tint = Color(.55, .95, .95), gain = 1.4, glow_col = Color(.05, .6, .55), glow = .8}, 1.6],
	r_e = [["boulder", "nboulder", "nboulder2"], {gray = .9, tint = Color(.52, .47, .47), gain = 1.0, glow_col = Color(1., .24, .03), glow = 3.2}, {}, 1.],
	r_estack = [["mount"], {gray = .9, tint = Color(.50, .45, .45), gain = 1.1, glow_col = Color(1., .24, .03), glow = 2.4}, {}, 1.1],
	r_dead = [["snag"], {gray = .8, tint = Color(.35, .30, .30), glow_col = Color(1., .3, .05), glow = 1.4}, {}, 1.2]}
static var box := {} ## stone key -> bounds, so scenery and collision agree

static func library(L: Dictionary) -> void:
	for k: String in ST:
		var a: Array = ST[k]
		var many: bool = (a[0] as Array).size() > 1 or k in ["r_palm", "r_glow"]
		for i in (a[0] as Array).size():
			var src: Array = L[a[0][i]]
			var out := []
			for m: ArrayMesh in src:
				var n := ArrayMesh.new()
				for q in m.get_surface_count():
					var A := m.surface_get_arrays(q)
					var v: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
					for j in v.size():
						v[j] *= a[3]
					A[Mesh.ARRAY_VERTEX] = v
					n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
					n.surface_set_material(q, Mats.styled(m.surface_get_material(q), k, a[1], a[2]))
				out.append(n)
			var key := k + (str(i) if many and k.begins_with("r_") else ("" if i == 0 else str(i)))
			L[key] = out
			box[key] = (out[0] as ArrayMesh).get_aabb()
	for z in BK:
		for k: String in BK[z].stones:
			box[k] = (L[k][0] as ArrayMesh).get_aabb()
	# crystals, basalt columns
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for v in 2:
		var ms := []
		for lo in 2:
			r.seed = 9 + v
			var g := Geo.new()
			for i in 7:
				var h := r.randf_range(1.6, 6.2) * (1.35 if i == 0 else .8)
				var a := r.randf() * TAU
				var T := Transform3D(Basis.from_euler(Vector3(cos(a) * .42, r.randf() * 3., sin(a) * .42)) if i else Basis(), Vector3(sin(a), -.15, -cos(a)) * r.randf_range(.3, 1.1))
				var c := Color(.12, .50, .56).lerp(Color(.44, .16, .72), r.randf())
				g.lathe("crystal", T, [Vector2(h * .075, 0), Vector2(h * .10, h * .55), Vector2(h * .085, h * .80), Vector2(0, h)], 6, c * .5, c * 1.5)
			ms.append(g.commit())
		L["xtal" if v == 0 else "xtal1"] = ms
		ms = []
		for lo in 2:
			r.seed = 30 + v
			var g := Geo.new()
			for i in 19:
				var q := i * 2.399
				var d := sqrt(float(i)) * .62
				var h := (7.5 - d * 1.9) * r.randf_range(.75, 1.1) + 1.
				g.lathe("basalt", Transform3D(Basis(Vector3.UP, .3), Vector3(cos(q) * d, -1., sin(q) * d)), [Vector2(.46, 0), Vector2(.45, h), Vector2(.36, h + .08), Vector2(0, h + .09)], 6, Color(.9, .9, .9))
			ms.append(g.commit())
		L["column" if v == 0 else "column1"] = ms
	for q in [["arch_red", "redrock"], ["arch_x", "xrockm"], ["arch_sea", "limestone"], ["arch_ember", "basalt"]]:
		L[q[0]] = [_arch(5, q[1], 56, 26), _arch(5, q[1], 24, 12)]

## a natural arch wide enough to ride below
static func _arch(sd: int, mt: String, nu: int, nv: int) -> ArrayMesh:
	var f := FastNoiseLite.new()
	f.seed = sd
	f.frequency = .16
	f.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	f.fractal_octaves = 4
	var h := FastNoiseLite.new()
	h.seed = sd + 1
	h.frequency = .07
	var g := Geo.new()
	var B := g.buf(mt)
	var P := []
	for i in nu + 1:
		var t := float(i) / nu
		var a := lerpf(-.16, PI + .16, t)
		var o := Vector3(cos(a) * 16.8, sin(a) * 14.5 - 1.6, h.get_noise_1d(t * 60.) * 2.4)
		var u := Vector3(cos(a), sin(a), 0)
		var rad := 2.1 + 2.3 * pow(absf(cos(a)), 2.) + h.get_noise_1d(t * 90. + 50.) * .9
		var row := []
		for j in nv + 1:
			var w := TAU * (j % nv) / nv
			var d := (u * cos(w) + Vector3.BACK * sin(w) * 1.25).normalized()
			var p := o + d * rad
			var k := rad * (1. + .38 * f.get_noise_3dv(p) + .07 * sin(p.y * 2.6 + h.get_noise_3dv(p * 2.) * 5.))
			if cos(w) < 0.:
				k *= 1. + .28 * cos(w)
			row.append(o + d * k)
		P.append(row)
	for i in nu + 1:
		for j in nv + 1:
			var tx: Vector3 = P[mini(i + 1, nu)][j] - P[maxi(i - 1, 0)][j]
			var ty: Vector3 = P[i][(j + 1) % nv] - P[i][posmod(j - 1, nv)]
			var n := ty.cross(tx).normalized()
			g.vert(B, P[i][j], n, tx.normalized(), K, Vector2(i * 52. / nu, j * 18. / nv))
	for i in nu:
		for j in nv:
			var q := i * (nv + 1) + j
			B.ix.append_array([q, q + nv + 1, q + 1, q + 1, q + nv + 1, q + nv + 2])
	return g.commit()

static func arch(c: WorldGen.Ctx, s: float) -> void:
	var k: String = {5: "arch_red", 6: "arch_sea", 7: "arch_x", 8: "arch_ember", 11: "arch_red"}[c.sec.zone]
	var T := c.at(s, 0., -1.2)
	T.basis = T.basis * Basis.from_scale(Vector3(1.0, 1.05, 1.2))
	c.inst(k, T)

static func build(c: WorldGen.Ctx) -> void:
	var q := c.sec
	match q.kind:
		"sea":
			sea(c)
		"mouth":
			ZoneWild.banks(c)
			ropes(c)
			Zones.ducks(c, q.s0 + 12., 0., 6)
		"reach":
			if q.zone == 3:
				ZoneWild.canal_sides(c)
			else:
				ZoneWild.banks(c)
				skyline(c)
			calm(c)
		"arch":
			ZoneWild.banks(c)
			ZoneWild.rocks(c)
			arch(c, q.s0 + 34.)

## arena water: mostly clear, a little to steer around, plenty to collect
static func calm(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var m := 1. if q.sd % 2 else -1.
	Zones.ducks(c, q.s0 + 10., m * 2.6, 5, -m * .5)
	Zones.ducks(c, q.s0 + 46., -m * 3., 5, m * .4)
	if q.opt.get("bare", false):
		return
	ZoneWild.rock(c, q.s0 + 34., m * q.hw(q.s0 + 34.) * .72, 1.3)
	if q.dif > .3 and q.s1 - q.s0 > 60:
		ZoneWild.rock(c, q.s0 + 56., -m * q.hw(q.s0 + 56.) * .62, 1.5)

static func ropes(c: WorldGen.Ctx) -> void:
	# lane floats mark how far out the current carries you
	var q := c.sec
	for e in [-1., 1.]:
		var u := 1.
		while u < q.s1 - q.s0:
			var s := q.s0 + u
			c.o.lathe("vinyl", c.at(s, e * (q.hw(s) + .5), -.25), [Vector2(0, 0), Vector2(.26, .10), Vector2(.30, .3), Vector2(.2, .52), Vector2(0, .58)], 10, Color(.80, .10, .02) if int(s / 4.) % 2 else Color(.85, .85, .82))
			u += 4.

static func sea(c: WorldGen.Ctx) -> void:
	var q := c.sec
	ropes(c)
	if q.opt.get("calm", false):
		calm(c)
	else:
		ZoneWild.rocks(c)
	var L := float(q.s1 - q.s0)
	# islets with palms, sea stacks behind them
	for i in int(L / 26.):
		var e := 1. if (i + q.sd) % 2 else -1.
		var s := q.s0 + (i + .5) * 26.
		var x := e * (q.hw0 + c.r.randf_range(15., 40.))
		var R := c.r.randf_range(5., 9.)
		var T := c.at(s, x, -R * .10)
		c.o.ball("beach", Transform3D(T.basis * Basis.from_scale(Vector3(R * 1.3, R * .17, R)), T.origin), 24, 10, Color(1.05, 1.02, .95))
		for j in 3 + c.r.randi() % 3:
			var a := c.r.randf() * TAU
			var U := c.at(s + sin(a) * R * .45, x + cos(a) * R * .55, R * .02, a)
			U.basis = U.basis * Basis.from_scale(Vector3.ONE * c.r.randf_range(.5, .85))
			c.inst("t_palm%d" % (c.r.randi() % 2), U)
		for j in 4:
			var a := c.r.randf() * TAU
			var U := c.at(s + sin(a) * R * .95, x + cos(a) * R * 1.2, -.5, a * 3.)
			U.basis = U.basis * Basis.from_scale(Vector3.ONE * 2.2)
			c.inst("r_shore", U)
			var V := c.at(s + sin(a) * R * .5, x + cos(a) * R * .6, R * .05, a)
			V.basis = V.basis * Basis.from_scale(Vector3.ONE * 1.6)
			c.inst(["u_hib", "u_fern", "u_bush"][j % 3], V)
	for i in 2:
		var e := -1. if (i + q.sd) % 2 else 1.
		var x := e * (q.hw0 + c.r.randf_range(46., 100.))
		var U := c.at(q.s0 + c.r.randf() * L, x, -3., c.r.randf() * TAU)
		U.basis = U.basis * Basis.from_scale(Vector3.ONE * c.r.randf_range(.55, 1.1))
		c.inst("r_stack" if c.r.randf() < .55 else ["r_scliff0", "r_scliff1"][i], U)
	if q.opt.get("arch", false):
		arch(c, q.s0 + 40.)

## landmarks beyond the banks
static func skyline(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var k: String = {5: "r_mesa", 7: "r_xstack", 8: "r_estack", 11: "r_mesa"}.get(q.zone, "")
	if k == "":
		return
	var e := 1. if q.sd % 2 else -1.
	for i in 2:
		var U := c.at(q.s0 + c.r.randf() * (q.s1 - q.s0), e * (q.hw0 + c.r.randf_range(52., 88.)), -2., c.r.randf() * TAU)
		U.basis = U.basis * Basis.from_scale(Vector3(1., 1.15, 1.) * c.r.randf_range(.8, 1.4))
		c.inst(k, U)
		e = -e
