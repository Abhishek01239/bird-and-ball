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
	A.update(0, 0, 0., 0., Vector3.ZERO, .1)
	if OS.get_cmdline_user_args().has("--kids"):
		_kids(out)
		return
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

## both anime riders in every pose, seen from the front and from behind
func _kids(out: String) -> void:
	RenderingServer.set_default_clear_color(Color("8fd0ea"))
	var K := ["rest", "boost", "rise", "fall", "land", "hit", "duck", "cheer"]
	var big := OS.get_cmdline_user_args().has("--big")
	for i in 16:
		if big and not i in [0, 1, 8, 15]:
			continue
		var m := RiderModel.new()
		add_child(m)
		m.build(5 + i / 8, i % 6)
		var P := PlayerTube.new()
		P.run = true
		P.vs = 16.
		P.vx = [0., 0., 0., 0., 0., 0., 0., 0.][i % 8]
		m.t = i * 1.3
		m.blink = 99.
		m.react(K[i % 8], 99.)
		for q in 90:
			m.pose(1. / 60., P)
		m.position = Vector3((i % 4 - 1.5) * 1.5, 2.4 - 1.62 * (i / 4), 0)
		m.rotation.y = PI + .45 if i % 8 < 4 else (.25 if i % 2 else PI - .5)
		P.free()
		if big:
			var j := [0, 1, 8, 15].find(i)
			m.position = Vector3((j % 2 - .5) * 1.35, .55 - 1.55 * (j / 2), 0)
			m.rotation.y = [PI + .4, .35, PI + .4, .35][j]
	var c := Camera3D.new()
	add_child(c)
	c.fov = 17. if big else 34.
	c.position = Vector3(0, 1.9, 11.)
	c.look_at(Vector3(0, .42, 0))
	c.current = true
	for i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
