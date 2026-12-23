class_name FollowCam extends Camera3D
## Chase camera: high behind the tube, tube just below centre, horizon in the upper quarter, room-aware height.
var P: PlayerTube
var W: WorldGen
var y := 0.
var fx := 0.
var hh := 3.9
var back := 7.8
var roll := 0.
var shake := 0.
var pull := 0.
var orbit := 0.
var intro := 0.
var ay := 0.
var far_k := 0. ## pulled back to show a mount

func _ready() -> void:
	keep_aspect = Camera3D.KEEP_WIDTH
	fov = 50.
	near = .12
	far = 1900.
	current = true

func reset() -> void:
	y = P.h
	fx = P.x
	hh = 3.9
	back = 7.8
	pull = 0.
	shake = 0.
	ay = 0.
	far_k = 0.

func update(dt: float, menu: bool) -> void:
	if menu:
		orbit += dt
		var a := .55 + sin(orbit * .22) * .55 + PI
		var o := P.position + Vector3(0, .55, 0)
		position = o + Basis(Vector3.UP, -W.T.yaw(P.s)) * Vector3(sin(a) * 2.9, .85 + sin(orbit * .31) * .15, cos(a) * 2.9)
		look_at(o + Vector3(0, -.10, 0))
		fov = 52.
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
	far_k = move_toward(far_k, 1. if P.ride and not P.ride_wet else (.35 if P.ride else 0.), dt * .55)
	var fk := smoothstep(0., 1., far_k)
	var wh := minf(3.9 + pull * 1.6 + fk * 3.6, c - 1.05)
	hh = lerpf(hh, wh, 1. - exp(-dt * (9. if wh < hh else 2.5)))
	back = lerpf(back, (7.6 if c > 90. else 6.6) + pull * 1.8 + fk * 6. + (.9 if P.boosting else 0.), 1. - exp(-dt * 3.))
	y = lerpf(y, P.h, 1. - exp(-dt * (6. if P.air and P.vy > -4. else 13.)))
	y = clampf(y, P.h - 2.2, P.h + 3.4)
	fx = lerpf(fx, P.x, 1. - exp(-dt * 7.5))
	var q := W.sec_at(P.s - back)
	var cx := clampf(fx * .92, -q.hw(P.s - back) + .5, q.hw(P.s - back) - .5)
	var cy := y + hh
	var gy := W.T.y(P.s - back) + maxf(0., q.off(P.s - back, cx) if q.g0 == INF else 0.)
	cy = clampf(cy, gy + 1.3, gy + q.ceil - .45) if q.ceil < 90. else maxf(cy, gy + 1.5)
	var p := W.T.pos(P.s - back, cx, cy)
	var look := W.T.pos(P.s + 1.3, fx * .97, y + .45)
	var ahead := W.T.pos(P.s + 14., fx * .7, lerpf(y, W.T.y(P.s + 14.), .5 if not P.ride else .12))
	look = look.lerp(ahead, .10)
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
	fov = lerpf(fov, 50. + clampf((P.vs - 17.) * .35, 0., 6.) + (5. if P.boosting else 0.), 1. - exp(-dt * 4.))
