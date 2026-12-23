class_name Atmosphere extends Node3D
## Sky, light, fog, weather, ambience and the distant skyline, cross-faded between dimensions.
## The OpenGL fallback adds light in display space and clips bright ground, so it gets less of it.
var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
var env := Environment.new()
var sky_m := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var fxs := {}
var W: World
var ridge: Array = []
var cur := -1

func _ready() -> void:
	sky_m.shader = load("res://shaders/sky.gdshader")
	var sk := Sky.new()
	sk.sky_material = sky_m
	sk.radiance_size = Sky.RADIANCE_SIZE_32
	sk.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_energy = 1.
	env.fog_sky_affect = 0.
	env.fog_aerial_perspective = 0.
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	env.glow_enabled = true
	env.glow_intensity = .7
	env.glow_bloom = .04
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(sun)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 75.
	sun.directional_shadow_split_1 = .25
	sun.shadow_bias = .06
	sun.shadow_normal_bias = 1.4
	sun.shadow_opacity = .85
	for k in ["snow", "leaves", "sand", "spores", "embers"]:
		var p := FX.make({snow = 420, leaves = 110, sand = 300, spores = 150, embers = 180}[k], 3.2, {snow = .16, leaves = .22, sand = .5, spores = .2, embers = .14}[k], k in ["spores", "embers"])
		var m: ParticleProcessMaterial = p.process_material
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(17, 11, 34)
		m.spread = 25.
		var cols: Array = {snow = [Color(1, 1, 1, .85), Vector3(-2, -5, 0)], leaves = [Color(.62, .72, .22, .9), Vector3(1.5, -2, 0)], sand = [Color(.95, .78, .52, .22), Vector3(9, -.3, 2)], spores = [Color(.35, 1, .85, .8), Vector3(0, .8, 0)], embers = [Color(1, .5, .12, .95), Vector3(1, 3, 0)]}[k]
		m.direction = cols[1].normalized()
		m.initial_velocity_min = cols[1].length() * .6
		m.initial_velocity_max = cols[1].length() * 1.3
		m.gravity = Vector3.ZERO
		m.scale_min = .5
		m.scale_max = 1.5
		m.color_ramp = FX.ramp(Color(cols[0], 0), cols[0], Color(cols[0], 0))
		m.turbulence_enabled = false
		p.emitting = false
		add_child(p)
		fxs[k] = p
	for k in 3:
		ridge.append(_ridge(k))

## 0 peaks, 1 skyline, 2 mesas/dunes : a full 3D ring that follows the player
func _ridge(k: int) -> MeshInstance3D:
	var b := MB.new()
	var n := FastNoiseLite.new()
	n.seed = k + 5
	n.frequency = .9
	var r := RandomNumberGenerator.new()
	r.seed = k
	if k == 1:
		for i in 90:
			var a := TAU * i / 90. + r.randf() * .05
			var R := r.randf_range(400., 560.)
			var w := r.randf_range(22., 44.)
			b.box(Vector3(cos(a) * R, -30, sin(a) * R), Vector3(w, 60. + pow(r.randf(), 2.) * 190., w), Color(1, 1, 1), Basis(Vector3.UP, -a))
	else:
		var N := 140
		var rows := 6
		for q in rows:
			for i in N + 1:
				var a := TAU * (i % N) / N
				var f := q / float(rows - 1)
				var R := lerpf(330., 620., f)
				var h := absf(n.get_noise_3d(cos(a) * 3., sin(a) * 3., q * .13)) * 2.
				var y := -25. + pow(sin(f * PI * .62), 1.3) * ((60. + 250. * h) if k == 0 else (30. + 70. * smoothstep(.25, .4, h) + 40. * h))
				b.vert(Vector3(cos(a) * R, y, sin(a) * R), Color.WHITE.lerp(Color(.45, .5, .6), clampf(1.1 - y / 190., 0, 1)) if k == 0 else Color(.8, .7, .6), Vector2(a * 40., f * 20.))
		for q in rows - 1:
			for i in N:
				var a := q * (N + 1) + i
				var c := a + N + 1
				b.tri(a, a + 1, c)
				b.tri(a + 1, c + 1, c)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.
	m.disable_fog = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic_specular = 0.
	var mi := MeshInstance3D.new()
	mi.mesh = b.commit(ArrayMesh.new(), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2000.
	add_child(mi)
	return mi

func update(s: float, at: Vector3, fog_mul: float, storm: float) -> void:
	var t := W.biome_at(s + 45.)
	var A: Dictionary = Biomes.D[t[0]]
	var B: Dictionary = Biomes.D[t[1]]
	var k: float = t[2]
	var L := func(n: String): return lerp(A[n], B[n], k)
	var hor: Color = L.call("hor")
	var top: Color = L.call("top")
	var fog: Color = L.call("fog")
	var suc: Color = L.call("sun")
	var night: float = L.call("night")
	sky_m.set_shader_parameter("top", top)
	sky_m.set_shader_parameter("hor", hor.lerp(fog, clampf(storm, 0, .9)))
	sky_m.set_shader_parameter("sunc", suc)
	for n in ["clouds", "stars", "aurora", "planet"]:
		sky_m.set_shader_parameter(n, L.call(n))
	RenderingServer.global_shader_parameter_set("sky_top", top)
	RenderingServer.global_shader_parameter_set("sky_hor", hor)
	RenderingServer.global_shader_parameter_set("sun_col", suc)
	RenderingServer.global_shader_parameter_set("night", night)
	sun.light_color = suc
	sun.light_energy = L.call("sun_e") * (1. - storm * .5) * (.62 if compat else 1.)
	var a: Vector2 = L.call("sun_a")
	sun.rotation_degrees = Vector3(a.x, 180. + a.y if false else a.y * 2.6, 0)
	env.ambient_light_color = L.call("amb")
	env.ambient_light_energy = L.call("amb_e") * (.72 if compat else 1.)
	env.fog_light_color = fog
	env.fog_density = L.call("fd") * fog_mul
	for n in fxs:
		var on: float = (1. - k if A.weather == n else 0.) + (k if B.weather == n and t[1] != t[0] else 0.) + (storm if n == "sand" else 0.)
		var p: GPUParticles3D = fxs[n]
		p.emitting = on > .05
		p.amount_ratio = clampf(on, .05, 1.)
		p.position = at + Vector3(0, 6, -22)
	var kinds := [0, 1, 0, 2, -1, 2, 0]
	for i in 3:
		var v: float = (1. - k if kinds[t[0]] == i else 0.) + (k if kinds[t[1]] == i and t[1] != t[0] else 0.)
		if t[0] == t[1]:
			v = 1. if kinds[t[0]] == i else 0.
		(ridge[i] as Node3D).visible = v > .02
		(ridge[i] as Node3D).position = Vector3(at.x, W.Y(s) * .3 - 170. * (1. - v), at.z)
		if v > .02:
			((ridge[i] as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = (L.call("rc") as Color).lerp(fog, .74)
	Sfx.ambience(A.amb_snd, B.amb_snd, k, storm)
