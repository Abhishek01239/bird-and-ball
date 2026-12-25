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
	elif a.part == "power":
		await power(int(a.get("seed", "1")), int(a.get("half", "0")))
	elif a.part == "gear":
		await gear()
	elif a.part == "rescue":
		await rescue(int(a.get("seed", "1")))
	elif a.part == "ads":
		await ads()
	elif a.part == "boss":
		await boss(String(a.get("only", "8,6")), int(a.get("seed", "1")))
	elif a.part == "wild":
		await wild()
	elif a.part == "speed":
		await speed()
	elif a.part == "seat":
		await seat(String(a.get("only", "fire")), float(a.get("tap", "0")))
	elif a.part == "screens":
		await screens()
	else:
		await flow()
	print("%s: %d checks, %d failed" % [a.get("part", "route"), n, bad])
	get_tree().quit(1 if bad else 0)

## Upgrades cost what they say and change the ride; every rider is good at something; nothing is paid twice.
func gear() -> void:
	var before := Save.d.duplicate(true)
	Save.d.seen = true
	Save.d.up = {}
	var G: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(G)
	await wait(.2)
	var P: PlayerTube = G.P
	Save.d.ducks = 99
	ok(not Gear.buy("magnet") and Save.d.ducks == 99 and Gear.lvl("magnet") == 0, "too few ducks buy nothing")
	for k in Gear.UP:
		var sum := 0
		for c in Gear.UP[k][1]:
			sum += c
		Save.d.ducks = sum
		var steps := 0
		while Gear.buy(k):
			steps += 1
		ok(steps == Gear.top(k) and Save.d.ducks == 0 and Gear.price(k) == 0, "%s: %d levels for %d ducks" % [k, steps, sum])
		Save.d.ducks = 9999
		ok(not Gear.buy(k) and Save.d.ducks == 9999, k + " cannot be bought past the top")
	# the profile as it comes back from disk: numbers turn into floats
	Save.d.up = JSON.parse_string(JSON.stringify(Save.d.up))
	ok(Gear.lvl("magnet") == 5 and Gear.lvl("chamber") == 1, "levels survive saving")
	Save.d.up = {magnet = 99., nonsense = 3, boost = -4}
	ok(Gear.lvl("magnet") == 5 and Gear.lvl("boost") == 0, "odd values are kept in range")
	# in the ride
	Save.d.up = {}
	Save.d.char = 1
	await ride(G)
	ok(P.chambers == 3 and not P.shield, "plain tube")
	ok(is_equal_approx(P.push, 9.), "plain boost")
	var t0 := await tank(G)
	ok(absf(t0 - 3.) < .15, "a full boost lasts 3 s (%.2f)" % t0)
	Save.d.up = {magnet = 5, boost = 5, shield = 1, chamber = 1}
	await ride(G)
	ok(P.chambers == 4 and P.shield, "fourth chamber and a bubble at the start")
	ok(G.U.L.gauge.m == 4 and G.U.L.gauge.n == 4, "the gauge shows four chambers")
	P.safe = 0.
	P.strike()
	ok(P.chambers == 4 and not P.shield, "the bubble goes first")
	for i in 4:
		ok(P.alive, "alive with %d chambers" % P.chambers)
		P.safe = 0.
		P.strike()
	ok(not P.alive, "the fourth blow after the bubble ends it")
	await ride(G)
	var t1 := await tank(G)
	ok(absf(t1 - 5.5) < .2, "a full boost lasts 5.5 s (%.2f)" % t1)
	G.B.take(3, P.position)
	ok(is_equal_approx(G.B.left.magnet, 18.5), "the magnet lasts 18.5 s (%.1f)" % G.B.left.magnet)
	# riders
	Save.d.up = {}
	var hop := {}
	var side := {}
	for r in 5:
		Save.d.char = r
		await ride(G)
		hop[r] = await leap(G)
		side[r] = await swerve(G)
	ok(hop[1] > hop[0] * 1.2 and is_equal_approx(hop[0], hop[3]), "the frog hops higher (%.2f m against %.2f m)" % [hop[1], hop[0]])
	ok(side[0] < side[1] * .92 and absf(side[1] - side[4]) < .03, "the otter steers faster (%.2f s against %.2f s for 4 m)" % [side[0], side[1]])
	Save.d.char = 3
	await ride(G)
	var t2 := await tank(G)
	ok(absf(t2 - 4.2) < .15, "the seal boosts for 4.2 s (%.2f)" % t2)
	Save.d.char = 2
	await ride(G)
	G.B.take(6, P.position)
	ok(is_equal_approx(G.B.left.star, 13. * 1.25), "power-ups last longer with the red panda")
	Save.d.char = 4
	await ride(G)
	G.ducks = 0
	for i in 20:
		G._took(0, P.position)
	ok(G.ducks == 24, "20 ducks count as 24 with the raccoon (%d)" % G.ducks)
	G._took(2, P.position)
	ok(G.ducks == 36, "a golden one as 12 (%d)" % [G.ducks - 24])
	# leaving from the pause screen keeps the ducks, once
	Save.d.ducks = 0
	var runs: int = Save.d.runs
	G.pause(true)
	var have: int = G.ducks
	G.to_menu()
	ok(Save.d.ducks == have and Save.d.runs == runs + 1, "quitting keeps the ducks (%d of %d)" % [Save.d.ducks, have])
	G.to_menu()
	ok(Save.d.ducks == have, "and pays them once")
	G.U.upgrades()
	await wait(.1)
	ok(G.U.sheet != null and G.U.back() and G.U.sheet == null, "the back button closes the upgrades")
	Save.d = before
	G.queue_free()
	await wait(.1)

## a fresh ride on empty, level water
func ride(G: Node3D) -> void:
	_world(G, 1, 3, false)
	G.P.god = false
	G.P.bot = false
	for q in G.W.secs:
		q.boxes.clear()
	await wait(.1)

## seconds until a full boost is empty
func tank(G: Node3D) -> float:
	var t := 0.
	G.P.boost = 1.
	G.P.dodge = null
	while G.P.boost > .012 and t < 12.:
		G.P.want_boost = true
		for q in G.W.secs: # no ducks on the way: they fill the tank
			for l in q.loot:
				l[4] = null
		G.P.tick(1. / 60.)
		t += 1. / 60.
	G.P.want_boost = false
	return t

## how high one hop rises
func leap(G: Node3D) -> float:
	var P: PlayerTube = G.P
	P.air = false
	P.vy = 0.
	P.jump()
	P.tick(1. / 120.)
	return P.vy * P.vy / (2. * PlayerTube.G)

## seconds to get 4 m across
func swerve(G: Node3D) -> float:
	var P: PlayerTube = G.P
	P.air = false
	P.vy = 0.
	P.vx = 0.
	P.wind = 0.
	var x0 := P.x
	var d := 4. if x0 < 0. else -4.
	var t := 0.
	while absf(P.x - x0) < 3.8 and t < 3.:
		P.tx = x0 + d
		P.air = false
		P.h = G.W.ground(P.s, P.x)
		P.tick(1. / 120.)
		t += 1. / 120.
	return t

## The second chance: offered once, paid once, always on clear water, and the ride goes on.
const FakeAds := preload("res://tests/fake_ads.gd")

func _count(F: Node, what: String, k := "") -> int:
	return F.calls.filter(func(c: Array) -> bool: return c[0] == what and (k == "" or c[1] == k)).size()

## a fresh start of the app as far as ads are concerned
func _ads(consent := "ok", mode := "", who := "adult") -> Node:
	Ads.forget()
	Ads.asked = false
	Ads.ask_at = 0.
	Ads.tries = 0
	Ads.starting = false
	Ads.last = -1e9
	Ads.born = Ads.now()
	Ads.runs = 0
	Ads.shown = 0
	Ads.job = {}
	for k in ["rewarded", "interstitial"]:
		Ads.loading[k] = false
		Ads.retry[k] = 0.
		Ads.fails[k] = 0
	Ads.test = true
	Ads.cfg = ConfigFile.new()
	Ads.cfg.set_value("audience", "mode", mode)
	Ads.cfg.set_value("test", "act_as", who)
	Save.d.ads = {}
	Save.d.age = ""
	var F: Node = FakeAds.new()
	F.consent = consent
	add_child(F)
	Ads.use(F)
	return F

func _die(G: Node3D, m := 70., secs := 60., best := 1e6) -> void:
	G.start()
	G.P.god = true
	while G.dist < m or (m > 60. and not G.can_rescue(true)):
		await get_tree().process_frame
	G.ride_t = secs
	G.best_was = best
	G.ducks = 40
	G.P.god = false
	G.P.shield = false
	G.P.safe = 0.
	G.P.chambers = 1
	G.P.strike()

func _top(G: Node3D) -> Node:
	return G.U.sheet if G.U.sheet else (G.U.menu if G.U.menu else G.U)

func _press(G: Node3D, t: String) -> bool:
	for b in _top(G).find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and t in b.text and not b.disabled:
			b.pressed.emit()
			return true
	return false

func _has(G: Node3D, t: String) -> bool:
	return _top(G).find_children("*", "", true, false).any(func(b: Node) -> bool: return (b is Button or b is Label) and b.is_visible_in_tree() and t in b.text)

## Consent before anything, rewards only when earned, interstitials rarely and never in a ride, and a whole game without any of it.
func ads() -> void:
	var before := Save.d.duplicate(true)
	Save.d.seen = true
	Save.d.up = {}
	Save.d.char = 0
	Save.d.ducks = 0
	Save.d.runs = 50
	var G: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(G)
	await wait(.3)
	# no plugin at all
	ok(Ads.B == null and not Ads.can_reward() and not Ads.due(99., false), "no ads without the plugin")
	await _die(G)
	await wait(1.4)
	ok(_has(G, "RIDE AGAIN") and not _has(G, "ad"), "results without a trace of ads")
	G.to_menu()

	# consent: nothing is asked of Google's ad SDK before the form was answered; no form during a ride
	var F := _ads("ask")
	F.auto = false
	G.start()
	await wait(1.5)
	ok(_count(F, "gather") == 1 and _count(F, "form") == 0, "consent is looked up, the form waits while riding")
	ok(_count(F, "start") == 0 and _count(F, "load") == 0, "no ad SDK before consent")
	G.pause(true)
	await wait(.7)
	ok(_count(F, "form") == 0, "nor on the pause screen")
	G.to_menu()
	await wait(.8)
	ok(_count(F, "form") == 1, "Google's form is shown in the menu")
	await wait(.8)
	ok(_count(F, "start") == 0, "still nothing while the form is open")
	F.answer(false)
	await wait(1.2)
	ok(_count(F, "start") == 0 and _count(F, "load") == 0 and not Ads.can_reward(), "not allowed: no ads requested")
	F.answer(true)
	await wait(1.6)
	ok(_count(F, "start") == 1 and _count(F, "load", "rewarded") == 1 and Ads.can_reward(), "allowed: started once, one rewarded ad fetched")
	ok(F.calls.filter(func(c: Array) -> bool: return c[0] == "load").all(func(c: Array) -> bool: return Ads.TEST_PUB in c[2]), "only Google's test units in a test build")
	G.U.privacy()
	ok(_press(G, "ad privacy choices") and _count(F, "privacy") == 1, "privacy choices open Google's form")
	await wait(.1)
	F.agreed = false
	ok(not Ads.can_reward(), "a withdrawn consent stops ads at once")
	G.U.menu_open()

	# offline at the consent lookup, then offline at loading
	F = _ads("offline")
	await wait(1.6)
	ok(_count(F, "start") == 0 and not Ads.can_reward(), "offline: no ads")
	ok(_count(F, "gather") == 1, "consent is not asked for over and over")
	Ads.skew += 61.
	await wait(1.)
	ok(_count(F, "gather") == 2, "but again after a minute")
	F.consent = "ok"
	Ads.skew += 121.
	await wait(2.5)
	ok(_count(F, "gather") == 2 or _count(F, "gather") == 3, "back online")
	ok(Ads.can_reward(), "and ads work without a restart")
	F = _ads()
	F.net = false
	await wait(4.)
	ok(_count(F, "load", "rewarded") == 1, "a failed load is not hammered (%d)" % _count(F, "load", "rewarded"))
	Ads.skew += 25.
	await wait(.8)
	ok(_count(F, "load", "rewarded") == 2, "tried again later")
	Ads.skew += 25.
	await wait(.8)
	ok(_count(F, "load", "rewarded") == 2, "and later still the next time")
	await _die(G)
	await wait(1.4)
	ok(_has(G, "RIDE AGAIN") and not _has(G, "WATCH"), "no offer that cannot be kept")
	G.to_menu()

	# rewarded second chance, for every way an ad can go
	for how: String in ["earn", "late", "skip", "fail"]:
		F = _ads()
		F.outcome = how
		Save.d.ducks = 0
		await wait(1.6)
		await _die(G)
		await wait(1.4)
		ok(G.offered and _has(G, "WATCH AD, RIDE ON"), how + ": the offer names the ad")
		ok(not _has(G, "RIDE ON  "), how + ": ducks are not offered without enough of them")
		var have: int = Save.d.ducks
		ok(_press(G, "WATCH AD"), "pressed")
		ok(not G.rescued, how + ": nothing before the ad has ended")
		await wait(.9)
		if how in ["earn", "late"]:
			ok(G.rescued and G.st == G.PAUSE and Save.d.ducks == have, how + ": back on the water, free, with a countdown")
			await wait(2.4)
			ok(G.st == G.RUN and G.P.alive, how + ": riding")
			G.pause(true)
		else:
			ok(not G.rescued and G.st == G.DEAD and Save.d.ducks == have, how + ": no reward")
			ok(G.offered or _has(G, "RIDE AGAIN"), how + ": the game goes on")
			G.U.finish("pop", false)
		G.to_menu()
		ok(not AudioServer.is_bus_mute(0), how + ": sound is back")
	F = _ads()
	F.outcome = "hang"
	await wait(1.6)
	await _die(G)
	await wait(1.4)
	_press(G, "WATCH AD")
	var left: float = G.U.offer.t
	await wait(3.)
	ok(Ads.busy() and G.U.offer.t == left, "the clock of the offer stands still behind an ad")
	await wait(12.5)
	ok(not Ads.busy() and not G.rescued, "an ad that never appears does not hold the game")
	G.to_menu()

	# double ducks and bonus ducks
	for how: String in ["earn", "skip"]:
		F = _ads()
		F.outcome = how
		await wait(1.6)
		await _die(G, 30.)
		await wait(1.4)
		var n: int = G.ducks
		var have: int = Save.d.ducks
		ok(n >= 40 and _press(G, "Watch an ad: +%d ducks" % n), how + ": doubling is offered")
		await wait(.9)
		ok(Save.d.ducks == have + (n if how == "earn" else 0), how + ": %d ducks more" % (Save.d.ducks - have))
		await wait(.8)
		ok(not _has(G, "Watch an ad") and _has(G, "Doubled") == (how == "earn"), how + ": once per run")
		G.to_menu()
		G.U.goals()
		await wait(.8)
		for i in 7:
			have = Save.d.ducks
			var could := _press(G, "Watch an ad: +100")
			ok(could == (how == "skip" or i < Ads.BONUS_DAY), how + ": bonus %d" % i)
			await wait(1.4)
			ok(Save.d.ducks - have == (100 if how == "earn" and could else 0), "paid %d" % (Save.d.ducks - have))
			G.U.goals()
		G.U.menu_open()

	# interstitials
	F = _ads()
	Save.d.runs = 0
	Ads.skew += 1000.
	for i in 5: # a new player
		await _die(G, 30.)
		await wait(1.4)
		ok(_has(G, "RIDE AGAIN") or i == 3, "run %d" % i)
		if i == 2:
			ok(_count(F, "show") == 0, "none in the first three runs")
		if i == 3:
			ok(_has(G, "A short ad, then your results"), "announced")
			ok(_count(F, "show") == 0, "and not at once")
			await wait(2.6)
			ok(_count(F, "show", "interstitial") == 1 and _has(G, "RIDE AGAIN"), "then the ad, then the results")
	ok(_count(F, "show") == 1, "not after the next run")
	for i in 3:
		await _die(G, 30.)
		await wait(1.4)
	ok(_count(F, "show") == 1, "enough runs but too soon")
	Ads.skew += Ads.GAP
	await _die(G, 30., 5.)
	await wait(3.6)
	ok(_count(F, "show") == 1, "not after a very short ride")
	await _die(G, 30., 60., 0.)
	await wait(3.6)
	ok(_count(F, "show") == 1 and _has(G, "New best"), "not over a new best")
	await _die(G, 30.)
	await wait(1.4)
	G._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(2.)
	ok(_count(F, "show") == 1 and G.st == G.MENU, "leaving before it starts cancels it")
	var rides := 0
	for i in 40: # a long evening: rides far apart in time
		Ads.skew += 200.
		var c := _count(F, "show")
		await _die(G, 30.)
		await wait(1.4)
		if _has(G, "A short ad"):
			await wait(2.2)
		ok(_count(F, "show") - c <= 1, "one at most")
		if _count(F, "show") > c:
			ok(rides >= Ads.EVERY - 1 or c == 1, "%d rides between ads" % rides)
			rides = 0
		else:
			rides += 1
	ok(_count(F, "show") == Ads.SESSION, "%d in one session" % _count(F, "show"))
	Ads.shown = 0
	Save.d.ads.n = Ads.DAY
	Ads.skew += 1000.
	ok(not Ads.due(60., false), "and no more than %d a day" % Ads.DAY)
	Save.d.ads.day = "2020-01-01"
	await wait(1.2)
	ok(Ads.due(60., false), "a new day counts anew")
	F.outcome = "fail"
	await _die(G, 30.)
	await wait(4.)
	ok(_has(G, "RIDE AGAIN"), "an interstitial that fails leaves the results")
	G.to_menu()

	# no loading and no showing while riding
	F = _ads()
	G.start()
	G.P.god = true
	await wait(3.)
	ok(_count(F, "load") == 0 and _count(F, "show") == 0, "no ad work during a ride")
	G.pause(true)
	G.to_menu()

	# who may see ads
	F = _ads("ok", "mixed")
	G.U.menu_open()
	await wait(1.2)
	ok(Ads.needs_age() and _count(F, "gather") == 0 and not Ads.can_reward(), "nothing before the age is known")
	ok(_has(G, "What year were you born?") and not G.U.back(), "asked")
	var y: int = Time.get_date_dict_from_system().year
	for c in str(y - 9):
		_press(G, c)
	ok(_press(G, "Continue") and Save.d.age == "child", "a child")
	await wait(1.6)
	ok(F.calls.has(["gather", true, 0]) and F.calls.any(func(c: Array) -> bool: return c[0] == "start" and c[1] == "child"), "child treatment is passed on")
	Ads.runs = 9
	Ads.skew += 1000.
	ok(not Ads.due(60., false) and _count(F, "load", "interstitial") == 0, "no interstitials for children")
	for q in [[13, "child"], [14, "teen"], [18, "teen"], [19, "adult"]]:
		Ads.set_year(y - q[0])
		ok(Save.d.age == q[1], "born %d years ago: %s" % q)
	for m: String in ["", "children", "mixed", "teens", "adults"]: # a store build
		_ads("ok", m)
		Ads.test = false
		Save.d.age = "child"
		ok(not Ads.allowed(), "%s: no ads without ids" % m)
		Ads.cfg.set_value("admob", "app_id", "ca-app-pub-3940256099942544~3347511713")
		Ads.cfg.set_value("admob", "rewarded", Ads.TEST.rewarded)
		ok(not Ads.allowed() and Ads.unit("rewarded") == "", "Google's test ids are refused in a store build")
		Ads.cfg.set_value("admob", "app_id", "ca-app-pub-1111111111111111~2222222222")
		Ads.cfg.set_value("admob", "rewarded", "ca-app-pub-1111111111111111/3333333333")
		ok(Ads.allowed() == (m in ["teens", "adults"]), "store build, audience '%s': %s" % [m, Ads.allowed()])
		ok(Ads.unit("rewarded").ends_with("3333333333") and Ads.unit("interstitial") == "", "own ids are used, a missing one is left out")
		Ads.cfg.set_value("audience", "families_sdk_verified", true)
		ok(Ads.allowed() == (m != ""), "'%s' with a verified SDK" % m)

	# privacy screen and deletion
	F = _ads()
	Save.d.ducks = 777
	Save.d.best = 1234.
	G.U.menu_open()
	ok(_press(G, "Privacy") and _press(G, "Delete my game data") and Save.d.ducks == 777, "asks first")
	ok(_press(G, "Keep my data") and Save.d.ducks == 777, "kept")
	_press(G, "Delete my game data")
	ok(_press(G, "Delete everything") and Save.d.ducks == 0 and Save.d.best == 0. and Save.d.chars == Save.FRESH.chars and Ads.B == null, "gone, and ads stay off until the next start")
	await wait(.3)
	G.start()
	await wait(.5)
	ok(G.st == G.RUN, "and the game still starts")
	Save.d = before
	G.queue_free()
	await wait(.1)

func rescue(sd: int) -> void:
	var before := Save.d.duplicate(true)
	Save.d.seen = true
	Save.d.up = {}
	Save.d.char = 0
	var G: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(G)
	await wait(.2)
	var P: PlayerTube = G.P
	var hurt := 0
	var tried := 0
	var none := 0
	for z in 12:
		_world(G, z, sd * 20 + z)
		P.god = true
		Save.d.ducks = 1000
		for i in 60 * (9 + (z * 5 + sd * 3) % 12):
			await get_tree().process_frame
		if G.dist < 60.:
			continue
		while P.ride:
			await get_tree().process_frame
		P.god = false
		P.safe = 0.
		P.shield = false
		P.chambers = 1
		var ev: String = G.E.ev
		P.strike()
		ok(G.st == G.DEAD, "popped")
		await wait(1.3)
		if not G.can_rescue():
			none += 1
			continue
		ok(G.offered and not G.U.offer.is_empty(), "world %d: the offer is on the screen" % z)
		var c := Gear.rescue(G.dist)
		var have: int = Save.d.ducks
		var d0: float = G.dist
		var k0: int = G.ducks
		var sc: float = G.score
		ok(G.rescue(), "world %d: rides on" % z)
		tried += 1
		ok(Save.d.ducks == have - c and c >= 100 and c <= 500, "it costs %d ducks" % c)
		ok(not G.rescue(), "and cannot be paid twice")
		ok(P.alive and P.chambers == 2 and P.safe > 2.5 and G.st == G.RUN and G.U.sheet == null and G.U.hud.visible, "back on the water")
		ok(Guard.open(G.W, P.s - 1., P.s + 12., P.x - .6, P.x + .6, .1), "world %d: nothing in the way" % z)
		ok(G.ducks == k0 and G.score >= sc and P.s - P.start_s - d0 < 130., "the run keeps its count (%.0f m further)" % (P.s - P.start_s - d0))
		ok(ev != "boss" or G.E.ev in ["boss", ""], "a boss waits")
		var ch := P.chambers
		for i in 60 * 5:
			await get_tree().process_frame
		ok(P.s - P.start_s > d0 + 30. and P.h > G.W.T.y(P.s) - 3., "world %d: moving again" % z)
		if P.chambers < ch:
			hurt += 1
		if not P.alive:
			continue
		# the second pop is final and pays only what is new
		var bank: int = Save.d.ducks
		var runs: int = Save.d.runs
		var k1: int = G.ducks
		while P.ride:
			await get_tree().process_frame
		k1 = G.ducks
		P.safe = 0.
		P.shield = false
		P.chambers = 1
		P.strike()
		ok(Save.d.ducks - bank == k1 - k0 and Save.d.runs == runs, "only new ducks are added (%d, %d)" % [Save.d.ducks - bank, k1 - k0])
		await wait(1.3)
		ok(not G.offered and G.U.offer.is_empty() and G.U.sheet != null, "no second offer")
	ok(tried >= 9, "a place was found in %d worlds, none in %d" % [tried, none])
	ok(hurt <= 2, "%d of %d were hit within 5 s of riding on" % [hurt, tried])
	print("seed %d: %d rescues, %d without a place, %d hit soon after" % [sd, tried, none, hurt])
	# a fall, too few ducks, and letting the time run out
	for poor: bool in [false, true]:
		_world(G, 0, sd)
		P.god = true
		await wait(8.)
		while P.ride:
			await get_tree().process_frame
		P.god = false
		Save.d.ducks = 0 if poor else 1000
		G.ducks = 0
		G.banked = [0, 0.]
		P.alive = false
		P.popped.emit("fall")
		await wait(1.3)
		ok(G.offered != poor, "offer %s" % poor)
		if not poor:
			var have: int = Save.d.ducks
			var e: float = G.E.t
			await wait(3.)
			ok(G.E.t == e, "creatures hold still while deciding")
			await wait(GameUI.DECIDE)
			ok(not G.offered and G.U.offer.is_empty() and G.st == G.DEAD and G.U.sheet != null and Save.d.ducks == have, "time runs out: results, nothing paid")
	G.start()
	await wait(.3)
	ok(G.st == G.RUN and not G.rescued and P.chambers == 3 and G.dist < 40., "the next run starts afresh")
	Save.d = before
	G.queue_free()
	await wait(.1)

## Power-ups do what they say, lie where they can be reached, and end; goals and gifts pay once and survive a reload.
func power(sd: int, half: int) -> void:
	var before := Save.d.duplicate(true)
	Save.d.seen = true
	var G: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(G)
	await wait(.2)
	var P: PlayerTube = G.P
	var B: Powers = G.B
	# placement over a long ride through every world
	var seen := {}
	var bad_ := 0
	for z: int in [0, 6] if half == 0 else [2, 9]: # long rides that tour on through the other worlds
		_world(G, z, sd + z)
		for i in 60 * 80:
			await get_tree().process_frame
			for q in G.W.secs:
				for l in q.loot:
					if l[4] and l[3] >= Powers.FIRST and l[3] < Powers.SPARK and not seen.has(l[4].get_instance_id()): # by id: the pick-ups themselves are freed on the way
						seen[l[4].get_instance_id()] = [z, l[3]]
						if absf(l[1]) > q.hw(l[0]) - 1. or not Guard.open(G.W, l[0] - 5., l[0] + 2., l[1] - .5, l[1] + .5, .1):
							bad_ += 1
	ok(seen.size() >= 5, "power-ups turn up regularly (%d in under three minutes)" % seen.size())
	var kinds := {}
	for k in seen:
		kinds[seen[k][1]] = true
	ok(bad_ == 0, "power-ups lie on open water (%d of %d do not)" % [bad_, seen.size()])
	ok(kinds.size() >= 3, "the kinds vary (%s)" % [kinds.keys()])
	print("seed %d: %d power-ups in 160 s" % [sd, seen.size()])
	if half == 1:
		Save.d = before
		G.queue_free()
		await wait(.1)
		return
	# shield: takes one blow, not two
	_world(G, 0, sd, false)
	P.god = false
	await wait(.3)
	B.take(4, P.position)
	ok(P.shield, "shield on")
	P.safe = 0.
	ok(P.strike() and P.chambers == 3 and not P.shield, "the shield takes the first blow")
	ok(not P.strike(), "a moment of safety follows")
	P.safe = 0.
	P.strike()
	ok(P.chambers == 2, "the next blow costs a chamber")
	await wait(.5)
	ok(not B.bubble.visible, "the bubble is gone")
	# magnet: ducks out of reach come over
	B.reset()
	var got: int = G.ducks
	B.take(3, P.position)
	var hung := 0
	for i in 6:
		var s := P.s + 14. + i * 2.
		G.W.hang(s, P.x + (4. if P.x < 0. else -4.), G.W.sec_at(s).off(s, P.x) + .4, 0)
		hung += 1
	await wait(1.6)
	ok(G.ducks - got >= hung - 1, "the magnet brings ducks from 4 m (%d of %d)" % [G.ducks - got, hung])
	ok(B.pulled.is_empty() or B.left.magnet > 0., "nothing is left hanging")
	# double score
	B.reset()
	var s0: float = G.score
	G.add_score(100)
	ok(is_equal_approx(G.score - s0, 100.), "plain score")
	B.take(6, P.position)
	s0 = G.score
	G.add_score(100)
	ok(is_equal_approx(G.score - s0, 200.), "double score")
	# slow time: the world slows, the clock of the power-up does not
	B.reset()
	B.take(5, P.position)
	await wait(1.)
	ok(B.rate < .65, "time slows (%.2f)" % B.rate)
	await wait(6.)
	ok(B.left.slow == 0. and B.rate == 1., "and runs normally again (%.2f)" % B.rate)
	G.to_menu()
	ok(B.left.star == 0. or G.st == G.MENU, "menu")
	G.start()
	ok(B.left.star == 0. and B.left.magnet == 0. and not P.shield and B.rate == 1., "a new ride starts without leftovers")
	G.to_menu()
	# goals
	Save.d.goals = {}
	Save.d.ducks = 0
	Save.d.gift = ""
	Save.d.streak = 0
	Goals.roll("2030-01-01")
	var L: Array = Save.d.goals.list
	ok(L.size() == 3 and L[0].k != L[1].k and L[1].k != L[2].k and L[0].k != L[2].k, "three different goals")
	for y in 400: # over a year of days: always three valid ones
		Goals.roll(Time.get_date_string_from_unix_time(1893456000 + 86400 * y))
		for g in Save.d.goals.list:
			if g.goal <= 0. or "%" in Goals.text(g):
				ok(false, "goal %s" % [g])
	Save.d.goals = {}
	Goals.roll("2030-01-01")
	L = Save.d.goals.list
	ok(Goals.claim(0) == 0, "nothing to collect yet")
	Goals.add(L[0].k, L[0].goal * .5)
	Goals.add(L[0].k, L[0].goal * .4)
	ok(not Goals.ready(L[0]), "progress alone does not pay")
	Goals.add(L[0].k, L[0].goal * 2.)
	ok(L[0].have == L[0].goal and Goals.ready(L[0]), "goal reached")
	Save.d = JSON.parse_string(JSON.stringify(Save.d)) # what a restart does to the numbers
	L = Save.d.goals.list
	ok(Goals.claim(0) == 80 and Goals.claim(0) == 0 and int(Save.d.ducks) == 80, "pays once, also after a reload")
	Goals.roll("2030-01-01")
	Goals.roll("2029-12-30")
	ok(L[0].got and Save.d.goals.list[0].got, "same day or a clock set back changes nothing")
	Goals.add(L[1].k, 1e6)
	Goals.add(L[2].k, 1e6)
	ok(Goals.claim(1) == 180 and Goals.claim(2) == 350 + 200, "all three bring the bonus")
	Goals.roll("2030-01-02")
	ok(not Save.d.goals.list[0].got and Save.d.goals.list[0].have == 0., "new goals the next day")
	Goals.add(Save.d.goals.list[0].k, 1e6)
	var had := int(Save.d.ducks)
	Goals.roll("2030-01-03")
	ok(int(Save.d.ducks) == had + 80, "a reached goal is paid even if it was not collected")
	# gifts
	ok(Goals.gift("2030-01-01") == 50 and Goals.gift("2030-01-01") == 0, "one gift a day")
	ok(Goals.gift("2030-01-02") == 80 and Goals.gift("2030-01-03") == 120, "the gift grows day by day")
	ok(Goals.gift("2030-01-02") == 0, "no gift for a clock set back")
	ok(Goals.gift("2030-01-05") == 50, "a missed day starts over")
	for i in range(6, 12):
		Goals.gift("2030-01-%02d" % i)
	ok(int(Save.d.streak) == 7 and Goals.gift("2030-01-12") == 50, "after a week it starts again")
	G.U.goals()
	await wait(.1)
	ok(G.U.sheet != null and G.U.back(), "goals screen opens and closes")
	Save.d = before
	G.queue_free()
	await wait(.1)

## Boss chases from arrival to defeat: attacks, sparks, stages, sight, prize; and the two ways it can end otherwise.
func boss(only: String, sd: int) -> void:
	var before := Save.d.duplicate(true)
	Save.d.seen = true
	var G: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(G)
	await wait(.2)
	for z in only.split(","):
		G.W.planner.force_ev = ""
		G.W.planner.force_zone = int(z)
		seed(sd)
		G.new_world()
		G.W.planner.force_ev = "boss"
		G.W.planner.boss_at = 0.
		G.start()
		G.P.god = true
		G.P.bot = true
		var g := 0.
		while G.E.ev != "boss" and g < 40.:
			await get_tree().process_frame
			g += 1 / 60.
		var who: String = G.E.sp
		var name_ := "%s in world %s" % [who, z]
		ok(G.E.ev == "boss", name_ + " arrives")
		var c0: int = G.stat.crash
		var score0: float = G.score
		var stages := {}
		var cov := 0.
		var cn := 0
		var cmax := 0.
		var gap_ := 0
		var blind := 0
		g = 0.
		while G.E.ev == "boss" and g < 90.:
			await get_tree().process_frame
			g += 1 / 60.
			stages[G.E.B.stage] = true
			var q: WorldGen.Sec = G.W.sec_at(G.P.s + 60.)
			if G.E.ph < 3 and (q.dark > .3 or q.g0 < INF):
				gap_ += 1
			if G.E.c and Engine.get_process_frames() % 10 == 0:
				var v: float = G.E.covered(true)
				cov += v
				cn += 1
				blind = blind + 1 if v > .35 else 0
				cmax = maxf(cmax, blind / 6.) # seconds in a row
		var B: Boss = G.E.B
		ok(G.E.ev != "boss" and g < 85., name_ + " ends (%.0f s)" % g)
		ok(B.won, name_ + " can be beaten (%d left)" % B.hp)
		ok(stages.size() == 3, name_ + " has three stages")
		ok(B.used.size() >= 4, name_ + " varies its attacks (%s)" % [B.used])
		ok(gap_ == 0, name_ + " stays over open water")
		ok(cov / maxi(1, cn) < .06 and cmax < .55, "%s leaves the route in view (avg %.2f, longest %.2f s)" % [name_, cov / maxi(1, cn), cmax])
		ok(G.stat.crash - c0 <= 3, "%s can be ridden (%d crashes)" % [name_, G.stat.crash - c0])
		ok(G.W.haz.is_empty() and G.E.marks.is_empty() and B.spouts.is_empty() and B.bolts.is_empty() and G.E.rocks.is_empty(), name_ + " leaves nothing behind")
		ok(G.score - score0 > 5000., name_ + " pays")
		print("seed %d: %s %.0f s, %d crashes, %s, cover %.3f/%.2f s" % [sd, name_, g, G.stat.crash - c0, B.used, cov / maxi(1, cn), cmax])
		var d0: int = G.ducks
		var s1: float = G.P.s
		while G.P.s < s1 + 130.:
			await get_tree().process_frame
		ok(G.ducks - d0 > 25, name_ + " drops a prize that can be collected (%d ducks)" % (G.ducks - d0))
		ok(G.W.planner.boss_left == 0 and G.W.planner.boss_at > G.P.s + 1500., "the next chase is a good way off")
		G.to_menu()
		await wait(.1)
	# ignoring the sparks: it gives up in the end
	_world(G, int(only.split(",")[0]), sd, false)
	G.W.planner.force_ev = "boss"
	while G.E.ev != "boss":
		await get_tree().process_frame
	G.E.t = Boss.LIMIT - 1.
	G.E.next(1)
	var w := 0.
	while G.E.ev == "boss" and w < 12.:
		await get_tree().process_frame
		w += 1 / 60.
	ok(w < 12. and not G.E.B.won, "an unbeaten boss leaves (%.0f s)" % w)
	# losing the last chamber in the middle of a chase
	_world(G, int(only.split(",")[0]), sd)
	G.W.planner.force_ev = "boss"
	while G.E.ev != "boss" or G.E.ph < 1:
		await get_tree().process_frame
	await wait(3.)
	G.P.god = false
	G.P.shield = false
	G.P.chambers = 1
	G.P.safe = 0.
	G.P.strike()
	await wait(1.6)
	ok(G.st == G.DEAD, "the run can end in a chase")
	G.start()
	await wait(.5)
	ok(G.st == G.RUN and G.E.ev == "" and G.W.haz.is_empty() and G.W.planner.boss_left == 0, "and the next one starts clean")
	Save.d = before
	G.queue_free()
	await wait(.1)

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
		var jwhat := ""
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
				jwhat = "%s:%d %.2f s, %s" % [G.E.ev, G.E.ph, G.E.pt, o - ol]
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
		ok(jump < .45, z + "camera moves smoothly (%.2f m in one frame at %d, %s)" % [jump, int(jat), jwhat])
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
		print("view %s hidden %d clip %d low %d jump %.2f (%s) |%s %s" % [e, hid, clip, low, jump, jwhat, rep, worst])
		G.to_menu()
		await wait(.1)
	Save.d = before
	G.queue_free()
	await wait(.1)

## Every encounter from start to finish: the marked spots hurt, moving out of them does not, rides start on a tap and end safely.
## Graphics chips get a level they can hold; a slow phone gets lighter pictures quickly, a fast one is left alone, a chosen level stays.
func speed() -> void:
	var before := Save.d.duplicate(true)
	for q in [["Adreno (TM) 610", 8000, 0], ["Adreno (TM) 619", 8000, 0], ["Adreno (TM) 642L", 8000, 1], ["Adreno (TM) 660", 8000, 1], ["Adreno (TM) 710", 8000, 1], ["Adreno (TM) 740", 12000, 3], ["Adreno (TM) 730", 12000, 2], ["Adreno (TM) 740", 6000, 2], ["Adreno (TM) 810", 8000, 1], ["Adreno (TM) 830", 12000, 3],
			["Mali-G52 MC2", 6000, 0], ["Mali-G57 MC2", 8000, 0], ["Mali-G57", 12000, 0], ["Mali-G68 MC4", 8000, 0], ["Mali-G76", 8000, 1], ["Mali-G610 MC4", 8000, 1], ["Mali-G615 MC2", 8000, 1], ["Mali-G715", 12000, 2], ["Immortalis-G720 MC12", 16000, 3], ["Mali-T880", 4000, 0],
			["PowerVR Rogue GE8320", 4000, 0], ["Samsung Xclipse 540", 8000, 1], ["Samsung Xclipse 940", 12000, 3], ["Something New", 8000, 1], ["Adreno (TM) 740", 3000, 0]]:
		ok(Perf.rate(q[0], q[1], 8) == q[2], "%s with %d MB gets %d (got %d)" % [q[0], q[1], q[2], Perf.rate(q[0], q[1], 8)])
	var G: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(G)
	await wait(.2)
	Perf.force = true
	Perf.auto = true
	Perf.level = 2
	Perf.apply(G.W, G.A)
	var s0: float = Perf.scale3d
	for i in 30:
		Perf.judge(60.)
	ok(Perf.level == 2 and Perf.scale3d >= s0, "a fast phone keeps its picture")
	Perf.judge(35.)
	ok(Perf.scale3d < s0 * .85, "one slow second is enough to lighten the picture")
	var n1 := 0
	while Perf.level == 2 and n1 < 20:
		Perf.judge(35.)
		n1 += 1
	ok(n1 <= 6 and Perf.level == 1 and int(Save.d.learned) == 1, "still slow: a lower level after %d more seconds, remembered" % n1)
	for i in 40:
		Perf.judge(30.)
	ok(Perf.level == 0 and Perf.scale3d >= .36 and Perf.scale3d <= Perf.floor3d + .01, "the lowest level is the end of it")
	# hovering at the edge must not swing up and down for ever
	Perf.level = 1
	Perf.apply(G.W, G.A)
	var edge: float = Perf.scale3d - .05
	var swings := 0
	for i in 300:
		var was: float = Perf.scale3d
		Perf.judge(60. if Perf.scale3d <= edge else 50.)
		if Perf.scale3d > was:
			swings += 1
	ok(Perf.level == 1 and swings <= 4, "settles instead of swinging (%d rises in 5 minutes)" % swings)
	Perf.auto = false
	Perf.level = 2
	Perf.apply(G.W, G.A)
	for i in 40:
		Perf.judge(30.)
	ok(Perf.level == 2 and Perf.scale3d >= .36, "a level the player chose stays")
	# climbing: only after steady full speed, only between rides, straight back when it is too much, and not again at once
	if Perf.most() < 3:
		ok(true, "this machine has too little memory to climb to the top")
	Perf.auto = true
	Save.d.learned = -1
	Save.d.cap = -1
	Save.d.runs = 5
	Perf.level = 1
	Perf.apply(G.W, G.A)
	Perf.judge(60.)
	Perf.calm()
	ok(Perf.level == 1, "one good second is no reason to climb")
	for i in 60:
		Perf.judge(60.)
	ok(Perf.level == 1, "never during a ride")
	G.new_world()
	ok(Perf.level == 2 and Perf.trial > 0, "steady full speed: the next ride tries High")
	Perf.judge(40.)
	ok(Perf.level == 1 and int(Save.d.cap) == 2 and int(Save.d.learned) == 1, "too much: straight back")
	for i in 60:
		Perf.judge(60.)
	Perf.calm()
	ok(Perf.level == 1, "not tried again at once")
	Save.d.runs = 5 + Perf.AGAIN
	for k in 2:
		Perf.calm()
		for i in 90:
			Perf.judge(60.)
	ok(Perf.level == 3 and int(Save.d.learned) == 3, "a strong phone climbs to Ultra and starts there next time (%d)" % Perf.level)
	Perf.calm()
	ok(Perf.level == 3 and G.W.rich and G.W.lod == 2, "and stays")
	Perf.pick(-1)
	ok(Perf.level == 3, "remembered at the next start")
	ok(Perf.room(2800) == 0 and Perf.room(4000) == 1 and Perf.room(5600) == 2 and Perf.room(7400) == 3, "memory sets the limit")
	Save.d = before
	Save.save()

## From the leap to the landing no part of the dragon may be inside the ring or its rider, and the ring must sit on the back, not above it.
## Bends the real mesh with the real bones and looks at every corner, edge and middle of its triangles.
func seat(kind: String, tap: float) -> void:
	var before := Save.d.duplicate(true)
	Save.d.seen = true
	var G: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(G)
	await wait(.2)
	G.E.tap = tap
	G.W.planner.force_ev = "dragon:" + kind
	G.W.planner.force_zone = {fire = 8, ice = 4, storm = 0, elder = 2, aurora = 7}[kind]
	G.new_world()
	G.start()
	G.P.god = true
	G.P.bot = true
	var g := 0.
	while not G.P.ride and g < 60.:
		await get_tree().process_frame
		g += 1 / 60.
	ok(G.P.ride, kind + " is mounted")
	var D: Creature = G.E.c
	var V := PackedVector3Array()
	var I := PackedInt32Array()
	var BI := PackedInt32Array()
	var BW := PackedFloat32Array()
	for sf in D.mi.mesh.get_surface_count(): # body, wing skin, eyes: all of it
		var A: Array = D.mi.mesh.surface_get_arrays(sf)
		var n: int = A[Mesh.ARRAY_VERTEX].size()
		var ix: Array = range(n) if A[Mesh.ARRAY_INDEX] == null else Array(A[Mesh.ARRAY_INDEX])
		for q: int in ix:
			I.append(q + V.size())
		V.append_array(A[Mesh.ARRAY_VERTEX])
		BI.append_array(A[Mesh.ARRAY_BONES])
		BW.append_array(A[Mesh.ARRAY_WEIGHTS])
		print("surface %d: %d corners" % [sf, n])
	var R := []
	for i in D.sk.get_bone_count():
		R.append(D.sk.get_bone_global_rest(i).affine_inverse())
	var bx: AABB = G.M.ring.mesh.get_aabb()
	var rad := maxf(bx.end.x, bx.end.z) - .02
	print("%s: %d corners, ring radius %.2f, bottom %.2f" % [kind, V.size(), rad, bx.position.y])
	var inside := {}
	var worst := 0.
	var frames := 0
	var gaps := []
	var jump := 0.
	var was := Vector3.INF
	var pace := Vector3.INF
	var jt := 0.
	var part := 0
	var t := 0.
	var off := 0.
	var over := {} # what was above (+) or below (-) the rider's middle a moment ago
	var through := 0
	while off < 1.6 and t < 14. and G.E.c == D:
		await get_tree().process_frame
		t += 1 / 60.
		if not G.P.ride:
			off += 1 / 60.
		var T: Transform3D = G.P.transform
		if G.P.ride:
			var rel: Vector3 = T.origin - D.position
			if was != Vector3.INF:
				var step := rel - was
				if pace != Vector3.INF:
					if (step - pace).length() > jump:
						jump = (step - pace).length()
						jt = t
				pace = step
			was = rel
		if Engine.get_process_frames() % (6 if G.P.ride and t > 1.9 and t < 8.5 else 1):
			continue
		frames += 1
		var inv: Transform3D = T.affine_inverse() * D.sk.global_transform
		var M := []
		for i in R.size():
			M.append(inv * D.sk.get_bone_global_pose(i) * R[i])
		var Q := PackedVector3Array()
		Q.resize(V.size())
		for i in V.size():
			var p := Vector3.ZERO
			for k in 4:
				var w := BW[i * 4 + k]
				if w > 0.:
					p += (M[BI[i * 4 + k]] * V[i]) * w
			Q[i] = p
		var top := -9.
		var n0 := 0
		var now := {}
		for i in range(0, I.size(), 3):
			var a := Q[I[i]]
			var b := Q[I[i + 1]]
			var c := Q[I[i + 2]]
			if minf(a.length_squared(), minf(b.length_squared(), c.length_squared())) > 40.:
				continue
			var hit = Geometry3D.ray_intersects_triangle(Vector3(0, 4, 0), Vector3.DOWN, a, b, c)
			if hit != null and hit.y > -4.:
				now[i] = hit.y - .3
			var m := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / .18), 2, 24)
			if minf(a.y, minf(b.y, c.y)) > 1.35 or maxf(a.y, maxf(b.y, c.y)) < -3.:
				continue
			if minf(a.x, minf(b.x, c.x)) > rad or maxf(a.x, maxf(b.x, c.x)) < -rad or minf(a.z, minf(b.z, c.z)) > rad or maxf(a.z, maxf(b.z, c.z)) < -rad:
				continue
			for h in (m + 1) * (m + 1): # a point at least every 18 cm: the wing skin is made of large pieces
				var ka := h / (m + 1)
				var kb := h % (m + 1)
				if ka + kb > m:
					continue
				var q := a + (b - a) * (float(ka) / m) + (c - a) * (float(kb) / m)
				if q.x * q.x + q.z * q.z < rad * rad and q.y < 1.35 and q.y > -3.:
					if q.y > .04:
						n0 += 1
						worst = maxf(worst, q.y)
						part = BI[I[i] * 4]
					if q.y < .8:
						top = maxf(top, q.y)
		# thin skin can pass between two frames: the same patch above the rider, then below (or the other way)
		for i: int in now:
			for w: int in over:
				if absi(w - i) <= 36 and over[w] * now[i] < 0. and absf(over[w] - now[i]) < 2.5:
					through += 1
					print("   passes through: %.2f -> %.2f m at %.2f s, %s" % [over[w], now[i], t, D.sk.get_bone_name(BI[I[i] * 4])])
					break
		over = now
		if n0:
			var at: String = "leap" if G.P.ride and t < G.E.span + .05 else ("ride" if G.P.ride else "leave")
			inside[at] = inside.get(at, 0) + 1
			if inside[at] == 1:
				print("   first overlap: %s at %.2f s, %s" % [at, t, D.sk.get_bone_name(part)])
		if G.P.ride and t > G.E.span + .2:
			gaps.append(-top)
	gaps.sort()
	print("%s: %d frames looked at, overlaps %s, deepest %.2f m, gap under the ring %.2f..%.2f m, largest jerk against the dragon %.2f m at %.2f s" % [kind, frames, inside, worst, gaps[0], gaps[-1], jump, jt])
	ok(inside.is_empty(), kind + " stays out of the ring and its rider")
	ok(through == 0, kind + " never sweeps through the rider")
	ok(gaps[0] > -.05 and gaps[-1] < .30, kind + " carries the ring on its back")
	ok(jump < .15, kind + " goes up and rides without a jerk (%.2f m)" % jump)
	Save.d = before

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

## Every kind of screen: small and tall phones, folded and unfolded, tablets both ways. Nothing sticks out, everything can be pressed, and the rider is in the picture.
func screens() -> void:
	Save.d.seen = true
	Save.d.age = maxi(int(Save.d.get("age", 0)), 0)
	var win := get_window()
	var G: Node3D = load("res://scenes/main.tscn").instantiate()
	add_child(G)
	await wait(.2)
	for z: Vector2i in [Vector2i(480, 800), Vector2i(720, 1280), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1536, 2048), Vector2i(1200, 1920), Vector2i(2208, 1840), Vector2i(1840, 2208), Vector2i(2560, 1600), Vector2i(1080, 1100)]:
		win.size = z
		await wait(.1)
		var R := get_viewport().get_visible_rect()
		var tag := "%dx%d" % [z.x, z.y]
		ok(absf(R.size.x / R.size.y - float(z.x) / z.y) < .01, tag + " fills the window")
		for page: Array in [["menu", G.U.menu_open], ["goals", G.U.goals], ["rider", G.U.locker.bind(0)], ["tube", G.U.locker.bind(1)], ["upgrades", G.U.upgrades], ["settings", G.U.settings], ["privacy", G.U.privacy], ["wipe", G.U.wipe_ask], ["age", G.U.age_open], ["result", G.U.over_open.bind("wall", true)]]:
			G.U.menu_open()
			page[1].call()
			await get_tree().process_frame
			await get_tree().process_frame
			var top: Control = G.U.sheet if G.U.sheet else G.U.menu
			var wide := 0.
			for b: Button in top.find_children("*", "Button", true, false):
				if b.is_visible_in_tree():
					var q := b.get_global_rect()
					ok(R.grow(1.).encloses(q), "%s %s: %s inside the screen" % [tag, page[0], b.text])
					wide = maxf(wide, q.size.x)
			for l: Label in top.find_children("*", "Label", true, false):
				if l.is_visible_in_tree() and l.text != "":
					ok(R.grow(1.).encloses(l.get_global_rect()), "%s %s: text %s inside the screen" % [tag, page[0], l.text.left(20)])
			ok(wide < 1100., "%s %s: a column, not a band (%d)" % [tag, page[0], wide])
		G.U.menu_open()
		await get_tree().process_frame
		for run in [false, true]:
			if run:
				G.P.god = true
				G.start()
				await wait(2.5)
			var C: Camera3D = G.C
			for e in [Vector3(0, 0, 0), Vector3(0, 1.1, 0), Vector3(.7, .1, 0), Vector3(-.7, .1, 0)]:
				var p := C.unproject_position(G.P.position + e) / R.size
				ok(p.x > .02 and p.x < .98 and p.y > .1 and p.y < .97, "%s: the rider is in the picture %s" % [tag, p])
			if run:
				for q: Control in G.U.hud.find_children("*", "Button", true, false):
					if q.is_visible_in_tree():
						ok(R.grow(1.).encloses(q.get_global_rect()), tag + ": pause button inside the screen")
				G.to_menu()
				await wait(.1)
	# steering answers a finger the same way on every screen that is at least as wide as a phone
	win.size = Vector2i(2560, 1600)
	await wait(.1)
	ok(absf(G.I.reach() - get_viewport().get_visible_rect().size.y * .5625) < 1., "a finger moves as far on a tablet as on a phone")
	# the picture phones without Vulkan get
	var pbr := (load("res://shaders/pbr.gdshader") as Shader).code
	ok("OLD_GL" in pbr and "LNG(texture(tc" in pbr, "shaders are built for both renderers")
	ok(Mats.m.plaster.get_shader_parameter("grey") == 1. and Mats.m.signs.get_shader_parameter("grey") != 1., "single-channel pictures are marked")
