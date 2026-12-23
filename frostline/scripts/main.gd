extends Node3D
## Game flow: menu -> run -> summary. There are no levels; a run ends only when the rider does.
enum { MENU, RUN, PAUSE, DEAD }
var W := World.new()
var P := Player.new()
var D := EventDirector.new()
var A := Atmosphere.new()
var C := FollowCamera.new()
var T := TouchInput.new()
var U := GameUI.new()
var state := MENU
var time := 0.
var dead_t := 0.
var cause := ""
var qa := {}
var biomes_seen := []
var cur_b := -1
var paused_by_os := false
var qa_t := 0.
var qa_deaths := []
var hitstop := 0.
var nears := 0
var menu_dragon: Dragon
var warm_task := 0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		qa[kv[0]] = kv[1] if kv.size() > 1 else "1"
	add_child(W)
	add_child(P)
	add_child(D)
	add_child(A)
	add_child(C)
	T.P = P
	add_child(T)
	add_child(U)
	U.G = self
	for n in [W, P, D, A]:
		n.process_mode = PROCESS_MODE_PAUSABLE
	if qa.has("quality"):
		Perf.level = int(qa.quality)
	A.W = W
	C.W = W
	C.P = P
	D.setup(W, P, self)
	Perf.apply(W, A)
	Props.warm()
	A.warm()
	FX.dot(true)
	FX.dot(false)
	warm_task = WorkerThreadPool.add_task(Creature.prebuild)
	D.warm()
	P.died.connect(_on_died)
	T.jump.connect(P.jump)
	T.slide.connect(P.duck)
	T.interact.connect(D.interact)
	if qa.has("event"):
		W.forced_event = qa.event
	if qa.has("look"):
		W.forced_look = qa.look
	if qa.has("biome"):
		W.forced_biome = int(qa.biome)
	to_menu()
	if qa.has("play"):
		start_run()
	if qa.has("bot"):
		start_run()
		P.bot = true
		if qa.has("god"):
			P.god = true
	if (qa.has("shots") or qa.has("skip")):
		var q := QA.new()
		q.G = self
		add_child(q)
	if qa.has("screen"):
		U.open(qa.screen)

func new_world() -> void:
	D.reset()
	W.clear_world()
	W.setup(int(qa.seed) + qa_deaths.size() if qa.has("seed") else randi() % 1000000, int(qa.get("biome", 0)) if qa.has("biome") else 0)
	P.setup(W, int(Save.d.char), int(Save.d.board))
	P.reset()
	C.reset()
	biomes_seen.clear()
	cur_b = -1
	if qa.has("start"):
		_skip(float(qa.start))

func _skip(s: float) -> void:
	W.next_event = maxf(W.next_event, s + 80.)
	P.s = s
	W.plan_s = s + 60.
	var g := W.segs[0]
	g.s1 = s + 1000.
	P.h = W.Y(s)
	W.origin = Vector2(W.X(s), s)
	W.clear_range(0, s + 40.)
	for k in W.chunks:
		W.chunks[k].root.queue_free()
	W.chunks.clear()
	W.update(s, true)

func to_menu() -> void:
	get_tree().paused = false
	state = MENU
	T.active(false)
	new_world()
	P.rider.state = "idle"
	Sfx.quiet()
	U.show_menu()
	if menu_dragon:
		menu_dragon.queue_free()
	menu_dragon = Dragon.new().build(["ice", "fire", "storm", "aurora"][randi() % 4])
	add_child(menu_dragon)

func start_run() -> void:
	get_tree().paused = false
	var bot := P.bot
	new_world()
	if menu_dragon:
		menu_dragon.queue_free()
		menu_dragon = null
	state = RUN
	time = 0.
	nears = 0
	P.bot = bot
	P.rider.state = "ride"
	T.active(true)
	U.show_hud()
	Save.d.runs += 1
	C.intro = 1.
	Sfx.play("boost", -2, .8)
	if not Save.d.tutorial and not bot:
		U.tutorial()

func pause_game() -> void:
	if state == RUN:
		state = PAUSE
		get_tree().paused = true
		T.active(false)
		U.show_pause()

func resume_game() -> void:
	if state == PAUSE:
		U.countdown(func(): state = RUN; get_tree().paused = false; T.active(true))

func _on_died(c: String) -> void:
	if state != RUN:
		return
	state = DEAD
	dead_t = 0.
	cause = c
	T.active(false)
	Sfx.quiet()
	shake(1.)
	buzz(120)
	Engine.time_scale = .35 if not qa.has("qa") else 1.
	if qa.has("bot"):
		qa_deaths.append([int(P.s), c, D.ev.kind if D.ev else "-", W.biome_id(P.s)])
		print("DEATH ", qa_deaths[-1])

func _physics_process(_dt: float) -> void:
	pass

var qa_ms: PackedFloat32Array = []

func _process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_frame(dt)
	if qa.has("bot"):
		qa_ms.append((Time.get_ticks_usec() - t0) * .001)

func _frame(dt: float) -> void:
	dt = minf(dt, .05)
	var paused := get_tree().paused
	if not paused:
		if state == MENU:
			P.rider.animate(dt)
			_menu_life(dt)
		elif state == RUN:
			var n := maxi(1, ceili(dt / .0175))
			for i in n:
				P.step(dt / n)
			if state == RUN:
				time += dt
				W.update(P.s)
				W.tick(dt)
				D.step(dt)
				D.animate_all(dt)
				_biome()
				Sfx.mood(clampf(D.intensity + (.25 if P.boosting else 0.), 0., 1.), false)
		elif state == DEAD:
			dead_t += dt / Engine.time_scale
			P.step(dt)
			W.tick(dt)
			if D.c:
				D.animate_all(dt)
			Sfx.mood(0., false)
			if dead_t > .9:
				Engine.time_scale = 1.
			if dead_t > 1.6 and dead_t < 90.:
				dead_t = 100.
				_finish()
		if state == MENU:
			Sfx.mood(0., true)
		A.update(P.s, P.position, D.fog_mul, D.storm)
		C.update(dt, state == MENU, D)
	U.tick(dt)
	if qa.has("bot"):
		_qa(dt)

func _menu_life(dt: float) -> void:
	if menu_dragon:
		var t := menu_dragon.t * .28
		menu_dragon.position = P.position + Vector3(sin(t) * 30., 11. + sin(t * 2.) * 3., -38. + cos(t) * 20.)
		menu_dragon.rotation.y = -t - PI / 2. + PI
		menu_dragon.turn = .8
		menu_dragon.glide = .4 + .4 * sin(t * 3.)
		menu_dragon.animate(dt)
	W.tick(dt)

func _finish() -> void:
	Engine.time_scale = 1.
	var km := P.max_speed * 3.6
	var score := int(P.s + P.shards * 12 + D.surfed * 400 + nears * 25 + P.tricks * 40)
	var rec: bool = P.s > Save.d.best
	var bank := P.shards
	Save.d.best = maxf(Save.d.best, P.s)
	Save.d.best_time = maxf(Save.d.best_time, time)
	Save.d.score = maxi(int(Save.d.score), score)
	Save.d.top_speed = maxf(Save.d.top_speed, km)
	Save.d.total += P.s
	Save.d.time += time
	Save.d.shards = int(Save.d.shards) + bank
	Save.d.earned = int(Save.d.earned) + bank
	var ach := Save.check(P.s, km)
	Save.save()
	if qa.has("bot"):
		start_run()
		return
	U.show_death({cause = cause, dist = P.s, time = time, best = Save.d.best, rec = rec, score = score, shards = bank, creatures = D.seen.size(), speed = km, biomes = biomes_seen.size(), rides = D.surfed, ach = ach})

func _biome() -> void:
	var b := W.biome_id(P.s)
	if b != cur_b:
		cur_b = b
		if not biomes_seen.has(b):
			biomes_seen.append(b)
		Save.visit(b)
		U.biome(Biomes.D[b].name, Biomes.D[b].sub, Biomes.D[b].accent)

func say(a: String, b := "", lvl := 0) -> void:
	U.banner(a, b, lvl)
	if lvl == 1:
		Sfx.play("warn", -7)
		buzz(35)

func toast(a: String) -> void:
	U.toast(a)
	Sfx.play("unlock", -9)

func set_prompt(a: String) -> void:
	U.prompt(a)

func near_miss() -> void:
	nears += 1
	U.pop("CLOSE  +6")

func hit_flash() -> void:
	U.flash(Color(1, .2, .15, .45))
	buzz(80)

func shake(v: float) -> void:
	C.shake_v = minf(1.1, maxf(C.shake_v, v))

func buzz(ms: int) -> void:
	if Save.d.vibrate and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)

func on_origin_shift(mv: Vector3) -> void:
	P.position += mv
	D.on_shift(mv)

func _notification(w: int) -> void:
	match w:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if OS.has_feature("mobile"):
				if state == RUN:
					pause_game()
			Sfx.suspend(true)
			Save.save()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			Sfx.suspend(false)
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back()
		NOTIFICATION_WM_CLOSE_REQUEST:
			Save.save()
			get_tree().quit()

func _exit_tree() -> void:
	WorkerThreadPool.wait_for_task_completion(warm_task)
	W.clear_world()

func back() -> void:
	if U.close_panel():
		return
	if state == RUN:
		pause_game()
	elif state == PAUSE:
		resume_game()
	elif state == DEAD and dead_t > 50.:
		to_menu()
	elif state == MENU:
		Save.save()
		get_tree().quit()

func _qa(dt: float) -> void:
	qa_t += dt
	if qa.has("secs") and qa_t > float(qa.secs):
		qa_ms.sort()
		print("FRAME ms p50=%.2f p99=%.2f p99.9=%.2f max=%.2f" % [qa_ms[qa_ms.size() / 2], qa_ms[int(qa_ms.size() * .99)], qa_ms[int(qa_ms.size() * .999)], qa_ms[-1]])
		print("QA end s=%d deaths=%d events=%s seen=%s fps=%d nodes=%d orphan=%d mem=%dMB biomes=%s" % [P.s, qa_deaths.size(), D.log, D.seen.keys(), Engine.get_frames_per_second(), get_tree().get_node_count(), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), OS.get_static_memory_usage() / 1048576, biomes_seen])
		get_tree().quit()
