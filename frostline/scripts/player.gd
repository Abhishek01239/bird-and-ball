class_name Player extends Node3D
## Movement in track space: s = distance, x = lateral, h = absolute height of the board.
enum { GROUND, AIR, GRIND, WALL, RIDE, TUNNEL, DEAD }
signal died(cause: String)
var W: World
var rider: Rider
var mode := GROUND
var s := 0.0
var x := 0.0
var h := 0.0
var vy := 0.0
var vx := 0.0
var tx := 0.0
var speed := 0.0
var slide_t := 0.0
var boost := 40.0
var boosting := false
var boost_hold := false
var slow := 0.0
var grav := 1.0
var float_t := 0.0
var shields := 2
var regen := 0.0
var invuln := 0.0
var coyote := 0.0
var buf_jump := 0.0
var drift := 0.0
var stick_t := 0.0
var land_prev := 0.0
var wind := 0.0
var rail: World.Rail
var wall: World.Wall
var ride_pos: Callable
var surf_h: Callable
var speed_mul := 1.0
var shards := 0
var max_speed := 0.0
var air_t := 0.0
var tricks := 0
var spin_v := 0.0
var bot := false
var bot_cd := 0.0
var god := false
var blob: MeshInstance3D
var spray: GPUParticles3D
var trail: MeshInstance3D
var trail_pts: Array = []
var hum_v := 0.0
var near_cd := 0.0
var grounded_y := 0.0
var graze_cd := 0.0

func setup(w: World, c: int, b: int) -> void:
	W = w
	if rider:
		rider.queue_free()
	rider = Rider.new().build(c, b)
	add_child(rider)
	var g: Color = Rider.BOARDS[b].g
	if not spray:
		spray = FX.make(90, .7, .5, false)
		spray.top_level = true
		add_child(spray)
		var m: ParticleProcessMaterial = spray.process_material
		m.direction = Vector3(0, .7, 1)
		m.spread = 38
		m.initial_velocity_min = 3
		m.initial_velocity_max = 8
		m.gravity = Vector3(0, -9, 0)
		m.scale_curve = FX.curve(.5, 1.5, 2.2)
		m.color_ramp = FX.ramp(Color(1, 1, 1, .55), Color(1, 1, 1, .35), Color(1, 1, 1, 0))
	if trail:
		trail.queue_free()
	trail = FX.glow(3, Color(g, .13), ImmediateMesh.new())
	trail.top_level = true
	add_child(trail)
	trail_pts.clear()
	if blob:
		blob.queue_free()
	var q := PlaneMesh.new()
	q.size = Vector2(1.5, 2.4)
	blob = MeshInstance3D.new()
	blob.mesh = q
	var bm := FX.dot(false).duplicate() as StandardMaterial3D
	bm.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	bm.albedo_color = Color(0, 0, 0, .45)
	bm.vertex_color_use_as_albedo = false
	blob.material_override = bm
	blob.top_level = true
	add_child(blob)

func reset() -> void:
	mode = GROUND
	s = 6.
	x = 0.
	tx = 0.
	h = W.Y(s) + .02
	vy = 0.
	vx = 0.
	speed = 0.
	slide_t = 0.
	boost = 40.
	boosting = false
	boost_hold = false
	slow = 0.
	grav = 1.
	float_t = 0.
	shields = 2
	regen = 0.
	invuln = 0.
	shards = 0
	max_speed = 0.
	speed_mul = 1.
	surf_h = Callable()
	ride_pos = Callable()
	wind = 0.
	rider.spin = 0.
	spin_v = 0.
	rider.state = "idle"
	rider.visible = true
	trail_pts.clear()
	air_t = 0.
	rail = null
	wall = null
	rider.rotation = Vector3.ZERO
	place()

func rel() -> float:
	return h - W.Y(s)

func steer(d: float) -> void:
	tx = clampf(tx + d, -13. if mode == RIDE else -7.6, 13. if mode == RIDE else 7.6)

func jump() -> void:
	buf_jump = .16

func duck() -> void:
	if mode == AIR:
		vy = minf(vy, -17.)
		slide_t = .35
	elif mode == GROUND:
		slide_t = .85
		Sfx.play("land", -4, 1.3)
		rider.squash = .4

func _do_jump(v := 11.2) -> void:
	vy = v
	mode = AIR
	coyote = 0.
	buf_jump = 0.
	slide_t = 0.
	air_t = 0.
	Sfx.play("jump", -5, randf_range(.95, 1.05))
	rider.squash = -.3

func launch(v: float, trick := true) -> void:
	vy = v
	mode = AIR
	air_t = 0.
	slide_t = 0.
	coyote = 0.
	if trick:
		spin_v = TAU / maxf(.7, 2. * v / 27.) * (1. if randf() < .5 else -1.)
		Sfx.play("boost", -6, 1.2)

func add_boost(v: float) -> void:
	boost = minf(100., boost + v)

func step(dt: float) -> void:
	if mode == DEAD:
		_dead(dt)
		return
	if bot:
		_bot(dt)
	buf_jump -= dt
	coyote -= dt
	invuln -= dt
	slide_t -= dt
	near_cd -= dt
	graze_cd -= dt
	slow = move_toward(slow, 0., dt * .75)
	if shields < 2:
		regen += dt
		if regen > 18.:
			shields += 1
			regen = 0.
			Sfx.play("unlock", -8)
	if float_t > 0.:
		float_t -= dt
		grav = move_toward(grav, .32, dt * 3.)
	else:
		grav = move_toward(grav, 1., dt * 2.)
	boosting = boost_hold and boost > 0. and mode != TUNNEL
	if boosting:
		boost = maxf(0., boost - 24. * dt)
	var target := W.plan_speed(s) * speed_mul + (13. if boosting else 0.) + (3. if mode == GRIND or mode == WALL else 0.)
	target *= 1. - slow * .55
	speed = lerpf(speed, target, 1. - exp(-dt * (2.6 if boosting else 1.5)))
	max_speed = maxf(max_speed, speed)
	var s_prev := s
	s += speed * dt
	var y := W.Y(s)
	# lateral: critically damped chase of the finger target; weaker in the air
	if mode != WALL and mode != GRIND:
		tx = clampf(tx + wind * dt, -13. if mode == RIDE else -7.6, 13. if mode == RIDE else 7.6)
		var k := 11. if mode == GROUND else 8.
		var want := clampf((tx - x) * k, -19., 19.)
		vx = lerpf(vx, want, 1. - exp(-dt * 16.))
		x += vx * dt
	drift = move_toward(drift, 1. if mode == GROUND and absf(vx) > 9. else 0., dt * 4.)
	if drift > .6:
		add_boost(dt * 14.)
	match mode:
		GROUND:
			var g := _support()
			if g == -INF:
				mode = AIR
				vy = 0.
				coyote = .12
			else:
				var gv := (g - grounded_y) / dt
				grounded_y = g
				if h - g > .35 and land_prev - g > .3 * dt:
					mode = AIR
					vy = clampf(vy, -2., 14.)
					coyote = .1
					if vy > 5.:
						launch(maxf(vy, 10.8))
				else:
					h = g
					vy = clampf(gv, -30., 13.8)
				land_prev = g
			if buf_jump > 0. and mode == GROUND:
				_do_jump(11.2 + clampf(vy, 0., 5.) * .6)
		AIR:
			air_t += dt
			if buf_jump > 0. and coyote > 0.:
				_do_jump()
			if buf_jump > 0. and grav < .6:
				buf_jump = 0.
				vy = 9.
				Sfx.play("jump", -8, .8)
			vy -= 27. * grav * dt
			if grav < .6:
				vy = clampf(vy, -5., 12.)
			var hp := h
			h += vy * dt
			var g := _support(maxf(hp, h) + .1)
			if g != -INF and h <= g and vy <= maxf(0., (g - grounded_y) / dt):
				_land(g)
			grounded_y = g if g != -INF else grounded_y
			_try_rail()
			_try_wall()
			if h - y < -9.:
				die("Lost to the abyss")
				return
		GRIND:
			x = lerpf(x, rail.x, 1. - exp(-dt * 18.))
			tx = x
			h = y + rail.h
			vy = 0.
			add_boost(dt * 16.)
			if Engine.get_process_frames() % 5 == 0:
				FX.burst(W, W.pos(s + .4, x, h), Color(1, .75, .3), 8, 6., .16, true, .4)
			if buf_jump > 0.:
				_do_jump(12.)
				tricks += 1
			elif s > rail.s1:
				vy = 6.
				mode = AIR
				air_t = 0.
				launch(7.)
		WALL:
			stick_t -= dt
			var sd := wall.side
			x = lerpf(x, sd * 8.15, 1. - exp(-dt * 14.))
			var r := lerpf(rel(), 2.7, 1. - exp(-dt * 4.))
			h = y + r
			add_boost(dt * 14.)
			if buf_jump > 0. or tx * sd < 4.5 or stick_t <= 0. or s > wall.s1:
				tx = minf(absf(tx), 5.) * sd if buf_jump <= 0. else 2. * sd
				_do_jump(9.5)
				vx = -sd * 6.
				tricks += 1
			else:
				tx = clampf(tx, -7.6, 7.6)
		RIDE, TUNNEL:
			if ride_pos.is_valid():
				h = ride_pos.call()
			vy = 0.
			if buf_jump > 0.:
				buf_jump = 0.
	if mode != RIDE and mode != TUNNEL:
		_collide(s_prev)
		if mode == DEAD:
			return
	_collect()
	place()
	_anim(dt)

func _support(hh := -INF) -> float:
	if hh == -INF:
		hh = h
	var g := W.support(s, x, hh)
	var y := W.Y(s)
	if surf_h.is_valid():
		g = maxf(g, y + surf_h.call(s, x))
	# ride on top of buses, trains and logs
	for o in W.obs:
		if o.solid and not o.deadly and o.top >= 1.4 and absf(o.s - s) < o.hl and absf(o.x - x) < o.hw and hh - y >= o.top - .55:
			g = maxf(g, y + o.top)
	return g

func _land(g: float) -> void:
	var v := vy
	h = g
	mode = GROUND
	grounded_y = g
	land_prev = g
	vy = 0.
	rider.squash = clampf(-v * .05, .2, 1.)
	spin_v = 0.
	rider.spin = 0.
	if air_t > .9:
		add_boost(14.)
		tricks += 1
	if v < -5.:
		Sfx.play("land", -3 if v < -10. else -8)
		FX.burst(W, W.pos(s, x, h), Color(1, 1, 1, .5), 16, 4.5, .5, false, .6)
	if slide_t > 0.:
		slide_t = .6

func _try_rail() -> void:
	if vy > 2.:
		return
	for r in W.rails:
		if s > r.s0 and s < r.s1 - 3. and absf(x - r.x) < 1.25 and absf(rel() - r.h) < .7:
			rail = r
			mode = GRIND
			Sfx.play("land", -4, 1.6)
			spin_v = 0.
			rider.spin = 0.
			return

func _try_wall() -> void:
	for w in W.walls:
		if s > w.s0 and s < w.s1 - 5. and x * w.side > 6.1 and rel() > .35:
			wall = w
			mode = WALL
			stick_t = 2.4
			vy = 0.
			tx = 7.6 * w.side
			spin_v = 0.
			rider.spin = 0.
			Sfx.play("land", -4, 1.4)
			return

func _collide(sp: float) -> void:
	if invuln > 0. or god:
		return
	var r := rel()
	var tall := .85 if slide_t > 0. else 1.55
	for o in W.obs:
		if not o.solid or not o.live or not o.armed:
			continue
		var ds := maxf(0., maxf(o.s - o.hl - s - .5, sp - .5 - o.s - o.hl))
		if ds > 0.:
			continue
		var pen := o.hw + .36 - absf(o.x - x)
		if pen <= 0.:
			if pen > -.75 and not o.passed and near_cd <= 0. and r < o.top:
				o.passed = true
				near_cd = .35
				add_boost(6.)
				W.get_parent().near_miss()
			continue
		if r > o.top - .22 or r + tall < o.bot:
			continue
		if o.top >= 1.4 and r > o.top - .55 and not o.deadly:
			continue
		# clipped the edge: shove, no damage
		if pen < .42 and not o.deadly:
			if graze_cd <= 0.:
				graze_cd = .5
				slow = maxf(slow, .35)
				Sfx.play("hit", -6)
				W.get_parent().shake(.25)
			var side := signf(x - o.x)
			x += side * pen
			tx = x + side * .8
			continue
		hurt(o)
		return

func hurt(o: World.Ob = null, cause := "Shattered on impact") -> void:
	if invuln > 0. or god:
		return
	shields -= 1
	regen = 0.
	W.get_parent().shake(.8)
	Sfx.play("crash", 0 if shields <= 0 else -5)
	if o and not o.deadly:
		FX.burst(W, W.pos(o.s, o.x, W.Y(o.s) + 1.), Color(.8, .85, .95, .8), 40, 10., .6, false)
		W.drop_ob(o)
	if shields <= 0:
		die(o.kind if o and o.kind != "" else cause)
		return
	invuln = 1.8
	slow = 1.
	boosting = false
	W.get_parent().hit_flash()
	FX.burst(W, W.pos(s, x, h + .8), Rider.BOARDS[0].g, 30, 8., .35)

func die(cause: String) -> void:
	if mode == DEAD or god:
		return
	mode = DEAD
	vy = 7.
	rider.state = "crash"
	boosting = false
	surf_h = Callable()
	died.emit(cause)

func _dead(dt: float) -> void:
	speed = lerpf(speed, 0., 1. - exp(-dt * 1.8))
	s += speed * dt
	vy -= 22. * dt
	h += vy * dt
	var g := W.support(s, x, h + 1.)
	if g != -INF and h < g + .15:
		h = g + .15
		vy = absf(vy) * .3
	place()
	rider.rotation.x -= dt * speed * .25
	rider.rotation.z += dt * speed * .1
	rider.animate(dt)

func _collect() -> void:
	var r := h - W.Y(s)
	for i in range(W.picks.size() - 1, -1, -1):
		var p := W.picks[i]
		var R := 2.7 if p.kind == 2 else 1.5
		if absf(p.s - s) < R and absf(p.x - x) < R - .1 and absf(p.h - r - .8) < R + .3:
			W._recycle(p.node)
			p.node = null
			W.picks.remove_at(i)
			match p.kind:
				0:
					shards += 1
					add_boost(1.6)
					Sfx.play("shard", -9, 1. + minf(.5, fmod(shards, 12) * .045))
				1:
					add_boost(45.)
					shards += 10
					Sfx.play("unlock", -6)
					FX.burst(W, W.pos(s, x, h + 1.), Color(1, .75, .2), 30, 9., .35)
				2:
					shards += 8
					add_boost(12.)
					Sfx.play("shard", -3, .8)
					FX.burst(W, W.pos(s, x, h + 1.), Color(1, .85, .4), 24, 9., .3)

func place() -> void:
	position = W.pos(s, x, h + .12)
	var pitch := 0.
	if mode == GROUND:
		pitch = atan((W.Y(s + 1.5) - W.Y(s - 1.5)) / 3.) + clampf(vy / maxf(speed, 12.) - (W.Y(s + 1.5) - W.Y(s - 1.5)) / 3., -.1, .55)
	elif mode == AIR:
		pitch = clampf(vy * .018, -.3, .3)
	rotation.x = lerpf(rotation.x, pitch, .25)
	rotation.y = W.yaw(s) - clampf(vx * .022, -.4, .4)
	var roll := -clampf(vx * .035, -.55, .55)
	if mode == WALL:
		roll = wall.side * 1.05
	rotation.z = lerpf(rotation.z, roll, .22)

func _anim(dt: float) -> void:
	var st := "ride"
	match mode:
		GROUND:
			st = "slide" if slide_t > 0. else ("boost" if boosting else ("drift" if drift > .55 else "ride"))
		AIR:
			st = "fly" if grav < .6 else ("jump" if vy > -4. else "fall")
			if slide_t > 0.:
				st = "slide"
		GRIND:
			st = "grind"
		WALL:
			st = "wall"
		RIDE:
			st = "fly"
		TUNNEL:
			st = "boost"
	rider.state = st
	rider.lean = lerpf(rider.lean, vx * .09, 1. - exp(-dt * 10.))
	rider.vy = vy
	rider.spin += spin_v * dt
	if absf(rider.spin) > TAU:
		rider.spin = 0.
		spin_v = 0.
	rider.animate(dt)
	rider.visible = invuln <= 0. or int(invuln * 14.) % 2 == 0
	for j in rider.jets:
		j.speed_scale = 1.
		(j.process_material as ParticleProcessMaterial).initial_velocity_max = 20. if boosting else 8.
		j.scale = Vector3.ONE * (1.7 if boosting else 1.)
	spray.emitting = mode == GROUND and speed > 8.
	spray.global_position = W.pos(s - .8, x, h)
	spray.amount_ratio = clampf(.25 + absf(vx) * .07 + (.4 if slide_t > 0. else 0.), 0., 1.)
	var g := W.support(s, x, h + .5)
	blob.visible = g != -INF and h - g < 14.
	if blob.visible:
		blob.global_position = W.pos(s, x, g + .06)
		blob.rotation = Vector3(atan((W.Y(s + 1.) - W.Y(s - 1.)) * .5), W.yaw(s), 0)
		blob.scale = Vector3.ONE * clampf(1. - (h - g) * .06, .35, 1.)
	Sfx.hover(speed, boosting, mode == GRIND, absf(vx))
	_trail()

func _trail() -> void:
	trail_pts.push_front([s, x, h])
	if trail_pts.size() > 26:
		trail_pts.pop_back()
	var m: ImmediateMesh = trail.mesh
	m.clear_surfaces()
	if trail_pts.size() < 3:
		return
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := trail_pts.size()
	var w := .30 if boosting else .20
	for i in n:
		var p: Array = trail_pts[i]
		var c := W.pos(p[0] - .9, p[1], p[2] + .16)
		m.surface_set_uv(Vector2(0, float(i) / (n - 1)))
		m.surface_add_vertex(c - Vector3(w, 0, 0))
		m.surface_set_uv(Vector2(1, float(i) / (n - 1)))
		m.surface_add_vertex(c + Vector3(w, 0, 0))
	m.surface_end()
	trail.global_transform = Transform3D.IDENTITY

# ---------------------------------------------------------------- autopilot (QA soak tests and trailer capture)
func _bot(dt: float) -> void:
	if mode == RIDE or mode == TUNNEL:
		var best := 0.
		for p in W.picks:
			if p.s > s + 4. and p.s < s + 45.:
				best = p.x
				break
		tx = lerpf(tx, best, dt * 3.)
		return
	if mode == GRIND or mode == WALL:
		return
	boost_hold = boost > 60. or (boost_hold and boost > 15.)
	const NX := 15
	const NT := 16
	const DT := .11
	var cost := PackedFloat32Array()
	cost.resize(NX)
	var y0 := rel()
	var acts := {}
	var v := maxf(speed, 12.)
	var next: Array = []
	next.resize(NT)
	var near := W.obs.filter(func(o): return o.solid and o.live and (o.s + o.hl > s - 1. or o.vs > v) and o.s - o.hl < s + v * NT * DT + 6.)
	var shp := W.picks.filter(func(p): return p.s > s and p.s < s + v * NT * DT)
	for n in range(NT - 1, -1, -1):
		var ts := s + v * DT * (n + .5)
		var c2 := PackedFloat32Array()
		c2.resize(NX)
		var tm := DT * (n + .5)
		for i in NX:
			var px := -7. + i
			var c := absf(px) * .015
			for o in near:
				var os: float = o.s + o.vs * tm
				var ox: float = o.x + o.vx * tm
				if absf(os - ts) < o.hl + .7 + maxf(v, absf(v - o.vs)) * DT * .55:
					var pen: float = o.hw + .75 - absf(ox - px)
					if pen > 0.:
						c += (2.5 if (o.top <= 1.5 and not o.deadly) or o.bot > .9 else 400.) * (1. if pen > .35 else .3)
			for p in shp:
				if absf(p.s - ts) < v * DT * .5 and absf(p.x - px) < 1.1:
					c -= .8 if p.kind == 0 else 3.
			var b := 1e9
			for j in range(maxi(0, i - 1), mini(NX, i + 2)):
				b = minf(b, cost[j] + absf(j - i) * .06)
			c2[i] = c + b
		cost = c2
	var bi := 0
	var bc := 1e9
	for i in NX:
		var d := absf(-7. + i - x)
		var c := cost[i] + d * .25 + (absf(-7. + i - W.bot_hint) * 900. if W.bot_hint < 50. else 0.) + (300. if d > 3.2 else 0.)
		if c < bc:
			bc = c
			bi = i
	tx = move_toward(tx, -7. + bi, dt * 26.)
	if mode != GROUND:
		return
	var tj := .20
	for o in near:
		var dd: float = (o.s - o.hl - s) / maxf(4., v - o.vs)
		if dd > -.05 and dd < .30 and absf(o.x + o.vx * dd - x - vx * .08) < o.hw + .5:
			if o.bot > .9 and slide_t <= .1:
				duck()
				return
			if o.bot < .5 and o.top <= 1.6 and dd < tj + .06:
				jump()
				return
	for k in [.16, .24]:
		if W.support(s + v * k, x, h + .5) == -INF:
			jump()
			return
	var ti := W.span_at(s + v * .2)
	if ti:
		var i := int((s + v * .2 - ti.s0) / 10.)
		if ti.fall.has(i):
			jump()
