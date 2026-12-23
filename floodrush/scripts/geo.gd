class_name Geo extends RefCounted
## Fast geometry sink. Explicit normals, metre UVs, one buffer per material; safe to use from worker threads.
class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
var b := {}
var sky := 1. ## default visible-sky value written to vertex alpha
var tris := 0

func buf(m: String) -> Buf:
	if not b.has(m):
		b[m] = Buf.new()
	return b[m]

func vert(B: Buf, p: Vector3, n: Vector3, t: Vector3, c: Color, u: Vector2) -> int:
	B.v.append(p)
	B.n.append(n)
	B.t.append(t.x)
	B.t.append(t.y)
	B.t.append(t.z)
	B.t.append(1.)
	B.c.append(c)
	B.u.append(u)
	return B.v.size() - 1

func tri(B: Buf, a: int, d: int, e: int) -> void:
	B.ix.append(a)
	B.ix.append(e)
	B.ix.append(d)

## corners counter-clockwise seen from outside; u runs a->d1, v runs a->d3 (up)
func quad(m: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, c0: Color, c1: Color, uo := Vector2.ZERO) -> void:
	var B := buf(m)
	var e := p1 - p0
	var f := p3 - p0
	var n := e.cross(f).normalized()
	var t := e.normalized()
	var L := e.length()
	var i := B.v.size()
	var hv := Vector2((p3 - p0).dot(t), -f.length())
	var hw := Vector2((p2 - p0).dot(t), -(p2 - p1).length())
	B.v.append_array([p0, p1, p2, p3])
	B.n.append_array([n, n, n, n])
	for q in 4:
		B.t.append_array([t.x, t.y, t.z, 1.])
	c0.a *= sky
	c1.a *= sky
	B.c.append_array([c0, c0, c1, c1])
	B.u.append_array([uo, uo + Vector2(L, 0), uo + hw, uo + hv])
	B.ix.append_array([i, i + 2, i + 1, i, i + 3, i + 2])

const FACE := [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7], [3, 2, 1, 0]]
## hexahedron from 8 corners: 0-3 bottom (front-left, front-right, back-right, back-left; front = +z), 4-7 top
func hexa(m: String, p: Array, c: Color, ao := .7, top := "", mask := 31) -> void:
	var lo := Color(c.r * ao, c.g * ao, c.b * ao, c.a)
	for f in 6:
		if mask & (1 << f):
			var q: Array = FACE[f]
			quad(top if f == 4 and top != "" else m, p[q[0]], p[q[1]], p[q[2]], p[q[3]], c if f == 4 else lo, c, Vector2(p[q[0]].x * .37 + p[q[0]].z * .61, p[q[0]].y) if f != 4 else Vector2.ZERO)

## box standing on T.origin
func box(m: String, T: Transform3D, s: Vector3, c := Color.WHITE, ao := .7, top := "", mask := 31) -> void:
	var x := T.basis.x * s.x * .5
	var y := T.basis.y * s.y
	var z := T.basis.z * s.z * .5
	var o := T.origin
	hexa(m, [o - x + z, o + x + z, o + x - z, o - x - z, o - x + z + y, o + x + z + y, o + x - z + y, o - x - z + y], c, ao, top, mask)

## box whose top runs from hf (front, +z) to hb (back)
func wedge(m: String, T: Transform3D, s: Vector2, hf: float, hb: float, c := Color.WHITE, top := "", over := 0.) -> void:
	var x := T.basis.x * s.x * .5
	var y := T.basis.y
	var z := T.basis.z * s.y * .5
	var o := T.origin
	hexa(m, [o - x + z, o + x + z, o + x - z, o - x - z, o - x + z + y * hf, o + x + z + y * hf, o + x - z + y * hb, o - x - z + y * hb], c, .7, top)

## surface of revolution; prof = [radius, height] pairs from bottom to top
func lathe(m: String, T: Transform3D, prof: Array, seg := 12, c := Color.WHITE, c2 = null, inward := false) -> void:
	var B := buf(m)
	var base := B.v.size()
	var acc := 0.
	for i in prof.size():
		var p: Vector2 = prof[i]
		var d: Vector2 = prof[mini(i + 1, prof.size() - 1)] - prof[maxi(i - 1, 0)]
		var nn := Vector2(d.y, -d.x).normalized()
		if i > 0:
			acc += (prof[i] - prof[i - 1]).length()
		var cc: Color = c if c2 == null else c.lerp(c2, float(i) / (prof.size() - 1))
		cc.a *= sky
		for j in seg + 1:
			var a := TAU * j / seg
			var ca := cos(a)
			var sa := sin(a)
			var n := T.basis * Vector3(ca * nn.x, nn.y, -sa * nn.x)
			vert(B, T * Vector3(ca * p.x, p.y, -sa * p.x), -n if inward else n, T.basis * Vector3(-sa, 0, -ca), cc, Vector2(float(j) / seg * TAU * maxf(.05, prof[0].x), -acc))
	for i in prof.size() - 1:
		for j in seg:
			var a := base + i * (seg + 1) + j
			var b2 := a + seg + 1
			if inward:
				B.ix.append_array([a, a + 1, b2 + 1, a, b2 + 1, b2])
			else:
				B.ix.append_array([a, b2 + 1, a + 1, a, b2, b2 + 1])

## round bar through points
func tube(m: String, pts: Array, r: float, seg := 6, c := Color.WHITE) -> void:
	var B := buf(m)
	var base := B.v.size()
	var acc := 0.
	c.a *= sky
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var rr := d.cross(Vector3.UP if absf(d.y) < .93 else Vector3.FORWARD).normalized()
		var uu := rr.cross(d).normalized()
		if i > 0:
			acc += pts[i].distance_to(pts[i - 1])
		for j in seg + 1:
			var a := TAU * j / seg
			var n := rr * cos(a) + uu * sin(a)
			vert(B, pts[i] + n * r, n, d, c, Vector2(acc, float(j) / seg * TAU * r))
	for i in pts.size() - 1:
		for j in seg:
			var a := base + i * (seg + 1) + j
			var b2 := a + seg + 1
			B.ix.append_array([a, a + 1, b2, a + 1, b2 + 1, b2])

## organic blob with smooth normals (characters, sandbags)
func ball(m: String, T: Transform3D, seg := 16, lat := 10, c := Color.WHITE, c2 = null) -> void:
	var B := buf(m)
	var base := B.v.size()
	var it := T.basis.inverse().transposed()
	for i in lat + 1:
		var th := PI * i / lat
		for j in seg + 1:
			var a := TAU * j / seg
			var d := Vector3(sin(th) * cos(a), cos(th), -sin(th) * sin(a))
			var cc: Color = c if c2 == null else (c2 as Color).lerp(c, smoothstep(-.5, .5, d.y))
			vert(B, T * d, (it * d).normalized(), T.basis.x, cc, Vector2(float(j) / seg * 2., float(i) / lat))
	for i in lat:
		for j in seg:
			var a := base + i * (seg + 1) + j
			var b2 := a + seg + 1
			B.ix.append_array([a, b2 + 1, b2, a, a + 1, b2 + 1])

func commit(mesh: ArrayMesh = null) -> ArrayMesh:
	if mesh == null:
		mesh = ArrayMesh.new()
	for m: String in b:
		var B: Buf = b[m]
		if B.ix.is_empty():
			continue
		var A := []
		A.resize(Mesh.ARRAY_MAX)
		A[Mesh.ARRAY_VERTEX] = B.v
		A[Mesh.ARRAY_NORMAL] = B.n
		A[Mesh.ARRAY_TANGENT] = B.t
		A[Mesh.ARRAY_COLOR] = B.c
		A[Mesh.ARRAY_TEX_UV] = B.u
		A[Mesh.ARRAY_INDEX] = B.ix
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
		mesh.surface_set_material(mesh.get_surface_count() - 1, Mats.of(m))
		tris += B.ix.size() / 3
	return mesh
