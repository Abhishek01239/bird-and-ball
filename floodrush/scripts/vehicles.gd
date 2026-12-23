class_name Vehicles
## Modelled cars (from Frostline: Wild Dimension).
static func _car(b: MB, C: Color, k: int) -> void:
	var hatch := k % 2 == 1
	# z, half width, underside, shoulder height, bonnet/boot height
	var P := [[-2.28, .70, .34, .56, .60], [-2.20, .82, .22, .66, .72], [-1.9, .90, .18, .74, .82], [-1.0, .93, .18, .84, .95], [-.6, .93, .18, .88, .98], [.5, .93, .18, .90, 1.0], [1.35, .92, .18, .92, 1.02], [1.95, .90, .20, .92, 1.03 if hatch else .99], [2.22, .84, .26, .84, .95], [2.30, .74, .38, .70, .78]]
	var rows := []
	for p in P:
		var w: float = p[1]
		var row := []
		for q: Vector2 in [Vector2(-w * .86, p[2]), Vector2(-w, p[2] + .16), Vector2(-w * 1.01, lerpf(p[2], p[3], .72)), Vector2(-w * .975, p[3]), Vector2(-w * .86, p[4] - .015), Vector2(-w * .42, p[4] + .025), Vector2(0, p[4] + .035), Vector2(w * .42, p[4] + .025), Vector2(w * .86, p[4] - .015), Vector2(w * .975, p[3]), Vector2(w * 1.01, lerpf(p[2], p[3], .72)), Vector2(w, p[2] + .16), Vector2(w * .86, p[2])]:
			row.append(Vector3(q.x, q.y, p[0]))
		rows.append(row)
	_skin(b, rows, C)
	var G := [[-.92, .80, .98, .02], [-.28, .74, .99, .40], [.10, .72, 1.0, .455], [.75, .72, 1.0, .45], [1.15 if not hatch else 1.55, .73, 1.0, .38], [1.78 if not hatch else 2.12, .78, .99, .02]]
	var gl := Color(.018, .022, .028)
	rows = []
	for g in G:
		var row := []
		for q: Vector2 in [Vector2(-g[1] - .06, 0), Vector2(-g[1] + .06, g[3] * .86), Vector2(-g[1] + .16, g[3]), Vector2(0, g[3] + .03), Vector2(g[1] - .16, g[3]), Vector2(g[1] - .06, g[3] * .86), Vector2(g[1] + .06, 0)]:
			row.append(Vector3(q.x, g[2] + q.y, g[0]))
		rows.append(row)
	_skin(b, rows, gl)
	var roof := []
	for g in G.slice(1, 5):
		var row := []
		for q: Vector2 in [Vector2(-g[1] + .045, g[3] * .88), Vector2(-g[1] + .15, g[3] + .012), Vector2(0, g[3] + .045), Vector2(g[1] - .15, g[3] + .012), Vector2(g[1] - .045, g[3] * .88)]:
			row.append(Vector3(q.x, g[2] + q.y, g[0]))
		roof.append(row)
	_skin(b, roof, C)
	var tr := Color(.03, .03, .035)
	for sd in [-1., 1.]:
		# pillars, sills, handles, mirrors, door seams
		for z in [.38]:
			b.box(Vector3(sd * .765, 1.0, z), Vector3(.06, .42, .09), tr, Basis(Vector3(0, 0, 1), sd * .22))
		b.box(Vector3(sd * .92, .20, 0), Vector3(.05, .10, 2.3), tr)
		b.box(Vector3(sd * .99, .98, -.62), Vector3(.20, .13, .10), C)
		for z in [-.55, .38, 1.22]:
			b.box(Vector3(sd * .938, .32, z), Vector3(.008, .60, .014), tr)
		for z in [.20, 1.05]:
			b.box(Vector3(sd * .95, .76, z), Vector3(.03, .03, .16), Color(.5, .5, .52))
		for z in [-1.42, 1.42]:
			var x: float = sd * .925
			b.tube([Vector3(x - sd * .16, .36, z), Vector3(x + sd * .025, .36, z)], [.415, .415], tr, 18)
			b.tube([Vector3(x - sd * .1, .325, z), Vector3(x + sd * .035, .325, z)], [.325, .315], Color(.022, .022, .024), 18)
			b.tube([Vector3(x, .325, z), Vector3(x + sd * .042, .325, z)], [.215, .205], Color(.34, .35, .37), 14)
			for q in 5:
				b.box(Vector3(x + sd * .046, .325, z) + Vector3(0, .11, 0).rotated(Vector3.RIGHT, q * TAU / 5.) - Vector3(0, .09, 0).rotated(Vector3.RIGHT, q * TAU / 5.), Vector3(.02, .18, .045), Color(.58, .59, .61), Basis(Vector3.RIGHT, q * TAU / 5.))
		b.box(Vector3(sd * .60, .62, -2.245), Vector3(.36, .10, .09), Color(1, .96, .86, .25), Basis(Vector3.UP, sd * -.25))
		b.box(Vector3(sd * .62, .72, 2.265), Vector3(.38, .12, .08), Color(.75, .03, .02, .55), Basis(Vector3.UP, sd * .25))
	b.box(Vector3(0, .42, -2.27), Vector3(.95, .17, .05), tr)
	b.box(Vector3(0, .60, -2.275), Vector3(.70, .07, .04), Color(.25, .25, .27))
	b.box(Vector3(0, .52, 2.30), Vector3(.52, .13, .03), Color(.75, .75, .70))
	b.box(Vector3(0, .25, 2.25), Vector3(1.4, .13, .08), tr)
	if k == 4:
		b.box(Vector3(0, 1.47, .4), Vector3(.62, .16, .2), Color(1, .92, .7, .4))

static func _skin(b: MB, rows: Array, c: Color) -> void:
	var n: int = rows[0].size()
	var s := b.v.size()
	for r in rows:
		for p: Vector3 in r:
			b.vert(p, c, Vector2(p.z, p.x))
	for i in rows.size() - 1:
		for j in n - 1:
			var a := s + i * n + j
			b.tri(a, a + n, a + 1)
			b.tri(a + 1, a + n, a + n + 1)
	for e in 2:
		var o := s + (0 if e == 0 else (rows.size() - 1) * n)
		for j in range(1, n - 1):
			if e == 0:
				b.tri(o, o + j, o + j + 1)
			else:
				b.tri(o, o + j + 1, o + j)

## City bus: rounded body, framed windows, doors, bumpers, mirrors, roof units, wheels in arches and small lights.

static func car(k: int) -> ArrayMesh:
	var b := MB.new()
	_car(b, [Color(.62, .63, .65), Color(.05, .055, .065), Color(.80, .80, .78), Color(.07, .12, .22), Color(.34, .05, .04)][k], k)
	for i in b.c.size():
		b.c[i].a = 1.
	return b.commit(ArrayMesh.new(), Mats.of("paint"))
