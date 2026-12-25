class_name WorldGen extends Node3D
## Endless world: a planner chains designed sections into a route, workers build their geometry ahead of the player,
## and everything the physics needs (surface, current, solids) is answered from the same data the meshes are made of.
enum { SOLID, GLASS, SOFT, KICK, GRIT, ROT, LOWBAR }

class Box:
	var s0 := 0.
	var s1 := 0.
	var x0 := 0.
	var x1 := 0.
	var hf := 0. ## top above base at the near end
	var hb := 0. ## top above base at the far end
	var bot := -9.
	var kind := 0
	var gate := NAN ## lateral position of the way through, for walls that span the route
	var node: Node3D
	var live := true
	var tag := ""
	var amp := 0. ## sideways motion
	var frq := 0.
	var pha := 0.
	var dx := 0.
	var vx := 0.
	var vs := 0. ## forward drift with the current
	var ang := 0.
	var vy := 0.
	var bob := 0.
	var fall := 0. ## metres still to drop before it lands in the route
	var arm := 0. ## half length of a rotating barrier
	var grp := 0 ## parts of one designed piece may touch each other
	var stop := INF ## a drifting thing comes to rest here

class Sec:
	var kind := ""
	var zone := 0
	var s0 := 0
	var s1 := 0
	var hw0 := 12.
	var hw1 := 12.
	var shape := "flat"
	var R := 4.
	var ein := 0.
	var eout := 0.
	var g0 := INF ## open gap from .. to
	var g1 := -INF
	var depth := .02
	var v := 17.
	var sky0 := 1.
	var sky1 := 1.
	var dark := 0. ## 1 = enclosed
	var flow := "slab"
	var dif := 0.
	var sd := 0
	var hgt := 1.2
	var ceil := 99.
	var opt := {}
	var boxes: Array[Box] = []
	var loot: Array = [] ## [s, x, height above surface, kind, node]
	var lanes: Array = [] ## fast current strips [s0, s1, x0, x1, extra speed]
	var falls: Array = [] ## positions of roaring water
	var over: Array = [] ## structures crossing above the route [s0, s1, underside above the base line]: the camera passes below
	var root: Node3D
	var task := -1
	var ctx: Ctx
	var ready := false
	var lamps: Array = []
	var anims: Array = []

	func hw(s: float) -> float:
		return lerpf(hw0, hw1, clampf((s - s0) / maxf(1., s1 - s0), 0., 1.))

	## surface height above the base line; -1000 where there is nothing underneath
	func off(s: float, x: float) -> float:
		if s > g0 and s < g1:
			return -1000.
		var u := s - s0
		var w := 1.
		if ein > 0.:
			w = smoothstep(0., ein, u)
		if eout > 0.:
			w = minf(w, smoothstep(0., eout, s1 - s))
		match shape:
			"half", "pipe":
				var q := minf(absf(x), R * .955)
				return (R - sqrt(R * R - q * q)) * w
			"vee":
				return absf(x) * hgt * w
			"ridge":
				var L := float(s1 - s0)
				var t := u / L
				return (hgt * smoothstep(0., .5, t) if t < .5 else hgt * smoothstep(1., .62, t))
			"river":
				return .10 * sin(u * .13 + x * .2) * w + maxf(0., absf(x) - hw(s) * .86) * .10
		return 0.

class Ctx:
	var tr: Track
	var sec: Sec
	var o := Geo.new() ## outdoors
	var i := Geo.new() ## enclosed: never lit by the sun
	var f := Geo.new() ## flowing surfaces
	var fall := Geo.new()
	var items := {}
	var r := RandomNumberGenerator.new()
	var mesh := {}
	var lod := 2
	var rich := false
	var grp := 0 ## group given to new solids
	var dyn: Array = [] ## [Box, Geo or key, local transform] things that move or break

	func at(s: float, x: float, dy := 0., turn := 0.) -> Transform3D:
		return tr.frame(s, x, tr.y(s) + dy, turn)

	## everything placed until end() belongs to one piece
	func piece() -> void:
		grp = sec.boxes.size() + 1

	func end() -> void:
		grp = 0

	func inst(key: String, T: Transform3D, col := Color.WHITE) -> void:
		if not items.has(key):
			items[key] = []
		items[key].append([T, col])

	func solid(s0: float, s1: float, x0: float, x1: float, hf: float, hb: float, kind := 0, bot := -9.) -> Box:
		var b := Box.new()
		b.s0 = s0
		b.s1 = s1
		b.x0 = minf(x0, x1)
		b.x1 = maxf(x0, x1)
		b.hf = hf
		b.hb = hb
		b.kind = kind
		b.bot = bot
		b.grp = grp
		sec.boxes.append(b)
		return b

const AHEAD := 300.
signal crashed(b: Box)
const LOOT := ["duck", "canister", "golden", "pw_magnet", "pw_shield", "pw_slow", "pw_star", "pw_spark"] ## collectibles by kind
var T := Track.new()
var secs: Array[Sec] = []
var rng := RandomNumberGenerator.new()
var planner := Planner.new()
var lod := 2
var rich := false ## strongest phones: detailed models reach further, more small plants
var ahead := AHEAD
var lib := {} ## shared meshes: key -> [near, far]
var soft := {} ## lowest level: far models taken apart, key -> [[material, positions, normals, colours, uvs, indices]..]
var time := 0.
var sun_mask := 1
var haz: Array = [] ## live dangers from creatures: {s, x, hw, hl, top, armed}
var watch := false ## tests: keep a list of placement faults per section
var raw := false ## tests: skip the sweep to see what the builders produced
var jobs: Array = [] ## scene-tree work still to do, a little every frame

func setup(sd: int) -> void:
	clear()
	T = Track.new()
	T.start()
	rng.seed = sd
	planner.reset(self)
	while T.end() < 340:
		planner.next()

## leaving: builders still at work read this node, so they finish first
func _exit_tree() -> void:
	for q in secs:
		if q.task >= 0:
			WorkerThreadPool.wait_for_task_completion(q.task)
			q.task = -1

func clear() -> void:
	for q in secs:
		if q.task >= 0:
			WorkerThreadPool.wait_for_task_completion(q.task)
		if q.root:
			q.root.queue_free()
	secs.clear()
	jobs.clear()
	haz.clear()

func add(kind: String, L: int, dy: Callable, turn := 0., o := {}) -> Sec:
	var q := Sec.new()
	q.kind = kind
	q.s0 = T.end()
	q.s1 = q.s0 + L
	q.sd = rng.randi()
	for n: String in o:
		q.set(n, o[n])
	for u in L:
		var t := (u + .5) / L
		T.step(turn * PI * .5 * sin(PI * t) / L, dy.call(t) / L)
	secs.append(q)
	return q

func sec_at(s: float) -> Sec:
	for q in secs:
		if s < q.s1:
			return q
	return secs[-1]

func ground(s: float, x: float) -> float:
	return T.y(s) + sec_at(s).off(s, x)

static func wave(s: float, x: float, t: float) -> float:
	var y := fmod(s, 4096.)
	return .17 * sin(y * .55 - t * 3.1 + x * .2) + .10 * sin(y * .9 + x * .7 - t * 4.3) + .07 * sin(x * 1.1 - y * .3 + t * 2.2)

## water speed at a point: section current, slope and marked fast lanes
func current(s: float, x: float) -> float:
	var q := sec_at(s)
	var v := q.v - T.slope(s) * 16.
	for l in q.lanes:
		if s > l[0] and s < l[1] and x > l[2] and x < l[3]:
			v += l[4]
	if s > q.g0 - 14. and s < q.g0:
		v += 3.
	return clampf(v, 6., 40.)

func update(s: float, wait := false) -> void:
	while T.end() < s + ahead + 90.:
		planner.next()
	var busy := 0
	for q in secs:
		if q.task >= 0:
			if WorkerThreadPool.is_task_completed(q.task) or (wait and q.s0 < s + ahead):
				WorkerThreadPool.wait_for_task_completion(q.task)
				q.task = -1
				_attach(q)
			else:
				busy += 1
	for q in secs:
		if q.root == null and q.task < 0 and q.s0 < s + ahead and busy < 2:
			_begin(q)
			busy += 1
			if wait:
				WorkerThreadPool.wait_for_task_completion(q.task)
				q.task = -1
				_attach(q)
				busy -= 1
	var t0 := Time.get_ticks_usec()
	while not jobs.is_empty() and (wait or Time.get_ticks_usec() - t0 < 1800):
		(jobs.pop_front() as Callable).call()
	while secs.size() > 2 and secs[0].s1 < s - 26.:
		var q: Sec = secs.pop_front()
		if q.task >= 0:
			WorkerThreadPool.wait_for_task_completion(q.task)
		if q.root:
			q.root.queue_free()
	T.trim(s - 80.)
	if Vector2(T.X[int(s) - T.i0] - T.ox, T.Z[int(s) - T.i0] - T.oz).length() > 900. or absf(T.y(s) - T.oy) > 400.:
		_shift(s)

func _shift(s: float) -> void:
	T.ox = T.X[int(s) - T.i0]
	T.oy = T.y(s)
	T.oz = T.Z[int(s) - T.i0]
	for q in secs:
		if q.root:
			q.root.position = _local(q)

func _local(q: Sec) -> Vector3:
	var o: Array = q.root.get_meta("o")
	return Vector3(o[0] - T.ox, o[1] - T.oy, o[2] - T.oz)

## Weak phones pay for every single draw call. A house is ten small pieces of different materials, so on the lowest level the far models become part of their section's own mesh, which draws each material once.
func _soften() -> void:
	var name_of := {}
	for k: String in Mats.m:
		if Mats.m[k] is Material:
			name_of[Mats.m[k]] = k
	soft["done"] = []
	for key: String in lib:
		var ms: Array = lib[key]
		if ms.size() < 2 or _tree(key) or not ms[1] is ArrayMesh or (ms[1] as ArrayMesh).get_surface_count() < 3:
			continue
		var a: ArrayMesh = ms[1]
		var parts := []
		for i in a.get_surface_count():
			var k: String = name_of.get(a.surface_get_material(i), "")
			var A := a.surface_get_arrays(i)
			if k == "" or A[Mesh.ARRAY_INDEX] == null or A[Mesh.ARRAY_NORMAL] == null or A[Mesh.ARRAY_TEX_UV] == null or A[Mesh.ARRAY_TEX_UV2] != null:
				parts.clear()
				break
			parts.append([k, A[Mesh.ARRAY_VERTEX], A[Mesh.ARRAY_NORMAL], A[Mesh.ARRAY_COLOR], A[Mesh.ARRAY_TEX_UV], A[Mesh.ARRAY_INDEX]])
		if not parts.is_empty():
			soft[key] = parts

func _bake(g: Geo, key: String, L: Array) -> void:
	for e in L:
		var T0: Transform3D = e[0]
		var turn := Transform3D(T0.basis.orthonormalized(), Vector3.ZERO)
		var tint: Color = e[1]
		for d in soft[key]:
			var B := g.buf(d[0])
			var at := B.v.size()
			B.v.append_array(T0 * (d[1] as PackedVector3Array))
			B.n.append_array(turn * (d[2] as PackedVector3Array))
			B.u.append_array(d[4])
			var n: int = (d[1] as PackedVector3Array).size()
			var tan := PackedFloat32Array([1., 0., 0., 1.])
			while tan.size() < n * 4:
				tan.append_array(tan)
			B.t.append_array(tan.slice(0, n * 4))
			var col := PackedColorArray()
			if d[3] == null:
				col.resize(n)
				col.fill(tint)
			else:
				col = (d[3] as PackedColorArray).duplicate()
				if tint != Color.WHITE:
					for i in n:
						col[i] *= tint
			B.c.append_array(col)
			var ix: PackedInt32Array = (d[5] as PackedInt32Array).duplicate()
			for i in ix.size():
				ix[i] += at
			B.ix.append_array(ix)

func _begin(q: Sec) -> void:
	if lod == 0 and soft.is_empty():
		_soften()
	var c := Ctx.new()
	c.sec = q
	c.lod = lod
	c.rich = rich
	c.r.seed = q.sd
	c.tr = T.slice(q.s0 - 30, q.s1 + 40)
	c.tr.ox = T.X[q.s0 - T.i0]
	c.tr.oy = T.Y[q.s0 - T.i0]
	c.tr.oz = T.Z[q.s0 - T.i0]
	q.ctx = c
	q.task = WorkerThreadPool.add_task(_build.bind(c))

func _build(c: Ctx) -> void:
	Zones.build(c)
	if not raw:
		Guard.sweep(c)
	if watch:
		c.sec.set_meta("audit", Guard.audit(c, lib))
	Zones.surface(c)
	var mm := {}
	var way := []
	for i in range(c.sec.s0, c.sec.s1 + 4, 4):
		way.append(c.tr.frame(minf(i, c.sec.s1), 0., 0.).origin)
	for key: String in c.items:
		var L: Array = c.items[key]
		var ms: Array = lib.get(key, [])
		if ms.is_empty():
			push_error("no mesh " + key)
			continue
		if ms.size() < 2:
			mm[key] = [[_many(L, ms[0]), 0]]
			continue
		# only what stands beside the route is ever seen from close by: the rest never needs the detailed model
		var reach: float = ([0., 13., 30.] if _tree(key) else [7., 10., 24.])[c.lod]
		if c.rich:
			reach *= 1.6
		var near := []
		var away := []
		for e in L:
			var o: Vector3 = e[0].origin
			var b := INF
			for w in way:
				b = minf(b, Vector2(o.x - w.x, o.z - w.z).length_squared())
			(near if b < reach * reach else away).append(e)
		var out := []
		if not near.is_empty():
			out.append([_many(near, ms[0]), 1])
			out.append([_many(near, ms[1]), 2])
		if not away.is_empty():
			if c.lod == 0 and soft.has(key):
				_bake(c.i if c.sec.dark > .5 else c.o, key, away)
			else:
				out.append([_many(away, ms[1]), 3])
		mm[key] = out
	c.mesh["mm"] = mm
	for k in [["o", c.o], ["i", c.i], ["f", c.f], ["fall", c.fall]]:
		c.mesh[k[0]] = (k[1] as Geo).commit() if not (k[1] as Geo).b.is_empty() else null
	for e in c.dyn:
		if e[1] is Geo:
			e[1] = (e[1] as Geo).commit()

static func _tree(k: String) -> bool:
	for q in ["t_", "sakura", "keyaki", "matsu", "take"]:
		if k.begins_with(q):
			return true
	return false

func _many(L: Array, mesh: Mesh) -> MultiMesh:
	var buf := PackedFloat32Array()
	buf.resize(L.size() * 16)
	var n := 0
	for e in L:
		var t: Transform3D = e[0]
		var b := t.basis
		var p := t.origin
		var q: Color = e[1]
		for v in [b.x.x, b.y.x, b.z.x, p.x, b.x.y, b.y.y, b.z.y, p.y, b.x.z, b.y.z, b.z.z, p.z, q.r, q.g, q.b, q.a]:
			buf[n] = v
			n += 1
	var M := MultiMesh.new()
	M.transform_format = MultiMesh.TRANSFORM_3D
	M.use_colors = true
	M.mesh = mesh
	M.instance_count = L.size()
	M.buffer = buf
	return M

func _attach(q: Sec) -> void:
	var c := q.ctx
	q.ctx = null
	var root := Node3D.new()
	q.root = root
	root.set_meta("o", [c.tr.ox, c.tr.oy, c.tr.oz])
	root.position = _local(q)
	add_child(root)
	for k in ["f", "o", "i", "fall"]:
		jobs.append(_a_mesh.bind(q, c, root, k))
	for key: String in c.mesh.mm:
		jobs.append(_a_multi.bind(q, c, root, key))
	for e in c.dyn:
		jobs.append(_a_dyn.bind(q, c, root, e))
	for l in q.lamps:
		jobs.append(_a_lamp.bind(q, c, root, l))
	for l in q.loot:
		jobs.append(_a_loot.bind(q, c, root, l))
	jobs.append(func() -> void: q.ready = true)

func _a_mesh(q: Sec, c: Ctx, root: Node3D, k: String) -> void:
	if not is_instance_valid(root) or root.is_queued_for_deletion():
		return
	if c.mesh[k]:
		var m := MeshInstance3D.new()
		m.mesh = c.mesh[k]
		m.layers = 2 if k == "i" else 1
		if k == "f" and q.dark > .5:
			m.layers = 2
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if k == "f" or k == "fall" or (k == "i" and q.zone == 1) else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if k == "i" and q.dark > .5:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		root.add_child(m)

func _a_multi(q: Sec, c: Ctx, root: Node3D, key: String) -> void:
	if not is_instance_valid(root) or root.is_queued_for_deletion():
		return
	var out: Array = c.mesh.mm[key]
	for e in out:
		var l: int = e[1]
		var m := MultiMeshInstance3D.new()
		m.multimesh = e[0]
		if q.dark > .5:
			m.layers = 2
		if l:
			var d: float = [22., 30., 62.][lod] if not _tree(key) else [.1, 28., 46.][lod]
			if c.rich:
				d *= 1.6
			if key.begins_with("car"):
				d *= .45
			if key.begins_with("u_") or key.begins_with("grass") or key.begins_with("xgrass") or key.begins_with("xfern") or key.begins_with("fern") or key.begins_with("shrub") or key.begins_with("twig") or key.begins_with("flowers"):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if l > 1:
					m.visibility_range_end = d + 55.
			if l == 1:
				m.visibility_range_end = d
			elif l == 2:
				m.visibility_range_begin = d
		root.add_child(m)

func _a_dyn(q: Sec, c: Ctx, root: Node3D, e: Array) -> void:
	if not is_instance_valid(root) or root.is_queued_for_deletion():
		return
	var b: Box = e[0]
	var n := Node3D.new()
	n.transform = e[2]
	if e[1] is Mesh:
		var m := MeshInstance3D.new()
		m.mesh = e[1]
		if q.dark > .5:
			m.layers = 2
		n.add_child(m)
	else:
		for l in 1:
			var m := MeshInstance3D.new()
			m.mesh = lib[e[1]][0]
			if q.dark > .5:
				m.layers = 2
			n.add_child(m)
	n.set_meta("t", e[2])
	root.add_child(n)
	if b:
		b.node = n
	else:
		q.anims.append([n, e[3]])

func _a_lamp(_q: Sec, _c: Ctx, root: Node3D, l: Array) -> void:
	if not is_instance_valid(root) or root.is_queued_for_deletion():
		return
	var L := OmniLight3D.new()
	L.position = l[0]
	L.light_color = l[1]
	L.light_energy = l[2]
	L.omni_range = l[3]
	L.omni_attenuation = 1.1
	L.light_specular = .4
	L.distance_fade_enabled = true
	L.distance_fade_begin = 50.
	L.distance_fade_length = 14.
	root.add_child(L)

## collectibles further off are drawn with a light model
func _far(n: MeshInstance3D, key: String) -> void:
	if lib[key].size() < 2:
		return
	var m := MeshInstance3D.new()
	m.mesh = lib[key][1]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_begin = [9., 14., 24.][lod] * (1.6 if rich else 1.)
	m.visibility_range_end = n.visibility_range_end
	n.visibility_range_end = m.visibility_range_begin
	n.add_child(m)

func _a_loot(q: Sec, c: Ctx, root: Node3D, l: Array) -> void:
	if not is_instance_valid(root) or root.is_queued_for_deletion():
		return
	var n := MeshInstance3D.new()
	n.mesh = lib[LOOT[l[3]]][0]
	n.position = c.tr.pos(l[0], l[1], c.tr.y(l[0]) + q.off(l[0], l[1]) + l[2])
	if q.dark > .5:
		n.layers = 2
	n.visibility_range_end = 95.
	_far(n, LOOT[l[3]])
	n.set_meta("h", n.position.y)
	root.add_child(n)
	l[4] = n

## a duck hung in the air by an encounter, `up` metres above the base line
func hang(s: float, x: float, up: float, kind := 0) -> void:
	var q := sec_at(s)
	if not q.ready or q.root == null or q.dark > .3:
		return
	var g := q.off(s, x)
	var n := MeshInstance3D.new()
	n.mesh = lib[LOOT[kind]][0]
	n.position = T.pos(s, x, T.y(s) + up) - q.root.position
	n.visibility_range_end = 140.
	_far(n, LOOT[kind])
	n.set_meta("h", n.position.y)
	q.root.add_child(n)
	q.loot.append([s, x, up - g, kind, n])

## moving solids, spinning machinery, bobbing collectibles
func tick(dt: float, s: float) -> void:
	time += dt
	RenderingServer.global_shader_parameter_set("tide", time)
	for q in secs:
		if not q.ready or q.s0 > s + 110.:
			continue
		for b in q.boxes:
			if b.node == null or not b.live:
				continue
			if b.fall > 0.:
				if s > b.s0 - 40. and s < b.s1:
					b.vy += 13. * dt
					b.fall = maxf(0., b.fall - b.vy * dt)
					var t1: Transform3D = b.node.get_meta("t")
					b.node.transform = t1.translated(Vector3(0, b.fall, 0)) * Transform3D(Basis.from_euler(Vector3(b.fall * .05, 0, b.fall * .035)), Vector3.ZERO)
					if b.fall == 0.:
						crashed.emit(b)
				continue
			if b.amp > 0. or b.vs > 0. or b.kind == ROT:
				var nx := b.amp * sin(time * b.frq + b.pha)
				b.vx = (nx - b.dx) / maxf(dt, .001)
				b.x0 += nx - b.dx
				b.x1 += nx - b.dx
				b.dx = nx
				if b.vs > 0. and s > b.s0 - 90. and b.s1 < b.stop:
					b.s0 += b.vs * dt
					b.s1 += b.vs * dt
				var sc := (b.s0 + b.s1) * .5
				var xc := (b.x0 + b.x1) * .5
				if b.kind == ROT:
					b.ang += b.frq * dt
				var t0: Transform3D = b.node.get_meta("t")
				var p := T.pos(sc, xc, T.y(sc)) - q.root.position
				b.node.transform = Transform3D(Basis(Vector3.UP, -T.yaw(sc) + (b.ang if b.kind == ROT else b.pha)), p)
				if q.depth > .3 and b.kind != ROT:
					b.node.position.y += wave(sc, xc, time) * .9 + b.bob
					b.node.rotation.z = sin(time * 1.7 + b.pha) * .07
					b.node.rotation.x = cos(time * 1.3 + b.pha) * .06
		for a in q.anims:
			(a[0] as Node3D).rotate_object_local(a[1][0], a[1][1] * dt)
		for l in q.loot:
			if l[4]:
				var n: Node3D = l[4]
				if l[0] < s - 3.2: # missed: gone before it fills the lens
					n.visible = false
					continue
				n.rotation.y = time * 1.6 + l[0] if l[3] < 3 else -T.yaw(l[0]) + .65 * sin(time * 2.2 + l[0]) # icons keep facing the rider
				n.position.y = float(n.get_meta("h")) + .10 * sin(time * 2.6 + l[0]) + (wave(l[0], l[1], time) if q.depth > .3 else 0.)
				n.rotation.z = .12 * sin(time * 2.1 + l[1])
