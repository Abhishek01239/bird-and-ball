class_name FX extends RefCounted
## Particle and glow helpers shared by weather, creatures and the player.
static var quad_mats := {}

static func dot(add := true) -> StandardMaterial3D:
	if quad_mats.has(add):
		return quad_mats[add]
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, .95))
	g.set_color(1, Color(1, 1, 1, 0))
	for q in [[.2, .62], [.4, .30], [.6, .11], [.8, .025]]:
		g.add_point(q[0], Color(1, 1, 1, q[1]))
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(.5, .5)
	tx.fill_to = Vector2(1, .5)
	tx.width = 64
	tx.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tx
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.disable_fog = add
	if not add:
		m.albedo_texture = load("res://assets/tex/spray.png")
		m.particles_anim_h_frames = 2
		m.particles_anim_v_frames = 2
		m.particles_anim_loop = false
	quad_mats[add] = m
	return m

static func make(n: int, life: float, size: float, add := true) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(4, int(n * Perf.particles))
	p.lifetime = life
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = dot(add)
	p.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	if not add:
		pm.anim_offset_max = 1.
		pm.angle_min = -180.
		pm.angle_max = 180.
	p.process_material = pm
	p.visibility_aabb = AABB(Vector3(-80, -60, -160), Vector3(160, 120, 320))
	return p

## board exhaust and other tiny additive jets keep a low alpha so they never clip to white
static func ramp(a: Color, b: Color, c: Color) -> GradientTexture1D:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, c)
	g.add_point(.4, b)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t

static func curve(a: float, b: float, c: float) -> CurveTexture:
	var k := Curve.new()
	k.max_value = 4.
	k.add_point(Vector2(0, a))
	k.add_point(Vector2(.4, b))
	k.add_point(Vector2(1, c))
	var t := CurveTexture.new()
	t.curve = k
	return t

## breath jet along -Z
static func stream(col: Color, cold := false) -> GPUParticles3D:
	var p := make(150, .75, 2.2)
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3(0, 0, -1)
	m.spread = 7
	m.initial_velocity_min = 36
	m.initial_velocity_max = 46
	m.gravity = Vector3(0, -5 if cold else 4, 0)
	m.scale_curve = curve(.25, 1.1, 2.4)
	m.color_ramp = ramp(Color(1, 1, .85, .9), Color(col, .75), Color(col.darkened(.6), 0))
	p.emitting = false
	p.top_level = true
	return p

static func burst(par: Node, at: Vector3, col: Color, n := 40, speed := 9., size := .5, add := true, life := .9, grav := -12.) -> void:
	var p := make(n, life, size, add)
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3.UP
	m.spread = 75
	m.initial_velocity_min = speed * .3
	m.initial_velocity_max = speed
	m.gravity = Vector3(0, grav, 0)
	m.scale_min = .5
	m.scale_max = 1.6
	m.scale_curve = curve(.6, 1.1, .2)
	m.color_ramp = ramp(Color(col.lightened(.2), col.a * .75), Color(col, col.a * .5), Color(col, 0))
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = size
	p.one_shot = true
	p.explosiveness = .95
	par.add_child(p)
	p.global_position = at
	p.emitting = true
	par.get_tree().create_timer(life + .4).timeout.connect(p.queue_free)

static func glow(mode: int, col: Color, mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/fx.gdshader")
	s.set_shader_parameter("mode", mode)
	s.set_shader_parameter("col", col)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
