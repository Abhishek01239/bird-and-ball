extends Node3D
## Turntable for the riders and cars: godot --path . res://tests/look.tscn -- --out=FILE [--one=K | --cars]
func _ready() -> void:
	var out := "look.png"
	var one := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--one="):
			one = int(a.substr(6))
	Mats.warm(Perf.level)
	var A := SkyLight.new()
	add_child(A)
	A.update(5, 5, 0., 0., Vector3.ZERO, .1)
	var cars := OS.get_cmdline_user_args().has("--cars")
	for i in (10 if cars else 0):
		var m := MeshInstance3D.new()
		m.mesh = Vehicles.car(i % 5)[1 if i == 9 else 0]
		m.scale = Vector3.ONE * .30
		m.position = Vector3((i % 5 - 2) * 1.35, .25 - 1.2 * (i / 5), 0)
		m.rotation.y = PI * .5 + .75 if i < 5 else -.7
		add_child(m)
	for i in (0 if cars else 10):
		var m := RiderModel.new()
		add_child(m)
		m.build(i % 5 if one < 0 else one, i % 5)
		m.position = Vector3((i % 5 - 2) * 1.35, -1.5 * (i / 5), 0)
		m.rotation.y = .35 if i < 5 else PI + .45
		if one >= 0:
			m.visible = i in [1, 3]
			m.rotation.y = .5 if i == 1 else PI + .5
			m.position = Vector3(-.65 if i == 1 else .65, -.75, 0)
		m.body.position.y = .35
		m.ring.position.y = -.35
		m.pet.position = Vector3(0, -.30, .05)
		for a in 2:
			m.arms[a].rotation = Vector3(-.35, -(-1. if a == 0 else 1.) * .45, 0)
	var c := Camera3D.new()
	add_child(c)
	c.fov = 24. if one < 0 else 11.
	c.position = Vector3(0, 1.6, 9.)
	c.look_at(Vector3(0, -.35, 0))
	c.current = true
	for i in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
