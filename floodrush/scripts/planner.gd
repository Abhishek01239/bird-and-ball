class_name Planner extends RefCounted
## Chains sections by rules: each piece leaves the water, height and width the next one expects, repeats are spaced out, difficulty rises with distance.
const ZONES := ["ROOFTOPS", "THE UNDERCROFT", "SPRING MELT", "IRONWORKS", "FROST VALLEY", "RED CANYON", "TIDE ISLES", "ALIEN REACH", "EMBER FIELDS", "WHITE PASS", "IRON LINE", "DUNE SEA"]
const SUB := ["Flooded old town", "Storm drains below the city", "Mountain rapids", "Abandoned mill district", "Frozen farmland", "Desert river gorge", "Open ocean", "Another world's water", "Volcanic hot springs", "Avalanche country", "Flooded railway", "Storm season in the desert"]
const FL := {2: "river", 3: "conc", 4: "frost", 5: "canyon", 6: "tide", 7: "xeno", 8: "ember", 9: "frost", 10: "rail", 11: "canyon"}
const TOUR := [9, 6, 10, 2, 11, 8, 1, 7, 5, 4, 3]
const STORM := {9: "avalanche", 10: "train", 11: "sandstorm"} ## worlds ruled by one long event
## what lives where: [encounter, species]; the first entry is met first
const LIFE := {0: [["dragon", "storm"], ["dragon", "fire"]], 2: [["stalker", "forest_stalker"], ["dragon", "elder"], ["colossus", "moss_colossus"]], 3: [["dragon", "fire"], ["meteors", ""]], 4: [["colossus", "frost_colossus"], ["dragon", "ice"], ["stalker", "frost_stalker"]], 5: [["strike", "sand_worm"], ["colossus", "dune_colossus"], ["dragon", "storm"]], 6: [["whale", ""], ["strike", "sea_serpent"]], 7: [["jelly", ""], ["dragon", "aurora"], ["colossus", "void_colossus"]], 8: [["dragon", "fire"], ["strike", "ember_worm"], ["meteors", ""]], 11: [["strike", "sand_worm"]]}
const CLEAR := {dragon = 250, colossus = 200, whale = 200, jelly = 170, strike = 230, stalker = 230, meteors = 220} ## metres of open water each needs
const SKY := {dragon = 350, whale = 330, jelly = 260} ## and open sky after it, for the ride
const BOSS := {2: "tyrant", 5: "tyrant", 6: "leviathan", 7: "tyrant", 8: "tyrant"} ## open water wide enough for a boss chase
const BOSS_FIRST := 1500. ## metres before the first, and between two
const BOSS_GAP := 2600.
var boss_at := BOSS_FIRST
var boss_left := 0 ## metres of open water still to lay for the chase; it is cut short when the chase ends
var events: Array = [] ## [s, kind, species]
var met := {} ## zone -> how many of its encounters have been used
var here := 0 ## encounters in this visit
var sky := 0. ## metres that must stay in the open
var tour := 0
var force_ev := ""
var W: WorldGen
var r: RandomNumberGenerator
var zone := 0
var zs := 0.
var bag: Array = []
var last := ""
var visits := 0
var force := ""
var force_zone := -1
var thru := 1 ## railway: the track kept clear for running trains
var stormy := false
var marks: Array = [] ## [s, zone]

func reset(w: WorldGen) -> void:
	W = w
	r = W.rng
	zone = maxi(force_zone, 0)
	zs = 0.
	bag = []
	last = ""
	visits = 0
	marks = [[0, zone]]
	events = []
	met = {}
	here = 0
	stormy = false
	boss_at = BOSS_FIRST
	boss_left = 0
	sky = 0.
	tour = maxi(TOUR.find(zone) + 1, 0)
	pw = 8.
	pg = 0.
	if zone == 0:
		_roof(46, {tpl = "open"})
	else:
		_enter(zone)

func dif() -> float:
	return clampf((W.T.end() - 150.) / 4200., 0., 1.)

func turn(m: float) -> float:
	var a := W.T.A[-1]
	var t := r.randf_range(.35, 1.) * m * (1. if r.randf() < .5 else -1.)
	if absf(a + t) > .9:
		t = -signf(a) * absf(t)
	return t

func put(kind: String, L: int, drop: float, tr := 0., o := {}, prof := "") -> WorldGen.Sec:
	var d := dif()
	o.merge({zone = zone, dif = d})
	if not o.has("v"):
		o.v = 16.5 + 6.5 * d
	var f := func(_t: float) -> float: return -drop
	match prof:
		"ease":
			f = func(t: float) -> float: return -drop * PI * .5 * sin(PI * t)
		"late":
			f = func(t: float) -> float: return -drop * (0. if t < .45 else 1. / .55)
	if prof == "gap":
		var a: float = o.opt.a
		var b: float = o.opt.b
		f = func(t: float) -> float: return -drop * L / (b - a) if t * L > a and t * L < b else 0.
	zs += L
	sky -= L
	last = kind
	return W.add(kind, L, f, tr, o)

func next() -> void:
	if boss_left > 0:
		_chase()
		return
	if zone >= 9:
		_storm()
		return
	if zone == 0 and force != "" and zs > 40.:
		call("_" + force)
		return
	if sky <= 0. and BOSS.has(zone) and zs > 105. and (W.T.end() > boss_at or force_ev.begins_with("boss")):
		_boss()
		return
	if sky > 0.:
		call("_" + {0: ["roof", "gap", "roof", "ridge"], 2: ["river", "bridge"], 3: ["canal"], 4: ["valley", "river"], 5: ["river", "falls"], 6: ["sea"], 7: ["river", "falls"], 8: ["river", "falls"]}[zone][r.randi() % 99 % {0: 4, 2: 2, 3: 1, 4: 2, 5: 2, 6: 1, 7: 2, 8: 2}[zone]])
		return
	if zs > 720.:
		_leave()
		return
	if zone != 1 and here < 2 and zs > [110., 520.][here] and (here == 0 or zs < 640.):
		_arena()
		return
	if bag.is_empty():
		match zone:
			0:
				bag = ["roof", "gap", "roof", "ridge", "roof", "gap", "roof", "house", "roof", "gap", "roof", "passage", "roof", "street", "roof", "gap", "roof", "house"]
				if r.randf() < .5:
					bag = ["ridge", "roof", "gap", "roof", "house", "roof", "gap", "roof", "street", "roof", "gap", "roof", "passage", "roof", "gap", "roof", "house"]
			1:
				bag = ["tunnel", "cistern", "drop", "tunnel", "fork", "drain", "cistern", "tunnel", "drop"]
			2:
				bag = ["river", "gorge", "falls", "river", "bridge", "falls", "gorge", "river", "falls"]
			3:
				bag = ["canal", "hall", "bigpipe", "canal", "mill", "hall", "canal", "bigpipe"]
			4:
				bag = ["valley", "barn", "valley", "falls", "valley", "barn", "gorge"]
			5, 7:
				bag = ["river", "gorge", "falls", "arch", "river", "gorge", "falls"]
			6:
				bag = ["sea", "seaarch", "sea"]
			8:
				bag = ["river", "arch", "falls", "gorge", "river", "falls"]
	call("_" + bag.pop_front())

## worlds built around one disaster: an empty stretch to see it coming, then the chase to the way out
func _storm() -> void:
	if zone == 11 and here == 0 and not stormy:
		_arena()
		return
	if not stormy:
		stormy = true
		zs = 0.
		events.append([float(W.T.end()) + 2., STORM[zone], ""])
		match zone:
			9:
				wild("slope", 58, 8., 9., {depth = .7, flow = "frost", v = 18., opt = {empty = true}}, turn(.2))
			10:
				_track("line", 48, {empty = true})
			11:
				wild("dunes", 58, 3., 9.5, {depth = .6, flow = "canyon", v = 18., opt = {empty = true}}, turn(.2))
		return
	if zs > (820. if zone == 10 else 640.):
		_leave()
		return
	if bag.is_empty():
		match zone:
			9:
				bag = ["slope", "narrows", "split", "slope", "icefall", "slope", "narrows", "split"]
			10:
				bag = ["line", "station", "trestle", "line", "railtunnel", "line", "crossing", "line", "station", "line"]
			11:
				bag = ["dunes", "ruins", "pillars", "dunes", "sandgorge", "ruins", "dunes", "pillars"]
	call("_" + bag.pop_front())

func _slope() -> void:
	wild("slope", r.randi_range(66, 80), 9., r.randf_range(8.4, 9.6), {depth = .7, flow = "frost", v = 18.5 + 4. * dif()}, turn(.6))

func _narrows() -> void:
	wild("narrows", 66, 8., 6., {depth = .7, flow = "frost", v = 18. + 4. * dif(), opt = {g = .9}}, turn(.45))

func _split() -> void:
	wild("split", 70, 7., 9.6, {depth = .7, flow = "frost", v = 18.5 + 4. * dif()}, turn(.2))

func _icefall() -> void:
	_open(wild("falls", 66, r.randf_range(8., 11.), 10., {depth = .7, flow = "frost", v = 19., opt = {a = 16., b = 25., g = .4}}, 0., "gap"))

func _track(kind: String, L: int, o := {}, tr := 0.) -> void:
	o.thru = thru
	wild(kind, L, 1.2, 8.6, {depth = .10, flow = "rail", v = 17.5 + 5. * dif(), opt = o}, tr)

func _line() -> void:
	_track("line", r.randi_range(74, 92), {}, turn(.4))

func _station() -> void:
	_track("station", 80)

func _crossing() -> void:
	_track("crossing", 56, {mid = float(W.T.end()) + 34.})

func _trestle() -> void:
	_track("trestle", 70)

func _railtunnel() -> void:
	pw = 8.6
	put("railtunnel", 60, 1., turn(.2), {hw0 = 8.6, hw1 = 8.6, depth = .10, flow = "rail", v = 18.5 + 5. * dif(), dark = .85, sky0 = .12, sky1 = .12, ceil = 7.8, opt = {thru = thru}})

func _dunes() -> void:
	wild("dunes", r.randi_range(66, 80), 3., r.randf_range(8.6, 10.), {depth = .6, flow = "canyon", v = 18. + 4.5 * dif()}, turn(.6))

func _ruins() -> void:
	wild("ruins", 76, 2.5, 9., {depth = .6, flow = "canyon", v = 18. + 4. * dif()}, turn(.2))

func _pillars() -> void:
	wild("pillars", 72, 3., 9., {depth = .6, flow = "canyon", v = 18. + 4.5 * dif()}, turn(.4))

func _sandgorge() -> void:
	wild("gorge", 70, 6., 7.2, {depth = .7, flow = "canyon", v = 19. + 4. * dif(), opt = {g = .9}}, turn(.5))

func _leave() -> void:
	bag = []
	var from := zone
	visits += 1
	var to: int
	if from in [0, 1]:
		to = TOUR[tour % TOUR.size()]
		tour += 1
		if to == 1 and from == 1:
			to = TOUR[tour % TOUR.size()]
			tour += 1
	else:
		# every third world the route climbs back to the city
		to = 0 if visits % 4 == 3 else TOUR[tour % TOUR.size()]
		tour += 0 if to == 0 else 1
	if from == 6:
		wild("mouth", 60, 1., 8., {depth = .9, flow = "tide", opt = {rise = 1.}})
	here = 0
	sky = 0.
	if from == 0:
		_house_in()
		put("pipe", 60, 11., turn(.5), {shape = "pipe", R = 3.6, ceil = 6.8, hw0 = 3.4, hw1 = 3.4, dark = 1., sky0 = .05, sky1 = .05, flow = "sewer", v = 21., depth = .06})
	elif from != 1:
		put("pipe", 56, 8., turn(.5), {zone = 1, opt = {portal = "conc" if from == 3 else ZoneFar.BK[from].soft, face = "rock" if from == 3 else ZoneFar.BK[from].rock}, shape = "pipe", R = 3.6, ceil = 6.8, hw0 = 3.4, hw1 = 3.4, dark = 1., sky0 = .05, sky1 = .05, flow = "sewer", v = 21., depth = .06})
	zone = to
	zs = 0.
	marks.append([W.T.end() - (0 if to == 1 else 22), zone])
	_enter(to)

func _enter(z: int) -> void:
	stormy = false
	thru = 1 if r.randf() < .5 else (0 if r.randf() < .5 else 2)
	match z:
		0:
			_roof(50, {tpl = "open"})
		1:
			_tunnel()
		2:
			pw = 6.
			wild("outfall", 30, 2., 8.5, {depth = .6, flow = "river"})
		3:
			pw = 6.
			wild("outfall", 26, 2., 7.5, {depth = .6, flow = "conc"})
		4:
			pw = 6.
			wild("outfall", 30, 2., 10., {depth = .5, flow = "frost"})
		_:
			pw = 6.
			wild("outfall", 30, 2., 9., {depth = .8, flow = FL[z]})
			if z == 10:
				pw = 6.
			if z == 6:
				wild("mouth", 60, 1., 10., {depth = .9, flow = "tide", opt = {rise = -1.}})

var pw := 8. ## width the previous open section ended with
func wild(kind: String, L: int, drop: float, hw: float, o := {}, tr := 0., prof := "") -> WorldGen.Sec:
	o.hw0 = pw
	o.hw1 = hw
	pw = hw
	if not o.has("opt"):
		o.opt = {}
	o.opt.g0 = pg
	o.opt.merge({g = 0.})
	pg = o.opt.g
	return put(kind, L, drop, tr, o, prof)
var pg := 0. ## how gorge-like the banks were at the last joint

## open water where something large is waiting
func _arena() -> void:
	var L: Array = LIFE[zone]
	var k: int = met.get(zone, 0)
	met[zone] = k + 1
	here += 1
	var e: Array = L[k % L.size()]
	if force_ev != "":
		var q := (force_ev + ":").split(":")
		e = [q[0], q[1]]
	events.append([float(W.T.end()) + 4., e[0], e[1]])
	var n := int(CLEAR[e[0]])
	bag = []
	while n > 0:
		var l := mini(maxi(n, 40), 64)
		n -= l
		match zone:
			0:
				_roof(l, {tpl = "clear"})
			6:
				_sea(l, true)
			_:
				wild("reach", l, 2.2, 10., {depth = .8 if zone < 11 else .6, flow = FL[zone], v = 17.5 + 4. * dif(), opt = {bare = e[0] in ["colossus", "strike"]}}, turn(.28))
	sky = SKY.get(e[0], 0.)

## the boss chase: bare open water for as long as it lasts
func _boss() -> void:
	boss_at = INF
	boss_left = 1700
	here = 2
	bag = []
	var k: String = BOSS[zone]
	if force_ev.begins_with("boss:") and force_ev.length() > 5:
		k = force_ev.substr(5)
	events.append([float(W.T.end()) + 4., "boss", k])
	force_ev = ""
	_chase()

## the chase is over: the world goes on, and the next one is a good way off
func boss_end(s: float) -> void:
	boss_left = 0
	boss_at = s + BOSS_GAP

func _chase() -> void:
	var l := 60
	boss_left = maxi(0, boss_left - l)
	if zone == 6:
		_sea(l, true)
	else:
		wild("reach", l, 2.2, 10., {depth = .8, flow = FL[zone], v = 18.5 + 4. * dif(), opt = {bare = true}}, turn(.24))

func _sea(L := 0, calm := false) -> void:
	put("sea", L if L > 0 else r.randi_range(64, 80), .5, 0. if calm else turn(.3), {hw0 = 10., hw1 = 10., depth = .9, flow = "tide", v = 18. + 5. * dif(), opt = {sea = true, calm = calm}})
	pw = 10.

func _seaarch() -> void:
	put("sea", 80, .5, 0., {hw0 = 10., hw1 = 10., depth = .9, flow = "tide", v = 19. + 5. * dif(), opt = {sea = true, arch = true}})
	pw = 10.

func _arch() -> void:
	wild("arch", 70, 4., 9., {depth = .8, flow = FL[zone], v = 18. + 5. * dif()}, turn(.15))

# ---- mountain
func _river() -> void:
	wild("river", r.randi_range(64, 84), 5., r.randf_range(8., 10.), {depth = .8, flow = FL[zone], v = 18. + 5. * dif()}, turn(.7))

func _gorge() -> void:
	wild("gorge", r.randi_range(70, 90), 9., 6.6, {depth = .8, flow = FL[zone], v = 20. + 5. * dif(), opt = {g = 1.}}, turn(.8))

func _falls() -> void:
	var d := r.randf_range(8., 12.)
	_open(wild("falls", 66, d, 10., {depth = .8, flow = FL[zone], v = 19., opt = {a = 16., b = 25., g = .45}}, 0., "gap"))

func _bridge() -> void:
	wild("bridge", 60, 3., 8.5, {depth = .8, flow = "river", v = 18. + 4. * dif()}, turn(.2))

# ---- ironworks
func _canal() -> void:
	wild("canal", r.randi_range(70, 90), 2., 7.5, {depth = .9, flow = "conc", v = 17. + 5. * dif()}, turn(.6))

func _hall() -> void:
	put("hall", 78, 1.5, 0., {hw0 = 12., hw1 = 12., depth = .7, flow = "conc", dark = .75, sky0 = .3, sky1 = .3, ceil = 9., v = 16. + 5. * dif()})
	pw = 7.5

func _bigpipe() -> void:
	put("pipe", 60, 9., turn(.6), {shape = "pipe", R = 4.2, ceil = 8., hw0 = 4., hw1 = 4., dark = 1., sky0 = .06, sky1 = .06, flow = "rust", v = 23., depth = .06, opt = {portal = "conc"}})
	pw = 6.
	wild("outfall", 24, 1.5, 7.5, {depth = .7, flow = "conc"})

func _mill() -> void:
	_open(wild("mill", 62, 5., 8., {depth = .7, flow = "conc", v = 18., opt = {a = 30., b = 37.}}, 0., "gap"))

# ---- frost
func _valley() -> void:
	wild("valley", r.randi_range(66, 86), 4., r.randf_range(9.5, 11.), {depth = .5 if r.randf() < .5 else .05, flow = "frost", v = 18. + 5. * dif()}, turn(.6))
	if W.secs[-1].depth < .1:
		W.secs[-1].flow = "ice"

func _barn() -> void:
	wild("valley", 24, 1., 9.5, {depth = .05, flow = "ice", opt = {empty = true}})
	put("barn", 30, .6, 0., {hw0 = 5.4, hw1 = 5.4, depth = .05, flow = "ice", dark = .6, sky0 = .45, sky1 = .45, ceil = 6.})

# ---- city
func _roof(L := 0, o := {}) -> void:
	if L == 0:
		L = r.randi_range(50, 66)
	if not o.has("tpl"):
		var t := ["stacks", "hatches", "walls", "yard", "plant"]
		t.erase(W.get_meta("lt", ""))
		o.tpl = t[r.randi() % t.size()]
	W.set_meta("lt", o.tpl)
	put("roof", L, .9, turn(.34) if o.tpl != "open" else 0., {opt = o})

func _ridge() -> void:
	put("ridge", 34, .3, 0., {shape = "ridge", hgt = r.randf_range(2.6, 3.4), flow = "lead", v = 21. + 5. * dif()})

func _gap() -> void:
	var g := 8. + roundf(7. * dif() * r.randf())
	_open(put("gap", 38, 3.8 + dif() * 1.8, 0., {opt = {a = 14., b = 14. + g}}, "gap"))

func _open(s: WorldGen.Sec) -> void:
	s.g0 = s.s0 + s.opt.a
	s.g1 = s.s0 + s.opt.b
	s.falls.append(s.g0 + 2.)

func _passage() -> void:
	put("passage", 26, .5, 0., {hw0 = 4.6, hw1 = 4.6, dark = 1., sky0 = .5, sky1 = .5, ceil = 4.4})

func _house_in() -> void:
	put("room", 19, .2, 0., {hw0 = 5.6, hw1 = 5.6, dark = 1., sky0 = .22, sky1 = .22, flow = "tile", depth = .05, v = 17., ceil = 3.9})

func _house() -> void:
	_house_in()
	var L := r.randi_range(40, 58)
	put("pipe", L, L * .17, turn(.45), {shape = "pipe", R = 3.4, ceil = 6.5, hw0 = 3.2, hw1 = 3.2, dark = 1., sky0 = .05, sky1 = .05, flow = "sewer", v = 21., depth = .05})
	put("half", 40, 5.5, 0., {shape = "half", R = 5.6, hw0 = 5.3, hw1 = 5.3, eout = 14., flow = "conc", v = 21., depth = .04})

func _street() -> void:
	put("chute", 42, 11., 0., {hw0 = 8., hw1 = 8.6, v = 19., depth = .06, flow = "slab"}, "ease")
	put("street", r.randi_range(80, 110), 1.4, turn(.5), {hw0 = 8.6, hw1 = 8.6, depth = .95, flow = "street", v = 15. + 5. * dif()})
	_open(put("weir", 32, 4.2, 0., {hw0 = 8.6, hw1 = 12., depth = .25, v = 20., opt = {a = 13., b = 20.}}, "gap"))

# ---- drains
const DARKS := {dark = 1., sky0 = .02, sky1 = .02, flow = "sewer"}
func _d(o: Dictionary) -> Dictionary:
	o.merge(DARKS)
	return o

func _tunnel() -> void:
	put("tunnel", r.randi_range(50, 70), 2.4, turn(.55), _d({ceil = 4.9, hw0 = 4.8, hw1 = 4.8, depth = .5, v = 18. + 5. * dif()}))

func _fork() -> void:
	put("fork", 62, 3., 0., _d({ceil = 4.7, hw0 = 8.4, hw1 = 8.4, depth = .5, v = 18. + 4. * dif()}))

func _cistern() -> void:
	put("cistern", 66, 1.2, 0., _d({ceil = 8., hw0 = 13., hw1 = 13., depth = .9, v = 15. + 5. * dif(), flow = "cave"}))

func _drain() -> void:
	put("pipe", 54, 8., turn(.6), _d({shape = "pipe", R = 4., ceil = 7.6, hw0 = 3.8, hw1 = 3.8, v = 23., depth = .06}))

func _drop() -> void:
	_open(put("drop", 58, 9., 0., _d({ceil = 5., hw0 = 6., hw1 = 6., depth = .6, v = 18., opt = {a = 14., b = 28.}}), "gap"))
