class_name Props extends RefCounted
## Models every prop, obstacle and vehicle once, then shares the meshes between chunks.
## key -> Array[ArrayMesh] variants
static var cache := {}
## key -> simplified far variants
static var lo := {}
static var mats := {}

static func mat(n: String) -> ShaderMaterial:
	if mats.has(n):
		return mats[n]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/prop.gdshader")
	var P := func(d: Dictionary) -> void:
		for k in d:
			m.set_shader_parameter(k, d[k])
	match n:
		"leaf":
			P.call({sway = 1.0, rough = .9})
		"bark":
			P.call({detail = load("res://assets/scan/jaca_trunk_c.jpg"), detail_n = load("res://assets/scan/jaca_trunk_n.jpg"), pbr = 1.0, detail_amt = .85, detail_tile = 1.0})
		"rock":
			P.call({detail = load("res://assets/ground/rock_face_03_c.jpg"), detail_n = load("res://assets/ground/rock_face_03_n.jpg"), pbr = 1.0, detail_amt = .85, detail_tile = .5})
		"snowrock":
			P.call({detail = load("res://assets/ground/rock_face_03_c.jpg"), detail_n = load("res://assets/ground/rock_face_03_n.jpg"), pbr = 1.0, detail_amt = .8, detail_tile = .5, top_col = Color(.93, .96, 1), top_amt = 1.0})
		"mossrock":
			P.call({detail = load("res://assets/ground/mossy_rock_c.jpg"), detail_n = load("res://assets/ground/mossy_rock_n.jpg"), pbr = 1.0, detail_amt = .8, detail_tile = .5, top_col = Color(.25, .38, .12), top_amt = .7})
		"stone":
			P.call({detail = load("res://assets/ground/cliff_side_c.jpg"), detail_n = load("res://assets/ground/cliff_side_n.jpg"), pbr = 1.0, detail_amt = .85, detail_tile = .2})
		"wood":
			P.call({detail = load("res://assets/ground/weathered_planks_c.jpg"), detail_n = load("res://assets/ground/weathered_planks_n.jpg"), pbr = 1.0, detail_amt = .85, detail_tile = .3})
		"concrete":
			P.call({detail = load("res://assets/ground/concrete_pavement_c.jpg"), detail_n = load("res://assets/ground/concrete_pavement_n.jpg"), pbr = 1.0, detail_amt = .8, detail_tile = .25})
		"metal":
			P.call({rough = .35, metal = .35, glow = 3.0})
		"glow":
			P.call({rough = .3, glow = 3.2})
		"ice":
			m.shader = load("res://shaders/ice.gdshader")
			P.call({tn = load("res://assets/scan/boulder_01_n.jpg"), tx = load("res://assets/ground/snow_03_c.jpg")})
		"xcrystal":
			m.shader = load("res://shaders/ice.gdshader")
			P.call({tn = load("res://assets/scan/boulder_01_n.jpg"), tx = load("res://assets/ground/gray_rocks_c.jpg"), deep = Color(.20, .10, .42), edge = Color(.55, .80, .90), inner = .55, frost = 0.})
		"obsid":
			m.shader = load("res://shaders/ice.gdshader")
			P.call({tn = load("res://assets/scan/boulder_01_n.jpg"), tx = load("res://assets/ground/dark_rock_c.jpg"), deep = Color(.05, .045, .05), edge = Color(.16, .13, .13), inner = 0., frost = 0.})
		"paint":
			P.call({rough = .20, metal = .12, glow = 2.2})
		"cityconc":
			P.call({detail = load("res://assets/ground/concrete_pavement_c.jpg"), detail_n = load("res://assets/ground/concrete_pavement_n.jpg"), pbr = 1.0, detail_amt = .75, detail_tile = .3, rough = .82})
	mats[n] = m
	return m

## surface key of a converted scan ("L:" prefix = leaf cluster); `st` = biome styling for tint/snow/glow
static var smats := {}
static func smat(k: String, st: Dictionary) -> ShaderMaterial:
	var id := k + str(st.hash())
	if smats.has(id):
		return smats[id]
	var leaf := k.begins_with("L:")
	var ground := k.begins_with("G:")
	var n := k.trim_prefix("L:").trim_prefix("G:")
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % ("foliage" if leaf else "scan"))
	m.set_shader_parameter("tc", load("res://assets/%s/%s_c.%s" % ["ground" if ground else "scan", n, "webp" if leaf else "jpg"]))
	m.set_shader_parameter("tn", load("res://assets/%s/%s_n.jpg" % ["ground" if ground else "scan", n]))
	for q in st:
		if q.begins_with("leaf_"):
			if leaf:
				m.set_shader_parameter(q.trim_prefix("leaf_"), st[q])
		elif q.begins_with("wood_"):
			if not leaf:
				m.set_shader_parameter(q.trim_prefix("wood_"), st[q])
		else:
			m.set_shader_parameter(q, st[q])
	smats[id] = m
	return m

## registers scans under a prop key: names from ScanIndex.SCAN, optional resize, styling
static func scans(key: String, from: Array, st := {}, sc := 1., most := 99) -> void:
	var out := []
	var far := []
	for f in from:
		for e: Dictionary in ScanIndex.SCAN[f]:
			for l in 2:
				var src: ArrayMesh = load("res://assets/scan/%s_%d.res" % [e.n, l])
				var ks: Array = e.lo if l else e.hi
				var m: ArrayMesh = src.duplicate() if sc == 1. else _scaled(src, sc)
				for i in m.get_surface_count():
					m.surface_set_material(i, smat(ks[i], st))
				(far if l else out).append(m)
	# spread the choice over all source scans
	if out.size() > most:
		var o2 := []
		var f2 := []
		for i in most:
			var j := i * out.size() / most
			o2.append(out[j])
			f2.append(far[j])
		out = o2
		far = f2
	cache[key] = out
	lo[key] = far

## A natural rock arch: one eroded solid with a scanned rock surface, standing in scanned boulders.
static func rock_arch(st: Dictionary, sd: int, rock: String) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var res := []
	var plan := []
	var bs := []
	for e: Dictionary in ScanIndex.SCAN["boulder"] + ScanIndex.SCAN["nboulder"]:
		bs.append(e)
	for s in [-1., 1.]:
		for q in 3:
			plan.append([q % 2, Vector3(s * (14. + q * 2.2), .3, r.randf_range(-3, 3)), Basis(Vector3.UP, r.randf() * TAU), r.randf_range(1.0, 2.2)])
	for l in 2:
		var m := ArrayMesh.new()
		_eroded_arch(m, sd, [56, 26] if l == 0 else [24, 12], smat("G:" + rock, st))
		for k in 2:
			var t := SurfaceTool.new()
			var src: ArrayMesh = load("res://assets/scan/%s_%d.res" % [bs[k * 2].n, l])
			for q in plan:
				if q[0] == k:
					t.append_from(src, 0, Transform3D((q[2] as Basis).scaled(Vector3.ONE * q[3]), q[1]) * Transform3D(Basis(), Vector3(0, -1.0, 0)))
			t.commit(m)
			m.surface_set_material(m.get_surface_count() - 1, smat((bs[k * 2].hi as Array)[0], st))
		res.append(m)
	return res

static func _eroded_arch(m: ArrayMesh, sd: int, res: Array, mt: Material) -> void:
	var f := FastNoiseLite.new()
	f.seed = sd
	f.frequency = .16
	f.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	f.fractal_octaves = 4
	var g := FastNoiseLite.new()
	g.seed = sd + 1
	g.frequency = .07
	var b := MB.new()
	var nu: int = res[0]
	var nv: int = res[1]
	for i in nu + 1:
		var t := float(i) / nu
		var a := lerpf(-.12, PI + .12, t)
		var o := Vector3(cos(a) * 14.6, sin(a) * 12.6 - .6, 0)
		o.z = g.get_noise_1d(t * 60.) * 2.4
		var out := Vector3(cos(a), sin(a), 0)
		var rad := 2.1 + 1.7 * pow(absf(cos(a)), 2.) + g.get_noise_1d(t * 90. + 50.) * .9
		for j in nv + 1:
			var w := TAU * (j % nv) / nv
			var d := (out * cos(w) + Vector3.BACK * sin(w) * 1.25).normalized()
			var p := o + d * rad
			# ridged erosion, horizontal strata ledges, and a flatter underside
			var k := rad * (1. + .38 * f.get_noise_3dv(p) + .07 * sin(p.y * 2.6 + g.get_noise_3dv(p * 2.) * 5.))
			if cos(w) < 0.:
				k *= 1. + .28 * cos(w)
			b.vert(o + d * k, Color.WHITE, Vector2(t * 7., float(j) / nv * 3.))
	for i in nu:
		for j in nv:
			var q := i * (nv + 1) + j
			b.tri(q, q + 1, q + nv + 1)
			b.tri(q + 1, q + nv + 2, q + nv + 1)
	b.commit(m, mt)

static func _scaled(src: ArrayMesh, sc: float) -> ArrayMesh:
	var m := ArrayMesh.new()
	for i in src.get_surface_count():
		var A := src.surface_get_arrays(i)
		var v: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
		for q in v.size():
			v[q] *= sc
		A[Mesh.ARRAY_VERTEX] = v
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return m

static func one(b: MB, m: String) -> ArrayMesh:
	return b.commit(ArrayMesh.new(), mat(m))

static func get_mesh(key: String, i: int) -> ArrayMesh:
	if not cache.has(key):
		_make(key)
	var a: Array = cache[key]
	return a[absi(i) % a.size()]

static func get_lo(key: String, i: int) -> ArrayMesh:
	if not cache.has(key):
		_make(key)
	var a: Array = lo.get(key, cache[key])
	return a[absi(i) % a.size()]
const ALL := ["icespire", "cabin", "icearch", "bldg", "tower", "lamp", "signal", "bench", "billboard", "skybridge", "crane", "ruin", "rootarch", "mushroom", "waterfall", "obelisk", "hut", "ribs", "lighthouse", "pylonarch", "boat", "coral", "crystal", "ringarch", "tentacle", "basalt", "lavafall", "basaltarch", "obsidian",
	"car", "bus", "gate", "train", "shard", "ramp", "deck", "tile", "wall", "rail", "core", "ring", "spikes", "trunk", "fish"]

static func warm() -> void:
	for k in SCANS.keys() + ALL:
		if not cache.has(k):
			_make(k)

## key: [scan sets, styling, scale, max variants]. Every natural object in the game is a converted real-world scan.
static var SCANS := {
	pine = [["fir_a", "pine_a", "fir_b", "firsap"], {top_amt = .82, leaf_gain = 1.15}, 1., 4],
	sapling = [["firsap"], {top_amt = .8, leaf_gain = 1.15}, .42, 1],
	snowrock = [["boulder", "mossrock"], {gray = .75, top_amt = .85, gain = 1.1}, 1., 4],
	snowcliff = [["cliff", "mount"], {gray = .65, top_amt = .75, gain = 1.15}, 1., 3],
	conifer = [["fir_a", "pine_a", "fir_b", "firsap"], {leaf_gain = 1.25}, 1., 4],
	broad = [["jaca", "small", "isl_a"], {leaf_gain = 1.2}, 1., 3],
	fern = [["fern"], {gain = 1.2, sway = .1, flutter = .02}, 1., 3],
	herb = [["herb"], {gain = 1.1, sway = .15, flutter = .015}, 1.7, 3],
	bush = [["shrub4", "shrub"], {gain = 1.15, sway = .12, flutter = .02}, 1.7, 3],
	grass = [["grass"], {gain = 1.15, sway = .22, flutter = .015}, 1.5, 3],
	tallgrass = [["tallgrass"], {gain = 1.2, sway = .18, flutter = .012}, 1.7, 2],
	drygrass = [["grass"], {gain = 1.35, tint = Color(1, .86, .62), gray = .45, sway = .22, flutter = .015}, 1.4, 2],
	mossrock = [["mossrock"], {top_amt = .5, top_col = Color(.19, .27, .08), gain = 1.7, gray = .45}, 1.1, 4],
	fboulder = [["boulder"], {top_amt = .5, top_col = Color(.19, .27, .08), gain = 1.15}, 1., 2],
	fcliff = [["cliff", "mount"], {top_amt = .45, top_col = Color(.17, .24, .08), gain = 1.15}, 1., 3],
	log = [["log"], {top_amt = .3, top_col = Color(.20, .27, .09)}, 1., 2],
	stump = [["stump"], {}, 1.2, 1],
	roots = [["roots"], {}, .8, 1],
	twigs = [["twigs"], {}, 1., 2],
	snag = [["snag"], {}, 1., 1],
	sandrock = [["nboulder"], {gain = 1.2}, 1., 3],
	dcliff = [["ncliff"], {gain = 1.2, tint = Color(1, .86, .74)}, 1.25, 2],
	quiver = [["quiver2"], {gain = 1.2}, 1.25, 1],
	rooibos = [["rooibos"], {gain = 1.3, sway = .1, flutter = .012}, 1.2, 3],
	searsia = [["searsia"], {leaf_gain = 1.1}, 1., 1],
	palm = [["isl_a", "isl_b"], {leaf_gain = 1.25}, 1., 2],
	seacliff = [["ccliff"], {gain = 1.2}, 1., 2],
	seastack = [["mount"], {gain = 1.25, tint = Color(1, .95, .86)}, .8, 1],
	shorerock = [["crocks"], {gain = 1.2}, .7, 1],
	xrock = [["moonrock", "nboulder"], {gray = .7, tint = Color(.95, .72, .88), gain = .95, glow_col = Color(.10, .8, .7), glow = .8}, 1., 4],
	xcliff = [["ncliff", "mount"], {gray = .7, tint = Color(.90, .68, .82), gain = 1.0, glow_col = Color(.10, .8, .7), glow = .7}, 1.3, 3],
	glowtree = [["isl_b", "isl_a"], {leaf_gray = .8, leaf_tint = Color(.55, 1.0, .95), leaf_gain = 1.2, leaf_glow_col = Color(.10, .75, .66), leaf_glow = .55, wood_gray = .8, wood_tint = Color(.8, .7, .85)}, 1., 2],
	xfern = [["fern"], {gray = .8, tint = Color(.85, .55, 1.0), gain = 1.4, glow_col = Color(.45, .12, .75), glow = .8, sway = .1, flutter = .02}, 1.3, 3],
	xgrass = [["grass"], {gray = .8, tint = Color(.55, .95, .95), gain = 1.3, glow_col = Color(.05, .6, .55), glow = .5, sway = .22, flutter = .015}, 1.6, 2],
	boulder = [["boulder"], {gray = .85, gain = .38, glow_col = Color(1, .22, .03), glow = 1.6}, 1.1, 2],
	ecliff = [["cliff", "ncliff"], {gray = .9, gain = .36, glow_col = Color(1, .22, .03), glow = 1.4}, 1.3, 3],
	burnt = [["snag"], {gray = .9, gain = .22}, 1.2, 1],
	burnttrunk = [["log", "stump"], {gray = .9, gain = .25}, 1.2, 3],
	smallrock = [["boulder"], {gray = .85, gain = .40}, .62, 2],
	barrier = [["barrier"], {gain = 1.2}, 1.4, 2],
	citytree = [["small"], {leaf_gain = 1.2}, 1., 1],
	pcar = [["ccar"], {}, 1., 1],
	ubox = [["ubox"], {}, 1., 1],
}

static func _make(key: String) -> void:
	var AR := {icearch = ["snowrock", "rock_face_03"], rootarch = ["mossrock", "mossy_rock"], basaltarch = ["boulder", "dark_rock"], ringarch = ["xrock", "cliff_side"]}
	if AR.has(key):
		cache[key] = []
		lo[key] = []
		for i in 2:
			var a := rock_arch(SCANS[AR[key][0]][1], 5 + i * 7, AR[key][1])
			cache[key].append(a[0])
			lo[key].append(a[1])
		return
	if SCANS.has(key):
		scans(key, SCANS[key][0], SCANS[key][1], SCANS[key][2], SCANS[key][3])
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash(key)
	var out := []
	var far := []
	match key:
		"pine":
			for k in 3:
				var t := MB.new()
				var f := MB.new()
				var l := MB.new()
				var h := r.randf_range(8, 13)
				t.tube([Vector3.ZERO, Vector3(.1, h * .5, 0), Vector3(0, h, .05)], [.34, .2, .03], Color(.36, .25, .18), 6)
				var tiers := 9
				for i in tiers:
					var q := float(i) / tiers
					var y := h * (.14 + .82 * q)
					var rad := (1 - q) * h * .27 + .25
					var nb := 9 - i / 3
					for j in nb:
						var a := TAU * (j + .5 * (i % 2)) / nb + r.randf() * .3
						var d := Vector3(cos(a), 0, sin(a))
						var s := Vector3(-d.z, 0, d.x)
						var L := rad * r.randf_range(.85, 1.12)
						var root := Vector3(0, y + h * .05, 0)
						var mid := d * L * .55 + Vector3(0, y - L * .06, 0)
						var tip := d * L + Vector3(0, y - L * .34, 0)
						var g := Color(.10, .24, .20).lerp(Color(.17, .34, .26), r.randf())
						var sn := Color(.90, .95, 1)
						f.sway = 0
						var v0 := f.vert(root, g.lerp(sn, .5))
						f.sway = .02
						var v1 := f.vert(mid + s * L * .30 - Vector3(0, L * .12, 0), g)
						var v2 := f.vert(mid + Vector3(0, L * .07, 0), sn.lerp(g, r.randf() * .35))
						var v3 := f.vert(mid - s * L * .30 - Vector3(0, L * .12, 0), g)
						f.sway = .05
						var v4 := f.vert(tip, g.lerp(sn, .35))
						f.tri(v0, v1, v2)
						f.tri(v0, v2, v3)
						f.tri(v2, v1, v4)
						f.tri(v2, v4, v3)
				var m := ArrayMesh.new()
				t.commit(m, mat("bark"))
				f.commit(m, mat("leaf"))
				out.append(m)
				for i in 3:
					var q := i / 3.0
					l.loft([{p = Vector3(0, h * (.12 + .27 * i), 0), r = Vector3.RIGHT, u = Vector3.BACK, x = h * .25 * (1 - q * .75), y = h * .25 * (1 - q * .75), c = Color(.22, .36, .34)}, {p = Vector3(0, h * (.5 + .25 * i), 0), r = Vector3.RIGHT, u = Vector3.BACK, x = .05, y = .05, c = Color(.88, .93, .98)}], 6, false)
				far.append(one(l, "leaf"))
		"snowrock", "mossrock", "sandrock", "boulder", "smallrock":
			var col: Color = {snowrock = Color(.50, .55, .64), mossrock = Color(.42, .44, .38), sandrock = Color(.80, .56, .38), boulder = Color(.60, .60, .62), smallrock = Color(.55, .54, .55)}[key]
			var mt: String = {snowrock = "snowrock", mossrock = "mossrock", sandrock = "stone", boulder = "rock", smallrock = "rock"}[key]
			for k in 4:
				var b := MB.new()
				var s := 1.0
				b.ball(Vector3(0, .55 * s, 0), Vector3(1.1, r.randf_range(.7, 1.1), 1.0) * s, col, 11, 8, .28, r.randi())
				if key != "boulder" and key != "smallrock":
					b.ball(Vector3(.8, .25, .5), Vector3(.6, .5, .55), col.darkened(.08), 8, 6, .3, r.randi())
				out.append(one(b, mt))
		"icespire":
			for k in 3:
				var b := MB.new()
				for i in 6:
					var a := r.randf() * TAU
					var o := Vector3(cos(a), 0, sin(a)) * r.randf_range(0, 1.3)
					var h := r.randf_range(2, 6.5) * (1.3 if i == 0 else .7)
					b.tube([o, o * 1.25 + Vector3(0, h * .7, 0), o * 1.5 + Vector3(0, h, 0)], [h * .13, h * .10, .01], Color(.35, .66, .88, .93), 5, Color(.85, .96, 1, .85))
				out.append(one(b, "ice"))
		"cabin":
			for k in 2:
				var w := MB.new()
				var g := MB.new()
				w.box(Vector3(0, -.6, 0), Vector3(6, 3.6, 5), Color(.62, .44, .30))
				for i in 2:
					w.box(Vector3(0, .2 + i * 1.3, 2.52), Vector3(6.3, .22, .2), Color(.42, .28, .19))
				for sd in [-1, 1]:
					g.quad(Vector3(-3.7 * sd, 2.7, 3.3), Vector3(-3.7 * sd, 2.7, -3.3), Vector3(0, 5.2, -3.3), Vector3(0, 5.2, 3.3), Color(.92, .95, 1)) if sd > 0 else g.quad(Vector3(3.7, 2.7, -3.3), Vector3(3.7, 2.7, 3.3), Vector3(0, 5.2, 3.3), Vector3(0, 5.2, -3.3), Color(.92, .95, 1))
				w.quad(Vector3(-3, 3, 2.5), Vector3(3, 3, 2.5), Vector3(0, 5, 2.5), Vector3(0, 5, 2.5), Color(.55, .38, .26), 4, 2)
				w.box(Vector3(1.7, 3.6, -.8), Vector3(.8, 2.4, .8), Color(.5, .5, .52))
				for x in [-1.8, 1.8]:
					g.box(Vector3(x, .9, 2.51), Vector3(1.0, 1.1, .1), Color(1, .72, .35, .2))
				var m := ArrayMesh.new()
				w.commit(m, mat("wood"))
				g.commit(m, mat("glow"))
				out.append(m)
		"icearch", "rootarch", "basaltarch", "ringarch", "ribs":
			for k in 2:
				var b := MB.new()
				var g := MB.new()
				var n := 14
				var pts := []
				var ra := []
				var W := 15.0
				var H := r.randf_range(12, 17)
				for i in n + 1:
					var a := PI * i / n
					pts.append(Vector3(cos(a) * W, sin(a) * H - 1.5, sin(a * 3 + k) * 1.4))
					ra.append(1.5 + 1.6 * absf(cos(a)) + r.randf() * .5)
				match key:
					"icearch":
						b.tube(pts, ra, Color(.50, .74, .92, .95), 9, Color(.78, .92, 1, .92))
						for i in range(3, n - 2):
							var p: Vector3 = pts[i]
							b.tube([p, p - Vector3(0, r.randf_range(2, 4.4), 0)], [.42, .01], Color(.75, .93, 1, .8), 5)
						out.append(one(b, "ice"))
					"rootarch":
						b.tube(pts, ra, Color(.45, .34, .22), 9)
						for j in 3:
							var q := []
							var rr := []
							for i in n + 1:
								var a := PI * i / n
								q.append(pts[i] + Vector3(cos(i * .8 + j * 2.1), sin(i * .8 + j * 2.1), sin(i * .5 + j)) * (ra[i] + .3))
								rr.append(.4)
							b.tube(q, rr, Color(.38, .30, .19), 5)
						for i in range(2, n - 1):
							g.sway = .06
							g.leaves(pts[i] + Vector3(0, 1.2, 0), Vector3(2.4, 1.3, 2.4), 34, .75, Color(.16, .32, .08), Color(.45, .62, .18), r)
							g.sway = .1
							g.leaves(pts[i] - Vector3(0, 2.4, 0), Vector3(.35, 1.7, .35), 10, .42, Color(.16, .32, .08), Color(.4, .55, .2), r)
						var m := ArrayMesh.new()
						b.commit(m, mat("bark"))
						g.commit(m, mat("leaf"))
						out.append(m)
					"basaltarch":
						for i in n + 1:
							var p: Vector3 = pts[i]
							var s: float = ra[i]
							b.box(Vector3(p.x, p.y - s, p.z), Vector3(s * 1.9, s * 2.3, 5), Color(.24, .21, .22), Basis(Vector3.BACK, r.randf_range(-.3, .3)))
						b.box(Vector3(W, -3, 0), Vector3(6, H * .55, 7), Color(.22, .19, .20))
						b.box(Vector3(-W, -3, 0), Vector3(6, H * .55, 7), Color(.22, .19, .20))
						for i in range(1, n):
							g.ball(pts[i] + Vector3(0, -ra[i] * .9, 1.6), Vector3(.9, .25, .5), Color(1, .4, .08, .1), 6, 4, .3, i)
						var m := ArrayMesh.new()
						b.commit(m, mat("rock"))
						g.commit(m, mat("glow"))
						out.append(m)
					"ringarch":
						var q := []
						var rr := []
						var q2 := []
						var r2 := []
						for i in 29:
							var a := TAU * i / 28
							q.append(Vector3(cos(a) * 14, sin(a) * 14 + 7, 0))
							rr.append(1.0 + .25 * sin(a * 9))
							q2.append(Vector3(cos(a) * 12.9, sin(a) * 12.9 + 7, 0))
							r2.append(.16)
						b.tube(q, rr, Color(.24, .20, .36), 7, null, false)
						g.tube(q2, r2, Color(.3, 1, .85, .05), 5, null, false)
						var m := ArrayMesh.new()
						b.commit(m, mat("rock"))
						g.commit(m, mat("glow"))
						out.append(m)
					"ribs":
						for z in 5:
							var sc := 1.0 - absf(z - 2) * .13
							for sd in [-1, 1]:
								var q := []
								var rr := []
								for i in 9:
									var a := PI * .54 * i / 8
									q.append(Vector3(sd * cos(a) * 13 * sc, sin(a) * 14 * sc - 1.5, z * 5 - 10 + sin(a) * 1.5))
									rr.append(lerpf(.85, .28, i / 8.0))
								b.tube(q, rr, Color(.90, .84, .70), 7, Color(.96, .92, .82))
						for z in 9:
							b.ball(Vector3(0, 13.4 - absf(z - 4) * .45, z * 2.6 - 10.5), Vector3(1.2, 1.0, 1.0), Color(.93, .88, .76), 8, 6, .2, z)
							b.box(Vector3(0, 14 - absf(z - 4) * .45, z * 2.6 - 10.5), Vector3(.3, 1.7, .8), Color(.93, .88, .76))
						out.append(one(b, "concrete"))
		"bldg", "tower":
			City.make(key, r)
			return
		"signal":
			var b := MB.new()
			var dk := Color(.07, .08, .08)
			b.tube([Vector3.ZERO, Vector3(0, .35, 0)], [.22, .2], dk, 10)
			b.tube([Vector3(0, .3, 0), Vector3(0, 6.2, 0), Vector3(-.4, 6.6, 0), Vector3(-4.6, 6.8, 0)], [.11, .09, .08, .06], dk, 8)
			for o: Vector3 in [Vector3(-4.3, 5.75, 0), Vector3(-2.2, 5.7, 0), Vector3(-.3, 2.6, .1)]:
				b.box(o + Vector3(0, -.05, 0), Vector3(.42, 1.15, .3), Color(.10, .11, .09))
				for i in 3:
					var lc: Color = [Color(.1, 1, .45, .1), Color(.25, .17, .02), Color(.25, .02, .02)][i]
					b.ball(o + Vector3(0, .13 + i * .35, .15), Vector3(.13, .13, .05), lc, 10, 6)
					b.box(o + Vector3(0, .27 + i * .35, .24), Vector3(.3, .03, .2), Color(.05, .05, .05))
			out.append(one(b, "metal"))
		"bench":
			var b := MB.new()
			for i in 4:
				b.box(Vector3(0, .45, -.2 + i * .13), Vector3(1.9, .04, .1), Color(.34, .22, .13))
			for i in 3:
				b.box(Vector3(0, .62 + i * .14, -.27 - i * .03), Vector3(1.9, .1, .035), Color(.34, .22, .13))
			for x in [-.8, .8]:
				b.box(Vector3(x, 0, .15), Vector3(.06, .45, .06), Color(.1, .1, .11))
				b.box(Vector3(x, 0, -.24), Vector3(.06, 1.0, .06), Color(.1, .1, .11))
				b.box(Vector3(x, .42, -.05), Vector3(.05, .04, .5), Color(.1, .1, .11))
			out.append(one(b, "wood"))
		"lamp":
			var b := MB.new()
			var dk := Color(.09, .095, .10)
			b.tube([Vector3.ZERO, Vector3(0, .9, 0), Vector3(0, .95, 0)], [.17, .15, .10], dk, 12)
			b.tube([Vector3(0, .9, 0), Vector3(0, 6.6, 0), Vector3(-.35, 7.3, 0), Vector3(-1.1, 7.6, 0), Vector3(-2.3, 7.7, 0)], [.095, .07, .06, .05, .045], dk, 8)
			b.box(Vector3(-2.6, 7.62, 0), Vector3(.95, .10, .34), dk)
			b.box(Vector3(-2.62, 7.59, 0), Vector3(.72, .04, .24), Color(1, .80, .52, 0))
			b.box(Vector3(0, 1.1, .10), Vector3(.12, .3, .03), Color(.3, .3, .32))
			out.append(one(b, "metal"))
		"billboard":
			for k in 3:
				var b := MB.new()
				var nc: Color = [Color(.1, .8, 1, .3), Color(1, .25, .55, .3), Color(.6, .95, .3, .3)][k]
				b.box(Vector3(-2.4, 0, 0), Vector3(.4, 7, .4), Color(.2, .2, .24))
				b.box(Vector3(2.4, 0, 0), Vector3(.4, 7, .4), Color(.2, .2, .24))
				b.box(Vector3(0, 6, 0), Vector3(8.4, 5.2, .5), Color(.07, .07, .1))
				for i in 7:
					b.box(Vector3(-3.4 + i * 1.12, 6.5, .26), Vector3(.75, 1.0 + 3.0 * absf(sin(i * 1.3 + k * 2)), .1), nc.lerp(Color(1, 1, 1, .4), .2 * (i % 3)))
				out.append(one(b, "glow"))
		"skybridge":
			for k in 2:
				var b := MB.new()
				var g := MB.new()
				b.box(Vector3(0, 11, 0), Vector3(40, 5 + k * 2, 7), Color(.45, .47, .54, .95), Basis.IDENTITY, Color(.4, .4, .44, .1))
				b.box(Vector3(-15.5, -2, 0), Vector3(3, 13, 5), Color(.4, .4, .44, .1))
				b.box(Vector3(15.5, -2, 0), Vector3(3, 13, 5), Color(.4, .4, .44, .1))
				g.box(Vector3(0, 10.6, 0), Vector3(40, .35, 7.2), [Color(.2, .9, 1, .0), Color(1, .3, .6, .0)][k])
				var m := ArrayMesh.new()
				b.commit(m, mat("facade"))
				g.commit(m, mat("glow"))
				out.append(m)
		"crane":
			var b := MB.new()
			var Y := Color(.95, .68, .12)
			for sd in [Vector3(-.8, 0, -.8), Vector3(.8, 0, -.8), Vector3(.8, 0, .8), Vector3(-.8, 0, .8)]:
				b.box(sd, Vector3(.22, 44, .22), Y)
			for i in 22:
				b.tube([Vector3(-.8, i * 2, .8), Vector3(.8, i * 2 + 2, .8)], [.09, .09], Y, 4)
				b.tube([Vector3(.8, i * 2, -.8), Vector3(.8, i * 2 + 2, .8)], [.09, .09], Y, 4)
			b.box(Vector3(-9, 44, 0), Vector3(42, .9, .9), Y)
			b.box(Vector3(9, 42.4, 0), Vector3(4, 2.4, 2), Color(.4, .4, .42))
			b.box(Vector3(1.4, 42.5, 1), Vector3(1.6, 2, 1.6), Color(.6, .8, .9))
			b.tube([Vector3(-22, 44, 0), Vector3(-22, 26, 0)], [.05, .05], Color(.1, .1, .1), 4)
			b.box(Vector3(-22, 24, 0), Vector3(3, 2, 2), Color(.55, .3, .2))
			out.append(one(b, "metal"))
		"bigtree":
			for k in 3:
				var t := MB.new()
				var f := MB.new()
				var h := r.randf_range(17, 26)
				var bend := Vector3(r.randf_range(-2, 2), 0, r.randf_range(-2, 2))
				var top := bend + Vector3(0, h * .62, 0)
				t.tube([Vector3(0, -1, 0), Vector3(0, 1.4, 0), bend * .4 + Vector3(0, h * .3, 0), top, top + Vector3(0, h * .25, 0)], [2.0, 1.25, .95, .7, .2], Color(.42, .31, .21), 9)
				for i in 6:
					var a := TAU * i / 6 + r.randf()
					var d := Vector3(cos(a), 0, sin(a))
					t.tube([Vector3(0, 2.2, 0) + d * .7, d * 2.2 + Vector3(0, .7, 0), d * 4 + Vector3(0, -.6, 0)], [.55, .42, .15], Color(.38, .28, .18), 5)
				for i in 6:
					var a := TAU * i / 6 + r.randf() * .6
					var d := Vector3(cos(a), 0, sin(a))
					var st := bend * .7 + Vector3(0, h * r.randf_range(.42, .66), 0)
					var e := st + d * h * r.randf_range(.2, .3) + Vector3(0, h * r.randf_range(.1, .2), 0)
					t.tube([st, st.lerp(e, .5) + Vector3(0, .8, 0), e], [.42, .28, .1], Color(.40, .30, .2), 5)
					f.sway = .06
					f.leaves(e, Vector3(3.6, 2.3, 3.6), 62, 1.15, Color(.10, .24, .06), Color(.44, .62, .16), r)
				f.leaves(top + Vector3(0, h * .22, 0), Vector3(4.8, 3, 4.8), 90, 1.25, Color(.12, .27, .07), Color(.5, .68, .2), r)
				f.sway = .16
				for i in 4:
					f.leaves(top + Vector3(r.randf_range(-4, 4), -2.5, r.randf_range(-4, 4)), Vector3(.25, 3, .25), 12, .45, Color(.14, .28, .08), Color(.35, .5, .15), r)
				var m := ArrayMesh.new()
				t.commit(m, mat("bark"))
				f.commit(m, mat("leaf"))
				out.append(m)
				var l := MB.new()
				l.tube([Vector3(0, -1, 0), top], [1.3, .7], Color(.36, .27, .19), 5)
				l.ball(top + Vector3(0, h * .14, 0), Vector3(h * .32, h * .2, h * .32), Color(.40, .56, .16), 9, 6, .35, k, Basis.IDENTITY, Color(.09, .2, .05))
				far.append(one(l, "leaf"))
		"fern":
			for k in 3:
				var f := MB.new()
				var c0 := Color(.16, .34, .09)
				for i in 9:
					var a := TAU * i / 9 + r.randf() * .5
					var d := Vector3(cos(a), 0, sin(a))
					var s := Vector3(-d.z, 0, d.x)
					var L := r.randf_range(.9, 1.7)
					f.sway = 0
					var a0 := f.vert(Vector3(0, .05, 0), c0)
					f.sway = .06
					var a1 := f.vert(d * L * .5 + s * .2 + Vector3(0, L * .6, 0), c0.lightened(.12))
					var a2 := f.vert(d * L * .5 - s * .2 + Vector3(0, L * .6, 0), c0.lightened(.12))
					f.sway = .1
					var a3 := f.vert(d * L * 1.1 + Vector3(0, L * .35, 0), Color(.42, .60, .2))
					f.tri(a0, a1, a2)
					f.tri(a1, a3, a2)
				out.append(one(f, "leaf"))
		"ruin":
			for k in 4:
				var b := MB.new()
				var C := Color(.62, .62, .52)
				if k == 0:
					for i in 3:
						b.loft([{p = Vector3(i * 3.4 - 3.4, -1, 0), r = Vector3.RIGHT, u = Vector3.BACK, x = .8, y = .8, c = C}, {p = Vector3(i * 3.4 - 3.4, [7., 4.2, 7.][i], 0), r = Vector3.RIGHT, u = Vector3.BACK, x = .65, y = .65, c = C}], 10)
					b.box(Vector3(0, 7, 0), Vector3(3, 1, 1.8), C, Basis(Vector3.BACK, .12))
				elif k == 1:
					b.box(Vector3(-2.6, -1, 0), Vector3(1.8, 8, 2), C)
					b.box(Vector3(2.6, -1, 0), Vector3(1.8, 8, 2), C)
					b.box(Vector3(0, 7, 0), Vector3(8.4, 1.4, 2.4), C.lightened(.05))
					b.box(Vector3(0, 8.4, 0), Vector3(5, .9, 2), C)
				elif k == 2:
					for i in 4:
						b.box(Vector3(0, i * 1.6 - 1, 0), Vector3(9 - i * 2, 1.6, 9 - i * 2), C.darkened(i * .04))
				# carved guardian head
				else:
					b.box(Vector3(0, -1, 0), Vector3(4.6, 2, 4), C.darkened(.1))
					b.box(Vector3(0, 1, 0), Vector3(3.6, 5.6, 3.2), C, Basis.IDENTITY, null, .85)
					b.box(Vector3(0, 4.6, 1.4), Vector3(3.8, .7, .9), C.darkened(.1))
					b.box(Vector3(0, 2.9, 1.7), Vector3(.8, 2, .9), C)
					b.box(Vector3(0, 1.9, 1.55), Vector3(2, .4, .5), C.darkened(.3))
				out.append(one(b, "mossrock"))
		"mushroom":
			for k in 3:
				var b := MB.new()
				for i in 4:
					var o := Vector3(r.randf_range(-1.2, 1.2), 0, r.randf_range(-1.2, 1.2))
					var h := r.randf_range(.6, 2.2)
					b.tube([o, o + Vector3(.1, h, 0)], [.16 * h, .1 * h], Color(.85, .80, .68), 6)
					b.loft([{p = o + Vector3(.1, h - .1, 0), r = Vector3.RIGHT, u = Vector3.BACK, x = h * .55, y = h * .55, c = Color(1, .62, .25, .55)}, {p = o + Vector3(.1, h + h * .2, 0), r = Vector3.RIGHT, u = Vector3.BACK, x = h * .4, y = h * .4, c = Color(.80, .28, .16)}, {p = o + Vector3(.1, h + h * .33, 0), r = Vector3.RIGHT, u = Vector3.BACK, x = .05, y = .05, c = Color(.72, .22, .12)}], 9)
				out.append(one(b, "glow"))
		"waterfall", "lavafall":
			for k in 2:
				var b := MB.new()
				var g := MB.new()
				var L := key == "lavafall"
				for i in 7:
					b.ball(Vector3(-9 + i * 3, r.randf_range(6, 11), -4), Vector3(3.4, 13 + r.randf() * 5, 4), Color(.22, .19, .2) if L else Color(.42, .44, .38), 9, 8, .3, r.randi())
				for i in 7:
					var x := -3 + i * .85
					var o := -.2 + .5 * sin(i * 1.7)
					g.quad(Vector3(x, -1, 1.6 + o), Vector3(x + .9, -1, 1.6 - o * .4), Vector3(x + .9, 20, -.3), Vector3(x, 20, -.3), Color(1, .45 + .1 * (i % 3), .08, 0) if L else Color(.82, .93, .97, .82))
				var m := ArrayMesh.new()
				b.commit(m, mat("rock" if L else "mossrock"))
				g.commit(m, mat("glow"))
				out.append(m)
		"mesa":
			for k in 3:
				var b := MB.new()
				var H := r.randf_range(24, 46)
				var y := -2.0
				var w := r.randf_range(13, 22)
				var rings := []
				for i in 9:
					var q := i / 8.0
					w *= .97 if i % 2 else (.86 if i == 4 else 1.02)
					rings.append({p = Vector3(0, y + H * q, 0), r = Vector3.RIGHT, u = Vector3.BACK, x = w, y = w * .8, c = Color(.80, .50, .32).lerp(Color(.93, .68, .46), .5 + .5 * sin(i * 2.2))})
				b.loft(rings, 13, true, .25, 8)
				for i in b.v.size():
					var p := b.v[i]
					var kx := 1 + .16 * sin(atan2(p.z, p.x) * 5 + k) + .07 * sin(atan2(p.z, p.x) * 11 + p.y * .2)
					b.v[i] = Vector3(p.x * kx, p.y, p.z * kx)
				out.append(one(b, "stone"))
		"cactus":
			for k in 3:
				var b := MB.new()
				var C := Color(.28, .44, .22)
				var h := r.randf_range(3, 5.5)
				b.tube([Vector3.ZERO, Vector3(0, h * .6, 0), Vector3(0, h * .95, 0), Vector3(0, h, 0)], [.42, .45, .34, .05], C, 9)
				for sd in [-1, 1]:
					var y := h * r.randf_range(.3, .55)
					b.tube([Vector3(0, y, 0), Vector3(sd * .95, y + .1, 0), Vector3(sd * 1.15, y + .6, 0), Vector3(sd * 1.15, y + 1.6, 0), Vector3(sd * 1.15, y + 1.8, 0)], [.26, .27, .27, .23, .04], C.lightened(.05), 7)
				out.append(one(b, "leaf" if false else "bark"))
		"obelisk":
			for k in 3:
				var b := MB.new()
				var g := MB.new()
				var C := Color(.90, .70, .48)
				if k == 0:
					b.box(Vector3(0, -1, 0), Vector3(4.6, 2, 4.6), C)
					b.box(Vector3(0, 1, 0), Vector3(3, 17, 3), C, Basis.IDENTITY, null, .62)
					b.box(Vector3(0, 18, 0), Vector3(1.86, 2, 1.86), Color(.98, .82, .4), Basis.IDENTITY, null, .02)
					for i in 5:
						g.box(Vector3(0, 4 + i * 2.4, 1.42 - i * .09), Vector3(.8, .9, .1), Color(1, .72, .25, .2))
				elif k == 1:
					for i in 6:
						b.box(Vector3(0, i * 2.6 - 1, 0), Vector3(24 - i * 4, 2.6, 24 - i * 4), C.darkened(.03 * i))
						b.box(Vector3(0, 14.6, 0), Vector3(3, 3, 3), C)
						g.box(Vector3(0, 0, 12.05), Vector3(2.4, 3.4, .1), Color(1, .6, .2, .3))
				else:
					for sd in [-1, 1]:
						b.box(Vector3(sd * 5, -1, 0), Vector3(6, 13, 4), C, Basis.IDENTITY, null, .82)
						b.box(Vector3(0, 6.5, 0), Vector3(6, 2.4, 2.6), C)
						b.ball(Vector3(0, 10.6, 0), Vector3(1.6, 1.6, .5), Color(.98, .8, .35), 14, 8)
				var m := ArrayMesh.new()
				b.commit(m, mat("stone"))
				g.commit(m, mat("glow"))
				out.append(m)
		"hut":
			for k in 3:
				var b := MB.new()
				var C := Color(.88, .70, .50)
				var w := r.randf_range(4, 6)
				b.box(Vector3(0, -1, 0), Vector3(w, 4.6, 5), C, Basis.IDENTITY, null, .94)
				b.box(Vector3(0, 3.6, 0), Vector3(w + .3, .5, 5.2), C.darkened(.1))
				b.box(Vector3(0, -.5, 2.5), Vector3(1.2, 2.7, .2), Color(.25, .16, .11))
				b.box(Vector3(1.5, 1.6, 2.5), Vector3(.7, .7, .2), Color(.2, .14, .1))
				for i in 4:
					b.tube([Vector3(-w * .4 + i * w * .26, 3.1, 1.8), Vector3(-w * .4 + i * w * .26, 3.1, 3.2)], [.09, .09], Color(.4, .27, .18), 5)
				if k == 1:
					b.ball(Vector3(0, 3.8, 0), Vector3(2, 1.8, 2), C.lightened(.1), 12, 8)
				if k == 2:
					b.box(Vector3(-1, 4, -.6), Vector3(w * .55, 3, 3), C.darkened(.04), Basis.IDENTITY, null, .95)
				out.append(one(b, "stone"))
		"deadtree":
			for k in 3:
				var b := MB.new()
				var C := Color(.35, .27, .22)
				var h := r.randf_range(4, 8)
				b.tube([Vector3(0, -.5, 0), Vector3(.3, h * .4, 0), Vector3(-.2, h * .75, .2), Vector3(.1, h, 0)], [.45, .3, .2, .03], C, 7)
				for i in 6:
					var a := r.randf() * TAU
					var y := h * r.randf_range(.35, .8)
					var d := Vector3(cos(a), .5, sin(a))
					b.tube([Vector3(0, y, 0), Vector3(0, y, 0) + d * h * .17, Vector3(0, y + .5, 0) + d * h * .32], [.14, .08, .015], C, 5)
				out.append(one(b, "bark"))
		"palm":
			for k in 3:
				var t := MB.new()
				var f := MB.new()
				var h := r.randf_range(6, 10)
				var bx := r.randf_range(-2.5, 2.5)
				var top := Vector3(bx, h, 0)
				t.tube([Vector3(0, -1, 0), Vector3(bx * .15, h * .35, 0), Vector3(bx * .5, h * .72, 0), top], [.38, .28, .24, .2], Color(.55, .43, .30), 7)
				for i in 11:
					var a := TAU * i / 11 + r.randf() * .3
					var d := Vector3(cos(a), 0, sin(a))
					var s := Vector3(-d.z, 0, d.x)
					var L := r.randf_range(3.0, 4.2)
					var pl := -1
					var pr := -1
					var pc := -1
					for q in 6:
						var u := q / 5.0
						f.sway = .16 * u
						var p := top + d * L * u + Vector3(0, .9 * sin(u * 2.2) - 1.9 * u * u, 0)
						var w := .62 * sin(PI * minf(.97, u * .85 + .1))
						var c0 := Color(.20, .42, .12).lerp(Color(.52, .68, .22), u)
						var c1 := f.vert(p, c0.lightened(.1))
						var l := f.vert(p + s * w - Vector3(0, w * .5, 0), c0)
						var rr := f.vert(p - s * w - Vector3(0, w * .5, 0), c0)
						if q > 0:
							f.tri(pc, l, c1)
							f.tri(pc, pl, l)
							f.tri(pc, c1, rr)
							f.tri(pc, rr, pr)
						pl = l
						pr = rr
						pc = c1
				for i in 4:
					t.ball(top + Vector3(cos(i * 1.6) * .35, -.3, sin(i * 1.6) * .35), Vector3.ONE * .24, Color(.35, .22, .12), 6, 5)
				var m := ArrayMesh.new()
				t.commit(m, mat("bark"))
				f.commit(m, mat("leaf"))
				out.append(m)
		"seastack":
			for k in 3:
				var b := MB.new()
				var h := r.randf_range(9, 24)
				b.ball(Vector3(0, h * .3, 0), Vector3(h * .28, h * .75, h * .26), Color(.52, .52, .50), 11, 10, .3, r.randi())
				b.ball(Vector3(h * .25, 0, 2), Vector3(h * .2, h * .3, h * .2), Color(.46, .47, .46), 9, 7, .3, r.randi())
				out.append(one(b, "mossrock"))
		"lighthouse":
			var b := MB.new()
			var g := MB.new()
			b.ball(Vector3(0, -2, 0), Vector3(9, 5, 9), Color(.5, .5, .48), 12, 7, .25, 3)
			for i in 6:
				var q := i / 6.0
				b.loft([{p = Vector3(0, 2 + i * 3.4, 0), r = Vector3.RIGHT, u = Vector3.BACK, x = 2.6 - q * 1.1, y = 2.6 - q * 1.1, c = Color(.92, .92, .9) if i % 2 else Color(.82, .2, .16)}, {p = Vector3(0, 5.4 + i * 3.4, 0), r = Vector3.RIGHT, u = Vector3.BACK, x = 2.4 - q * 1.1, y = 2.4 - q * 1.1, c = Color(.92, .92, .9) if i % 2 else Color(.82, .2, .16)}], 14, false)
			b.box(Vector3(0, 22.2, 0), Vector3(3.6, .4, 3.6), Color(.2, .2, .22))
			g.ball(Vector3(0, 23.6, 0), Vector3(1, 1.1, 1), Color(1, .92, .6, 0), 10, 6)
			b.loft([{p = Vector3(0, 24.8, 0), r = Vector3.RIGHT, u = Vector3.BACK, x = 1.8, y = 1.8, c = Color(.7, .15, .12)}, {p = Vector3(0, 26.6, 0), r = Vector3.RIGHT, u = Vector3.BACK, x = .05, y = .05, c = Color(.7, .15, .12)}], 12)
			var m := ArrayMesh.new()
			b.commit(m, mat("concrete"))
			g.commit(m, mat("glow"))
			out.append(m)
		"pylonarch":
			var b := MB.new()
			var C := Color(.82, .36, .22)
			for sd in [-1, 1]:
				b.box(Vector3(sd * 11, -16, 0), Vector3(2.2, 46, 2.6), C, Basis(Vector3.BACK, sd * .06))
				for i in 2:
					b.tube([Vector3(sd * 9.5, 29, 0), Vector3(sd * 9.7, 10, [-26., 26.][i]), Vector3(sd * 9.7, 1, [-46., 46.][i])], [.2, .16, .16], Color(.3, .3, .34), 5)
			b.box(Vector3(0, 26, 0), Vector3(21, 1.8, 2), C)
			b.box(Vector3(0, 14, 0), Vector3(22, 1.5, 1.8), C)
			out.append(one(b, "concrete"))
		"boat":
			for k in 2:
				var b := MB.new()
				var C: Color = [Color(.75, .22, .18), Color(.16, .35, .62)][k]
				var rg := []
				for i in 7:
					var q := i / 6.0
					rg.append({p = Vector3(0, .5 + .7 * q * q, 5 - q * 10), r = Vector3.RIGHT, u = Vector3.UP, x = 1.9 * sqrt(maxf(.01, 1 - pow(q, 3))), y = .5, yb = 1.4 * (1 - q * q * .7), c = C})
				b.loft(rg, 12)
				b.box(Vector3(0, 1, 1.5), Vector3(2.4, 2, 3), Color(.93, .93, .9))
				b.box(Vector3(0, 2.0, 1.5), Vector3(2.5, .6, 3.1), Color(.1, .2, .3))
				b.tube([Vector3(0, 1, -1), Vector3(0, 7, -1)], [.1, .05], Color(.8, .8, .8), 5)
				out.append(one(b, "metal"))
		"coral":
			for k in 3:
				var b := MB.new()
				var C: Color = [Color(1, .42, .40, .8), Color(.95, .62, .25, .8), Color(.75, .35, .85, .75)][k]
				for i in 9:
					var a := r.randf() * TAU
					var d := Vector3(cos(a) * .5, 1, sin(a) * .5)
					var L := r.randf_range(1.4, 3.4)
					b.tube([Vector3(0, -3, 0), Vector3(0, -3, 0) + d * L, Vector3(0, -2.4, 0) + d * L * 1.6], [.32, .24, .1], C, 6)
				out.append(one(b, "glow"))
		"glowtree":
			for k in 3:
				var b := MB.new()
				var g := MB.new()
				var h := r.randf_range(6, 14)
				var nc: Color = [Color(.15, .95, .85, .25), Color(.95, .30, .85, .25), Color(.45, .55, 1, .25)][k]
				var top := Vector3(r.randf_range(-2, 2), h, r.randf_range(-1, 1))
				b.tube([Vector3(0, -1, 0), Vector3(top.x * -.5, h * .4, 0), top], [.9, .42, .3], Color(.30, .20, .46), 8)
				var R := h * .42
				g.loft([{p = top + Vector3(0, -R * .30, 0), r = Vector3.RIGHT, u = Vector3.BACK, x = R, y = R, c = nc}, {p = top + Vector3(0, R * .05, 0), r = Vector3.RIGHT, u = Vector3.BACK, x = R * .86, y = R * .86, c = Color(nc.darkened(.45), .75)}, {p = top + Vector3(0, R * .32, 0), r = Vector3.RIGHT, u = Vector3.BACK, x = R * .45, y = R * .45, c = Color(nc.darkened(.35), .8)}, {p = top + Vector3(0, R * .42, 0), r = Vector3.RIGHT, u = Vector3.BACK, x = .05, y = .05, c = nc}], 14)
				for i in 12:
					var a := TAU * i / 12
					var o := top + Vector3(cos(a) * R * .8, -R * .3, sin(a) * R * .8)
					var L := r.randf_range(1.2, 3.5)
					g.tube([o, o - Vector3(0, L, 0)], [.05, .03], Color(nc, .3), 4)
					g.ball(o - Vector3(0, L, 0), Vector3.ONE * .16, Color(nc, 0), 6, 4)
				var m := ArrayMesh.new()
				b.commit(m, mat("bark"))
				g.commit(m, mat("glow"))
				out.append(m)
		"crystal", "obsidian":
			for k in 3:
				var b := MB.new()
				var C: Color = Color(.06, .05, .08) if key == "obsidian" else [Color(.25, .75, 1, .45), Color(.85, .35, 1, .45), Color(.3, 1, .7, .45)][k]
				for i in 7:
					var a := r.randf() * TAU
					var t := r.randf_range(.1, .6)
					var d := Vector3(cos(a) * t, 1, sin(a) * t).normalized()
					var L := r.randf_range(1.5, 5.5)
					b.tube([-d * .5, d * L * .75, d * L], [L * .11, L * .13, .01], C, 6, C.lightened(.3) if key == "crystal" else Color(.3, .12, .1, .8))
				out.append(one(b, "xcrystal" if key == "crystal" else "obsid"))
		"island":
			for k in 3:
				var b := MB.new()
				var g := MB.new()
				var R := r.randf_range(7, 13)
				var rg := []
				for i in 6:
					var q := i / 5.0
					rg.append({p = Vector3(0, -R * 1.5 * (1 - q), 0), r = Vector3.RIGHT, u = Vector3.BACK, x = maxf(.2, R * pow(q, .6)), y = maxf(.2, R * pow(q, .6) * .8), c = Color(.28, .20, .46).lerp(Color(.40, .28, .60), q)})
				b.loft(rg, 13, true, .2, 6)
				for i in b.v.size():
					var p := b.v[i]
					var kx := 1 + .2 * sin(atan2(p.z, p.x) * 4 + p.y * .4 + k)
					b.v[i] = Vector3(p.x * kx, p.y + .5 * sin(p.x), p.z * kx)
				for i in 5:
					var o := Vector3(r.randf_range(-R, R) * .5, 0, r.randf_range(-R, R) * .4)
					var h := r.randf_range(2, 5)
					g.tube([o, o + Vector3(0, h, 0)], [.2, .12], Color(.4, .3, .6), 5)
					g.ball(o + Vector3(0, h, 0), Vector3(1.4, .6, 1.4), Color(.2, 1, .85, .35), 8, 5)
				var m := ArrayMesh.new()
				b.commit(m, mat("rock"))
				g.commit(m, mat("glow"))
				out.append(m)
		"tentacle":
			for k in 3:
				var b := MB.new()
				var g := MB.new()
				for i in 3:
					var a := r.randf() * TAU
					var d := Vector3(cos(a), 0, sin(a))
					var pts := []
					var ra := []
					var H := r.randf_range(4, 8)
					for q in 9:
						var u := q / 8.0
						pts.append(d * (u * 1.6 + sin(u * 5.5) * 1.3 * u) + Vector3(0, H * sin(u * 1.9) - .5, 0))
						ra.append(.45 * (1 - u) + .05)
						g.ball(pts[q] + Vector3(0, ra[q], 0), Vector3.ONE * (.05 + .13 * (1 - u)), Color(.4, 1, .8, 0), 5, 4)
					b.tube(pts, ra, Color(.45, .18, .55), 7, Color(.85, .35, .75))
				var m := ArrayMesh.new()
				b.commit(m, mat("bark"))
				g.commit(m, mat("glow"))
				out.append(m)
		"basalt":
			# hexagonal columns: joint lines, weathered edges, broken tilted tops
			for k in 3:
				var b := MB.new()
				for i in 30:
					var qx := i % 6 - 2.5
					var qz := i / 6 - 2.
					var o := Vector3((qx + (.5 if (i / 6) % 2 else 0.)) * 1.45, 0, qz * 1.26)
					var d := Vector2(o.x, o.z).length()
					if d > 4.6 or r.randf() < .08:
						continue
					var h := maxf(.8, (r.randf_range(5., 11.) + k) * (1.15 - d * .2))
					var rg := []
					var y := -1.5
					var tilt := Vector3(r.randf_range(-.05, .05), 0, r.randf_range(-.05, .05))
					while y < h:
						var g := r.randf_range(.76, .84)
						var e := minf(h, y + r.randf_range(.9, 1.9))
						for q in [[y, g], [e - .05, g + .01], [e, g - .06]]:
							rg.append({p = o + Vector3(0, q[0], 0) + tilt * q[0], r = Vector3.RIGHT, u = Vector3.BACK, x = q[1], y = q[1], c = Color.WHITE})
						y = e
					b.loft(rg, 6, true, .22, 1.)
				var bm := ArrayMesh.new()
				b.commit(bm, smat("G:dark_rock", {gray = .85, gain = .62}))
				out.append(bm)
		_:
			_make2(key, r, out)
	cache[key] = out
	if not far.is_empty():
		lo[key] = far

static func _make2(key: String, r: RandomNumberGenerator, out: Array) -> void:
	match key:
		"car":
			for k in 5:
				var b := MB.new()
				_car(b, [Color(.62, .63, .65), Color(.05, .055, .065), Color(.80, .80, .78), Color(.07, .12, .22), Color(.86, .56, .05)][k], k)
				out.append(one(b, "paint"))
		"bus":
			for k in 3:
				var b := MB.new()
				_bus(b, [Color(.52, .07, .05), Color(.72, .70, .66), Color(.06, .22, .24)][k])
				out.append(one(b, "paint"))
		"train":
			var b := MB.new()
			for i in 4:
				var z := i * 15.5 - 23
				b.box(Vector3(0, .5, z), Vector3(2.9, 3.1, 15), Color(.82, .84, .88), Basis.IDENTITY, Color(.6, .62, .66))
				b.box(Vector3(0, 1.9, z), Vector3(2.96, 1.0, 14), Color(.05, .07, .1))
				b.box(Vector3(0, 1.25, z), Vector3(2.98, .28, 15), Color(.95, .22, .3, .6))
				for q in 6:
					b.box(Vector3(0, 2.0, z - 5.8 + q * 2.3), Vector3(3.0, .75, 1.5), Color(1, .85, .55, .5))
				b.box(Vector3(0, 0, z), Vector3(2.4, .6, 12), Color(.12, .12, .14))
			out.append(one(b, "metal"))
		# low jumpable
		"barrier":
			for k in 2:
				var b := MB.new()
				b.box(Vector3(0, .1, 0), Vector3(2.8, .75, .35), Color(.95, .93, .9))
				for i in 4:
					b.box(Vector3(-1.05 + i * .7, .12, 0), Vector3(.34, .72, .38), Color(.95, .25, .12))
				for x in [-1.2, 1.2]:
					b.box(Vector3(x, 0, 0), Vector3(.2, .3, 1), Color(.2, .2, .22))
					b.box(Vector3(x, .9, 0), Vector3(.22, .22, .22), Color(1, .6, .1, 0))
				out.append(one(b, "metal"))
		"log":
			for k in 2:
				var b := MB.new()
				b.tube([Vector3(-1.7, .45, .1), Vector3(0, .5, 0), Vector3(1.7, .45, -.1)], [.46, .5, .42], Color(.42, .31, .21), 10)
				b.tube([Vector3(.6, .8, 0), Vector3(.9, 1.3, .2)], [.12, .04], Color(.4, .3, .2), 5)
				out.append(one(b, "bark"))
		# slide under: unit is 4 m wide, beam from 1.25 up
		"gate":
			for k in 3:
				var b := MB.new()
				var g := MB.new()
				var C: Color = [Color(.55, .58, .66), Color(.45, .33, .22), Color(.75, .58, .42)][k]
				for x in [-1.9, 1.9]:
					b.box(Vector3(x, 0, 0), Vector3(.3, 3.4, .5), C)
				b.box(Vector3(0, 1.35, 0), Vector3(4.0, 1.9, .55), C.darkened(.1))
				g.box(Vector3(0, 1.28, 0), Vector3(3.9, .12, .65), Color(1, .45, .1, 0))
				for i in 3:
					g.box(Vector3(-1.1 + i * 1.1, 2.0, .3), Vector3(.5, .5, .06), Color(1, .55, .1, .1), Basis(Vector3.BACK, PI / 4))
				var m := ArrayMesh.new()
				b.commit(m, mat(["concrete", "wood", "stone"][k]))
				g.commit(m, mat("glow"))
				out.append(m)
		"spikes":
			for k in 2:
				var b := MB.new()
				for i in 6:
					var x := -1.2 + i * .48
					var h := r.randf_range(.8, 1.25)
					b.tube([Vector3(x, -.1, r.randf_range(-.3, .3)), Vector3(x + r.randf_range(-.2, .2), h, 0)], [.24, .01], [Color(.5, .8, 1, .7), Color(.7, .35, 1, .6)][k], 5)
				out.append(one(b, "ice"))
		# falling giant tree, lies along +X from pivot, 22 m
		"trunk":
			var b := MB.new()
			var f := MB.new()
			b.tube([Vector3(0, .9, 0), Vector3(10, .95, 0), Vector3(22, .9, 0)], [1.15, .9, .5], Color(.42, .31, .21), 10)
			for i in 5:
				f.sway = .04
				f.leaves(Vector3(19 + i * 1.2, 1.4, r.randf_range(-2, 2)), Vector3(2.4, 2, 2.4), 40, .9, Color(.12, .27, .07), Color(.5, .68, .2), r)
				b.tube([Vector3(0, 1, 0), Vector3(-1.5, 1 + sin(i * 1.3) * 1.6, cos(i * 1.3) * 1.6)], [.4, .06], Color(.36, .26, .17), 5)
			var m := ArrayMesh.new()
			b.commit(m, mat("bark"))
			f.commit(m, mat("leaf"))
			out.append(m)
		"shard":
			var b := MB.new()
			b.tube([Vector3(0, -.48, 0), Vector3(0, .08, 0), Vector3(0, .48, 0)], [.01, .26, .01], Color(.30, .95, 1, .15), 6, Color(.8, 1, 1, .1))
			var m := one(b, "glow")
			out.append(m)
		"core":
			var b := MB.new()
			b.ball(Vector3.ZERO, Vector3.ONE * .42, Color(1, .75, .2, .1), 10, 7)
			var q := []
			for i in 17:
				q.append(Vector3(cos(TAU * i / 16), sin(TAU * i / 16), 0) * .75)
			var rr := []
			rr.resize(17)
			rr.fill(.06)
			b.tube(q, rr, Color(1, .9, .5, 0), 5, null, false)
			out.append(one(b, "glow"))
		"ring":
			var b := MB.new()
			var q := []
			var rr := []
			for i in 25:
				q.append(Vector3(cos(TAU * i / 24), sin(TAU * i / 24), 0) * 2.6)
				rr.append(.14)
			b.tube(q, rr, Color(1, .82, .3, 0), 6, null, false)
			out.append(one(b, "glow"))
		# 5 wide, 9 long, 2.4 high; starts at z=+4.5 rises to z=-4.5
		"ramp":
			for k in 7:
				var b := MB.new()
				var g := MB.new()
				var C: Color = [Color(.80, .90, 1), Color(.36, .38, .44), Color(.52, .38, .25), Color(.88, .66, .44), Color(.62, .48, .36), Color(.34, .25, .52), Color(.26, .22, .23)][k]
				var A: Color = Color(Biomes.D[k].accent, .05)
				var n := 8
				var pr := []
				for i in n + 1:
					var u := float(i) / n
					pr.append(Vector2(4.5 - 9 * u, 2.4 * u * u * (1.6 - .6 * u)))
				for i in n:
					var a: Vector2 = pr[i]
					var d: Vector2 = pr[i + 1]
					b.quad(Vector3(-2.5, a.y, a.x), Vector3(2.5, a.y, a.x), Vector3(2.5, d.y, d.x), Vector3(-2.5, d.y, d.x), C, 5, 1.2)
					b.quad(Vector3(-2.5, -1, a.x), Vector3(-2.5, a.y, a.x), Vector3(-2.5, d.y, d.x), Vector3(-2.5, -1, d.x), C.darkened(.2))
					b.quad(Vector3(2.5, a.y, a.x), Vector3(2.5, -1, a.x), Vector3(2.5, -1, d.x), Vector3(2.5, d.y, d.x), C.darkened(.2))
					for sd in [-1, 1]:
						g.quad(Vector3(sd * 2.3 - .12, a.y + .04, a.x), Vector3(sd * 2.3 + .12, a.y + .04, a.x), Vector3(sd * 2.3 + .12, d.y + .04, d.x), Vector3(sd * 2.3 - .12, d.y + .04, d.x), A)
				b.quad(Vector3(2.5, -1, -4.5), Vector3(-2.5, -1, -4.5), Vector3(-2.5, 2.4, -4.5), Vector3(2.5, 2.4, -4.5), C.darkened(.3))
				for i in 3:
					var u := .3 + i * .22
					var y := 2.4 * u * u * (1.6 - .6 * u) + .06
					var z := 4.5 - 9 * u
					for sd in [-1, 1]:
						g.quad(Vector3(0, y + .2, z - .9), Vector3(sd * 1.1, y - .02, z + .1), Vector3(sd * 1.1, y + .06, z - .3), Vector3(0, y + .3, z - 1.3), A)
				var m := ArrayMesh.new()
				b.commit(m, mat(["ice", "concrete", "wood", "stone", "wood", "rock", "rock"][k]))
				g.commit(m, mat("glow"))
				out.append(m)
		# elevated route tile: 5 x 12, top at y=0
		"deck":
			for k in 7:
				var b := MB.new()
				var g := MB.new()
				var C: Color = [Color(.70, .88, 1, .96), Color(.42, .44, .5), Color(.50, .37, .24), Color(.86, .64, .42), Color(.60, .48, .36), Color(.36, .26, .56), Color(.27, .23, .24)][k]
				b.box(Vector3(0, -.7, 0), Vector3(5, .7, 12), C, Basis.IDENTITY, C.lightened(.08))
				for z in [-4.5, 4.5]:
					for x in [-2, 2]:
						b.box(Vector3(x, -7, z), Vector3(.5, 6.4, .5), C.darkened(.2))
				for sd in [-1, 1]:
					g.box(Vector3(sd * 2.45, -.1, 0), Vector3(.12, .14, 12), Color(Biomes.D[k].accent, .05))
				var m := ArrayMesh.new()
				b.commit(m, mat(["ice", "concrete", "wood", "stone", "wood", "rock", "rock"][k]))
				g.commit(m, mat("glow"))
				out.append(m)
		# bridge tile 17 x 10, top at y=0
		"tile":
			for k in 7:
				var b := MB.new()
				var g := MB.new()
				var C: Color = [Color(.62, .82, .96, .97), Color(.40, .41, .46), Color(.46, .34, .22), Color(.82, .60, .40), Color(.60, .48, .36), Color(.32, .24, .50), Color(.25, .21, .22)][k]
				b.box(Vector3(0, -1.1, 0), Vector3(17, 1.1, 9.8), C, Basis.IDENTITY, C.lightened(.06))
				for x in [-6, 0, 6]:
					b.box(Vector3(x, -2.4, 0), Vector3(1, 1.4, 9.4), C.darkened(.3))
				for sd in [-1, 1]:
					for z in [-3.5, 0, 3.5]:
						b.box(Vector3(sd * 8.3, 0, z), Vector3(.3, 1.3, .3), C.darkened(.2))
					b.box(Vector3(sd * 8.3, 1.2, 0), Vector3(.22, .16, 9.8), C.darkened(.1))
					g.box(Vector3(sd * 7.9, .0, 0), Vector3(.14, .08, 9.8), Color(Biomes.D[k].accent, .05))
				var m := ArrayMesh.new()
				b.commit(m, mat(["ice", "concrete", "wood", "stone", "wood", "rock", "rock"][k]))
				g.commit(m, mat("glow"))
				out.append(m)
		# wall-ride panel: 12 long, 6 high, curved; faces -X (used on right side)
		"wall":
			for k in 7:
				var b := MB.new()
				var g := MB.new()
				var C: Color = [Color(.62, .84, .98, .96), Color(.40, .42, .48), Color(.48, .36, .24), Color(.84, .62, .42), Color(.52, .52, .50), Color(.34, .25, .55), Color(.25, .21, .22)][k]
				var pv := []
				for i in 7:
					var u := i / 6.0
					pv.append(Vector2(-1.4 * pow(1 - u, 2.4), 6.2 * u))
				for i in 6:
					var a: Vector2 = pv[i]
					var d: Vector2 = pv[i + 1]
					b.quad(Vector3(a.x, a.y, -6), Vector3(a.x, a.y, 6), Vector3(d.x, d.y, 6), Vector3(d.x, d.y, -6), C, 12, 1.2)
				b.box(Vector3(.45, -1, 0), Vector3(.8, 7.3, 12), C.darkened(.2))
				for y in [1.6, 3.4, 5.4]:
					g.box(Vector3(-.12, y, 0), Vector3(.2, .12, 12), Color(Biomes.D[k].accent, .05))
				var m := ArrayMesh.new()
				b.commit(m, mat(["ice", "concrete", "wood", "stone", "rock", "rock", "rock"][k]))
				g.commit(m, mat("glow"))
				out.append(m)
		# 12 m segment, top at y=0
		"rail":
			var b := MB.new()
			b.tube([Vector3(0, -.1, 6), Vector3(0, -.1, -6)], [.11, .11], Color(1, .85, .35, .35), 8)
			for z in [-4, 0, 4]:
				b.box(Vector3(0, -3.2, z), Vector3(.14, 3.1, .14), Color(.3, .32, .38))
			out.append(one(b, "metal"))
		"fish":
			var b := MB.new()
			b.loft([{p = Vector3(0, 0, .75), r = Vector3.RIGHT, u = Vector3.UP, x = .02, y = .05, c = Color(.3, .55, .8)}, {p = Vector3(0, 0, .3), r = Vector3.RIGHT, u = Vector3.UP, x = .13, y = .2, c = Color(.25, .6, .9)}, {p = Vector3(0, 0, -.3), r = Vector3.RIGHT, u = Vector3.UP, x = .16, y = .22, c = Color(.35, .75, 1)}, {p = Vector3(0, 0, -.8), r = Vector3.RIGHT, u = Vector3.UP, x = .02, y = .03, c = Color(.8, .95, 1)}], 8, true, 1, 1, Color(.92, .97, 1))
			for sd in [-1, 1]:
				b.quad(Vector3(sd * .1, .05, -.35), Vector3(sd * 1.0, .3, .15), Vector3(sd * .85, .22, .4), Vector3(sd * .1, .05, .1), Color(.55, .85, 1, .7))
			b.quad(Vector3(0, 0, .6), Vector3(0, .4, 1.05), Vector3(0, 0, .85), Vector3(0, -.35, 1.05), Color(.3, .6, .9))
			out.append(one(b, "metal"))

## Sedan / hatch built from body stations: bumper, bonnet, shoulder line, glasshouse, arches, wheels, lights and trim.
static func _car(b: MB, C: Color, k: int) -> void:
	var hatch := k % 2 == 1
	# z, half width, underside, shoulder height, bonnet/boot height
	var P := [[-2.28, .70, .34, .56, .60], [-2.20, .82, .22, .66, .72], [-1.9, .90, .18, .74, .82], [-1.0, .93, .18, .84, .95], [-.6, .93, .18, .88, .98], [.5, .93, .18, .90, 1.0], [1.35, .92, .18, .92, 1.02], [1.95, .90, .20, .92, 1.03 if hatch else .99], [2.22, .84, .26, .84, .95], [2.30, .74, .38, .70, .78]]
	var rows := []
	for p in P:
		var w: float = p[1]
		var row := []
		for q: Vector2 in [Vector2(-w * .86, p[2]), Vector2(-w, p[2] + .16), Vector2(-w * 1.01, lerpf(p[2], p[3], .72)), Vector2(-w * .975, p[3]), Vector2(-w * .86, p[4] - .015), Vector2(-w * .42, p[4] + .025), Vector2(0, p[4] + .035), Vector2(w * .42, p[4] + .025), Vector2(w * .86, p[4] - .015), Vector2(w * .975, p[3]), Vector2(w * 1.01, lerpf(p[2], p[3], .72)), Vector2(w, p[2] + .16), Vector2(w * .86, p[2])]:
			row.append(Vector3(q.x, q.y, p[0]))
		rows.append(row)
	_skin(b, rows, C)
	var G := [[-.92, .80, .98, .02], [-.28, .74, .99, .40], [.10, .72, 1.0, .455], [.75, .72, 1.0, .45], [1.15 if not hatch else 1.55, .73, 1.0, .38], [1.78 if not hatch else 2.12, .78, .99, .02]]
	var gl := Color(.018, .022, .028)
	rows = []
	for g in G:
		var row := []
		for q: Vector2 in [Vector2(-g[1] - .06, 0), Vector2(-g[1] + .06, g[3] * .86), Vector2(-g[1] + .16, g[3]), Vector2(0, g[3] + .03), Vector2(g[1] - .16, g[3]), Vector2(g[1] - .06, g[3] * .86), Vector2(g[1] + .06, 0)]:
			row.append(Vector3(q.x, g[2] + q.y, g[0]))
		rows.append(row)
	_skin(b, rows, gl)
	var roof := []
	for g in G.slice(1, 5):
		var row := []
		for q: Vector2 in [Vector2(-g[1] + .045, g[3] * .88), Vector2(-g[1] + .15, g[3] + .012), Vector2(0, g[3] + .045), Vector2(g[1] - .15, g[3] + .012), Vector2(g[1] - .045, g[3] * .88)]:
			row.append(Vector3(q.x, g[2] + q.y, g[0]))
		roof.append(row)
	_skin(b, roof, C)
	var tr := Color(.03, .03, .035)
	for sd in [-1., 1.]:
		# pillars, sills, handles, mirrors, door seams
		for z in [.38]:
			b.box(Vector3(sd * .765, 1.0, z), Vector3(.06, .42, .09), tr, Basis(Vector3(0, 0, 1), sd * .22))
		b.box(Vector3(sd * .92, .20, 0), Vector3(.05, .10, 2.3), tr)
		b.box(Vector3(sd * .99, .98, -.62), Vector3(.20, .13, .10), C)
		for z in [-.55, .38, 1.22]:
			b.box(Vector3(sd * .938, .32, z), Vector3(.008, .60, .014), tr)
		for z in [.20, 1.05]:
			b.box(Vector3(sd * .95, .76, z), Vector3(.03, .03, .16), Color(.5, .5, .52))
		for z in [-1.42, 1.42]:
			var x: float = sd * .925
			b.tube([Vector3(x - sd * .16, .36, z), Vector3(x + sd * .025, .36, z)], [.415, .415], tr, 18)
			b.tube([Vector3(x - sd * .1, .325, z), Vector3(x + sd * .035, .325, z)], [.325, .315], Color(.022, .022, .024), 18)
			b.tube([Vector3(x, .325, z), Vector3(x + sd * .042, .325, z)], [.215, .205], Color(.34, .35, .37), 14)
			for q in 5:
				b.box(Vector3(x + sd * .046, .325, z) + Vector3(0, .11, 0).rotated(Vector3.RIGHT, q * TAU / 5.) - Vector3(0, .09, 0).rotated(Vector3.RIGHT, q * TAU / 5.), Vector3(.02, .18, .045), Color(.58, .59, .61), Basis(Vector3.RIGHT, q * TAU / 5.))
		b.box(Vector3(sd * .60, .62, -2.245), Vector3(.36, .10, .09), Color(1, .96, .86, .25), Basis(Vector3.UP, sd * -.25))
		b.box(Vector3(sd * .62, .72, 2.265), Vector3(.38, .12, .08), Color(.75, .03, .02, .55), Basis(Vector3.UP, sd * .25))
	b.box(Vector3(0, .42, -2.27), Vector3(.95, .17, .05), tr)
	b.box(Vector3(0, .60, -2.275), Vector3(.70, .07, .04), Color(.25, .25, .27))
	b.box(Vector3(0, .52, 2.30), Vector3(.52, .13, .03), Color(.75, .75, .70))
	b.box(Vector3(0, .25, 2.25), Vector3(1.4, .13, .08), tr)
	if k == 4:
		b.box(Vector3(0, 1.47, .4), Vector3(.62, .16, .2), Color(1, .92, .7, .4))

static func _skin(b: MB, rows: Array, c: Color) -> void:
	var n: int = rows[0].size()
	var s := b.v.size()
	for r in rows:
		for p: Vector3 in r:
			b.vert(p, c, Vector2(p.z, p.x))
	for i in rows.size() - 1:
		for j in n - 1:
			var a := s + i * n + j
			b.tri(a, a + n, a + 1)
			b.tri(a + 1, a + n, a + n + 1)
	for e in 2:
		var o := s + (0 if e == 0 else (rows.size() - 1) * n)
		for j in range(1, n - 1):
			if e == 0:
				b.tri(o, o + j, o + j + 1)
			else:
				b.tri(o, o + j + 1, o + j)

## City bus: rounded body, framed windows, doors, bumpers, mirrors, roof units, wheels in arches and small lights.
static func _bus(b: MB, C: Color) -> void:
	var tr := Color(.03, .03, .035)
	var gl := Color(.02, .026, .032)
	var rows := []
	for p in [[-5.05, 1.12, .55, 2.55], [-4.96, 1.27, .42, 2.95], [-4.7, 1.34, .36, 3.10], [4.7, 1.34, .36, 3.10], [4.96, 1.28, .42, 2.98], [5.05, 1.14, .55, 2.70]]:
		var w: float = p[1]
		var row := []
		for q: Vector2 in [Vector2(-w * .92, p[2]), Vector2(-w, p[2] + .14), Vector2(-w, 1.35), Vector2(-w * .985, p[3] - .34), Vector2(-w * .86, p[3] - .07), Vector2(-w * .5, p[3]), Vector2(0, p[3] + .02), Vector2(w * .5, p[3]), Vector2(w * .86, p[3] - .07), Vector2(w * .985, p[3] - .34), Vector2(w, 1.35), Vector2(w, p[2] + .14), Vector2(w * .92, p[2])]:
			row.append(Vector3(q.x, q.y, p[0]))
		rows.append(row)
	_skin(b, rows, C)
	for sd in [-1., 1.]:
		for i in 7:
			b.box(Vector3(sd * 1.335, 1.45, -3.95 + i * 1.32), Vector3(.03, 1.0, 1.22), gl)
			b.box(Vector3(sd * 1.35, 2.12, -3.95 + i * 1.32), Vector3(.025, .03, 1.2), Color(.25, .26, .27))
		b.box(Vector3(sd * 1.345, 1.28, 0), Vector3(.03, .06, 9.3), Color(.30, .31, .32))
		b.box(Vector3(sd * 1.345, .62, 0), Vector3(.03, .05, 9.3), tr)
		for z in [-3.2, 3.0]:
			var x: float = sd * 1.30
			b.tube([Vector3(x - sd * .2, .52, z), Vector3(x + sd * .05, .52, z)], [.62, .62], tr, 20)
			b.tube([Vector3(x - sd * .1, .48, z), Vector3(x + sd * .07, .48, z)], [.48, .47], Color(.022, .022, .024), 20)
			b.tube([Vector3(x, .48, z), Vector3(x + sd * .085, .48, z)], [.27, .24], Color(.40, .41, .42), 14)
		b.box(Vector3(sd * 1.52, 1.9, -4.95), Vector3(.16, .42, .10), tr)
		b.box(Vector3(sd * 1.40, 2.35, -4.95), Vector3(.24, .04, .04), tr)
		b.box(Vector3(sd * 1.0, .92, 5.02), Vector3(.17, .34, .07), Color(.55, .03, .02, .75))
		b.box(Vector3(sd * 1.0, 1.30, 5.02), Vector3(.17, .13, .07), Color(.75, .36, .04, .9))
		b.box(Vector3(sd * .88, .72, -5.03), Vector3(.36, .17, .07), Color(1, .96, .86, .4))
	for z in [-4.35, .35]:
		for q in 2:
			b.box(Vector3(1.35, .48, z + q * .56 - .28), Vector3(.03, 1.98, .52), gl)
	b.box(Vector3(0, 1.32, -5.04), Vector3(2.15, 1.2, .06), gl)
	b.box(Vector3(0, 2.52, -5.0), Vector3(1.7, .26, .06), Color(.95, .55, .12, .65))
	b.box(Vector3(0, 1.62, 5.03), Vector3(1.95, .85, .05), gl)
	b.box(Vector3(0, 2.55, 5.02), Vector3(.7, .2, .05), Color(.95, .55, .12, .7))
	for i in 6:
		b.box(Vector3(0, .72 + i * .09, 5.04), Vector3(1.4, .035, .05), tr)
	b.box(Vector3(0, .42, 5.06), Vector3(2.4, .18, .12), tr)
	b.box(Vector3(0, .42, -5.06), Vector3(2.4, .20, .12), tr)
	b.box(Vector3(0, .62, 5.12), Vector3(.52, .12, .02), Color(.75, .75, .70))
	b.box(Vector3(0, 3.08, 1.6), Vector3(1.7, .24, 2.2), Color(.55, .56, .57))
	b.box(Vector3(0, 3.08, -2.6), Vector3(1.4, .17, 1.4), Color(.50, .51, .52))
