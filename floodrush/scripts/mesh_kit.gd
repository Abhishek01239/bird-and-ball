class_name MB extends RefCounted
## Small indexed-mesh builder used for all modelled geometry (props, vehicles, creatures).
var v := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var ix := PackedInt32Array()
var bo := PackedInt32Array()
var we := PackedFloat32Array()
var skinned := false
var sway := 0.0
## dry builders skip all geometry work: used when the finished mesh is already cached
var dry := false
## tangent handedness (-1 when u runs right-to-left, as on facades)
var tw := 1.0
## current bone binding for skinned meshes
var b0 := 0
var b1 := 0
var w1 := 0.0
## vertex index -> normal override (soft foliage shading)
var forced_n := {}

func vert(p: Vector3, col: Color, t := Vector2.ZERO) -> int:
	if dry:
		return 0
	v.append(p)
	c.append(col)
	uv.append(t)
	uv2.append(Vector2(sway, 0))
	if skinned:
		bo.append_array([b0, b1, 0, 0])
		we.append_array([1.0 - w1, w1, 0, 0])
	return v.size() - 1

func bind(a: int, b := 0, w := 0.0) -> void:
	b0 = a
	b1 = b
	w1 = w

func tri(a: int, b: int, d: int) -> void:
	if dry:
		return
	ix.append(a)
	ix.append(b)
	ix.append(d)

func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, us := 1.0, vs := 1.0) -> void:
	if dry:
		return
	var a := vert(p0, col, Vector2(0, 0))
	vert(p1, col, Vector2(us, 0))
	vert(p2, col, Vector2(us, vs))
	vert(p3, col, Vector2(0, vs))
	tri(a, a + 2, a + 1)
	tri(a, a + 3, a + 2)

## axis box with per-face UVs in metres; o = bottom centre
func box(o: Vector3, sz: Vector3, col: Color, basis := Basis.IDENTITY, top_col = null, taper := 1.0) -> void:
	if dry:
		return
	var hx := sz.x * .5
	var hz := sz.z * .5
	var y := sz.y
	var P := func(x: float, yy: float, z: float) -> Vector3:
		var k := taper if yy > 0.0 else 1.0
		return o + basis * Vector3(x * k, yy, z * k)
	var a: Vector3 = P.call(-hx, 0, hz)
	var b: Vector3 = P.call(hx, 0, hz)
	var d: Vector3 = P.call(hx, 0, -hz)
	var e: Vector3 = P.call(-hx, 0, -hz)
	var a2: Vector3 = P.call(-hx, y, hz)
	var b2: Vector3 = P.call(hx, y, hz)
	var d2: Vector3 = P.call(hx, y, -hz)
	var e2: Vector3 = P.call(-hx, y, -hz)
	quad(a, b, b2, a2, col, sz.x, y)
	quad(b, d, d2, b2, col, sz.z, y)
	quad(d, e, e2, d2, col, sz.x, y)
	quad(e, a, a2, e2, col, sz.z, y)
	quad(a2, b2, d2, e2, top_col if top_col != null else col, sz.x, sz.z)
	quad(e, d, b, a, col, sz.x, sz.z)

## generic loft: every ring = {p:centre, r:right, u:up, x:half width, y:half height, c:Color, [b0,b1,w], [yb: half height below]}
func loft(rings: Array, seg := 10, cap := true, vscale := 1.0, uscale := 1.0, belly = null) -> void:
	if dry:
		return
	var base := v.size()
	var acc := 0.0
	for i in rings.size():
		var g: Dictionary = rings[i]
		if i > 0:
			acc += (g.p - rings[i - 1].p).length()
		if g.has("b0"):
			bind(g.b0, g.get("b1", 0), g.get("w", 0.0))
		for j in seg + 1:
			var a := TAU * j / seg
			var sy := sin(a)
			var cx := cos(a)
			var hy: float = g.y if sy >= 0 else g.get("yb", g.y)
			var col: Color = g.c
			if belly != null:
				col = col.lerp(Color(belly, col.a), smoothstep(-.15, -.75, sy))
			vert(g.p + g.r * (cx * g.x) + g.u * (sy * hy), col, Vector2(float(j) / seg * uscale, acc * vscale))
	for i in rings.size() - 1:
		for j in seg:
			var a := base + i * (seg + 1) + j
			var b := a + seg + 1
			tri(a, a + 1, b)
			tri(a + 1, b + 1, b)
	if cap:
		for e in [0, rings.size() - 1]:
			var g: Dictionary = rings[e]
			if g.x < .002:
				continue
			if g.has("b0"):
				bind(g.b0, g.get("b1", 0), g.get("w", 0.0))
			var m := vert(g.p, g.c)
			for j in seg:
				var a: int = base + e * (seg + 1) + j
				if e == 0:
					tri(m, a + 1, a)
				else:
					tri(m, a, a + 1)

## tapered tube through points
func tube(pts: Array, radii: Array, col: Color, seg := 6, col2 = null, cap := true) -> void:
	if dry:
		return
	var rings := []
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var r := d.cross(Vector3.UP if absf(d.y) < .93 else Vector3.FORWARD).normalized()
		var u := r.cross(d).normalized()
		rings.append({p = pts[i], r = r, u = u, x = radii[i], y = radii[i], c = col.lerp(col2, float(i) / (pts.size() - 1)) if col2 != null else col})
	loft(rings, seg, cap)

func ball(o: Vector3, r: Vector3, col: Color, seg := 8, lat := 5, jitter := 0.0, sd := 1, basis := Basis.IDENTITY, col2 = null) -> void:
	if dry:
		return
	var base := v.size()
	var n := FastNoiseLite.new()
	n.seed = sd
	n.frequency = .9
	for i in lat + 1:
		var th := PI * i / lat
		for j in seg + 1:
			var a := TAU * (j % seg) / seg
			var d := Vector3(sin(th) * cos(a), cos(th), sin(th) * sin(a))
			var k := 1.0 + jitter * n.get_noise_3dv(d * 1.7) * 2.0
			vert(o + basis * (d * r * k), col if col2 == null else (col2 as Color).lerp(col, d.y * .5 + .5), Vector2(float(j) / seg * 3.0 * maxf(1, r.x * .3), float(i) / lat * 2.0 * maxf(1, r.y * .3)))
	for i in lat:
		for j in seg:
			var a := base + i * (seg + 1) + j
			var b := a + seg + 1
			if i > 0:
				tri(a, b, a + 1)
			if i < lat - 1:
				tri(a + 1, b, b + 1)

## cloud of leaf quads with soft outward normals
func leaves(o: Vector3, r: Vector3, count: int, size: float, col: Color, col2: Color, rng: RandomNumberGenerator) -> void:
	if dry:
		return
	for i in count:
		var d := Vector3(rng.randfn(), rng.randfn() * .8 + .15, rng.randfn()).normalized()
		var p := o + d * r * rng.randf_range(.65, 1.05)
		var t := d.cross(Vector3(rng.randf() - .5, rng.randf() - .5, rng.randf() - .5)).normalized()
		var b := d.cross(t).normalized().lerp(d, .35)
		var s := size * rng.randf_range(.7, 1.3)
		var cc := col.lerp(col2, clampf(d.y * .5 + .3 + rng.randf() * .4, 0, 1))
		var a := vert(p - b * s, cc.darkened(.25))
		vert(p + t * s * .55, cc)
		vert(p + b * s, cc)
		vert(p - t * s * .55, cc)
		tri(a, a + 1, a + 2)
		tri(a, a + 2, a + 3)
		for k in 4:
			forced_n[a + k] = d

func commit(mesh: ArrayMesh, mat: Material) -> ArrayMesh:
	if v.is_empty():
		return mesh
	var n := PackedVector3Array()
	n.resize(v.size())
	for i in range(0, ix.size(), 3):
		var a := ix[i]
		var b := ix[i + 1]
		var d := ix[i + 2]
		var f := (v[d] - v[a]).cross(v[b] - v[a])
		n[a] += f
		n[b] += f
		n[d] += f
	# weld normals of coincident loft seams
	for i in n.size():
		n[i] = n[i].normalized() if n[i].length_squared() > 1e-12 else Vector3.UP
	for k in forced_n:
		n[k] = forced_n[k]
	var tg := PackedFloat32Array()
	tg.resize(v.size() * 4)
	for i in v.size():
		var t := n[i].cross(Vector3.UP if absf(n[i].y) < .95 else Vector3.RIGHT).normalized()
		tg[i * 4] = t.x
		tg[i * 4 + 1] = t.y
		tg[i * 4 + 2] = t.z
		tg[i * 4 + 3] = tw
	var lc := PackedColorArray()
	lc.resize(c.size())
	for i in c.size():
		lc[i] = c[i].srgb_to_linear()
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_NORMAL] = n
	A[Mesh.ARRAY_TANGENT] = tg
	A[Mesh.ARRAY_COLOR] = lc
	A[Mesh.ARRAY_TEX_UV] = uv
	A[Mesh.ARRAY_TEX_UV2] = uv2
	A[Mesh.ARRAY_INDEX] = ix
	if skinned:
		A[Mesh.ARRAY_BONES] = bo
		A[Mesh.ARRAY_WEIGHTS] = we
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	return mesh
