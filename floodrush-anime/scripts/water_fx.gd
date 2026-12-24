class_name WaterFX extends Node3D
## Wake ribbon, bow spray, landing splashes, drips, glass and debris: everything the tube does to the water.
var P: PlayerTube
var W: WorldGen
var wake := MeshInstance3D.new()
var am := ArrayMesh.new()
var mat := ShaderMaterial.new()
var tr: Array = [] ## [s, x, h, strength, time]
var acc := 0.
var fresh := 1. ## the wake builds up again after a landing
var spray: GPUParticles3D
var mist: GPUParticles3D
var bits: Array = [] ## flying props [node, velocity, spin, life]
var streaks: GPUParticles3D
var leaves: GPUParticles3D

func setup(p: PlayerTube, w: WorldGen) -> void:
	P = p
	W = w
	mat.shader = load("res://shaders/wake.gdshader")
	mat.set_shader_parameter("foam_t", Mats.tex("foam"))
	mat.render_priority = -5
	wake.mesh = am
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.extra_cull_margin = 200.
	add_child(wake)
	spray = _jet(130, .55, .10, 20., 3.2, 6.5)
	mist = _jet(40, .8, .55, 30., 1.0, 2.6, .20)
	streaks = _jet(46, .5, .05, 6., 0., 1., .5)

## what drifts through the air of each place: kind, two colour pairs, width and height of a piece, speed, fall
const AIR := {
	0: [0, "ffb8d1", "ff6b99", "ffb8d1", "ff6b99", .13, .085, 1.6, -.45], 1: [5, "fff3a0", "9fe860", "c8fff0", "9fe860", .07, .047, .5, .05], 2: [0, "ffc4d8", "ff86ac", "9fdc5a", "5fae3f", .14, .09, 1.6, -.45],
	3: [4, "ffe08a", "ff7a2a", "ffc060", "ff7a2a", .06, .04, 1.2, .35], 4: [3, "ffffff", "e6f0ff", "ffffff", "e6f0ff", .085, .057, 1.1, -.8], 5: [2, "ff6a3a", "d83a24", "ffb03a", "e8862a", .20, .20, 1.8, -.5],
	6: [0, "ffffff", "e8f2ff", "ff8a9a", "ff5a6e", .11, .08, 2.2, -.25], 7: [5, "d8fffb", "3fe0d8", "f6c8ff", "3fe0d8", .10, .067, .6, .12], 8: [4, "fff0a0", "ff6a1a", "ffc050", "ff6a1a", .085, .057, 1.6, .6],
	9: [3, "ffffff", "e6f0ff", "ffffff", "e6f0ff", .085, .057, 2.0, -.8], 10: [0, "ffb8d1", "ff6b99", "ffd9e6", "ff8fb2", .13, .085, 2.0, -.45], 11: [6, "ffe9b8", "f2c67c", "ffdf9c", "f2c67c", .045, .03, 3.2, -.1]}
var air_z := -1

func petals(on: bool, zone: int, dark: float) -> void:
	if leaves == null:
		leaves = FX.make(110, 5., .11, false)
		var q := QuadMesh.new()
		var pm := ShaderMaterial.new()
		pm.shader = load("res://shaders/petal.gdshader")
		q.material = pm
		leaves.draw_pass_1 = q
		var m: ParticleProcessMaterial = leaves.process_material
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(11, 4, 16)
		m.direction = Vector3(1, -.3, .3)
		m.spread = 25.
		m.scale_min = .6
		m.scale_max = 1.3
		leaves.preprocess = 3.
		add_child(leaves)
	var here := (dark > .5) == (zone == 1)
	if here and air_z != zone:
		air_z = zone
		var a: Array = AIR[zone]
		var q: QuadMesh = leaves.draw_pass_1
		q.size = Vector2(a[5], a[6])
		var pm: ShaderMaterial = q.material
		pm.set_shader_parameter("kind", a[0])
		for i in 4:
			pm.set_shader_parameter(["a0", "a1", "b0", "b1"][i], Color(a[1 + i] as String))
		pm.set_shader_parameter("bright", 1.5)
		var m: ParticleProcessMaterial = leaves.process_material
		m.initial_velocity_min = a[7] * .5
		m.initial_velocity_max = a[7] * 1.5
		m.gravity = Vector3(.1, a[8], 0)
		if on:
			leaves.restart()
	leaves.emitting = on and here
	if here:
		leaves.position = P.position + W.T.frame(P.s, 0, 0).basis * Vector3(0, 4., -13.)

func _jet(n: int, life: float, size: float, spread: float, v0: float, v1: float, a := .85) -> GPUParticles3D:
	var q := FX.make(n, life, size, false)
	var m: ParticleProcessMaterial = q.process_material
	m.direction = Vector3(0, 1, .9)
	m.spread = spread
	m.initial_velocity_min = v0
	m.initial_velocity_max = v1
	m.gravity = Vector3(0, -11, 0)
	m.scale_min = .4
	m.scale_max = 1.5
	m.scale_curve = FX.curve(.7, 1.1, 1.3)
	m.color_ramp = FX.ramp(Color(.93, .97, 1, a), Color(.90, .95, 1, a * .6), Color(.9, .95, 1, 0))
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = .58
	m.emission_ring_inner_radius = .50
	m.emission_ring_height = .05
	q.emitting = false
	add_child(q)
	return q

func reset() -> void:
	tr.clear()
	for b in bits:
		b[0].queue_free()
	bits.clear()
	am.clear_surfaces()

func splash(v: float) -> void:
	var at := P.position + Vector3(0, .1, 0)
	var k := clampf(v / 9., .25, 1.6)
	FX.burst(self, at, Color(.92, .96, 1, .9), int(60 * k), 3.5 + v * .45, .13, false, .75, -13.)
	FX.burst(self, at, Color(1, 1, 1, .85), int(14 * k), 2.6 + v * .25, .42, false, .7, -6.)
	if v > 5.: # a crown of drops thrown high
		FX.burst(self, at, Color(.96, .99, 1, .95), int(26 * k), 5. + v * .55, .20, false, .95, -14.)

func shatter(b: WorldGen.Box) -> void:
	if b.node == null:
		return
	var o := b.node.global_transform
	b.node.queue_free()
	b.node = null
	var pool := ["glass", "frost"]
	for i in int(70 * Perf.particles) + 12:
		var g := Geo.new()
		var r := randf_range(.08, .34)
		var a := randf() * 6.
		var p0 := Vector3(cos(a), sin(a), 0) * r
		var p1 := Vector3(cos(a + 2.), sin(a + 2.), 0) * r * randf_range(.5, 1.)
		var p2 := Vector3(cos(a + 4.1), sin(a + 4.1), 0) * r
		g.quad("frosted" if i % 4 else "frame", p0, p1, p2, (p0 + p2) * .55, Color(.75, .74, .7), Color(.75, .74, .7))
		var m := MeshInstance3D.new()
		m.mesh = g.commit()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var lp := Vector3(randf_range(-2.6, 2.6), randf_range(.2, 3.4), 0)
		m.global_position = o * lp
		var f := -W.T.frame(P.s, 0, 0).basis.z
		var near := 1. - clampf(absf(lp.x - P.x) / 3.5, 0., .8)
		_toss(m, f * (P.vs * randf_range(.45, 1.15) * near + 2.) + Vector3(randf_range(-3, 3), randf_range(-.5, 4.5), randf_range(-3, 3)), 1.5)
	FX.burst(self, P.position + Vector3(0, .8, 0), Color(.9, .97, 1, .8), 50, 9., .07, false, .8, -12.)
	pool.clear()

func toss_prop(b: WorldGen.Box) -> void:
	if b.node == null:
		return
	var n := b.node
	b.node = null
	var g := n.global_transform
	n.get_parent().remove_child(n)
	add_child(n)
	n.global_transform = g
	var F := W.T.frame(P.s, 0, 0).basis
	var side := signf((b.x0 + b.x1) * .5 - P.x)
	_toss(n, -F.z * (P.vs * randf_range(.9, 1.2)) + F.x * side * randf_range(2., 5.) + Vector3(0, randf_range(3.5, 6.5), 0), 2.2)

func _toss(n: Node3D, v: Vector3, life: float) -> void:
	bits.append([n, v, Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), life, P.s])

func update(dt: float) -> void:
	var q := W.sec_at(P.s)
	var wet := not P.air and P.alive and (not P.ride or P.ride_wet)
	var sp := clampf(P.vs / 22., 0., 1.4)
	for e in [spray, mist]:
		e.position = P.position + Vector3(0, .06, 0)
		e.rotation.y = P.rotation.y
		e.emitting = wet and P.vs > 6.
		e.amount_ratio = clampf(sp * .7 + absf(P.vx) * .05 + (.4 if P.boosting else 0.), .15, 1.)
	streaks.position = P.position + Vector3(0, .3, 0)
	streaks.emitting = P.air and P.alive
	acc += dt
	if wet and (acc > .05 or tr.is_empty()):
		acc = 0.
		fresh = 0. if tr.is_empty() or tr[-1][3] <= 0. else minf(fresh + .2, 1.)
		tr.append([P.s, P.x, P.h, maxf(clampf(.55 + sp * .5 + (.35 if P.boosting else 0.), 0., 1.3) * fresh, .02), W.time])
	elif not wet and not tr.is_empty() and tr[-1][3] > 0.:
		tr.append([P.s, P.x, P.h, 0., W.time])
	var LIFE := 1.15
	while tr.size() > 2 and W.time - tr[0][4] > LIFE:
		tr.pop_front()
	am.clear_surfaces()
	if tr.size() > 2:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var u := PackedVector2Array()
		var u2 := PackedVector2Array()
		var c := PackedColorArray()
		var ix := PackedInt32Array()
		var S := tr.duplicate()
		if wet:
			S.append([P.s + .12, P.x, P.h, tr[-1][3], W.time])
		const M := 8
		for i in S.size():
			var e: Array = S[i]
			var age: float = (W.time - e[4]) / LIFE
			var w := .66 + age * 1.25
			if e.size() < 10: # the track under a point of the wake never changes
				var sc := W.sec_at(e[0])
				var o := W.T.pos(e[0], 0., 0.)
				e.append_array([sc if sc.shape != "flat" or sc.g0 < INF else null, W.T.y(e[0]), o + Vector3(W.T.ox, W.T.oy, W.T.oz), W.T.pos(e[0], 1., 0.) - o, sc.depth > .3])
			var dep: bool = e[9]
			var at := Vector3(e[7].x - W.T.ox, -W.T.oy, e[7].z - W.T.oz)
			var side: Vector3 = e[8]
			for j in M + 1:
				var a := j / float(M)
				var xx: float = e[1] + (a * 2. - 1.) * w
				var g: float = e[6] if e[5] == null else e[6] + (e[5] as WorldGen.Sec).off(e[0], xx)
				var hy: float = g if absf(g - e[2]) < .9 else e[2]
				if dep:
					hy += WorldGen.wave(e[0], xx, W.time)
				v.append(Vector3(at.x + side.x * xx, at.y + hy + (.075 if dep else .035), at.z + side.z * xx))
				n.append(Vector3.UP)
				u.append(Vector2(a, age))
				u2.append(Vector2(0, fmod(e[0], 1000.)))
				c.append(Color(minf(e[3], 1.) * smoothstep(0., 2., float(i)), 0, 0))
		for i in S.size() - 1:
			if S[i][3] <= 0. or S[i + 1][0] - S[i][0] > 4.:
				continue
			for j in M:
				var a := i * (M + 1) + j
				ix.append_array([a, a + M + 1, a + 1, a + 1, a + M + 1, a + M + 2])
		if ix.size() > 0:
			var A := []
			A.resize(Mesh.ARRAY_MAX)
			A[Mesh.ARRAY_VERTEX] = v
			A[Mesh.ARRAY_NORMAL] = n
			A[Mesh.ARRAY_TEX_UV] = u
			A[Mesh.ARRAY_TEX_UV2] = u2
			A[Mesh.ARRAY_COLOR] = c
			A[Mesh.ARRAY_INDEX] = ix
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
			am.surface_set_material(0, mat)
	mat.set_shader_parameter("open", 1. - q.dark * .9)
	mat.set_shader_parameter("deep", 1. if q.depth > .3 else .35)
	var ly := 2 if q.dark > .5 else 1
	if wake.layers != ly:
		wake.layers = ly
		for m in P.model.find_children("*", "GeometryInstance3D", true, false):
			m.layers = ly
	for i in range(bits.size() - 1, -1, -1):
		var b: Array = bits[i]
		b[3] -= dt
		var nd: Node3D = b[0]
		b[1].y -= 14. * dt
		nd.position += b[1] * dt
		var ax: Vector3 = b[2]
		if ax.length() > .01:
			nd.rotate(ax.normalized(), ax.length() * dt)
		var fl := W.ground(P.s, clampf(P.x, -3, 3)) - W.T.oy
		if nd.position.y < fl + .05 and nd.position.y > fl - 1. and b[1].y < 0.:
			b[1] *= .45
			b[1].y = absf(b[1].y) * .5
			b[2] *= .5
		if b[3] < 0.:
			nd.queue_free()
			bits.remove_at(i)
