class_name PlayerTube extends Node3D
## The inflatable: carried by the current, steered with momentum, thrown by ramps, stopped by walls.
signal hit(kind: String)
signal landed(v: float)
signal launched(v: float)
signal took(kind: int, at: Vector3)
signal smashed(b: WorldGen.Box)
signal knocked(b: WorldGen.Box)
signal popped(why: String)
signal slid
signal shielded ## the bubble took the blow
var shield := false
var why := "box" ## what the last strike came from (for the test pilot's log)
const G := 16.
const RAD := .55
var W: WorldGen
var s := 14.
var x := 0.
var h := 0.
var vs := 0.
var vx := 0.
var vy := 0.
var air := false
var air_t := 0.
var duck := 0.
var swell := 0. ## how far the tube has settled into the waves: 0 in the air, 1 afloat
var boost := 0. ## meter 0..1
var boosting := false
var want_boost := false
var chambers := 3
# set by the rider and the upgrades (gear.gd)
var full := 3 ## air chambers of a fresh tube
var agile := 1. ## steering
var leap := 6.9 ## upward speed of a hop
var burn := .34 ## share of the boost used per second
var push := 9. ## extra speed while boosting
var safe := 0.
var tx := 0. ## steering target
var alive := true
var god := false
var bot := false
var yaw := 0.
var spin := 0.
var flip := 0.
var flip_v := 0.
var squash := 0.
var squash_v := 0.
var dodge: WorldGen.Box
var dodge_x := 0.
var hop_t := 0. ## buffered hop
var coy := 0.
var peak := 0.
var up := Vector3.UP
var lag := Vector2.ZERO ## what is still to be shown of a sudden correction (across, up): the tube glides there instead of jumping
var seen := Vector3.ZERO ## along, across, height as last drawn
var model: RiderModel
var run := false
var start_s := 14.
var trick := 0
var bump_cd := 0.
var ride := false ## carried by a creature or its wave: no obstacles, height comes from the mount
var ride_h := 0. ## metres above the base line
var perched := false
var ride_roll := 0.
var ride_wet := false
var ride_t := 0. ## since mounting: the leap onto its back
var ride_from := 0.
var ride_k := 1.5 ## size of the mount, for the camera
var wind := 0. ## sideways push of a gust
var seam := false ## just crossed from one section into the next: a step in the bed there is glided over, not hit
var soft := 0. ## after a ride: gentle fall and a guaranteed landing

func reset(w: WorldGen) -> void:
	W = w
	s = start_s
	x = 0.
	tx = 0.
	h = W.ground(s, 0.)
	vs = 9.
	vx = 0.
	vy = 0.
	air = false
	duck = 0.
	boost = .35
	boosting = false
	want_boost = false
	chambers = full
	safe = 0.
	alive = true
	ride = false
	soft = 0.
	wind = 0.
	yaw = 0.
	spin = 0.
	flip = 0.
	flip_v = 0.
	dodge = null
	hop_t = 0.
	up = Vector3.UP
	lag = Vector2.ZERO
	seen = Vector3(s, x, h)
	visible = true
	_place(0.)

func steer(d: float) -> void:
	tx = clampf(tx + d, -14., 14.)

func jump() -> void:
	hop_t = .16

func dive() -> void:
	if air:
		vy = minf(vy, 0.) - 9.
	if duck <= .1:
		slid.emit()
	duck = .75

## held by a creature: exactly where its back is, not where the water would be
func perch(T: Transform3D, lift: float) -> void:
	perched = true
	ride_h = lift
	h = W.T.y(s) + lift
	up = T.basis.y
	lag = Vector2.ZERO
	seen = Vector3(s, x, h)
	transform = T

func mount() -> void:
	ride = true
	perched = false
	ride_wet = false
	ride_h = h - W.T.y(s)
	ride_from = ride_h
	ride_t = 0.
	ride_k = 1.5
	ride_roll = 0.
	air = false
	dodge = null
	duck = 0.
	flip = 0.
	flip_v = 0.

func dismount(kick := 5.) -> void:
	ride = false
	perched = false
	air = true
	air_t = 0.
	vy = kick
	soft = 5.
	safe = maxf(safe, 1.4)
	flip_v = 0.
	flip = 0.
	peak = h

## back on the water after a pop or a fall, at a place known to be clear
func revive(ss: float, xx: float) -> void:
	s = ss
	x = xx
	tx = xx
	h = W.ground(s, x)
	vs = 12.
	vx = 0.
	vy = 0.
	air = false
	ride = false
	duck = 0.
	hop_t = 0.
	coy = 0.
	soft = 0.
	dodge = null
	yaw = 0.
	flip = 0.
	flip_v = 0.
	squash = 0.
	squash_v = -4.
	up = Vector3.UP
	lag = Vector2.ZERO
	seen = Vector3(s, x, h)
	chambers = 2
	boost = maxf(boost, .5)
	safe = 3.
	alive = true
	_place(0.)

## something alive got hold of the tube
func strike() -> bool:
	if safe > 0. or ride or not alive:
		return false
	safe = 1.7
	_lose()
	squash_v -= 5.
	vs *= .7
	if chambers <= 0:
		alive = false
		popped.emit("pop")
	return true

## a blow costs the bubble first, then an air chamber
func _lose() -> void:
	if shield:
		shield = false
		shielded.emit()
		return
	if not god:
		chambers -= 1
	hit.emit("crash")

## carried: steer across, height follows the mount
func _carried(dt: float) -> void:
	vs = lerpf(vs, 24., 1. - exp(-dt * 1.2))
	var hw := minf(W.sec_at(s).hw(s), 9.) - .6
	tx = clampf(tx, -hw, hw)
	vx += (clampf((tx - x) * 26., -70., 70.) - vx * 8.) * dt
	x += vx * dt
	s += vs * dt
	ride_t += dt
	var k := smoothstep(0., .6, ride_t)
	h = W.T.y(s) + (ride_h if perched else lerpf(ride_from, ride_h, k) + sin(k * PI) * .9)
	vy = 0.
	_grab(dt)
	_place(dt)

func height() -> float:
	return .62 if duck > 0. else 1.28

## highest thing we can rest on; walls and beams are reported through `block`
func support(ss: float, xx: float, hh: float) -> float:
	var q := W.sec_at(ss)
	var base := W.T.y(ss)
	var top := base + q.off(ss, xx)
	for sec in [q, W.sec_at(ss + 3.)]:
		for b: WorldGen.Box in sec.boxes:
			if not b.live or b.fall > 0. or b.kind in [WorldGen.SOFT, WorldGen.GLASS, WorldGen.GRIT, WorldGen.ROT, WorldGen.LOWBAR]:
				continue
			if ss > b.s0 and ss < b.s1 and xx > b.x0 - .25 and xx < b.x1 + .25:
				var t := base + lerpf(b.hf, b.hb, clampf((ss - b.s0) / (b.s1 - b.s0), 0., 1.))
				if t <= hh + .5 and t > top:
					top = t
	return top

func tick(dt: float) -> void:
	if not alive:
		return
	safe = maxf(0., safe - dt)
	duck = maxf(0., duck - dt)
	bump_cd = maxf(0., bump_cd - dt)
	hop_t -= dt
	soft = maxf(0., soft - dt)
	if ride:
		_carried(dt)
		return
	var q := W.sec_at(s)
	# ---- along the current
	var cur := W.current(s, x)
	boosting = want_boost and boost > .01 and run
	if boosting:
		boost = maxf(0., boost - dt * burn)
		cur += push
	if not run:
		cur = 5.
	var pull := (.35 if air else 1.5) + (1.6 if boosting else 0.)
	vs = lerpf(vs, cur, 1. - exp(-dt * pull))
	if q.kind == "drop" and air:
		vs = minf(vs, 17.)
	# ---- steering: spring towards the finger, momentum, centrifugal drift
	var hw := q.hw(s) - RAD * .8
	tx = clampf(tx, -hw - .4, hw + .4)
	var k := (34. if not air else 15.) * agile * agile
	var ax := clampf((tx - x) * k, -95. * agile, 95. * agile) - vx * (9.5 if not air else 5.) * agile
	ax += -W.T.curv(s) * vs * vs * .55 + wind * (1. if not air else .6)
	if q.shape in ["half", "pipe"] and not air:
		ax -= (q.off(s, x + .15) - q.off(s, x - .15)) / .3 * 13.
	if dodge:
		tx = dodge_x
		ax = clampf((dodge_x - x) * 60., -120., 120.) - vx * 9.
		vs = minf(vs, 5.)
		if absf(dodge_x - x) < .25 or s > dodge.s1:
			dodge = null
	vx += ax * dt
	vx = clampf(vx, -17., 17.)
	var px := x
	var ps := s
	x += vx * dt
	s += maxf(vs, 0. if not dodge else -6.) * dt
	if absf(x) > hw:
		x = signf(x) * hw
		if absf(vx) > 5. and bump_cd <= 0.:
			bump_cd = .4
			hit.emit("rub")
		vx *= -.25
		vs -= vs * .5 * dt
	var q1 := W.sec_at(s)
	seam = q1 != q
	q = q1
	_solids(ps, px, dt)
	# ---- vertical
	var gy := support(s, x, h)
	if q.g1 < INF and s >= q.g1 and ps < q.g1 and h < gy and h > gy - 1.3:
		h = gy # forgiving lip
	if air:
		air_t += dt
		vy -= G * dt * (.8 if soft > 0. else 1.)
		if soft > 0. and q.g0 < INF and s > q.g0 - 2. and s < q.g1 and h + vy * dt < W.T.y(q.g1) + 1.2:
			vy = maxf(vy, 1.5) # never dropped into a gap by a creature
		h += vy * dt
		peak = maxf(peak, h)
		if h + 1.2 > W.T.y(s) + q.ceil and q.g0 == INF:
			h = W.T.y(s) + q.ceil - 1.2
			vy = minf(vy, 0.)
		if h <= gy:
			soft = 0.
			var v := -vy
			h = gy
			air = false
			vy = 0.
			coy = 0.
			squash_v -= clampf(v * .55, 0., 7.)
			landed.emit(v)
			if absf(flip_v) > 0.:
				flip = 0.
				flip_v = 0.
		elif h < W.T.y(s) - 7. - (0. if q.g0 == INF else 0.):
			if god:
				h = W.T.y(q.g1 + 1.) + 3.
				s = q.g1 + 1.
				vy = 0.
			else:
				alive = false
				popped.emit("fall")
	else:
		seam = seam and absf(gy - h) > .12 and absf(gy - h) < .8
		var gv := (gy - h) / maxf(dt, .0001) if not seam else vy
		# leave the surface when it drops away faster than gravity can follow
		var nexty := support(s + maxf(vs, 4.) * dt, x, h + .3)
		if gy < h - .10 - vs * dt * .45 and not seam or (vy > 1.2 and gv < vy - G * dt * 3.):
			air = true
			air_t = 0.
			peak = h
			vy = clampf(vy, -9., 11.)
			coy = .10
			if vy > 3.:
				launched.emit(vy)
				trick += 1
				if vy > 5.2:
					flip_v = TAU / 1.0 * (1. if trick % 2 else -1.)
		else:
			vy = lerpf(vy, gv, .6) if absf(gv) < 30. else 0.
			h = gy
		nexty = nexty
	coy -= dt
	if hop_t > 0. and (not air or coy > 0.):
		hop_t = 0.
		coy = 0.
		if not air:
			air_t = 0.
			peak = h
		air = true
		vy = maxf(vy, 0.) * .6 + leap
		h += .02
		squash_v += 3.
		launched.emit(6.)
	_grab(dt)
	_place(dt)

func _grab(dt: float) -> void:
	var q := W.sec_at(s)
	for sec in [q, W.sec_at(s + 3.)]:
		for l in sec.loot:
			if l[4] and absf(l[0] - s) < 1.1 + vs * dt and absf(l[1] - x) < (1.15 if not ride else 1.7):
				var ly: float = W.T.y(l[0]) + sec.off(l[0], l[1]) + l[2]
				if absf(ly - h - .4) < (1.35 if not ride else 2.6):
					took.emit(l[3], (l[4] as Node3D).global_position)
					l[4].queue_free()
					l[4] = null

func _solids(ps: float, px: float, _dt: float) -> void:
	for sec in [W.sec_at(s), W.sec_at(s + 3.)]:
		for b: WorldGen.Box in sec.boxes:
			if b.fall > 1.2:
				continue
			if b.kind == WorldGen.ROT:
				_arm(b)
				continue
			if not b.live or s < b.s0 - RAD or ps > b.s1 + RAD * .6 or x < b.x0 - RAD or x > b.x1 + RAD:
				continue
			var base := W.T.y(clampf(s, b.s0, b.s1))
			var t := base + lerpf(b.hf, b.hb, clampf((s - b.s0) / maxf(b.s1 - b.s0, .01), 0., 1.))
			match b.kind:
				WorldGen.SOFT:
					if h < base + b.hf + .25:
						b.live = false
						vs *= .93
						knocked.emit(b)
					continue
				WorldGen.GLASS:
					b.live = false
					vs *= .95
					smashed.emit(b)
					continue
				WorldGen.GRIT:
					if not air:
						vs = lerpf(vs, 6., .06)
						if bump_cd <= 0.:
							bump_cd = .25
							hit.emit("grit")
					continue
				WorldGen.KICK:
					if h >= t - .55:
						continue
			if h >= t - .5 or h + height() < base + b.bot:
				continue
			# how it was met: from the front, or along the side
			var from_side := ps > b.s0 - RAD * .5 and (px <= b.x0 - RAD + .12 or px >= b.x1 + RAD - .12)
			var ol := x - (b.x0 - RAD)
			var outr := (b.x1 + RAD) - x
			var graze := minf(ol, outr)
			if from_side or graze < .42 or safe > 0. or dodge == b:
				if b.kind == WorldGen.LOWBAR:
					continue
				if dodge != b and (safe <= 0. or graze < 1.):
					x = b.x0 - RAD if ol < outr else b.x1 + RAD
					vx = (-1. if ol < outr else 1.) * maxf(1.5, absf(vx) * .3)
					tx = x
					if bump_cd <= 0.:
						bump_cd = .35
						vs *= .86
						hit.emit("rub")
				elif s > b.s0 - RAD and ps <= b.s0 - RAD + .3:
					s = minf(s, b.s0 - RAD)
				continue
			_crash(b)
			return

## rotating barrier: distance to the turning arm
func _arm(b: WorldGen.Box) -> void:
	var ds := s - (b.s0 + b.s1) * .5
	var dx := x - (b.x0 + b.x1) * .5
	if absf(ds) > b.arm + 1. or safe > 0. or h > W.T.y(s) + b.hf:
		return
	var ca := cos(b.ang)
	var sa := sin(b.ang)
	if absf(dx * ca + ds * sa) < b.arm + .3 and absf(ds * ca - dx * sa) < .75:
		_crash(b)
		vx += signf(dx) * 5.

func _crash(b: WorldGen.Box) -> void:
	why = "box"
	safe = 1.
	_lose()
	if chambers <= 0:
		alive = false
		popped.emit("pop")
		return
	safe = 1.7
	squash_v -= 5.
	if b.kind in [WorldGen.LOWBAR, WorldGen.ROT]:
		vs *= .35
		duck = .8 if b.kind == WorldGen.LOWBAR else 0.
		return
	# bounce back, then the current carries the tube round the nearest open side
	s = b.s0 - RAD
	vs = -4.5
	dodge = b
	var hw := W.sec_at(s).hw(s) - RAD
	var l := b.x0 - RAD - .5
	var r := b.x1 + RAD + .5
	if not is_nan(b.gate):
		dodge_x = b.gate
	elif l < -hw:
		dodge_x = r
	elif r > hw:
		dodge_x = l
	else:
		dodge_x = l if x - b.x0 < b.x1 - x else r
	if not is_nan(b.gate) or true:
		pass

func _place(dt: float) -> void:
	var q := W.sec_at(s)
	var y := h
	var fl := 0.
	if ride:
		pass
	elif not air and q.depth > .3:
		fl = 1.
	elif not air:
		y += sin(W.time * 9. + s) * .012
	swell = move_toward(swell, fl, dt * (4. if fl > 0. else 6.))
	if swell > 0. and not ride:
		y += (WorldGen.wave(s, x, W.time) * .85 - .10) * smoothstep(0., 1., swell)
	squash_v += (-squash * 190. - squash_v * 13.) * dt
	squash = clampf(squash + squash_v * dt, -.4, .3)
	var e := .5
	var nx := (support(s, x + e, h + .2) - support(s, x - e, h + .2)) / (2. * e)
	var ns := (support(s + e, x, h + .2) - support(s - e, x, h + .2)) / (2. * e)
	if dt > 0. and not ride:
		var jx := x - seen.y - vx * dt
		var jy := h - seen.z - vy * dt
		var room := .06 + maxf(vs, 6.) * dt * .8
		if absf(jx) > .10:
			lag.x -= jx
		if absf(jy) > (room if not seam or air else .04):
			lag.y -= jy
		lag = lag.clampf(-2.5, 2.5) * exp(-dt * 15.)
	elif ride:
		lag *= exp(-dt * 15.)
	seen = Vector3(s, x, h)
	var F := W.T.frame(s, x + lag.x, y + lag.y)
	var u := Vector3.UP
	if ride:
		u = (Vector3.UP - F.basis.x * ride_roll).normalized()
	elif not air:
		u = (Vector3.UP - F.basis.x * clampf(nx, -1.6, 1.6) + F.basis.z * clampf(ns, -.9, .9)).normalized()
		if fl > 0.:
			var a := WorldGen.wave(s + .5, x, W.time) - WorldGen.wave(s - .5, x, W.time)
			u = (u + F.basis.z * a * .9).normalized()
	else:
		u = (Vector3.UP - F.basis.z * clampf(vy * .035, -.35, .35)).normalized()
	up = up.lerp(u, 1. - exp(-dt * 14.)).normalized() if dt > 0. else u
	yaw = lerpf(yaw, clampf(-vx * .055, -.75, .75), 1. - exp(-dt * 7.))
	var f := (-F.basis.z).rotated(Vector3.UP, yaw)
	var r := f.cross(up).normalized()
	f = up.cross(r).normalized()
	var B := Basis(r, up, -f)
	flip += flip_v * dt
	if absf(flip) > TAU:
		flip = 0.
		flip_v = 0.
	transform = Transform3D(B, F.origin)
	if model:
		model.pose(dt, self)
