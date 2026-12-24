class_name SkyLight extends Node3D
## Painted sky, sun, fog and exposure, cross-faded between zones and eased into the dark underground.
## paint = compass angle of the sun in the painted sky, in degrees
const Z := [
	{sky = "city", dir = Vector3(-.55,.62,.50), sun = Color("fff0cf"), se = 0.74, e = 1.0, hz = Color("bfe6fb"), fd = 0.0016, amb = Vector3(.34,.41,.62), wet = 0.6, far = 0, paint = 48.},
	{sky = "city", dir = Vector3(-.55,.62,.50), sun = Color("fff0cf"), se = 0.0, e = 0.05, hz = Color("1b2c44"), fd = 0.01, amb = Vector3(.30,.36,.52), wet = 0.6, far = 0, paint = 48.},
	{sky = "river", dir = Vector3(.50,.60,.45), sun = Color("fff4d6"), se = 0.76, e = 1.0, hz = Color("cdf0f4"), fd = 0.0014, amb = Vector3(.33,.42,.58), wet = 0.3, far = 1, paint = 312.},
	{sky = "works", dir = Vector3(-.60,.38,-.30), sun = Color("ffc58a"), se = 0.78, e = 1.0, hz = Color("f5b98a"), fd = 0.0022, amb = Vector3(.42,.32,.50), wet = 0.6, far = 2, paint = 210.},
	{sky = "snow", dir = Vector3(.55,.42,.35), sun = Color("ffe9d2"), se = 0.66, e = 1.0, hz = Color("e3ebf8"), fd = 0.0017, amb = Vector3(.44,.50,.74), wet = 0.1, far = 1, paint = 60.},
	{sky = "canyon", dir = Vector3(-.62,.50,.34), sun = Color("ffe2b0"), se = 0.8, e = 1.0, hz = Color("f6dcb4"), fd = 0.0015, amb = Vector3(.42,.32,.46), wet = 0.05, far = 3, paint = 300.},
	{sky = "tropic", dir = Vector3(.45,.66,.40), sun = Color("fff6dc"), se = 0.76, e = 1.0, hz = Color("c2f3f3"), fd = 0.0012, amb = Vector3(.34,.44,.62), wet = 0.3, far = 4, paint = 135.},
	{sky = "alien", dir = Vector3(-.50,.42,.46), sun = Color("ffd6f2"), se = 0.6, e = 1.0, hz = Color("c077c4"), fd = 0.003, amb = Vector3(.36,.28,.66), wet = 0.4, far = 5, paint = 310., stars = .55, planet = 1., aurora = .5},
	{sky = "ember", dir = Vector3(.55,.34,.42), sun = Color("ffb070"), se = 0.74, e = 1.0, hz = Color("a8482c"), fd = 0.0028, amb = Vector3(.42,.22,.34), wet = 0.2, far = 6, paint = 205.},
	{sky = "snow", dir = Vector3(.45,.36,.55), sun = Color("f2f0ff"), se = 0.62, e = 1.0, hz = Color("dbe6f6"), fd = 0.0017, amb = Vector3(.44,.51,.78), wet = 0.05, far = 1, paint = 60.},
	{sky = "storm", dir = Vector3(-.50,.46,.36), sun = Color("fff0dc"), se = 0.62, e = 1.0, hz = Color("b9c8d0"), fd = 0.0022, amb = Vector3(.36,.42,.58), wet = 0.6, far = 4, paint = 325.},
	{sky = "dust", dir = Vector3(-.45,.52,.44), sun = Color("ffe0a8"), se = 0.72, e = 1.0, hz = Color("f0c78c"), fd = 0.0024, amb = Vector3(.46,.35,.42), wet = 0.0, far = 3, paint = 320.}]
const NF := 7
var env := Environment.new()
var dome := MeshInstance3D.new()
var dome_m := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var dark := 0.
var murk := 0. ## dust or powder in the air, 0..1
var far := {}
var far_y := {}
var last := []
var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
static var texs := {}

func _ready() -> void:
	dome_m.shader = load("res://shaders/dome.gdshader")
	var dm := SphereMesh.new()
	dm.radius = 1.
	dm.height = 2.
	dm.radial_segments = 32
	dm.rings = 16
	dm.material = dome_m
	dome.mesh = dm
	dome.scale = Vector3.ONE * 1650.
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.extra_cull_margin = 5000.
	add_child(dome)
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_sun_scatter = 0.
	env.fog_sky_affect = 0.
	# no film curve: colours reach the screen as they were painted
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = .55
	env.glow_bloom = .04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(sun)
	sun.light_cull_mask = 1
	sun.shadow_enabled = true
	sun.directional_shadow_split_1 = .24
	sun.shadow_bias = .06
	sun.shadow_normal_bias = 1.4

static func tex(n: String) -> Texture2D:
	if not texs.has(n):
		texs[n] = load("res://assets/sky/%s.webp" % n)
	return texs[n]

static func _turn(z: Dictionary) -> float:
	return z.paint / 360. - atan2(z.dir.x, -z.dir.z) / TAU

func _g(n: String, v: Variant) -> void:
	RenderingServer.global_shader_parameter_set(n, v)

## a, b = zone looks mixed by k; d = how enclosed the camera is
func update(a: int, b: int, k: float, d: float, at: Vector3, dt: float) -> void:
	var A: Dictionary = Z[a]
	var B: Dictionary = Z[b]
	dark = lerpf(dark, d, 1. - exp(-dt * 2.6)) if dt > 0. else d
	if absf(dark - d) < .0005:
		dark = d
	if k > .999:
		A = B
		k = 0.
	# between two worlds nothing changes for minutes: then only the horizon has to follow
	var sig := [a, b, k, dark, murk]
	if sig == last:
		dome.position = at
		for i: int in far:
			if far[i].visible:
				far[i].position = Vector3(at.x, at.y + far_y[i], at.z)
		return
	last = sig
	var L := func(n: String) -> Variant: return lerp(A[n], B[n], k)
	var hz: Color = (L.call("hz") as Color).srgb_to_linear()
	var suc: Color = L.call("sun")
	var se: float = L.call("se")
	var e: float = L.call("e")
	var amb: Vector3 = L.call("amb")
	var dir: Vector3 = (A.dir as Vector3).normalized().slerp((B.dir as Vector3).normalized(), k) if k > 0. else (A.dir as Vector3).normalized()
	var tc: Color = (A.get("tint", Color.WHITE) as Color).lerp(B.get("tint", Color.WHITE), k)
	var tn := Vector3(tc.r, tc.g, tc.b)
	var ra := _turn(A)
	var rb := _turn(B)
	for p in [["sa", tex(A.sky)], ["sb", tex(B.sky)], ["ra", ra], ["rb", rb], ["k", k], ["e", e], ["tint", tn], ["stars", lerpf(A.get("stars", 0.), B.get("stars", 0.), k)], ["planet", lerpf(A.get("planet", 0.), B.get("planet", 0.), k)], ["aurora", lerpf(A.get("aurora", 0.), B.get("aurora", 0.), k)], ["fogc", Vector3(hz.r, hz.g, hz.b)], ["veil", clampf(murk * .72, 0., .8)], ["disc", clampf(se, 0., 1.)]]:
		dome_m.set_shader_parameter(p[0], p[1])
	for p in [["sa", tex(A.sky)], ["sb", tex(B.sky)], ["ra", ra], ["rb", rb], ["k", k], ["e", e]]:
		Mats.flow_set(p[0], p[1])
	_g("sky_hor", hz.linear_to_srgb())
	_g("haze", hz.linear_to_srgb())
	_g("fog_col", Vector3(hz.r, hz.g, hz.b))
	_g("sun_col", suc)
	_g("sun_dir", dir)
	_g("sun_e", se)
	_g("amb_col", amb)
	_g("wet", L.call("wet"))
	_g("snowfall", (1. - k if A in [Z[4], Z[9]] else 0.) + (k if B in [Z[4], Z[9]] else 0.))
	sun.light_color = suc
	sun.light_energy = se * (.75 if compat else 1.)
	sun.visible = se > .02
	sun.look_at_from_position(Vector3.ZERO, -dir)
	env.fog_light_color = hz.linear_to_srgb()
	env.fog_density = L.call("fd") * (1. - dark * .5) + murk * .016 * (1. - dark)
	env.ambient_light_color = Color(amb.x, amb.y, amb.z).linear_to_srgb()
	env.tonemap_exposure = lerpf(1., 1.12, dark)
	dome.position = at
	for i in NF:
		var w: float = (1. - k if A.far == i else 0.) + (k if B.far == i else 0.)
		if w > .02 or far.has(i):
			if not far.has(i):
				far[i] = _far(i)
			far[i].visible = w > .02 and se > .3
			far_y[i] = -40. - 70. * (1. - w)
			far[i].position = Vector3(at.x, at.y + far_y[i], at.z)

func warm() -> void:
	for i in NF:
		if not far.has(i):
			far[i] = _far(i)
			far[i].visible = false

func _far(i: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	if i == 1:
		_range(root, "alps", func(h: float, d: float) -> float: return h * .92 - 30. + d * 30., "lichen_rock", Color("7f95bd"), Color("f6fbff"), Color("6fae6a"), 95., .6)
	elif i == 3:
		_range(root, "mesa", func(h: float, d: float) -> float: return h * .62 - 24. + d * 24., "cliff_side", Color("d98a5c"), Color.WHITE, Color("c9a05c"), 999., .5)
	elif i == 4:
		_range(root, "hills", func(h: float, d: float) -> float: return h * .55 - 62. if d > .3 else -80., "lichen_rock", Color("6f9a92"), Color.WHITE, Color("4fa05a"), 999., 1.)
	elif i == 5:
		_range(root, "alps", func(h: float, d: float) -> float: return h * 1.15 - 40. + d * 30., "cliff_side", Color("7a5cc0"), Color("a8f0f0"), Color("4a5a9c"), 150., .4)
	elif i == 6:
		_range(root, "alps", func(h: float, d: float) -> float: return h * .8 - 36. + d * 24., "dark_rock", Color("6a3a44"), Color("ff7a30"), Color("5a3440"), 999., .3, .0003)
	else:
		_range(root, "hills", func(h: float, d: float) -> float: return h * .5 - 34. + d * 10., "lichen_rock", Color("7fa0b4"), Color.WHITE, Color("5fa468"), 999., 1.)
		_town(root, i)
	return root

func _range(root: Node3D, n: String, f: Callable, rock: String, rc: Color, tc: Color, lc: Color, sh: float, veg: float, air := .00085) -> void:
	var h := FileAccess.get_file_as_bytes("res://assets/far/far_%s.bin" % n).to_float32_array()
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	const C := 256
	var rows := []
	for q in 33:
		if q < 25 or q % 2 == 0:
			rows.append(q)
	for q: int in rows:
		for i in C * 2 + 1:
			var a := PI * i / C
			var rad := 330. + 1000. * q / 32.
			v.append(Vector3(sin(a) * rad, f.call(h[q * C + i % C], q / 32.), -cos(a) * rad))
			u.append(Vector2(i / float(C), (q + .5) / 33.))
	var w := C * 2 + 1
	for q in rows.size() - 1:
		for i in C * 2:
			var a := q * w + i
			ix.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_TEX_UV] = u
	A[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/far.gdshader")
	m.set_shader_parameter("tn", load("res://assets/tex/far_%s_n.jpg" % n))
	for q in [["rock_col", rc], ["top_col", tc], ["low_col", lc], ["snow_h", sh], ["veg", veg], ["dens", air]]:
		m.set_shader_parameter(q[0], q[1])
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 3000.
	root.add_child(mi)

## terraces, towers and a clock tower on the horizon
func _town(root: Node3D, i: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 8 + i
	var lib: Dictionary = get_parent().W.lib
	# kept in slices around the horizon, so what lies behind the view is not drawn
	const CUT := 8
	for v in 8:
		var part := []
		for q in CUT:
			part.append([])
		for q in 46:
			var a := r.randf() * TAU
			var R := lerpf(130., 520., sqrt(r.randf()))
			part[int(fposmod(a, TAU) / TAU * CUT) % CUT].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1.6, 1. + r.randf() * .5, 1.5)), Vector3(cos(a) * R, 14. + r.randf_range(0, 8.) + R * .012, sin(a) * R)))
		for P: Array in part:
			if P.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = lib["block%d" % v][1]
			mm.instance_count = P.size()
			for q in P.size():
				mm.set_instance_transform(q, P[q])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
	if i == 0:
		for q in [[0, -70., -330., 1.15], [1, -20., -360., 1.], [1, 210., -300., .8], [0, 260., 260., .8]]:
			var mi := MeshInstance3D.new()
			mi.mesh = lib["spire%d" % q[0]][0]
			mi.position = Vector3(q[1], 4., q[2])
			mi.scale = Vector3.ONE * q[3]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
