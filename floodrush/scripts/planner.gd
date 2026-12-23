class_name Planner extends RefCounted
## Chains sections by rules: each piece leaves the water, height and width the next one expects, repeats are spaced out, difficulty rises with distance.
const ZONES := ["ROOFTOPS", "THE UNDERCROFT", "SPRING MELT", "IRONWORKS", "FROST VALLEY"]
const SUB := ["Flooded old town", "Storm drains below the city", "Mountain rapids", "Abandoned mill district", "Frozen farmland"]
var W: WorldGen
var r: RandomNumberGenerator
var zone := 0
var zs := 0.
var bag: Array = []
var last := ""
var visits := 0
var force := ""
var force_zone := -1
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
	last = kind
	return W.add(kind, L, f, tr, o)

func next() -> void:
	if zone == 0 and force != "" and zs > 40.:
		call("_" + force)
		return
	if zs > (780. if zone in [0] else 520.) + visits * 25.:
		_leave()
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
	call("_" + bag.pop_front())

func _leave() -> void:
	bag = []
	var from := zone
	visits += 1
	var to: int
	if from == 0:
		to = 1
	elif from == 1:
		to = [2, 3, 4][(visits / 2 + r.randi() % 2) % 3] if visits > 2 else 2
		if to == int(W.get_meta("lz", -1)):
			to = [2, 3, 4][(to - 1) % 3]
		W.set_meta("lz", to)
	else:
		to = 0
	if from == 0:
		_house_in()
		put("pipe", 60, 11., turn(.5), {shape = "pipe", R = 3.6, ceil = 6.8, hw0 = 3.4, hw1 = 3.4, dark = 1., sky0 = .05, sky1 = .05, flow = "sewer", v = 21., depth = .06})
	elif from != 1:
		put("pipe", 56, 8., turn(.5), {zone = 1, opt = {portal = ["", "", "rock", "conc", "snow"][from]}, shape = "pipe", R = 3.6, ceil = 6.8, hw0 = 3.4, hw1 = 3.4, dark = 1., sky0 = .05, sky1 = .05, flow = "sewer", v = 21., depth = .06})
	zone = to
	zs = 0.
	marks.append([W.T.end() - (0 if to == 1 else 22), zone])
	_enter(to)

func _enter(z: int) -> void:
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

# ---- mountain
func _river() -> void:
	wild("river", r.randi_range(64, 84), 5., r.randf_range(8., 10.), {depth = .8, flow = "river", v = 18. + 5. * dif()}, turn(.7))

func _gorge() -> void:
	wild("gorge", r.randi_range(70, 90), 9., 6.6, {depth = .8, flow = "river" if zone == 2 else "frost", v = 20. + 5. * dif(), opt = {g = 1.}}, turn(.8))

func _falls() -> void:
	var d := r.randf_range(8., 12.)
	_open(wild("falls", 66, d, 10., {depth = .8, flow = "river" if zone == 2 else "frost", v = 19., opt = {a = 16., b = 25., g = .45}}, 0., "gap"))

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
