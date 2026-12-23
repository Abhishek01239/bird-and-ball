class_name TouchInput extends Node
## One-handed gestures: drag = carve (1:1 with the finger), flick up/down = jump/slide, hold = boost, double tap = creature action.
signal jump
signal slide
signal interact
var P: Player
var on := false
var id := -1
var st := Vector2.ZERO
var pr := Vector2.ZERO
var t := 0.
var moved := 0.
var vdone := false
var axis := 0
var last_tap := -9.
var last_pos := Vector2.ZERO
var time := 0.
var hold := false
var vel := Vector2.ZERO
var kb_boost := false
var btn_boost := false

func active(v: bool) -> void:
	on = v
	id = -1
	hold = false
	btn_boost = false
	kb_boost = false
	if P:
		P.boost_hold = false

func _unhandled_input(e: InputEvent) -> void:
	if not on:
		return
	var W := float(get_viewport().get_visible_rect().size.x)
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
				if time - last_tap < .34 and e.position.distance_to(last_pos) < W * .25:
					last_tap = -9.
					interact.emit()
				else:
					last_tap = time
					last_pos = e.position
					if P.grav < .6:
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
			P.steer(d.x / W * 17. * float(Save.d.sens))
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
			KEY_E:
				if e.pressed:
					interact.emit()
			KEY_SHIFT:
				kb_boost = e.pressed

func _process(dt: float) -> void:
	time += dt
	if not on:
		return
	if id != -1:
		t += dt
		if t > .22 and not vdone and moved < get_viewport().get_visible_rect().size.x * .9:
			hold = true
	var k := Input.get_axis("ui_left", "ui_right")
	if k != 0.:
		P.steer(k * dt * 17.)
	P.boost_hold = hold or kb_boost or btn_boost if not P.bot else P.boost_hold
