class_name Mats
## Material library. Everything is created on the main thread by warm() so worker threads only look things up.
static var m := {}
static var flows := {}
static var level := 2
static var water := {} ## one compiled water shader per kind of reflection, so changing the level back and forth is quick
const PBR := { # texture, repeats per metre, tint, gray, metal, roughness x, normal x
	brick = ["brick", .42, Color(1.12, .92, .80), .0, 0., 1., 1.15], brick2 = ["brick2", .42, Color(1.05, .80, .70), 0., 0., 1., 1.1], stone = ["stone", .40, Color(.92, .86, .76), .1, 0., 1., .8],
	coping = ["conc2", .5, Color(1.25, 1.14, .98), .2, 0., .9, .7], slate = ["slate", .45, Color(.62, .68, .78), .5, 0., .75, 1.], lead = ["plate", .33, Color(1.55, 1.5, 1.5), .85, .25, 1.15, .6],
	conc = ["conc", .30, Color(.95, .95, .95), .2, 0., 1., 1.], conc2 = ["conc2", .28, Color(.9, .9, .9), .2, 0., 1., 1.], tile = ["tile", .9, Color(.95, .95, .92), .2, 0., .6, .7], sewer = ["sewer", .40, Color(3.2, 2.7, 2.6), .35, 0., .8, 1.1],
	rust = ["rust", .4, Color(.85, .75, .65), 0., .35, 1., 1.], rustp = ["rustp", .5, Color(.9, .9, .9), 0., .2, 1., 1.], corr = ["corr", .5, Color(.8, .85, .85), 0., .4, 1., 1.], table = ["table", .7, Color(1.3, 1.2, 1.1), 0., 0., .6, .6],
	cobble = ["cobble", .4, Color(.8, .8, .8), .2, 0., 1., 1.], clay = ["clay", .8, Color(1.35, .85, .62), 0., 0., 1.15, 1.], asphalt = ["asphalt_02", .25, Color(.8, .8, .8), .1, 0., 1., 1.], planks = ["weathered_planks", .45, Color(1., .92, .82), 0., 0., 1., 1.],
	rock = ["rock_face_03", .16, Color(.95, .95, .95), .2, 0., 1., 1.2], mrock = ["mossy_rock", .16, Color(1., 1., 1.), 0., 0., 1., 1.1], snow = ["snow_02", .2, Color(1.05, 1.08, 1.12), .3, 0., 1., 1.], soil = ["forest_ground_04", .25, Color.WHITE, 0., 0., 1., 1.],
	sand = ["sand_01", .22, Color(1.25, .98, .76), 0., 0., 1., 1.], redrock = ["cliff_side", .11, Color(1.35, .86, .62), .15, 0., 1., 1.3], beach = ["coast_sand_01", .25, Color(1.45, 1.32, 1.12), .2, 0., 1., .9], limestone = ["cliff_side", .12, Color(1.30, 1.26, 1.14), .7, 0., 1., 1.2],
	xsoil = ["aerial_rocks_02", .2, Color(.62, .55, .88), .75, 0., 1., 1.1], xrockm = ["cliff_side", .13, Color(.80, .62, .98), .8, 0., .9, 1.3], ash = ["burned_ground_01", .2, Color(.62, .56, .55), .6, 0., 1., 1.2], basalt = ["dark_rock", .20, Color(.95, .88, .86), .7, 0., .95, 1.3]}
const PLAIN := { # roughness, metal, glow, wear, spec, glassy
	paint = [.55, 0., 0., .5, .5, 0.], fabric = [.78, 0., 0., .30, .3, 0.], plastic = [.35, 0., 0., .25, .5, 0.], metal = [.42, .8, 0., .5, .5, 0.], dark = [.7, .1, 0., .4, .4, 0.], frame = [.5, 0., 0., .3, .5, 0.], glass = [.05, .5, 0., 0., .9, 1.], glow = [.8, 0., 3., 0., 0., 0.], ceramic = [.12, 0., 0., .1, .6, 0.], rubber = [.8, 0., 0., .3, .3, 0.], vinyl = [.20, 0., 0., .06, .6, 0.], fur = [.85, 0., 0., .55, .25, 0.], skin = [.28, 0., 0., .15, .5, 0.], wetblack = [.06, 0., 0., 0., .8, 0.], crystal = [.10, .15, 1.1, .2, .9, 0.]}
const FLOW := { # bed texture, repeats per metre, bed tint, deep, shallow, gloss, ice
	slab = ["slab", .125, Color(.72, .78, .86), Color(.020, .045, .046), Color(.10, .16, .14), 1., 0.], lead = ["plate", .25, Color(2.2, 1.7, 1.5), Color(.02, .04, .05), Color(.1, .14, .14), 1., 0.],
	street = ["asphalt_02", .2, Color(.8, .8, .8), Color(.030, .046, .038), Color(.13, .15, .11), 1., 0.], sewer = ["sewer", .4, Color(2.6, 2.2, 2.), Color(.012, .022, .018), Color(.05, .07, .05), 1., 0.], conc = ["conc", .25, Color(.8, .85, .85), Color(.015, .05, .05), Color(.08, .17, .16), 1., 0.],
	rust = ["rust", .35, Color(.6, .55, .5), Color(.03, .035, .025), Color(.12, .11, .07), 1., 0.], tile = ["tile", .5, Color(.8, .8, .78), Color(.03, .08, .09), Color(.2, .3, .3), .8, 0.], table = ["table", .7, Color(1.7, 1.5, 1.4), Color(.03, .03, .03), Color(.1, .1, .1), .9, 0.],
	river = ["gray_rocks", .2, Color(.8, .8, .75), Color(.014, .046, .046), Color(.075, .165, .145), 1., 0.], frost = ["snow_02", .2, Color(.8, .9, 1.), Color(.012, .050, .070), Color(.11, .22, .26), 1., 0.], ice = ["snow_02", .2, Color(.8, .9, 1.), Color(.03, .13, .18), Color(.25, .45, .52), 1., 1.], cave = ["rock_face_03", .16, Color(.7, .75, .85), Color(.006, .034, .044), Color(.03, .105, .125), 1., 0.],
	rail = ["gray_rocks", .32, Color(.72, .66, .60), Color(.030, .042, .036), Color(.15, .16, .12), 1., 0.],
	canyon = ["sand_01", .2, Color(1.1, .85, .65), Color(.066, .060, .042), Color(.215, .185, .130), 1., 0.], tide = ["coast_sand_01", .2, Color(1.3, 1.25, 1.1), Color(.004, .060, .092), Color(.040, .215, .235), 1., 0.], xeno = ["dark_rock", .2, Color(.8, .7, 1.), Color(.035, .02, .16), Color(.05, .34, .40), 1., 0.], ember = ["dark_rock", .2, Color(.9, .8, .8), Color(.030, .036, .042), Color(.16, .12, .10), 1., 0.]}

static func tex(n: String) -> Texture2D:
	return load("res://assets/tex/%s.jpg" % n)

static func _c(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)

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
			for q in [["tc", tex(a[0] + "_c")], ["tn", tex(a[0] + "_n")], ["tile", a[1]], ["tint", _c(a[2])], ["gray", a[3]], ["metal", a[4]], ["rmul", a[5]], ["nmul", a[6]]]:
				s.set_shader_parameter(q[0], q[1])
			m[k] = s
		for k in ["clay", "table", "snow", "soil", "rock", "mrock"]:
			m[k].set_shader_parameter("grime", .4)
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
						s.set_shader_parameter("tn", load("res://assets/prop/%s_n.jpg" % t))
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
		g.emission_energy_multiplier = .35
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
		for q in [["bed_c", tex(a[0] + "_c")], ["bed_n", tex(a[0] + "_n")], ["wn", tex("water_n")], ["foam_t", tex("foam")], ["tile", a[1]], ["bed_tint", _c(a[2])], ["deep_col", _c(a[3])], ["shallow_col", _c(a[4])], ["gloss", a[5]], ["ice", a[6]]]:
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
