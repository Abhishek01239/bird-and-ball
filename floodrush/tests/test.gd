extends Node
## Headless checks. godot --headless --path . res://tests/test.tscn -- --qa --part=route --seed=1 [--len=5000] | --part=flow
var bad := 0
var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL ", what)

func _ready() -> void:
	var a := {}
	for q in OS.get_cmdline_user_args():
		var p := q.trim_prefix("--").split("=")
		a[p[0]] = p[1] if p.size() > 1 else "1"
	if a.get("part", "route") == "route":
		route(int(a.get("seed", "1")), float(a.get("len", "5000")))
	else:
		await flow()
	print("%s: %d checks, %d failed" % [a.get("part", "route"), n, bad])
	get_tree().quit(1 if bad else 0)

## Sweeps the set of reachable lateral positions through every static obstacle, without hopping or ducking.
func route(sd: int, L: float) -> void:
	Mats.warm(0)
	var W := WorldGen.new()
	W.lod = 0
	W.lib = Kit.library(true)
	add_child(W)
	W.setup(sd)
	const N := 121
	var live := PackedByteArray()
	live.resize(N)
	live.fill(1)
	var s := 14.
	var kinds := {}
	var tight := 1e9
	var tk := ""
	var at := 0
	var pend := 0.
	while s < L:
		if s >= pend:
			W.update(s, true)
			pend = s + 20.
		var q := W.sec_at(s)
		kinds[q.kind] = kinds.get(q.kind, 0) + 1
		var hw := q.hw(s) - .5
		var nx := PackedByteArray()
		nx.resize(N)
		var cnt := 0
		for i in N:
			var x := (i - 60) * .2
			if absf(x) > hw or not (live[i] or (i > 0 and live[i - 1]) or (i < N - 1 and live[i + 1])):
				continue
			var hit := false
			for sec in [q, W.sec_at(s + 3.)]:
				for b: WorldGen.Box in sec.boxes:
					if b.kind == WorldGen.SOLID and b.amp == 0. and b.fall == 0. and b.hf > .5 and s > b.s0 - .62 and s < b.s1 + .4 and x > b.x0 - .62 and x < b.x1 + .62 and b.bot < 1.28:
						hit = true
						break
				if hit:
					break
			if not hit:
				nx[i] = 1
				cnt += 1
		if cnt == 0:
			ok(false, "seed %d blocked at s=%.1f %s sec+%.1f" % [sd, s, q.kind, s - q.s0])
			for b: WorldGen.Box in q.boxes:
				if b.kind == WorldGen.SOLID and absf(b.s0 - s) < 14.:
					print("   box s+%.1f..%.1f x %.1f..%.1f h %.1f" % [b.s0 - q.s0, b.s1 - q.s0, b.x0, b.x1, b.hf])
			print("   tpl ", q.opt, " hw ", hw)
			nx.fill(1)
		elif cnt * .2 < tight:
			tight = cnt * .2
			tk = q.kind
			at = int(s)
		live = nx
		s += .5
	# joints: the water line must be continuous between sections
	ok(true, "")
	for i in W.secs.size() - 1:
		ok(W.secs[i].s1 == W.secs[i + 1].s0, "section joint %d" % i)
	print("seed %d: %d m, narrowest reachable width %.1f m in %s at %d, kinds %s" % [sd, int(L), tight, tk, at, kinds.keys()])

func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func touch(p: Vector2, on: bool, id := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = get_viewport().get_final_transform() * p
	e.pressed = on
	Input.parse_input_event(e)

func drag(a: Vector2, b: Vector2, k := 6) -> void:
	for i in k:
		var e := InputEventScreenDrag.new()
		e.position = get_viewport().get_final_transform() * a.lerp(b, (i + 1.) / k)
		e.relative = get_viewport().get_final_transform().basis_xform((b - a) / k)
		Input.parse_input_event(e)
		await get_tree().process_frame

func flow() -> void:
	var before := Save.d.duplicate(true)
	Save.d.ducks = 160
	Save.d.best = 0.
	Save.d.chars = [0]
	Save.d.tubes = [0]
	Save.d.seen = true
	var G: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(G)
	await wait(.3)
	ok(G.st == G.MENU and G.U.menu != null, "opens on the menu")
	G.U.locker(0)
	ok(G.U.buy(0, 1) and Save.d.ducks == 10 and 1 in Save.d.chars, "buy rider")
	ok(not G.U.buy(0, 2) and Save.d.ducks == 10, "cannot overspend")
	ok(not G.U.buy(0, 1), "cannot buy twice")
	ok(G.U.back(), "back closes the sheet")
	for k in RiderModel.CHARS.size():
		for t in RiderModel.TUBES.size():
			G.M.build(k, t)
	G.U.settings()
	for q in 3:
		Perf.level = q
		Perf.apply(G.W, G.A)
	G.U.menu_open()
	G.start()
	await wait(.5)
	ok(G.st == G.RUN and G.P.vs > 5., "run starts")
	var v := get_viewport().get_visible_rect().size
	var c := Vector2(v.x * .5, v.y * .7)
	var x0: float = G.P.tx
	touch(c, true)
	await get_tree().process_frame
	await drag(c, c + Vector2(v.x * .15, 0))
	ok(G.P.tx > x0 + .8, "drag right steers right (%.2f -> %.2f)" % [x0, G.P.tx])
	touch(c, false)
	await wait(.1)
	G.P.air = false
	touch(c, true)
	await get_tree().process_frame
	await drag(c, c - Vector2(0, v.y * .12), 3)
	await get_tree().process_frame
	ok(G.P.air or G.P.hop_t > 0., "flick up hops")
	touch(c, false)
	await wait(1.2)
	touch(c, true)
	await get_tree().process_frame
	await drag(c, c + Vector2(0, v.y * .12), 3)
	ok(G.P.duck > 0., "flick down ducks")
	touch(c, false)
	await wait(.1)
	G.P.boost = 1.
	touch(c, true)
	await wait(.5)
	ok(G.P.boosting, "hold boosts")
	touch(c, false)
	await wait(.1)
	ok(not G.P.boosting, "release stops boost")
	# round gauge as boost button, while another finger is steering
	Save.d.buttons = true
	G.U.hud_open()
	await wait(.2)
	var gp: Vector2 = G.U.L.gauge.get_global_rect().get_center()
	G.P.boost = 1.
	G.P.hop_t = 0.
	touch(c, true, 0)
	await get_tree().process_frame
	await drag(c, c + Vector2(-v.x * .1, 0))
	touch(gp, true, 1)
	await wait(.15)
	ok(G.I.btn_boost and G.P.boosting, "gauge boosts with a second finger")
	touch(gp, false, 1)
	await wait(.1)
	ok(not G.I.btn_boost, "gauge releases")
	touch(c, false, 0)
	await wait(.1)
	var bp: Vector2 = G.U.L["steer1"].get_global_rect().get_center()
	touch(bp, true, 0)
	await wait(.15)
	ok(G.I.btn_dir == 1. and G.I.id == -1, "steering button works and is not read as a gesture")
	touch(gp, true, 1)
	await wait(.1)
	touch(bp, false, 0)
	await wait(.1)
	touch(bp, true, 2)
	await wait(.1)
	ok(G.I.btn_dir == 1. and G.I.btn_boost, "steer with one thumb while the other holds boost")
	touch(gp, false, 1)
	touch(bp, false, 2)
	await wait(.1)
	ok(G.I.btn_dir == 0., "steering button releases")
	G.pause(true)
	var s0: float = G.P.s
	await wait(.3)
	ok(G.st == G.PAUSE and G.P.s == s0, "pause freezes the run")
	G.pause(false)
	await wait(2.6)
	ok(G.st == G.RUN and G.P.s > s0, "resumes after countdown")
	G.P.chambers = 1
	G.P.safe = 0.
	var b := WorldGen.Box.new()
	b.s0 = G.P.s
	b.s1 = b.s0 + 1.
	G.P._crash(b)
	await wait(1.4)
	ok(G.st == G.DEAD and G.U.sheet != null, "popping ends the run")
	ok(Save.d.best > 0. and Save.d.best == G.dist, "best distance stored")
	G.start()
	await wait(.4)
	ok(G.st == G.RUN and G.P.alive and G.P.chambers == 3 and G.dist < 40., "restart resets")
	G.to_menu()
	await wait(.2)
	ok(G.st == G.MENU, "back to menu")
	Save.d = before
	G.queue_free()
	await wait(.1)
