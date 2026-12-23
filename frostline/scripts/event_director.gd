class_name EventDirector extends Node3D
## The Living World: runs one telegraphed encounter at a time plus distant ambient creatures.
## Slots are reserved by the World planner, so generated obstacles never overlap a set piece.
var W: World
var P: Player
var G: Node
var ev: World.Ev
var t := 0.0
var ph := 0
var pt := 0.0
var c: Creature
var c2: Node3D
var obs: Array = []
var marks: Array = []
var extra: Array = []
var n := 0
var side := 1.0
var prompt := false
var intensity := 0.0
var fog_mul := 1.0
var storm := 0.0
var ambient: Creature
var amb_t := 4.0
var amb := {}
var dpos := Vector3.ZERO
var wave_h := 0.0
var seen := {}
var target := 0.0
var rng := RandomNumberGenerator.new()
var surfed := 0
var log: Array = []

func setup(w: World, p: Player, g: Node) -> void:
	W = w
	P = p
	G = g

func reset() -> void:
	_end()
	if ambient:
		ambient.queue_free()
		ambient = null
	seen.clear()
	intensity = 0.
	surfed = 0
	log.clear()
	rng.randomize()

func busy() -> bool:
	return ev != null

func step(dt: float) -> void:
	_integrate(dt)
	intensity = move_toward(intensity, 1. if ev else 0., dt * (.8 if ev else .25))
	_ambient(dt)
	if ev == null:
		for e in W.events.duplicate():
			if P.s > e.s0 + 60.:
				W.events.erase(e)
			elif P.s >= e.s0 - 25. and P.mode != Player.RIDE:
				W.events.erase(e)
				_begin(e)
				break
		return
	t += dt
	pt += dt
	call("_" + ev.kind, dt)
	for m in marks.duplicate():
		if is_instance_valid(m[0]) and m[1] != INF:
			m[1] -= dt
			if m[1] <= 0.:
				m[0].queue_free()
				marks.erase(m)

func _begin(e: World.Ev) -> void:
	ev = e
	t = 0.
	ph = 0
	pt = 0.
	n = 0
	side = -1. if rng.randf() < .5 else 1.
	target = 0.
	log.append(e.kind)
	set_meta("m", false)

func next(p := -1) -> void:
	ph = ph + 1 if p < 0 else p
	pt = 0.
	set_meta("m", false)

func once() -> bool:
	if get_meta("m", false):
		return false
	set_meta("m", true)
	return true

func _end() -> void:
	if c and is_instance_valid(c):
		c.queue_free()
	if c2 and is_instance_valid(c2):
		c2.queue_free()
	for o in obs:
		W.drop_ob(o)
	for m in marks:
		if is_instance_valid(m[0]):
			m[0].queue_free()
	for x in extra:
		if is_instance_valid(x):
			x.queue_free()
	c = null
	c2 = null
	obs.clear()
	marks.clear()
	extra.clear()
	ev = null
	prompt = false
	fog_mul = 1.
	storm = 0.
	if W:
		W.bot_hint = 99.
	if P:
		P.surf_h = Callable()
		P.wind = 0.
		if P.mode != Player.DEAD:
			P.speed_mul = 1.
	if G:
		G.set_prompt("")

func see(cr: Creature, nm: String) -> void:
	if not seen.has(cr.species):
		seen[cr.species] = true
	if Save.discover(cr.species):
		G.toast("NEW CREATURE  ·  " + nm)

func spawn(cr: Creature) -> Creature:
	add_child(cr)
	return cr

func hazard(s: float, x: float, hw: float, hl: float, top: float, cause: String, armed := false, bot_ := 0.) -> World.Ob:
	var o := World.Ob.new()
	o.s = s
	o.x = x
	o.hw = hw
	o.hl = hl
	o.bot = bot_
	o.top = top
	o.deadly = true
	o.kind = cause
	o.armed = armed
	W.obs.append(o)
	obs.append(o)
	return o

func unhaz(o: World.Ob) -> void:
	obs.erase(o)
	W.drop_ob(o)

## telegraph decals
func strip(col: Color, w: float, l: float, life := INF) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.size = Vector2(w, l)
	q.subdivide_depth = 12
	var m := FX.glow(0, col, q)
	add_child(m)
	marks.append([m, life])
	return m

func ring(col: Color, r: float, life := INF) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.size = Vector2(r * 2., r * 2.)
	var m := FX.glow(1, col, q)
	add_child(m)
	marks.append([m, life])
	return m

func lay(m: Node3D, s: float, x: float, up := .14) -> void:
	m.position = W.pos(s, x, W.support(s, x, W.Y(s) + .5) + up if W.support(s, x, W.Y(s) + .5) != -INF else W.Y(s) + up)
	m.rotation = Vector3(atan((W.Y(s + 5.) - W.Y(s - 5.)) * .1), W.yaw(s), 0)

func unmark(m: Node3D) -> void:
	for k in marks:
		if k[0] == m:
			marks.erase(k)
			break
	m.queue_free()

func at(cr: Node3D, s: float, x: float, h: float, yaw := 0., k := 1.) -> void:
	cr.position = cr.position.lerp(W.pos(s, x, h), k)
	cr.rotation.y = lerp_angle(cr.rotation.y, W.yaw(s) + yaw, minf(1., k * .7))

# ---------------------------------------------------------------- dragons: hunt, duel, creature surfing
func _dragon(dt: float) -> void:
	var d := c as Dragon
	var diff := W.difficulty(P.s)
	match ph:
		0:
			if once():
				var k: String = {0: "ice", 1: "storm", 2: "elder", 3: "fire", 4: "storm", 5: "aurora", 6: "fire"}[ev.b]
				if rng.randf() < .08:
					k = "aurora"
				d = Dragon.new().build(k)
				c = spawn(d)
				dpos = Vector3(side * 18., 32., -60.)
				d.do_roar(10.)
				d.flap_speed = 1.1
				G.say(d.info.name.to_upper(), "Overhead. Stay low", 1)
				see(d, d.info.name)
				G.shake(.5)
			var q := smoothstep(0., 2.6, pt)
			dpos = Vector3(side * 18. * (1. - q), lerpf(32., 13., q), lerpf(-60., 46., q))
			d.turn = -side * (1. - q)
			d.glide = clampf(1.4 - pt, 0., .8)
			at(d, P.s + dpos.z, dpos.x, W.Y(P.s + dpos.z) + dpos.y)
			if pt > 2.6:
				next()
		# face the player and breathe down telegraphed lanes
		1:
			var hover := Vector3(sin(t * .8) * 5., 10.5 + sin(t * 1.3) + (d.info.s - 1.5) * 4., 40. + (d.info.s - 1.5) * 10.)
			dpos = dpos.lerp(hover, dt * 2.)
			at(d, P.s + dpos.z, dpos.x, W.Y(P.s + dpos.z) + dpos.y, PI, 1. if pt > .05 else .5)
			d.pitch = lerpf(d.pitch, .35, dt * 2.)
			d.tuck = .35
			if pt < .9:
				return
			var cyc := pt - .9
			var T := lerpf(1.25, .95, diff)
			if extra.is_empty() and cyc < T:
				target = clampf(P.x, -5.6, 5.6)
				extra.append(strip(d.info.g, 4.2, 52.))
				obs.append(null)
				obs.pop_back()
				hazard(P.s, target, 1.75, 22., 9., "Caught in " + d.info.name + "'s breath")
				Sfx.play("warn", -8)
				if diff > .45 and rng.randf() < diff:
					var o2 := clampf(target + (7. if target < 0. else -7.), -6., 6.)
					extra.append(strip(d.info.g, 3.4, 52.))
					hazard(P.s, o2, 1.35, 22., 9., "Caught in " + d.info.name + "'s breath")
			for i in extra.size():
				lay(extra[i], P.s + 19., obs[i].x, .22)
				obs[i].s = P.s + 14.
				obs[i].hl = 16.
			d.look = d.look.lerp(Vector2(clampf((target - dpos.x) * .06, -.6, .6), -.25), dt * 5.)
			d.breath = move_toward(d.breath, 1. if cyc > T - .25 and cyc < T + .75 else (.4 if cyc < T else 0.), dt * 5.)
			if cyc > T and cyc < T + .7:
				if not obs[0].armed:
					Sfx.play3d("fire", d.global_position, 8, .9)
					for o in obs:
						o.armed = true
				G.shake(.12)
				for o in obs:
					if Engine.get_process_frames() % 3 == 0:
						FX.burst(W, W.pos(P.s + rng.randf_range(6., 32.), o.x + rng.randf_range(-1.5, 1.5), W.Y(P.s + 14.) + .4), Color(d.info.g, .5), 7, 6., .7, true, .45, 3.)
			elif cyc >= T + .7:
				for e in extra:
					unmark(e)
				extra.clear()
				for o in obs.duplicate():
					unhaz(o)
				n += 1
				pt = .3
				if n >= 3 + int(diff * 2.):
					next()
					d.breath = 0.
		# it tires and dips: chance to mount
		2:
			if once():
				G.say("IT'S TIRING", "Double tap to mount", 2)
				G.set_prompt("MOUNT")
				prompt = true
				d.do_roar(2.)
			d.breath = 0.
			d.glide = lerpf(d.glide, .7, dt * 2.)
			d.look = d.look.lerp(Vector2.ZERO, dt * 3.)
			d.pitch = lerpf(d.pitch, 0., dt * 3.)
			d.tuck = 1.
			dpos = dpos.lerp(Vector3(clampf(P.x, -4., 4.), 4.2 + d.info.s * .6, 11.), dt * 2.2)
			at(d, P.s + dpos.z, dpos.x, W.Y(P.s + dpos.z) + dpos.y, 0., dt * 6. if pt < 1. else 1.)
			if P.bot and pt > 1.4:
				interact()
			if pt > 4.2:
				prompt = false
				G.set_prompt("")
				next(4)
		# riding
		3:
			if once():
				P.mode = Player.RIDE
				prompt = false
				G.set_prompt("")
				G.say("CREATURE SURF", "Steer through the rings", 2)
				surfed += 1
				Save.bump("rides")
				d.do_roar(4.)
				target = P.s + 40.
				W.clear_range(P.s, P.s + 60.)
				P.ride_pos = func(): return _seat(d).y
				Sfx.play("boost", 0, .7)
			var up := smoothstep(0., 2.2, pt)
			dpos = dpos.lerp(Vector3(P.x, lerpf(4., 27., up), 0.), dt * 5.)
			d.turn = clampf(P.vx * .08, -1.2, 1.2)
			d.pitch = lerpf(d.pitch, .28 * (1. - up) , dt * 3.)
			d.glide = .35 + .35 * sin(t * .9)
			d.flap_speed = 1.25
			P.speed_mul = 1.45
			d.position = W.pos(P.s, P.x, W.Y(P.s) + dpos.y)
			d.rotation.y = W.yaw(P.s) - d.turn * .3
			while target < P.s + 190. and pt < 7.5:
				target += 30.
				var p := W._pick(target, sin(target * .021 + side) * 9., 27. + _seat_h(d), 2)
				p.set_meta("r", 1)
			if pt > 9.:
				next(5)
		4:
			d.glide = 0.
			d.flap_speed = 1.4
			dpos += Vector3(side * 9., 9., 34.) * dt
			d.pitch = lerpf(d.pitch, .4, dt * 2.)
			at(d, P.s + dpos.z, dpos.x, W.Y(P.s) + dpos.y)
			if pt > 3.:
				_end()
		5:
			if once():
				P.mode = Player.AIR
				P.ride_pos = Callable()
				P.speed_mul = 1.
				P.float_t = 1.2
				P.launch(7.)
				P.tx = clampf(P.tx, -7., 7.)
				W.clear_range(P.s, P.s + 330.)
				d.do_roar(2.)
				G.say("RELEASE!", "", 2)
				P.invuln = .1
				for i in 18:
					W._pick(P.s + 45. + i * 6., clampf(P.x, -5., 5.) * (1. - i / 18.), maxf(1., 28. - i * 1.7))
			d.turn = side
			dpos += Vector3(side * 14., 8., 26.) * dt
			at(d, P.s + dpos.z, dpos.x + P.x * .0, W.Y(P.s) + dpos.y)
			if pt > 3.5:
				_end()

func _seat_h(d: Dragon) -> float:
	return 1.12 * d.info.s

func _seat(d: Dragon) -> Vector3:
	return d.position + Vector3(0, _seat_h(d) + sin(d.flap) * -.3 * d.info.s * (1. - d.glide), 0)

func interact() -> void:
	if not prompt:
		return
	match ev.kind:
		"dragon":
			if ph == 2:
				next(3)
		"whale":
			if ph == 1:
				next(2)
		"jelly":
			if ph == 1:
				next(2)

# ---------------------------------------------------------------- avalanche / pyroclastic flow
func _avalanche(dt: float) -> void:
	var hot := ev.b == Biomes.EMBER
	var col := Color(.35, .22, .2, .8) if hot else Color(.95, .97, 1, .8)
	if ph == 0:
		if once():
			G.say("PYROCLASTIC SURGE" if hot else "AVALANCHE", "Don't look back", 1)
			Sfx.play("collapse", 2, .7)
			Save.bump("events")
			for sd in [-1., 1.]:
				var p := FX.make(110, 2.4, 9., false)
				var m: ParticleProcessMaterial = p.process_material
				m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
				m.emission_box_extents = Vector3(7, 2, 22)
				m.direction = Vector3(-sd * .3, .5, -1)
				m.spread = 25
				m.initial_velocity_min = 8
				m.initial_velocity_max = 20
				m.gravity = Vector3(0, -2, 0)
				m.scale_min = .6
				m.scale_max = 1.5
				m.scale_curve = FX.curve(.3, 1., 1.6)
				m.color_ramp = FX.ramp(Color(col, 0), col, Color(col, 0))
				add_child(p)
				p.set_meta("sd", sd)
				extra.append(p)
		if pt > 1.6:
			next()
	else:
		if n * 1.25 < pt - .2 and pt < 9.:
			n += 1
			var x := clampf(P.x + rng.randf_range(-.6, .6), -6., 6.)
			var o := hazard(P.s - 34., x, 1.45, 1.3, 3., "Buried by the avalanche", true)
			o.key = "smallrock"
			o.vi = n
			o.scale = 1.75
			W.obs.erase(o)
			W.spawn_ob(o)
			o.vs = P.speed + 19.
			var m := strip(Color(1, .4, .1), 3., 60., 2.2)
			m.set_meta("o", o)
			Sfx.play("warn", -10)
		for m in marks:
			if m[0].has_meta("o"):
				lay(m[0], P.s + 14., m[0].get_meta("o").x, .2)
		for o in obs.duplicate():
			if o.node:
				o.node.rotation.x -= dt * 14.
				o.node.position.y += .9
				if o.s > P.s + 150.:
					unhaz(o)
		if pt > 11.:
			_end()
			return
	for p in extra:
		var sd: float = p.get_meta("sd")
		p.position = W.pos(P.s + 6. + minf(pt * 4., 22.) * float(ph), sd * (19. + 2. * sin(t)), W.Y(P.s) + 4.)
		p.rotation.y = W.yaw(P.s)
		if pt > 9. and ph > 0:
			p.emitting = false
	G.shake(.10)

# ---------------------------------------------------------------- walking colossus: run between its legs
func _colossus(dt: float) -> void:
	var b := c as Beast
	if once():
		b = Beast.new().build(["frost_colossus", "moss_colossus", "moss_colossus", "dune_colossus", "moss_colossus", "void_colossus", "dune_colossus"][ev.b])
		c = spawn(b)
		see(b, b.info.name)
		G.say(b.info.name.to_upper(), "Ride between its legs", 1)
		target = P.s + 150.
		b.speed = 1.9
		for k in ["f3L", "f3R", "h3L", "h3R"]:
			hazard(0, 0, 1.75, 1.5, 9., "Crushed by " + b.info.name, true).set_meta("k", k)
		b.step_cb = _footfall
	target += dt * 9.
	b.position = W.pos(target, 0., W.Y(target) - .1)
	b.rotation.y = W.yaw(target)
	b.look = sin(t * .7) * .6
	b.animate(dt)
	for o in obs:
		var p := b.bone_pos(o.get_meta("k")) - W.pos(0, 0, 0)
		var ws := bone_s(b, o.get_meta("k"))
		o.s = ws.x
		o.x = ws.y
		o.bot = maxf(0., b.bone_pos(o.get_meta("k")).y - W.Y(ws.x) - 1.6)
	if n == 0 and target - P.s < 75.:
		n = 1
		b.do_roar("roar_beast", 10.)
		G.shake(.5)
	if target < P.s - 30. or t > 22.:
		Save.bump("events")
		_end()

func _footfall(k: String) -> void:
	var q := absf(target - P.s)
	if ev and q < 130.:
		var at_ := c.bone_pos(k[0] + "3" + k[1])
		G.shake(clampf(1. - q / 110., .08, .6))
		Sfx.play3d("land", at_, 8, .35)
		FX.burst(W, at_, Color(Biomes.D[ev.b].gc, .7), 22, 8., 1.3, false)

func bone_s(b: Creature, k: String) -> Vector2:
	var p := b.bone_pos(k)
	var s := W.origin.y - p.z
	return Vector2(s, p.x + W.origin.x - W.X(s))

# ---------------------------------------------------------------- pack hunter: paces you, then pounces on your lane
func _stalker(dt: float) -> void:
	var b := c as Beast
	if ph == 0 and once():
		b = Beast.new().build("frost_stalker" if ev.b == Biomes.FROZEN else "forest_stalker")
		c = spawn(b)
		b.speed = 13.
		b.run = 1.
		see(b, b.info.name)
		G.say(b.info.name.to_upper(), "It hunts your line. Change it", 1)
		dpos = Vector3(side * 13., 0, -20.)
		b.do_roar("roar_predator", 6.)
	b.animate(dt)
	match ph:
		0:
			dpos = dpos.lerp(Vector3(side * 10.5, 0., 9.), dt * 2.2)
			b.look = side * .9
			if pt > 2.2:
				next()
		1:
			if once():
				target = clampf(P.x, -6., 6.)
				extra.append(strip(Color(1, .35, .1), 3.2, 26.))
				hazard(P.s, target, 1.5, 2.2, 2.6, "Taken by the " + b.info.name)
				Sfx.play("roar_predator", -6)
			var q := pt / lerpf(1.15, .85, W.difficulty(P.s))
			lay(extra[0], P.s + 7., target, .2)
			var o: World.Ob = obs[0]
			o.s = P.s + 1.
			o.armed = q > .92 and q < 1.12
			dpos = dpos.lerp(Vector3(side * 10.5, 0, 11.), dt * 3.) if q < .55 else Vector3(lerpf(side * 10.5, target, smoothstep(.55, 1., q)), 3.4 * sin(PI * clampf((q - .55) / .5, 0, 1)), lerpf(11., .5, smoothstep(.55, 1., q)))
			b.lunge = smoothstep(.45, .7, q) * (1. - smoothstep(1., 1.15, q))
			if q > 1.05 and n < 1000 and not extra.is_empty() and not get_meta("hit", false):
				set_meta("hit", true)
				G.shake(.3)
				FX.burst(W, W.pos(P.s + 1., target, W.Y(P.s)), Color(1, 1, 1, .6), 22, 7., .7, false)
			if q > 1.25:
				set_meta("hit", false)
				unmark(extra.pop_back())
				unhaz(o)
				side = -side
				n += 1
				b.lunge = 0.
				next(3 if n >= 4 else 2)
		2:
			dpos = dpos.lerp(Vector3(side * 10.5, 0., 8.), dt * 3.4)
			if pt > 1.:
				next(1)
		3:
			dpos += Vector3(side * 6., 0, -14.) * dt
			if pt > 2.:
				Save.bump("events")
				_end()
				return
	var s := P.s + dpos.z
	at(b, s, dpos.x, W.height(s, dpos.x) + dpos.y + .05, -signf(dpos.x - target) * 0. + (.9 * side if ph == 1 and pt > .5 else 0.))

# ---------------------------------------------------------------- toppling trees and towers
func _treefall(_dt: float) -> void:
	if once():
		G.say("TIMBER", "Slide under. Leap over", 1)
		for i in 3:
			var m := MeshInstance3D.new()
			m.mesh = Props.get_mesh("trunk", 0)
			add_child(m)
			extra.append(m)
			var lowt := (i + int(side)) % 2 == 0
			m.set_meta("low", lowt)
			m.set_meta("sd", side * (1. if i % 2 else -1.))
			m.set_meta("s", ev.s0 + 62. + i * 44.)
			m.set_meta("q", 0.)
			var o := hazard(ev.s0 + 62. + i * 44., 0, 11., .8, 1.25 if lowt else 3.2, "Flattened by a falling giant", true, 0. if lowt else 1.25)
			o.deadly = false
			m.set_meta("o", o)
	var done := true
	for m in extra:
		var s: float = m.get_meta("s")
		var q: float = m.get_meta("q")
		var sd: float = m.get_meta("sd")
		var lowt: bool = m.get_meta("low")
		if s - P.s < 78.:
			if q == 0.:
				Sfx.play3d("collapse", W.pos(s, 0, W.Y(s)), 6, 1.2)
			var q2 := minf(1., q + _dt * .85)
			if q < 1. and q2 >= 1.:
				G.shake(.45)
				FX.burst(W, W.pos(s, 0, W.Y(s) + 1.), Color(.6, .55, .4, .7), 50, 10., 1., false)
				Sfx.play("land", 2, .5)
			q = q2
			m.set_meta("q", q)
		var ang := (1. - q * q) * 1.45
		m.position = W.pos(s, sd * 11.5, W.Y(s) + (-.75 if lowt else 1.15))
		m.rotation = Vector3(0, PI if sd > 0. else 0., ang)
		if s > P.s - 8.:
			done = false
	if done:
		Save.bump("events")
		_end()

func _towerfall(dt: float) -> void:
	var s := ev.s0 + 125.
	if once():
		G.say("STRUCTURAL COLLAPSE", "The tower is coming down", 1)
		c2 = MeshInstance3D.new()
		(c2 as MeshInstance3D).mesh = Props.get_mesh("tower", 1)
		add_child(c2)
		Sfx.play("collapse", 3, .6)
		set_meta("q", 0.)
	var q: float = minf(1., get_meta("q") + dt * (.42 if s - P.s < 120. else 0.))
	set_meta("q", q)
	c2.position = W.pos(s, side * 30., W.Y(s) - 2.)
	c2.rotation = Vector3(0, W.yaw(s), side * q * q * .92)
	G.shake(.12 + .3 * q * float(q < 1.))
	if q > .1 and n < 5 and pt > .7:
		pt = 0.
		n += 1
		_drop_rock(P.s + P.speed * 1.35, clampf(P.x + (0. if n % 2 else 3.5 * side), -6., 6.), 1.35, Color(.7, .7, .75), "boulder")
	_rocks(dt)
	if P.s > s + 25.:
		Save.bump("events")
		_end()

# ---------------------------------------------------------------- meteors
func _drop_rock(s: float, x: float, life: float, col: Color, key: String) -> void:
	var r := ring(Color(1, .45, .1), 2.3)
	lay(r, s, x, .2)
	var m := MeshInstance3D.new()
	m.mesh = Props.get_mesh(key, n)
	m.scale = Vector3.ONE * 1.25
	add_child(m)
	extra.append(m)
	var o := hazard(s, x, 1.5, 1.3, 2.3, "Struck from the sky")
	m.set_meta("d", [s, x, 0., life, r, o, col])
	Sfx.play("warn", -14)

func _rocks(dt: float) -> void:
	for m in extra.duplicate():
		if not m.has_meta("d"):
			continue
		var d: Array = m.get_meta("d")
		d[2] += dt
		var q: float = d[2] / d[3]
		var y := W.Y(d[0])
		if q < 1.:
			m.position = W.pos(d[0] + (1. - q) * 26., d[1] + (1. - q) * 16. * side, y + (1. - q) * 52.)
			m.rotation += Vector3(4, 3, 0) * dt
			(d[4] as MeshInstance3D).material_override.set_shader_parameter("t", q)
			if ev.kind == "meteors" and Engine.get_process_frames() % 3 == 0:
				FX.burst(W, m.position, Color(1, .5, .1), 5, 3., 1.3, true, .5, 0.)
		elif d[4] != null:
			unmark(d[4])
			d[4] = null
			d[5].armed = true
			d[5].deadly = false
			m.position = W.pos(d[0], d[1], y - .1)
			FX.burst(W, m.position + Vector3.UP, d[6], 45, 13., .9, ev.kind == "meteors")
			if ev.kind == "meteors":
				flash(m.position + Vector3.UP * 2., Color(1, .55, .2), 12.)
			Sfx.play3d("explosion", m.position, 4, randf_range(.8, 1.1))
			G.shake(.35)
		if d[0] < P.s - 12.:
			extra.erase(m)
			m.queue_free()
			if d[4] != null:
				unmark(d[4])
		if d[0] < P.s - 12.:
			unhaz(d[5])

func _meteors(dt: float) -> void:
	if ph == 0 and once():
		G.say("METEOR STORM", "Read the rings", 1)
		Sfx.play("explosion", -6, .6)
	if t > 1. and t < 9. and pt > lerpf(.85, .55, W.difficulty(P.s)):
		pt = 0.
		n += 1
		_drop_rock(P.s + P.speed * 1.5, clampf(P.x + [0., 3.4, -3.4, 0., 5.][n % 5] * side, -6.2, 6.2), 1.4, Color(1, .5, .12), "boulder")
	_rocks(dt)
	if t > 11.5:
		Save.bump("events")
		_end()

# ---------------------------------------------------------------- city train: hit the ramp
func _train(_dt: float) -> void:
	var s := ev.s0 + 93.
	if once():
		G.say("TRAIN CROSSING", "Hit the ramp", 1)
		Sfx.play("train", 0)
		c2 = MeshInstance3D.new()
		(c2 as MeshInstance3D).mesh = Props.get_mesh("train", 0)
		add_child(c2)
		var o := hazard(s, 0, 9., 1.4, 3.3, "Met the 9:15 express", true)
		W.bot_hint = 0.
		var a := strip(Color(.3, .9, 1), 5., 70.)
		lay(a, ev.s0 + 38., 0., .2)
	c2.position = W.pos(s, (P.s - s) * .28 * side, W.Y(s) - .1)
	c2.rotation = Vector3(0, W.yaw(s) + PI / 2, 0)
	if P.s > s - 8.:
		W.bot_hint = 99.
	if P.s > s and n == 0 and P.mode != Player.DEAD:
		n = 1
		G.toast("TRAIN JUMPED  +25")
		P.shards += 25
		Save.bump("trains")
	if P.s > s + 20.:
		Save.bump("events")
		_end()

func _traffic(_dt: float) -> void:
	if once():
		G.say("RUSH HOUR", "Thread the traffic", 0)
	if P.s > ev.s1 - 20.:
		_end()

# ---------------------------------------------------------------- burrowing worm + tunnel shortcut
func _worm(dt: float) -> void:
	var w := c as Serpent
	if w:
		w.mouth = lerpf(w.mouth, 1. if ph != 0 or pt > .3 else 0., dt * 4.)
	match ph:
		0:
			if once():
				if w == null:
					w = Serpent.new().build("ember_worm" if ev.b == Biomes.EMBER else "sand_worm")
					c = spawn(w)
					see(w, w.info.name)
					G.say(w.info.name.to_upper(), "Watch the ground swell", 1)
					Sfx.play("roar_worm", 2)
				w.visible = false
				target = P.s + maxf(64., P.speed * 2.1)
				side = -side
				var x := side * 4.2
				var r := ring(Color(1, .5, .15), 4.)
				lay(r, target, x, .3)
				extra.append(r)
				hazard(target, x, 3.3, 3., 9., "Swallowed by the " + w.info.name)
			var q := pt / 1.25
			(extra[0] as MeshInstance3D).material_override.set_shader_parameter("t", q)
			G.shake(.08 + .1 * q)
			var bp := W.pos(target, side * 4.2, W.Y(target))
			if Engine.get_process_frames() % 6 == 0:
				FX.burst(W, bp, Color(Biomes.D[ev.b].gc, .8), 14, 6., 1.2, false)
			if q >= 1.:
				unmark(extra.pop_back())
				obs[0].armed = true
				w.visible = true
				Sfx.play3d("roar_worm", bp, 10)
				Sfx.play("collapse", 0, .8)
				G.shake(.7)
				FX.burst(W, bp + Vector3.UP, Color(Biomes.D[ev.b].gc, .9), 90, 17., 1.8, false, 1.4)
				next()
		1:
			var prog := pt * 26.
			var O := W.pos(target, side * 4.2, W.Y(target))
			w.position = O
			var sd := side
			w.follow(func(u: float) -> Vector3: var a: float = prog - u * w.info.len; var k: float = a / 34.; return Vector3(sd * maxf(0., a) * .62, 19. * sin(clampf(k, -.4, 1.35) * PI) if a > -14. else a, -a * .12))
			if pt > 4. or P.s > target + 22.:
				for o in obs.duplicate():
					unhaz(o)
			if pt > 3.4:
				n += 1
				next(0 if n < 3 else 2)
		# living tunnel
		2:
			if once():
				target = P.s + 105.
				w.scale = Vector3.ONE * 1.25
				w.visible = true
				w.position = W.pos(target, 0, W.Y(target) + 2.7)
				w.follow(func(u: float) -> Vector3: return Vector3(sin(u * 5.) * 3. * u, -26. * maxf(0., u - .12), -(u * w.info.len)))
				w.rotation.y = W.yaw(target) + PI
				w.follow(func(u: float) -> Vector3: return Vector3(sin(u * 5.) * 4. * u, -30. * maxf(0., u - .12), u * w.info.len))
				G.say("THE MAW IS OPEN", "Ride into it for a shortcut", 2)
				W.clear_range(P.s, P.s + 180.)
			w.mouth = 1.
			G.shake(.06)
			if P.bot:
				W.bot_hint = 0.
			if P.s > target - 2. and P.s < target + 6. and absf(P.x) < 3.6:
				next(3)
				return
			if P.s > target + 40.:
				Save.bump("events")
				_end()
		3:
			if once():
				W.bot_hint = 99.
				P.mode = Player.TUNNEL
				P.speed_mul = 1.8
				w.visible = false
				surfed += 1
				Save.bump("rides")
				G.say("WORMHOLE", "Shortcut +speed", 2)
				Sfx.play("roar_worm", 0, .7)
				W.clear_range(P.s, P.s + 620.)
				P.ride_pos = func(): return W.Y(P.s) + .05
				c2 = MeshInstance3D.new()
				(c2 as MeshInstance3D).mesh = _tunnel_mesh()
				add_child(c2)
				for i in 34:
					W._pick(P.s + 30. + i * 8., sin(i * .5) * 5., 1.)
			c2.position = W.pos(P.s, 0, W.Y(P.s))
			c2.position.z += fmod(P.s, 16.)
			c2.rotation.y = W.yaw(P.s)
			fog_mul = 3.
			G.shake(.05)
			if pt > 4.6:
				fog_mul = 1.
				c2.queue_free()
				c2 = null
				P.ride_pos = Callable()
				P.speed_mul = 1.
				P.launch(14.)
				FX.burst(W, P.position, Color(Biomes.D[ev.b].gc, .9), 90, 16., 1.6, false)
				Sfx.play("explosion", -2)
				G.shake(.6)
				Save.bump("events")
				_end()

# ---------------------------------------------------------------- sandstorm
func _sandstorm(dt: float) -> void:
	if once():
		G.say("SANDSTORM", "Fight the crosswind", 1)
		Sfx.play("roar_worm", -10, .5)
	var k := smoothstep(0., 3., t) * smoothstep(ev.s1, ev.s1 - 60., P.s)
	storm = k
	fog_mul = 1. + 4.2 * k
	P.wind = side * 2.6 * k * sin(t * .9)
	if P.s > ev.s1:
		Save.bump("events")
		_end()

# ---------------------------------------------------------------- whale breach, then surf its wave
func _whale(dt: float) -> void:
	var w := c as Drifter
	match ph:
		0:
			if once():
				w = Drifter.new().build("whale")
				c = spawn(w)
				see(w, w.info.name)
				G.say("TIDEMOTHER", "She is breaching", 1)
				Sfx.play("song_whale", 3)
				target = P.s + 30.
			var q := pt / 3.2
			var a := q * PI
			var s := P.s + 52.
			w.position = W.pos(s, side * cos(a) * 34., W.Y(s) - 9. + sin(a) * 27.)
			w.rotation = Vector3(0, 0, 0)
			w.look_at(w.position + Vector3(-side * sin(a) * 34., cos(a) * 27., -6.) )
			w.bend = -cos(a) * .9
			w.animate(dt)
			for tt in [.12, .9]:
				if q > tt and n == (0 if tt < .5 else 1):
					n += 1
					Sfx.play("splash", 4, .7)
					FX.burst(W, W.pos(s, side * cos(a) * 34., W.Y(s) - 2.), Color(.85, .95, 1, .8), 120, 24., 2.4, false, 2.)
					G.shake(.5)
			if q >= 1.:
				next()
		1:
			if once():
				G.say("THE SWELL IS COMING", "Double tap to catch it", 2)
				G.set_prompt("SURF")
				prompt = true
				_make_wave()
			wave_h = lerpf(wave_h, 2.2, dt * 1.5)
			_wave(P.s - 26. + pt * 8.5, wave_h)
			_escort(w, dt)
			if P.bot and pt > 1.2:
				interact()
			if pt > 3.2:
				G.set_prompt("")
				prompt = false
				P.slow = .5
				Sfx.play("splash", 0)
				FX.burst(W, P.position, Color(.8, .95, 1, .8), 60, 10., 1.2, false)
				next(3)
		2:
			if once():
				prompt = false
				G.set_prompt("")
				surfed += 1
				Save.bump("rides")
				P.surf_h = func(s: float, _x: float) -> float: return wave_h * exp(-pow((s - P.s - 1.) / 12., 2.))
				P.speed_mul = 1.45
				Sfx.play("splash", 2, .8)
				G.say("WAVE SURF", "Carve for shards", 2)
				target = P.s + 20.
			wave_h = lerpf(wave_h, 6.2 if pt < 7.5 else 0., dt * 1.4)
			_wave(P.s + 1., wave_h)
			_escort(w, dt)
			while target < P.s + 160. and pt < 6.:
				target += 7.
				W._pick(target, sin(target * .035) * 5.5, 7.)
			if pt < 8. and P.mode == Player.GROUND and Engine.get_process_frames() % 4 == 0:
				FX.burst(W, W.pos(P.s - 1., P.x, P.h), Color(.9, 1, 1, .7), 10, 6., .6, false, .6)
			W.clear_range(P.s, P.s + 60.)
			if pt > 10.:
				P.surf_h = Callable()
				P.speed_mul = 1.
				next(3)
		3:
			wave_h = lerpf(wave_h, 0., dt * 2.)
			if c2:
				_wave(P.s, wave_h)
			_escort(w, dt)
			if pt > 1.6:
				Save.bump("events")
				_end()

func _escort(w: Drifter, dt: float) -> void:
	var s := P.s + 26.
	var y := sin(t * 1.1)
	w.position = w.position.lerp(W.pos(s, side * 27., W.Y(s) - 3.4 + y * 3.), minf(1., dt * 3.))
	w.rotation = Vector3(cos(t * 1.1) * .22, W.yaw(s), 0)
	w.bend = -y * .3
	w.animate(dt)

var tunnel_mesh: ArrayMesh
var wave_mesh: ArrayMesh

## Builds the heavier one-off meshes before the first run.
func warm() -> void:
	_tunnel_mesh()
	_wave_mesh()

func _tunnel_mesh() -> ArrayMesh:
	if tunnel_mesh:
		return tunnel_mesh
	var B := MB.new()
	var rg := []
	for i in 41:
		var z := 14. - i * 4.
		rg.append({p = Vector3(sin(i * .35) * 2. * smoothstep(3., 10., i), 3. + cos(i * .3) * 1. * smoothstep(3., 10., i), z), r = -Vector3.RIGHT, u = Vector3.UP, x = 9.4 + (.9 if i % 2 else 0.), y = 5.6 + (.7 if i % 2 else 0.), c = Color(.40, .13, .10).lerp(Color(1, .42, .15, .35), .5 if i % 4 == 0 else 0.)})
	B.loft(rg, 20, false, .4, 6.)
	tunnel_mesh = Props.one(B, "glow")
	return tunnel_mesh

func _wave_mesh() -> ArrayMesh:
	if wave_mesh:
		return wave_mesh
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	var nn := PackedVector3Array()
	var R := 22
	var C := 18
	for i in R + 1:
		for j in C + 1:
			var z := lerpf(30., -30., i / float(R))
			var x := lerpf(-60., 60., j / float(C))
			v.append(Vector3(x, exp(-pow(z / 12., 2.)), z))
			u.append(Vector2(x, z))
			nn.append(Vector3(0, 1, z * .06).normalized())
	for i in R:
		for j in C:
			var a := i * (C + 1) + j
			ix.append_array([a, a + C + 1, a + 1, a + 1, a + C + 1, a + C + 2])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_TEX_UV] = u
	A[Mesh.ARRAY_NORMAL] = nn
	A[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	var wm := W._wmat(4).duplicate() as ShaderMaterial
	wm.set_shader_parameter("amp", .06)
	m.surface_set_material(0, wm)
	wave_mesh = m
	return m

func _make_wave() -> void:
	c2 = MeshInstance3D.new()
	(c2 as MeshInstance3D).mesh = _wave_mesh()
	add_child(c2)
	wave_h = 0.

func _wave(s: float, hh: float) -> void:
	c2.position = W.pos(s, 0, W.Y(s) - .15)
	c2.rotation.y = W.yaw(s)
	c2.scale = Vector3(1, maxf(.01, hh + .1), 1)

# ---------------------------------------------------------------- sea serpent strikes
func _serpent(dt: float) -> void:
	var w := c as Serpent
	if ph == 0 and once():
		if w == null:
			w = Serpent.new().build("sea_serpent")
			c = spawn(w)
			see(w, w.info.name)
			G.say(w.info.name.to_upper(), "It strikes where you stand", 1)
			Sfx.play("roar_worm", 0, 1.5)
			Sfx.play("splash", 2, .7)
			dpos = Vector3(0, 14., 40.)
	var o: World.Ob = obs[0] if not obs.is_empty() else null
	var T := lerpf(1.35, 1.05, W.difficulty(P.s))
	match ph:
		0:
			dpos = dpos.lerp(Vector3(side * 5., 13. + sin(t * 2.), 34.), dt * 2.5)
			w.mouth = .3 + .3 * sin(t * 3.)
			if pt > (2.2 if n == 0 else .9):
				next()
		1:
			if o == null:
				target = P.s + P.speed * T
				var x := clampf(P.x, -5.8, 5.8)
				extra.append(ring(Color(.2, 1, .8), 2.7))
				lay(extra[0], target, x, .3)
				o = hazard(target, x, 1.9, 2., 6., "Dragged into the deep")
				Sfx.play("roar_worm", -4, 1.8)
			var q := pt / T
			(extra[0] as MeshInstance3D).material_override.set_shader_parameter("t", q)
			w.mouth = 1.
			dpos = dpos.lerp(Vector3(lerpf(side * 5., o.x, .3), 16., target - P.s + 8.), dt * 4.) if q < .55 else (dpos.lerp(Vector3(o.x, 1.2, target - P.s), minf(1., dt * 16.)) if q < .84 else dpos.lerp(Vector3(side * 13., 17., 34.), minf(1., dt * 7.)))
			if q > .7 and not o.armed:
				o.armed = true
				G.shake(.5)
				Sfx.play("splash", 3)
				FX.burst(W, W.pos(target, o.x, W.Y(target)), Color(.7, 1, .95, .8), 60, 13., 1.2, false)
			if q > 1.12:
				unmark(extra.pop_back())
				unhaz(o)
				side = -side
				n += 1
				next(2 if n >= 4 else 0)
		2:
			dpos += Vector3(side * 16., -14., 5.) * dt
			if pt > 2.:
				Save.bump("events")
				_end()
				return
	var hd := W.pos(P.s + dpos.z, dpos.x, W.Y(P.s + dpos.z) + dpos.y)
	var bs := W.pos(P.s + 44., side * 19., W.Y(P.s) - 10.)
	w.position = Vector3.ZERO
	var look := (W.pos(P.s, P.x, P.h) - hd).normalized() if dpos.y > 4. else Vector3(0, -1, .2).normalized()
	var tt := t
	w.follow(func(u: float) -> Vector3:
		if u < .55: var k := maxf(u, -.1) / .55; var c1 := hd - look * 12.; var c22 := bs + Vector3(0, 17, 0); return (hd * pow(1 - k, 3) + c1 * 3 * pow(1 - k, 2) * k + c22 * 3 * (1 - k) * k * k + bs * k * k * k)
		var k := (u - .55) / .45; return bs + Vector3(side * k * 14., 5. * minf(1., k * 5.) + 7. * sin(k * 7. + tt * 2.) * (1. - k), -k * 22.))

# ---------------------------------------------------------------- flying fish, manta dives
func _fish(dt: float) -> void:
	if once():
		G.say("FLYING SHOAL", "Find the gap", 0)
		for r in 5:
			var open := rng.randi() % 4
			for l in 6:
				if l != open and l != open + 1:
					var o := hazard(ev.s0 + 70. + r * 34., 0, .75, .7, 2.3, "Battered by the shoal", true, .3)
					o.set_meta("l", -6.5 + l * 2.6)
					o.set_meta("d", 1. if r % 2 else -1.)
					o.key = "fish"
					o.scale = 2.1
					W.obs.erase(o)
					W.spawn_ob(o)
	for o in obs:
		var dd: float = o.s - P.s
		var dr: float = o.get_meta("d")
		o.x = o.get_meta("l") + dr * maxf(0., dd - 7.) * .42
		o.vx = -dr * .42 * P.speed if dd > 7. else 0.
		if o.node:
			o.node.position = W.pos(o.s, o.x, W.Y(o.s) + 1.3 + sin(clampf(dd * .05, -1., 1.) * PI * .5 + PI * .5) * 1.2 - (1.2 if dd < 60. else 5.)* clampf((dd - 20.) / 40., 0., 1.))
			o.node.rotation = Vector3(.2 * sin(t * 20. + o.x), dr * PI / 2., sin(t * 30. + o.x) * .3)
	if P.s > ev.s0 + 70. + 5 * 34.:
		_end()

func _manta(dt: float) -> void:
	var m := c as Drifter
	if ph == 0 and once():
		if m == null:
			m = Drifter.new().build("manta")
			c = spawn(m)
			see(m, m.info.name)
			G.say(m.info.name.to_upper(), "It dives down your lane", 1)
			Sfx.play("call_alien", 0, .7)
			dpos = Vector3(0, 40., 90.)
	m.animate(dt)
	m.beat = 1.
	match ph:
		0:
			dpos = dpos.lerp(Vector3(side * 7., 13., 62.), dt * 2.5)
			at(m, P.s + dpos.z, dpos.x, W.Y(P.s + dpos.z) + dpos.y, PI)
			if pt > 1.5:
				next()
		1:
			if once():
				target = clampf(P.x, -6., 6.)
				extra.append(strip(Color(1, .3, .9), 4., 50.))
				hazard(P.s + 60., target, 1.8, 2.4, 2.8, "Cut down by a Void Manta", true, .2)
				Sfx.play("call_alien", -4, 1.3)
			var q := pt / lerpf(1.7, 1.3, W.difficulty(P.s))
			var z := lerpf(62., -14., smoothstep(.25, 1., q))
			dpos = Vector3(lerpf(dpos.x, target, dt * 6.), 1.3 + 12. * pow(clampf((z - 6.) / 56., 0, 1), 1.4), z)
			lay(extra[0], P.s + 20., target, .2)
			obs[0].s = P.s + z
			obs[0].vs = P.speed - 75.
			at(m, P.s + z, dpos.x, W.Y(P.s + z) + dpos.y, PI)
			m.rotation.x = -.35 * smoothstep(6., 40., z)
			if q > 1.:
				unmark(extra.pop_back())
				unhaz(obs[0])
				n += 1
				side = -side
				dpos = Vector3(side * 20., 34., 80.)
				m.rotation.x = 0.
				if n >= 4:
					Save.bump("events")
					_end()
			if ev and q > 1.:
				next(0)

# ---------------------------------------------------------------- gravity bloom: free flight
func _jelly(dt: float) -> void:
	var j := c as Drifter
	match ph:
		0:
			if once():
				j = Drifter.new().build("jelly")
				c = spawn(j)
				see(j, j.info.name)
				G.say(j.info.name.to_upper(), "Its field bends gravity", 0)
				Sfx.play("call_alien", 2)
				var sp := SphereMesh.new()
				sp.radius = 9.
				sp.height = 18.
				c2 = FX.glow(4, Color(.3, 1, .95, .5), sp)
				add_child(c2)
				dpos = Vector3(0, 30., 80.)
			dpos = dpos.lerp(Vector3(0, 11.5, 24.), dt * 1.6)
			if pt > 2.4:
				next()
		1:
			if once():
				G.set_prompt("ASCEND")
				prompt = true
				G.say("GRAVITY FIELD", "Double tap to ascend", 2)
			dpos = dpos.lerp(Vector3(P.x * .5, 10.5, 17.), dt * 2.)
			if P.bot and pt > .8:
				interact()
			if pt > 4.5:
				prompt = false
				G.set_prompt("")
				next(3)
		2:
			if once():
				prompt = false
				G.set_prompt("")
				surfed += 1
				Save.bump("rides")
				P.float_t = 7.5
				P.grav = .32
				P.launch(12.)
				W.clear_range(P.s, P.s + 380.)
				G.say("ZERO-G", "Tap up to rise. Collect the arc", 2)
				target = P.s + 24.
				Sfx.play("call_alien", 0, 1.4)
			while target < P.s + 150. and pt < 6.:
				target += 7.
				W._pick(target, sin(target * .04) * 5.5, 6.5 + 3.5 * sin(target * .023), 0 if int(target / 7.) % 5 else 2)
			if P.bot and P.rel() < 5.:
				P.jump()
			dpos = dpos.lerp(Vector3(sin(t) * 3., 17., 22.), dt * 2.)
			if pt > 8.5:
				next(3)
		3:
			dpos += Vector3(0, 9., 10.) * dt
			if pt > 2.:
				Save.bump("events")
				_end()
				return
	var s := P.s + dpos.z
	j.position = W.pos(s, dpos.x, W.Y(s) + dpos.y)
	j.animate(dt)
	if c2:
		c2.position = j.position - Vector3(0, 3, 0)

# ---------------------------------------------------------------- distant life
func _ambient(dt: float) -> void:
	amb_t -= dt
	if ambient == null and amb_t <= 0. and ev == null and Perf.level > 0:
		var b := W.biome_id(P.s + 120.)
		amb = {s = P.s + 260., x = (-1. if rng.randf() < .5 else 1.) * rng.randf_range(42., 75.), h = 0., v = 8., k = "walk"}
		if b in [Biomes.FROZEN, Biomes.FOREST, Biomes.DESERT, Biomes.ALIEN] and rng.randf() < .55:
			ambient = Beast.new().build({0: "frost_colossus", 2: "moss_colossus", 3: "dune_colossus", 5: "void_colossus"}[b])
			(ambient as Beast).speed = 1.5
			(ambient as Beast).step_cb = _amb_step
			ambient.scale *= .85
		elif b == Biomes.OCEAN:
			ambient = Drifter.new().build("whale")
			amb.k = "swim"
			amb.v = P.speed * .6
		elif b == Biomes.ALIEN:
			ambient = Drifter.new().build("manta" if rng.randf() < .5 else "jelly")
			amb.k = "fly"
			amb.h = rng.randf_range(20., 34.)
			amb.x *= .5
		else:
			ambient = Dragon.new().build(["ice", "storm", "elder", "fire", "storm", "aurora", "fire"][b])
			amb.k = "fly"
			amb.h = rng.randf_range(38., 55.)
			amb.v = 14.
			ambient.scale *= .9
		add_child(ambient)
	if ambient:
		amb.s += amb.v * dt
		var s: float = amb.s
		var gh: float = W.height(s, amb.x)
		var h: float = gh if amb.k == "walk" else (W.Y(s) - 5. + 5. * sin(ambient.t * .8) if amb.k == "swim" else W.Y(s) + amb.h)
		if amb.k == "fly":
			amb.x -= signf(amb.x) * dt * 3.
		ambient.position = W.pos(s, amb.x, h)
		ambient.rotation.y = W.yaw(s)
		ambient.call("animate", dt)
		if ambient is Dragon:
			ambient.glide = .5 + .5 * sin(ambient.t * .5)
		if s < P.s + 160. and not amb.has("r") and rng.randf() < dt:
			amb.r = 1
			Sfx.play3d({"walk": "roar_beast", "swim": "song_whale", "fly": "roar_dragon" if ambient is Dragon else "call_alien"}[amb.k], ambient.position, 2.)
		if s < P.s - 25. or s > P.s + 380. or (ev and ev.kind in ["dragon", "colossus"]):
			ambient.queue_free()
			ambient = null
			amb_t = rng.randf_range(5., 11.)

## ---- creatures touch the world: plants bend away, feet and wings raise dust, bodies throw spray, fire lights its surroundings
var flame: OmniLight3D
var puff_t := 0.
var push := Vector4(0, -999, 0, 1)

func flash(p: Vector3, col: Color, energy: float, r := 30.) -> void:
	if flame and Perf.level > 0:
		flame.position = p
		flame.light_color = col
		flame.light_energy = maxf(flame.light_energy, energy)
		flame.omni_range = r

func _integrate(dt: float) -> void:
	if flame == null:
		flame = OmniLight3D.new()
		flame.light_energy = 0.
		flame.shadow_enabled = false
		flame.omni_attenuation = 1.2
		add_child(flame)
	flame.light_energy = move_toward(flame.light_energy, 0., dt * 14.)
	flame.visible = flame.light_energy > .02
	var who: Node3D = null
	for q in [c, ambient]:
		if q and is_instance_valid(q) and (who == null or P.global_position.distance_to(q.position) < P.global_position.distance_to(who.position)):
			who = q
	var want := Vector4(P.global_position.x, P.global_position.y, P.global_position.z - 1., 2.4)
	if who and P.global_position.distance_to(who.position) < 170.:
		var s := W.origin.y - who.position.z
		var x := who.position.x + W.origin.x - W.X(s)
		var g := W.height(s, x)
		var up := who.position.y - g
		var low := clampf(1. - (up - 3.) / 16., 0., 1.)
		if who is Dragon and (who as Dragon).breath > .4:
			flash(who.position + who.global_basis.z.normalized() * -9. + Vector3(0, 1.5, 0), (who as Dragon).info.g, 9. * (who as Dragon).breath, 34.)
		var wet_: bool = Biomes.D[W.biome_id(s)].water in [1, 2] and absf(x) > 9. and who.position.y < W.Y(s) + 6.
		if not wet_ and low > 0. and (who is Beast or who is Dragon):
			want = Vector4(who.position.x, g, who.position.z, (9. if who is Beast else 13.) * low)
		puff_t -= dt
		if puff_t <= 0. and Perf.level > 0:
			if wet_ and (who is Drifter or who is Serpent):
				puff_t = .22
				var wl: float = W.Y(s) + World.WL[W.biome_id(s)]
				for sd in [-1., 1.]:
					FX.burst(W, Vector3(who.position.x + sd * 3., wl, who.position.z + randf_range(-5., 5.)), Color(.85, .92, .95, .5), 12, 7., 1.0, false, 1.1)
			elif who is Dragon and low > .15:
				puff_t = .16
				FX.burst(W, Vector3(who.position.x + randf_range(-6., 6.), g + .3, who.position.z + randf_range(-3., 5.)), Color(Biomes.D[W.biome_id(s)].gc, .34 * low), 9, 7., 2.2, false, 1.3, -1.)
	push = push.lerp(want, minf(1., dt * 9.)) if Vector3(push.x - want.x, push.y - want.y, push.z - want.z).length() < 30. else want
	RenderingServer.global_shader_parameter_set("pusher", push)

func _amb_step(k: String) -> void:
	if ambient and is_instance_valid(ambient):
		FX.burst(W, ambient.bone_pos(k[0] + "3" + k[1]), Color(Biomes.D[W.biome_id(P.s + 60.)].gc, .55), 16, 7., 1.6, false, 1.2)

func animate_all(dt: float) -> void:
	if c is Dragon:
		(c as Dragon).animate(dt)

func on_shift(mv: Vector3) -> void:
	for ch in get_children():
		if ch is Node3D:
			ch.position += mv
