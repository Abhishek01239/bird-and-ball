class_name Powers extends Node3D
## Pick-ups that change the ride for a few seconds: duck magnet, bubble shield, slow time, double score.
## They float in bubbles on open water, placed well ahead and only where nothing stands in the way.
const FIRST := 3 ## collectible kinds: 0 duck, 1 canister, 2 golden duck, then these four, then the spark used against bosses
const SPARK := 7
const KEYS := ["magnet", "shield", "slow", "star"]
const NAMES := {magnet = "DUCK MAGNET", shield = "BUBBLE SHIELD", slow = "SLOW TIME", star = "DOUBLE SCORE"}
const COL := {magnet = Color(1., .30, .24), shield = Color(.30, .72, 1.), slow = Color(.62, .48, 1.), star = Color(1., .78, .14), spark = Color(.45, .95, 1.)}
const TIME := {magnet = 11., slow = 6., star = 13.}
var G: Node
var P: PlayerTube
var W: WorldGen
var left := {magnet = 0., slow = 0., star = 0.}
var rate := 1. ## speed of the world
var next_s := 0.
var bag: Array = []
var rng := RandomNumberGenerator.new()
var pulled: Array = [] ## [node, kind, progress, from] ducks on their way to the magnet
var bubble := MeshInstance3D.new()
var halo := MeshInstance3D.new()
var pop_k := 0.
var force := 0 ## test runs: 1 drops all kinds in quick succession
var full := {magnet = 11., slow = 6., star = 13.} ## how long each one started with
var got := 0 ## picked up this run

func setup(g: Node) -> void:
	G = g
	P = g.P
	W = g.W
	var s := SphereMesh.new()
	s.radius = 1.
	s.height = 2.
	s.radial_segments = 28
	s.rings = 14
	bubble = FX.glow(4, COL.shield, s)
	bubble.visible = false
	add_child(bubble)
	var q := PlaneMesh.new()
	q.size = Vector2(2., 2.)
	halo = FX.glow(1, COL.magnet, q)
	halo.visible = false
	add_child(halo)

func reset() -> void:
	for k in left:
		left[k] = 0.
	rate = 1.
	got = 0
	P.shield = false
	bubble.visible = false
	halo.visible = false
	pulled.clear()
	bag.clear()
	rng.seed = randi()
	next_s = P.start_s + 105.

func mult() -> int:
	return 2 if left.star > 0. else 1

func take(kind: int, at: Vector3) -> void:
	var k: String = KEYS[kind - FIRST]
	got += 1
	if k == "shield":
		P.shield = true
	else:
		full[k] = Gear.lasts(k, G.who)
		left[k] = full[k]
	FX.burst(self, at + Vector3(0, .5, 0), COL[k], 34, 6.5, .22, true, .6, -3.)
	Sfx.play("power", -2., {magnet = .9, shield = 1., slow = .8, star = 1.12}[k])
	G.U.pop(NAMES[k])
	G.buzz(20)

## the shield bursts instead of an air chamber
func spent() -> void:
	pop_k = 1.
	Sfx.play("shield", 0.)
	FX.burst(self, P.position + Vector3(0, .6, 0), COL.shield, 46, 8., .24, true, .6, -2.)
	G.U.pop("SHIELD USED")

## where a pick-up could float around `s`: clear water, no obstacle just before or after, no duck in the same place
func spot(s: float) -> Vector2:
	var q := W.sec_at(s)
	if not q.ready or q.root == null or q.shape in ["pipe", "half", "ridge"] or (s > q.g0 - 9. and s < q.g1 + 9.):
		return Guard.NO
	var hw := minf(q.hw(s) - 1.4, 6.5)
	var x0 := rng.randf_range(-hw, hw)
	for i in 14:
		var x := wrapf(x0 + i * 1.05, -hw, hw)
		if not Guard.open(W, s - 7., s + 4., x - .7, x + .7, .4):
			continue
		var free := true
		for l in q.loot:
			if l[4] and absf(l[0] - s) < 1.6 and absf(l[1] - x) < 1.4:
				free = false
				break
		if free:
			return Vector2(s, x)
	return Guard.NO

func pick() -> int:
	if bag.is_empty():
		bag = [0, 1, 2, 3]
		for i in range(3, 0, -1):
			var j := rng.randi_range(0, i)
			var v: int = bag[i]
			bag[i] = bag[j]
			bag[j] = v
	var k: int = bag.pop_back()
	if k == 1 and P.shield:
		k = 3
	return FIRST + k

func drop(s: float, kind := -1) -> bool:
	var at := spot(s)
	if is_nan(at.x):
		return false
	W.hang(at.x, at.y, W.sec_at(at.x).off(at.x, at.y) + .62, pick() if kind < 0 else kind)
	return true

## no bait where a creature or a disaster is at work, or about to be
func _busy(s: float) -> bool:
	if G.E.ev != "" and G.E.ev != "boss":
		return true
	for e in W.planner.events:
		if e[0] < s + 8. and e[1] != "boss":
			return true
	return false

func tick(dt: float) -> void:
	var run: bool = G.st == G.RUN
	if run:
		for k in left:
			var was: float = left[k]
			left[k] = maxf(0., was - dt)
			if was > 0. and left[k] <= 0.:
				Sfx.play("click", -6., .7)
		if P.s > next_s - 100. and not P.ride:
			if not _busy(maxf(next_s, P.s + 90.)) and drop(maxf(next_s, P.s + 90.)):
				next_s = maxf(next_s, P.s + 90.) + (rng.randf_range(150., 230.) if force == 0 else 24.)
			else:
				next_s = maxf(next_s, P.s + 90.) + 6.
	rate = move_toward(rate, .58 if left.slow > 0. and run else 1., dt * 2.2)
	if left.magnet > 0. and run:
		_draw_in()
	_fly(dt)
	bubble.visible = (P.shield and P.alive or pop_k > 0.) and not P.perched # on a back it would cut into the animal
	if bubble.visible:
		pop_k = maxf(0., pop_k - dt * 5.)
		var r := 1.18 + .03 * sin(W.time * 5.) + (.9 * (1. - pop_k) if not P.shield else 0.)
		bubble.position = P.position + P.up * .45
		bubble.scale = Vector3.ONE * r
		bubble.material_override.set_shader_parameter("power", .75 if P.shield else pop_k)
	halo.visible = left.magnet > 0. and P.alive and run and not P.perched
	if halo.visible:
		var u := fposmod(W.time * 1.3, 1.)
		halo.transform = Transform3D(P.basis.orthonormalized().scaled(Vector3.ONE * lerpf(2.3, .8, u)), P.position + P.up * .12)
		var c: Color = COL.magnet
		c.a = .5 * sin(u * PI) * (1. if left.magnet > 2. or fmod(left.magnet, .4) < .2 else .3)
		halo.material_override.set_shader_parameter("col", c)

func _draw_in() -> void:
	for a: float in [-2., 8., 18.]:
		var q := W.sec_at(P.s + a)
		for l in q.loot:
			if l[4] and l[3] in [0, 2] and l[0] > P.s - 2. and l[0] < P.s + 15. and absf(l[1] - P.x) < 8.:
				var n: Node3D = l[4]
				if absf(W.T.y(l[0]) + q.off(l[0], l[1]) + l[2] - P.h) < 6.:
					pulled.append([n, l[3], 0., n.global_position])
					l[4] = null

func _fly(dt: float) -> void:
	for i in range(pulled.size() - 1, -1, -1):
		var e: Array = pulled[i]
		if not is_instance_valid(e[0]):
			pulled.remove_at(i)
			continue
		e[2] += dt * 3.2
		var k: float = e[2]
		var to := P.position + Vector3(0, .5, 0)
		var n: Node3D = e[0]
		n.global_position = (e[3] as Vector3).lerp(to, k * k) + Vector3(0, sin(minf(k, 1.) * PI) * .8, 0)
		n.rotate_y(dt * 9.)
		if k >= 1.:
			pulled.remove_at(i)
			n.queue_free()
			if P.alive:
				P.took.emit(e[1], to)

# ---------------------------------------------------------------- shapes, shared by the models and the HUD
static var _poly := {}
static func poly(k: String) -> PackedVector2Array:
	if _poly.has(k):
		return _poly[k]
	var v := PackedVector2Array()
	match k:
		"magnet":
			for i in 13:
				var a := PI * i / 12.
				v.append(Vector2(cos(a) * .92, sin(a) * .92 + .02))
			v.append_array([Vector2(-.92, -.86), Vector2(-.40, -.86)])
			for i in 13:
				var a := PI - PI * i / 12.
				v.append(Vector2(cos(a) * .40, sin(a) * .40 + .02))
			v.append_array([Vector2(.40, -.86), Vector2(.92, -.86)])
		"shield":
			v = PackedVector2Array([Vector2(0, .98), Vector2(.36, .80), Vector2(.80, .70), Vector2(.80, .05), Vector2(.66, -.38), Vector2(.36, -.74), Vector2(0, -.98), Vector2(-.36, -.74), Vector2(-.66, -.38), Vector2(-.80, .05), Vector2(-.80, .70), Vector2(-.36, .80)])
		"slow": # hourglass
			v = PackedVector2Array([Vector2(-.72, .95), Vector2(.72, .95), Vector2(.72, .74), Vector2(.56, .74), Vector2(.50, .38), Vector2(.14, 0), Vector2(.50, -.38), Vector2(.56, -.74), Vector2(.72, -.74), Vector2(.72, -.95), Vector2(-.72, -.95), Vector2(-.72, -.74), Vector2(-.56, -.74), Vector2(-.50, -.38), Vector2(-.14, 0), Vector2(-.50, .38), Vector2(-.56, .74), Vector2(-.72, .74)])
		"star":
			for i in 10:
				var a := PI * .5 + i * PI / 5.
				v.append(Vector2(cos(a), sin(a)) * (1. if i % 2 == 0 else .46))
		"spark":
			v = PackedVector2Array([Vector2(.22, 1.), Vector2(-.62, -.12), Vector2(-.08, -.12), Vector2(-.22, -1.), Vector2(.62, .18), Vector2(.08, .18)])
	_poly[k] = v
	return v

static func _slab(st: SurfaceTool, p: PackedVector2Array, z: float, r: float, c: Color) -> void:
	var ix := Geometry2D.triangulate_polygon(p)
	for e: float in [1., -1.]:
		st.set_normal(Vector3(0, 0, e))
		st.set_color(c)
		for i in range(0, ix.size(), 3):
			var t := [p[ix[i]], p[ix[i + 1]], p[ix[i + 2]]]
			var cw: bool = (t[1] - t[0]).cross(t[2] - t[0]) < 0.
			if cw != (e > 0.):
				t.reverse()
			for q: Vector2 in t:
				st.add_vertex(Vector3(q.x * r, q.y * r, e * z))
	var turn := 0.
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		turn += a.cross(b)
	for i in p.size():
		var a := p[i] * r
		var b := p[(i + 1) % p.size()] * r
		var nn := Vector2(b.y - a.y, a.x - b.x).normalized() * signf(turn)
		st.set_normal(Vector3(nn.x, nn.y, 0))
		st.set_color(c.darkened(.25))
		var v := [Vector3(a.x, a.y, z), Vector3(a.x, a.y, -z), Vector3(b.x, b.y, z), Vector3(b.x, b.y, z), Vector3(a.x, a.y, -z), Vector3(b.x, b.y, -z)]
		if turn > 0.:
			v = [v[0], v[2], v[1], v[3], v[5], v[4]]
		for q: Vector3 in v:
			st.add_vertex(q)

static func library(L: Dictionary) -> void:
	for k: String in KEYS + ["spark"]:
		var c: Color = COL[k]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_slab(st, poly(k), .13, .56 if k != "spark" else .72, c)
		if k == "magnet":
			for e: float in [-1., 1.]:
				_slab(st, PackedVector2Array([Vector2(e * .66 - .28, -.92), Vector2(e * .66 + .28, -.92), Vector2(e * .66 + .28, -.52), Vector2(e * .66 - .28, -.52)]), .15, .56, Color(.95, .96, 1.))
		elif k == "shield":
			_slab(st, poly("star"), .17, .26, Color(1, 1, 1))
		elif k == "slow":
			_slab(st, PackedVector2Array([Vector2(-.34, .42), Vector2(.34, .42), Vector2(0, .06)]), .16, .56, Color(1., .92, .62))
			_slab(st, PackedVector2Array([Vector2(-.44, -.70), Vector2(.44, -.70), Vector2(0, -.26)]), .16, .56, Color(1., .92, .62))
		var a := st.commit()
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = .28
		m.metallic = .15
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = .55 if k != "spark" else 1.6
		a.surface_set_material(0, m)
		var s := SphereMesh.new()
		s.radius = .92
		s.height = 1.84
		s.radial_segments = 22
		s.rings = 11
		a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s.get_mesh_arrays())
		var g := ShaderMaterial.new()
		g.shader = load("res://shaders/fx.gdshader")
		g.set_shader_parameter("mode", 4)
		g.set_shader_parameter("col", c)
		g.set_shader_parameter("power", .8)
		a.surface_set_material(1, g)
		L["pw_" + k] = [a]
