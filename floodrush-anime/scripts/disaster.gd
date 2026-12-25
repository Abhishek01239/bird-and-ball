class_name Disaster extends RefCounted
## Avalanche, trains and sandstorm. Each is a chase or a timetable with rules: what is coming is marked first, and every
## attack is checked against the route so that a way past always remains.
var E: Wild
var P: PlayerTube
var W: WorldGen
var G: Node
var gap := 0. ## metres between the front and the player
var level := 0. ## 0..1 how close it is, for the HUD, the sky and the sound
var murk := 0. ## airborne dust or powder
var threat := "" ## name of the danger shown with the gap meter
var next_t := 0.
var n := 0
var last := ""
var hits := 0
var body: MultiMeshInstance3D
var seeds := PackedFloat32Array()
var air: GPUParticles3D
var movers: Array = [] ## [{node, kind, s, x, v, hw, hl, r, lane, t, h}]
var bombs: Array = []
var trains: Array = []
var store := {} ## key -> idle nodes
var gust := 0.
var gust_to := 0.
var gust_t := 0.
var edges: Array = [] ## bright brackets in front of the next obstacles when the air is thick
var snd_t := 0.
var wait := 6.
var used := {} ## attack -> times launched
var skipped := 0 ## attacks dropped because they would have closed the route

func _init(e: Wild) -> void:
	E = e
	P = e.P
	W = e.W
	G = e.G

# ---- nodes are reused, never rebuilt during a run
func _node(key: String) -> Node3D:
	var L: Array = store.get(key, [])
	var q: Node3D
	if L.is_empty():
		var m := MeshInstance3D.new()
		m.mesh = _mesh(key)
		q = m
		E.add_child(q)
	else:
		q = L.pop_back()
	q.visible = true
	q.set_meta("key", key)
	return q

func _put(q: Node3D) -> void:
	q.visible = false
	var k: String = q.get_meta("key")
	if not store.has(k):
		store[k] = []
	store[k].append(q)

func _mesh(key: String) -> Mesh:
	if W.lib.has(key):
		return W.lib[key][0]
	var g := Geo.new()
	match key:
		"snowball":
			g.ball("snow", Transform3D(Basis.from_scale(Vector3(1.05, .95, 1.)), Vector3.ZERO), 18, 12, Color(1, 1, 1))
			for i in 9:
				var a := i * 2.4
				g.ball("rock", Transform3D(Basis.from_scale(Vector3(.34, .28, .3)), Vector3(cos(a) * .82, sin(i * 1.3) * .5, sin(a) * .82)), 7, 5, Color(.75, .78, .82))
		"heap":
			for i in 5:
				var a := i * 1.3
				g.ball("snow", Transform3D(Basis.from_scale(Vector3(.9, .55, .8) * (1. - i * .1)), Vector3(cos(a) * .55 * minf(i, 1), .15, sin(a) * .55 * minf(i, 1))), 12, 7, Color(1, 1, 1))
		"sandheap":
			for i in 5:
				var a := i * 1.3
				g.ball("sand", Transform3D(Basis.from_scale(Vector3(.95, .5, .85) * (1. - i * .1)), Vector3(cos(a) * .55 * minf(i, 1), .1, sin(a) * .55 * minf(i, 1))), 12, 7, Color(1, 1, 1))
		"icespear":
			for i in 3:
				ZoneStorm.ice(g, Kit.O(sin(i * 2.1) * .4 * minf(i, 1), 2.9 - i * .4, cos(i * 2.1) * .4 * minf(i, 1)), .55 - i * .08, 3.1 - i * .5)
		"breaker":
			# a steepening face of green water with a tumbling crest
			var B := g.buf("ceramic")
			var F := g.buf("snow")
			for i in 61:
				var x := lerpf(-1., 1., i / 60.)
				var w := 1. + .13 * sin(i * .55) + .07 * sin(i * 1.7)
				for j in 13:
					var a := j / 12.
					var hh := pow(sin(PI * pow(a, .62)), 1.25) * w
					g.vert(B, Vector3(x, hh, lerpf(-1.9, .9, a)), Vector3(0, .8, lerpf(-.6, 1., a)).normalized(), Vector3.RIGHT, Color(.02, .22, .26).lerp(Color(.10, .52, .50), hh / 1.2), Vector2(x * 9., a * 3.))
				for j in 7:
					var a := j / 6.
					var th := a * TAU
					var r := .20 + .07 * sin(i * 2.1 + 1.) + .04 * sin(i * 5.3)
					g.vert(F, Vector3(x, w * 1.0 + sin(th) * r, .02 + cos(th) * r * 1.5 + .10 * sin(i * .9)), Vector3(0, sin(th), cos(th)), Vector3.RIGHT, Color(1, 1, 1), Vector2(x * 16., a))
			for i in 60:
				for j in 12:
					var a := i * 13 + j
					B.ix.append_array([a, a + 13, a + 1, a + 1, a + 13, a + 14])
				for j in 6:
					var a := i * 7 + j
					F.ix.append_array([a, a + 1, a + 7, a + 1, a + 8, a + 7])
		"lavabomb":
			g.ball("basalt", Transform3D(Basis.from_scale(Vector3(.95, .85, .9)), Vector3(0, .1, 0)), 14, 9, Color(.55, .45, .42))
			for i in 7:
				var a := i * 2.4
				g.ball("glow", Transform3D(Basis.from_scale(Vector3(.30, .16, .26)), Vector3(cos(a) * .70, .25 + sin(i * 1.7) * .42, sin(a) * .70)), 8, 5, Color(1., .24, .03))
				g.ball("basalt", Transform3D(Basis.from_scale(Vector3(.36, .32, .34)), Vector3(cos(a + 1.2) * .66, .1 + cos(i * 1.7) * .4, sin(a + 1.2) * .66)), 7, 5, Color(.5, .42, .4))
		"redboulder":
			g.ball("redrock", Transform3D(Basis.from_scale(Vector3(1., .92, .96)), Vector3.ZERO), 14, 10, Color(1, 1, 1))
			for i in 10:
				var a := i * 2.4
				g.ball("redrock", Transform3D(Basis.from_euler(Vector3(a, i, 0)) * Basis.from_scale(Vector3(.46, .36, .42)), Vector3(cos(a) * .72, sin(i * 1.3) * .62, sin(a) * .72)), 8, 6, Color(.95, .92, .9))
		"drum":
			g.lathe("rustp", Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(0, 0, -.95)), [Vector2(0, 0), Vector2(.66, 0), Vector2(.70, .03), Vector2(.68, .08), Vector2(.68, .60), Vector2(.72, .64), Vector2(.68, .68), Vector2(.68, 1.22), Vector2(.72, 1.26), Vector2(.68, 1.30), Vector2(.68, 1.82), Vector2(.70, 1.87), Vector2(.66, 1.9), Vector2(0, 1.9)], 24, Color(.95, .45, .16))
		"debris":
			# an empty cable drum, bowling along on its rims
			for z in [-.55, .45]:
				g.lathe("planks", Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(0, 0, z)), [Vector2(0, 0), Vector2(.74, 0), Vector2(.78, .02), Vector2(.78, .10), Vector2(.74, .12), Vector2(0, .12)], 26, Color(.95, .80, .60))
			g.lathe("planks", Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(0, 0, -.5)), [Vector2(.34, 0), Vector2(.34, 1.)], 14, Color(.7, .58, .45))
			for i in 4:
				g.box("rust", Transform3D(Basis(Vector3.BACK, i * PI * .5 + .4), Vector3(cos(i * PI * .5 + 1.97) * .5, sin(i * PI * .5 + 1.97) * .5, .58)), Vector3(.12, .12, .04), Color(.8, .7, .6), .8, "", 63)
		"sandroll":
			var B := g.buf("sand")
			for i in 41:
				var x := lerpf(-1., 1., i / 40.)
				for j in 11:
					var a := j / 10.
					var hh := pow(sin(PI * pow(a, .72)), 1.4) * (1. + .16 * sin(i * 1.1) + .08 * sin(i * 2.7))
					g.vert(B, Vector3(x, hh, lerpf(-1.5, 1., a)), Vector3(0, .8, lerpf(-.7, .9, a)).normalized(), Vector3.RIGHT, Color(1, .98, .94, 1), Vector2(x * 9., a * 3.))
			for i in 40:
				for j in 10:
					var a := i * 11 + j
					B.ix.append_array([a, a + 11, a + 1, a + 1, a + 11, a + 12])
	return g.commit()

## share of the view the storm front takes away: rays from the camera to the rider and to the water ahead
func covered() -> float:
	if body == null or not body.visible:
		return 0.
	var o: Vector3 = G.C.position
	var M := body.multimesh
	var hit := 0
	for k in 7:
		var p := P.position if k == 0 else W.T.pos(P.s + k * 6., 0., W.T.y(P.s + k * 6.) + .6)
		for i in M.instance_count:
			var T := M.get_instance_transform(i)
			var r := T.basis.x.length() * 1.05
			if r > .1 and Geometry3D.get_closest_point_to_segment(T.origin, o, p).distance_to(T.origin) < r:
				hit += 1
				break
	return hit / 7.

func clear() -> void:
	for L in [movers, bombs]:
		for m in L:
			_put(m.node)
			if m.get("mark") and E.marks.has(m.mark):
				E.unmark(m.mark)
		L.clear()
	for t in trains:
		_drop_train(t)
	trains.clear()
	for q in edges:
		q.visible = false
	if body:
		body.visible = false
	if air:
		air.emitting = false
	wait = maxf(wait, 3.)
	threat = ""
	level = 0.
	gust = 0.
	gust_to = 0.
	P.wind = 0.
	G.C.want_behind = 0.

## called every frame, also after an event: haze and wind fade away
func idle(dt: float) -> void:
	murk = move_toward(murk, 0. if E.ev not in ["avalanche", "sandstorm"] else murk, dt * .5)
	if E.ev in ["avalanche", "sandstorm", "train"]:
		return
	level = 0.
	if G.st == G.RUN:
		_native(dt)
	_advance(dt)

## every other world has a danger of its own between the encounters: breakers at sea, lava bombs, canyon boulders, loose barrels
func _native(dt: float) -> void:
	wait -= dt
	if wait > 0. or E.ev != "" or not P.alive or P.air or P.s < 60.:
		return
	wait = .5
	var q := W.sec_at(P.s + 50.)
	if q.dark > .3 or q.zone != W.sec_at(P.s).zone or q.g0 < INF or q.opt.get("bare", false):
		return
	for e in W.planner.events:
		if e[0] > P.s and e[0] < P.s + 48.:
			return
	var ok := false
	match q.zone:
		6:
			ok = ridge("breaker", .95) if q.kind == "sea" else false
		8:
			ok = bomb("lavabomb", 1.15, 1.7, false)
		5:
			ok = roll("redboulder", 1.15) or bomb("redboulder", 1.3, 1.7)
		2:
			ok = tumble("drum")
	E.side = -E.side
	if ok:
		wait = lerpf(9., 5.5, E.diff()) * E.rng.randf_range(.8, 1.3)

func start(name_: String) -> void:
	clear()
	n = 0
	hits = 0
	last = ""
	next_t = 3.4
	gap = 30.
	threat = name_
	Sfx.play("collapse", 0., .7)

# ---------------------------------------------------------------- the front
func _front(col: Color, low: Color, tall: float, churn: float) -> void:
	var N: int = [70, 110, 150, 190][Perf.level]
	if body == null:
		body = MultiMeshInstance3D.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/front.gdshader")
		body.material_override = m
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.extra_cull_margin = 200.
		E.add_child(body)
	if body.multimesh == null or body.multimesh.instance_count != N:
		var s := SphereMesh.new()
		s.radius = 1.
		s.height = 2.
		s.radial_segments = [14, 20, 26, 32][Perf.level]
		s.rings = [8, 11, 14, 18][Perf.level]
		var M := MultiMesh.new()
		M.transform_format = MultiMesh.TRANSFORM_3D
		M.use_colors = true
		M.mesh = s
		M.instance_count = N
		body.multimesh = M
		seeds.resize(N * 4)
		var r := RandomNumberGenerator.new()
		r.seed = 5
		for i in N * 4:
			seeds[i] = r.randf()
	body.visible = true
	body.material_override.set_shader_parameter("col", col)
	body.material_override.set_shader_parameter("low", low)
	body.material_override.set_shader_parameter("churn", churn)
	var M := body.multimesh
	var near := maxf(gap, 0.)
	var reach := clampf(62. - near * .85, 30., 56.) # the wings on both slopes run ahead of the middle
	for i in N:
		var a := seeds[i * 4]
		var b := seeds[i * 4 + 1]
		var c := seeds[i * 4 + 2]
		var ph := fposmod(E.t * (.22 + .12 * c) + seeds[i * 4 + 3], 1.)
		var rise := sin(ph * PI)
		var s: float
		var x: float
		var y: float
		var R := lerpf(2.6, 5.4, c) * tall
		if i % 5 < 2:
			# main wall: always behind the camera's reach
			x = (a * 2. - 1.) * 26.
			s = P.s - maxf(near, 13.) - R - b * 24. + ph * 5.
			y = b * 12. * tall + rise * 3. * tall - 1.
			R *= 1.7
		else:
			var e := 1. if i % 2 else -1.
			s = P.s + reach - b * 74. + ph * 9.
			var q := W.sec_at(clampf(s, W.secs[0].s0, W.T.end()))
			var hw := q.hw(s)
			var lead := clampf((P.s + reach - s) / 30., 0., 1.) # thin at the tip, piled up behind it
			R *= lerpf(.55, 1.35, lead)
			x = e * (hw + 2.0 + R * 1.35 + a * 13.)
			y = ZoneWild.bank_h(s, e, absf(x) - hw - R * .5, q.opt.get("g", 0.)) + R * .35 + rise * 2.4 * tall * (.4 + lead)
		if s < P.s - 66. or s > W.T.end() - 3.:
			M.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * .001), Vector3.ZERO))
			continue
		R *= .45 + .55 * rise
		var F := W.T.frame(s, x, W.T.y(s) + y)
		M.set_instance_transform(i, Transform3D(F.basis * Basis(Vector3.RIGHT, -ph * 4.) * Basis.from_scale(Vector3(R, R * .86, R)), F.origin))
		M.set_instance_color(i, Color(seeds[i * 4 + 3], .82 + .3 * c, smoothstep(0., .25, rise)))

func _air(kind: String) -> void:
	if air == null or air.get_meta("k", "") != kind:
		if air:
			air.queue_free()
		air = FX.make(260 if kind == "snow" else 200, 2.2 if kind == "snow" else 1.3, .13 if kind == "snow" else .5, false)
		air.set_meta("k", kind)
		var m: ParticleProcessMaterial = air.process_material
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(15, 6, 20)
		m.spread = 12.
		if kind == "snow":
			m.direction = Vector3(.2, -.3, -1)
			m.initial_velocity_min = 5.
			m.initial_velocity_max = 13.
			m.gravity = Vector3(0, -2.5, 0)
			m.color_ramp = FX.ramp(Color(1, 1, 1, 0), Color(1, 1, 1, .85), Color(1, 1, 1, 0))
		else:
			m.direction = Vector3(.1, 0., -1)
			m.initial_velocity_min = 12.
			m.initial_velocity_max = 26.
			m.gravity = Vector3.ZERO
			m.color_ramp = FX.ramp(Color(.86, .62, .38, 0), Color(.86, .62, .38, .20), Color(.80, .58, .36, 0))
			m.scale_curve = FX.curve(.6, 1.2, 2.2)
		E.add_child(air)
	var F := W.T.frame(P.s + 10., 0., W.T.y(P.s + 10.) + 5.)
	air.transform = F
	(air.process_material as ParticleProcessMaterial).gravity.x = P.wind * .35
	air.emitting = true

## the chase itself. Clean riding holds the distance; crashing or dawdling loses it, boosting wins it back
func _chase(dt: float, prog: float, name_: String) -> void:
	var cur := W.current(P.s, 0.)
	var v := cur * lerpf(.985, 1.045, prog)
	if gap > 40.:
		v = maxf(v, P.vs)
	if gap < 11.:
		v -= 2.2
	gap = minf(gap + (P.vs - v) * dt, 46.)
	if P.safe > 0. or P.vs < 6.:
		gap = maxf(gap, 4.) # one mistake is never punished twice
	level = clampf(1. - (gap - 4.) / 34., 0., 1.)
	E.shake(.10 + .22 * level * level)
	if gap <= 0. and P.alive:
		P.why = "caught"
		if P.strike():
			hits += 1
			E.stat.hits += 1
			G.U.pop("CAUGHT")
		P.vs = 27. # thrown forward by the blast
		gap = 24.
		E.spray(P.s, P.x, 2., Color(.95, .97, 1., .9) if name_ == "avalanche" else Color(.86, .66, .44, .9))
		E.shake(1.)

func _intro(dt: float) -> void:
	# look back once at what has been set loose, on water that is known to be empty
	var t := E.t
	G.C.want_behind = 1. if t > .25 and t < 2. and Guard.open(W, P.s, P.s + 26., -5., 5., 0.) and Save.d.shake else 0.
	if dt < 0.:
		pass

# ---------------------------------------------------------------- attacks shared by both chases
func _strips() -> Array:
	var out := []
	for m in movers:
		out.append([P.s - 2., P.s + 46., m.x - m.hw, m.x + m.hw] if m.kind == "roll" else [m.s - m.hl, m.s + m.hl, m.x - m.hw, m.x + m.hw])
	for b in bombs:
		out.append([b.s - 1.8, b.s + 1.8, b.x - b.hw, b.x + b.hw])
	return out

func _safe(block: Array, m := 48.) -> bool:
	var L := _strips()
	L.append(block)
	if Guard.escape(W, P.s + 3., P.x, m, L):
		return true
	skipped += 1
	return false

## something heavy overtakes along a marked lane
func roll(key: String, r: float) -> bool:
	var hw := W.sec_at(P.s + 12.).hw(P.s + 12.) - r - .4
	for o: float in [0., 3.4, -3.4, 6.2, -6.2]:
		var x := clampf(P.x + o * E.side, -hw, hw)
		if Guard.open(W, P.s + 2., P.s + 34., x - r, x + r, .1) and _safe([P.s - 2., P.s + 34., x - r - .1, x + r + .1]):
			var m := {node = _node(key), kind = "roll", s = P.s - 25., x = x, v = 0., hw = r, hl = r, r = r, t = 0., mark = E.lane(Color(1., .42, .10))}
			m.node.scale = Vector3.ONE * r
			m.h = E.danger(m.s, x, r - .1, r, r * 1.7, true)
			m.h.lane = true
			movers.append(m)
			used[key] = used.get(key, 0) + 1
			Sfx.play("warn", -9., .8)
			return true
	return false

## a mass thrown from the slope, or ice from above, onto a marked ring
func bomb(key: String, r: float, T := 1.6, from_side := true) -> bool:
	var s := P.s + P.vs * T
	var hw := W.sec_at(s).hw(s) - r
	for o: float in [0., 3., -3., 5.5, -5.5]:
		var x := clampf(P.x + o * E.side, -hw, hw)
		if Guard.open(W, s - r, s + r, x - r, x + r, .2) and _safe([s - r - 1., s + r + 1., x - r - .4, x + r + .4]):
			var m := {node = _node(key), s = s, x = x, hw = r, r = r, t = 0., T = T, side = signf(x) if absf(x) > 1. else E.side, over = not from_side, mark = E.ring(Color(1., .5, .12), r * 1.35), done = false}
			m.node.scale = Vector3.ONE * r
			m.h = E.danger(s, x, r - .1, r * .9, 2.2 if from_side else 3.)
			bombs.append(m)
			E.put(m.mark, s, x)
			used[key] = used.get(key, 0) + 1
			Sfx.play("ice" if key == "icespear" else "warn", -6.)
			return true
	return false

## a low wall across the whole route: hop it
func ridge(key: String, h: float) -> bool:
	var s := P.s + 62.
	var meet := P.s + 62. * P.vs / (P.vs + 7.)
	var hw := W.sec_at(meet).hw(meet) - 1.6
	var room := false
	for o: float in [0., 2.5, -2.5, 5., -5.]:
		var x := clampf(P.x + o, -hw, hw)
		room = room or Guard.open(W, meet - 7., meet + 12., x - 1.3, x + 1.3, .1)
	if not room:
		return false
	var m := {node = _node(key), kind = "ridge", s = s, x = 0., v = -7., hw = 20., hl = .8, r = h, t = 0., mark = null}
	m.h = E.danger(s, 0., 20., .55, h * .78, true)
	m.h.hop = true
	movers.append(m)
	used[key] = used.get(key, 0) + 1
	Sfx.play("whoosh" if key == "sandroll" else "splash", -3., .6)
	return true

## wreckage blown across the water
func tumble(key: String) -> bool:
	var s := P.s + P.vs * 1.9
	var e := E.side
	var hw := W.sec_at(s).hw(s)
	var px := clampf(P.x, -5., 5.)
	var m := {node = _node(key), kind = "cross", s = s, x = -e * (hw + 9.), v = (px + e * (hw + 9.)) / 1.9, hw = .75, hl = .75, r = .8, t = 0., mark = E.ring(Color(1., .5, .12), 1.5)}
	E.put(m.mark, s, px)
	m.node.scale = Vector3.ONE
	m.h = E.danger(s, m.x, .6, .6, 1.05, true)
	m.h.px = px
	used[key] = used.get(key, 0) + 1
	m.h.hop = true
	movers.append(m)
	return true

func _advance(dt: float) -> void:
	for i in range(movers.size() - 1, -1, -1):
		var m: Dictionary = movers[i]
		m.t += dt
		var gone := false
		match m.kind:
			"roll":
				m.s += (P.vs + lerpf(9., 17., clampf(m.t / 1.6, 0., 1.))) * dt if m.t > .5 else P.vs * dt
				var hop := absf(sin(m.t * 5.2)) * .55
				E.at(m.node, m.s, m.x, m.r * .75 + hop, 0.)
				m.node.rotation = Vector3(-m.t * 9., -W.T.yaw(m.s), 0)
				if m.mark:
					if m.s > P.s + 26.:
						E.unmark(m.mark)
						m.mark = null
					else:
						E.lay(m.mark, maxf(m.s, P.s - 5.), P.s + 34., m.x, m.r * 2.3)
				m.snd = m.get("snd", 0.) - dt
				if m.snd < 0. and absf(m.s - P.s) < 30.:
					m.snd = .28
					E.spray(m.s, m.x, .5)
					Sfx.play3d("bump", m.node.global_position, -2., .6)
				if m.s > P.s + 5. and not Guard.open(W, m.s, m.s + 1.5, m.x - m.r * .8, m.x + m.r * .8, 0.):
					# it shatters on the first thing standing in its way
					gone = true
					E.spray(m.s, m.x, 1.6)
					Sfx.play3d("collapse", m.node.global_position, 0., 1.2)
				gone = gone or m.s > P.s + 60.
			"ridge":
				m.s += m.v * dt
				var hw := W.sec_at(m.s).hw(m.s) + 1.5
				E.at(m.node, m.s, 0., -.12, 0.)
				m.node.scale = Vector3(hw, m.r * smoothstep(0., .5, m.t), 1.5)
				gone = m.s < P.s - 9.
			"cross":
				m.x += m.v * dt
				if m.mark:
					m.mark.material_override.set_shader_parameter("t", clampf(m.t / 1.9, 0., 1.))
					if m.t > 2.:
						E.unmark(m.mark)
						m.mark = null
						m.h.erase("px")
				E.at(m.node, m.s, m.x, .7 + absf(sin(m.t * 5.)) * .45, 0.)
				m.node.rotation = Vector3(0., -W.T.yaw(m.s) + .12 * sin(m.t * 3.), -m.v * m.t / .78)
				gone = m.t > 3.9 or m.s < P.s - 12.
		m.h.s = m.s
		m.h.x = m.x
		if gone:
			W.haz.erase(m.h)
			if m.mark:
				E.unmark(m.mark)
			_put(m.node)
			movers.remove_at(i)
	for i in range(bombs.size() - 1, -1, -1):
		var m: Dictionary = bombs[i]
		m.t += dt
		var q: float = m.t / m.T
		if q < 1.:
			m.mark.material_override.set_shader_parameter("t", q)
			var k := clampf((q - .25) / .75, 0., 1.)
			if m.over:
				E.at(m.node, m.s, m.x, 19. * (1. - k * k), 0.)
			else:
				E.at(m.node, m.s, lerpf(m.x + m.side * 13., m.x, k), 6. * (1. - k) + 9. * k * (1. - k), 0.)
				m.node.rotation.z = (1. - k) * 5.
			m.node.visible = q > .2
		elif not m.done:
			m.done = true
			m.h.armed = true
			E.at(m.node, m.s, m.x, -.05, 0.)
			m.node.rotation.z = 0.
			E.spray(m.s, m.x, 1.3, Color(.86, .68, .46, .9) if E.ev == "sandstorm" else (Color(1., .45, .12, .9) if G.zone == 8 else Color(.94, .97, 1., .9)))
			Sfx.play3d("explosion" if G.zone == 8 else ("ice" if m.over else "collapse"), m.node.global_position, 1., randf_range(.9, 1.2))
			E.shake(.4)
			if marks_has(m.mark):
				E.unmark(m.mark)
			m.mark = null
		if m.s < P.s - 8.:
			W.haz.erase(m.h)
			if m.mark and marks_has(m.mark):
				E.unmark(m.mark)
			_put(m.node)
			bombs.remove_at(i)

func marks_has(q: Variant) -> bool:
	return E.marks.has(q)

## thick air: the front edge of whatever stands ahead is picked out in amber
func _edges(on: bool) -> void:
	while edges.size() < 6:
		var q := PlaneMesh.new()
		q.size = Vector2.ONE
		var m := FX.glow(5, Color(1., .62, .15), q)
		E.add_child(m)
		edges.append(m)
	var i := 0
	if on:
		for sec in W.secs:
			if sec.s0 > P.s + 48. or sec.s1 < P.s:
				continue
			for b in sec.boxes:
				if i < 6 and b.live and (Guard.tall(b) or b.kind == WorldGen.LOWBAR) and b.s0 > P.s + 3. and b.s0 < P.s + 48.:
					var m: MeshInstance3D = edges[i]
					var x := (b.x0 + b.x1) * .5
					E.put(m, b.s0 - .5, x)
					m.basis = m.basis * Basis.from_scale(Vector3((b.x1 - b.x0) * 1.5, 1., 2.6))
					m.visible = true
					i += 1
	for j in range(i, edges.size()):
		edges[j].visible = false

func _rate() -> float:
	return lerpf(2.7, 1.75, clampf(E.diff() * .7 + E.t / 60., 0., 1.))

# ---------------------------------------------------------------- avalanche
func avalanche(dt: float) -> void:
	if E.once():
		start("AVALANCHE")
		E.stat.met += 1
		G.U.banner("Avalanche", "Outrun it. Crashes cost distance")
		Sfx.play("ice", 2., .7)
	_intro(dt)
	_chase(dt, clampf(E.t / 28., 0., 1.), "avalanche")
	_front(Color(.95, .97, 1.), Color(.42, .53, .70), 1., 1.)
	_air("snow")
	murk = move_toward(murk, .12 + .38 * level, dt * .3)
	next_t -= dt
	if next_t <= 0. and P.alive and not W.sec_at(P.s + 60.).dark > .3:
		var L := ["roll", "burst", "ice", "roll", "burst"]
		var k: String = L[n % L.size()]
		var ok := false
		match k:
			"roll":
				ok = roll("snowball", 1.25)
				if ok and E.diff() > .35:
					roll("snowball", 1.)
			"burst":
				ok = bomb("heap", 1.7)
				if ok and E.diff() > .2:
					E.side = -E.side
					bomb("heap", 1.4, 2.)
			"ice":
				ok = bomb("icespear", 1.05, 1.5, false)
		n += 1
		E.side = -E.side
		next_t = _rate() if ok else .5
	_advance(dt)

# ---------------------------------------------------------------- sandstorm
func sandstorm(dt: float) -> void:
	if E.once():
		start("SANDSTORM")
		E.stat.met += 1
		G.U.banner("Sandstorm", "Ride out from under it")
		Sfx.play("whoosh", 2., .4)
	_intro(dt)
	var prog := clampf(E.t / 28., 0., 1.)
	_chase(dt, prog, "sandstorm")
	_front(Color(.88, .62, .38), Color(.40, .22, .11), 1.6, .8)
	_air("dust")
	murk = move_toward(murk, .30 + .70 * maxf(level, prog * .75), dt * .12)
	_edges(murk > .45)
	# gusts: announced, then they push
	gust_t -= dt
	if gust_t <= 0.:
		if gust_to == 0.:
			gust_to = (1. if E.rng.randf() < .5 else -1.) * lerpf(34., 56., prog)
			gust_t = 2.9
			threat = "WIND >>>" if gust_to > 0. else "<<< WIND"
			Sfx.play("whoosh", -2., .55)
		else:
			gust_to = 0.
			gust_t = lerpf(4.2, 2.6, prog)
			threat = "SANDSTORM"
	gust = move_toward(gust, gust_to if gust_t < 2.2 else 0., dt * 60.)
	P.wind = gust if not P.ride else 0.
	next_t -= dt
	if next_t <= 0. and P.alive and not W.sec_at(P.s + 60.).dark > .3:
		var L := ["ridge", "tumble", "burst", "ridge", "tumble"]
		var ok := false
		match L[n % L.size()]:
			"ridge":
				ok = ridge("sandroll", .8)
			"tumble":
				ok = tumble("debris")
			"burst":
				ok = bomb("sandheap", 1.6)
		n += 1
		E.side = -E.side
		next_t = _rate() if ok else .5
	_advance(dt)

# ---------------------------------------------------------------- trains
func _train(kind: String, x: float, dir: float, v: float, cars: int, s: float) -> Dictionary:
	var pas := E.rng.randf() < .4
	var L := []
	for i in cars:
		var q := _node("loco%d" % (1 if pas else 0) if i == 0 else ("coach" if pas else ["boxcar", "tanker", "hopper", "boxcar"][E.rng.randi() % 4]))
		q.scale = Vector3.ONE
		L.append(q)
	var t := {kind = kind, x = x, dir = dir, v = v, s = s, cars = L, len = cars * ZoneStorm.CAR, mark = null, h = null, horn = 0., was = false, t = 0., bell = 0.}
	trains.append(t)
	used[kind] = used.get(kind, 0) + 1
	return t

func _drop_train(t: Dictionary) -> void:
	for q in t.cars:
		_put(q)
	if t.h:
		W.haz.erase(t.h)
	if t.mark and E.marks.has(t.mark):
		E.unmark(t.mark)

## track free of standing wagons, barriers and gaps?
func _track_free(x: float, s0: float, s1: float) -> bool:
	return s1 < W.T.end() - 8. and Guard.open(W, s0, s1, x - 1.3, x + 1.3, .1)

func _car(q: Node3D, s: float, x: float, dir: float) -> void:
	# carried by its two bogies, so it bends and tilts with the rails
	if s < P.s - 74. or s > W.T.end() - 7. or not rails(W.sec_at(s)):
		q.visible = false
		return
	q.visible = true
	var a := W.T.pos(s + 3.8, x, W.T.y(s + 3.8) + .10)
	var b := W.T.pos(s - 3.8, x, W.T.y(s - 3.8) + .10)
	q.position = (a + b) * .5
	q.look_at(q.position + (a - b) * dir, Vector3.UP)
	(q as MeshInstance3D).layers = 2 if W.sec_at(s).dark > .5 else 1

func train(dt: float) -> void:
	if E.once():
		start("TRAINS")
		next_t = 1.2
		E.stat.met += 1
		G.U.banner("Live railway", "Red lane means a train is on it")
	var th: float = ZoneStorm.TRK[int(W.planner.thru)]
	# a crossing ahead has its own train
	for q in W.secs:
		if q.kind == "crossing" and not q.opt.has("met") and q.opt.mid - P.s < 120. and q.opt.mid > P.s + 60. and q.ready:
			q.opt.met = true
			var e := 1. if q.sd % 2 else -1.
			var t := _train("cross", e, 1., 0., 7, q.opt.mid)
			t.enter = q.sd % 3 == 0
			t.h = E.danger(q.opt.mid, 99., 1., 1.7, 9., true)
	next_t -= dt
	# nothing may run where the crossing train will stand
	var free_to := W.T.end() - 20.
	for q in W.secs:
		if q.s0 > P.s and not rails(q):
			free_to = minf(free_to, q.s0 - 6.)
		if q.kind == "crossing" and q.opt.mid > P.s - 50.:
			free_to = minf(free_to, q.opt.mid - 8.)
	if next_t <= 0. and trains.size() < 2 and P.alive and free_to > P.s + 150.:
		var k := n % 3
		var ok := false
		if k in [0, 2]:
			var cars := 5 if free_to > P.s + 235. else 3
			var s := minf(P.s + 185., free_to - cars * ZoneStorm.CAR)
			if _track_free(th, P.s - 12., s):
				_lane_train(_train("ahead", th, -1., -lerpf(13., 18., E.diff()), cars, s))
				ok = true
			if ok and k == 2:
				# a second one draws alongside: hold the aisle between them
				for x: float in ZoneStorm.TRK:
					if absf(x - th) == 5.6 and _track_free(x, P.s - 8., P.s + 165.) and free_to > P.s + 200.:
						_lane_train(_train("beside", x, 1., 0., 4, P.s - 46.))
						for i in 6:
							var ds := P.s + 46. + i * 5.
							if Guard.open(W, ds - 1., ds + 1., (x + th) * .5 - .5, (x + th) * .5 + .5):
								W.hang(ds, (x + th) * .5, .35, 2 if i == 5 else 0)
						break
		elif free_to < P.s + 200.:
			n += 1
		elif _track_free(th, P.s - 8., P.s + 165.):
			_lane_train(_train("beside", th, 1., 0., 6, P.s - 46.))
			ok = true
		if ok:
			n += 1
			next_t = lerpf(6., 4.4, E.diff())
		else:
			next_t = .4
	level = 0.
	for i in range(trains.size() - 1, -1, -1):
		var t: Dictionary = trains[i]
		t.t += dt
		if t.kind == "cross":
			_crossing(t, dt)
		else:
			_running(t, dt)
		if t.get("gone", false):
			_drop_train(t)
			trains.remove_at(i)

static func rails(q: WorldGen.Sec) -> bool:
	return q.opt.has("thru")

func _lane_train(t: Dictionary) -> void:
	t.mark = E.lane(Color(1., .10, .05))
	t.h = E.danger(t.s, t.x, 1.3, 6., 3.6, true)
	t.h.lane = true

func _running(t: Dictionary, dt: float) -> void:
	if t.kind == "beside":
		t.v = P.vs + 14.
	t.s += t.v * dt # head of the train
	var a: float = t.s if t.dir < 0. else t.s - t.len
	var b: float = a + t.len
	for i in t.cars.size():
		_car(t.cars[i], t.s - t.dir * (i + .5) * ZoneStorm.CAR, t.x, t.dir)
	t.h.s = (a + b) * .5
	t.h.hl = t.len * .5
	t.h.armed = false # contact is judged here, with the side it came from
	var d: float = a - P.s if t.dir < 0. else P.s - b
	var eta: float = d / maxf(1., absf(P.vs - t.v))
	var close := clampf(1. - eta / 3.4, 0., 1.) if d > 0. else (1. if a < P.s + 12. and b > P.s - 12. else 0.)
	level = maxf(level, close)
	if t.mark:
		var on := d > 0. and eta < 3.4
		t.mark.visible = on
		if on:
			if t.dir < 0.:
				E.lay(t.mark, P.s - 4., minf(a, P.s + 42.), t.x, 2.7)
			else:
				E.lay(t.mark, maxf(b, P.s - 6.), P.s + 34., t.x, 2.7)
	t.horn -= dt
	if t.horn <= 0. and d > 0. and eta < 3.6:
		t.horn = 1.9
		Sfx.play3d("horn", t.cars[0].global_position if t.cars[0].visible else P.position, 4., .92 if t.kind == "ahead" else 1.08)
	if a < P.s + 20. and b > P.s - 20.:
		E.shake(.22)
		if not t.was and a < P.s and b > P.s and absf(P.x - t.x) < 3.2:
			t.was = true
			G.add_score(200, "NARROW ESCAPE")
	_contact(t, a, b)
	t.gone = b < P.s - 40. if t.dir < 0. else a > P.s + 78. or t.s > W.T.end() - 9.

func _contact(t: Dictionary, a: float, b: float) -> void:
	var off: float = P.x - t.x
	var lim := 1.3 + PlayerTube.RAD * .85
	if P.ride or not P.alive or P.s < a - .6 or P.s > b + .6 or absf(off) >= lim or P.h - W.T.y(P.s) > 3.6:
		return
	var e := signf(off) if absf(off) > .15 else (1. if t.x <= 0. else -1.)
	if W.sec_at(P.s).hw(P.s) < absf(t.x + e * lim) + .3:
		e = -e
	# met by the front of the train it hurts; brushing along its flank only shoves
	var front: bool = P.s < a + 3.5 if t.dir < 0. else P.s > b - 3.5
	P.why = "train"
	if front and P.strike():
		hits += 1
		E.stat.hits += 1
		E.shake(1.)
	elif P.bump_cd <= 0.:
		P.bump_cd = .4
		P.hit.emit("rub")
	P.x = t.x + e * lim
	P.vx = e * maxf(2.5, absf(P.vx) * .3)
	P.tx = P.x + e * .7

## the train on the level crossing: its tail (or its nose) is timed to the player, so one side is always open
func _crossing(t: Dictionary, dt: float) -> void:
	var sc: float = t.s
	var d := sc - P.s
	var e: float = t.x # side that stays blocked
	var tt := d / maxf(P.vs, 8.) # seconds until the player is there
	t.open = -e
	# edge of the train nearest the opening, sliding toward the blocked side (leaving) or out of it (arriving)
	var edge: float = e * (.2 - 13. * tt) if not t.enter else e * (.2 + 13. * tt)
	if d < 0.:
		edge = e * (.2 + 13. * minf(-tt, 4.)) if not t.enter else e * .2
	var far_: float = edge + e * t.len
	var F := W.T.frame(sc, 0., 0.)
	for i in t.cars.size():
		# leaving: the last wagon is at the edge; arriving: the engine is
		var k: int = i if t.enter else t.cars.size() - 1 - i
		var x: float = edge + e * (k + .5) * ZoneStorm.CAR
		var q: Node3D = t.cars[i]
		q.visible = absf(x) < 92.
		if q.visible:
			q.position = W.T.pos(sc, x, W.T.y(sc) + .16)
			q.look_at(q.position + F.basis.x * (e if not t.enter else -e), Vector3.UP)
	t.h.x = (edge + far_) * .5
	t.h.hw = t.len * .5
	t.h.armed = false
	level = maxf(level, clampf(1. - tt / 4., 0., 1.) if d > 0. else 0.)
	t.bell -= dt
	if t.bell <= 0. and d < 110. and d > -10.:
		t.bell = .62
		Sfx.play("bell", -7.)
	t.horn -= dt
	if t.horn <= 0. and d > 10.:
		t.horn = 2.4
		Sfx.play3d("horn", W.T.pos(sc, clampf(edge, -20., 20.), W.T.y(sc) + 2.), 5.)
	if not t.has("ducks") and d < 85.:
		t.ducks = true
		for i in 7:
			W.hang(sc - 14. + i * 4., -e * 4.4, .35, 2 if i == 6 else 0)
	if absf(d) < 1.9 and P.alive and not P.ride:
		var lo := minf(edge, far_) - PlayerTube.RAD
		var hi := maxf(edge, far_) + PlayerTube.RAD
		if P.x > lo and P.x < hi and P.h - W.T.y(P.s) < 3.6:
			if P.strike():
				hits += 1
				E.stat.hits += 1
			P.x = clampf((lo if e > 0. else hi), -7.8, 7.8)
			P.tx = P.x - e * 1.5
			P.vx = -e * 4.
	if d < 0. and not t.was:
		t.was = true
		if hits == 0:
			G.add_score(300, "JUST IN TIME")
	t.gone = d < -46.
