class_name SkyLight extends Node3D
## Captured sky, sun, fog and exposure, cross-faded between zones and eased into the dark underground.
const Z := [
	{sky = "clouds", ra = .05, dir = Vector3(-.55, .62, .50), sun = Color(1., .93, .82), se = 3.25, e = 1.0, hz = Color(.62, .74, .86), fd = .0012, amb = Vector3(.46, .55, .68), wet = 1., far = 0},
	{sky = "clouds", ra = .05, dir = Vector3(-.55, .62, .50), sun = Color(1., .93, .82), se = 0.00, e = .05, ibl = .5, hz = Color(.020, .026, .026), fd = .012, amb = Vector3(.10, .098, .092), wet = .8, far = 0},
	{sky = "clouds", ra = .42, dir = Vector3(.50, .60, .45), sun = Color(1., .95, .86), se = 3.38, e = 1.0, hz = Color(.64, .74, .84), fd = .0014, amb = Vector3(.44, .54, .66), wet = .35, far = 1},
	{sky = "belfast", ra = .1, dir = Vector3(-.60, .38, -.30), sun = Color(1., .74, .50), se = 2.88, e = .95, hz = Color(.60, .54, .50), fd = .0019, amb = Vector3(.50, .48, .46), wet = .8, far = 2},
	{sky = "morning", ra = .2, dir = Vector3(.55, .42, .35), sun = Color(1., .88, .74), se = 3.00, e = 1.0, hz = Color(.66, .74, .84), fd = .0015, amb = Vector3(.52, .60, .72), wet = .1, far = 1},
	{sky = "waste", ra = .1, dir = Vector3(-.62, .50, .34), sun = Color(1., .86, .66), se = 3.36, e = 1.0, hz = Color(.82, .68, .54), fd = .0014, amb = Vector3(.60, .52, .46), wet = .05, far = 3},
	{sky = "table2", ra = .0, dir = Vector3(.45, .66, .40), sun = Color(1., .96, .88), se = 3.42, e = 1.08, hz = Color(.60, .78, .90), fd = .0011, amb = Vector3(.46, .60, .72), wet = .3, far = 4},
	{sky = "evening", ra = .35, tint = Color(.78, .66, 1.25), dir = Vector3(-.50, .42, .46), sun = Color(.86, .74, 1.), se = 2.50, e = .85, hz = Color(.42, .30, .62), fd = .0034, amb = Vector3(.42, .40, .70), wet = .5, far = 5, stars = .55, planet = 1., aurora = .8},
	{sky = "dusk", ra = .15, tint = Color(1.16, .80, .62), dir = Vector3(.55, .34, .42), sun = Color(1., .62, .38), se = 2.76, e = .42, ibl = .8, hz = Color(.085, .040, .030), fd = .0032, amb = Vector3(.52, .40, .36), wet = .2, far = 6},
	{sky = "morning", ra = .32, tint = Color(.82, .93, 1.12), dir = Vector3(.45, .36, .55), sun = Color(.86, .92, 1.), se = 2.50, e = .95, hz = Color(.60, .70, .83), fd = .0015, amb = Vector3(.50, .61, .78), wet = .05, far = 1},
	{sky = "belfast", ra = .22, tint = Color(.92, .97, 1.05), dir = Vector3(-.50, .46, .36), sun = Color(1., .86, .70), se = 2.64, e = .95, hz = Color(.58, .60, .63), fd = .0021, amb = Vector3(.48, .51, .56), wet = .75, far = 4},
	{sky = "waste", ra = .1, tint = Color(1.12, .92, .74), dir = Vector3(-.45, .52, .44), sun = Color(1., .80, .54), se = 3.02, e = .95, hz = Color(.78, .55, .35), fd = .0023, amb = Vector3(.62, .50, .40), wet = 0., far = 3}]
## the grade of each world: saturation, contrast, exposure. Tuned by eye against photographs, then made a little richer
const GRADE := [Vector3(1.24, 1.08, 1.26), Vector3(1.12, 1.03, 1.36), Vector3(1.18, 1.08, 1.32), Vector3(1.16, 1.08, 1.33), Vector3(1.16, 1.08, 1.17), Vector3(1.10, 1.08, 1.15),
	Vector3(1.24, 1.07, 1.17), Vector3(1.20, 1.08, 1.33), Vector3(1.12, 1.08, 1.39), Vector3(1.20, 1.11, 1.22), Vector3(1.08, 1.08, 1.33), Vector3(1.08, 1.08, 1.15)]
const NF := 7
var env := Environment.new()
var dome := MeshInstance3D.new()
var dome_m := ShaderMaterial.new()
var sky_m := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var key := ""
var dark := 0.
var murk := 0. ## dust or powder in the air, 0..1
var far := {}
var far_y := {}
var last := []
var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
static var texs := {}

func _ready() -> void:
	dome_m.shader = load("res://shaders/dome.gdshader")
	sky_m.shader = load("res://shaders/skylight.gdshader")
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
	var sk := Sky.new()
	sk.sky_material = sky_m
	sk.radiance_size = Sky.RADIANCE_SIZE_128
	sk.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_COLOR
	env.sky = sk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_sun_scatter = .08
	env.fog_sky_affect = 0.
	# a film-like curve: strong light washes colours out instead of turning them neon
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_agx_white = 8.
	env.tonemap_agx_contrast = 1.55
	env.adjustment_enabled = true
	env.glow_enabled = true
	env.glow_intensity = .4
	env.glow_bloom = .02
	env.glow_hdr_threshold = 1.7
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(sun)
	sun.light_cull_mask = 1
	sun.shadow_enabled = true
	sun.directional_shadow_split_1 = .24
	sun.shadow_bias = .05
	sun.shadow_normal_bias = 1.4

static func tex(n: String) -> Texture2D:
	if not texs.has(n):
		texs[n] = load("res://assets/sky/%s.webp" % n)
	return texs[n]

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
	var hz: Color = L.call("hz")
	var suc: Color = L.call("sun")
	var se: float = L.call("se")
	var e: float = L.call("e")
	var amb: Vector3 = L.call("amb")
	var dir: Vector3 = (A.dir as Vector3).normalized().slerp((B.dir as Vector3).normalized(), k) if k > 0. else (A.dir as Vector3).normalized()
	var tc: Color = (A.get("tint", Color.WHITE) as Color).lerp(B.get("tint", Color.WHITE), k)
	var tn := Vector3(tc.r, tc.g, tc.b)
	var qk := snappedf(k, .125)
	var nk := "%d %d %.3f" % [Z.find(A), Z.find(B), qk]
	if nk != key:
		key = nk
		for p in [["sa", tex(A.sky)], ["sb", tex(B.sky)], ["ra", A.ra], ["rb", B.ra], ["k", qk], ["e", lerpf(A.get("ibl", A.e), B.get("ibl", B.e), qk)], ["tint", tn], ["ground", Vector3(suc.r, suc.g, suc.b) * (se * .06 + e * .10)]]:
			sky_m.set_shader_parameter(p[0], p[1])
	for p in [["sa", tex(A.sky)], ["sb", tex(B.sky)], ["ra", A.ra], ["rb", B.ra], ["k", k], ["e", e], ["tint", tn], ["stars", lerpf(A.get("stars", 0.), B.get("stars", 0.), k)], ["planet", lerpf(A.get("planet", 0.), B.get("planet", 0.), k)], ["aurora", lerpf(A.get("aurora", 0.), B.get("aurora", 0.), k)], ["fogc", Vector3(hz.r, hz.g, hz.b)], ["veil", clampf(murk * .72, 0., .8)], ["disc", clampf(se, 0., 1.)]]:
		dome_m.set_shader_parameter(p[0], p[1])
	for p in [["sa", tex(A.sky)], ["sb", tex(B.sky)], ["ra", A.ra], ["rb", B.ra], ["k", k], ["e", e]]:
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
	var gr: Vector3 = GRADE[a if k > 0. or is_same(A, Z[a]) else b].lerp(GRADE[b], k)
	env.adjustment_saturation = gr.x
	env.adjustment_contrast = gr.y
	env.tonemap_exposure = gr.z * lerpf(1.0, 1.7, dark)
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
		_range(root, "alps", func(h: float, d: float) -> float: return h * .92 - 30. + d * 30., "lichen_rock", Color(.52, .55, .62), Color(.86, .90, .96), Color(.16, .20, .12), 95., .6)
	elif i == 3:
		_range(root, "mesa", func(h: float, d: float) -> float: return h * .62 - 24. + d * 24., "cliff_side", Color(.86, .46, .27), Color.WHITE, Color(.60, .44, .28), 999., .5)
	elif i == 4:
		_range(root, "hills", func(h: float, d: float) -> float: return h * .55 - 62. if d > .3 else -80., "lichen_rock", Color(.34, .38, .32), Color.WHITE, Color(.12, .20, .09), 999., 1.)
	elif i == 5:
		_range(root, "alps", func(h: float, d: float) -> float: return h * 1.15 - 40. + d * 30., "cliff_side", Color(.42, .28, .62), Color(.55, .90, .95), Color(.16, .22, .30), 150., .4)
	elif i == 6:
		_range(root, "alps", func(h: float, d: float) -> float: return h * .8 - 36. + d * 24., "dark_rock", Color(.30, .20, .17), Color(.9, .3, .1), Color(.26, .19, .16), 999., .3, .0003)
	else:
		_range(root, "hills", func(h: float, d: float) -> float: return h * .5 - 34. + d * 10., "lichen_rock", Color(.30, .33, .33), Color.WHITE, Color(.10, .14, .09), 999., 1.)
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
	m.set_shader_parameter("rock", load("res://assets/tex/%s_c.jpg" % rock))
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
