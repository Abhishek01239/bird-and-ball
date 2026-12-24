class_name RiderModel extends Node3D
## Original small-animal riders (sculpted by tools/make_riders.py) and their inflatable rings, modelled in code.
const CHARS := [["PIP", "Otter", 0], ["MOSS", "Tree frog", 150], ["EMBER", "Red panda", 400], ["DOT", "Seal pup", 800], ["RASCAL", "Raccoon", 1400], ["KAI", "River runner", 0], ["MIKA", "Wave dancer", 600]]
const FIRST := 5 ## the rider a new player starts with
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
	kid = {}
	hangs = []
	var at := {}
	for nm: String in R.parts:
		var e: Array = R.parts[nm]
		var n := head if nm == "head" else (tail if nm == "tail" else MeshInstance3D.new())
		n.mesh = e[1]
		n.position = e[0]
		for i in e[1].get_surface_count():
			n.set_surface_override_material(i, _own(e[1].surface_get_name(i), ch))
		at[nm] = n
		var up: Node = pet
		if nm.length() == 3 and nm.left(2) in ["fo", "sh", "ft"]:
			up = at[{fo = "up", sh = "th", ft = "sh"}[nm.left(2)] + nm[2]]
		elif nm == "head" and R.parts.has("upL") or nm.begins_with("up"):
			up = at.body
		up.add_child(n)
		if nm.begins_with("arm"):
			arms.append(n)
	if R.parts.has("upL"):
		head.scale = Vector3.ONE * 1.12
		kid = at
		now = POSE.rest.duplicate()
	pet.position = Vector3(0, .05, .05)

static var sculpts := {}
static func sculpt(ch: int) -> RiderMesh:
	if not sculpts.has(ch):
		sculpts[ch] = load("res://assets/rider/rider%d.res" % ch)
	return sculpts[ch]

const BIG := 1.18 ## drawn a little larger than it collides, so near misses feel fair
const PET := 1.12
const KIND := {cloth = 0, gloss = 1, lens = 2, eye = 3, white = 1, vinyl = 4, car = 5, glass = 6, trim = 7, chrome = 8, lampw = 9, lampr = 9, fur = 10, skin = 10}
static var mats := {}
static func material(n: String) -> ShaderMaterial:
	if not mats.has(n):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/hero.gdshader")
		m.set_shader_parameter("kind", KIND[n])
		if not n in ["glass", "trim", "lampw", "lampr", "chrome"]:
			m.next_pass = ink(0, .0011 if n in ["eye", "white", "lens"] else .0017)
		mats[n] = m
	return mats[n]

static func ink(swing := 0, w := .0017) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ink.gdshader")
	m.set_shader_parameter("swing", swing)
	m.set_shader_parameter("width", w)
	return m

const EYES := {5: Color("1b86f0"), 6: Color("10b487")}
var hangs := [] ## materials that swing: hair, scarf and their contours
var face: ShaderMaterial
func _own(n: String, ch: int) -> ShaderMaterial:
	if not n in ["hair", "scarf", "face"]:
		return material(n)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	m.next_pass = ink({hair = 1, scarf = 2}.get(n, 0), .0013 if n == "hair" else .0016)
	if n == "face":
		face = m
		m.set_shader_parameter("iris", EYES[ch])
		m.set_shader_parameter("brow_col", [Color("26336e"), Color("c9507e")][ch - 5])
		m.set_shader_parameter("lash", float(ch - 5))
	else:
		hangs.append(m)
		hangs.append(m.next_pass)
	return m

# ---- anime riders: every pose is a set of targets, everything glides from one to the next
## hl hr hands, fl fr feet (metres round the seat), b lean of the back (x forward, y turn, z sideways), h the same for the head, u lift of the seat,
## face: open, glad, hurt, brow, lift, gape, smile
const POSE := {
	rest = {hl = Vector3(-.40, .335, -.04), hr = Vector3(.40, .335, -.04), fl = Vector3(-.13, .395, -.47), fr = Vector3(.13, .395, -.47), b = Vector3(.10, 0, 0), h = Vector3.ZERO, u = 0., open = 1., glad = 0., hurt = 0., brow = 0., lift = 0., gape = 0., smile = .7},
	boost = {hl = Vector3(-.36, .33, -.18), hr = Vector3(.15, .74, -.42), fl = Vector3(-.12, .40, -.46), fr = Vector3(.13, .40, -.46), b = Vector3(-.30, .10, 0), h = Vector3(.16, 0, 0), u = .01, open = .92, brow = .8, gape = .75, smile = .9},
	rise = {hl = Vector3(-.36, 1.02, -.06), hr = Vector3(.36, 1.02, -.06), fl = Vector3(-.17, .50, -.47), fr = Vector3(.17, .44, -.48), b = Vector3(.16, 0, 0), h = Vector3(.18, 0, 0), u = .05, open = 1.12, lift = 1., gape = 1., smile = 1.},
	fall = {hl = Vector3(-.50, .74, .02), hr = Vector3(.50, .74, .02), fl = Vector3(-.19, .47, -.45), fr = Vector3(.18, .52, -.45), b = Vector3(-.06, 0, 0), h = Vector3(-.26, 0, 0), u = .08, open = 1.2, lift = 1.3, gape = .55, smile = .1},
	land = {hl = Vector3(-.37, .33, -.14), hr = Vector3(.37, .33, -.14), fl = Vector3(-.17, .37, -.48), fr = Vector3(.17, .37, -.48), b = Vector3(-.34, 0, 0), h = Vector3(-.10, 0, 0), u = -.03, open = .15, hurt = 0., brow = .5, gape = .3, smile = .4},
	hit = {hl = Vector3(-.17, .80, -.24), hr = Vector3(.20, .74, -.26), fl = Vector3(-.20, .54, -.44), fr = Vector3(.17, .46, -.46), b = Vector3(.42, .20, .10), h = Vector3(-.28, .2, .15), u = .04, hurt = 1., brow = -1., gape = .7, smile = -.6},
	duck = {hl = Vector3(-.30, .33, -.24), hr = Vector3(.30, .33, -.24), fl = Vector3(-.13, .38, -.47), fr = Vector3(.13, .38, -.47), b = Vector3(-1.0, 0, 0), h = Vector3(.30, 0, 0), u = -.03, open = .8, brow = .6, gape = .2, smile = .2},
	cheer = {hl = Vector3(-.33, .40, -.08), hr = Vector3(.24, 1.06, -.08), fl = Vector3(-.14, .40, -.47), fr = Vector3(.15, .45, -.47), b = Vector3(.10, -.12, .12), h = Vector3(.12, .10, -.14), u = .02, glad = 1., lift = .8, gape = 1., smile = 1.},
	wave = {hl = Vector3(-.40, .335, -.06), hr = Vector3(.42, .92, -.14), fl = Vector3(-.13, .395, -.47), fr = Vector3(.13, .395, -.47), b = Vector3(.12, 0, -.06), h = Vector3(.04, 0, -.10), u = 0., open = 1.05, lift = .5, gape = .6, smile = 1.}}
var kid := {}
var now := {}
var act := "" ## short reaction and the time it has left
var act_t := 0.
var blink := 2.
var hang := Vector3.ZERO
var hang_v := Vector3.ZERO
var was := Vector3.ZERO

func react(k: String, secs := .8) -> void:
	if act != "hit" or act_t <= 0. or k == "hit":
		act = k
		act_t = secs

func _kid(dt: float, P: PlayerTube) -> void:
	act_t -= dt
	var k := "rest"
	if act_t > 0.:
		k = act
	elif P.run and P.duck > 0.:
		k = "duck"
	elif P.air and P.air_t > .12:
		k = "rise" if P.vy > -1.5 else "fall"
	elif P.run and P.boosting:
		k = "boost"
	elif not P.run and fmod(t, 7.) < 2.6:
		k = "wave"
	var G: Dictionary = POSE[k]
	var rate := 1. - exp(-dt * {hit = 24., land = 22., duck = 18., cheer = 13., rest = 8.}.get(k, 11.))
	for q: String in now:
		now[q] = lerp(now[q], G.get(q, POSE.rest[q]), rate)
	var L := lean
	var S := sin(t * 2.3)
	var body_: Node3D = kid.body
	var b: Vector3 = now.b
	pet.scale = Vector3.ONE * PET
	pet.rotation = Vector3.ZERO
	pet.position.y += now.u
	# the back bends round the hips
	var B := Basis.from_euler(Vector3(b.x + S * .012, b.y - L * .30, b.z - L * .42))
	var hip := Vector3(0, .24, .03)
	body_.transform = Transform3D(B, hip - B * hip + Vector3(0, S * .004, 0))
	var h: Vector3 = now.h
	head.rotation = Vector3(h.x - b.x * .75 + S * .02, h.y - L * .55 + sin(t * .7) * .07 * (1. - minf(absf(L) * 3., 1.)), h.z + L * .22 - b.z * .6)
	# hands and feet to their places; in a turn the inner hand trails in the water
	var hl: Vector3 = now.hl + Vector3(-.10, -.10, .05) * maxf(-L, 0.) * 1.6 + Vector3(.02, .12, -.04) * maxf(L, 0.)
	var hr: Vector3 = now.hr + Vector3(.10, -.10, .05) * maxf(L, 0.) * 1.6 + Vector3(-.02, .12, -.04) * maxf(-L, 0.)
	if k == "fall":
		hl.y += sin(t * 17.) * .10
		hr.y += sin(t * 17. + 1.) * .10
	elif k == "wave":
		hr += Vector3(sin(t * 9.) * .09, 0, 0)
	elif k == "cheer":
		hr.y += absf(sin(t * 10.)) * .07 - .05
	var I := body_.transform.affine_inverse()
	for s in [-1., 1.]:
		var n := "L" if s < 0. else "R"
		_limb(kid["up" + n], kid["fo" + n], I * (hl if s < 0. else hr), .165, .195, I.basis * Vector3(s * .75, -.35, .55), Vector3(-s * .35, -.9, -.2))
		var f: Vector3 = now.fl if s < 0. else now.fr
		f += Vector3(0, sin(t * 6. + s) * .012 * minf(P.vs * .05, 1.), 0)
		_limb(kid["th" + n], kid["sh" + n], f, .265, .235, Vector3(s * .22, 1., -.1), Vector3(0, .25, -1.))
		var ft: Node3D = kid["ft" + n]
		var sb: Basis = (kid["th" + n] as Node3D).basis * (kid["sh" + n] as Node3D).basis
		ft.basis = sb.inverse() * Basis.from_euler(Vector3(.62 + sin(t * 6. + s) * .05, -s * .16, 0))
	# hair and scarf: a damped spring pulled by speed, turns and falls
	var pull := Vector3(-P.vx * .05, clampf(-P.vy * .055, -.5, .8) - .10, clampf(P.vs * .030, 0., .75)) + Vector3(0, clampf(-P.squash_v * .05, -.4, .4), 0)
	pull = B.inverse() * pull
	hang_v += ((pull - hang) * 60. - hang_v * 9.) * dt
	hang += hang_v * dt
	hang = hang.limit_length(1.1)
	var stir := clampf(P.vs * .05, .12, 1.3)
	for m: ShaderMaterial in hangs:
		m.set_shader_parameter("bend", hang)
		m.set_shader_parameter("stir", stir)
	blink -= dt
	if blink < -.13:
		blink = randf_range(1.6, 4.2)
	var o: float = now.open * (.06 if blink < 0. else 1.)
	for q in [["open", o], ["glad", now.glad], ["hurt", now.hurt], ["brow", now.brow], ["lift", now.lift], ["gape", now.gape], ["smile", now.smile], ["look", Vector2(clampf(-L * 1.4, -1., 1.) + sin(t * .9) * .25, -h.x * 1.2)]]:
		face.set_shader_parameter(q[0], q[1])

## two-bone reach: a from its joint to the middle, c from there to the hand or foot; both hang along -y
static func _limb(a: Node3D, c: Node3D, to: Vector3, la: float, lc: float, pole: Vector3, front: Vector3) -> void:
	var v := to - a.position
	var d := clampf(v.length(), absf(la - lc) + .02, (la + lc) * .998)
	var x := v.normalized()
	var ca := clampf((la * la + d * d - lc * lc) / (2. * la * d), -1., 1.)
	var p := (pole - x * pole.dot(x)).normalized()
	var mid := (x * ca + p * sqrt(1. - ca * ca)) * la
	var A := _aim(mid, front)
	a.basis = A
	c.basis = A.inverse() * _aim(x * d - mid, front)

static func _aim(dir: Vector3, front: Vector3) -> Basis:
	var y := -dir.normalized()
	var z := -(front - y * front.dot(y))
	z = z.normalized() if z.length() > .01 else y.cross(Vector3.RIGHT).normalized()
	return Basis(y.cross(z), y, z)

func pose(dt: float, P: PlayerTube) -> void:
	if arms.is_empty() and kid.is_empty():
		return
	t += dt
	var q := P.squash
	body.scale = Vector3(1. - q * .45, 1. + q, 1. - q * .45) * BIG
	body.position.y = .35 * BIG
	body.rotation = Vector3(-P.flip, 0, clampf(P.vx * .018, -.25, .25))
	ring.position.y = -.35
	pet.position = Vector3(0, -.30, .05)
	lean = lerpf(lean, clampf(P.vx * .05, -.55, .55), 1. - exp(-dt * 9.))
	if not kid.is_empty():
		_kid(dt, P)
		visible = P.safe <= 0. or fmod(P.safe, .2) > .07 or P.safe > 1.5
		return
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
