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
	elif a.part == "place":
		place(int(a.get("seed", "1")), float(a.get("len", "9000")), a.has("raw"), int(a.get("zone", "-1")))
	elif a.part == "view":
		await view(String(a.get("only", "")), int(a.get("seed", "3")))
	elif a.part == "storm":
		await storm(int(a.get("seed", "1")))
	elif a.part == "wild":
		await wild()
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
					if b.kind == WorldGen.SOLID and b.amp == 0. and b.fall == 0. and b.hf > .95 and s > b.s0 - .62 and s < b.s1 + .4 and x > b.x0 - .62 and x < b.x1 + .62 and b.bot < 1.28:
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

## Every generated object: nothing overlaps, ducks are clear of solids and inside the route, scenery stays out of it, rows leave a way through.
func place(sd: int, L: float, raw: bool, zone: int) -> void:
	Mats.warm(0)
	var W := WorldGen.new()
	W.lod = 1
	W.lib = Kit.library(true)
	W.watch = true
	W.raw = raw
	W.planner.force_zone = zone
	add_child(W)
	W.setup(sd)
	var s := 14.
	var seen := {}
	var tally := {}
	var boxes := 0
	var loot := 0
	while s < L:
		W.update(s, true)
		for q in W.secs:
			if seen.has(q.s0) or not q.has_meta("audit"):
				continue
			seen[q.s0] = 1
			boxes += q.boxes.size()
			loot += q.loot.size()
			for e: String in q.get_meta("audit"):
				var k := " ".join(e.split(" ").slice(0, 3))
				tally[k] = tally.get(k, []) + ["%d: %s %s" % [q.s0, e, q.opt.get("tpl", "")]]
			n += 1
		s += 40.
	var ks := tally.keys()
	ks.sort_custom(func(x: String, y: String) -> bool: return tally[x].size() > tally[y].size())
	for k in ks:
		bad += tally[k].size()
		print("FAIL %4d x %s   e.g. %s" % [tally[k].size(), k, tally[k][0]])
	print("placement seed %d: %d sections, %d obstacles, %d ducks, %d faults" % [sd, seen.size(), boxes, loot, bad])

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

## The camera, frame by frame: never in the ground or a wall, never jumping, rider in sight, creatures off the route.
func view(only: String, sd: int) -> void:
	var before := Save.d.duplicate(true)
	Save.d.seen = true
	var G: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(G)
	await wait(.2)
	for e in only.split(","):
		var q := e.split(":") # zone:kind:species
		G.W.planner.force_ev = "%s:%s" % [q[1], q[2]] if q.size() > 2 else ""
		G.W.planner.force_zone = int(q[0])
		seed(sd)
		G.new_world()
		G.start()
		G.P.god = true
		G.P.bot = true
		var f := 0
		var hid := 0
		var clip := 0
		var low := 0
		var jump := 0.
		var jat := 0.
		var cov := {}
		var worst := {}
		var o0 := Vector3.INF
		var s0 := 0.
		var hids := {}
		var hidat := []
		var run_ := 0
		var longest := 0
		while f < 60 * 34:
			await get_tree().process_frame
			f += 1
			if f < 130 or not G.P.alive:
				continue
			var C: FollowCam = G.C
			var P: PlayerTube = G.P
			var o: Vector3 = C.position - P.position
			var step := (o - o0).length() if o0 != Vector3.INF and absf(P.s - s0) < 1.5 else 0.
			var ol := o0
			o0 = o
			s0 = P.s
			if C.behind > 0.: # the swing round to the storm front is a move of its own
				ok(step < .7, "%s: the look back is a smooth swing (%.2f m)" % [e, step]) if step >= .7 else null
				continue
			if step > jump and P.safe <= 0.:
				jump = step
				jat = P.s
				if jump > .45:
					print("   step %.2f at %.0f d %s air %s ride %s h %.1f vy %.1f" % [step, P.s, o - ol, P.air, P.ride, P.h - G.W.T.y(P.s), P.vy])
			var ct: Vector2 = G.E.track(C.position)
			var cy: float = C.position.y + G.W.T.oy
			var L := []
			for sec in G.W.secs:
				for b in sec.boxes:
					if b.live and b.kind == WorldGen.SOLID and b.fall <= 0. and maxf(b.hf, b.hb) > 1.2 and b.s1 > ct.x - 1. and b.s0 < P.s:
						L.append(b)
						if ct.x > b.s0 and ct.x < b.s1 and ct.y > b.x0 and ct.y < b.x1 and cy < G.W.T.y(b.s0) + b.hf and cy > G.W.T.y(b.s0) + b.bot:
							clip += 1
			if not P.ride and C._hidden(L, ct.x, ct.y, cy):
				hid += 1
				run_ += 1
				longest = maxi(longest, run_)
				var k: String = G.W.sec_at(P.s).kind
				hids[k] = hids.get(k, 0) + 1
				if hidat.is_empty() or P.s > hidat[-1] + 6.:
					hidat.append(roundf(P.s))
			else:
				run_ = 0
			if cy < G.W.T.y(ct.x) + .6 and G.W.sec_at(ct.x).g0 == INF:
				low += 1
			if G.E.c and f % 6 == 0:
				var k: String = "%s/%d%s" % [G.E.ev, G.E.ph, " ride" if P.ride else ""]
				var v: float = G.E.covered(true)
				cov[k] = cov.get(k, []) + [v]
				if v > .35:
					var kk := k + " %.1f" % snappedf(G.E.pt, .5)
					worst[kk] = worst.get(kk, 0) + 1
		var z := "%s: " % e
		ok(hid < f * .02 and longest <= 15, z + "longest %d, " % longest + "rider hidden by a wall %d of %d frames %s at %s" % [hid, f, hids, hidat])
		ok(clip == 0, z + "camera inside a wall %d frames" % clip)
		ok(low == 0, z + "camera at ground level %d frames" % low)
		ok(jump < .45, z + "camera moves smoothly (%.2f m in one frame at %d)" % [jump, int(jat)])
		var rep := ""
		for k in cov:
			var a: Array = cov[k]
			if a.size() < 5: # under half a second: the leap itself
				continue
			var sum := 0.
			var bad_ := 0
			for v in a:
				sum += v
				bad_ += 1 if v > .35 else 0
			rep += " %s avg %.2f >35%%: %.0f%%" % [k, sum / a.size(), 100. * bad_ / a.size()]
			ok(sum / a.size() < .22 and bad_ < a.size() * (.25 if k == "strike/1" else .15), # the strike itself lands on the marked spot; everything else has to stay clear
				 z + "%s keeps the route visible (avg %.2f, blocked %.0f%% of the time)" % [k, sum / a.size(), 100. * bad_ / a.size()])
		print("view %s hidden %d clip %d low %d jump %.2f |%s %s" % [e, hid, clip, low, jump, rep, worst])
		G.to_menu()
		await wait(.1)
	Save.d = before
	G.queue_free()
	await wait(.1)

## Every encounter from start to finish: the marked spots hurt, moving out of them does not, rides start on a tap and end safely.
func wild() -> void:
	var before := Save.d.duplicate(true)
	Save.d.seen = true
	var G: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(G)
	await wait(.2)
	for q in [["dragon", "fire", 8, 1], ["dragon", "ice", 4, 1], ["dragon", "storm", 0, 1], ["dragon", "elder", 2, 1], ["dragon", "aurora", 7, 1], ["whale", "", 6, 1], ["jelly", "", 7, 1], ["strike", "sand_worm", 5, 0], ["strike", "ember_worm", 8, 0], ["strike", "sea_serpent", 6, 0], ["stalker", "forest_stalker", 2, 0], ["stalker", "frost_stalker", 4, 0], ["colossus", "moss_colossus", 2, 0], ["colossus", "frost_colossus", 4, 0], ["colossus", "dune_colossus", 5, 0], ["colossus", "void_colossus", 7, 0], ["meteors", "", 8, 0]]:
		var nm := "%s %s" % [q[0], q[1]]
		G.W.planner.force_ev = "%s:%s" % [q[0], q[1]]
		G.W.planner.force_zone = q[2]
		G.new_world()
		G.start()
		G.P.god = true
		G.P.bot = true
		var g := 0.
		while G.E.ev == "" and g < 25.:
			await get_tree().process_frame
			g += 1 / 60.
		ok(G.E.ev == q[0], nm + " starts")
		var rides0: int = G.E.stat.rides
		var rode := false
		var low := 0.
		g = 0.
		while G.E.ev == q[0] and g < 45.:
			await get_tree().process_frame
			g += 1 / 60.
			if G.P.ride:
				rode = true
				low = minf(low, G.P.h - G.W.T.y(G.P.s))
		ok(G.E.ev != q[0] and g < 44., nm + " ends (%.0f s)" % g)
		ok(G.W.haz.is_empty() and G.E.marks.is_empty() and G.E.prompt == "", nm + " leaves nothing behind")
		ok(G.E.stat.hits <= 1, nm + " can be dodged (%d hits)" % G.E.stat.hits)
		if q[3]:
			ok(rode and G.E.stat.rides == rides0 + 1, nm + " can be ridden")
			ok(low > -1.5, nm + " ride stays above the water")
			await wait(4.)
			ok(not G.P.ride and G.P.alive and not G.P.air_t > 4., nm + " sets the rider down")
		G.to_menu()
		await wait(.1)
	# standing still in a marked lane costs a chamber
	G.W.planner.force_ev = "dragon:fire"
	G.W.planner.force_zone = 8
	G.new_world()
	G.start()
	G.P.god = false
	G.P.bot = false
	G.P.safe = 0.
	G.E.begin("meteors", "")
	G.W.haz.append({s = G.P.s + 6., x = G.P.x, hw = 9., hl = 2., top = 9., armed = true})
	await wait(.95)
	ok(G.P.chambers == 2, "a strike costs one chamber (%d left)" % G.P.chambers)
	Save.d = before
	G.queue_free()
	await wait(.1)

func _world(G: Node3D, z: int, sd: int, bot := true) -> void:
	G.W.planner.force_ev = ""
	G.W.planner.force_zone = z
	seed(sd)
	G.new_world()
	G.start()
	G.P.god = true
	G.P.bot = bot
	G.E.D.used.clear()

## The three disasters played through, their rules checked, and the dangers native to the other worlds.
func storm(sd: int) -> void:
	var before := Save.d.duplicate(true)
	Save.d.seen = true
	var G: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(G)
	await wait(.2)
	var D: Disaster = G.E.D
	var P: PlayerTube = G.P
	for e in [["avalanche", 9, ["snowball", "heap", "icespear"]], ["train", 10, ["ahead", "beside", "cross"]], ["sandstorm", 11, ["sandroll", "debris", "sandheap"]]]:
		_world(G, e[1], sd)
		var g := 0.
		while G.E.ev != e[0] and g < 32.:
			await get_tree().process_frame
			g += 1 / 60.
		ok(G.E.ev == e[0], e[0] + " starts")
		var crash0: int = G.stat.crash
		var cov := 0.
		var cn := 0
		var cmax := 0.
		var off := 0.
		var tilt := 0.
		var sunk := 0.
		var wind := 0.
		var lev := 0.
		var gap0 := 99.
		var gone := 0.
		var kids := 0
		g = 0.
		while G.E.ev == e[0] and g < 60.:
			await get_tree().process_frame
			g += 1 / 60.
			lev = maxf(lev, D.level)
			gap0 = minf(gap0, D.gap)
			wind = maxf(wind, absf(P.wind))
			if Engine.get_process_frames() % 10 == 0 and G.C.behind <= 0.:
				var v := D.covered()
				cov += v
				cn += 1
				cmax = maxf(cmax, v)
			for t in D.trains:
				if t.kind == "cross":
					continue
				for q in t.cars:
					if q.visible:
						var at: Vector2 = G.E.track(q.position)
						off = maxf(off, absf(at.y - t.x))
						sunk = maxf(sunk, absf(q.position.y + G.W.T.oy - G.W.T.y(at.x) - .1))
						var fw: Vector3 = G.W.T.frame(at.x, 0., 0.).basis.z
						tilt = maxf(tilt, rad_to_deg(acos(clampf(absf(q.basis.z.normalized().dot(fw)), 0., 1.))))
			if g > 6. and kids == 0:
				kids = G.E.get_child_count()
		ok(G.E.ev != e[0] and g < 59., e[0] + " ends at the way out (%.0f s)" % g)
		for k in e[2]:
			ok(D.used.get(k, 0) > 0, "%s uses %s" % [e[0], k])
		var hurt: int = G.stat.crash - crash0
		ok(hurt <= 2, "%s can be ridden through (%d crashes)" % [e[0], hurt])
		ok(G.W.haz.is_empty() and G.E.marks.is_empty() and D.movers.is_empty() and D.trains.is_empty() and D.bombs.is_empty(), e[0] + " leaves nothing behind")
		ok(G.E.get_child_count() < 90, "%s reuses its props (%d nodes)" % [e[0], G.E.get_child_count()])
		if e[0] == "train":
			ok(off < .35 and tilt < 6. and sunk < .25, "trains stay on their rails (off %.2f m, %.1f deg, %.2f m high)" % [off, tilt, sunk])
			ok(lev > .5, "trains come close (%.2f)" % lev)
		else:
			ok(cn > 0 and cov / cn < .06 and cmax < .5, "%s never hides the route (avg %.2f, worst %.2f)" % [e[0], cov / maxi(1, cn), cmax])
		if e[0] == "sandstorm":
			ok(wind > 30., "the wind pushes (%.0f)" % wind)
		print("storm %s %.0f s, %d crashes, used %s, dropped %d, gap min %.0f, cover %.3f/%.2f, train off %.2f tilt %.1f high %.2f, nodes %d" % [e[0], g, hurt, D.used, D.skipped, gap0, cov / maxi(1, cn), cmax, off, tilt, sunk, G.E.get_child_count()])
		D.skipped = 0
		G.to_menu()
		await wait(.1)
	# dawdling: the front catches a rider who is held back, and the ride goes on
	_world(G, 9, sd, false)
	P.god = false
	while G.E.ev != "avalanche":
		await get_tree().process_frame
	D.gap = 3.
	P.safe = 0.
	for i in 240:
		P.vs = minf(P.vs, 9.)
		await get_tree().process_frame
		if D.hits > 0:
			break
	ok(D.hits == 1 and P.chambers == 2 and D.gap > 15., "the avalanche catches a slow rider once (hits %d, chambers %d, gap %.0f)" % [D.hits, P.chambers, D.gap])
	G.to_menu()
	await wait(.1)
	# staying on the marked track costs a chamber; brushing the side of a train does not
	_world(G, 10, sd, false)
	while G.E.ev != "train":
		await get_tree().process_frame
	D.clear()
	D.next_t = 99.
	var th: float = ZoneStorm.TRK[int(G.W.planner.thru)]
	P.x = th
	P.tx = th
	P.god = false
	P.safe = 0.
	D._lane_train(D._train("ahead", th, -1., -15., 3, P.s + 60.))
	for i in 200:
		P.tx = th
		await get_tree().process_frame
		if D.hits > 0:
			break
	ok(D.hits == 1 and P.chambers == 2, "a train on the marked lane hits once (hits %d, chambers %d)" % [D.hits, P.chambers])
	ok(absf(P.x - th) > 1.5, "and puts the rider beside it, not inside (%.1f m)" % absf(P.x - th))
	G.to_menu()
	await wait(.1)
	for z in [[6, "breaker"], [8, "lavabomb"], [5, "redboulder"], [2, "drum"]]:
		_world(G, z[0], sd)
		var g := 0.
		var again := 0
		while D.used.get(z[1], 0) < 2 and g < 60.:
			await get_tree().process_frame
			g += 1 / 60.
			if G.zone != z[0] and g > 20.: # an encounter can fill a whole visit: look at another one
				again += 1
				if again > 2:
					break
				_world(G, z[0], sd + 10 * again)
				g = 0.
		ok(D.used.get(z[1], 0) >= 1, "%s has its %s (%d in %.0f s)" % [Planner.ZONES[z[0]], z[1], D.used.get(z[1], 0), g])
		ok(G.stat.crash <= 2, "%s stays rideable (%d crashes)" % [Planner.ZONES[z[0]], G.stat.crash])
		G.to_menu()
		await wait(.1)
	Save.d = before
	G.queue_free()
	await wait(.1)
