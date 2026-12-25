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
var V := SpeedLines.new()
var drama := 0. ## a breath of slow motion on a great leap, in seconds left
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
var who := 0 ## rider of this run
var best_was := 0. ## best distance when the run began
var banked := [0, 0.] ## ducks and metres of this run already in the profile
var ride_t := 0. ## seconds ridden in this run
var rescued := false ## the second chance has been used
var offered := false ## and is being offered right now: the world waits
var nth := 0 ## ducks seen by the raccoon
var stat := {crash = 0, rub = 0, pop = ""}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=")
		qa[p[0]] = p[1] if p.size() > 1 else "1"
	RenderingServer.global_shader_parameter_set("wind", 1.)
	Mats.warm(Perf.level)
	W.lib = Kit.library(Perf.level < 2)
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
	add_child(Lens.new())
	add_child(V)
	var ln := MeshInstance3D.new() # fine ink on scenery, top level only
	var lq := QuadMesh.new()
	lq.size = Vector2.ONE
	ln.mesh = lq
	var lm := ShaderMaterial.new()
	lm.shader = load("res://shaders/lines.gdshader")
	lm.render_priority = -11
	ln.material_override = lm
	ln.extra_cull_margin = 16000.
	ln.position.z = -1.
	ln.add_to_group("lens")
	C.add_child(ln)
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
		if v > 9.5 and not P.ride and E.ev == "":
			drama = .42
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
	if qa.has("char"):
		Save.d.char = int(qa.char)
	if qa.has("tube"):
		Save.d.tube = int(qa.tube)
	Ads.calm = func() -> bool: return st == MENU and U.sheet == null
	Ads.idle = func() -> bool: return st == MENU or st == DEAD
	Ads.boot()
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
			"privacy":
				U.privacy()
			"wipe":
				U.wipe_ask()
			"age":
				U.age_open()
			"up":
				Save.d.ducks = 640
				Save.d.up = {magnet = 2, boost = 5}
				U.upgrades()
	if qa.has("god"):
		P.god = true
	if qa.has("bot"):
		P.bot = true
		start.call_deferred() # after everything below has been set
	if qa.has("pw"):
		B.force = int(qa.pw)
	if qa.has("ducks"):
		Save.d.ducks = int(qa.ducks)
	if qa.has("up"):
		for k in Gear.UP:
			Save.d.up[k] = Gear.top(k)
	if qa.has("adnow"): # films: an ad is due after this run
		Save.d.runs = 9
		Ads.runs = 9
		Ads.born = -1e9
		Save.d.best = 2000.
	if qa.has("secs"):
		secs = float(qa.secs)
	if qa.has("shots") or qa.has("skip"):
		var q := QA.new()
		q.G = self
		add_child(q)

func new_world() -> void:
	Perf.calm()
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
	who = int(Save.d.char) % 5 # the newer riders share the five talents
	Gear.fit(P, who)
	P.chambers = P.full
	if Gear.lvl("shield") > 0:
		P.shield = true
	best_was = Save.d.best
	banked = [0, 0.]
	ride_t = 0.
	rescued = false
	offered = false
	nth = 0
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
	if st == PAUSE: # leaving early keeps what was collected
		_bank()
	st = MENU
	offered = false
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
		if Ads.busy():
			return # an ad is about to cover the game; its own close button counts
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
			M.react("hit", .9)
			V.flash = 1.
			V.at = C.unproject_position(P.position + Vector3(0, .5, 0)) / Vector2(get_viewport().get_visible_rect().size)
			chain = 0
			X.splash(7.)
			U.hurt()
			buzz(60)

func _land(v: float) -> void:
	if v > 2.5:
		X.splash(v)
		Sfx.play("splash", clampf(-16. + v * 1.4, -16., 1.), randf_range(.85, 1.1))
	C.shake = maxf(C.shake, clampf((v - 6.) * .07, 0., .7))
	if v > 5.:
		M.react("land", .28)
	if v > 9.:
		buzz(25)
	if P.air_t > .95 + (P.leap - Gear.HOP) * .125 and st == RUN and P.air_t < 2.2:
		add_score(int(P.air_t * 100.), "BIG AIR")
		Goals.add("air")

func _took(k: int, at: Vector3) -> void:
	FX.burst(self, at + Vector3(0, .4, 0), Color(1., .78, .25), 10 if k == 0 else 30, 3.5 if k == 0 else 6., .16, true, .45, -5.)
	if k == Powers.SPARK:
		E.B.charge(at)
		return
	if k >= Powers.FIRST:
		B.take(k, at)
		M.react("cheer", 1.)
		Goals.add("power")
		return
	chain += 1
	chain_t = 1.6
	if k > 0 or chain == 15:
		M.react("cheer", 1.)
	match k:
		0:
			_duck(1)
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
			_duck(10)
			Goals.add("golden")
			P.boost = minf(1., P.boost + .15)
			Sfx.play("golden", -2.)
			add_score(200, "GOLDEN DUCK")
	U.bump_ducks()

func _duck(k: int) -> void:
	if who == Gear.RACCOON:
		nth += k
		k += nth / 5
		nth %= 5
	ducks += k
	Goals.add("ducks", k)

## what the run has brought so far goes into the profile; safe to call more than once
func _bank() -> void:
	Save.d.best = maxf(Save.d.best, dist)
	Save.d.ducks += ducks - banked[0]
	Save.d.earned += ducks - banked[0]
	Save.d.total += dist - banked[1]
	if banked[1] == 0.:
		Save.d.runs += 1
	banked = [ducks, maxf(dist, .001)]
	Save.save()

## the nearest stretch ahead with nothing in the way
func _landing() -> Vector2:
	for i in 60:
		var s := P.s + 3. + i * 2.
		var q := W.sec_at(s)
		if not q.ready or q.root == null or s < q.s0 or s > q.s1 or q.shape in ["pipe", "half", "ridge"] or q.kind == "drop" or (s > q.g0 - 16. and s < q.g1 + 4.):
			continue
		var hw := q.hw(s) - 1.4
		for j in 13:
			var x := clampf(P.x, -hw, hw) + ceili(j / 2.) * 1.2 * (1. if j % 2 else -1.)
			if absf(x) <= hw and Guard.open(W, s - 3., s + 16., x - .8, x + .8, .3):
				return Vector2(s, x)
	return Guard.NO

func can_pay() -> bool:
	return Save.d.ducks >= Gear.rescue(dist)

func can_rescue(free := false) -> bool:
	return not rescued and dist > 60. and (free or can_pay() or Ads.can_reward()) and not is_nan(_landing().x)

## pay and go on: a boss fight continues where it was, every other danger is gone
func rescue(free := false) -> bool:
	if st != DEAD or not can_rescue(free) or not (free or can_pay()):
		return false
	var at := _landing()
	if not free:
		Save.d.ducks -= Gear.rescue(dist)
	Save.save()
	rescued = true
	offered = false
	if E.ev != "boss":
		E.calm()
	P.revive(at.x, at.y)
	P.run = true
	st = RUN
	since = 0.
	C.reset()
	X.reset()
	X.splash(9.)
	I.active(true)
	U.hud_open(true)
	U.pop("SECOND CHANCE")
	Sfx.play("start", -4.)
	if free: # hands are not on the screen yet after an ad
		_hold.call_deferred()
	return true

func _hold() -> void:
	for i in 3: # let the camera settle first
		await get_tree().process_frame
	if st == RUN:
		st = PAUSE
		I.active(false)
		pause(false)

func _pop(why: String) -> void:
	stat.pop = why
	st = DEAD
	dead_t = 0.
	I.active(false)
	X.splash(9.)
	M.ring.visible = why != "pop"
	M.react("fall", 9.)
	Sfx.play("pop" if why == "pop" else "splash", 0.)
	C.shake = 1.
	buzz(120)
	var best := dist > best_was
	_bank()
	if qa.has("bot"):
		print("DEAD %s dist=%d score=%d ducks=%d sec=%s" % [why, dist, score, ducks, W.sec_at(P.s).kind])
	get_tree().create_timer(1.1).timeout.connect(func() -> void:
		if st != DEAD:
			return
		if can_rescue():
			offered = true
			U.rescue_open(why, best)
			if qa.has("rescue"):
				get_tree().create_timer(float(qa.rescue)).timeout.connect(func() -> void: rescue())
		else:
			U.finish(why, best))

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
	drama = maxf(drama - real, 0.)
	dt *= lerpf(1., .45, smoothstep(0., .18, drama)) if st == RUN else 1.
	dt *= B.rate ## slow time: everything but the clock of the power-up and the screen
	W.tick(dt, P.s)
	if P.bot and st == RUN:
		Bot.drive(P, W)
	var n := 2 if dt > .02 else 1
	for i in n:
		P.tick(dt / n)
	W.update(P.s, qa.has("bot") and not qa.has("perf"))
	if qa.has("pop") and st == RUN and dist > float(qa.pop): # test runs: burst the tube here
		qa.erase("pop")
		P.god = false
		P.shield = false
		P.chambers = 1
		P.safe = 0.
		P.strike()
	if st == RUN:
		ride_t += real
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
	if not offered:
		E.tick(dt)
	C.update(dt, st == MENU)
	Lens.at.rush = lerpf(Lens.at.rush, 0. if st == MENU or not P.alive else clampf((P.vs - 13.) / 16., 0., .8) + (.45 if P.boosting else 0.), 1. - exp(-dt * 4.))
	V.show_at((.95 if P.boosting else clampf((P.vs - 24.) / 14., 0., .5)) if st == RUN and P.alive else 0., real)
	X.petals(st == MENU or P.alive, zone, W.sec_at(P.s).dark)
	var q := W.sec_at(P.s)
	if st != PAUSE: # no duck in front of the rider behind the menu
		for l in q.loot:
			if l[4]:
				l[4].visible = st != MENU or absf(l[0] - P.s) > 9.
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
