class_name Serpent extends Creature
## Path-driven bodies: sand worms, lava worms, sea serpents (26 free bones placed along a curve every frame).
const KINDS := {
	sand_worm = {name = "Dune Devourer", r = 3.2, len = 62., c = Color(.64, .44, .30), b = Color(.88, .66, .50), g = Color(1, .55, .2), type = 0},
	ember_worm = {name = "Magma Burrower", r = 3.0, len = 58., c = Color(.17, .13, .13), b = Color(.5, .16, .07), g = Color(1, .35, .05), type = 0},
	sea_serpent = {name = "Abyssal Serpent", r = 1.7, len = 52., c = Color(.05, .30, .36), b = Color(.55, .80, .68), g = Color(.2, 1, .8), type = 1}}
const BOSS := {name = "Leviathan", r = 2.5, len = 66., c = Color(.10, .10, .20), b = Color(.62, .30, .36), g = Color(1, .25, .45), type = 1}
const N := 26
var info: Dictionary
var mouth := 0.0

func build(k: String) -> Serpent:
	species = k
	info = KINDS.get(k, BOSS)
	var B := new_mb()
	var R: float = info.r
	var L: float = info.len
	var C: Color = info.c
	var st := L / (N - 1)
	for i in N:
		bone("s%d" % i, "", Vector3(0, 0, i * st))
	var rg := []
	var M := (N - 1) * 5
	# tail to head
	for i in range(M, -1, -1):
		var u := float(i) / M
		var z := u * L
		var bi := mini(int(u * (N - 1)), N - 2)
		var w := u * (N - 1) - bi
		var prof := pow(maxf(0., 1. - pow(u, 3.)), .6) * (1. if u > .04 else .88 + 3. * u)
		var ridge := 1. + (.08 if i % 5 < 2 else -.05) * (1. if info.type == 0 else .25)
		rg.append({p = Vector3(0, 0, z), r = Vector3.RIGHT, u = Vector3.UP, x = maxf(.02, R * prof * ridge * (1. if info.type == 0 else .85)), y = maxf(.02, R * prof * ridge), c = C.darkened(.3) if info.type == 0 and i % 5 >= 3 else C, b0 = ids["s%d" % bi], b1 = ids["s%d" % (bi + 1)], w = w})
	B.loft(rg, 18, false, .35, 6., info.b)
	B.bind(0)
	# lamprey maw
	if info.type == 0:
		var gr := []
		for i in 6:
			var u := i / 5.
			gr.append({p = Vector3(0, 0, u * 7.), r = -Vector3.RIGHT, u = Vector3.UP, x = R * .86 * (1. - u * .75), y = R * .86 * (1. - u * .75), c = Color(.55, .12, .10).lerp(Color(info.g, .3), u)})
		B.loft(gr, 18, true)
		for q in 4:
			for i in 16 - q * 2:
				var a := TAU * i / (16 - q * 2) + q * .2
				var d := Vector3(cos(a), sin(a), 0)
				var rr := R * (.90 - q * .14)
				B.tube([d * rr + Vector3(0, 0, q * 1.1), d * rr * .72 + Vector3(0, 0, q * 1.1 - .5), d * rr * .5 + Vector3(0, 0, q * 1.1 - .2)], [.24, .15, .01], Color(.93, .87, .72), 5)
		# petals
		for q in 4:
			bone_petal(B, q, R, C)
	else:
		bone("jaw", "s0", Vector3(0, -.3, .2))
		var H := 1.7
		B.bind(0)
		var hr := []
		for p in [[.6, 1.0, .95], [-.6, 1.12, .9], [-1.8, .95, .68], [-3.0, .62, .46], [-4.0, .42, .34], [-4.5, .15, .15]]:
			hr.append({p = Vector3(0, .15, p[0]), r = Vector3.RIGHT, u = Vector3.UP, x = p[1] * H * .8, y = p[2] * H * .8, yb = p[2] * H * .3, c = C})
		B.loft(hr, 16, true, .6, 5.)
		for q in [-1., 1.]:
			B.ball(Vector3(q * 1.32, .75, -1.6), Vector3(.2, .25, .34), Color(info.g, 0), 8, 6)
			cone(B, Vector3(q * .8, 1.1, -.6), Vector3(q * 1.6, 2.2, 1.), Vector3(q * 1.4, 2.9, 2.6), .3, C.darkened(.4), "s0", Color(info.g, .3))
			for i in 7:
				B.tube([Vector3(q * (1.05 - i * .1), -.2, -1.3 - i * .42), Vector3(q * (1. - i * .1), -.95, -1.4 - i * .42)], [.12, .01], Color(.95, .95, .88), 5)
			B.quad(Vector3(q * 1.2, .9, .2), Vector3(q * 3.4, 2.1, 2.2), Vector3(q * 3.2, -.4, 2.6), Vector3(q * 1.2, -.8, .4), Color(.15, .7, .65, .6))
		B.bind(ids.jaw)
		B.loft([{p = Vector3(0, -.5, .4), r = Vector3.RIGHT, u = Vector3.UP, x = 1.2, y = .2, yb = .55, c = C}, {p = Vector3(0, -.55, -1.6), r = Vector3.RIGHT, u = Vector3.UP, x = 1.05, y = .15, yb = .5, c = C}, {p = Vector3(0, -.45, -4.), r = Vector3.RIGHT, u = Vector3.UP, x = .4, y = .1, yb = .25, c = C}], 12, true, .6, 4., info.b)
		for q in [-1., 1.]:
			for i in 6:
				B.tube([Vector3(q * (.95 - i * .1), -.4, -1.4 - i * .42), Vector3(q * (.9 - i * .1), .2, -1.45 - i * .42)], [.1, .01], Color(.95, .95, .88), 4)
		for i in 22:
			var z := 1.5 + i * 2.
			var bi := mini(int(z / st), N - 2)
			B.bind(ids["s%d" % bi], ids["s%d" % (bi + 1)], z / st - bi)
			var h := 1.5 * sin(PI * minf(1., (i + 2) / 20.)) + .3
			var y := R * .9 * pow(maxf(0., 1. - pow(z / L, 3.)), .6)
			B.quad(Vector3(0, y - .2, z), Vector3(0, y + h, z + 1.1), Vector3(0, y + h * .6, z + 2.1), Vector3(0, y - .2, z + 1.9), Color(.12, .75, .65, .65))
	finish(B, {glow_col = info.g, glow = 1.5, scale_tile = 7., scale_amt = .7, rough = .6 if info.type == 0 else .25, rim = .4})
	return self

func bone_petal(B: MB, q: int, R: float, C: Color) -> void:
	var a := TAU * q / 4. + PI / 4.
	var d := Vector3(cos(a), sin(a), 0)
	bone("p%d" % q, "s0", d * R * .92)
	var s := Vector3(-d.y, d.x, 0)
	B.bind(ids["p%d" % q])
	var pv := []
	for i in 6:
		var u := i / 5.
		pv.append([d * R * (.95 - u * .5) + Vector3(0, 0, -u * R * 1.25), R * .74 * cos(u * PI * .46)])
	for i in 5:
		var A: Vector3 = pv[i][0]
		var E: Vector3 = pv[i + 1][0]
		var c0 := C.lerp(Color(.7, .2, .15), i / 5.)
		B.quad(A - s * pv[i][1], A + s * pv[i][1], E + s * pv[i + 1][1], E - s * pv[i + 1][1], c0)
		for sd in [-1, 1]:
			B.tube([A + s * pv[i][1] * sd, A + s * pv[i][1] * sd - d * .7 - Vector3(0, 0, .4)], [.16, .01], Color(.93, .87, .72), 4)

## f(u) returns local position for u in 0 (head) .. 1 (tail)
func follow(f: Callable) -> void:
	var side := Vector3.RIGHT
	for i in N:
		var u := float(i) / (N - 1)
		var p: Vector3 = f.call(u)
		var a: Vector3 = f.call(u - .02)
		var b: Vector3 = f.call(u + .02)
		var d := (b - a).normalized()
		# the side axis is carried along from the head, so that a steep neck never twists between two neighbours
		var x := side - d * side.dot(d)
		if i == 0 or x.length() < .05:
			x = (Vector3.UP if absf(d.y) < .97 else Vector3.BACK).cross(d)
		x = x.normalized()
		side = x
		var y := d.cross(x)
		sk.set_bone_pose_position(i, p)
		sk.set_bone_pose_rotation(i, Basis(x, y, d).get_rotation_quaternion())
	if info.type == 0:
		for q in 4:
			var a := TAU * q / 4. + PI / 4.
			sk.set_bone_pose_rotation(ids["p%d" % q], Quaternion(Vector3(-sin(a), cos(a), 0), mouth * 1.25))
	else:
		sk.set_bone_pose_rotation(ids.jaw, Quaternion(Vector3.RIGHT, -mouth * .7))

func shape() -> Array:
	var out := []
	for i in range(0, N - 2, 2):
		out.append([bone_pos("s%d" % i), bone_pos("s%d" % (i + 2)), info.r * lerpf(.9, .3, float(i) / N)])
	return out
