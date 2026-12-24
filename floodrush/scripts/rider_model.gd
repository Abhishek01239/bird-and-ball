class_name RiderModel extends Node3D
## Original small-animal riders (sculpted by tools/make_riders.py) and their inflatable rings, modelled in code.
const CHARS := [["PIP", "Otter", 0], ["MOSS", "Tree frog", 150], ["EMBER", "Red panda", 400], ["DOT", "Seal pup", 800], ["RASCAL", "Raccoon", 1400]]
const TUBES := [["CLASSIC", 0], ["LIFEGUARD", 100], ["CITRUS", 250], ["DONUT", 500], ["MIDNIGHT", 900], ["GOLD RUSH", 2000]]
var body := Node3D.new() ## everything that flips
var ring := MeshInstance3D.new()
var pet := Node3D.new()
var head := MeshInstance3D.new()
var arms := []
var tail := MeshInstance3D.new()
var t := 0.
var lean := 0.
var low := 1.

func _ready() -> void:
	add_child(body)
	body.add_child(ring)
	body.add_child(pet)

static func ring_mesh(k: int) -> ArrayMesh:
	var g := Geo.new()
	var R := .415
	var r := .175
	var A: Color = [Color(.010, .115, .62), Color(.72, .035, .02), Color(.92, .30, .01), Color(.62, .36, .17), Color(.018, .022, .05), Color(.85, .48, .06)][k]
	var B: Color = [Color(.80, .84, .86), Color(.86, .86, .84), Color(.95, .70, .06), Color(.86, .22, .42), Color(.10, .55, .72), Color(.95, .78, .35)][k]
	var bf := g.buf("vinyl")
	var S := 72
	var M := 40
	for i in S + 1:
		var a := TAU * i / S
		var c := Vector3(cos(a), 0, sin(a))
		# welded chambers: slight pinch at eight seams
		var pinch := 1. - .045 * pow(absf(cos(a * 4.)), 60.)
		for j in M + 1:
			var b := TAU * j / M
			var n := c * cos(b) + Vector3.UP * sin(b)
			var col := A
			match k:
				0, 4, 5:
					if absf(fposmod(b - .55, TAU) - .22) < .20 or absf(fposmod(b - 2.1, TAU) - .22) < .14:
						col = B
				1:
					if int(floorf(a / TAU * 8.)) % 2 == 0:
						col = B
				2:
					col = B if absf(cos(a * 4.)) > .16 and sin(b) > .2 else A
				3:
					col = B if sin(b) > -.05 + .14 * sin(a * 7.) + .07 * sin(a * 11.) else A
			g.vert(bf, c * R + n * r * pinch + Vector3(0, r, 0), n, Vector3(-c.z, 0, c.x), col, Vector2(a * R, b * r))
	for i in S:
		for j in M:
			var a := i * (M + 1) + j
			var b := a + M + 1
			bf.ix.append_array([a, b, a + 1, a + 1, b, b + 1])
	# floor, rope grips and valve
	g.lathe("vinyl", Kit.O(0, .05), [Vector2(.33, 0), Vector2(.2, -.02), Vector2(0, -.02)], 20, A.darkened(.35))
	for q in 4:
		var a := PI * .25 + q * PI * .5
		var P := []
		for i in 7:
			var u := (i / 6. - .5) * .62
			var c := Vector3(cos(a + u), 0, sin(a + u))
			P.append(c * (R + r + .015 + .035 * cos(u * 5.)) + Vector3(0, r + .02, 0))
		g.tube("plastic", P, .017, 8, Color(.85, .85, .82))
		for e in [0, 6]:
			g.ball("plastic", Transform3D(Basis().scaled(Vector3(.034, .030, .034)), P[e]), 10, 7, Color(.85, .85, .82))
	g.lathe("plastic", Kit.O(R * .8, r * 1.72, R * .72), [Vector2(.03, 0), Vector2(.03, .03), Vector2(.018, .05), Vector2(0, .05)], 10, B)
	if k == 3:
		for q in 60:
			var a := q * 2.399
			var b := .5 + fmod(q * .618, 1.) * 2.1
			var c := Vector3(cos(a), 0, sin(a))
			var n := c * cos(b) + Vector3.UP * sin(b)
			var o := c * R + n * r + Vector3(0, r, 0)
			g.ball("plastic", Transform3D(Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, a * 3.).scaled(Vector3(.008, .006, .022)), o), 6, 4, [Color(.9, .8, .1), Color(.1, .5, .8), Color(.9, .9, .9), Color(.2, .7, .25)][q % 4])
	return g.commit()

func build(ch: int, tb: int) -> void:
	ring.mesh = ring_mesh(tb)
	for i in ring.mesh.get_surface_count():
		var m := ring.mesh.surface_get_material(i)
		if m == Mats.of("vinyl"):
			ring.set_surface_override_material(i, material("vinyl"))
	for n in pet.get_children():
		n.queue_free()
	arms = []
	head = MeshInstance3D.new()
	tail = MeshInstance3D.new()
	var R := sculpt(ch)
	for nm: String in R.parts:
		var e: Array = R.parts[nm]
		var n := head if nm == "head" else (tail if nm == "tail" else MeshInstance3D.new())
		n.mesh = e[1]
		n.position = e[0]
		for i in e[1].get_surface_count():
			n.set_surface_override_material(i, material(e[1].surface_get_name(i)))
		pet.add_child(n)
		if nm.begins_with("arm"):
			arms.append(n)
		if e[2] != null:
			n.add_child(_coat(e[2]))
	pet.position = Vector3(0, .05, .05)

static var sculpts := {}
static func sculpt(ch: int) -> RiderMesh:
	if not sculpts.has(ch):
		sculpts[ch] = load("res://assets/rider/rider%d.res" % ch)
	return sculpts[ch]

const BIG := 1.18 ## drawn a little larger than it collides, so near misses feel fair
const PET := 1.12
const LAYERS := [0, 5, 10] ## coats of hair at each graphics level
func _coat(mesh: Mesh) -> MultiMeshInstance3D:
	var k: int = LAYERS[Perf.level]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = maxi(k, 1)
	mm.visible_instance_count = k
	for i in k:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color((i + 1.) / k, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material("shell")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

const KIND := {cloth = 0, gloss = 1, lens = 2, eye = 3, white = 1, vinyl = 4, car = 5, glass = 6, trim = 7, chrome = 8, lampw = 9, lampr = 9}
static var mats := {}
static func material(n: String) -> ShaderMaterial:
	if n == "shell":
		n = "fur"
	if not mats.has(n):
		var m := ShaderMaterial.new()
		if n == "fur":
			m.shader = load("res://shaders/fur.gdshader")
			var raw := FileAccess.get_file_as_bytes("res://assets/rider/strands.bin")
			var L: Array[Image] = []
			for i in 64:
				L.append(Image.create_from_data(64, 64, false, Image.FORMAT_RG8, raw.slice(i * 8192, (i + 1) * 8192)))
			var t := ImageTexture3D.new()
			t.create(Image.FORMAT_RG8, 64, 64, 64, false, L)
			m.set_shader_parameter("hair", t)
		else:
			m.shader = load("res://shaders/hero.gdshader")
			m.set_shader_parameter("kind", KIND[n])
			m.set_shader_parameter("foam_t", Mats.tex("foam"))
		mats[n] = m
	return mats[n]

func pose(dt: float, P: PlayerTube) -> void:
	if arms.is_empty():
		return
	t += dt
	var q := P.squash
	body.scale = Vector3(1. - q * .45, 1. + q, 1. - q * .45) * BIG
	body.position.y = .35 * BIG
	body.rotation = Vector3(-P.flip, 0, clampf(P.vx * .018, -.25, .25))
	ring.position.y = -.35
	pet.position = Vector3(0, -.30, .05)
	lean = lerpf(lean, clampf(P.vx * .05, -.55, .55), 1. - exp(-dt * 9.))
	var dn := 1. if P.duck > 0. else 0.
	low = lerpf(low, 1. - dn * .38, 1. - exp(-dt * 18.))
	pet.scale = Vector3(PET, PET * low, PET)
	pet.rotation = Vector3(-.10 - dn * .3 + (.22 if P.boosting else 0.) * -1., 0, -lean * .5)
	head.rotation = Vector3(.10 + sin(t * 2.1) * .04 + (.25 if P.air else 0.), -lean * .9 + sin(t * .7) * .10, -lean * .35)
	for i in 2:
		var s := -1. if i == 0 else 1.
		var a: Node3D = arms[i]
		var upv := 1.9 + sin(t * 13. + i) * .25 if P.air and P.air_t > .18 else -.35
		a.rotation = Vector3(lerpf(a.rotation.x, upv, 1. - exp(-dt * 12.)), -s * .45, 0)
	tail.rotation = Vector3(sin(t * 5.) * .10, sin(t * 3.3) * .3 + lean, 0)
	visible = P.safe <= 0. or fmod(P.safe, .2) > .07 or P.safe > 1.5
