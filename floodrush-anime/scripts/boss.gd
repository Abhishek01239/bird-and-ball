class_name Boss extends RefCounted
## The boss chase: a giant with a health bar, three stages of attacks and a way to hit back.
## Sparks drift in the water; every one collected flies at the boss and takes a ninth of its strength.
## All attacks are marked first and leave part of the width free. It ends in its fall, or it gives up and leaves.
const HP := 9
const LIMIT := 72. ## seconds until it gives up
const KIND := {
	tyrant = {name = "Storm Tyrant", sub = "Collect sparks to strike back", won = "TYRANT DEFEATED"},
	leviathan = {name = "Leviathan", sub = "Collect sparks to strike back", won = "LEVIATHAN DEFEATED"}}
var E: Wild
var P: PlayerTube
var W: WorldGen
var G: Node
var hp := HP
var shown := 1.
var stage := 0
var won := false
var atk := "" ## running attack
var at := 0. ## time in it
var lull := 0. ## pause before the next
var turn := 0
var bolts: Array = [] ## [node, progress, from]
var spouts: Array = [] ## [{ring, h, s, x, t, T}]
var spark_t := 0.
var sparks := 0
var flinch := 0.
var used := {}
var waves := 0
var idle_bolts: Array = []

func _init(e: Wild) -> void:
	E = e
	P = e.P
	W = e.W
	G = e.G

func clear() -> void:
	for b in bolts:
		_shelve(b[0])
	bolts.clear()
	for q in spouts:
		if E.marks.has(q.ring):
			E.unmark(q.ring)
	spouts.clear()
	atk = ""
	flinch = 0.

func title() -> String:
	return KIND[E.sp].name.to_upper() if KIND.has(E.sp) else ""

func _shelve(q: Node3D) -> void:
	q.visible = false
	idle_bolts.append(q)

func _bolt() -> Node3D:
	var q: MeshInstance3D
	if idle_bolts.is_empty():
		var s := SphereMesh.new()
		s.radius = .42
		s.height = 1.7
		s.radial_segments = 12
		s.rings = 6
		q = FX.glow(4, Powers.COL.spark, s)
		q.material_override.set_shader_parameter("power", 2.2)
		E.add_child(q)
	else:
		q = idle_bolts.pop_back()
	q.visible = true
	return q

## a spark was collected
func charge(from: Vector3) -> void:
	Sfx.play("spark", -2., 1. + .04 * (HP - hp))
	FX.burst(E, from, Powers.COL.spark, 24, 7., .2, true, .5, 0.)
	if E.ev != "boss" or E.ph >= 3:
		return
	bolts.append([_bolt(), 0., from + Vector3(0, .6, 0)])

func head() -> Vector3:
	return E.c.bone_pos("head" if E.c is Dragon else "s0")

func _hurt() -> void:
	if hp <= 0 or E.ph >= 3:
		return
	hp -= 1
	flinch = 1.
	var p := head()
	FX.burst(E, p, Powers.COL.spark, 60, 16., .7, true, .7, -4.)
	E.light(p, Powers.COL.spark, 10.)
	E.shake(.45)
	Sfx.play("boss_hit", 1., .92 + .1 * E.rng.randf())
	G.add_score(200, "HIT!")
	if hp <= 0:
		won = true
		_calm()
		E.next(3)
	elif hp % 3 == 0:
		stage += 1
		_calm()
		E.next(2)

## every attack in progress is called off
func _calm() -> void:
	atk = ""
	E.burn = 0.
	E.fire.emitting = false
	E.wall.visible = false
	E.beam.visible = false
	for m in E.marks.duplicate():
		E.unmark(m)
	spouts.clear()
	for r in E.rocks:
		r.node.queue_free()
		r.fx.queue_free()
	E.rocks.clear()
	E.D.clear()
	W.haz.clear()

func tick(dt: float) -> void:
	if E.c == null:
		_enter()
	shown = lerpf(shown, float(hp) / HP, 1. - exp(-dt * 6.))
	flinch = move_toward(flinch, 0., dt * 1.6)
	for i in range(bolts.size() - 1, -1, -1):
		var b: Array = bolts[i]
		b[1] += dt / .55
		var to := head()
		var k: float = b[1]
		var q: Node3D = b[0]
		var a: Vector3 = b[2]
		q.position = a.lerp(to, k * k) + Vector3(0, sin(minf(k, 1.) * PI) * 5., 0)
		if q.position.distance_to(to) > .5:
			q.look_at(to)
			q.rotate_object_local(Vector3.RIGHT, PI * .5)
		if k >= 1.:
			_shelve(q)
			bolts.remove_at(i)
			_hurt()
	match E.ph:
		0:
			if E.pt > 3.4:
				E.next(1)
				lull = .5
		1:
			_fight(dt)
			if E.t > LIMIT or E.sky_ends(120.):
				_calm()
				G.U.banner("It got away", "Catch more sparks next time")
				E.next(4)
		2: # reeling: a moment to breathe, sparks still float by
			if E.once():
				E.shake(1.)
				if E.c is Dragon:
					(E.c as Dragon).do_roar(9.)
				else:
					Sfx.play("roar_worm", 2., .7)
				G.U.banner(["", "It is angry", "It is furious"][stage], "%d more hits" % hp)
			if E.pt > 2.2:
				E.next(1)
				lull = .2
		3:
			if E.once():
				Sfx.play("boss_down", 3.)
				if E.c is Dragon:
					(E.c as Dragon).do_roar(9., )
				E.shake(1.)
				G.buzz(200)
				W.planner.boss_end(P.s)
				P.safe = maxf(P.safe, 3.)
				E.d.x = clampf(E.d.x, -9., 9.)
			if E.pt > 3.:
				_prize()
				return
		4:
			if E.once():
				W.planner.boss_end(P.s)
			if E.pt > 2.6:
				E._end()
				return
	if E.c is Dragon:
		_dragon(dt)
	elif E.c:
		_serpent(dt)

func _enter() -> void:
	if not KIND.has(E.sp):
		E.sp = "tyrant"
	hp = HP
	shown = 1.
	stage = 0
	won = false
	turn = 0
	spark_t = 1.
	sparks = 0
	waves = 0
	used.clear()
	E.c = E._take(E.sp)
	G.U.banner(KIND[E.sp].name, KIND[E.sp].sub)
	Sfx.play("boss", 2.)
	E.shake(1.)
	if E.c is Dragon:
		(E.c as Dragon).do_roar(10.)
		E.d = Vector3(E.side * 20., 30., -60.)
	else:
		E.d = Vector3(E.side * 12., 2., 50.)
		E._erupt(E.side * 16., 2.)

# ---------------------------------------------------------------- the fight
func _fight(dt: float) -> void:
	# sparks drift past all the time, more of them once one has been missed for a while
	spark_t -= dt
	if spark_t <= 0.:
		spark_t = .6
		if _spark():
			sparks += 1
			spark_t = 2.2
	if atk == "":
		lull -= dt
		if lull > 0. or not P.alive:
			return
		var L: Array = {tyrant = [["lane", "fire"], ["lanes", "fire", "wave"], ["wave", "lanes", "fires", "lanes"]],
			leviathan = [["strike", "spout"], ["wave", "strike", "spouts"], ["waves", "strike", "spouts", "strike"]]}[E.sp][stage]
		atk = L[turn % L.size()]
		turn += 1
		at = 0.
		E.fresh = true
		used[atk] = used.get(atk, 0) + 1
	at += dt
	if call("_a_" + {lanes = "lane", fires = "fire", waves = "wave", spouts = "spout"}.get(atk, atk), dt):
		atk = ""
		lull = [1.0, .8, .55][stage]
		if E.sp == "tyrant" and stage < 2 or E.sp == "leviathan":
			E.side = -E.side

## a spark ahead, within reach, on clear water and outside whatever is marked right now
func _spark() -> bool:
	var s := P.s + P.vs * 2.3
	var q := W.sec_at(s)
	if not q.ready or q.root == null or q.dark > .3:
		return false
	var hw := minf(q.hw(s) - 1.2, 7.5)
	for i in 10:
		var x := clampf(P.x + E.rng.randf_range(-5.5, 5.5), -hw, hw)
		var free := Guard.open(W, s - 4., s + 3., x - .8, x + .8, .3)
		for h in W.haz:
			if not h.has("hop") and absf(x - h.x) < h.hw + 1.:
				free = false
		if free:
			W.hang(s, x, q.off(s, x) + .72, Powers.SPARK)
			E.spray(s, x, .4, Color(.6, 1., 1., .7))
			return true
	return false

## would a way past still be open with this spot taken as well?
func _clear_of(s: float, x: float, hw: float, hl: float) -> bool:
	var L := [[s - hl - 1., s + hl + 1., x - hw - 1., x + hw + 1.]]
	for h in W.haz:
		if not h.has("hop"):
			L.append([h.s - h.hl - 1., h.s + h.hl + 1., h.x - h.hw - 1., h.x + h.hw + 1.])
	return Guard.escape(W, P.s + 3., P.x, 48., L)

## aims at the rider in turn with places beside, keeping a way open; NAN if there is none
func _pick(s: float, r: float) -> float:
	var hw := W.sec_at(s).hw(s) - r - .1
	for i in 5:
		var x := clampf(P.x + [0., 4.8, -4.8, 0., 6.][(E.n + i) % 5] * E.side, -hw, hw)
		if _clear_of(s, x, r, r):
			return x
	return NAN

func _a_lane(dt: float) -> bool:
	var g := E.c as Dragon
	var T: float = [1.35, 1.2, 1.05][stage]
	if E.once():
		var hw := W.sec_at(P.s + 14.).hw(P.s + 14.) - 1.7
		E.aim = clampf(P.x, -hw, hw)
		var xs := [E.aim]
		if atk == "lanes":
			for e: float in [6.4, -6.4]:
				if absf(E.aim + e) <= hw and xs.size() < 1 + stage and hw > 6.5:
					xs.append(E.aim + e)
		for x: float in xs:
			E.lane(g.info.g)
			E.danger(P.s, x, 1.65, 17., 7.)
		Sfx.play("warn", -5.)
	for i in mini(E.marks.size(), W.haz.size()):
		W.haz[i].s = P.s + 14.
		E.lay(E.marks[i], P.s - 4., P.s + 32., W.haz[i].x, 3.9)
	var on := at > T and at < T + .8
	E.burn = move_toward(E.burn, 1. if on else 0., dt * (5. if on else 3.5))
	E._blaze(g, at - T)
	g.breath = move_toward(g.breath, 1. if at > T - .25 and at < T + .8 else (.5 if at < T else 0.), dt * 5.)
	g.look = g.look.lerp(Vector2(clampf((E.d.x - E.aim) * .05, -.5, .5), -.78), minf(1., dt * 5.))
	if on and not W.haz.is_empty():
		if not W.haz[0].armed:
			for h in W.haz:
				h.armed = true
			Sfx.play3d("fire", g.global_position, 9., .75)
			E._flame(g.info.g, W.haz[0].hw)
		E.fire.transform = W.T.frame(P.s + 13., E.aim, E.base(P.s + 13.) + .5)
		E.fire.rotation.x = atan(W.T.slope(P.s + 13.))
		E.light(W.T.pos(P.s + 9., E.aim, E.base(P.s) + 3.), g.info.g, 9.)
		E.shake(.32)
	elif at >= T + .8:
		E.fire.emitting = false
		for h in W.haz:
			h.armed = false
		for m in E.marks:
			m.visible = false
		if E.burn <= 0.:
			for m in E.marks.duplicate():
				E.unmark(m)
			W.haz.clear()
			E.wall.visible = false
			E.beam.visible = false
			return true
	return false

## burning rocks on marked rings, one after another
func _a_fire(_dt: float) -> bool:
	var many := 5 if atk == "fires" else 3
	if E.once():
		E.n = 0
	if E.n < many and at > E.n * [.62, .55, .46][stage]:
		var x := _pick(P.s + P.vs * 1.42, 1.7)
		if not is_nan(x):
			E._drop(P.s + P.vs * 1.42, x)
		E.n += 1
	return E.n >= many and E.rocks.is_empty()

## a wall of water across the whole route: hop it. In its rage the serpent sends two
func _a_wave(_dt: float) -> bool:
	var many := 2 if atk == "waves" else 1
	if E.once():
		E.n = 0
	if E.n < many and at > .35 + E.n * 1.5:
		if E.D.ridge("breaker", .95):
			waves += 1
			E.n += 1
			E.shake(.5)
		elif at > 4.:
			return true
	return E.n >= many and E.D.movers.is_empty()

## the serpent's own strike: ring, then the head comes down on it
func _a_strike(dt: float) -> bool:
	var T: float = [1.4, 1.25, 1.1][stage]
	var w := E.c as Serpent
	var hw := W.sec_at(P.s).hw(P.s)
	if E.once():
		E.target = P.s + P.vs * T
		E.aim = clampf(P.x, -hw + 1.8, hw - 1.8)
		spouts.append({ring = E.ring(w.info.g, 2.9), h = E.danger(E.target, E.aim, 1.9, 1.9, 6.), s = E.target, x = E.aim, t = 0., T = T, head = true})
		Sfx.play("roar_worm", -3., 1.5)
	var q := at / T
	w.mouth = 1.
	if q < .5:
		E.d = E.d.lerp(Vector3(lerpf(E.side * 5., E.aim, .3), 16., E.target - P.s + 9.), minf(1., dt * 4.))
	elif q < .78:
		E.d = E.d.lerp(Vector3(E.aim, .8, E.target - P.s), minf(1., dt * 16.))
	else:
		var o := smoothstep(.78, .98, q)
		E.d = Vector3(lerpf(E.aim, E.side * (hw + 8.), sqrt(o)), lerpf(.8, 14., o), lerpf(E.target - P.s, 32., o))
	return q > 1.15 and spouts.is_empty()

## the sea bursts up through the rings
func _a_spout(_dt: float) -> bool:
	var many := 5 if atk == "spouts" else 3
	if E.once():
		E.n = 0
	if E.n < many and at > E.n * [.6, .5, .42][stage]:
		var s := P.s + P.vs * 1.45
		var x := _pick(s, 1.6)
		if is_nan(x):
			E.n += 1
			return false
		spouts.append({ring = E.ring((E.c as Serpent).info.g, 2.4), h = E.danger(s, x, 1.6, 1.6, 6.), s = s, x = x, t = 0., T = 1.45, head = false})
		Sfx.play("warn", -9., 1.2)
		E.n += 1
	return E.n >= many and spouts.is_empty()

func _geyser(s: float, x: float) -> void:
	var p := FX.make([70, 110, 150, 190][Perf.level], .95, .85, false)
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3.UP
	m.spread = 7.
	m.initial_velocity_min = 5.
	m.initial_velocity_max = 17.
	m.gravity = Vector3(0, -20, 0)
	m.scale_curve = FX.curve(.5, 1.1, 1.5)
	m.color_ramp = FX.ramp(Color(.92, 1, 1, .85), Color(.75, .95, 1, .55), Color(.8, .95, 1, 0))
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = .8
	p.one_shot = true
	p.explosiveness = .75
	E.add_child(p)
	p.position = W.T.pos(s, x, E.base(s))
	p.emitting = true
	E.get_tree().create_timer(1.5).timeout.connect(p.queue_free)

func _spouts(dt: float) -> void:
	for i in range(spouts.size() - 1, -1, -1):
		var q: Dictionary = spouts[i]
		q.t += dt
		var k: float = q.t / q.T
		if k < 1.:
			E.put(q.ring, q.s, q.x)
			q.ring.material_override.set_shader_parameter("t", k)
		if k > (.70 if q.head else .9) and not q.h.armed and not q.has("out"):
			q.h.armed = true
			q.out = true
			E.shake(.5)
			Sfx.play("splash", 2., .7)
			E.spray(q.s, q.x, 1.7)
			if not q.head:
				_geyser(q.s, q.x)
		if k > (.92 if q.head else 1.12):
			q.h.armed = false
			W.haz.erase(q.h)
			E.unmark(q.ring)
			spouts.remove_at(i)

# ---------------------------------------------------------------- bodies
func _dragon(dt: float) -> void:
	var g := E.c as Dragon
	var hit := flinch * flinch
	match E.ph:
		0:
			var q := smoothstep(0., 3., E.pt)
			E.d = Vector3(E.side * 20. * (1. - q), lerpf(30., 9., q), lerpf(-60., 60., q))
			g.turn = -E.side * (1. - q)
			g.glide = clampf(1.8 - E.pt, 0., .8)
			g.tuck = 1.
			g.flap_speed = 1.
			g.breath = 0.
			g.carry = 0.
			E.at(g, P.s + E.d.z, E.d.x, E.d.y, 0., 1.)
		1, 2:
			var to := Vector3(sin(E.t * .7) * 5., 7. + sin(E.t * 1.2) * .7, 60.)
			if E.ph == 2:
				to += Vector3(sin(E.pt * 9.) * 2., 3.5 * sin(minf(E.pt, 2.) * PI * .5), 6.)
			E.d = E.d.lerp(to, minf(1., dt * 2.2))
			E.at(g, P.s + E.d.z + hit * 5., E.d.x + sin(E.t * 40.) * hit * .5, E.d.y + hit * 2., PI, dt * 6.)
			g.pitch = lerpf(g.pitch, .40 - hit * .7, minf(1., dt * 5.))
			g.tuck = .35
			g.glide = 0.
			if atk != "lane" and atk != "lanes":
				g.breath = move_toward(g.breath, 0., dt * 4.)
				g.look = g.look.lerp(Vector2.ZERO, minf(1., dt * 3.))
		3:
			# the wings give out: it rolls over and goes down beside the route
			var q := E.pt
			var x := E.side * (W.sec_at(P.s + 50.).hw(P.s + 50.) + 9.)
			E.d = Vector3(lerpf(E.d.x, x, minf(1., dt * 1.6)), 7.5 + 4. * sin(minf(q, 1.) * PI) - 7. * maxf(0., q - .6) * maxf(0., q - .6), 60. + q * 3.)
			g.glide = 1.
			g.turn = lerpf(g.turn, E.side * 1.6, minf(1., dt * 2.))
			g.pitch = lerpf(g.pitch, -.7, minf(1., dt * 1.6))
			g.breath = 0.
			E.at(g, P.s + E.d.z, E.d.x, E.d.y, PI + q * .5, dt * 5.)
			if E.d.y < 1.5 and E.n != 77:
				E.n = 77
				for i in 3:
					E.spray(P.s + E.d.z + i * 5. - 5., E.d.x, 2.6)
				Sfx.play("splash", 5., .5)
				E.shake(1.)
		4:
			g.glide = 0.
			g.flap_speed = 1.4
			g.breath = 0.
			E.d += Vector3(E.side * 10., 10., 36.) * dt
			g.pitch = lerpf(g.pitch, .4, minf(1., dt * 2.))
			E.at(g, P.s + E.d.z, E.d.x, E.d.y, 0., dt * 4.)
	g.animate(dt)

func _serpent(dt: float) -> void:
	var w := E.c as Serpent
	var hit := flinch * flinch
	_spouts(dt)
	if E.ph <= 2 and atk != "strike":
		var to := Vector3(E.side * 6., 9.5 + sin(E.t * 2.), 37.)
		if E.ph == 2:
			to += Vector3(sin(E.pt * 10.) * 2.5, 4., 5.)
		E.d = E.d.lerp(to, minf(1., dt * 2.5))
		w.mouth = .3 + .3 * sin(E.t * 3.) + hit * .6
	elif E.ph == 3:
		if E.pt < .8:
			E.d += Vector3(0., 9., 3.) * dt
		else:
			E.d += Vector3(E.side * 16., -13. * (E.pt - .6), 4.) * dt
		w.mouth = 1.
		if E.pt > 1.9 and E.n != 77:
			E.n = 77
			E.spray(P.s + E.d.z, E.d.x, 3.)
			Sfx.play("splash", 5., .5)
			E.shake(1.)
	elif E.ph == 4:
		E.d += Vector3(E.side * 14., -15., 4.) * dt
	var keep := E.d
	E.d += Vector3(sin(E.t * 40.) * hit * .6, hit * 2., hit * 4.)
	E._coil(w, dt)
	E.d = keep

## a trail of ducks with gold in it and one power-up
func _prize() -> void:
	Save.d.bosses = int(Save.d.bosses) + 1
	E.stat.bosses = E.stat.get("bosses", 0) + 1
	Goals.add("boss")
	var s := P.s + 30.
	for i in 26:
		var a := s + i * 3.4
		var q := W.sec_at(a)
		var x := sin(i * .42) * 3.2
		if q.ready and Guard.inside(q, a, x, .5) == null and not (a > q.g0 - 1. and a < q.g1 + 1.):
			W.hang(a, x, q.off(a, x) + .45, 2 if i % 5 == 4 else 0)
	G.B.drop(s + 98.)
	E._end()
