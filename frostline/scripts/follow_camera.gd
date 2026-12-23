class_name FollowCamera extends Camera3D
## Portrait chase camera: rider in the lower-middle, wide look-ahead, speed-based FOV, encounter framing.
var P: Player
var W: World
var shake_v := 0.0
var up := 0.0
var y := 0.0
var fx := 0.0
var orbit := 0.0
var intro := 0.0
var tall := 0.0
var fast := 0.0

func _ready() -> void:
	keep_aspect = Camera3D.KEEP_WIDTH
	fov = 46.
	near = .15
	far = 1900.
	current = true

func reset() -> void:
	y = P.h
	fx = P.x
	shake_v = 0.
	tall = 0.

func update(dt: float, menu: bool, ev: EventDirector) -> void:
	if menu:
		orbit += dt * .16
		var a := 2.62 + sin(orbit) * .5
		var o := P.position + Vector3(0, 1.0, 0)
		position = o + Vector3(sin(a) * 4.3, .75, cos(a) * 4.3)
		look_at(o + Vector3(0, .55, 0))
		fov = 50.
		intro = 1.
		return
	intro = move_toward(intro, 0., dt * .9)
	shake_v = move_toward(shake_v, 0., dt * 1.6)
	var want := 0.
	if P.mode == Player.RIDE:
		want = 1.
	elif ev.ev and ev.ev.kind in ["dragon", "colossus", "whale", "jelly", "serpent"]:
		want = .45
	tall = lerpf(tall, want, 1. - exp(-dt * 1.6))
	var ride := 1. if P.mode == Player.RIDE else 0.
	fast = lerpf(fast, 1. if P.boosting else 0., 1. - exp(-dt * 4.))
	y = lerpf(y, P.h, 1. - exp(-dt * (13. if P.mode == Player.GROUND or P.vy < -9. else 6.)))
	fx = lerpf(fx, P.x, 1. - exp(-dt * 7.))
	var back := 6.9 + tall * 2.2 + ride * 5.5 + fast * .5
	var hh := 4.1 + tall * .3 + ride * 2.9
	var cs := P.s - back
	var cx := fx * .80
	if P.mode == Player.TUNNEL:
		hh = 3.1
		back = 6.
	var c := W.pos(P.s - back, cx, y + hh)
	var gy := W.height(P.s - back, clampf(cx, -9., 9.)) + 1.6
	if P.mode != Player.TUNNEL and W.chasm(P.s - back) < .05:
		c.y = maxf(c.y, gy)
	var ahead := 17.
	var t := W.pos(P.s + ahead, fx * .62, lerpf(y, W.Y(P.s + ahead), .45) + .9 + tall * 3.1 - ride * 3.)
	if intro > 0.:
		var k := smoothstep(0., 1., intro)
		c = c.lerp(P.position + Vector3(3.2, 1.6, -3.6), k)
		t = t.lerp(P.position + Vector3(0, 1.3, 0), k)
	var sh := shake_v * shake_v
	var tm := Time.get_ticks_msec() * .001
	c += Vector3(sin(tm * 61.) * .5, sin(tm * 73. + 1.) * .5, 0) * sh
	position = c
	look_at(t)
	rotation.z += -clampf(P.vx * .0035, -.06, .06) + sin(tm * 47.) * .025 * sh
	fov = lerpf(fov, 45. + clampf((P.speed - 22.) * .32, 0., 9.) + fast * 7. + ride * 5., 1. - exp(-dt * 4.))
