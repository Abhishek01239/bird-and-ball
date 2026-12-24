extends Node3D
## Flow, scoring and wiring between systems.
enum { MENU, RUN, PAUSE, DEAD }
var st := MENU
var W := WorldGen.new()
var P := PlayerTube.new()
var M := RiderModel.new()
var A := SkyLight.new()
var C := FollowCam.new()
var I := TouchInput.new()
var X := WaterFX.new()
var E := Wild.new()
var B := Powers.new() ## power-ups
var U: GameUI
var qa := {}
var pre := -1 ## the task that prepares the creatures
var score := 0.
var ducks := 0
var chain := 0
var chain_t := 0.
var dist := 0.
var since := 0. ## metres since the last crash
var dead_t := 0.
var slow := 0.
var zone := 0
var zone_k := 1.
var zone_from := 0
var secs := -1.
var log_t := 0.
var stat := {crash = 0, rub = 0, pop = ""}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=")
		qa[p[0]] = p[1] if p.size() > 1 else "1"
	RenderingServer.global_shader_parameter_set("wind", 1.)
	Mats.warm(Perf.level)
	W.lib = Kit.library(Perf.level == 0)
	add_child(W)
	add_child(A)
	add_child(P)
	P.add_child(M)
	P.model = M
	add_child(C)
	add_child(X)
	add_child(I)
	P.W = W
	C.P = P
	C.W = W
	I.P = P
	X.setup(P, W)
	add_child(E)
	E.setup(self)
	add_child(B)
	B.setup(self)
	Goals.done = goal_done
	Goals.roll()
	Sfx.wild = E
	Perf.apply(W, A)
	A.warm()
	U = GameUI.new()
	U.G = self
	add_child(U)
	I.jump.connect(func() -> void:
		if E.prompt != "":
			E.interact()
		else:
			P.jump())
	I.slide.connect(P.dive)
	P.hit.connect(_hit)
	P.landed.connect(_land)
	P.shielded.connect(func() -> void:
		B.spent()
		C.shake = maxf(C.shake, .6)
		buzz(40))
	P.slid.connect(func() -> void:
		Sfx.play("slide", -7., randf_range(.92, 1.1))
		X.splash(2.5))
	P.launched.connect(func(v: float) -> void:
		Sfx.play("whoosh", -14. + minf(v, 9.), randf_range(.9, 1.15)))
	P.took.connect(_took)
	P.smashed.connect(func(b: WorldGen.Box) -> void:
		X.shatter(b)
		Sfx.play("glass", 0.)
		C.shake = .8
		add_score(250, "SMASH!"))
	P.knocked.connect(func(b: WorldGen.Box) -> void:
		X.toss_prop(b)
		Sfx.play("knock", -4., randf_range(.8, 1.2))
		add_score(25))
	P.popped.connect(_pop)
	W.crashed.connect(func(b: WorldGen.Box) -> void:
		if b.node and absf(b.s0 - P.s) < 60.:
			Sfx.play("crash", -4.)
			C.shake = maxf(C.shake, .7)
			FX.burst(X, b.node.global_position + Vector3(0, .4, 0), Color(.85, .9, .95, .7), 50, 7., .5, false, 1.1, -9.))
	if qa.has("force"):
		W.planner.force = qa.force
	if qa.has("zone"):
		W.planner.force_zone = int(qa.zone)
	elif not qa.has("qa"):
		W.planner.force_zone = clampi(int(Save.d.world), 0, Planner.ZONES.size() - 1)
	if qa.has("ev"):
		W.planner.force_ev = qa.ev
	pre = WorkerThreadPool.add_task(Creature.prebuild)
	seed(int(qa.get("seed", str(randi()))))
	new_world()
	M.build(int(qa.get("char", str(Save.d.char))), int(qa.get("tube", str(Save.d.tube))))
	U.menu_open()
	if qa.has("ui"):
		match qa.ui:
			"goals":
				U.goals()
			"goals2":
				Save.d.streak = 2
				Goals.gift()
				Goals.add(Save.d.goals.list[0].k, 1000.)
				U.goals()
			"rider":
				U.locker(0)
				U.pick_c = int(qa.get("char", "0"))
				U._locker(0)
			"tube":
				U.locker(1)
			"settings":
				U.settings()
	if qa.has("god"):
		P.god = true
	if qa.has("bot"):
		P.bot = true
		start.call_deferred()
	if qa.has("pw"):
		B.force = int(qa.pw)
	if qa.has("secs"):
		secs = float(qa.secs)
	if qa.has("shots") or qa.has("skip"):
		var q := QA.new()
		q.G = self
		add_child(q)

func new_world() -> void:
	W.setup(int(qa.get("seed", str(randi() % 1000000))))
	if qa.has("at"):
		while W.T.end() < float(qa.at) + 300.:
			W.planner.next()
			while W.secs.size() > 3 and W.secs[0].s1 < float(qa.at) - 60.:
				W.secs.pop_front()
			W.T.trim(minf(float(qa.at) - 90., W.T.end() - 60.))
		P.start_s = float(qa.at)
	W.update(P.start_s, true)
	zone = zone_at(P.start_s)
	zone_from = zone
	zone_k = 1.
	P.reset(W)
	P.run = false
	C.reset()
	X.reset()
	E.reset()
	B.reset()

func zone_at(s: float) -> int:
	var z := 0
	for m in W.planner.marks:
		if s >= m[0]:
			z = m[1]
	return z

func start() -> void:
	if st == DEAD or P.s > P.start_s + 40.:
		new_world()
	st = RUN
	P.run = true
	P.vs = 11.
	score = 0.
	ducks = 0
	dist = 0.
	since = 0.
	chain = 0
	Goals.roll()
	dead_t = 0.
	stat = {crash = 0, rub = 0, pop = ""}
	I.active(true)
	U.hud_open()
	U.banner(Planner.ZONES[zone], Planner.SUB[zone])
	Sfx.play("start", -4.)

func _exit_tree() -> void:
	if pre >= 0:
		WorkerThreadPool.wait_for_task_completion(pre)
		pre = -1

func to_menu() -> void:
	st = MENU
	Save.save()
	get_tree().paused = false
	new_world()
	I.active(false)
	U.menu_open()

func pause(on: bool) -> void:
	if on and st == RUN:
		st = PAUSE
		I.active(false)
		Sfx.quiet()
		Save.save()
		U.pause_open()
	elif not on and st == PAUSE:
		U.countdown(func() -> void:
			st = RUN
			I.active(true))

func _notification(n: int) -> void:
	if n == NOTIFICATION_WM_GO_BACK_REQUEST:
		match st:
			RUN:
				pause(true)
			PAUSE:
				pause(false)
			DEAD:
				to_menu()
			MENU:
				if not U.back():
					get_tree().quit()
	elif n == NOTIFICATION_APPLICATION_PAUSED or n == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if st == RUN and OS.has_feature("mobile"):
			pause(true)
			Save.save()

func buzz(ms: int) -> void:
	if Save.d.haptic and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)

func goal_done(g: Dictionary) -> void:
	U.banner("Goal reached", Goals.text(g))
	Sfx.play("goal", -2.)

func add_score(n: int, why := "") -> void:
	n *= B.mult()
	score += n
	if why != "":
		U.pop(why + "  +%d" % n)

func _hit(k: String) -> void:
	match k:
		"rub":
			stat.rub += 1
			Sfx.play("bump", -10., randf_range(1.1, 1.4))
			C.shake = maxf(C.shake, .3)
		"grit":
			Sfx.play("knock", -14., 1.6)
			C.shake = maxf(C.shake, .35)
		"crash":
			stat.crash += 1
			since = 0.
			stat.last = "%s s=%d" % [W.sec_at(P.s).kind, P.s]
			if qa.has("bot"):
				print("CRASH ", stat.last, " by ", P.why, " x=%.1f sec+%d opt=%s" % [P.x, P.s - W.sec_at(P.s).s0, W.sec_at(P.s).opt])
			Sfx.play("bump", 2., .8)
			Sfx.play("splash", -3., .8)
			C.shake = 1.
			chain = 0
			X.splash(7.)
			U.hurt()
			buzz(60)

func _land(v: float) -> void:
	if v > 2.5:
		X.splash(v)
		Sfx.play("splash", clampf(-16. + v * 1.4, -16., 1.), randf_range(.85, 1.1))
	C.shake = maxf(C.shake, clampf((v - 6.) * .07, 0., .7))
	if v > 9.:
		buzz(25)
	if P.air_t > .95 and st == RUN and P.air_t < 2.2:
		add_score(int(P.air_t * 100.), "BIG AIR")
		Goals.add("air")

func _took(k: int, at: Vector3) -> void:
	FX.burst(self, at + Vector3(0, .4, 0), Color(1., .78, .25), 10 if k == 0 else 30, 3.5 if k == 0 else 6., .16, true, .45, -5.)
	if k == Powers.SPARK:
		E.B.charge(at)
		return
	if k >= Powers.FIRST:
		B.take(k, at)
		Goals.add("power")
		return
	chain += 1
	chain_t = 1.6
	match k:
		0:
			ducks += 1
			Goals.add("ducks")
			P.boost = minf(1., P.boost + .022)
			var v := (10 + mini(chain, 20)) * B.mult()
			score += v
			U.gain(at, "+%d" % v)
			Sfx.play("duck", -7., .9 + mini(chain, 14) * .045)
		1:
			P.boost = 1.
			Sfx.play("boost", -3.)
			U.pop("BOOST FULL")
		2:
			ducks += 10
			Goals.add("ducks", 10)
			Goals.add("golden")
			P.boost = minf(1., P.boost + .15)
			Sfx.play("golden", -2.)
			add_score(200, "GOLDEN DUCK")
	U.bump_ducks()

func _pop(why: String) -> void:
	stat.pop = why
	st = DEAD
	dead_t = 0.
	I.active(false)
	X.splash(9.)
	M.ring.visible = why != "pop"
	Sfx.play("pop" if why == "pop" else "splash", 0.)
	C.shake = 1.
	buzz(120)
	var best: bool = dist > float(Save.d.best)
	Save.d.best = maxf(Save.d.best, dist)
	Save.d.ducks += ducks
	Save.d.earned += ducks
	Save.d.runs += 1
	Save.d.total += dist
	Save.save()
	if qa.has("bot"):
		print("DEAD %s dist=%d score=%d ducks=%d sec=%s" % [why, dist, score, ducks, W.sec_at(P.s).kind])
	get_tree().create_timer(1.1).timeout.connect(func() -> void:
		if st == DEAD:
			U.over_open(why, best))

var cost := PackedInt32Array()

func _process(dt: float) -> void:
	if qa.has("perf"):
		var t0 := Time.get_ticks_usec()
		_frame(dt)
		var c := Time.get_ticks_usec() - t0
		cost.append(c)
		if c > 9000:
			print("SLOW %.1f ms s=%d ev=%s:%d sec=%s" % [c / 1000., P.s, E.ev, E.ph, W.sec_at(P.s).kind])
	else:
		_frame(dt)

func _frame(dt: float) -> void:
	dt = minf(dt, .05)
	if secs > 0.:
		secs -= dt
		if secs <= 0.:
			print("END s=%d dist=%d score=%d ducks=%d crash=%d rub=%d pop=%s wild=%s" % [P.s, dist, score, ducks, stat.crash, stat.rub, stat.pop, E.stat])
			if not cost.is_empty():
				cost.sort()
				print("PERF frames=%d median=%.2f p99=%.2f p99.9=%.2f max=%.2f ms" % [cost.size(), cost[cost.size() / 2] / 1000., cost[int(cost.size() * .99)] / 1000., cost[int(cost.size() * .999)] / 1000., cost[-1] / 1000.])
			get_tree().quit()
	if st == PAUSE:
		return
	if st != DEAD:
		M.ring.visible = true
	B.tick(dt)
	var real := dt
	dt *= B.rate ## slow time: everything but the clock of the power-up and the screen
	W.tick(dt, P.s)
	if P.bot and st == RUN:
		Bot.drive(P, W)
	var n := 2 if dt > .02 else 1
	for i in n:
		P.tick(dt / n)
	W.update(P.s, qa.has("bot") and not qa.has("perf"))
	if st == RUN:
		var was := dist
		dist = P.s - P.start_s
		if dist > was:
			since += dist - was
			Goals.add("dist", dist - was)
		Goals.add("far", dist)
		Goals.add("clean", since)
		score += P.vs * dt * 1.5 * B.mult()
		chain_t -= dt
		if chain_t < 0.:
			chain = 0
	elif st == DEAD:
		dead_t += dt
		P.h -= dt * .5
	var z := zone_at(P.s + 4.)
	if z != zone:
		zone_from = zone
		zone = z
		zone_k = 0.
		if st == RUN:
			U.banner(Planner.ZONES[z], Planner.SUB[z])
	zone_k = minf(1., zone_k + dt * .8)
	E.tick(dt)
	C.update(dt, st == MENU)
	var q := W.sec_at(P.s)
	Sfx.boss = move_toward(Sfx.boss, 1. if E.ev != "" else 0., dt)
	A.murk = E.D.murk
	A.update(zone_from, zone, smoothstep(0., 1., zone_k), q.dark, C.position, dt)
	X.update(dt)
	U.tick(real)
	Sfx.flow(P, q, st, dt)
	if qa.has("log"):
		log_t -= dt
		if log_t <= 0.:
			log_t = 1.
			print("t s=%d x=%.1f h=%.1f v=%.1f %s air=%s ch=%d" % [P.s, P.x, P.h - W.T.y(P.s), P.vs, q.kind, P.air, P.chambers] + (" %s:%d" % [E.ev, E.ph] if E.ev != "" else ""))
