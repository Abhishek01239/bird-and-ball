extends Node
## Headless functional tests: godot --headless res://tests/test_game.tscn -- [--phase=2]
var G: Node
var fails := 0

func ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	get_viewport().push_input(e, true)

func drag(i: int, a: Vector2, b: Vector2, n := 5) -> void:
	for k in n:
		var e := InputEventScreenDrag.new()
		e.index = i
		e.position = a.lerp(b, (k + 1.) / n)
		get_viewport().push_input(e, true)
		await get_tree().process_frame

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if "--phase=2" in OS.get_cmdline_user_args():
		ok(int(Save.d.shards) == 777, "shards survive a restart")
		ok(Save.d.chars.has("ember") and int(Save.d.char) == 1, "unlock and equipped rider survive a restart")
		get_tree().quit(fails)
		return
	if "--phase=3" in OS.get_cmdline_user_args():
		ok(Save.d.runs is float or Save.d.runs is int, "corrupt profile falls back to a valid one")
		ok(int(Save.d.shards) >= 0 and Save.d.chars.has("nova"), "backup or defaults loaded after corruption")
		get_tree().quit(fails)
		return
	G = load("res://scenes/main.tscn").instantiate()
	add_child(G)
	await frames(5)
	ok(G.state == 0, "boots to menu")
	G.U.open("garage")
	await frames(3)
	G.back()
	await frames(3)
	ok(G.state == 0 and G.U.menu != null, "back button closes a panel and returns to the menu")
	G.start_run()
	G.P.god = true
	await frames(40)
	ok(G.state == 1 and G.P.speed > 1., "run starts and accelerates")
	var c := Vector2(540, 1400)
	var x0: float = G.P.tx
	touch(0, c, true)
	await drag(0, c, c + Vector2(200, 0))
	ok(absf(G.P.tx - x0 - 200. / get_viewport().get_visible_rect().size.x * 17.) < .3, "horizontal drag steers right, 1:1 with the finger")
	ok(G.P.mode == Player.GROUND, "horizontal drag does not jump")
	await drag(0, c + Vector2(200, 0), c + Vector2(-100, 0))
	ok(G.P.tx < x0 + 1., "drag back steers left")
	touch(0, c, false)
	await frames(5)
	touch(0, c, true)
	await drag(0, c, c + Vector2(8, -260), 4)
	await frames(2)
	ok(G.P.mode == Player.AIR and G.P.vy > 0., "flick up jumps")
	touch(0, c, false)
	await frames(90)
	touch(0, c, true)
	await drag(0, c, c + Vector2(-6, 260), 4)
	await frames(2)
	ok(G.P.slide_t > 0., "flick down slides")
	touch(0, c, false)
	await frames(60)
	touch(0, c, true)
	await frames(25)
	ok(G.P.boosting, "hold boosts")
	touch(1, c + Vector2(100, 0), true)
	touch(1, c + Vector2(100, 0), false)
	await frames(2)
	ok(G.P.boosting, "a second finger does not interrupt the hold")
	touch(0, c, false)
	await frames(3)
	ok(not G.P.boosting, "release stops boost")
	var hits := [0]
	G.T.interact.connect(func(): hits[0] += 1)
	for i in 2:
		touch(0, c, true)
		await frames(3)
		touch(0, c, false)
		await frames(4)
	ok(hits[0] == 1, "double tap triggers creature interaction")
	var s0: float = G.P.s
	G.back()
	await frames(10)
	ok(G.state == 2 and get_tree().paused, "back button pauses a run")
	s0 = G.P.s
	await frames(20)
	ok(G.P.s == s0, "world is frozen while paused")
	G.back()
	await frames(150)
	ok(G.state == 1 and not get_tree().paused and G.P.s > s0, "resume counts down and continues")
	G.P.god = false
	G.P.shields = 1
	G.P.hurt(null, "test")
	await frames(260)
	ok(G.state == 3 and G.U.panel != null, "death shows the run summary")
	ok(is_equal_approx(Engine.time_scale, 1.), "time scale restored after death")
	G.start_run()
	await frames(20)
	ok(G.state == 1 and G.P.s < 40. and G.P.shields == 2, "ride again restarts cleanly")
	G._notification(NOTIFICATION_APPLICATION_PAUSED)
	G._notification(NOTIFICATION_APPLICATION_RESUMED)
	ok(not AudioServer.is_bus_mute(0), "audio returns after an interruption")
	Save.d.shards = 777
	Save.d.chars.append("ember")
	Save.d.char = 1
	Save.save()
	Save.save()
	ok(FileAccess.file_exists("user://profile.json"), "profile written")
	for bad in ["LEVEL", "Level"]:
		for f in DirAccess.get_files_at("res://scripts"):
			if f.ends_with("ui.gd"):
				ok(not FileAccess.get_file_as_string("res://scripts/" + f).contains('"' + bad), "no '%s' text in the UI" % bad)
	get_tree().quit(fails)
