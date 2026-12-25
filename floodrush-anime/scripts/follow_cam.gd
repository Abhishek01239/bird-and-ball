class_name FollowCam extends Camera3D
## Chase camera: close behind the tube so the rider is the star, horizon in the upper quarter, room-aware height.
const HH := 2.6 ## height above the tube, metres
const BACK := 4.5 ## distance behind it
const FOV := 56.
const UPRIGHT := .5625 ## width over height of a 9:16 phone
var angle := FOV
var P: PlayerTube
var W: WorldGen
var y := 0.
var fx := 0.
var hh := HH
var back := BACK
var roll := 0.
var shake := 0.
var pull := 0.
var orbit := 0.
var intro := 0.
var ay := 0.
var far_k := 0. ## pulled back to show a mount
var dodge := 0. ## sideways offset that keeps the rider in sight past something tall
var behind := 0. ## 1 = swung round to show what is chasing
var want_behind := 0.

func _ready() -> void:
	_frame(0.)
	near = .12
	far = 1900.
	current = true

## `angle` is how wide the picture is on a phone held upright. Tablets, unfolded phones and wide windows keep the height of that picture and see more to the sides;
## `trim` gives up a little of the height again so that the edges are not stretched.
func _frame(trim: float) -> void:
	var z := get_viewport().get_visible_rect().size
	var a := z.x / maxf(z.y, 1.)
	if a <= UPRIGHT:
		keep_aspect = Camera3D.KEEP_WIDTH
		fov = angle
	else:
		keep_aspect = Camera3D.KEEP_HEIGHT
		fov = rad_to_deg(2. * atan(tan(deg_to_rad(angle) * .5) / (UPRIGHT * pow(a / UPRIGHT, trim))))

func reset() -> void:
	y = P.h
	fx = P.x
	hh = HH
	back = BACK
	pull = 0.
	shake = 0.
	ay = 0.
	far_k = 0.
	dodge = 0.
	behind = 0.
	want_behind = 0.

const LOOK: Array[float] = [0., .1, .2, .3]

## does the line from a camera at (cs, cx, cy) to the rider run into something standing?
func _hidden(L: Array, cs: float, cx: float, cy: float) -> bool:
	var ph := P.h + .5
	var m := P.s - .7 - cs
	for b: WorldGen.Box in L:
		var a := clampf((b.s0 - .5 - cs) / m, 0., 1.)
		var e := clampf((b.s1 + .3 - cs) / m, 0., 1.)
		if e <= a:
			continue
		var top := W.T.y(b.s0) + maxf(b.hf, b.hb)
		var x0 := minf(lerpf(cx, P.x, a), lerpf(cx, P.x, e))
		var x1 := maxf(lerpf(cx, P.x, a), lerpf(cx, P.x, e))
		if minf(lerpf(cy, ph, a), lerpf(cy, ph, e)) < top + .25 and x1 > b.x0 - .35 and x0 < b.x1 + .35:
			return true
	return false

## The nearest sidestep that keeps the rider in sight now and for the next moment, as one move.
func _side(cx: float, cy: float) -> float:
	var cs := P.s - back
	var L := []
	for q in W.secs:
		if q.s1 < cs - 2. or q.s0 > P.s:
			continue
		for b in q.boxes:
			if b.live and b.kind == WorldGen.SOLID and b.fall <= 0. and maxf(b.hf, b.hb) > 1.2 and b.s1 > cs - 1. and b.s0 < P.s:
				L.append(b)
	if L.is_empty():
		return 0.
	var best := 0.
	var score := INF
	for i in 13:
		for e: float in ([1.] if i == 0 else [1., -1.]):
			var o := i * .5 * e
			var c := i * .5 + absf(o - dodge) * .5
			if c >= score:
				continue
			for a: float in LOOK:
				if _hidden(L, cs + P.vs * a, cx + o, cy):
					c += 20. if a == 0. else 12.
			if c < score:
				score = c
				best = o
	return best

## Highest the camera may be so that it comes down to the next ceiling on a slope, not in a step.
func _roof(cs: float) -> float:
	var m := INF
	for i in 9:
		var d := i * 2.
		var q := W.sec_at(cs + d)
		if q.ceil < 90.:
			m = minf(m, W.T.y(cs + d) + q.ceil - .45 + d * .4)
	return m

func update(dt: float, menu: bool) -> void:
	if menu:
		orbit += dt
		var a := .55 + sin(orbit * .22) * .55 + PI
		var o := P.position + Vector3(0, .55, 0)
		position = o + Basis(Vector3.UP, -W.T.yaw(P.s)) * Vector3(sin(a) * 2.9, .85 + sin(orbit * .31) * .15, cos(a) * 2.9)
		look_at(o + Vector3(0, -.30, 0))
		angle = 52.
		_frame(0.)
		intro = 1.
		return
	intro = move_toward(intro, 0., dt * .75)
	shake = move_toward(shake, 0., dt * 1.9)
	var high := 0. if P.ride else clampf((P.h - W.T.y(P.s) - 2.) / 6., 0., 1.) if P.air and W.sec_at(P.s).g0 == INF else (clampf(P.air_t * 1.3, 0., 1.) if P.air else 0.)
	pull = lerpf(pull, high, 1. - exp(-dt * 2.2))
	# lowest ceiling between camera and a little ahead of the tube
	var c := 99.
	for d in [-9., -5., -1., 3., 6.]:
		c = minf(c, W.sec_at(P.s + d).ceil)
	far_k = move_toward(far_k, 1. if P.ride and not P.ride_wet else (.35 if P.ride else 0.), dt * (1.1 if P.ride else .55))
	var fk := smoothstep(0., 1., far_k)
	var big := clampf(P.ride_k - 1.4, 0., 1.2) * fk
	var wh := minf(HH + pull * 1.3 + fk * 5.2 + big * 3.6, c - 1.05)
	# structures overhead: under them in good time, up again behind them
	var cs := P.s - back
	for d in [0., 2.5, 5., 7.5, 10.]:
		var q := W.sec_at(cs + d)
		if q.ceil < 90.:
			wh = minf(wh, W.T.y(cs + d) + q.ceil - .5 - y)
	for q in W.secs:
		if q.s0 > P.s + 4. or q.s1 < cs - 4.:
			continue
		for o in q.over:
			if not P.ride and P.h < W.T.y(o[0]) + o[2] - .6 and cs > o[0] - 9. and cs < o[1] + .8:
				wh = minf(wh, W.T.y(o[0]) + o[2] - .75 - y)
	hh += clampf((wh - hh) * (1. - exp(-dt * (13. if wh < hh else 2.5))), -15. * dt, 15. * dt)
	back = lerpf(back, (BACK if c > 90. else BACK - .3) + pull * 1.6 + fk * 8.2 + big * 4.2 + (.7 if P.boosting else 0.), 1. - exp(-dt * 3.))
	y = lerpf(y, P.h, 1. - exp(-dt * (6. if P.air and P.vy > -4. else (13. if P.air or P.ride or y - P.h < .5 else 5.))))
	y = clampf(y, P.h - 2.2, P.h + 3.4)
	fx = lerpf(fx, P.x, 1. - exp(-dt * 7.5))
	var q := W.sec_at(P.s - back)
	var lim := q.hw(P.s - back) - .5
	var cx := clampf(fx * .92, -lim, lim)
	var cy := y + hh
	if P.run and not P.ride:
		# look a moment ahead, so the move is finished before the obstacle arrives
		var w := _side(cx, cy)
		dodge += clampf((w - dodge) * (1. - exp(-dt * (14. if absf(w) > absf(dodge) else 3.))), -17. * dt, 17. * dt)
	else:
		dodge = lerpf(dodge, 0., 1. - exp(-dt * 4.))
	cx = clampf(cx + dodge, -lim - 1., lim + 1.)
	var gy := W.T.y(P.s - back) + maxf(0., q.off(P.s - back, cx) if q.g0 == INF else 0.)
	cy = clampf(cy, gy + 1.3, gy + q.ceil - .45) if q.ceil < 90. else maxf(cy, gy + 1.5)
	if not P.ride:
		cy = minf(cy, _roof(P.s - back))
	var p := W.T.pos(P.s - back, cx, cy)
	var look := W.T.pos(P.s + 2.4, fx * .97, y + .62)
	var ahead := W.T.pos(P.s + 14., fx * .7, lerpf(y, W.T.y(P.s + 14.), .5 if not P.ride else .12))
	look = look.lerp(ahead, .10)
	behind = move_toward(behind, want_behind, dt * 1.05)
	if behind > 0.:
		# swing past the rider's shoulder and look back at what is coming
		var k := smoothstep(0., 1., behind)
		var a := k * 2.75
		var F := W.T.frame(P.s, P.x, P.h).basis
		var R := lerpf(back, 7.2, sin(minf(k, 1.) * PI * .5))
		var o := P.position + F.x * sin(a) * R + F.z * cos(a) * R + Vector3(0, lerpf(hh, 2.1, k), 0)
		p = p.lerp(o, smoothstep(0., .15, behind))
		look = look.lerp(P.position + Vector3(0, lerpf(.45, 2.6, k), 0) + F.z * k * 9., smoothstep(0., .4, behind))
	if intro > 0.:
		var k := smoothstep(0., 1., intro)
		p = p.lerp(P.position + W.T.frame(P.s, 0, 0).basis * Vector3(2.6, 1.5, -2.4), k)
		look = look.lerp(P.position + Vector3(0, .5, 0), k)
	var sh := shake * shake * (1. if Save.d.shake else 0.)
	var tm := W.time
	p += Vector3(sin(tm * 61.) * .22, sin(tm * 73. + 1.) * .22, 0) * sh
	position = p
	look_at(look)
	roll = lerpf(roll, clampf(-P.vx * .0045 - W.T.curv(P.s) * 2.2, -.07, .07), 1. - exp(-dt * 5.))
	rotation.z += roll + sin(tm * 47.) * .012 * sh
	angle = lerpf(angle, FOV + clampf((P.vs - 17.) * .35, 0., 6.) + (5. if P.boosting else 0.), 1. - exp(-dt * 4.))
	_frame(.35 * (1. - intro))
