class_name Atmosphere extends Node3D
## Sky, light, weather, ambience and distant landscape, cross-faded between dimensions and times of day.
## Light and reflections come from the same captured sky that is on screen.
var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
var env := Environment.new()
var dome := MeshInstance3D.new()
var dome_m := ShaderMaterial.new()
var sky_m := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var fxs := {}
var W: World
var ridge: Array = []
var sky_key := ""
var flash := 0.
var flash_t := 4.
var birds: MultiMeshInstance3D
var bird_a := 0.
const AMOUNT := {snow = 1100, leaves = 60, sand = 260, spores = 90, embers = 150, rain = 1100, dust = 40}
const RIDGE := [0, 1, 2, 3, 4, 5, 6]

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
	env.fog_light_energy = 1.
	env.fog_sun_scatter = .12
	env.fog_sky_affect = 0.
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.
	env.tonemap_exposure = 1.05
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.06
	env.glow_enabled = true
	env.glow_intensity = .45
	env.glow_bloom = .02
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(sun)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 75.
	sun.directional_shadow_split_1 = .22
	sun.shadow_bias = .05
	sun.shadow_normal_bias = 1.2
	sun.shadow_opacity = .95
	for k: String in AMOUNT:
		_weather(k)
	_birds()

func _weather(k: String) -> void:
	var p := FX.make(AMOUNT[k], {rain = .55, snow = 1.5, dust = 3.}.get(k, 1.8), {snow = .24, leaves = .16, sand = .7, spores = .18, embers = .17, rain = 1., dust = 5.}[k], k in ["spores", "embers"])
	var m: ParticleProcessMaterial = p.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = {snow = Vector3(12, 7, 24), rain = Vector3(9, 6, 16)}.get(k, Vector3(17, 11, 34))
	m.spread = 12. if k == "rain" else 25.
	var cols: Array = {snow = [Color(.95, .97, 1, .9), Vector3(-3, -5, 0)], leaves = [Color(.42, .34, .12, 1), Vector3(1.5, -2, 0)], sand = [Color(.80, .64, .44, .16), Vector3(9, -.3, 2)], spores = [Color(.55, .95, .85, .55), Vector3(0, .8, 0)], embers = [Color(1, .5, .12, .95), Vector3(1, 3, 0)], rain = [Color(.78, .85, .93, .42), Vector3(-3, -27, 0)], dust = [Color(.70, .58, .42, .07), Vector3(2.5, .2, 0)]}[k]
	m.direction = cols[1].normalized()
	m.initial_velocity_min = cols[1].length() * .7
	m.initial_velocity_max = cols[1].length() * 1.3
	m.gravity = Vector3.ZERO
	m.scale_min = .5
	m.scale_max = 1.5
	var g := Gradient.new()
	g.set_color(0, Color(cols[0], 0))
	g.set_color(1, Color(cols[0], 0))
	g.add_point(.06, cols[0]) # the rider crosses the whole volume in a second or two, so weather must appear at once
	g.add_point(.8, cols[0])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	m.turbulence_enabled = false
	if k == "rain":
		m.spread = 2.
		var q := QuadMesh.new()
		q.size = Vector2(.034, 1.7)
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.vertex_color_use_as_albedo = true
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		sm.billboard_keep_scale = true
		q.material = sm
		p.draw_pass_1 = q
		m.scale_min = .8
	elif k == "leaves":
		var q := QuadMesh.new()
		q.size = Vector2(.06, .04)
		var sm := StandardMaterial3D.new()
		sm.vertex_color_use_as_albedo = true
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.material = sm
		p.draw_pass_1 = q
		m.angular_velocity_min = -220.
		m.angular_velocity_max = 220.
		m.particle_flag_rotate_y = false
		p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
		m.turbulence_enabled = true
		m.turbulence_noise_strength = 2.
	p.emitting = false
	add_child(p)
	fxs[k] = p

## a loose flock circling far off
func _birds() -> void:
	var b := MB.new()
	var c := Color(.05, .05, .06)
	for s in [-1., 1.]:
		var a := b.vert(Vector3(0, 0, -.18), c)
		b.vert(Vector3(0, 0, .2), c)
		b.sway = 1.
		b.vert(Vector3(s * .55, .05, .05), c)
		b.sway = 1.6
		b.vert(Vector3(s * 1.15, 0, .28), c)
		b.sway = 0.
		b.tri(a, a + 1, a + 2)
		b.tri(a + 2, a + 1, a + 3)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; render_mode cull_disabled, unshaded; void vertex(){ float p=float(INSTANCE_ID)*1.7; VERTEX.y += sin(TIME*(7.0+fract(p*0.37)*3.0)+p)*UV2.x*0.42*step(-0.35,sin(TIME*0.7+p)); } void fragment(){ ALBEDO=COLOR.rgb; }"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = b.commit(ArrayMesh.new(), m)
	mm.instance_count = 22
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for i in 22:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf_range(-.3, .3)).scaled(Vector3.ONE * r.randf_range(.8, 1.3)), Vector3(r.randfn(0, 7.), r.randfn(0, 2.4), r.randfn(0, 9.))))
	birds = MultiMeshInstance3D.new()
	birds.multimesh = mm
	birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(birds)

## Eroded mountain ring from a baked heightfield (180 degrees, used twice). `f` reshapes the height.
func _range_mesh(n: String, f: Callable, r0 := 200., depth := 1000.) -> ArrayMesh:
	var h := FileAccess.get_file_as_bytes("res://assets/far/far_%s.bin" % n).to_float32_array()
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	const C := 256
	const R := 33
	var rows := []
	for q in R:
		if q < 25 or q % 2 == 0:
			rows.append(q)
	for q: int in rows:
		for i in C * 2 + 1:
			var a := PI * i / C
			var rad := r0 + depth * q / 32.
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
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	return m

func _ridge(k: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	if k == 1:
		return _skyline(root)
	var P: Array = [
		["alps", func(h: float, d: float) -> float: return h * .92 - 26. + d * 30., "lichen_rock", Color(.52, .55, .62), Color(.86, .90, .96), Color(.3, .3, .3), 95., 0.],
		[],
		["hills", func(h: float, d: float) -> float: return h * 1.25 - 24. + d * 26., "aerial_rocks_02", Color(.42, .42, .36), Color.WHITE, Color(.10, .16, .06), 999., 1.],
		["mesa", func(h: float, d: float) -> float: return h * 1.05 - 20. + d * 14., "cliff_side", Color(.78, .50, .34), Color.WHITE, Color(.72, .54, .36), 999., 1.],
		["hills", func(h: float, d: float) -> float: return h * 1.7 - 128. - d * 10., "aerial_rocks_02", Color(.46, .44, .38), Color.WHITE, Color(.13, .19, .08), 999., 1.],
		["mesa", func(h: float, d: float) -> float: return pow(h / 185., 1.6) * 330. - 20. + d * 14., "aerial_ground_rock", Color(.50, .38, .44), Color.WHITE, Color(.34, .24, .32), 999., .6],
		["alps", func(h: float, d: float) -> float: return h * .75 - 26. + d * 20., "dark_rock", Color(.16, .13, .13), Color.WHITE, Color(.10, .07, .07), 999., .5]][k]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/far.gdshader")
	m.set_shader_parameter("tn", load("res://assets/ground/far_%s_n.jpg" % P[0]))
	m.set_shader_parameter("rock", load("res://assets/ground/%s_c.jpg" % P[2]))
	for q in [["rock_col", P[3]], ["top_col", P[4]], ["low_col", P[5]], ["snow_h", P[6]], ["veg", P[7]]]:
		m.set_shader_parameter(q[0], q[1])
	var mi := MeshInstance3D.new()
	mi.mesh = _range_mesh(P[0], P[1])
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 3000.
	root.add_child(mi)
	if k == Biomes.OCEAN and W:
		var b := MB.new()
		var N := 48
		for q in 4:
			for i in N + 1:
				var a := TAU * i / N
				var R: float = [150., 320., 700., 1600.][q]
				b.vert(Vector3(sin(a) * R, -3.4, -cos(a) * R), Color(1, 1, 1), Vector2(sin(a) * R, cos(a) * R))
		for q in 3:
			for i in N:
				var a := q * (N + 1) + i
				b.tri(a, a + N + 1, a + 1)
				b.tri(a + 1, a + N + 1, a + N + 2)
		var sea := MeshInstance3D.new()
		sea.mesh = b.commit(ArrayMesh.new(), W.sea_mat())
		sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sea.extra_cull_margin = 3000.
		root.add_child(sea)
	return root

## real building models out to 800 m instead of a painted skyline
func _skyline(root: Node3D) -> Node3D:
	var r := RandomNumberGenerator.new()
	r.seed = 8
	Props.get_lo("tower", 0)
	var nv: int = Props.lo["tower"].size()
	for vi in nv:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = Props.get_lo("tower", vi)
		mm.instance_count = 200 / nv
		for i in mm.instance_count:
			var a := r.randf() * TAU
			var R := lerpf(210., 820., sqrt(r.randf()))
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randi() % 4 * PI / 2.).scaled(Vector3(1, r.randf_range(.45, 1.15) + (R - 210.) / 900., 1)), Vector3(cos(a) * R, -6, sin(a) * R)))
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(r.randf(), 0, 0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return root

func _g(n: String, v: Variant) -> void:
	RenderingServer.global_shader_parameter_set(n, v)

func _look(A: Dictionary, B: Dictionary, k: float, gc: Color, storm: float) -> void:
	var L := func(n: String): return lerp(A[n], B[n], k)
	var f := clampf(flash, 0., 1.)
	var hz: Color = L.call("hz")
	var top: Color = L.call("top")
	var suc: Color = L.call("sun")
	var se: float = L.call("sun_e") * (1. - storm * .6)
	var tint: Color = L.call("tint")
	var dir: Vector3 = (A.dir as Vector3).slerp(B.dir, k) if k > .001 else A.dir
	hz = hz.lerp(Color(.80, .58, .36), storm * .8)
	var amb: float = L.call("amb")
	var ek: float = L.call("e")
	# the image-based light only re-renders when it has visibly changed
	var qk := snappedf(k, .125)
	var key := "%s|%s|%.3f|%.1f" % [A.sky, B.sky, qk + (0. if A.sky != B.sky or A.e != B.e else 0.), snappedf(storm, .25)]
	key += str(A.e) + str(B.e) + str(A.ra)
	if key != sky_key:
		sky_key = key
		var ground := Color(gc.r * suc.r, gc.g * suc.g, gc.b * suc.b) * (se * .20 + ek * .22)
		for p in [["sa", tex(A.sky)], ["sb", tex(B.sky)], ["ra", A.ra], ["rb", B.ra], ["k", qk], ["e", lerpf(A.e * A.amb, B.e * B.amb, qk)], ["tint", Vector3(tint.r, tint.g, tint.b)], ["ground", Vector3(ground.r, ground.g, ground.b)]]:
			sky_m.set_shader_parameter(p[0], p[1])
	for p in [["sa", tex(A.sky)], ["sb", tex(B.sky)], ["ra", A.ra], ["rb", B.ra], ["k", k], ["e", ek], ["tint", Vector3(tint.r, tint.g, tint.b)], ["fogc", Vector3(hz.r, hz.g, hz.b)], ["veil", clampf(L.call("veil") + storm * .8, 0., 1.)], ["stars", L.call("stars")], ["aurora", L.call("aurora")], ["planet", L.call("planet")], ["disc", L.call("disc") * (1. - storm)], ["flash", f], ["drift", L.call("wind")]]:
		dome_m.set_shader_parameter(p[0], p[1])
	_g("sky_top", top.linear_to_srgb())
	_g("sky_hor", hz.linear_to_srgb())
	_g("haze", hz.linear_to_srgb())
	_g("sun_col", suc)
	_g("sun_dir", dir)
	_g("sun_e", se)
	for n in ["night", "wet", "wind", "snowfall"]:
		_g(n, L.call(n))
	sun.light_color = suc.lerp(Color(.8, .87, 1), f)
	sun.light_energy = (se + f * 2.2) * (.75 if compat else 1.)
	sun.look_at_from_position(Vector3.ZERO, -dir)
	env.ambient_light_energy = 1. + f * .8
	env.fog_light_color = hz.linear_to_srgb()

static var texs := {}
static func tex(n: String) -> Texture2D:
	if not texs.has(n):
		texs[n] = load("res://assets/sky/%s.webp" % n)
	return texs[n]

func follow(p: Vector3) -> void:
	dome.position = p

func still(n: String) -> void:
	var a := Looks.of(n)
	_look(a, a, 0., Color(.25, .24, .2), 0.)
	env.fog_density = a.fd * .3
	birds.visible = false

func update(s: float, at: Vector3, fog_mul: float, storm: float) -> void:
	var t := W.biome_at(s + 45.)
	var l := W.look_at_s(s + 45.)
	var A := Looks.of(l[0])
	var B := Looks.of(l[1])
	var BA: Dictionary = Biomes.D[t[0]]
	var BB: Dictionary = Biomes.D[t[1]]
	var k: float = t[2]
	var dt := get_process_delta_time()
	flash = move_toward(flash, 0., dt * 3.2)
	var li := lerpf(A.light, B.light, k)
	if li > .2:
		flash_t -= dt * li
		if flash_t <= 0.:
			flash_t = randf_range(3., 9.)
			flash = 1.
			var a := randf_range(-.45, .45)
			dome_m.set_shader_parameter("fdir", Vector3(sin(a), .22, -cos(a)))
			get_tree().create_timer(randf_range(.4, 1.6)).timeout.connect(func() -> void: Sfx.play("explosion", -13, .42))
		elif flash > .3 and flash < .45 and randf() < .3:
			flash = .85
	_look(A, B, k, (BA.gc as Color).lerp(BB.gc, k), storm)
	env.fog_density = lerpf(A.fd, B.fd, k) * fog_mul
	follow(at)
	for n: String in fxs:
		var on := 0.
		for q in [[BA, A, 1. - k], [BB, B, k]]:
			if q[1].weather == n:
				on += q[1].w * q[2]
			elif q[0].weather == n and q[1].weather == "":
				on += q[2] * .45
		on = maxf(on, storm if n == "sand" else 0.)
		var p: GPUParticles3D = fxs[n]
		p.emitting = on > .05
		p.amount_ratio = clampf(on, .05, 1.)
		p.position = at + (Vector3(0, 9, -20) if n == "rain" else Vector3(0, 5, -34))
	var yb := 0.
	for i in 6:
		yb += W.Y(s + i * 120. - 100.) / 6.
	for i in 7:
		var v: float = (1. - k if t[0] == i else 0.) + (k if t[1] == i else 0.)
		if v > .02 and ridge.size() <= i:
			while ridge.size() <= i:
				ridge.append(null)
		if v > .02 and ridge[i] == null:
			ridge[i] = _ridge(i)
		if ridge.size() > i and ridge[i]:
			var n: Node3D = ridge[i]
			n.visible = v > .02
			var sea := i == Biomes.OCEAN
			n.position = Vector3(at.x, (W.Y(s) if sea else yb) - (60. if i != 1 else 140.) * (1. - v) * (1. if not sea else .2), at.z)
	bird_a += dt * .06
	birds.visible = lerpf(A.birds, B.birds, k) > .5 and storm < .3
	birds.position = at + Vector3(sin(bird_a) * 46. - 6., 34. + sin(bird_a * 1.7) * 7., -120. + cos(bird_a) * 40.)
	birds.rotation.y = -bird_a + PI * .5
	Sfx.ambience(BA.amb_snd, BB.amb_snd, k, maxf(storm, lerpf(A.light, B.light, k) * .7))

## build the first ranges up front so nothing is generated mid-run
func warm() -> void:
	for i in 7:
		if ridge.size() <= i:
			ridge.append(null)
		if ridge[i] == null:
			ridge[i] = _ridge(i)
			ridge[i].visible = false
