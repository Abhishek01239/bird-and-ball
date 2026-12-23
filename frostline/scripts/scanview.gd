extends Node3D
## Prop viewer for visual QA: godot res://scenes/scanview.tscn -- --keys=fir_a,jaca --out=x.png [--lo] [--sky=clouds]
func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=")
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var at := Atmosphere.new()
	add_child(at)
	at.still(a.get("look", "noon"))
	var g := MeshInstance3D.new()
	g.mesh = PlaneMesh.new()
	(g.mesh as PlaneMesh).size = Vector2(300, 300)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(.25, .24, .2)
	g.material_override = gm
	add_child(g)
	var x := 0.
	var top := 0.
	for k: String in a.keys.split(","):
		if ScanIndex.SCAN.has(k) and not Props.ALL.has(k):
			Props.scans(k, [k])
		Props.get_mesh(k, 0)
		for i in Props.cache[k].size():
			var m := MeshInstance3D.new()
			m.mesh = Props.get_lo(k, i) if a.has("lo") else Props.get_mesh(k, i)
			var b := m.mesh.get_aabb()
			add_child(m)
			m.position = Vector3(x - b.position.x, 0, 0)
			x += b.size.x * 1.08 + .1
			top = maxf(top, b.end.y)
			if i + 1 >= int(a.get("n", 99)):
				break
	var c := Camera3D.new()
	add_child(c)
	c.fov = 40
	c.far = 1900
	var asp := get_viewport().get_visible_rect().size
	var r := maxf(top * 1.1, x * asp.y / asp.x) / .728 * .55
	c.look_at_from_position(Vector3(x * .5, top * .55 + r * .12, r * 1.9), Vector3(x * .5, top * .47, 0))
	at.follow(c.position)
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a.out)
	get_tree().quit()
