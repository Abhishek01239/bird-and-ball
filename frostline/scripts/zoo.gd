extends Node3D
## Creature viewer used for visual QA: godot res://scenes/zoo.tscn -- --who=dragon_fire --view=side

func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=")
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(.45, .58, .72)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.55, .65, .8)
	e.ambient_light_energy = .7
	e.glow_enabled = true
	env.environment = e
	if a.has("alpha"):
		get_viewport().transparent_bg = true
		e.background_mode = Environment.BG_CLEAR_COLOR
		e.glow_enabled = false
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 140 if a.get("view", "") != "back" else -30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	var who: Array = a.who.split(",")
	var out: String = a.out
	var cam := Camera3D.new()
	add_child(cam)
	for w: String in who:
		var c: Creature
		if w.begins_with("dragon_"):
			c = Dragon.new().build(w.trim_prefix("dragon_"))
		elif w in Beast.KINDS:
			c = Beast.new().build(w)
		elif w in Serpent.KINDS:
			c = Serpent.new().build(w)
		elif w in Drifter.KINDS:
			c = Drifter.new().build(w)
		else:
			c = Rider.new().build(int(a.get("char", 0)), int(a.get("board", 0)))
			(c as Rider).state = a.get("state", "ride")
		add_child(c)
		for i in 40:
			if c is Serpent:
				(c as Serpent).mouth = 1.0
				(c as Serpent).follow(func(u: float) -> Vector3: return Vector3(sin(u * 5.) * 4., 6. * sin(u * 3.), u * 30.))
			else:
				c.call("animate", .035)
		await get_tree().process_frame
		var box := AABB()
		for m in c.find_children("*", "MeshInstance3D", true, false):
			var bb: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			box = bb if box.size == Vector3.ZERO else box.merge(bb)
		var r := box.size.length() * float(a.get("zoom", .62))
		var ctr := box.get_center()
		if c is Serpent:
			ctr = Vector3(0, 0, 2)
			r = 13.
		if a.has("head"):
			ctr = Vector3(0, box.get_center().y, box.position.z + box.size.z * .12)
			r *= .4
		for v in [["f", Vector3(.75, .25, -1)], ["b", Vector3(.6, .6, 1)]]:
			cam.look_at_from_position(ctr + (v[1] as Vector3).normalized() * r * 1.35, ctr)
			cam.fov = 50
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s%s_%s.png" % [out, w, v[0]])
		c.queue_free()
	get_tree().quit()
