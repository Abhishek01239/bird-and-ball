class_name Track extends RefCounted
## The route as a 3D curve sampled every metre in 64-bit. Everything in the game lives in (s along, x across, h altitude).
var i0 := 0
var X := PackedFloat64Array()
var Y := PackedFloat64Array()
var Z := PackedFloat64Array()
var A := PackedFloat64Array()
var K := PackedFloat64Array()
var ox := 0.
var oy := 0.
var oz := 0.

func start() -> void:
	X.append(0.)
	Y.append(0.)
	Z.append(0.)
	A.append(0.)
	K.append(0.)

func end() -> int:
	return i0 + X.size() - 1

## one more metre: curvature k (1/m) and descent dy
func step(k: float, dy: float) -> void:
	var n := X.size() - 1
	var a := A[n] + k
	X.append(X[n] + sin(a))
	Z.append(Z[n] - cos(a))
	Y.append(Y[n] + dy)
	A.append(a)
	K.append(k)

func trim(s: float) -> void:
	var n := int(s) - i0
	if n > 200:
		X = X.slice(n)
		Y = Y.slice(n)
		Z = Z.slice(n)
		A = A.slice(n)
		K = K.slice(n)
		i0 += n

func slice(a: int, b: int) -> Track:
	var t := Track.new()
	var p := maxi(a - i0, 0)
	var q := mini(b - i0, X.size())
	t.i0 = i0 + p
	t.X = X.slice(p, q)
	t.Y = Y.slice(p, q)
	t.Z = Z.slice(p, q)
	t.A = A.slice(p, q)
	t.K = K.slice(p, q)
	return t

func _f(P: PackedFloat64Array, s: float) -> float:
	var u := clampf(s - i0, 0., P.size() - 1.001)
	var i := int(u)
	return lerpf(P[i], P[i + 1], u - i)

func y(s: float) -> float:
	return _f(Y, s)

func yaw(s: float) -> float:
	return _f(A, s)

func curv(s: float) -> float:
	return _f(K, s)

func slope(s: float) -> float:
	return (_f(Y, s + .6) - _f(Y, s - .6)) / 1.2

func pos(s: float, x: float, h: float) -> Vector3:
	var u := clampf(s - i0, 0., X.size() - 1.001)
	var i := int(u)
	var f := u - i
	var a := lerpf(A[i], A[i + 1], f)
	return Vector3(lerpf(X[i], X[i + 1], f) + cos(a) * x - ox, h - oy, lerpf(Z[i], Z[i + 1], f) + sin(a) * x - oz)

## rigid frame: x right, y up, -z forward
func frame(s: float, x: float, h: float, turn := 0.) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -yaw(s) + turn), pos(s, x, h))
