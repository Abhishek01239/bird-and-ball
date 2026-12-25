class_name TouchInput extends Node
## One-handed gestures: drag = carve (1:1 with the finger), flick up/down = jump/slide, tap = hop, hold = boost.
signal jump
signal slide
var P: PlayerTube
var on := false
var id := -1
var st := Vector2.ZERO
var pr := Vector2.ZERO
var t := 0.
var moved := 0.
var vdone := false
var axis := 0
var time := 0.
var hold := false
var vel := Vector2.ZERO
var kb_boost := false
var btn_boost := false
var btn_dir := 0. ## on-screen steering buttons

func active(v: bool) -> void:
	on = v
	id = -1
	hold = false
	btn_boost = false
	btn_dir = 0.
	kb_boost = false
	if P:
		P.want_boost = false

## what a finger can cross: the width of a phone, also on a tablet or in a wide window
func reach() -> float:
	var z := get_viewport().get_visible_rect().size
	return minf(z.x, z.y * .5625)

func _unhandled_input(e: InputEvent) -> void:
	if not on:
		return
	var W := reach()
	if e is InputEventScreenTouch:
		if e.pressed and id == -1:
			id = e.index
			st = e.position
			pr = st
			t = 0.
			moved = 0.
			vdone = false
			axis = 0
			vel = Vector2.ZERO
		elif not e.pressed and e.index == id:
			id = -1
			hold = false
			if moved < W * .035 and t < .26:
				jump.emit()
	elif e is InputEventScreenDrag and e.index == id:
		var d: Vector2 = e.position - pr
		pr = e.position
		moved = maxf(moved, e.position.distance_to(st))
		vel = vel.lerp(d, .5)
		var tot: Vector2 = pr - st
		if axis == 0 and tot.length() > W * .022:
			axis = 2 if absf(tot.y) > absf(tot.x) * 1.25 else 1
		if axis != 2 or absf(d.x) > absf(d.y):
			P.steer(d.x / W * 15. * float(Save.d.sens))
		if not vdone and absf(tot.y) > W * .075 and absf(tot.y) > absf(tot.x) * .8:
			vdone = true
			hold = false
			(jump if tot.y < 0. else slide).emit()
		# allow chained flicks without lifting
		if vdone and absf(d.y) < 1.5:
			st = pr
			vdone = false
			axis = 0
		if absf(d.x) > absf(d.y) * 2. and not vdone:
			st.y = pr.y
	elif e is InputEventKey and not e.echo:
		match e.keycode:
			KEY_UP, KEY_W, KEY_SPACE:
				if e.pressed:
					jump.emit()
			KEY_DOWN, KEY_S:
				if e.pressed:
					slide.emit()
			KEY_SHIFT:
				kb_boost = e.pressed

func _process(dt: float) -> void:
	time += dt
	if not on:
		return
	if id != -1:
		t += dt
		if t > .22 and not vdone and moved < reach() * .9:
			hold = true
	var k := Input.get_axis("ui_left", "ui_right")
	if k != 0.:
		P.steer(k * dt * 17.)
	if not P.bot:
		P.want_boost = hold or kb_boost or btn_boost
		if btn_dir != 0.:
			P.steer(btn_dir * dt * 15.)
