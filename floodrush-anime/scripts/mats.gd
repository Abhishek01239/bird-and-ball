class_name Mats
## Material library. Everything is created on the main thread by warm() so worker threads only look things up.
static var m := {}
static var flows := {}
static var level := 2
static var water := {} ## one compiled water shader per kind of reflection, so changing the level back and forth is quick
const PBR := { # painted surface, repeats per metre, colour, strength of the brushwork
	thatch = ["thatch", .34, "c79f58", 1.], brick = ["plaster", .16, "f3e6cd", .8], brick2 = ["timber", .30, "8a5a3c", 1.], stone = ["ishi", .28, "b7b1a4", .9], plaster = ["plaster", .16, "f6eedd", .8], plasterb = ["plaster", .16, "bcd3dc", .8], plasterp = ["plaster", .16, "efc6a8", .8],
	timber = ["timber", .30, "6a4231", 1.], timberd = ["timber", .30, "4a3238", 1.], verm = ["timber", .5, "d8442c", .35], koshi = ["koshi", .40, "a8683c", 1.], shoji = ["shoji", .36, "ffe2a8", 1.], namako = ["namako", .5, "c9ccd6", 1.], kawara = ["kawara", .42, "4f6a8e", 1.], kawarag = ["kawara", .42, "3f8576", 1.], kawarar = ["kawara", .42, "b0573f", 1.],
	coping = ["plaster", .3, "cfc4ae", .7], slate = ["kawara", .42, "4f6a8e", 1.], lead = ["plaster", .3, "7f93ac", .8],
	conc = ["conc", .20, "aab3ba", .7], conc2 = ["conc2", .20, "b9bdbf", .7], tile = ["tile", .9, "d9ece8", .6], sewer = ["ishi", .24, "6d7f8c", 1.],
	rust = ["rust", .3, "a8593a", .9], rustp = ["rustp", .3, "d08a3a", .8], corr = ["corr", .5, "6f93a0", .9], table = ["timber", .5, "b9804e", .8],
	cobble = ["cobble", .4, "9b9a98", .9], clay = ["clay", .5, "c9764c", .7], asphalt = ["asphalt_02", .2, "6b7480", .6], planks = ["timber", .45, "bf8a56", .9],
	rock = ["rock_face_03", .13, "8d93a0", 1.], mrock = ["mossy_rock", .13, "7d9a55", 1.], snow = ["snow_02", .12, "eef5ff", .5], soil = ["forest_ground_04", .2, "7fa647", .9],
	sand = ["sand_01", .16, "ecc18a", .7], redrock = ["cliff_side", .10, "d47a4c", 1.], beach = ["coast_sand_01", .16, "f7e2b4", .6], limestone = ["cliff_side", .10, "e9dfc8", .9],
	xsoil = ["aerial_rocks_02", .15, "6a53a8", 1.], xrockm = ["cliff_side", .11, "8468c8", 1.], ash = ["burned_ground_01", .15, "5f4a52", 1.], basalt = ["dark_rock", .15, "54424c", 1.]}
const PLAIN := { # roughness, metal, glow, wear, spec, glassy
	paint = [.40, 0., 0., .5, .5, 0.], fabric = [.78, 0., 0., .30, .3, 0.], plastic = [.30, 0., 0., .25, .5, 0.], metal = [.35, .8, 0., .5, .5, 0.], dark = [.7, .1, 0., .4, .4, 0.], frame = [.7, 0., 0., .3, .5, 0.], glass = [.05, .5, 0., 0., .9, 1.], glow = [.8, 0., 1.1, 0., 0., 0.], ceramic = [.2, 0., 0., .1, .6, 0.], rubber = [.8, 0., 0., .3, .3, 0.], vinyl = [.20, 0., 0., .06, .6, 0.], fur = [.85, 0., 0., .55, .25, 0.], skin = [.8, 0., 0., .15, .5, 0.], wetblack = [.06, 0., 0., 0., .8, 0.], crystal = [.10, .15, .6, .2, .9, 0.]}
const FLOW := { # bed surface, repeats per metre, bed colour, deep, shallow, mirror, ice, painted depth of thin water
	slab = ["ishi", .16, "8fd0d2", "1167b8", "3cc4d6", 1., 0., .40], lead = ["plaster", .2, "8fc8d8", "1167b8", "3cc4d6", 1., 0., .40],
	street = ["ishi", .16, "86b9b4", "0f5fae", "35b9cf", 1., 0., .3], sewer = ["ishi", .24, "4f8f98", "12406e", "2a93a0", 1., 0., .35], conc = ["conc", .2, "8fc3c4", "0f5fae", "35b9cf", 1., 0., .38],
	rust = ["rust", .3, "a8927a", "2b5f78", "5fb0a8", 1., 0., .3], tile = ["tile", .5, "bfe6e2", "2f8fc0", "7fd8de", .9, 0., .25], table = ["timber", .5, "b9906a", "3b7f98", "7fc4c4", .9, 0., .15],
	river = ["gray_rocks", .16, "7fb8a8", "0d5a9c", "2fb7b4", 1., 0., .35], frost = ["snow_02", .2, "bfe2f2", "1560a8", "6fc6e8", 1., 0., .35], ice = ["snow_02", .2, "bfe2f2", "3f9fd6", "9fdcf2", 1., 1., .3], cave = ["rock_face_03", .13, "5f8fa8", "0e3f80", "2a8fb0", 1., 0., .4],
	rail = ["gray_rocks", .25, "9aa8a0", "1a639e", "46b4bd", 1., 0., .35],
	canyon = ["sand_01", .16, "e0c090", "1f7fa0", "6fcab8", 1., 0., .35], tide = ["coast_sand_01", .16, "f2e2b8", "0a62bf", "2fd0d6", 1., 0., .3], xeno = ["dark_rock", .16, "8f78d0", "3a2a9c", "35c4c8", 1., 0., .4], ember = ["dark_rock", .16, "8a6a6a", "3a3f66", "8f7f8c", 1., 0., .35]}

static func tex(n: String) -> Texture2D:
	return load("res://assets/tex/%s.jpg" % n)

## 1 for a picture with a single channel: the engine never decodes the colours of those (see tools/build_shaders.py)
static func grey(t: Texture2D) -> float:
	return 1. if t is CompressedTexture2D and (t as CompressedTexture2D).get_format() in [Image.FORMAT_L8, Image.FORMAT_R8, Image.FORMAT_RGTC_R, Image.FORMAT_ETC2_R11] else 0.

static func _c(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)

static func _h(c: String) -> Vector3:
	return _c(Color(c).srgb_to_linear())

static func of(n: String) -> Material:
	return m.get(n)

static func warm(lv: int) -> void:
	level = lv
	if m.is_empty():
		var sh: Shader = load("res://shaders/pbr.gdshader")
		for k: String in PBR:
			var a: Array = PBR[k]
			var s := ShaderMaterial.new()
			s.shader = sh
			for q in [["tc", tex(a[0] + "_c")], ["grey", grey(tex(a[0] + "_c"))], ["tile", a[1]], ["tint", _h(a[2])], ["paint", a[3]], ["lum", {shoji = .55, koshi = .12}.get(k, 0.)]]:
				s.set_shader_parameter(q[0], q[1])
			m[k] = s
		for k in ["clay", "table", "snow", "shoji", "koshi", "kawara", "slate"]:
			m[k].set_shader_parameter("grime", .4)
		var sg := ShaderMaterial.new()
		sg.shader = sh
		for q in [["tc", tex("signs_c")], ["tile", 1.], ["full", 1.], ["grime", 0.], ["wetup", 0.], ["lum", .10]]:
			sg.set_shader_parameter(q[0], q[1])
		m["signs"] = sg
		for q in [["leaf_g", "leaf_round", "6fb63c"], ["leaf_d", "leaf_round", "3f8f4a"], ["leaf_p", "leaf_blossom", "ffb3cf"], ["leaf_b", "leaf_long", "8cc04a"],
				["leaf_f", "leaf_fir", "37a45e"], ["leaf_f2", "leaf_fir", "72bb48"], ["leaf_fs", "leaf_fir", "4a8f98"], ["leaf_r", "leaf_maple", "ee4a2c"], ["leaf_o", "leaf_maple", "ffa02e"],
				["leaf_palm", "leaf_frond", "4fb548"], ["leaf_date", "leaf_frond", "9fae4c"], ["leaf_fern", "leaf_frond", "63b84a"], ["leaf_tuft", "leaf_tuft", "8fce4a"], ["leaf_dry", "leaf_tuft", "e8c06a"], ["leaf_olive", "leaf_round", "a3a946"],
				["leaf_hy", "leaf_blossom", "7f8df5"], ["leaf_hv", "leaf_blossom", "c58af0"], ["leaf_w", "leaf_blossom", "fff6ea"], ["leaf_y", "leaf_blossom", "ffd84a"], ["leaf_hib", "leaf_blossom", "ff5a6e"],
				["leaf_x", "leaf_round", "3fd9d2"], ["leaf_xm", "leaf_blossom", "d46cf5"], ["leaf_xt", "leaf_tuft", "56e0e6"], ["leaf_xf", "leaf_frond", "a86cf2"], ["leaf_e", "leaf_maple", "ff7a1e"], ["leaf_ash", "leaf_tuft", "8a4a48"]]:
			var s := ShaderMaterial.new()
			s.shader = load("res://shaders/foliage.gdshader")
			for e in [["tc", load("res://assets/tex/%s.webp" % q[1])], ["tint", Color(q[2])], ["flat_col", 1.], ["sway", .18], ["flutter", .07], ["cut", .5]]:
				s.set_shader_parameter(e[0], e[1])
			m[q[0]] = s
		m.leaf_fs.set_shader_parameter("top_amt", .92)
		m.leaf_fs.set_shader_parameter("top_col", Vector3(.88, .93, 1.))
		for q in ["leaf_f", "leaf_f2", "leaf_fs"]:
			m[q].set_shader_parameter("flutter", .02)
			m[q].set_shader_parameter("sway", .08)
		for q in [["leaf_x", Color(.05, .65, .62), 1.1], ["leaf_xm", Color(.60, .12, .85), 1.], ["leaf_xt", Color(.04, .6, .62), .9], ["leaf_xf", Color(.35, .10, .75), .8], ["leaf_e", Color(1., .30, .04), 1.5]]:
			m[q[0]].set_shader_parameter("glow_col", _c(q[1]))
			m[q[0]].set_shader_parameter("glow", q[2])
		m.tile.set_shader_parameter("wetup", .3)
		m.snow.set_shader_parameter("wetup", 0.)
		sh = load("res://shaders/plain.gdshader")
		for k: String in PLAIN:
			var s := ShaderMaterial.new()
			s.shader = sh
			s.set_shader_parameter("foam_t", tex("foam"))
			for i in 6:
				s.set_shader_parameter(["rough", "metal", "glow", "wear", "spec", "glassy"][i], PLAIN[k][i])
			m[k] = s
		for k: String in PropIndex.P:
			for d: Dictionary in PropIndex.P[k]:
				for t: String in d.t:
					if not m.has(t):
						var s := ShaderMaterial.new()
						s.shader = load("res://shaders/pbr.gdshader")
						s.set_shader_parameter("tc", load("res://assets/prop/%s_c.jpg" % t))
						s.set_shader_parameter("full", 1.)
						s.set_shader_parameter("tile", 1.)
						s.set_shader_parameter("grime", .25)
						s.set_shader_parameter("wetup", .5)
						m[t] = s
		for k: String in ScanIndex.SCAN:
			for e: Dictionary in ScanIndex.SCAN[k]:
				for n: String in e.hi:
					if m.has("s:" + n):
						continue
					var lf := n.begins_with("L:")
					var f := n.trim_prefix("L:")
					var s := ShaderMaterial.new()
					s.shader = load("res://shaders/%s.gdshader" % ("foliage" if lf else "scan"))
					s.set_shader_parameter("tc", load("res://assets/scan/%s_c.%s" % [f, "webp" if lf else "jpg"]))
					s.set_shader_parameter("tn", load("res://assets/scan/%s_n.jpg" % f))
					if not lf:
						s.set_shader_parameter("gray", .5)
						s.set_shader_parameter("gain", .85)
					m["s:" + n] = s
		# mossy river stones, sea cliffs with grass on top
		for q in [["rock_moss_set_01", Color(.84, .92, 1.06), 1.75, .56, Color(.13, .33, .045)], ["coastal_cliff_01", Color(1., .93, .80), 1.35, .60, Color(.16, .38, .06)], ["coastal_cliff_02", Color(1., .93, .80), 1.35, .60, Color(.16, .38, .06)]]:
			if m.has("s:" + q[0]):
				for e in [["tint", q[1]], ["gain", q[2]], ["top_amt", q[3]], ["top_col", _c(q[4])]]:
					m["s:" + q[0]].set_shader_parameter(e[0], e[1])
		m["fall"] = ShaderMaterial.new()
		m.fall.shader = load("res://shaders/fall.gdshader")
		m.fall.set_shader_parameter("foam_t", tex("foam"))
		m.fall.render_priority = 1
		m["lava"] = ShaderMaterial.new()
		m.lava.shader = load("res://shaders/lava.gdshader")
		m.lava.set_shader_parameter("foam_t", tex("foam"))
		for q in [["xrockm", Color(.08, .75, .65), 1.3], ["xsoil", Color(.10, .55, .62), .5], ["basalt", Color(1., .22, .02), 5.5], ["ash", Color(1., .26, .03), 2.2]]:
			m[q[0]].set_shader_parameter("vein", _c(q[1]) * q[2])
		m["beam"] = ShaderMaterial.new()
		m.beam.shader = load("res://shaders/beam.gdshader")
		var g := StandardMaterial3D.new()
		g.albedo_color = Color(.80, .88, .90, .62)
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.roughness = .55
		g.roughness_texture = null
		g.metallic_specular = .8
		g.albedo_texture = tex("foam")
		g.uv1_scale = Vector3(.6, .6, .6)
		g.cull_mode = BaseMaterial3D.CULL_DISABLED
		g.emission_enabled = true
		g.emission = Color(.50, .58, .60)
		g.emission_energy_multiplier = .5
		m["frosted"] = g
	# reading the finished picture back for mirror images breaks a phone's rendering into several passes: only the top level pays for it
	var kind: int = 0 if level < 2 or RenderingServer.get_current_rendering_method() == "gl_compatibility" else (1 if OS.has_feature("mobile") else 2)
	if not water.has(kind):
		water[kind] = Shader.new()
		water[kind].code = (load("res://shaders/flow.gdshader") as Shader).code.replace("#define Q 2", "#define Q %d" % kind)
	var fs: Shader = water[kind]
	for k: String in FLOW:
		var a: Array = FLOW[k]
		if not flows.has(k):
			var s := ShaderMaterial.new()
			flows[k] = s
			m["~" + k] = s
		flows[k].shader = fs
		flows[k].render_priority = -10
		for q in [["bed_c", tex(a[0] + "_c")], ["grey", grey(tex(a[0] + "_c"))], ["wn", tex("water_n")], ["foam_t", tex("foam")], ["tile", a[1]], ["bed_tint", _h(a[2])], ["deep_col", _h(a[3])], ["shallow_col", _h(a[4])], ["full", a[7]], ["gloss", a[5]], ["ice", a[6]]]:
			flows[k].set_shader_parameter(q[0], q[1])
	glow_water()

## recoloured copy of a scan material for another world
static func styled(src: Material, key: String, a: Dictionary, leaf: Dictionary) -> Material:
	var id := "%s|%d" % [key, src.get_instance_id()]
	if not m.has(id):
		var s: ShaderMaterial = src.duplicate()
		var d := leaf if (s.shader as Shader).resource_path.ends_with("foliage.gdshader") else a
		for k in d:
			s.set_shader_parameter(k, d[k])
		m[id] = s
	return m[id]

static func glow_water() -> void:
	flows.xeno.set_shader_parameter("lum", Vector3(.05, .62, .60))
	flows.ember.set_shader_parameter("lum", Vector3(.10, .03, .0))

static func flow_set(n: String, v: Variant) -> void:
	for k in flows:
		flows[k].set_shader_parameter(n, v)
