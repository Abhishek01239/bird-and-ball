class_name RiderModel extends Node3D
## Original small-animal riders and their inflatable rings, modelled in code.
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
	var S := 48
	var M := 18
	for i in S + 1:
		var a := TAU * i / S
		var c := Vector3(cos(a), 0, sin(a))
		# welded chambers: slight pinch at eight seams
		var pinch := 1. - .035 * pow(absf(cos(a * 4.)), 18.)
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
		g.tube("plastic", P, .014, 5, Color(.85, .85, .82))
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
	for n in pet.get_children():
		n.queue_free()
	arms = []
	head = MeshInstance3D.new()
	tail = MeshInstance3D.new()
	# coat, belly, dark, nose
	var C: Array = [[Color(.115, .060, .032), Color(.42, .30, .20), Color(.03, .02, .015)], [Color(.10, .36, .045), Color(.62, .70, .36), Color(.02, .05, .02)], [Color(.40, .10, .025), Color(.055, .03, .025), Color(.75, .68, .58)], [Color(.34, .36, .38), Color(.62, .63, .63), Color(.05, .05, .055)], [Color(.17, .17, .165), Color(.40, .39, .37), Color(.02, .02, .02)]][ch]
	var co: Color = C[0]
	var be: Color = C[1]
	var dk: Color = C[2]
	var m := "fur" if ch != 1 and ch != 3 else "skin"
	var B := func(p: Vector3, s: Vector3, r := Vector3.ZERO) -> Transform3D: return Transform3D(Basis.from_euler(r) * Basis().scaled(s), p)
	var g := Geo.new()
	# seated torso, haunches, feet up on the ring (front is -z)
	g.ball(m, B.call(Vector3(0, .30, .06), Vector3(.165, .22, .15), Vector3(.12, 0, 0)), 18, 12, co)
	g.ball(m, B.call(Vector3(0, .29, .015), Vector3(.125, .18, .125), Vector3(.12, 0, 0)), 16, 10, be)
	for s in [-1., 1.]:
		g.ball(m, B.call(Vector3(s * .12, .20, -.02), Vector3(.075, .075, .14), Vector3(.1, -s * .3, 0)), 12, 8, co)
		g.ball(m, B.call(Vector3(s * .16, .30, -.24), Vector3(.05, .035, .085), Vector3(-.5, -s * .3, 0)), 10, 7, dk if ch != 1 else co)
	var bi := MeshInstance3D.new()
	bi.mesh = g.commit()
	pet.add_child(bi)
	# head
	g = Geo.new()
	var hs := Vector3(.150, .135, .140)
	match ch:
		0:
			g.ball(m, B.call(Vector3.ZERO, hs), 20, 14, co)
			g.ball(m, B.call(Vector3(0, -.035, -.085), Vector3(.092, .062, .075)), 14, 10, Color(.55, .44, .33))
			g.ball("wetblack", B.call(Vector3(0, -.005, -.160), Vector3(.032, .020, .016)), 10, 7, Color(.01, .008, .008))
			for s in [-1., 1.]:
				g.ball(m, B.call(Vector3(s * .128, .075, .015), Vector3(.030, .032, .018)), 10, 7, co * .8)
				for q in 3:
					g.tube("plastic", [Vector3(s * .06, -.035, -.145), Vector3(s * .17, -.02 - q * .022, -.13)], .0016, 3, Color(.8, .78, .72))
		1:
			g.ball(m, B.call(Vector3(0, -.01, 0), Vector3(.165, .105, .145)), 20, 14, co, be)
			for s in [-1., 1.]:
				g.ball(m, B.call(Vector3(s * .105, .085, -.045), Vector3(.055, .055, .052)), 14, 10, co)
				g.ball("wetblack", B.call(Vector3(s * .118, .092, -.072), Vector3(.042, .042, .036)), 12, 8, Color(.55, .22, .015))
				g.ball("wetblack", B.call(Vector3(s * .124, .094, -.098), Vector3(.012, .030, .014)), 10, 7, Color(.005, .005, .005))
		2:
			g.ball(m, B.call(Vector3.ZERO, Vector3(.165, .135, .140)), 20, 14, co)
			g.ball(m, B.call(Vector3(0, -.035, -.090), Vector3(.070, .050, .070)), 14, 10, dk)
			g.ball("wetblack", B.call(Vector3(0, -.012, -.158), Vector3(.024, .017, .014)), 10, 7, Color(.01, .008, .008))
			for s in [-1., 1.]:
				g.ball(m, B.call(Vector3(s * .115, .110, .01), Vector3(.050, .062, .024), Vector3(0, 0, -s * .4)), 12, 8, dk)
				g.ball(m, B.call(Vector3(s * .115, .108, -.008), Vector3(.030, .042, .018), Vector3(0, 0, -s * .4)), 10, 7, co * .4)
				g.ball(m, B.call(Vector3(s * .105, -.02, -.075), Vector3(.045, .040, .040)), 12, 8, dk)
				g.ball(m, B.call(Vector3(s * .062, .072, -.108), Vector3(.026, .014, .020)), 10, 7, dk)
		3:
			g.ball(m, B.call(Vector3.ZERO, Vector3(.152, .142, .148)), 20, 14, co, be)
			for s in [-1., 1.]:
				g.ball(m, B.call(Vector3(s * .035, -.042, -.120), Vector3(.050, .040, .045)), 12, 8, be * 1.1)
				for q in 3:
					g.tube("plastic", [Vector3(s * .05, -.045, -.150), Vector3(s * .17, -.03 - q * .022, -.14)], .0016, 3, Color(.8, .78, .72))
			g.ball("wetblack", B.call(Vector3(0, -.012, -.150), Vector3(.026, .018, .016)), 10, 7, Color(.01, .01, .01))
		4:
			g.ball(m, B.call(Vector3.ZERO, Vector3(.158, .132, .140)), 20, 14, co)
			g.ball(m, B.call(Vector3(0, -.03, -.095), Vector3(.060, .046, .078)), 14, 10, Color(.62, .60, .56))
			g.ball("wetblack", B.call(Vector3(0, -.008, -.172), Vector3(.022, .017, .014)), 10, 7, Color(.01, .008, .008))
			for s in [-1., 1.]:
				g.ball(m, B.call(Vector3(s * .068, .018, -.092), Vector3(.060, .034, .045), Vector3(0, s * .5, s * .35)), 12, 8, dk)
				g.ball(m, B.call(Vector3(s * .075, .066, -.092), Vector3(.045, .014, .030), Vector3(0, s * .5, s * .3)), 10, 7, Color(.62, .60, .56))
				g.ball(m, B.call(Vector3(s * .105, .115, .01), Vector3(.040, .048, .022), Vector3(0, 0, -s * .35)), 12, 8, be)
	if ch != 1:
		for s in [-1., 1.]:
			g.ball("wetblack", B.call(Vector3(s * .062, .030, -.122 if ch != 3 else -.128), Vector3(.021, .024, .016) * (1.35 if ch == 3 else 1.)), 12, 8, Color(.006, .005, .005))
			g.ball("ceramic", B.call(Vector3(s * .056, .040, -.138 if ch != 3 else -.148), Vector3(.006, .006, .004)), 6, 5, Color.WHITE)
	head.mesh = g.commit()
	head.position = Vector3(0, .565, -.01)
	pet.add_child(head)
	for s in [-1., 1.]:
		g = Geo.new()
		g.ball(m, B.call(Vector3(0, -.02, -.075), Vector3(.042, .042, .115)), 12, 8, co)
		g.ball(m, B.call(Vector3(0, -.035, -.185), Vector3(.036, .026, .042)), 10, 7, dk if ch != 1 else co)
		var a := MeshInstance3D.new()
		a.mesh = g.commit()
		a.position = Vector3(s * .14, .40, .02)
		pet.add_child(a)
		arms.append(a)
	g = Geo.new()
	match ch:
		0:
			g.ball(m, B.call(Vector3(0, 0, .15), Vector3(.055, .032, .20)), 12, 8, co)
		2, 4:
			for q in 7:
				var a := q / 6.
				g.ball(m, B.call(Vector3(0, a * a * .16, .05 + a * .30), Vector3(.07, .07, .055) * (1.05 - absf(a - .55) * .7)), 12, 8, (co if q % 2 == 0 else (co * 1.9 if ch == 2 else dk)))
		3:
			for s in [-1., 1.]:
				g.ball(m, B.call(Vector3(s * .05, 0, .12), Vector3(.05, .015, .10), Vector3(0, s * .4, 0)), 10, 6, dk)
	if not g.b.is_empty():
		tail.mesh = g.commit()
	tail.position = Vector3(0, .24, .17)
	pet.add_child(tail)
	pet.position = Vector3(0, .05, .05)

func pose(dt: float, P: PlayerTube) -> void:
	if arms.is_empty():
		return
	t += dt
	var q := P.squash
	body.scale = Vector3(1. - q * .45, 1. + q, 1. - q * .45)
	body.position.y = .35
	body.rotation = Vector3(-P.flip, 0, clampf(P.vx * .018, -.25, .25))
	ring.position.y = -.35
	pet.position = Vector3(0, -.30, .05)
	lean = lerpf(lean, clampf(P.vx * .05, -.55, .55), 1. - exp(-dt * 9.))
	var dn := 1. if P.duck > 0. else 0.
	pet.scale.y = lerpf(pet.scale.y, 1. - dn * .38, 1. - exp(-dt * 18.))
	pet.rotation = Vector3(-.10 - dn * .3 + (.22 if P.boosting else 0.) * -1., 0, -lean * .5)
	head.rotation = Vector3(.10 + sin(t * 2.1) * .04 + (.25 if P.air else 0.), -lean * .9 + sin(t * .7) * .10, -lean * .35)
	for i in 2:
		var s := -1. if i == 0 else 1.
		var a: Node3D = arms[i]
		var upv := 1.9 + sin(t * 13. + i) * .25 if P.air and P.air_t > .18 else -.35
		a.rotation = Vector3(lerpf(a.rotation.x, upv, 1. - exp(-dt * 12.)), -s * .45, 0)
	tail.rotation = Vector3(sin(t * 5.) * .10, sin(t * 3.3) * .3 + lean, 0)
	visible = P.safe <= 0. or fmod(P.safe, .2) > .07 or P.safe > 1.5
