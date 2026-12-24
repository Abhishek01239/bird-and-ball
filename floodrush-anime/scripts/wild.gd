class_name Wild extends Node3D
## Encounters: dragons that hunt and can be ridden, giants to pass beneath, serpents, whales, pack hunters, and life on the horizon.
## Everything is steered in track space (metres along, metres across) so it follows every bend of the water.
var G: Node
var P: PlayerTube
var W: WorldGen
var ev := "" ## running encounter
var sp := "" ## species
var c: Creature
var prop: Node3D
var ph := 0
var pt := 0. ## time in phase
var t := 0. ## time in encounter
var fresh := false
var side := 1.
var n := 0
var target := 0.
var aim := 0.
var d := Vector3.ZERO ## across, up, ahead of the player
var marks: Array = [] ## telegraph meshes
var prompt := ""
var rng := RandomNumberGenerator.new()
var fire: GPUParticles3D
var glow := OmniLight3D.new()
var wall := MeshInstance3D.new() ## burning lanes
var beam := MeshInstance3D.new() ## breath from jaw to water
var burn := 0.
var span := 1.15 ## seconds from the water to the saddle: longer onto a bigger back
var leap := Vector3.ZERO
var eager := false ## asked to leap, waiting for the dragon to be in place
var tap := 1.3 ## when the test pilot asks
var off := 0. ## how far a bank carries the saddle to one side
var landed := 0.
var rocks: Array = []
var amb: Creature
var am := {}
var amb_t := 6.
var wave_m: ArrayMesh
var wave_h := 0.
var pool := {} ## finished creatures kept for the next meeting
var foam_t := 0.
var stat := {met = 0, rides = 0, hits = 0}
var D: Disaster
var B: Boss

func setup(g: Node) -> void:
	G = g
	P = g.P
	W = g.W
	D = Disaster.new(self)
	B = Boss.new(self)
	for q: MeshInstance3D in [wall, beam]:
		q.mesh = ArrayMesh.new()
		q.material_override = _fire_mat(Color(1, .38, .06))
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.extra_cull_margin = 100.
		q.visible = false
		add_child(q)
	beam.material_override.set_shader_parameter("speed", 5.)
	beam.material_override.set_shader_parameter("len", 7.)
	fire = FX.make(150, .7, .22)
	var m: ParticleProcessMaterial = fire.process_material
	m.direction = Vector3.UP
	m.spread = 22.
	m.initial_velocity_min = 2.
	m.initial_velocity_max = 7.
	m.gravity = Vector3(0, 5, 0)
	m.scale_curve = FX.curve(1., .8, .2)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 1.5
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fire.emitting = false
	add_child(fire)
	glow.omni_range = 34.
	glow.light_energy = 0.
	glow.visible = false
	add_child(glow)

func reset() -> void:
	_clear()
	if amb:
		_retire(amb)
		amb = null
	amb_t = 5.
	stat = {met = 0, rides = 0, hits = 0}

## everything dangerous leaves at once
func calm() -> void:
	_clear()
	if amb:
		_retire(amb)
		amb = null
	amb_t = 5.

func _clear() -> void:
	D.clear()
	B.clear()
	for m in marks:
		m.queue_free()
	marks.clear()
	for r in rocks:
		r.node.queue_free()
	rocks.clear()
	W.haz.clear()
	if c:
		_retire(c)
		c = null
	if prop:
		prop.queue_free()
		prop = null
	fire.emitting = false
	wall.visible = false
	beam.visible = false
	burn = 0.
	glow.visible = false
	prompt = ""
	ev = ""
	if P.ride:
		P.dismount()

# ---- creatures are kept and reused, so meeting one never builds geometry mid-ride
func _take(k: String) -> Creature:
	var q: Creature
	if pool.has(k) and not (pool[k] as Array).is_empty():
		q = pool[k].pop_back()
	else:
		q = Creature.make(k)
	q.set_meta("k", k)
	if not q.has_meta("sc"):
		q.set_meta("sc", q.scale)
	q.scale = q.get_meta("sc")
	q.visible = true
	add_child(q)
	return q

func _retire(q: Creature) -> void:
	var k: String = q.get_meta("k")
	if q is Dragon:
		q.carry = 0.
		q.whip = 0.
		q.breath = 0.
		q.breath_fx.emitting = false
	remove_child(q)
	if not pool.has(k):
		pool[k] = []
	pool[k].append(q)

func _exit_tree() -> void:
	for k in pool:
		for q in pool[k]:
			q.free()
	pool.clear()

func next(p := -1) -> void:
	ph = p if p >= 0 else ph + 1
	pt = 0.
	fresh = true

func once() -> bool:
	var f := fresh
	fresh = false
	return f

func say(name_: String, sub: String) -> void:
	stat.met += 1
	var new_: bool = not name_ in Save.d.beasts
	if new_:
		Save.d.beasts.append(name_)
	G.U.banner(name_, sub)
	if new_:
		G.U.pop("NEW CREATURE  %d of %d" % [Save.d.beasts.size(), total()])
		G.score += 300

static func total() -> int:
	return Dragon.KINDS.size() + Beast.KINDS.size() + Serpent.KINDS.size() + Drifter.KINDS.size() - 1

func shake(v: float) -> void:
	G.C.shake = maxf(G.C.shake, v)

# ---- track helpers
func base(s: float) -> float:
	return W.T.y(s)

func at(q: Node3D, s: float, x: float, up: float, yaw := 0., k := 1.) -> void:
	q.position = W.T.pos(s, x, base(s) + up)
	q.rotation.y = lerp_angle(q.rotation.y, -W.T.yaw(s) + yaw, clampf(k, 0., 1.))

## world position back to (along, across)
func track(p: Vector3) -> Vector2:
	var s := P.s
	for i in 4:
		var F := W.T.frame(s, 0., 0.)
		s += (p - F.origin).dot(-F.basis.z)
	var F := W.T.frame(s, 0., 0.)
	return Vector2(s, (p - F.origin).dot(F.basis.x))

func danger(s: float, x: float, hw: float, hl: float, top := 99., armed := false) -> Dictionary:
	var h := {s = s, x = x, hw = hw, hl = hl, top = top, armed = armed}
	W.haz.append(h)
	return h

func swell(s: float) -> float:
	return .34 if W.sec_at(s).depth > .3 else .06

## glowing lane on the water that bends with the route
func lane(col: Color) -> MeshInstance3D:
	var m := FX.glow(0, col, ArrayMesh.new())
	m.extra_cull_margin = 100.
	add_child(m)
	marks.append(m)
	return m

func lay(m: MeshInstance3D, s0: float, s1: float, x: float, w: float) -> void:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	const N := 18
	const M := 3
	for i in N + 1:
		var a := i / float(N)
		var s := lerpf(s0, s1, a)
		for j in M + 1:
			var b := j / float(M)
			var xx := x + (b - .5) * w
			var g := W.sec_at(s).off(s, xx)
			v.append(W.T.pos(s, xx, base(s) + maxf(g, -.5) + swell(s) + .07))
			u.append(Vector2(b, a))
	for i in N:
		for j in M:
			var a := i * (M + 1) + j
			ix.append_array([a, a + M + 1, a + 1, a + 1, a + M + 1, a + M + 2])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_TEX_UV] = u
	A[Mesh.ARRAY_INDEX] = ix
	var am_: ArrayMesh = m.mesh
	am_.clear_surfaces()
	am_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)

func ring(col: Color, r: float) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.size = Vector2(r, r) * 2.
	var m := FX.glow(1, col, q)
	add_child(m)
	marks.append(m)
	return m

func put(m: Node3D, s: float, x: float) -> void:
	var F := W.T.frame(s, x, base(s) + swell(s) + .10)
	F.basis = F.basis * Basis(Vector3.RIGHT, atan(W.T.slope(s)))
	m.transform = F

func unmark(m: Node3D) -> void:
	marks.erase(m)
	m.queue_free()

func spray(s: float, x: float, k := 1., col := Color(.92, .97, 1., .85)) -> void:
	var p := W.T.pos(s, x, base(s) + .2)
	FX.burst(self, p, col, int(60 * k), 11. * sqrt(k), .5 * k, false, 1.2, -13.)
	FX.burst(self, p, Color(col, .35), int(16 * k), 5. * k, 2.2 * k, false, 1.5, -3.)

# ---- running
func tick(dt: float) -> void:
	var run: bool = G.st == G.RUN
	if ev == "" and run:
		for e in W.planner.events:
			if P.s >= e[0]:
				W.planner.events.erase(e)
				if P.s < e[0] + 60.:
					begin(e[1], e[2])
				break
	if ev != "":
		t += dt
		pt += dt
		if not run and G.st == G.DEAD and P.ride:
			P.dismount()
		call("_" + ev, dt)
		if ev != "":
			# the open water has run out: whatever is here lets go
			var far_ := W.sec_at(P.s + (55. if ev != "train" else 40.))
			if far_.dark > .3 and far_.kind != "railtunnel" and not P.ride and ev != "":
				_end()
	if not W.haz.is_empty() and run:
		_hazards()
	_rocks(dt)
	D.idle(dt)
	_ambient(dt)
	if glow.visible:
		glow.light_energy = move_toward(glow.light_energy, 0., dt * 14.)
		glow.visible = glow.light_energy > .05

func begin(k: String, species: String) -> void:
	if amb:
		_retire(amb)
		amb = null
	D.clear()
	W.haz.clear()
	ev = k
	sp = species
	ph = 0
	pt = 0.
	t = 0.
	n = 0
	fresh = true
	side = 1. if rng.randf() < .5 else -1.
	rng.seed = int(P.s) + 7

func _end() -> void:
	var good := P.alive
	var won: String = {"avalanche": "OUTRAN THE AVALANCHE", "sandstorm": "OUT OF THE STORM", "train": "CLEAR OF THE LINE"}.get(ev, "")
	var beaten := ev == "boss" and B.won
	if ev in ["avalanche", "sandstorm", "train"] and good:
		Goals.add("escape")
	if ev == "boss":
		if W.planner.boss_left > 0:
			W.planner.boss_end(P.s)
		won = Boss.KIND[sp].won if beaten else ""
	_clear()
	amb_t = rng.randf_range(3., 7.)
	if good:
		G.add_score(5000 if beaten else (400 if won == "" else 1500), "SURVIVED" if won == "" else won)

func _hazards() -> void:
	for h in W.haz:
		if h.armed and absf(P.s - h.s) < h.hl + .4 and absf(P.x - h.x) < h.hw + .35 and P.h - base(P.s) < h.top:
			P.why = "%s/%s hl=%.1f top=%.1f hop=%s" % [ev, G.zone, h.hl, h.top, h.has("hop")]
			if P.strike():
				stat.hits += 1

func interact() -> void:
	if prompt == "":
		return
	prompt = ""
	match ev:
		"dragon":
			eager = true # it goes as soon as the dragon is in place
		"whale", "jelly":
			next(2)

## share of the view the creature takes away: rays to the rider and to the water (or the ducks) ahead
func covered(all := false) -> float:
	if c == null or not c.visible:
		return 0.
	var S := c.shape()
	if S.is_empty():
		return 0.
	var o: Vector3 = G.C.position
	var hit := 0
	var cnt := 0
	if c.hides(o, P.position + Vector3(0, .5, 0), S):
		hit += 3 if not P.ride else 0
	cnt += 3
	var up := P.ride_h if P.ride else .4
	for a: float in ([5., 9., 14., 20., 28., 38.] if all else [7., 14., 24.]):
		for x: float in [-4.5, 0., 4.5]:
			cnt += 1
			if c.hides(o, W.T.pos(P.s + a, x, base(P.s + a) + up), S):
				hit += 1
	return float(hit) / cnt

func light(p: Vector3, col: Color, e: float) -> void:
	if Perf.level == 0:
		return
	glow.position = p
	glow.light_color = col
	glow.light_energy = maxf(glow.light_energy, e)
	glow.visible = true

func diff() -> float:
	return W.sec_at(P.s).dif

## can the ride go on? needs open sky ahead
func sky_ends(m := 75.) -> bool:
	for a in [m * .4, m * .7, m]:
		var q := W.sec_at(P.s + a)
		if q.dark > .3 or q.ceil < 60.:
			return true
	return false

func _avalanche(dt: float) -> void:
	D.avalanche(dt)

func _sandstorm(dt: float) -> void:
	D.sandstorm(dt)

func _train(dt: float) -> void:
	D.train(dt)

func _boss(dt: float) -> void:
	B.tick(dt)

# ---------------------------------------------------------------- dragon: hunt, tire, mount, fly
func _dragon(dt: float) -> void:
	var g := c as Dragon
	match ph:
		0:
			if once():
				g = _take(sp if Dragon.KINDS.has(sp) else "fire")
				c = g
				d = Vector3(side * 17., 26., -46.)
				g.do_roar(10.)
				g.flap_speed = 1.1
				g.tuck = 1.
				g.breath = 0.
				say(g.info.name, "Dodge the burning lanes")
				shake(.5)
				g.rotation.y = -W.T.yaw(P.s)
			var q := smoothstep(0., 2.4, pt)
			d = Vector3(side * 17. * (1. - q), lerpf(24., 13., q), lerpf(-46., 46., q))
			g.turn = -side * (1. - q)
			g.glide = clampf(1.4 - pt, 0., .8)
			at(g, P.s + d.z, d.x, d.y)
			if pt > 2.4:
				next()
		1:
			var big: float = g.info.s - 1.5
			d = d.lerp(Vector3(sin(t * .8) * 4., 8.6 + sin(t * 1.3) * .8 + big * 3., 33. + big * 10.), minf(1., dt * 2.2))
			at(g, P.s + d.z, d.x, d.y, PI, 1. if pt > .6 or n > 0 else dt * 7.)
			g.pitch = lerpf(g.pitch, .42, minf(1., dt * 2.))
			g.tuck = .35
			g.glide = 0.
			var cy := pt - (.7 if n == 0 else .25)
			var T := lerpf(1.2, .9, diff())
			if cy < 0.:
				g.breath = move_toward(g.breath, 0., dt * 4.)
			else:
				if marks.is_empty():
					var hw := W.sec_at(P.s + 10.).hw(P.s + 10.) - 1.6
					aim = clampf(P.x, -hw, hw)
					lane(g.info.g)
					danger(P.s, aim, 1.75, 17., 7.)
					if diff() > .3 and n > 0:
						lane(g.info.g)
						danger(P.s, clampf(aim + (6.5 if aim < 0. else -6.5), -hw, hw), 1.4, 17., 7.)
					Sfx.play("warn", -7.)
				for i in marks.size():
					var h: Dictionary = W.haz[i]
					h.s = P.s + 14.
					lay(marks[i], P.s - 4., P.s + 32., h.x, 4.2 if i == 0 else 3.4)
				var on := cy > T and cy < T + .75
				g.look = g.look.lerp(Vector2(clampf((d.x - aim) * .05, -.5, .5), -.78), minf(1., dt * 5.))
				burn = move_toward(burn, 1. if on else 0., dt * (5. if on else 3.5))
				_blaze(g, cy - T)
				g.breath = move_toward(g.breath, 1. if cy > T - .25 and cy < T + .75 else (.45 if cy < T else 0.), dt * 5.)
				if on:
					if not W.haz[0].armed:
						for h in W.haz:
							h.armed = true
						Sfx.play3d("fire", g.global_position, 8., .9)
						_flame(g.info.g, W.haz[0].hw)
					var h0: Dictionary = W.haz[0]
					fire.transform = W.T.frame(P.s + 13., h0.x, base(P.s + 13.) + .5)
					fire.rotation.x = atan(W.T.slope(P.s + 13.))
					light(W.T.pos(P.s + 9., h0.x, base(P.s) + 3.), g.info.g, 8.)
					shake(.28)
				elif cy >= T + .75:
					fire.emitting = false
					if burn > 0.:
						for h in W.haz:
							h.armed = false
						return _dragon_end(g, dt)
					for m in marks.duplicate():
						unmark(m)
					W.haz.clear()
					n += 1
					pt = 0.
					if n >= 3 + int(diff() * 1.6):
						next()
		2:
			if once():
				G.U.banner("It's tiring", "Tap to leap onto its back")
				eager = false
				leap.x = (2.9 + g.info.s * .8) * (-1. if P.x > 0. else 1.)
				prompt = "MOUNT"
				g.do_roar(2.)
			wall.visible = false
			beam.visible = false
			g.breath = move_toward(g.breath, 0., dt * 4.)
			g.glide = lerpf(g.glide, .7, minf(1., dt * 2.))
			g.look = g.look.lerp(Vector2.ZERO, minf(1., dt * 3.))
			g.pitch = lerpf(g.pitch, 0., minf(1., dt * 3.))
			g.tuck = 1.
			g.whip = lerpf(g.whip, signf(leap.x) * .055, minf(1., dt * 5.)) # the tail out of the rider's way
			g.carry = move_toward(g.carry, .6, dt)
			# flies ahead and to one side: the way up from the water is clear of tail and wings
			var spot := Vector3(_across(d.z) + leap.x, 4.4 + g.info.s * .7 + 4. * (1. - smoothstep(.4, 2., pt)), maxf(11., 5. + 4.4 * g.info.s))
			d = d.lerp(spot, minf(1., dt * (5. if eager else 2.4)))
			at(g, P.s + d.z, d.x, d.y, 0., dt * 6. if pt < 1. else 1.)
			if P.bot and pt > tap:
				interact()
			if eager:
				if absf(d.x - spot.x) < .45 and absf(d.z - spot.z) < .9 and absf(g.whip) > .045 or pt > 5.:
					next(3)
			elif pt > 5. or sky_ends(130.):
				prompt = ""
				next(4)
		3:
			if once():
				stat.rides += 1
				Goals.add("ride")
				Save.d.rides += 1
				G.U.banner("Dragon rider", "Steer through the ducks")
				g.do_roar(5.)
				P.mount()
				P.ride_k = g.info.s * g.info.wing
				target = P.s + 50.
				leap = d - Vector3(_across(d.z), base(P.s) - base(P.s + d.z), 0)
				span = 1.15 * sqrt(maxf(1., g.info.s / 1.5))
				off = 0.
				Sfx.play("boost", 0., .7)
				Sfx.play("wing", 2.)
			g.tuck = 1.
			# the rider leaps first, then the dragon slides in underneath and climbs once the ring is down
			var k := clampf(pt / span, 0., 1.)
			var under := smoothstep(.38, .95, k)
			var up := smoothstep(span, span + 2.4, pt)
			if k > .5:
				g.whip = lerpf(g.whip, 0., minf(1., dt * 4.))
			var seat: float = 1.13 * g.info.s
			if k < .6:
				P.tx = P.x # in the air there is nothing to steer against
			var dz := lerpf(leap.z, 0., under)
			d = Vector3(lerpf(_across(dz) + leap.x, P.x - off, under), lerpf(leap.y, 21., up), dz)
			g.turn = lerpf(g.turn, clampf(P.vx * .09, -1.2, 1.2) * smoothstep(.55, .9, k), minf(1., dt * 6.)) # no bank while the tail is beside the rider
			g.pitch = lerpf(g.pitch, .30 * smoothstep(0., .25, up) * (1. - up), minf(1., dt * 3.))
			g.carry = move_toward(g.carry, 1., dt * 2.)
			g.glide = .40 + .30 * sin(t * .9)
			g.flap_speed = 1.2
			at(g, P.s + d.z, d.x, d.y, -g.turn * .35)
			g.position.y += base(P.s) - base(P.s + d.z) # both measure from the same water
			while target < P.s + 130. and pt < 7.5:
				target += 5.
				var i := int(target / 5.)
				W.hang(target, sin(target * .032 + side) * 6.5, 21. + seat, 2 if i % 9 == 0 else 0)
			if pt > 9.5 or (pt > 2.5 and sky_ends(90.)):
				next(5)
		4:
			g.glide = 0.
			g.flap_speed = 1.4
			d += Vector3(side * 9., 9., 34.) * dt
			g.pitch = lerpf(g.pitch, .4, minf(1., dt * 2.))
			at(g, P.s + d.z, d.x, d.y)
			if pt > 2.6:
				_end()
		5:
			if once():
				P.dismount()
				g.do_roar(2.)
				G.add_score(1000, "DRAGON RIDE")
			# drops away from under the ring before it turns and climbs
			g.turn = lerpf(g.turn, side * smoothstep(.12, .4, pt), minf(1., dt * 9.))
			g.pitch = lerpf(g.pitch, .25 * smoothstep(.45, .9, pt), minf(1., dt * 5.))
			d += Vector3(side * 18. * maxf(1., g.info.s / 1.05) * smoothstep(0., .28, pt), lerpf(-15., 15., smoothstep(.45, 1.2, pt)), 26.) * dt
			g.whip = lerpf(g.whip, side * .055, minf(1., dt * 5.))
			at(g, P.s + d.z, d.x, d.y, -side * .3, dt * 4.)
			if pt > 2.6:
				_end()
	if g and ev != "":
		g.animate(dt)
		if P.ride:
			_seat(g, dt)

## the rider's place across the way, as seen by something `dz` metres ahead: differs from P.x on a bend
func _across(dz: float) -> float:
	var F := W.T.frame(P.s + dz, 0., 0.)
	return (W.T.pos(P.s, P.x, 0.) - F.origin).dot(F.basis.x)

## up over the back in one arc, down onto the saddle, then carried by it
func _seat(g: Dragon, dt: float) -> void:
	var S := g.saddle()
	var F := W.T.frame(P.s, 0., base(P.s))
	var k := clampf(pt / span, 0., 1.) if ph == 3 else 1.
	var T := S
	if k < 1.:
		var A := W.T.frame(P.s, P.x, base(P.s) + P.ride_from)
		var j := smoothstep(.62, .98, k) # over the spot until the back is nearly there
		T.origin = A.origin.lerp(S.origin, j)
		T.origin.y = lerpf(A.origin.y, S.origin.y, smoothstep(0., .58, k)) + sin(PI * pow(k, .85)) * 1.25 * g.info.s
		T.basis = Basis(P.basis.get_rotation_quaternion().slerp(S.basis.get_rotation_quaternion(), j))
	elif landed != P.s and pt - dt < span:
		landed = P.s
		P.squash_v -= 5.
		Sfx.play("splash", -9., 1.6)
	off = lerpf(off, (S.origin - g.position).dot(F.basis.x), minf(1., dt * 10.))
	P.perch(T, T.origin.y - F.origin.y)

## let the last flames die before the next lane is marked
func _dragon_end(g: Dragon, dt: float) -> void:
	for m in marks:
		m.visible = false
	g.breath = move_toward(g.breath, 0., dt * 5.)
	g.animate(dt)

func _fire_mat(col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/flame.gdshader")
	m.set_shader_parameter("col", col)
	return m

func _sheet(q: MeshInstance3D, v: PackedVector3Array, u: PackedVector2Array, k: PackedColorArray, rows: int) -> void:
	var ix := PackedInt32Array()
	for r in v.size() / (rows * 2):
		for i in rows - 1:
			var a := r * rows * 2 + i * 2
			ix.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_TEX_UV] = u
	A[Mesh.ARRAY_COLOR] = k
	A[Mesh.ARRAY_INDEX] = ix
	var am_: ArrayMesh = q.mesh
	am_.clear_surfaces()
	am_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)

## fire standing on every marked lane, spreading toward the player, and the breath that lights it
func _blaze(g: Dragon, since: float) -> void:
	wall.visible = burn > 0.
	beam.visible = burn > 0. and since < .8
	if burn <= 0. or W.haz.is_empty():
		return
	for q in [wall, beam]:
		q.material_override.set_shader_parameter("col", g.info.g)
		q.material_override.set_shader_parameter("amt", burn)
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var k := PackedColorArray()
	const R := 15
	var front := lerpf(30., -3., smoothstep(0., .22, since))
	for h in W.haz:
		for j in 4:
			var x: float = h.x + (j - 1.5) * h.hw * .56
			for i in R:
				var a := lerpf(front, 31., i / float(R - 1))
				var s := P.s + a
				var p := W.T.pos(s, x + sin(a * 1.3 + j * 2.) * .25, base(s) + swell(s) - .25)
				var hh := (2.6 + .7 * sin(a * .8 + j * 1.7)) * (.55 + .45 * burn)
				var e := smoothstep(front, front + 3., a) * smoothstep(31., 27., a)
				v.append_array([p, p + Vector3(0, hh, 0)])
				u.append_array([Vector2(s, 0), Vector2(s, 1)])
				k.append_array([Color(j * .23, .5, 0, e), Color(j * .23, .5, 0, e)])
	_sheet(wall, v, u, k, R)
	v.clear()
	u.clear()
	k.clear()
	var m := g.bone_pos("head", Vector3(0, -.15, -1.6))
	var hit := maxf(front, 2.) + 4.
	var to := W.T.pos(P.s + hit, W.haz[0].x, base(P.s + hit) + .4)
	var dir := (to - m)
	var sx := dir.cross(Vector3.UP).normalized()
	var sy := sx.cross(dir).normalized()
	for j in 3:
		var w := sx.rotated(dir.normalized(), PI * j / 3.)
		for i in 9:
			var a := i / 8.
			var p := m + dir * a + sy * sin(a * PI) * 1.2
			var r := lerpf(.4, 2.5, pow(a, .8))
			for side_ in [-1., 1.]:
				v.append(p + w * r * side_)
				u.append(Vector2(side_ * r, a * .5 + .05))
				k.append(Color(j * .31, side_ * .5 + .5, 0, 1.))
	_sheet(beam, v, u, k, 9)

func _flame(col: Color, w: float) -> void:
	var m: ParticleProcessMaterial = fire.process_material
	m.emission_box_extents = Vector3(w * .8, .2, 15.)
	m.color_ramp = FX.ramp(Color(1, .9, .6, .95), Color(col, .9), Color(col.darkened(.5), 0))
	fire.restart()
	fire.emitting = true

# ---------------------------------------------------------------- colossus: ride between its legs
func _colossus(dt: float) -> void:
	var b := c as Beast
	if once():
		b = _take(sp)
		c = b
		target = P.s + 105.
		b.speed = 1.9
		b.run = 0.
		b.lunge = 0.
		b.step_cb = _foot
		say(b.info.name, "Ride between its legs")
		for k in ["f3L", "f3R", "h3L", "h3R"]:
			danger(0., 99., 1.6, 1.5, 99., true)["k"] = k
	target += dt * 8.5
	at(b, target, 0., -.35)
	b.look = sin(t * .7) * .6
	b.animate(dt)
	for h in W.haz:
		var p := b.bone_pos(h.k)
		var q := track(p)
		h.s = q.x
		h.x = q.y
		h.armed = p.y + W.T.oy - base(q.x) < 3.2
	if n == 0 and target - P.s < 62.:
		n = 1
		b.do_roar("roar_beast", 10.)
		shake(.6)
	if target < P.s - 26. or t > 22.:
		if stat.hits == 0:
			G.add_score(500, "UNDER THE GIANT")
		_end()

func _foot(k: String) -> void:
	if ev != "colossus" or c == null:
		return
	var q := absf(target - P.s)
	if q < 120.:
		var p := c.bone_pos(k[0] + "3" + k[1])
		var f := track(p)
		shake(clampf(.75 - q / 90., .0, .7))
		Sfx.play3d("bump", p, 8., .45)
		Sfx.play3d("splash", p, 5., .6)
		spray(f.x, f.y, 1.2)

# ---------------------------------------------------------------- pack hunter: runs the shallows, pounces on your line
func _stalker(dt: float) -> void:
	var b := c as Beast
	var hw := W.sec_at(P.s).hw(P.s) - .6
	match ph:
		0:
			if once():
				if b == null:
					b = _take(sp)
					c = b
					b.speed = 12.
					b.run = 1.
					b.step_cb = Callable()
					say(b.info.name, "It pounces on your line")
					b.do_roar("roar_predator", 6.)
					d = Vector3(side * hw, 0., -16.)
			d = d.lerp(Vector3(side * hw, 0., 9.), minf(1., dt * 2.4))
			b.look = side * .8
			b.lunge = 0.
			if pt > (2. if n == 0 else .8):
				next()
		1:
			if once():
				aim = clampf(P.x, -hw + 1., hw - 1.)
				lane(Color(1, .35, .1))
				danger(P.s, aim, 1.35, 1.8, 2.6).lane = true
				Sfx.play("roar_predator", -5., 1.1)
			var q := pt / lerpf(1.2, .9, diff())
			var h: Dictionary = W.haz[0]
			h.s = P.s + 1.
			h.armed = q > .92 and q < 1.1
			lay(marks[0], P.s - 3., P.s + 18., aim, 3.2)
			if q < .55:
				d = d.lerp(Vector3(side * hw, 0., 11.), minf(1., dt * 3.))
			else:
				var k := smoothstep(.55, 1., q)
				d = Vector3(lerpf(side * hw, aim, k), 3.2 * sin(PI * clampf((q - .55) / .5, 0., 1.)), lerpf(11., 1., k))
			b.lunge = smoothstep(.45, .7, q) * (1. - smoothstep(1., 1.15, q))
			if q > 1.04 and target != float(n) + .5:
				target = n + .5
				shake(.35)
				Sfx.play("splash", 0., .8)
				spray(P.s + 1.5, aim, .8)
			if q > 1.22:
				unmark(marks[0])
				W.haz.clear()
				side = -side
				n += 1
				next(2 if n >= 4 else 0)
		2:
			d += Vector3(side * 5., 0., -13.) * dt
			b.lunge = 0.
			if pt > 1.8:
				_end()
				return
	b.animate(dt)
	at(b, P.s + d.z, d.x, d.y - .15, (.8 * -side if ph == 1 and pt > .5 else 0.), dt * 9.)
	foam_t -= dt
	if foam_t < 0. and d.y < .2:
		foam_t = .13
		FX.burst(self, b.position, Color(.92, .97, 1, .6), 9, 4.5, .28, false, .5, -12.)

# ---------------------------------------------------------------- serpents and worms: strike the marked spot
func _strike(dt: float) -> void:
	var w := c as Serpent
	var land: bool = sp != "sea_serpent"
	var hw := W.sec_at(P.s).hw(P.s)
	var T := lerpf(1.35, 1.05, diff())
	if w == null:
		w = _take(sp if Serpent.KINDS.has(sp) else "sand_worm")
		c = w
		say(w.info.name, "It strikes where the ring glows")
		Sfx.play("roar_worm", 0., 1.4 if not land else .9)
		Sfx.play("collapse" if land else "splash", 0., .8)
		shake(.7)
		d = Vector3(side * 12., 2., 46.)
		_erupt(side * (hw + 7.), 1.8)
	match ph:
		0:
			d = d.lerp(Vector3(side * 5., 12.5 + sin(t * 2.), 34.), minf(1., dt * 2.5))
			w.mouth = .3 + .3 * sin(t * 3.)
			if pt > (2. if n == 0 else .8):
				next()
		1:
			if once():
				target = P.s + P.vs * T
				aim = clampf(P.x, -hw + 1.8, hw - 1.8)
				ring(w.info.g, 2.7)
				danger(target, aim, 1.8, 1.8, 6.)
				Sfx.play("roar_worm", -4., 1.7)
			var q := pt / T
			put(marks[0], target, aim)
			(marks[0] as MeshInstance3D).material_override.set_shader_parameter("t", q)
			w.mouth = 1.
			var h: Dictionary = W.haz[0]
			if q < .55:
				d = d.lerp(Vector3(lerpf(side * 5., aim, .3), 15., target - P.s + 8.), minf(1., dt * 4.))
			elif q < .86:
				d = d.lerp(Vector3(aim, .8, target - P.s), minf(1., dt * 16.))
			else:
				# the head whips back past the bank, never across the way ahead
				var o := smoothstep(.86, 1.12, q)
				d = Vector3(lerpf(aim, side * (hw + 7.), sqrt(o)), lerpf(.8, 13., o), lerpf(target - P.s, 30., o))
			if q > .72 and not h.armed:
				h.armed = true
				shake(.6)
				Sfx.play("splash", 3., .7)
				spray(target, aim, 1.6)
			if q > .98:
				h.armed = false
			if q > 1.15:
				unmark(marks[0])
				W.haz.clear()
				side = -side
				n += 1
				next(2 if n >= 4 else 0)
		2:
			d += Vector3(side * 14., -15., 4.) * dt
			if pt > 1.8:
				_end()
				return
	_coil(w, dt)

## the body hangs from the head to a hole beside the route
func _coil(w: Serpent, dt: float) -> void:
	var hw := W.sec_at(P.s).hw(P.s)
	var hd := W.T.pos(P.s + d.z, d.x, base(P.s + d.z) + d.y)
	var bx := side * (hw + 8.)
	if absf(am.get("bx", bx) - bx) > .01:
		pass
	am["bx"] = lerpf(am.get("bx", bx), bx, minf(1., dt * 5.))
	var bs := W.T.pos(P.s + 44., am.bx, base(P.s + 44.) - 9.)
	var look := (P.position - hd).normalized() if d.y > 4. else (Vector3(0, -1, 0) - W.T.frame(P.s, 0, 0).basis.x * signf(am.get("bx", side)) * 1.6 + W.T.frame(P.s, 0, 0).basis.z * .2).normalized()
	var F := W.T.frame(P.s + 44., 0., 0.).basis
	w.position = Vector3.ZERO
	w.rotation = Vector3.ZERO
	w.scale = Vector3.ONE
	var tt := t
	var sd := signf(am.bx)
	w.follow(func(u: float) -> Vector3:
		if u < .55:
			var k := maxf(u, -.1) / .55
			var i := 1. - k
			return hd * i * i * i + (hd - look * 12.) * 3. * i * i * k + (bs + Vector3(0, 17., 0)) * 3. * i * k * k + bs * k * k * k
		var k := (u - .55) / .45
		return bs + F.x * (sd * k * 14.) + Vector3(0, 5. * minf(1., k * 5.) + 6. * sin(k * 7. + tt * 2.) * (1. - k), 0) - F.z * (k * 22.))
	foam_t -= dt
	if foam_t < 0.:
		foam_t = .28
		_erupt(am.bx, .55)

func _erupt(x: float, k: float) -> void:
	spray(P.s + 44., x, k, {"sand_worm": Color(.80, .62, .44, .8), "ember_worm": Color(.40, .30, .28, .85)}.get(sp, Color(.92, .97, 1., .8)))

# ---------------------------------------------------------------- whale: breach, then ride the swell it throws
func _whale(dt: float) -> void:
	var w := c as Drifter
	match ph:
		0:
			if once():
				w = _take("whale")
				c = w
				say(w.info.name, "It is breaching")
				Sfx.play("song_whale", 3.)
			var q := pt / 3.4
			var a := q * PI
			var s := P.s + 50.
			var F := W.T.frame(s, 0., 0.).basis
			at(w, s, side * cos(a) * 30., -8. + sin(a) * 25.)
			var v := F.x * (-side * sin(a) * 30.) + Vector3(0, cos(a) * 25., 0) + F.z * 5.
			w.look_at(w.position + v, Vector3.UP if absf(v.normalized().y) < .95 else F.z)
			w.scale = w.get_meta("sc")
			w.bend = -cos(a) * .9
			w.beat = 1.
			for i in 2:
				if q > [.13, .88][i] and n == i:
					n += 1
					Sfx.play("splash", 4., .6)
					spray(s, side * cos(a) * 28., 3.)
					spray(s + 3., side * cos(a) * 26., 2.4)
					shake(.6)
			if q >= 1.:
				next()
		1:
			if once():
				G.U.banner("The swell is coming", "Tap to catch it")
				prompt = "SURF"
				_make_wave()
			wave_h = lerpf(wave_h, 2.2, minf(1., dt * 1.5))
			_wave(P.s - 26. + pt * 8.5)
			_escort(w, dt)
			if P.bot and pt > 1.2:
				interact()
			elif pt > 3.1:
				prompt = ""
				spray(P.s, P.x, 1.2)
				Sfx.play("splash", 0.)
				next(3)
		2:
			if once():
				stat.rides += 1
				Goals.add("ride")
				Save.d.rides += 1
				P.mount()
				P.ride_h = P.h - base(P.s)
				target = P.s + 24.
				G.U.banner("Wave rider", "Carve for the ducks")
				Sfx.play("splash", 2., .8)
			wave_h = lerpf(wave_h, 5.6 if pt < 8.5 else .6, minf(1., dt * 1.6))
			_wave(P.s + 2.)
			P.ride_h = lerpf(P.ride_h, wave_h * .95 + .2 + WorldGen.wave(P.s, P.x, W.time) * .4, minf(1., dt * 6.))
			P.ride_roll = -P.vx * .03
			P.ride_wet = true
			_escort(w, dt)
			while target < P.s + 110. and pt < 6.5:
				target += 5.
				W.hang(target, sin(target * .045 + side) * 6.5, 5.9, 2 if int(target / 5.) % 9 == 0 else 0)
			if pt > 9.8 or (pt > 2. and sky_ends(60.)):
				P.dismount(0.)
				G.add_score(800, "WAVE RIDE")
				next(3)
		3:
			wave_h = lerpf(wave_h, 0., minf(1., dt * 2.5))
			_wave(P.s + 2.)
			_escort(w, dt)
			if pt > 1.8:
				_end()
				return
	w.animate(dt)

func _escort(w: Drifter, dt: float) -> void:
	var s := P.s + 27.
	var y := sin(t * 1.1)
	var p := W.T.pos(s, side * 25., base(s) - 2.6 + y * 2.6)
	w.position = w.position.lerp(p, minf(1., dt * 3.))
	w.rotation = Vector3(cos(t * 1.1) * .2, lerp_angle(w.rotation.y, -W.T.yaw(s), minf(1., dt * 4.)), 0.)
	w.bend = -y * .3
	foam_t -= dt
	if foam_t < 0. and y > -.2:
		foam_t = .5
		spray(s, side * 25., .8)

func _make_wave() -> void:
	wave_h = 0.
	if wave_m == null:
		var g := Geo.new()
		var B := g.buf("~tide")
		var R := 44
		var C := 30
		for i in R + 1:
			var z := lerpf(34., -26., i / float(R))
			var h := _bump(-z)
			var sl := (_bump(-z + .2) - _bump(-z - .2)) / .4
			for j in C + 1:
				var x := lerpf(-62., 62., j / float(C))
				var e := smoothstep(62., 34., absf(x))
				var crest := smoothstep(.80, 1., h) * .34 + smoothstep(.10, .0, h) * .1
				g.vert(B, Vector3(x, h * e, z), Vector3(0, 1, sl * 3. * e).normalized(), Vector3.RIGHT, Color(.9, .8, crest * e, 1.), Vector2(x, -z))
		for i in R:
			for j in C:
				var a := i * (C + 1) + j
				B.ix.append_array([a, a + C + 1, a + 1, a + 1, a + C + 1, a + C + 2])
		wave_m = g.commit()
	var m := MeshInstance3D.new()
	m.mesh = wave_m
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 40.
	prop = m
	add_child(m)

## steep face ahead of the crest, long back behind it
func _bump(z: float) -> float:
	return exp(-pow(z / (6.5 if z > 0. else 15.), 2.))

func _wave(s: float) -> void:
	prop.transform = W.T.frame(s, 0., base(s) - .22)
	prop.scale = Vector3(1., maxf(.01, wave_h + .1), 1.)

# ---------------------------------------------------------------- gravity bloom: float
func _jelly(dt: float) -> void:
	var j := c as Drifter
	match ph:
		0:
			if once():
				j = _take("jelly")
				c = j
				say(j.info.name, "Its field bends gravity")
				Sfx.play("call_alien", 2.)
				var q := SphereMesh.new()
				q.radius = 8.
				q.height = 16.
				prop = FX.glow(4, Color(.25, .9, .85, .32), q)
				add_child(prop)
				d = Vector3(0, 28., 80.)
			d = d.lerp(Vector3(0, 11.5, 26.), minf(1., dt * 1.6))
			if pt > 2.2:
				next()
		1:
			if once():
				prompt = "FLOAT"
				G.U.banner("Gravity field", "Tap to rise")
			d = d.lerp(Vector3(P.x * .5, 10.5, 17.), minf(1., dt * 2.))
			if P.bot and pt > .8:
				interact()
			elif pt > 4.5 or sky_ends(120.):
				prompt = ""
				next(3)
		2:
			if once():
				stat.rides += 1
				Goals.add("ride")
				Save.d.rides += 1
				P.mount()
				P.ride_h = P.h - base(P.s)
				target = P.s + 24.
				Sfx.play("call_alien", 0., 1.4)
			var hh := 8. + 2.6 * sin(P.s * .035)
			P.ride_h = lerpf(P.ride_h, hh, minf(1., dt * 1.8))
			P.ride_roll = -P.vx * .05
			P.flip_v = .9
			d = d.lerp(Vector3(P.x * .6, P.ride_h + 7.5, 11.), minf(1., dt * 2.4))
			while target < P.s + 120. and pt < 6.5:
				target += 5.
				W.hang(target, sin(target * .04 + side) * 6., 8.4 + 2.6 * sin(target * .035), 2 if int(target / 5.) % 9 == 0 else 0)
			if pt > 8.5 or (pt > 2. and sky_ends(70.)):
				P.dismount(2.)
				G.add_score(800, "ZERO GRAVITY")
				next(3)
		3:
			d += Vector3(0, 9., 10.) * dt
			if pt > 1.8:
				_end()
				return
	at(j, P.s + d.z, d.x, d.y)
	j.animate(dt)
	if prop:
		prop.position = P.position + Vector3(0, .4, 0) if ph == 2 else j.position - Vector3(0, 2., 0)
		prop.scale = prop.scale.lerp(Vector3.ONE * (.30 if ph == 2 else 1.), minf(1., dt * 3.))

# ---------------------------------------------------------------- falling fire
func _meteors(_dt: float) -> void:
	if once():
		G.U.banner("Falling fire", "Read the rings")
		Sfx.play("explosion", -6., .6)
	if t > 1. and t < 9. and pt > lerpf(.95, .6, diff()):
		pt = 0.
		n += 1
		var x := B._pick(P.s + P.vs * 1.5, 1.7)
		if not is_nan(x):
			_drop(P.s + P.vs * 1.5, x)
	if t > 11.3:
		_end()

func _drop(s: float, x: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = W.lib.r_e0[0]
	m.scale = Vector3.ONE * (1.5 / maxf(.2, ZoneFar.box.r_e0.size.x))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var f := MeshInstance3D.new()
	f.mesh = ArrayMesh.new()
	f.material_override = _fire_mat(Color(1, .40, .07))
	f.material_override.set_shader_parameter("speed", 4.)
	f.material_override.set_shader_parameter("len", 4.)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var k := PackedColorArray()
	for j in 3:
		var w := Vector3.RIGHT.rotated(Vector3.FORWARD, PI * j / 3.)
		for i in 7:
			var e := i / 6.
			for sd in [-1., 1.]:
				v.append(Vector3(0, 0, -1.6 + e * 13.) + w * sd * lerpf(2.1, .8, e))
				u.append(Vector2(sd * 1.4, .06 + e * .94))
				k.append(Color(j * .31, sd * .5 + .5, 0, 1))
	_sheet(f, v, u, k, 7)
	add_child(f)
	var r := ring(Color(1, .5, .12), 2.4)
	put(r, s, x)
	rocks.append({node = m, fx = f, ring = r, s = s, x = x, t = 0., h = danger(s, x, 1.7, 1.7, 5.)})

func _rocks(dt: float) -> void:
	for i in range(rocks.size() - 1, -1, -1):
		var r: Dictionary = rocks[i]
		r.t += dt
		var q: float = r.t / 1.4
		if q < 1.:
			put(r.ring, r.s, r.x)
			r.ring.material_override.set_shader_parameter("t", q)
			r.node.position = W.T.pos(r.s + 16. * (1. - q), r.x + 9. * (1. - q) * side, base(r.s) + 42. * (1. - q))
			r.node.rotate_x(dt * 7.)
			r.fx.position = r.node.position
			var F := W.T.frame(r.s, 0., 0.).basis
			r.fx.look_at(r.node.position + F.z * 16. - F.x * 9. * side - Vector3(0, 42., 0))
		elif r.node.visible:
			r.node.visible = false
			r.fx.visible = false
			r.h.armed = true
			spray(r.s, r.x, 1.5)
			FX.burst(self, W.T.pos(r.s, r.x, base(r.s) + .5), Color(1, .45, .1), 40, 12., .7, true, .7, -8.)
			light(W.T.pos(r.s, r.x, base(r.s) + 2.), Color(1, .5, .15), 9.)
			Sfx.play3d("explosion", r.fx.position, 3., randf_range(.9, 1.2))
			if absf(r.s - P.s) < 40.:
				shake(.5)
		elif q > 1.18:
			W.haz.erase(r.h)
			if marks.has(r.ring):
				unmark(r.ring)
			if q > 1.5:
				r.node.queue_free()
				r.fx.queue_free()
				rocks.remove_at(i)

# ---------------------------------------------------------------- distant life
func _ambient(dt: float) -> void:
	amb_t -= dt
	var z: int = G.zone
	if amb == null and amb_t <= 0. and ev == "" and Perf.level > 0 and z != 1 and W.sec_at(P.s).dark < .3:
		var k: String = {0: "storm", 2: "elder", 3: "fire", 4: "ice", 5: "storm", 6: "whale", 7: ["manta", "jelly", "aurora"][rng.randi() % 3], 8: "fire", 9: "ice", 10: "storm", 11: "storm"}[z]
		amb = _take(k)
		am = {s = P.s + 230., x = (-1. if rng.randf() < .5 else 1.) * rng.randf_range(24., 48.), up = rng.randf_range(30., 44.), v = 13., bx = 0.}
		if k == "whale":
			am.merge({x = signf(am.x) * 46., up = -4., v = 12.}, true)
		elif amb is Dragon:
			amb.breath = 0.
			amb.pitch = 0.
			amb.look = Vector2.ZERO
			amb.tuck = 1.
	if amb:
		am.s += am.v * dt
		var up: float = am.up
		if amb.species == "whale":
			up += 4. * sin(amb.t * .8)
			(amb as Drifter).bend = -.3 * sin(amb.t * .8)
		else:
			am.x -= signf(am.x) * dt * 2.
		at(amb, am.s, am.x, up)
		amb.call("animate", dt)
		if amb is Dragon:
			amb.glide = .5 + .5 * sin(amb.t * .5)
			amb.turn = -signf(am.x) * .2
		if am.s < P.s + 120. and not am.has("r"):
			am.r = 1
			Sfx.play3d("roar_dragon" if amb is Dragon else ("song_whale" if amb.species == "whale" else "call_alien"), amb.position, 1.)
		if am.s < P.s - 22. or ev != "" or W.sec_at(P.s).dark > .5:
			_retire(amb)
			amb = null
			amb_t = rng.randf_range(6., 13.)
