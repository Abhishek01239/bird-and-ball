class_name City
## Modelled buildings: podium with shopfronts, storeys with ledges, pilasters and balconies, setbacks, parapets and roof plant.
## Wall surfaces use photographed facade materials (colour, normal, roughness, lit windows).
const F := { # metres per texture repeat, glassiness, floor height
	glass = [34., .75, 3.4], ribbon = [27., .55, 3.4], brick = [20., .1, 3.3], stone = [19.5, .1, 3.3], brown = [20., .1, 3.3], brownlit = [20., .1, 3.3], tower = [52., .25, 3.3], towerlit = [52., .25, 3.3], grid = [84., .2, 2.6], grid2 = [84., .2, 2.6]}
static var mats := {}

static func fmat(n: String) -> ShaderMaterial:
	if not mats.has(n):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/facade.gdshader")
		m.set_shader_parameter("tc", load("res://assets/facade/%s_c.webp" % n))
		m.set_shader_parameter("tn", load("res://assets/facade/%s_n.jpg" % n))
		m.set_shader_parameter("glass", F[n][1])
		m.set_shader_parameter("gain", 1.35)
		m.set_shader_parameter("cells", {glass = 24., ribbon = 12., tower = 16., towerlit = 16., grid = 40., grid2 = 40.}.get(n, 6.))
		mats[n] = m
	return mats[n]

static func _walls(b: MB, w: float, d: float, y0: float, y1: float, rep: float, u0 := 0.) -> void:
	var c := [Vector2(-w, d) * .5, Vector2(w, d) * .5, Vector2(w, -d) * .5, Vector2(-w, -d) * .5]
	var u := u0
	for i in 4:
		var p: Vector2 = c[i]
		var q: Vector2 = c[(i + 1) % 4]
		var L := p.distance_to(q) / rep
		var a := b.vert(Vector3(p.x, y0, p.y), Color.WHITE, Vector2(-u, -y0 / rep))
		b.vert(Vector3(q.x, y0, q.y), Color.WHITE, Vector2(-u - L, -y0 / rep))
		b.vert(Vector3(q.x, y1, q.y), Color.WHITE, Vector2(-u - L, -y1 / rep))
		b.vert(Vector3(p.x, y1, p.y), Color.WHITE, Vector2(-u, -y1 / rep))
		b.tri(a, a + 2, a + 1)
		b.tri(a, a + 3, a + 2)
		u += L

## returns [near mesh, far mesh]
static func build(face: String, w: float, d: float, tiers: Array, r: RandomNumberGenerator, mast := false) -> Array:
	var rep: float = F[face][0]
	var fl: float = F[face][2]
	var wall := MB.new()
	wall.tw = -1.
	var lw := MB.new()
	lw.tw = -1.
	var con := MB.new()
	var lc := MB.new()
	var gl := MB.new()
	var sg := MB.new()
	var stone: Color = [Color(.50, .47, .43), Color(.42, .41, .40), Color(.56, .50, .43), Color(.36, .35, .36)][r.randi() % 4]
	var metal := Color(.16, .17, .19)
	var old := face in ["brick", "stone", "brown", "brownlit"]
	var ph := 5.2
	# podium: recessed shop glazing between piers, fascia, awnings, entrance canopy
	con.box(Vector3(0, -4, 0), Vector3(w + .5, 4.35, d + .5), stone.darkened(.35))
	lc.box(Vector3(0, -4, 0), Vector3(w + .5, 4. + ph, d + .5), stone.darkened(.3))
	for side in 4:
		var L := w if side % 2 == 0 else d
		var D := d if side % 2 == 0 else w
		var B := Basis(Vector3.UP, side * PI / 2.)
		var bays := maxi(3, int(L / 4.4))
		var bw := L / bays
		var door := r.randi() % bays
		for i in bays + 1:
			con.box(B * Vector3(-L * .5 + i * bw, .3, D * .5 - .05), Vector3(.62, ph - .3, .62), stone, B)
		for i in bays:
			var cx := -L * .5 + (i + .5) * bw
			var lit := r.randf() < .72
			var warm: Color = [Color(1, .78, .50), Color(1, .90, .74), Color(.80, .90, 1)][r.randi() % 3]
			var inside := Color(warm.r * .55, warm.g * .55, warm.b * .55, .55) if lit else Color(.03, .035, .04, 1)
			# interior: back wall, counter and shelves seen through the opening
			gl.box(B * Vector3(cx, .3, D * .5 - 2.2), Vector3(bw - .5, 3.7, .1), inside, B)
			con.box(B * Vector3(cx, .3, D * .5 - 1.2), Vector3(bw - .5, .06, 2.2), stone.darkened(.5), B)
			con.box(B * Vector3(cx + r.randf_range(-.6, .6), .3, D * .5 - 1.5), Vector3(bw * .4, 1.0, .5), Color(.30, .20, .13), B)
			con.box(B * Vector3(cx, .3, D * .5 - .55), Vector3(bw - .6, .55, .16), metal, B)
			for q in 3:
				con.box(B * Vector3(cx - bw * .5 + .5 + q * (bw - 1.) * .5, .3, D * .5 - .5), Vector3(.07, 3.6, .09), metal, B)
			con.box(B * Vector3(cx, 2.95, D * .5 - .5), Vector3(bw - .6, .08, .09), metal, B)
			if i == door:
				con.box(B * Vector3(cx, 3.05, D * .5 + .9), Vector3(bw * .9, .18, 2.0), metal, B)
				con.box(B * Vector3(cx, .3, D * .5 + .3), Vector3(bw * .8, .12, 1.2), stone, B)
			elif r.randf() < .45:
				var ac: Color = [Color(.36, .07, .06), Color(.06, .16, .11), Color(.08, .11, .22), Color(.42, .37, .27)][r.randi() % 4]
				con.quad(B * Vector3(cx - bw * .44, 3.75, D * .5 + .1), B * Vector3(cx + bw * .44, 3.75, D * .5 + .1), B * Vector3(cx + bw * .44, 3.05, D * .5 + 1.35), B * Vector3(cx - bw * .44, 3.05, D * .5 + 1.35), ac)
				con.box(B * Vector3(cx, 2.83, D * .5 + 1.35), Vector3(bw * .88, .24, .03), ac.lightened(.1), B)
			if r.randf() < .55:
				var sc: Color = [Color(.85, .93, 1, .35), Color(1, .55, .25, .35), Color(.35, .85, .95, .35), Color(1, .25, .25, .35), Color(.95, .85, .45, .35)][r.randi() % 5]
				var n := r.randi_range(4, 8)
				for q in n:
					sg.box(B * Vector3(cx + (q - n * .5 + .5) * .36, 4.12, D * .5 + .30), Vector3(.23 if q % 3 else .10, .46 if q % 2 else .34, .07), sc, B)
		con.box(B * Vector3(0, 3.95, D * .5 - .02), Vector3(L + .3, .8, .5), stone.darkened(.12), B)
		con.box(B * Vector3(0, ph - .35, D * .5), Vector3(L + .9, .4, .9), stone.lightened(.05), B)
	con.box(Vector3(0, ph - .1, 0), Vector3(w + .3, .2, d + .3), stone.darkened(.3))
	var y := ph
	for ti in tiers.size():
		var q: Array = tiers[ti] # [width factor, height]
		var tw: float = w * q[0]
		var td: float = d * q[0]
		var h: float = roundf(q[1] / fl) * fl
		_walls(wall, tw, td, y, y + h, rep)
		_walls(lw, tw, td, y, y + h, rep)
		var ribs := 3 if old else 2
		for side in 4:
			var L := tw if side % 2 == 0 else td
			var D := td if side % 2 == 0 else tw
			var B := Basis(Vector3.UP, side * PI / 2.)
			con.box(B * Vector3(-L * .5, y, D * .5), Vector3(.85, h, .85), stone.darkened(.05), B)
			if face == "ribbon" or face == "glass":
				for i in range(1, 5):
					con.box(B * Vector3(-L * .5 + i * L / 5., y, D * .5 + .12), Vector3(.16, h, .34), Color(.40, .42, .45), B)
			elif not old:
				for i in range(1, ribs + 1):
					con.box(B * Vector3(-L * .5 + i * L / (ribs + 1), y, D * .5), Vector3(.6, h, .5), stone, B)
			var step := 1 if old else 4
			var f := step
			while f * fl < h - 1.:
				con.box(B * Vector3(0, y + f * fl - .14, D * .5), Vector3(L + .1, .26, .42 if old else .3), stone.lightened(.04), B)
				f += step
			if old and side % 2 == 0 and h < 48.:
				# balconies with slab, rails and door reveal
				for col in [-.27, .27]:
					var g := 1
					while g * fl < h - 2.:
						var o := B * Vector3(L * col, y + g * fl, D * .5 + .75)
						con.box(o, Vector3(3.2, .16, 1.5), stone.lightened(.05), B)
						con.box(o + B * Vector3(0, 1.0, .72), Vector3(3.2, .07, .07), metal, B)
						for e in 9:
							con.box(o + B * Vector3(-1.56 + e * .39, .16, .72), Vector3(.035, .86, .035), metal, B)
						for e in [-1.57, 1.57]:
							con.box(o + B * Vector3(e, 1.0, 0), Vector3(.07, .07, 1.45), metal, B)
							con.box(o + B * Vector3(e, .16, .1), Vector3(.035, .86, .035), metal, B)
						if r.randf() < .4:
							con.box(o + B * Vector3(r.randf_range(-1, 1), .16, .3), Vector3(.5, .45, .4), [Color(.30, .13, .08), Color(.10, .20, .07), Color(.5, .5, .52)][r.randi() % 3], B)
						g += 1
		y += h
		con.box(Vector3(0, y - .05, 0), Vector3(tw, .1, td), Color(.20, .20, .21))
		lc.box(Vector3(0, y - .3, 0), Vector3(tw + .5, 1.1, td + .5), stone.darkened(.1))
		for side in 4:
			var L := tw if side % 2 == 0 else td
			var D := td if side % 2 == 0 else tw
			var B := Basis(Vector3.UP, side * PI / 2.)
			con.box(B * Vector3(0, y - .3, D * .5), Vector3(L + .6, 1.2, .45), stone, B)
			con.box(B * Vector3(0, y + .85, D * .5), Vector3(L + .8, .14, .65), stone.lightened(.1), B)
		if ti == tiers.size() - 1:
			var gy := Color(.42, .43, .44)
			con.box(Vector3(tw * .16, y, td * .1), Vector3(tw * .32, 3.0, td * .3), stone.darkened(.2))
			lc.box(Vector3(tw * .16, y, td * .1), Vector3(tw * .32, 3.0, td * .3), stone.darkened(.2))
			for i in 4:
				var o := Vector3(r.randf_range(-.38, .0) * tw, y, r.randf_range(-.38, .38) * td)
				con.box(o, Vector3(1.8, 1.2, 1.4), gy)
				con.tube([o + Vector3(0, 1.2, 0), o + Vector3(0, 1.36, 0)], [.52, .5], metal, 10)
				con.tube([o + Vector3(.9, .4, 0), o + Vector3(2.0, .4, 0), o + Vector3(2.0, .1, .2)], [.16, .16, .16], gy.darkened(.2), 6)
			if old:
				var o := Vector3(-tw * .22, y, td * .22)
				for a in 4:
					con.tube([o + Vector3(1.1, 0, 1.1).rotated(Vector3.UP, a * PI / 2), o + Vector3(1.0, 2.4, 1.0).rotated(Vector3.UP, a * PI / 2)], [.09, .09], metal, 5)
				con.tube([o + Vector3(0, 2.4, 0), o + Vector3(0, 5.0, 0), o + Vector3(0, 6.1, 0)], [1.55, 1.55, .08], Color(.27, .17, .11), 14)
			if mast:
				con.tube([Vector3(0, y, 0), Vector3(0, y + 7, 0), Vector3(0, y + 17, 0)], [.4, .28, .05], gy, 6)
				sg.ball(Vector3(0, y + 17, 0), Vector3.ONE * .35, Color(1, .15, .1, 0), 6, 4)
	var hi := ArrayMesh.new()
	wall.commit(hi, fmat(face))
	con.commit(hi, Props.mat("cityconc"))
	gl.commit(hi, Props.mat("glow"))
	sg.commit(hi, Props.mat("glow"))
	var lo := ArrayMesh.new()
	lw.commit(lo, fmat(face))
	lc.commit(lo, Props.mat("cityconc"))
	return [hi, lo]

static func make(key: String, r: RandomNumberGenerator) -> void:
	var out := []
	var far := []
	var P := [["brick", 17., 16., [[1., 23.]]], ["ribbon", 17.5, 17., [[1., 30.], [.8, 12.]]], ["brown", 18., 16., [[1., 33.]]], ["stone", 17.5, 17., [[1., 26.], [.82, 14.]]], ["glass", 17., 17., [[1., 52.]]], ["brownlit", 18., 17., [[1., 20.]]]]
	if key == "tower":
		P = [["glass", 24., 24., [[1., 62.], [.8, 34.]]], ["towerlit", 26., 22., [[1., 96.]]], ["ribbon", 23., 23., [[1., 48.], [.84, 34.], [.62, 20.]]], ["grid", 25., 25., [[1., 78.], [.7, 22.]]], ["tower", 22., 26., [[1., 70.], [.76, 26.]]]]
	for i in P.size():
		var m := build(P[i][0], P[i][1], P[i][2], P[i][3], r, key == "tower")
		out.append(m[0])
		far.append(m[1])
	Props.cache[key] = out
	Props.lo[key] = far
