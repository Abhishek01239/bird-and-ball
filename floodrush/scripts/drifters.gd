class_name Drifter extends Creature
## Whale, void manta and gravity jelly.
const KINDS := {
	whale = {name = "Tidemother", c = Color(.12, .20, .32), b = Color(.78, .84, .88), g = Color(.3, .9, 1), s = 3.0}, manta = {name = "Void Manta", c = Color(.16, .10, .34), b = Color(.55, .40, .85), g = Color(1, .35, .9), s = 2.4}, jelly = {name = "Gravity Bloom", c = Color(.40, .85, .95), b = Color(.8, .5, 1), g = Color(.3, 1, .95), s = 2.6}}
var info: Dictionary
var bend := 0.0
var beat := 1.0
var turn := 0.0

func build(k: String) -> Drifter:
	species = k
	info = KINDS[k]
	var B := new_mb()
	var C: Color = info.c
	if k == "whale":
		for i in 6:
			bone("s%d" % i, "" if i == 0 else "s%d" % (i - 1), Vector3(0, 0, -2. + i * 1.7))
		bone("jaw", "s0", Vector3(0, -.4, -2.4))
		var iv := []
		for i in 6:
			iv.append([-2. + i * 1.7 if i > 0 else -6., -.3 + i * 1.7, "s%d" % i])
		var rg := []
		for p in [[8.0, .08, .10], [7., .22, .30], [5.6, .5, .6], [4., .92, 1.], [2.4, 1.3, 1.3], [.8, 1.55, 1.5], [-.8, 1.6, 1.5], [-2.2, 1.5, 1.3], [-3.6, 1.2, .95], [-4.8, .8, .55], [-5.5, .3, .2]]:
			var bn := chain(p[0], iv)
			rg.append({p = Vector3(0, 0, p[0]), r = Vector3.RIGHT, u = Vector3.UP, x = p[1], y = p[2], yb = p[2] * 1.05, c = C, b0 = bn[0], b1 = bn[1], w = bn[2]})
		B.loft(rg, 20, true, .6, 6., info.b)
		B.bind(ids.s0)
		for i in 9:
			var a := -PI * .5 + (i - 4) * .16
			B.tube([Vector3(cos(a) * .95, sin(a) * .75, -4.6), Vector3(cos(a) * 1.5, sin(a) * 1.38, -2.4), Vector3(cos(a) * 1.55, sin(a) * 1.5, -.4)], [.03, .06, .02], C.darkened(.3), 4)
		for q in [-1., 1.]:
			B.ball(Vector3(q * 1.42, -.1, -2.6), Vector3(.08, .12, .16), Color(info.g, 0), 7, 5)
			for i in 10:
				B.ball(Vector3(q * (1.15 - i * .03), .7 + .3 * sin(i * .5), -2.4 + i * .7), Vector3(.1, .06, .13), Color(info.g, .1), 6, 4)
		for s in ["L", "R"]:
			var q := -1. if s == "L" else 1.
			bone("fin" + s, "s1", Vector3(q * 1.4, -.6, -.9))
			bone("fluke" + s, "s5", Vector3(q * .1, 0, 7.2))
			for g in [[ids["fin" + s], [[1.2, -.6, -1.4, .9], [2.6, -1., -.9, 1.15], [4., -1.3, .1, .9], [5.1, -1.4, 1.3, .1]]], [ids["fluke" + s], [[.0, 0, 7.2, .7], [1.2, .05, 7.7, .75], [2.4, .1, 8.6, .5], [3.1, .1, 9.5, .05]]]]:
				var r2 := []
				for p in g[1]:
					r2.append({p = Vector3(q * p[0], p[1], p[2] + p[3] * .5), r = Vector3(0, 0, q), u = Vector3.UP, x = p[3], y = .13 * minf(1., p[3] + .2), c = C, b0 = g[0]})
				B.loft(r2, 10, true, 1., 2., info.b)
		B.bind(ids.s3)
		B.quad(Vector3(0, 1.0, 3.6), Vector3(0, 1.9, 4.8), Vector3(0, 1.4, 5.2), Vector3(0, .7, 5.1), C)
	elif k == "manta":
		bone("s0", "", Vector3.ZERO)
		for i in 6:
			bone("t%d" % i, "s0" if i == 0 else "t%d" % (i - 1), Vector3(0, 0, 1.4 + i * .8))
		for s in ["L", "R"]:
			var q := -1. if s == "L" else 1.
			for i in 3:
				bone("w%d%s" % [i, s], "s0" if i == 0 else "w%d%s" % [i - 1, s], Vector3(q * (.6 + i * 1.3), 0, 0))
		B.bind(0)
		B.loft([{p = Vector3(0, 0, 1.6), r = Vector3.RIGHT, u = Vector3.UP, x = .15, y = .1, c = C}, {p = Vector3(0, .05, .8), r = Vector3.RIGHT, u = Vector3.UP, x = .7, y = .35, c = C}, {p = Vector3(0, .08, -.4), r = Vector3.RIGHT, u = Vector3.UP, x = .95, y = .45, c = C}, {p = Vector3(0, 0, -1.4), r = Vector3.RIGHT, u = Vector3.UP, x = .75, y = .25, c = C}, {p = Vector3(0, 0, -1.7), r = Vector3.RIGHT, u = Vector3.UP, x = .5, y = .1, c = C}], 14, true, 1., 5., info.b)
		for s in ["L", "R"]:
			var q := -1. if s == "L" else 1.
			var base := B.v.size()
			# solid wing: chord stations with thickness
			for i in 9:
				var u := i / 8.
				var x := .5 + u * 4.
				var lead := -1.2 + 1.9 * u * u
				var trail := .9 - .5 * u + .75 * u * u
				var bi := clampi(int(u * 3), 0, 2)
				var w := clampf(u * 3 - bi, 0, 1)
				B.bind(ids["w%d%s" % [bi, s]], ids["w%d%s" % [mini(bi + 1, 2), s]], w)
				for j in 5:
					var v := j / 4.
					B.vert(Vector3(q * x, .22 * (1 - u) * sin(v * PI), lerpf(lead, trail, v)), C.lerp(Color(info.g, .35), .75 if j == 0 or (i + j) % 4 == 0 else .0), Vector2(u * 4, v * 2))
				for j in 5:
					var v := j / 4.
					B.vert(Vector3(q * x, -.16 * (1 - u) * sin(v * PI), lerpf(lead, trail, v)), info.b, Vector2(u * 4, v * 2))
			for i in 8:
				for j in 4:
					for lay in [0, 5]:
						var a: int = base + i * 10 + j + lay
						var b := a + 10
						B.tri(a, b, a + 1)
						B.tri(a + 1, b, b + 1)
			B.bind(0)
			B.ball(Vector3(q * .8, .12, -1.1), Vector3(.1, .12, .14), Color(info.g, 0), 7, 5)
			cone(B, Vector3(q * .5, 0, -1.5), Vector3(q * .7, 0, -2.2), Vector3(q * .35, -.1, -2.7), .18, C, "s0", Color(info.g, .3))
		var iv := []
		for i in 6:
			iv.append([1.4 + i * .8, 2.2 + i * .8, "t%d" % i])
		var rg := []
		for i in 13:
			var z := 6.2 - i * .4
			var bn := chain(z, iv)
			rg.append({p = Vector3(0, 0, z), r = Vector3.RIGHT, u = Vector3.UP, x = .02 + (6.2 - z) * .03, y = .02 + (6.2 - z) * .03, c = C, b0 = bn[0], b1 = bn[1], w = bn[2]})
		B.loft(rg, 6)
	else:
		bone("s0", "", Vector3.ZERO)
		bone("rim", "s0", Vector3(0, -.2, 0))
		var rg := []
		for p in [[-.45, 1.75, 1], [-.1, 1.95, 1], [.15, 1.88, 1], [.4, 1.72, 1], [.65, 1.50, 0], [.88, 1.22, 0], [1.07, .90, 0], [1.21, .57, 0], [1.29, .27, 0], [1.32, .02, 0]]:
			rg.append({p = Vector3(0, p[0], 0), r = Vector3.RIGHT, u = Vector3.BACK, x = p[1], y = p[1], c = Color(C.lerp(info.b, (p[0] + .4) / 1.8), .45 if p[2] else .6), b0 = ids.rim if p[2] else 0})
		B.loft(rg, 22, false, 1., 4.)
		B.bind(0)
		B.ball(Vector3(0, .35, 0), Vector3(.8, .5, .8), Color(info.g, .05), 12, 8, .2, 4)
		for i in 14:
			var a := TAU * i / 14
			var d := Vector3(cos(a), 0, sin(a))
			var inner := i % 2 == 0
			var o := d * (.7 if inner else 1.7) + Vector3(0, -.4, 0)
			var n := 6
			for j in n:
				bone("k%d_%d" % [i, j], "rim" if j == 0 else "k%d_%d" % [i, j - 1], o - Vector3(0, j * .95, 0))
			var r2 := []
			for j in n + 1:
				r2.append({p = o - Vector3(0, j * .95, 0), r = -Vector3.RIGHT, u = Vector3.BACK, x = (.26 if inner else .09) * (1 - j / float(n + 1)) + .02, y = (.12 if inner else .09) * (1 - j / float(n + 1)) + .02, c = Color(info.b.lerp(info.g, j / 6.), .4), b0 = ids["k%d_%d" % [i, mini(j, n - 1)]], b1 = ids["k%d_%d" % [i, maxi(j - 1, 0)]], w = .5})
			B.loft(r2, 6)
	finish(B, {glow_col = info.g, glow = 1.6 if k != "jelly" else .35, scale_amt = .15 if k != "jelly" else 0., scale_tile = 1., rough = .22, rim = 1.0 if k == "jelly" else .5, skin = 2})
	scale = Vector3.ONE * info.s
	return self

func animate(dt: float) -> void:
	t += dt * beat
	match species:
		"whale":
			for i in range(1, 6):
				pose("s%d" % i, Vector3(bend * .22 + sin(t * 2. - i * .6) * .08, 0, 0))
			for s in ["L", "R"]:
				var q := -1. if s == "L" else 1.
				pose("fin" + s, Vector3(0, 0, q * (sin(t * 1.6) * .3 - bend * .4)))
				pose("fluke" + s, Vector3(0, 0, q * sin(t * 2. - 3.) * .2))
		"manta":
			for s in ["L", "R"]:
				var q := -1. if s == "L" else 1.
				for i in 3:
					pose("w%d%s" % [i, s], Vector3(0, 0, q * sin(t * 3.2 - i * .8) * (.22 + i * .13)))
			for i in 6:
				pose("t%d" % i, Vector3(sin(t * 2. - i * .5) * .1, sin(t * 1.3 - i * .5) * .14 - turn * .1, 0))
		"jelly":
			var p := pow(.5 + .5 * sin(t * 2.4), 2.)
			sk.set_bone_pose_scale(ids.rim, Vector3(1. - p * .22, 1. + p * .2, 1. - p * .22))
			sk.set_bone_pose_position(ids.s0, Vector3(0, p * .35, 0))
			for i in 14:
				for j in 6:
					pose("k%d_%d" % [i, j], Vector3(sin(t * 1.6 + i - j * .7) * .13, 0, cos(t * 1.3 + i * 1.7 - j * .7) * .13))
	apply(dt)

func shape() -> Array:
	var out := []
	var k := scale.x
	if ids.has("s1"):
		for i in 5:
			out.append([bone_pos("s%d" % i), bone_pos("s%d" % (i + 1)), lerpf(1.4, .5, i / 4.) * k])
	elif ids.has("s0"):
		out.append([bone_pos("s0", Vector3(0, 0, -1)), bone_pos("s0", Vector3(0, 0, 1)), .7 * k])
	return out
