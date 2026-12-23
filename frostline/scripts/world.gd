class_name World extends Node3D
## Endless procedural world. A planner writes "beats" (obstacle patterns, routes, bridges, events) ahead of the
## player; worker threads turn 60 m chunks of that plan into terrain; distant chunks are recycled.
const CHUNK := 60.0
const ROW := 3.0
const XS: Array[float] = [-190., -160., -134., -112., -94., -79., -66., -55., -46., -38.5, -32., -27., -23., -19.5, -16.5, -14., -12., -10.5, -9.2, -8.4, -7., -4., 0., 4., 7., 8.4, 9.2, 10.5, 12., 14., 16.5, 19.5, 23., 27., 32., 38.5, 46., 55., 66., 79., 94., 112., 134., 160., 190.]
const WL: Array[float] = [-1.0, 0, -2.6, 0, -3., 0, -3.2]
## ground cover: only drawn in the chunks around the rider
const SMALL := ["fern", "herb", "grass", "tallgrass", "drygrass", "bush", "mushroom", "twigs", "rooibos", "xfern", "xgrass", "bench", "ubox"]
const SLOTS: Array[float] = [-6., -3., 0., 3., 6.]
const BLEND := 170.0

class Ob:
	var s := 0.0
	var x := 0.0
	var hw := 1.2
	var hl := .6
	var bot := 0.0
	var top := 1.2
	var key := ""
	var vi := 0
	var scale := 1.0
	var yaw := 0.0
	var vs := 0.0
	var vx := 0.0
	var lift := 0.0
	var node: MeshInstance3D
	var live := true
	var fit := Vector2.ZERO
	var solid := true
	var deadly := false
	var passed := false
	var kind := ""
	var armed := true

class Seg:
	var b := 0
	var look := ""
	var s0 := 0.0
	var s1 := 0.0

## bridge over a chasm
class Span:
	var s0 := 0.0
	var s1 := 0.0
	var b := 0
	var fall: Array[int] = []
	var drop: Array[float] = []
	var nodes: Array = []
	var warned := false

## elevated surface: ramp or deck
class Surf:
	var s0 := 0.0
	var s1 := 0.0
	var x := 0.0
	var hw := 2.5
	var h := 0.0
	var ramp := false

class Rail:
	var s0 := 0.0
	var s1 := 0.0
	var x := 0.0
	var h := 2.0
	var h1 := 2.0

class Wall:
	var s0 := 0.0
	var s1 := 0.0
	var side := 1

class Pick:
	var s := 0.0
	var x := 0.0
	var h := 1.0
	var kind := 0
	var node: MeshInstance3D

class Ev:
	var kind := ""
	var s0 := 0.0
	var s1 := 0.0
	var b := 0
	var started := false

class Chunk:
	var i := 0
	var root: Node3D
	var near := -1
	var sets := []
	var task := -1
	var data := {}
	var ready := false

var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var fine := FastNoiseLite.new()
var seed_v := 0
var ph := [0., 0., 0., 0.]
var segs: Array[Seg] = []
var spans: Array[Span] = []
## Chunk builders on worker threads read segs/spans while the main thread replaces them.
## The arrays are copy-on-write; the lock only guards swapping and picking up the reference.
var path_lock := Mutex.new()
var surfs: Array[Surf] = []
var rails: Array[Rail] = []
var walls: Array[Wall] = []
var obs: Array[Ob] = []
var picks: Array[Pick] = []
var events: Array[Ev] = []
## planned but not yet visible
var pending_obs: Array[Ob] = []
var pending_picks: Array[Pick] = []
var chunks := {}
var plan_s := 0.0
var next_event := 0.0
var recent_biomes: Array[int] = []
var recent_beats: Array[String] = []
var recent_events: Array[String] = []
var recent_arch: Array[String] = []
## (x, s) floating origin
var safe := 2
var origin := Vector2.ZERO
var pool: Array[MeshInstance3D] = []
var ahead := 7
var density := 1.0
var lod := 2
var prop_shadows := true
var terrain_mats := {}
var water_mats := {}
var player_s := 0.0
var forced_event := ""
var forced_look := ""
var recent_looks: Array[String] = []
var forced_biome := -1
var bot_hint := 99.0

func setup(sd: int, start_biome := 0) -> void:
	seed_v = sd
	rng.seed = sd
	noise.seed = sd
	noise.frequency = .011
	noise.fractal_octaves = 3
	fine.seed = sd + 9
	fine.frequency = .05
	fine.fractal_octaves = 2
	for i in 4:
		ph[i] = rng.randf() * TAU
	origin = Vector2.ZERO
	plan_s = 100.0
	next_event = 300.0
	_add_seg(start_biome, 0.0)
	update(0.0, true)

func clear_world() -> void:
	recent_looks.clear()
	for k in chunks:
		var c: Chunk = chunks[k]
		if c.task >= 0:
			WorkerThreadPool.wait_for_task_completion(c.task)
		if c.root:
			c.root.queue_free()
	for o in obs:
		_free_node(o)
	for p in picks:
		if p.node:
			_recycle(p.node)
	for sp in spans:
		for n in sp.nodes:
			if is_instance_valid(n):
				n.queue_free()
	chunks.clear()
	path_lock.lock()
	segs = []
	spans = []
	path_lock.unlock()
	surfs.clear()
	rails.clear()
	walls.clear()
	obs.clear()
	picks.clear()
	events.clear()
	pending_obs.clear()
	pending_picks.clear()
	recent_biomes.clear()
	recent_beats.clear()
	recent_events.clear()

# ---------------------------------------------------------------- path & terrain (pure functions, thread-safe)
func X(s: float) -> float:
	var k := smoothstep(0., 500., s)
	return k * (58. * sin(s / 330. + ph[0]) + 24. * sin(s / 141. + ph[1]) - 58. * sin(ph[0]) - 24. * sin(ph[1]))

func Y(s: float) -> float:
	var t := biome_at(s)
	var amp: float = lerpf(Biomes.D[t[0]].yamp, Biomes.D[t[1]].yamp, t[2])
	return amp * smoothstep(20., 300., s) * (9. * sin(s / 175. + ph[2]) + 3.6 * sin(s / 67. + ph[3]))

func _segs() -> Array[Seg]:
	path_lock.lock()
	var r := segs
	path_lock.unlock()
	return r

func _spans() -> Array[Span]:
	path_lock.lock()
	var r := spans
	path_lock.unlock()
	return r

func biome_at(s: float) -> Array:
	var sg := _segs()
	var n := sg.size()
	for i in range(n - 1, -1, -1):
		var g := sg[i]
		if s >= g.s0 or i == 0:
			if i + 1 < n and s > g.s1 - BLEND:
				return [g.b, sg[i + 1].b, smoothstep(0., 1., (s - g.s1 + BLEND) / BLEND)]
			return [g.b, g.b, 0.0]
	return [0, 0, 0.0]

## time of day / weather names around s, blended exactly like the biome
func look_at_s(s: float) -> Array:
	var sg := _segs()
	for i in range(sg.size() - 1, -1, -1):
		if s >= sg[i].s0 or i == 0:
			return [sg[i].look, sg[i + 1].look if i + 1 < sg.size() and s > sg[i].s1 - BLEND else sg[i].look]
	return ["noon", "noon"]

func _pick_look(b: int) -> String:
	if forced_look != "":
		return forced_look
	var o: Array = Looks.OF[b]
	if segs.is_empty():
		return o[0]
	return _pick_fresh(o, recent_looks, 5)

func biome_id(s: float) -> int:
	var t := biome_at(s)
	return t[1] if t[2] > .5 else t[0]

func chasm(s: float) -> float:
	for sp in _spans():
		if s > sp.s0 - 14. and s < sp.s1 + 14.:
			return smoothstep(-14., 0., s - sp.s0) * smoothstep(14., 0., s - sp.s1)
	return 0.0

func span_at(s: float) -> Span:
	for sp in _spans():
		if s >= sp.s0 and s < sp.s1:
			return sp
	return null

func side_h(b: int, s: float, x: float) -> float:
	var ax := absf(x)
	var a := maxf(0., ax - 9.)
	var bank := .0 if b == Biomes.CITY or b == Biomes.OCEAN else pow(clampf(ax - 6.2, 0., 3.5), 2.) * .1
	if a <= 0.:
		return bank
	var n := noise.get_noise_2d(s, x * 1.3)
	var f := fine.get_noise_2d(s, x)
	var e := smoothstep(0., 14., a)
	match b:
		Biomes.FROZEN:
			var lake := smoothstep(.05, .25, noise.get_noise_2d(s * .35, 900. if x > 0. else -900.))
			var m := pow(a, 1.22) * .15 * (1. + n * 1.2) + f * 3. * e + maxf(0., n) * a * .42
			return bank + lerpf(m, -2.2 * e + maxf(0., a - 75.) * .8 * (1. + n), lake)
		Biomes.CITY:
			return .22 * smoothstep(0., .6, a)
		Biomes.FOREST:
			var h := bank + n * 7. * e + f * 1.8 * e + maxf(0., a - 55.) * .32 * (1. + n)
			var rv := smoothstep(9., 0., absf(x + 34. + noise.get_noise_1d(s * .8) * 14.))
			return lerpf(h, -5.5, rv)
		Biomes.DESERT:
			var d := absf(sin(s * .021 + x * .045 + n * 3.))
			return bank + (1. - d) * 9. * smoothstep(0., 38., a) + n * 10. * smoothstep(10., 70., a) + f * .6
		Biomes.OCEAN:
			var isl := smoothstep(.12, .42, noise.get_noise_2d(s * .9, x * 1.1 + 400.))
			return -minf(a * 1.1, 11.) + isl * 17. * smoothstep(12., 36., a) + f * .9 * e
		Biomes.ALIEN:
			var tr := floorf((n + .5) * 5.) / 5.
			return bank + e * (tr * 14. - 4. + f * 2.) + pow(maxf(0., a - 40.) * .06, 2.) * 3. * (1. + n)
		Biomes.EMBER:
			var rv := smoothstep(11., 3., absf(ax - 24. - n * 6.))
			return bank + lerpf(e * (2. + f * 3.) + maxf(0., a - 24.) * .75 * (1. + n * .9), -6.5, rv)
	return bank

func rel_h(s: float, x: float) -> float:
	var t := biome_at(s)
	var h := side_h(t[0], s, x)
	if t[2] > 0.:
		h = lerpf(h, side_h(t[1], s, x), t[2])
	var c := chasm(s)
	if c > 0.:
		h = lerpf(h, minf(h, 0.) - 46. + fine.get_noise_2d(s * 2., x) * 9., c * smoothstep(75., 40., absf(x) - noise.get_noise_2d(s * 2., x) * 20.))
	return h

func height(s: float, x: float) -> float:
	return Y(s) + rel_h(s, x)

func pos(s: float, x: float, h: float) -> Vector3:
	return Vector3(X(s) + x - origin.x, h, -(s - origin.y))

func yaw(s: float) -> float:
	return -atan((X(s + 2.) - X(s - 2.)) * .25)

## Highest supporting surface under a rider whose feet are at `h`. -INF means a hole.
func support(s: float, x: float, h: float) -> float:
	var best := -INF
	var sp := span_at(s)
	var y := Y(s)
	if sp:
		var ti := int((s - sp.s0) / 10.)
		if ti >= sp.drop.size() or sp.drop[ti] < .35:
			if absf(x) < 8.8:
				best = y
	else:
		best = y + rel_h(s, clampf(x, -9., 9.))
	for u in surfs:
		if s >= u.s0 and s <= u.s1 and absf(x - u.x) <= u.hw + .2:
			var t := y + u.h
			if u.ramp:
				var q := (s - u.s0) / (u.s1 - u.s0)
				t = y + 2.4 * q * q * (1.6 - .6 * q)
			if t > best and h >= t - .75:
				best = t
	return best

# ---------------------------------------------------------------- planner
func difficulty(s: float) -> float:
	return 1. - exp(-s / 5200.)

func plan_speed(s: float) -> float:
	return lerpf(24., 43., difficulty(s))

func _add_seg(b: int, s0: float) -> void:
	var g := Seg.new()
	g.b = b
	g.look = _pick_look(b)
	g.s0 = s0
	g.s1 = s0 + rng.randf_range(850., 1250.)
	var ns: Array[Seg] = segs.duplicate()
	ns.append(g)
	path_lock.lock()
	segs = ns
	path_lock.unlock()
	recent_biomes.append(b)
	if recent_biomes.size() > 4:
		recent_biomes.pop_front()

func _next_biome() -> int:
	if forced_biome >= 0:
		return forced_biome
	var c := []
	for i in Biomes.COUNT:
		if not recent_biomes.has(i):
			c.append(i)
	return c[rng.randi() % c.size()]

func _pick_fresh(opts: Array, hist: Array[String], keep: int) -> String:
	var c := opts.filter(func(o): return not hist.has(o))
	if c.is_empty():
		c = opts
	var k: String = c[rng.randi() % c.size()]
	hist.append(k)
	while hist.size() > keep:
		hist.pop_front()
	return k
const EVENTS := {
	0: ["dragon", "avalanche", "colossus", "stalker", "treefall"], 1: ["train", "towerfall", "dragon", "meteors", "traffic"], 2: ["colossus", "treefall", "stalker", "dragon"],
	3: ["worm", "sandstorm", "dragon", "colossus"], 4: ["whale", "serpent", "fish", "dragon"], 5: ["jelly", "meteors", "manta", "colossus"], 6: ["dragon", "meteors", "avalanche", "worm"]}

func _plan() -> void:
	while plan_s < player_s + 760.:
		var last := segs[-1]
		if plan_s > last.s1 - 420.:
			_add_seg(_next_biome(), last.s1)
		var b := biome_id(plan_s)
		var t := biome_at(plan_s)
		var d := difficulty(plan_s)
		if plan_s > next_event and t[2] == 0. and biome_id(plan_s + 320.) == b:
			var k: String = forced_event if forced_event != "" else _pick_fresh(EVENTS[b], recent_events, 5)
			var L: float = {dragon = 560., avalanche = 380., colossus = 300., stalker = 300., treefall = 170., train = 130., towerfall = 190., meteors = 300., worm = 420., sandstorm = 330., whale = 380., serpent = 300., fish = 220., jelly = 380., manta = 300., traffic = 320.}[k]
			var e := Ev.new()
			e.kind = k
			e.s0 = plan_s
			e.s1 = plan_s + L
			e.b = b
			events.append(e)
			if k == "sandstorm" or k == "avalanche":
				_rows(plan_s + 50., plan_s + L - 40., .55, "scatter")
			if k == "traffic":
				_traffic(plan_s + 50., plan_s + L - 40.)
			if k == "train":
				_ramp(plan_s + 78., 0., b)
			if k == "treefall" or k == "towerfall":
				pass
			plan_s += L + 25.
			next_event = plan_s + rng.randf_range(210., 380.) * lerpf(1.2, .8, d)
			continue
		var opts := ["scatter", "slalom", "gates", "lows", "corridor", "ramp", "deck", "rail", "wall", "bridge", "pillars"]
		if b == Biomes.CITY:
			opts.append("traffic")
		var k := _pick_fresh(opts, recent_beats, 5)
		if k == "bridge" and (t[2] > 0. or biome_id(plan_s + 160.) != b or b == Biomes.OCEAN):
			k = "scatter"
		match k:
			"ramp":
				var x := SLOTS[1 + rng.randi() % 3]
				_ramp(plan_s + 10., x, b)
				for i in 9:
					var q := i / 8.
					_pick(plan_s + 21. + q * 34., x, 2.6 + 4.2 * sin(PI * q) * (1. - q * .25))
				if rng.randf() < .5:
					_pick(plan_s + 38., x, 7., 1)
				plan_s += 85.
			"deck":
				var x := [-4.5, 0., 4.5][rng.randi() % 3] as float
				var n := 3 + rng.randi() % 4
				_ramp(plan_s + 6., x, b)
				_surf(plan_s + 10.5, plan_s + 10.5 + n * 12., x, 2.5, 2.4)
				for i in n:
					var o := _ob(plan_s + 16.5 + i * 12., x, "deck", b, 2.5, 6., -.7, 2.4)
					o.solid = false
					o.lift = 2.4
					for j in 3:
						_pick(plan_s + 12.5 + i * 12. + j * 4., x, 3.3)
				for i in n - 1:
					var ox := x + (7. if x < 0 else -7.) if absf(x) > 1. else [-6., 6.][i % 2] as float
					_block(plan_s + 22. + i * 12. + 3., ox, b)
				plan_s += 30. + n * 12.
			"rail":
				var x := SLOTS[rng.randi() % 5]
				var n := 3 + rng.randi() % 3
				_rail(plan_s + 15., n, x, 1.7, b)
				for i in n - 1:
					_low(plan_s + 26. + i * 12., x, b)
				var ox := -x if absf(x) > 1. else 6.
				for i in n - 1:
					if i % 2 == 0:
						_block(plan_s + 30. + i * 12., ox, b)
				plan_s += 32. + n * 12.
			"wall":
				var sd := 1 if rng.randf() < .5 else -1
				var n := 2 + rng.randi() % 2
				var w := Wall.new()
				w.s0 = plan_s + 14.
				w.s1 = w.s0 + n * 12.
				w.side = sd
				walls.append(w)
				for i in n:
					var o := _ob(w.s0 + 6. + i * 12., sd * 9.2, "wall", b, .3, 6., 0., 6.)
					o.solid = false
					o.yaw = 0. if sd > 0 else PI
				for i in n * 3:
					_pick(w.s0 + 2. + i * 4., sd * 8.3, 2.7)
				for x in [0., 3. * -sd]:
					_block(plan_s + 34., x, b)
				_low(plan_s + 34., 3. * sd, b)
				plan_s += 30. + n * 12.
			"bridge":
				_bridge(plan_s + 26., 5 + rng.randi() % 5, b)
				plan_s = spans[-1].s1 + 34.
			"traffic":
				_traffic(plan_s, plan_s + 130.)
				plan_s += 140.
			_:
				var L := rng.randf_range(80., 130.)
				_rows(plan_s, plan_s + L, 1., k)
				plan_s += L + 12.

func _bridge(s0: float, n: int, b: int) -> void:
	var sp := Span.new()
	sp.s0 = s0
	sp.s1 = s0 + n * 10.
	sp.b = b
	sp.drop.resize(n)
	sp.drop.fill(-1.)
	var coll := rng.randf() < .35 + .5 * difficulty(s0) and s0 > 500.
	for i in range(2, n - 1):
		if coll and i % 3 == 2:
			sp.fall.append(i)
	var ns: Array[Span] = spans.duplicate()
	ns.append(sp)
	path_lock.lock()
	spans = ns
	path_lock.unlock()
	for i in n:
		if not sp.fall.has(i) and i % 2 == 0:
			for j in 3:
				_pick(s0 + i * 10. + j * 3., SLOTS[(i / 2 + seed_v) % 5], 1.)
	if not coll:
		for i in range(1, n - 1, 2):
			_block(s0 + i * 10. + 5., SLOTS[rng.randi() % 5], b)

func _traffic(a: float, z: float) -> void:
	var s := a
	var gap := plan_speed(a) * lerpf(1.25, .95, difficulty(a))
	while s < z:
		var open := _step_safe()
		var lanes := [0, 1, 2, 3, 4]
		lanes.shuffle()
		var n := 0
		for l in lanes:
			if absi(l - open) < 1 or n > 1 + int(difficulty(s) * 1.6):
				continue
			var big := rng.randf() < .3
			var o := _ob(s + rng.randf_range(-3., 3.), SLOTS[l], "bus" if big else "car", rng.randi(), 1.35 if big else .95, 5. if big else 2.2, 0., 3.2 if big else 1.45)
			o.vs = 7.
			n += 1
			o.s += 7. * (o.s - a) / 30. * 0.
		for j in 3:
			_pick(s - 3. + j * 3., SLOTS[open], 1.)
		s += gap

func _step_safe() -> int:
	safe = clampi(safe + rng.randi_range(-2, 2), 0, 4)
	return safe

func _rows(a: float, z: float, dens: float, style: String) -> void:
	var s := a + 6.
	var i := 0
	while s < z:
		var d := difficulty(s)
		var gap := plan_speed(s) * lerpf(1.35, .92, d) / dens
		var b := biome_id(s)
		var o := _step_safe()
		var how := 0
		match style:
			"slalom":
				o = [0, 2, 4, 2][i % 4]
				safe = o
				for l in 5:
					if absi(l - o) > 1 or (absi(l - o) == 1 and rng.randf() < d):
						_block(s, SLOTS[l], b)
			"gates":
				o = 2
				safe = 2
				how = 2
				for l in 4:
					_gate(s, -6. + l * 4., b)
			"lows":
				how = 1
				for l in 5:
					if rng.randf() < .92:
						_low(s, SLOTS[l], b)
			"corridor":
				o = clampi(2 + int(round(2. * sin(i * .9))), 0, 4)
				safe = o
				for l in 5:
					if l != o and rng.randf() < .55 + .3 * d:
						_block(s, SLOTS[l], b)
			"pillars":
				for l in 5:
					if l != o and (l + i) % 2 == 0:
						_block(s, SLOTS[l], b)
			_:
				for l in 5:
					if l == o:
						if rng.randf() < .3:
							_low(s, SLOTS[l], b)
							how = 1
					elif rng.randf() < .32 + .38 * d:
						if rng.randf() < .6:
							_block(s, SLOTS[l], b)
						else:
							_low(s, SLOTS[l], b)
		if rng.randf() < .75:
			for j in 5:
				_pick(s - 6. + j * 3., SLOTS[o], [1., 1. + 1.7 * sin(PI * (j + .5) / 5.), .7][how])
		if rng.randf() < .05:
			_pick(s + gap * .5, SLOTS[o], 1.2, 1)
		s += gap
		i += 1

func _ob(s: float, x: float, key: String, vi: int, hw: float, hl: float, bot: float, top: float) -> Ob:
	var o := Ob.new()
	o.s = s
	o.x = x
	o.key = key
	o.vi = vi
	o.hw = hw
	o.hl = hl
	o.bot = bot
	o.top = top
	pending_obs.append(o)
	return o

func _block(s: float, x: float, b: int) -> void:
	var o: Ob
	var opts: Array = {0: ["snowrock", "sapling", "icespire"], 1: ["bus", "bus", "barrier"], 2: ["fboulder", "roots", "fboulder"], 3: ["sandrock", "quiver", "sandrock"], 4: ["pcar", "bus", "barrier"], 5: ["xrock", "tentacle", "crystal"], 6: ["basalt", "burnt", "boulder"]}[b]
	var k: String = opts[rng.randi() % opts.size()]
	o = _ob(s, x, k, rng.randi(), 1.15, 1., 0., 3.4)
	o.yaw = rng.randf() * TAU
	match k:
		"bus":
			o.yaw = PI if rng.randf() < .5 else 0.
			o.hw = 1.35
			o.hl = 5.
			o.top = 3.2
		"barrier":
			o.key = "car"
			o.yaw = rng.randf_range(-.7, .7)
			o.hl = 1.8
			o.top = 1.45
		"pcar":
			o.yaw = rng.randf_range(-.35, .35)
			o.hw = 1.
			o.hl = 2.1
			o.top = 1.6
		"boulder", "fboulder", "mossrock", "sandrock", "snowrock", "xrock":
			o.yaw = PI * .5 + rng.randf_range(-.4, .4)
			o.fit = Vector2(2.7, 2.3)
			o.top = 2.4
			o.hl = 1.1
		"roots":
			o.scale = .62
			o.yaw = rng.randf_range(-.3, .3)
			o.top = 1.5
			o.hw = 1.5
		"quiver", "burnt":
			o.scale = .9
			o.hw = .8
			o.hl = .7
		"sapling":
			o.scale = 1.
			o.hw = .8
			o.hl = .8
		"ruin":
			o.vi = 1000 * 4
			o.scale = .42
			o.yaw = 0.
			o.hw = 1.75
			o.hl = .5
		"obelisk":
			o.vi = 3000
			o.scale = .42
			o.hw = .95
			o.hl = .9
		"tentacle", "basalt":
			o.scale = .42 if k == "basalt" else .7
			o.hw = 1.25
		"coral":
			o.lift = 1.4
			o.scale = 1.1
			o.hw = .95
		"boat":
			o.scale = .5
			o.yaw = 0.
			o.hw = 1.
			o.hl = 2.5
			o.lift = .5
			o.top = 1.6

func _low(s: float, x: float, b: int) -> void:
	var k: String = ["spikes", "barrier", "log", "log", "barrier", "spikes", "smallrock"][b]
	var o := _ob(s, x, k, 0 if b == 0 else (1 if b == 5 else rng.randi()), 1.45, .45, 0., 1.05)
	if k == "log":
		o.scale = .8
	if k == "smallrock":
		o.scale = .95
		o.hw = 1.05
		o.hl = .8

func _gate(s: float, x: float, b: int) -> void:
	_ob(s, x, "gate", [0, 0, 1, 2, 1, 0, 2][b], 2., .4, 1.3, 3.4)

func _ramp(s: float, x: float, b: int) -> void:
	_surf(s - 4.5, s + 4.5, x, 2.5, 2.4, true)
	var o := _ob(s, x, "ramp", b, 2.5, 4.5, 0., 2.4)
	o.solid = false

func _surf(a: float, z: float, x: float, hw: float, h: float, ramp := false) -> void:
	var u := Surf.new()
	u.s0 = a
	u.s1 = z
	u.x = x
	u.hw = hw
	u.h = h
	u.ramp = ramp
	surfs.append(u)

func _rail(s: float, n: int, x: float, h: float, _b: int) -> void:
	var r := Rail.new()
	r.s0 = s
	r.s1 = s + n * 12.
	r.x = x
	r.h = h
	r.h1 = h
	rails.append(r)
	for i in n:
		var o := _ob(s + 6. + i * 12., x, "rail", 0, .1, 6., 0., 0.)
		o.solid = false
		o.lift = h
		for j in 3:
			_pick(s + 2. + i * 12. + j * 4., x, h + .9)

func _pick(s: float, x: float, h: float, kind := 0) -> Pick:
	var p := Pick.new()
	p.s = s
	p.x = x
	p.h = h
	p.kind = kind
	pending_picks.append(p)
	return p

# ---------------------------------------------------------------- streaming
func update(ps: float, instant := false) -> void:
	player_s = ps
	_plan()
	if ps - origin.y > 1500.:
		_shift(Vector2(X(ps), ps))
	var ci := int(floor(ps / CHUNK))
	var first := maxi(ci - 1, 0) if ps > 5 else -1
	for i in range(first, ci + ahead + 1):
		if not chunks.has(i):
			var c := Chunk.new()
			c.i = i
			chunks[i] = c
			if instant:
				_build_data(c)
				_commit(c)
			else:
				c.task = WorkerThreadPool.add_task(_build_data.bind(c))
	var did := false
	for i in chunks.keys():
		var c: Chunk = chunks[i]
		if not c.ready and c.task >= 0 and not did and WorkerThreadPool.is_task_completed(c.task):
			WorkerThreadPool.wait_for_task_completion(c.task)
			c.task = -1
			_commit(c)
			did = true
		if c.ready and i < ci - 1:
			c.root.queue_free()
			chunks.erase(i)
		elif c.ready:
			# full detail where the camera looks closely, light versions elsewhere; shadows always come from the light version
			var d: float = i * CHUNK - ps
			var near: int = (2 if (d > -CHUNK - 10. and d < [6., 6., 40.][lod]) else 0) + (1 if i - ci <= 1 else 0)
			if near != c.near:
				c.near = near
				for st in c.sets:
					st[0].multimesh.mesh = st[1] if near >= 2 else st[2]
					st[0].visible = near > 0 or not st[3]
					if st[4]:
						st[4].visible = near > 0 and prop_shadows
	var vis := ps + 330.
	for l in range(pending_obs.size() - 1, -1, -1):
		var o := pending_obs[l]
		if o.s < vis:
			pending_obs[l] = pending_obs[-1]
			pending_obs.pop_back()
			spawn_ob(o)
	for l in range(pending_picks.size() - 1, -1, -1):
		var p := pending_picks[l]
		if p.s < ps + 200.:
			pending_picks[l] = pending_picks[-1]
			pending_picks.pop_back()
			p.node = _take(Props.get_mesh(["shard", "core", "ring"][p.kind], 0))
			p.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p.node.scale = Vector3.ONE * 1.15
			picks.append(p)
			p.node.position = pos(p.s, p.x, Y(p.s) + p.h)
	for sp in spans:
		if sp.nodes.is_empty() and sp.s0 < vis:
			for i in sp.drop.size():
				var m := MeshInstance3D.new()
				m.mesh = Props.get_mesh("tile", sp.b)
				add_child(m)
				var s := sp.s0 + i * 10. + 5.
				m.position = pos(s, 0, Y(s))
				m.rotation = Vector3(atan((Y(s + 5.) - Y(s - 5.)) / 10.), yaw(s), 0)
				sp.nodes.append(m)
	if Engine.get_process_frames() % 20 == 0:
		_cull(ps - 30.)

func _cull(z: float) -> void:
	surfs = surfs.filter(func(u): return u.s1 > z)
	rails = rails.filter(func(u): return u.s1 > z)
	walls = walls.filter(func(u): return u.s1 > z)
	for o in obs:
		if o.s + o.hl < z:
			_free_node(o)
			o.live = false
	obs = obs.filter(func(o): return o.live)
	for p in picks:
		if p.s < z and p.node:
			_recycle(p.node)
			p.node = null
	picks = picks.filter(func(p): return p.node != null)
	if not spans.is_empty() and spans[0].s1 < z - 120.:
		for n in spans[0].nodes:
			n.queue_free()
		path_lock.lock()
		spans = spans.slice(1)
		path_lock.unlock()
	if segs.size() > 1 and segs[0].s1 < z - 120.:
		path_lock.lock()
		segs = segs.slice(1)
		path_lock.unlock()

## movers, spinning shards and collapsing bridge tiles
func tick(dt: float) -> void:
	var ang := Time.get_ticks_msec() * .003
	for p in picks:
		p.node.rotation.y = ang + p.s * .3
	for o in obs:
		if o.vs != 0. and o.s < player_s + 190.:
			o.s += o.vs * dt
			place(o)
	for sp in spans:
		if sp.nodes.is_empty() or player_s < sp.s0 - 60.:
			continue
		if not sp.fall.is_empty() and not sp.warned:
			sp.warned = true
			Sfx.play("collapse", -4)
			get_parent().say("BRIDGE COLLAPSING", "Jump the gaps", 1)
		for i in sp.fall:
			var s := sp.s0 + i * 10. + 5.
			if sp.drop[i] < 0. and s - player_s < 62.:
				sp.drop[i] = 0.
				Sfx.play("collapse", -8)
			if sp.drop[i] >= 0.:
				sp.drop[i] += dt
				var q := sp.drop[i]
				var n: Node3D = sp.nodes[i]
				var f := maxf(0., q - .3)
				n.position = pos(s, sin(q * 40.) * .1, Y(s) - 14. * f * f)
				n.rotation.z += dt * f * .9
				n.rotation.x += dt * f * .5
				n.visible = f < 3.

func spawn_ob(o: Ob) -> void:
	if o.key != "":
		o.node = _take(Props.get_mesh(o.key, o.vi))
		if o.fit != Vector2.ZERO:
			var bb := o.node.mesh.get_aabb().size
			o.scale = minf(o.fit.x / maxf(bb.x, bb.z), o.fit.y * 1.25 / bb.y)
		o.node.scale = Vector3.ONE * o.scale
		o.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	obs.append(o)
	place(o)

func place(o: Ob) -> void:
	if o.node == null:
		return
	var y := Y(o.s)
	o.node.position = pos(o.s, o.x, y + o.lift)
	o.node.rotation = Vector3(atan((Y(o.s + 2.) - Y(o.s - 2.)) * .25), yaw(o.s) + o.yaw, 0)

func drop_ob(o: Ob) -> void:
	_free_node(o)
	o.live = false
	obs.erase(o)

## used for safe landings
func clear_range(a: float, z: float) -> void:
	for o in obs.duplicate():
		if o.solid and o.s > a and o.s < z:
			drop_ob(o)
	pending_obs = pending_obs.filter(func(o): return not (o.solid and o.s > a and o.s < z))
	for sp in spans:
		if sp.s0 < z and sp.s1 > a:
			for i in sp.fall.duplicate():
				if sp.drop[i] < 0.:
					sp.fall.erase(i)

func _free_node(o: Ob) -> void:
	if o.node:
		_recycle(o.node)
		o.node = null

func _take(m: Mesh) -> MeshInstance3D:
	var n: MeshInstance3D
	if pool.is_empty():
		n = MeshInstance3D.new()
		add_child(n)
	else:
		n = pool.pop_back()
	n.mesh = m
	n.visible = true
	n.rotation = Vector3.ZERO
	return n

func _recycle(n: MeshInstance3D) -> void:
	n.visible = false
	pool.append(n)

func _shift(no: Vector2) -> void:
	var d := no - origin
	origin = no
	var mv := Vector3(-d.x, 0, d.y)
	for k in chunks:
		if chunks[k].root:
			chunks[k].root.position += mv
	for o in obs:
		place(o)
	for p in picks:
		p.node.position += mv
	for sp in spans:
		for n in sp.nodes:
			n.position += mv
	get_parent().on_origin_shift(mv)

# ---------------------------------------------------------------- chunk building
func _build_data(c: Chunk) -> void:
	var s0 := c.i * CHUNK
	var rows := int(CHUNK / ROW)
	var nx := XS.size()
	var W := nx
	var H := PackedFloat32Array()
	H.resize((rows + 3) * W)
	var ts := []
	for r in rows + 3:
		ts.append(biome_at(s0 + (r - 1) * ROW))
	for r in rows + 3:
		for i in W:
			H[r * W + i] = height(s0 + (r - 1) * ROW, XS[i])
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var tg := PackedFloat32Array()
	var x0 := X(s0)
	for r in rows + 1:
		var s := s0 + r * ROW
		var ox := X(s) - x0
		var t: Array = ts[r + 1]
		var ch := chasm(s)
		var wl := -99.
		var wb: int = t[1] if t[2] > .5 else t[0]
		if Biomes.D[wb].water in [1, 2]:
			wl = WL[wb]
		for i in W:
			var k := (r + 1) * W + i
			var x := XS[i]
			v.append(Vector3(ox + x, H[k], -r * ROW))
			uv.append(Vector2(x, r * ROW))
			var il := maxi(i - 1, 0)
			var ir := mini(i + 1, W - 1)
			var dx := (H[(r + 1) * W + ir] - H[(r + 1) * W + il]) / (XS[ir] - XS[il])
			var dz := (H[(r + 2) * W + i] - H[r * W + i]) / (2. * ROW)
			n.append(Vector3(-dx, 1, dz).normalized())
			tg.append_array([1, 0, 0, 1])
			col.append(Color(t[2], .5 + .5 * fine.get_noise_2d(s * .4, x * .5 + 77.), ch * .9, clampf(1.2 - (H[k] - Y(s) - wl) * .8, 0., 1.) if wl > -50. else 0.))
	for r in rows:
		for i in W - 1:
			var a := r * W + i
			var b := a + W
			ix.append_array([a, b, a + 1, a + 1, b, b + 1])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_NORMAL] = n
	A[Mesh.ARRAY_COLOR] = col
	A[Mesh.ARRAY_TEX_UV] = uv
	A[Mesh.ARRAY_TANGENT] = tg
	A[Mesh.ARRAY_INDEX] = ix
	c.data = {terrain = A, ba = ts[1][0], bb = ts[rows + 1][1], blend = ts[1][2] > 0. or ts[rows + 1][2] > 0., props = {}}
	_props(c, s0)
	var wt := 0
	for t in [ts[1], ts[rows + 1]]:
		for q in 2:
			var b: int = t[q]
			if (Biomes.D[b].water > 0 or b == Biomes.FROZEN) and wt == 0:
				wt = b + 1
	if wt > 0:
		var wv := PackedVector3Array()
		var wn := PackedVector3Array()
		var wu := PackedVector2Array()
		var wi := PackedInt32Array()
		var wx := [-190., -150., -120., -94., -74., -60., -50., -42., -36., -31., -27., -23.5, -20.5, -18., -16., -14., -12., -10., 0., 10., 12., 14., 16., 18., 20.5, 23.5, 27., 31., 36., 42., 50., 60., 74., 94., 120., 150., 190.]
		var lv := WL[wt - 1]
		var wc := PackedColorArray()
		for r in rows + 1:
			var s := s0 + r * ROW
			var t: Array = ts[r + 1]
			var k := 0.
			if t[0] == wt - 1:
				k = 1. - t[2]
			if t[1] == wt - 1:
				k = maxf(k, t[2] if t[0] != t[1] else 1.)
			for x in wx:
				wv.append(Vector3(X(s) - x0 + x, Y(s) + lv - (1. - k) * 14. - chasm(s) * 40., -r * ROW))
				wn.append(Vector3.UP)
				wc.append(Color(clampf((lv - rel_h(s, x)) / 8., 0., 1.), 0, 0))
				wu.append(Vector2(x, r * ROW))
		for r in rows:
			for i in wx.size() - 1:
				var a := r * wx.size() + i
				var b := a + wx.size()
				wi.append_array([a, b, a + 1, a + 1, b, b + 1])
		var B := []
		B.resize(Mesh.ARRAY_MAX)
		B[Mesh.ARRAY_VERTEX] = wv
		B[Mesh.ARRAY_NORMAL] = wn
		B[Mesh.ARRAY_TEX_UV] = wu
		B[Mesh.ARRAY_COLOR] = wc
		B[Mesh.ARRAY_INDEX] = wi
		c.data.water = B
		c.data.wb = wt - 1

func _props(c: Chunk, s0: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(c.i * 7919 + seed_v)
	var P: Dictionary = c.data.props
	var x0 := X(s0)
	var put := func(key: String, vi: int, s: float, x: float, sc := 1., yw := -1., dy := 0., tint := Color.WHITE) -> void:
		var h := height(s, x) + dy
		var b := Basis(Vector3.UP, r.randf() * TAU if yw < 0. else yw + yaw(s)).scaled(Vector3.ONE * sc)
		var k := "%s|%d" % [key, vi]
		if not P.has(k):
			P[k] = []
		P[k].append([Transform3D(b, Vector3(X(s) - x0 + x, h, -(s - s0))), tint])
	var mid := biome_at(s0 + 30.)
	var bb: int = mid[1] if r.randf() < mid[2] else mid[0]
	var D := density
	var scatter := func(key: String, nv: int, cnt: int, x1: float, x2: float, s1: float, s2: float, sink := 0., maxh := 999., minh := -999.) -> void:
		for i in int(cnt * D):
			var s := s0 + r.randf() * CHUNK
			var bt := biome_at(s)
			if (bt[1] if r.randf() < bt[2] else bt[0]) != bb:
				continue
			var x := lerpf(x1, x2, pow(r.randf(), 1.35)) * (1. if r.randf() < .5 else -1.)
			if chasm(s) > .02 and absf(x) < 80.:
				continue
			var h := rel_h(s, x)
			if h > maxh or h < minh:
				continue
			var g := r.randf_range(.86, 1.12)
			put.call(key, r.randi() % nv, s, x, r.randf_range(s1, s2), -1., -sink, Color(g, g * r.randf_range(.95, 1.04), g))
	# cluster(): plants gather in natural groups instead of an even scatter
	var cluster := func(key: String, nv: int, groups: int, each: int, x1: float, x2: float, rad: float, s1: float, s2: float, minh := -999.) -> void:
		for g in int(ceilf(groups * D)):
			var cs := s0 + r.randf() * CHUNK
			var bt := biome_at(cs)
			if (bt[1] if r.randf() < bt[2] else bt[0]) != bb or chasm(cs) > .02:
				continue
			var cx := lerpf(x1, x2, pow(r.randf(), 1.5)) * (1. if r.randf() < .5 else -1.)
			var vi := r.randi() % nv
			for q in each:
				var s := clampf(cs + r.randfn(0, rad), s0, s0 + CHUNK - .1)
				var x := cx + r.randfn(0, rad)
				if absf(x) < x1 * .96 or rel_h(s, x) < minh:
					continue
				var t := r.randf_range(.78, 1.15)
				put.call(key, vi if r.randf() < .7 else r.randi() % nv, s, x, r.randf_range(s1, s2), -1., -.03, Color(t * r.randf_range(.95, 1.08), t, t * .95))
	# cliffs stand with their open back against the slope and face the track
	var cliff := func(key: String, nv: int, cnt: int, x1: float, x2: float, s1: float, s2: float, sink: float) -> void:
		for i in cnt:
			var s := s0 + r.randf() * CHUNK
			if chasm(s) > .02 or biome_id(s) != bb:
				continue
			var sd := 1. if r.randf() < .5 else -1.
			var g := r.randf_range(.88, 1.1)
			put.call(key, r.randi() % nv, s, sd * r.randf_range(x1, x2), r.randf_range(s1, s2), -sd * PI * .5 + r.randf_range(-.35, .35) + TAU, -sink, Color(g, g, g))
	match bb:
		Biomes.FROZEN:
			scatter.call("pine", 4, 46, 13., 135., .75, 1.35, .25, 90., -.4)
			cluster.call("sapling", 1, 5, 4, 11.5, 40., 3.5, .6, 1.5, -.4)
			scatter.call("snowrock", 4, 12, 10.8, 80., .6, 2.2, .35)
			cliff.call("snowcliff", 3, 2, 34., 95., 1.1, 2.2, 3.)
			scatter.call("icespire", 3, 2, 16., 60., .8, 1.8, .3)
			if r.randf() < .3:
				put.call("cabin", r.randi() % 2, s0 + 30., 21. * (1. if r.randf() < .5 else -1.), 1., 0.)
		Biomes.CITY:
			for sd in [-1., 1.]:
				var s := s0 + 1.
				while s < s0 + CHUNK - 4.:
					put.call("bldg", r.randi() % 6, s + 9.5, sd * (24.5 + r.randf() * 1.5), 1., PI / 2 * sd + TAU, 0.)
					s += 19.7
				for q in 3:
					put.call("tower", r.randi() % 5, s0 + 10. + q * 20., sd * r.randf_range(52., 64.), 1., TAU, 0.)
				for q in 2:
					put.call("tower", r.randi() % 5, s0 + 15. + q * 30., sd * r.randf_range(90., 130.), 1.2, TAU, 0.)
				for q in 2:
					put.call("lamp", 0, s0 + 15. + q * 30., sd * 10.2, 1., 0. if sd > 0 else PI)
				for q in 5:
					if r.randf() < .55:
						put.call("pcar" if r.randf() < .16 else "car", 0 if r.randf() < 0. else r.randi() % 5, s0 + 5. + q * 11., sd * 10.6, .95, 0.)
				put.call("signal", 0, s0 + 3., sd * 9.9, 1., 0. if sd > 0 else PI)
				for q in 2:
					if r.randf() < .6:
						put.call("citytree", 0, s0 + 9. + q * 30., sd * 13.2, r.randf_range(.5, .72))
				if r.randf() < .5:
					put.call("ubox", 0, s0 + 40., sd * 14.6, 1., PI / 2 * sd + TAU)
				if r.randf() < .6:
					put.call("bench", 0, s0 + 22., sd * 13.4, 1., PI / 2 * sd + TAU)
			if r.randf() < .3:
				put.call("billboard", r.randi() % 3, s0 + r.randf() * 50., 14.5 * (1. if r.randf() < .5 else -1.), .8, 0.)
			if r.randf() < .14:
				put.call("crane", 0, s0 + 30., 40. * (1. if r.randf() < .5 else -1.), 1.4)
		Biomes.FOREST:
			scatter.call("conifer", 4, 26, 13., 130., .85, 1.45, .3, 80., -1.)
			scatter.call("broad", 3, 9, 15.5, 80., .75, 1.2, .3, 60., -1.)
			cluster.call("fern", 3, 12, 7, 9.8, 34., 2.2, .8, 1.5, -1.5)
			cluster.call("herb", 3, 6, 7, 9.6, 26., 1.4, .9, 1.6, -1.5)
			cluster.call("grass", 3, 26, 11, 9.0, 26., 1.7, .8, 1.6, -2.)
			cluster.call("bush", 3, 5, 3, 11., 40., 2., .9, 1.7, -1.)
			scatter.call("mossrock", 4, 14, 10.4, 60., .6, 2.2, .3)
			scatter.call("log", 2, 3, 12.5, 38., 1., 2.0, .1, 30., -1.)
			scatter.call("stump", 1, 2, 11.5, 34., .9, 1.5, .05, 30., -1.)
			scatter.call("roots", 1, 2, 12., 34., .7, 1.1, .1, 30., -1.)
			scatter.call("mushroom", 3, 8, 10., 26., .16, .34, 0., 30., -1.)
			cliff.call("fcliff", 3, 2, 40., 95., 1.0, 2.0, 3.)
			if r.randf() < .3:
				scatter.call("ruin", 4, 2, 18., 40., .9, 1.5, .4, 20., -1.)
			if r.randf() < .3:
				put.call("waterfall", r.randi() % 2, s0 + 30., 46., 1.3, -PI / 2, -2.)
		Biomes.DESERT:
			cliff.call("dcliff", 2, 2, 46., 120., 1.0, 2.4, 2.5)
			scatter.call("quiver", 1, 6, 12.5, 70., .8, 1.5, .1)
			scatter.call("sandrock", 3, 12, 10.8, 80., .5, 2.4, .3)
			scatter.call("searsia", 1, 5, 12., 60., .6, 1.1, .1)
			cluster.call("rooibos", 3, 5, 4, 10.6, 50., 3., .7, 1.4)
			cluster.call("drygrass", 2, 16, 9, 9.8, 40., 2., .7, 1.3)
			scatter.call("snag", 1, 2, 12., 50., .6, 1.1, .1)
			if r.randf() < .3:
				put.call("obelisk", r.randi() % 3, s0 + r.randf_range(15., 45.), r.randf_range(24., 42.) * (1. if r.randf() < .5 else -1.), 1.2, 0., -.5)
			if r.randf() < .3:
				var sd := 1. if r.randf() < .5 else -1.
				for q in 5:
					put.call("hut", r.randi() % 3, s0 + 8. + q * 10., sd * r.randf_range(15.5, 30.), r.randf_range(.9, 1.3), 0. if sd < 0 else PI)
		Biomes.OCEAN:
			scatter.call("palm", 2, 22, 14., 90., .6, 1.05, .2, 50., -1.2)
			cluster.call("grass", 3, 10, 8, 13., 70., 2.4, .9, 1.6, -1.4)
			cluster.call("bush", 3, 4, 3, 14., 70., 2.4, .9, 1.6, -1.2)
			scatter.call("seastack", 1, 2, 48., 150., .7, 1.6, 5.)
			scatter.call("shorerock", 1, 2, 24., 70., .7, 1.2, .6)
			scatter.call("mossrock", 4, 10, 11.5, 60., .8, 2.6, .5)
			if r.randf() < .35:
				cliff.call("seacliff", 2, 1, 80., 130., 1.0, 1.7, 3.)
			for q in 2:
				if r.randf() < .4:
					var s := s0 + r.randf() * 55.
					var x := r.randf_range(18., 60.) * (1. if r.randf() < .5 else -1.)
					if rel_h(s, x) < -5.:
						put.call("boat", r.randi() % 2, s, x, 1., -1., -3. - rel_h(s, x))
			if r.randf() < .12:
				put.call("lighthouse", 0, s0 + 30., 38. * (1. if r.randf() < .5 else -1.), 1.3, 0., 1.)
		Biomes.ALIEN:
			scatter.call("glowtree", 2, 15, 13., 90., .7, 1.35, .3)
			cluster.call("xfern", 3, 8, 6, 10., 36., 2.4, .8, 1.8)
			cluster.call("xgrass", 2, 16, 10, 9.6, 34., 1.8, .8, 1.6)
			scatter.call("xrock", 4, 14, 10.8, 80., .6, 2.6, .3)
			cliff.call("xcliff", 3, 3, 36., 110., 1.0, 2.4, 3.)
			scatter.call("crystal", 3, 7, 11., 60., .5, 1.4, .2)
			scatter.call("tentacle", 3, 4, 13., 50., .7, 1.3, .2)
		Biomes.EMBER:
			cliff.call("ecliff", 3, 3, 34., 100., 1.0, 2.2, 2.5)
			scatter.call("basalt", 3, 7, 13., 90., .7, 1.9, .5, 80., -2.)
			scatter.call("obsidian", 3, 4, 11., 60., .6, 1.4, .2, 60., -2.)
			scatter.call("burnt", 1, 11, 11.5, 60., .7, 1.6, .15, 40., -2.)
			scatter.call("burnttrunk", 3, 4, 11.5, 40., .8, 1.5, .1, 40., -2.)
			scatter.call("boulder", 2, 14, 10.8, 70., .5, 2.4, .3)
			if r.randf() < .35:
				put.call("lavafall", r.randi() % 2, s0 + 30., 40. * (1. if r.randf() < .5 else -1.), 1.3, PI / 2, -1.)
	if c.i > 1 and r.randf() < .34 and chasm(s0 + 30.) < .01:
		put.call(["icearch", "skybridge", "rootarch", "ribs", "pylonarch", "ringarch", "basaltarch"][bb], r.randi() % 2, s0 + 30., 0., r.randf_range(.95, 1.15), 0., -rel_h(s0 + 30., 0.))

func _commit(c: Chunk) -> void:
	c.ready = true
	var s0 := c.i * CHUNK
	var root := Node3D.new()
	add_child(root)
	root.position = pos(s0, 0, 0)
	c.root = root
	var d := c.data
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d.terrain)
	m.surface_set_material(0, _tmat(d.ba, d.bb, d.blend))
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	if d.has("water"):
		var w := ArrayMesh.new()
		w.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d.water)
		w.surface_set_material(0, _wmat(d.wb))
		var wi := MeshInstance3D.new()
		wi.mesh = w
		wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(wi)
	for k in d.props:
		var q: PackedStringArray = k.split("|")
		var L: Array = d.props[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		var hi := Props.get_mesh(q[0], int(q[1]))
		var lo := Props.get_lo(q[0], int(q[1]))
		mm.mesh = lo
		mm.instance_count = L.size()
		var bf := PackedFloat32Array()
		for it: Array in L:
			var tf: Transform3D = it[0]
			var cl: Color = it[1]
			bf.append_array(PackedFloat32Array([tf.basis.x.x, tf.basis.y.x, tf.basis.z.x, tf.origin.x, tf.basis.x.y, tf.basis.y.y, tf.basis.z.y, tf.origin.y, tf.basis.x.z, tf.basis.y.z, tf.basis.z.z, tf.origin.z, cl.r, cl.g, cl.b, cl.a, randf(), 0., 0., 0.]))
		mm.buffer = bf
		var mn := MultiMeshInstance3D.new()
		mn.multimesh = mm
		mn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mn)
		var sm: bool = q[0] in SMALL
		mn.visible = not sm
		var sh: MultiMeshInstance3D = null
		if not sm:
			var m2 := MultiMesh.new()
			m2.transform_format = MultiMesh.TRANSFORM_3D
			m2.use_colors = true
			m2.use_custom_data = true
			m2.mesh = lo
			m2.instance_count = L.size()
			m2.buffer = bf
			sh = MultiMeshInstance3D.new()
			sh.multimesh = m2
			sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			sh.visible = false
			root.add_child(sh)
		c.sets.append([mn, hi, lo, sm, sh])
	c.data = {}

func _tmat(a: int, b: int, bl: bool) -> ShaderMaterial:
	var k := "%d_%d" % [a, b if bl else a]
	if terrain_mats.has(k):
		return terrain_mats[k]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/terrain.gdshader")
	var A := Biomes.D[a]
	var B := Biomes.D[b if bl else a]
	for p in [["ga", A.g + "_c"], ["gan", A.g + "_n"], ["ra", A.r + "_c"], ["ran", A.r + "_n"], ["ta", A.t + "_c"], ["tan_", A.t + "_n"]] + ([["gb", B.g + "_c"], ["rb", B.r + "_c"], ["tb", B.t + "_c"]] if bl else []):
		m.set_shader_parameter(p[0], load("res://assets/ground/%s.jpg" % p[1]))
	for p in [["gca", A.gc], ["rca", A.rc], ["tca", A.tc], ["gcb", B.gc], ["rcb", B.rc], ["tcb", B.tc], ["glow_a", A.glow], ["glow_b", B.glow], ["style_a", A.style], ["style_b", B.style], ["blend", bl]]:
		m.set_shader_parameter(p[0], p[1])
	terrain_mats[k] = m
	return m

func _wmat(b: int) -> ShaderMaterial:
	if water_mats.has(b):
		return water_mats[b]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	var D := Biomes.D[b]
	m.set_shader_parameter("deep", D.wc[0])
	m.set_shader_parameter("shallow", D.wc[1])
	m.set_shader_parameter("lava", 1. if b == Biomes.EMBER else 0.)
	m.set_shader_parameter("ice", 1. if b == Biomes.FROZEN else 0.)
	m.set_shader_parameter("tn", load("res://assets/ground/water_n.jpg"))
	if b == Biomes.FROZEN:
		m.set_shader_parameter("ice_t", load("res://assets/ground/snow_02_c.jpg"))
	m.set_shader_parameter("amp", {0: 0., 2: .15, 4: .8, 6: .3}[b])
	water_mats[b] = m
	return m

func sea_mat() -> ShaderMaterial:
	var m := _wmat(Biomes.OCEAN).duplicate()
	m.set_shader_parameter("open_sea", 1.)
	return m
