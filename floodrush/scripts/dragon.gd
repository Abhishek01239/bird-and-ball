class_name Dragon extends Creature
## Five species share one rig (39 bones); proportions, horns, crest and materials differ.
const KINDS := {
	fire = {name = "Cinder Drake", c = Color(.42, .07, .05), b = Color(.80, .48, .22), m = Color(.62, .16, .06), g = Color(1, .38, .06), s = 1.5, horns = 2, spikes = 1.0, wing = 1.0},
	ice = {name = "Rime Wyrm", c = Color(.42, .62, .80), b = Color(.88, .95, 1), m = Color(.45, .72, .92), g = Color(.35, .85, 1), s = 1.55, horns = 3, spikes = 1.5, wing = 1.05},
	storm = {name = "Tempest Drake", c = Color(.12, .13, .24), b = Color(.42, .42, .62), m = Color(.22, .22, .50), g = Color(.65, .55, 1), s = 1.4, horns = 2, spikes = 1.2, wing = 1.15},
	elder = {name = "Elder Colossus", c = Color(.16, .24, .12), b = Color(.62, .56, .34), m = Color(.32, .36, .16), g = Color(.75, 1, .25), s = 2.4, horns = 4, spikes = 1.7, wing = 1.0},
	aurora = {name = "Aurora Sovereign", c = Color(.90, .88, .96), b = Color(1, .92, .75), m = Color(.35, .90, .82), g = Color(.35, 1, .8), s = 2.0, horns = 4, spikes = 1.3, wing = 1.2}}
const BOSS := {name = "Storm Tyrant", c = Color(.09, .07, .13), b = Color(.40, .20, .42), m = Color(.40, .10, .46), g = Color(.80, .32, 1), s = 2.7, horns = 4, spikes = 1.9, wing = 1.15}
var kind := "fire"
var info: Dictionary
var flap := 0.0
var flap_speed := 1.0
var glide := 0.0
var breath := 0.0
var roar := 0.0
var look := Vector2.ZERO
var turn := 0.0
var whip := 0. ## curls the tail to one side
var tuck := 1.0
var carry := 0. ## 1 with a rider: neck low, wings beating below the shoulder, so the way ahead stays in view
var pitch := 0.0
var wing_snd := 0.0
var breath_fx: GPUParticles3D

func build(k: String) -> Dragon:
	kind = k
	info = KINDS.get(k, BOSS)
	species = "dragon_" + k
	var B := new_mb()
	var C: Color = info.c
	var W: float = info.wing
	bone("root", "", Vector3.ZERO)
	bone("chest", "root", Vector3(0, .1, -.6))
	var nk := [Vector3(0, .45, -2.0), Vector3(0, .85, -2.9), Vector3(0, 1.3, -3.7), Vector3(0, 1.75, -4.5), Vector3(0, 2.1, -5.3)]
	for i in 5:
		bone("n%d" % i, "chest" if i == 0 else "n%d" % (i - 1), nk[i])
	bone("head", "n4", Vector3(0, 2.3, -6.05))
	bone("jaw", "head", Vector3(0, 2.1, -6.2))
	bone("hip", "root", Vector3(0, .05, 1.2))
	for i in 9:
		bone("t%d" % i, "hip" if i == 0 else "t%d" % (i - 1), Vector3(0, .0 - i * .03, 2.4 + i * 1.05))
	for s in ["L", "R"]:
		var q := -1. if s == "L" else 1.
		bone("w1" + s, "chest", Vector3(q * .75, .75, -1.1))
		bone("w2" + s, "w1" + s, Vector3(q * 2.7 * W, 1.0, -.7))
		bone("w3" + s, "w2" + s, Vector3(q * 5.0 * W, 1.1, -1.9))
		for f in 4:
			bone("f%d%s" % [f, s], "w3" + s, Vector3(q * 5.0 * W, 1.1, -1.9))
		bone("a1" + s, "chest", Vector3(q * .7, -.35, -1.2))
		bone("a2" + s, "a1" + s, Vector3(q * .95, -1.35, -.9))
		bone("a3" + s, "a2" + s, Vector3(q * .95, -2.2, -1.3))
		bone("l1" + s, "hip", Vector3(q * .65, -.2, 1.5))
		bone("l2" + s, "l1" + s, Vector3(q * .95, -1.4, 1.1))
		bone("l3" + s, "l2" + s, Vector3(q * .95, -2.4, 1.9))
	# spine loft, tail to skull base
	var iv := [[-6.1, -5.3, "n4"], [-5.3, -4.5, "n3"], [-4.5, -3.7, "n2"], [-3.7, -2.9, "n1"], [-2.9, -2.0, "n0"], [-2.0, .4, "chest"], [.4, 2.4, "hip"]]
	for i in 9:
		iv.append([2.4 + i * 1.05, 3.45 + i * 1.05, "t%d" % i])
	var prof := [[11.9, .02], [11.2, .07], [10., .14], [8.6, .22], [7.2, .30], [5.8, .40], [4.4, .53], [3.3, .66], [2.4, .80], [1.5, .92], [.6, 1.0], [-.4, 1.12], [-1.3, 1.12], [-2.0, .88], [-2.6, .68], [-3.3, .56], [-4.1, .49], [-4.9, .45], [-5.6, .42], [-6.1, .40]]
	var cy := func(z: float) -> float:
		if z > -1.4:
			return .05 - maxf(0, z - 2.4) * .03
		return lerpf(.1, 2.28, smoothstep(0., 1., (-1.4 - z) / 4.7) * .5 + clampf((-1.4 - z) / 4.7, 0, 1) * .5)
	var rings := []
	for p in prof:
		var bn := chain(p[0], iv)
		rings.append({p = Vector3(0, cy.call(p[0]), p[0]), r = Vector3.RIGHT, u = Vector3.UP, x = p[1] * .92, y = p[1], yb = p[1] * 1.08, c = C.lerp(C.darkened(.35), clampf((p[0] - 2) / 9., 0, 1)), b0 = bn[0], b1 = bn[1], w = bn[2]})
	B.loft(rings, 16, true, 1.6, 9., info.b)
	# dorsal crest
	for i in 30:
		var z := -5.7 + i * .58
		if z > -1.1 and z < 1.7:
			continue # room for a rider
		var r := .4
		for j in prof.size() - 1:
			if z <= prof[j][0] and z >= prof[j + 1][0]:
				r = lerpf(prof[j + 1][1], prof[j][1], inverse_lerp(prof[j + 1][0], prof[j][0], z))
		var h: float = (.18 + .5 * r) * info.spikes
		var bn := chain(z, iv)
		B.bind(bn[0], bn[1], bn[2])
		var y: float = cy.call(z) + r * .92
		B.tube([Vector3(0, y - .08, z), Vector3(0, y + h * .55, z + h * .3), Vector3(0, y + h, z + h * .95)], [.13 * info.spikes * (.5 + r), .08 * (.5 + r), .004], C.darkened(.5), 5, Color(info.g, .55))
	# tail blade
	B.bind(ids.t8)
	for s in [-1, 1]:
		B.quad(Vector3(0, -.2, 10.8), Vector3(s * .9, -.2, 11.7), Vector3(0, -.2, 12.9), Vector3(0, -.2, 11.4), Color(info.m, .85))
	# head: cranium + snout, jaw
	B.bind(ids.head)
	var hc := C.lightened(.04)
	var H := Vector3(0, 2.3, -6.0)
	B.loft([{p = H + Vector3(0, -.02, .2), r = Vector3.RIGHT, u = Vector3.UP, x = .42, y = .40, c = hc}, {p = H + Vector3(0, .06, -.15), r = Vector3.RIGHT, u = Vector3.UP, x = .56, y = .44, yb = .22, c = hc}, {p = H + Vector3(0, .05, -.55), r = Vector3.RIGHT, u = Vector3.UP, x = .52, y = .42, yb = .16, c = hc}, {p = H + Vector3(0, -.02, -.95), r = Vector3.RIGHT, u = Vector3.UP, x = .37, y = .29, yb = .14, c = hc}, {p = H + Vector3(0, -.06, -1.45), r = Vector3.RIGHT, u = Vector3.UP, x = .30, y = .24, yb = .13, c = hc}, {p = H + Vector3(0, -.05, -1.85), r = Vector3.RIGHT, u = Vector3.UP, x = .27, y = .25, yb = .13, c = hc}, {p = H + Vector3(0, -.08, -2.08), r = Vector3.RIGHT, u = Vector3.UP, x = .13, y = .13, yb = .1, c = hc.darkened(.2)}], 14, true, 2.5, 4.)
	for s in [-1., 1.]:
		# brow
		cone(B, H + Vector3(s * .30, .28, -.45), H + Vector3(s * .50, .52, -.2), H + Vector3(s * .56, .46, .15), .12, hc.darkened(.3), "head")
		B.ball(H + Vector3(s * .46, .18, -.62), Vector3(.10, .12, .15), Color(info.g, 0), 8, 6)
		B.ball(H + Vector3(s * .15, .13, -1.98), Vector3(.05, .05, .07), Color(.03, .02, .02), 6, 4)
		for h in info.horns:
			cone(B, H + Vector3(s * (.22 + h * .11), .30 - h * .15, .05), H + Vector3(s * (.38 + h * .28), .72 - h * .34, .75), H + Vector3(s * (.30 + h * .36), 1.15 - h * .5, 1.75 - h * .28), .13 - h * .015, Color(.30, .26, .22), "head", Color(.80, .74, .62), 7)
		for i in 6:
			B.tube([H + Vector3(s * (.36 - i * .025), -.14, -.8 - i * .2), H + Vector3(s * (.35 - i * .025), -.36 - (.12 if i == 5 else 0.), -.84 - i * .2)], [.045, .004], Color(.96, .93, .84), 4)
		# cheek fin
		B.quad(H + Vector3(s * .5, -.1, -.1), H + Vector3(s * 1.05, .2, .65), H + Vector3(s * .9, -.25, .85), H + Vector3(s * .42, -.3, .1), Color(info.m, .8))
	B.bind(ids.jaw)
	B.loft([{p = H + Vector3(0, -.28, .05), r = Vector3.RIGHT, u = Vector3.UP, x = .40, y = .10, yb = .16, c = hc}, {p = H + Vector3(0, -.32, -.6), r = Vector3.RIGHT, u = Vector3.UP, x = .38, y = .07, yb = .17, c = hc}, {p = H + Vector3(0, -.30, -1.2), r = Vector3.RIGHT, u = Vector3.UP, x = .26, y = .06, yb = .14, c = hc}, {p = H + Vector3(0, -.27, -1.85), r = Vector3.RIGHT, u = Vector3.UP, x = .14, y = .05, yb = .1, c = hc}], 12, true, 2.5, 3., info.b)
	B.box(H + Vector3(0, -.26, -.75), Vector3(.42, .03, 1.2), Color(.85, .22, .16, .8))
	for s in [-1., 1.]:
		for i in 5:
			B.tube([H + Vector3(s * (.30 - i * .03), -.24, -.75 - i * .22), H + Vector3(s * (.29 - i * .03), -.06, -.77 - i * .22)], [.035, .003], Color(.96, .93, .84), 4)
	# limbs & wings
	for s in ["L", "R"]:
		var q := -1. if s == "L" else 1.
		var D := C.darkened(.12)
		limb(B, [Vector3(q * .55, -.1, -1.2), rest["a1" + s] + Vector3(q * .1, -.2, 0), rest["a2" + s], rest["a3" + s] + Vector3(0, .15, .05)], [.40, .36, .22, .15], [D], [["chest", "a1" + s], ["a1" + s], ["a1" + s, "a2" + s], ["a2" + s, "a3" + s]], 9)
		limb(B, [Vector3(q * .45, .05, 1.5), rest["l1" + s] + Vector3(q * .15, -.3, -.1), rest["l2" + s], rest["l3" + s] + Vector3(0, .1, 0)], [.62, .54, .28, .17], [D], [["hip", "l1" + s], ["l1" + s], ["l1" + s, "l2" + s], ["l2" + s, "l3" + s]], 9)
		for e in [["a3", 0], ["l3", 1]]:
			var o: Vector3 = rest[e[0] + s]
			B.bind(ids[e[0] + s])
			B.ball(o, Vector3(.2, .16, .28), D, 7, 5)
			for i in 4:
				var a := (i - 1) * .55 if i < 3 else PI
				var d := Vector3(sin(a), -.25, -cos(a))
				B.tube([o, o + d * .42, o + d * .62 + Vector3(0, -.14, 0), o + d * .72 + Vector3(0, -.32, 0)], [.10, .08, .06, .004], D, 5, Color(.12, .1, .1))
		var p1: Vector3 = rest["w1" + s]
		var p2: Vector3 = rest["w2" + s]
		var p3: Vector3 = rest["w3" + s]
		limb(B, [p1 - Vector3(q * .4, .25, 0), p1, p1.lerp(p2, .5), p2, p2.lerp(p3, .5), p3], [.46, .36, .25, .17, .13, .11], [D], [["chest"], ["w1" + s], ["w1" + s], ["w1" + s, "w2" + s], ["w2" + s], ["w2" + s, "w3" + s]], 8)
		cone(B, p3, p3 + Vector3(q * .1, .3, -.4), p3 + Vector3(q * .25, .25, -.8), .1, Color(.8, .74, .62), "w3" + s)
		var tips := [Vector3(q * 9.6 * W, 1.1, -.6), Vector3(q * 8.7 * W, 1.0, 2.2), Vector3(q * 6.9 * W, .95, 3.9), Vector3(q * 4.9 * W, .9, 4.3)]
		var rays := []
		var rb := []
		for f in 4:
			var tip: Vector3 = tips[f]
			var ray := []
			for i in 7:
				var u := i / 6.
				ray.append(p3.lerp(tip, u) + Vector3(0, sin(u * PI) * .35, 0))
			rays.append(ray)
			rb.append("f%d%s" % [f, s])
			B.bind(ids["f%d%s" % [f, s]])
			B.tube(ray, [.10, .085, .07, .055, .045, .03, .01], D, 5)
		# last panel attaches along arm and flank
		var body := []
		var bb := []
		for i in 7:
			var u := i / 6.
			body.append(p3.lerp(p2, u * 2.) if u < .5 else p2.lerp(Vector3(q * .62, .55, 1.9), (u - .5) * 2.))
			bb.append(["w3" + s, "w2" + s, "w2" + s, "w1" + s, "w1" + s, "chest", "hip"][i])
		for f in 4:
			var A: Array = rays[f]
			var last := f == 3
			var Z: Array = body if last else rays[f + 1]
			var N := 6
			var base := B.v.size()
			for i in 7:
				for j in N + 1:
					var kk := float(j) / N
					var pa: Vector3 = A[i]
					var pz: Vector3 = Z[i]
					var sc := 1. - .20 * sin(kk * PI) * pow(i / 6., 2.)
					var p := pa.lerp(pz, kk)
					p = p3.lerp(p, sc) if not last else p.lerp(p1.lerp(p3, .5), (1. - sc) * .6)
					p.y -= sin(kk * PI) * .22 * (i / 6.)
					B.bind(ids[rb[f]], ids[bb[i] if last else rb[f + 1]], kk)
					var cc: Color = (info.m as Color).lerp((info.m as Color).lightened(.25), kk * (1. - kk) * 2.)
					B.vert(p, Color(cc, lerpf(.97, .80, i / 6.)), Vector2(kk * 2., i * .5))
			for i in 6:
				for j in N:
					var a := base + i * (N + 1) + j
					var b := a + N + 1
					B.tri(a, b, a + 1)
					B.tri(a + 1, b, b + 1)
	finish(B, {glow_col = info.g, glow = 1.6, scale_tile = 2.2, scale_amt = .75, rough = .42, rim = .5})
	scale = Vector3.ONE * info.s
	if OS.get_thread_caller_id() == OS.get_main_thread_id(): # not needed when only the mesh is being prepared
		breath_fx = FX.stream(info.g, k == "ice")
		add_child(breath_fx)
	return self

func animate(dt: float) -> void:
	t += dt
	flap += dt * flap_speed * 5.2
	var f := sin(flap)
	var f2 := sin(flap - .9)
	var g := 1. - glide
	wing_snd -= dt
	if f > .95 and g > .5 and wing_snd <= 0. and is_inside_tree():
		wing_snd = .5
		Sfx.play3d("wing", global_position, 4)
	snap("root", Vector3(pitch + f * .04 * g, 0, -turn * .55))
	sk.set_bone_pose_position(ids.root, Vector3(0, -f * .35 * g, 0))
	pose("chest", Vector3(f * .07 * g, 0, 0))
	for s in ["L", "R"]:
		var q := -1. if s == "L" else 1.
		snap("w1" + s, Vector3(f2 * .12 * g, q * -.05, q * (f * lerpf(.72, .40, carry) * g + lerpf(.16, -.20, carry) + glide * .10 * sin(t * 1.3))))
		snap("w2" + s, Vector3(0, q * .1 * g * maxf(0, -f), q * (f2 * lerpf(.42, .24, carry) * g - .12)))
		snap("w3" + s, Vector3(0, q * .22 * g * maxf(0, f2), q * (sin(flap - 1.5) * .38 * g - .1)))
		for i in 4:
			snap("f%d%s" % [i, s], Vector3(0, q * (i - 1.5) * .05 * maxf(0, -f) * g, q * (sin(flap - 1.9 - i * .12) * .16 * g - .03)))
		pose("a1" + s, Vector3(-1.15 * tuck + .08 * sin(t * 2.), 0, q * .1))
		pose("a2" + s, Vector3(1.5 * tuck, 0, 0))
		pose("a3" + s, Vector3(-.6 * tuck, 0, 0))
		pose("l1" + s, Vector3(-1.2 * tuck, 0, q * .1))
		pose("l2" + s, Vector3(.75 * tuck, 0, 0))
		pose("l3" + s, Vector3(.55 * tuck, 0, 0))
	for i in 5:
		pose("n%d" % i, Vector3(look.y * .2 + sin(t * 1.4 - i * .5) *  .04 - .05 - carry * .13 - roar * .10 * (1. - carry) + breath * .04, look.x * .2 + sin(t * .9 - i * .6) * .05 + turn * .06, 0))
	pose("head", Vector3(.12 + look.y * .2 + roar * .18, look.x * .25, 0))
	pose("jaw", Vector3(-maxf(breath * .55, roar * .75) - .03, 0, 0))
	for i in 9:
		pose("t%d" % i, Vector3(sin(t * 1.7 - i * .55) * .06 - f * .03 * g + pitch * -.05, sin(t * 1.25 - i * .6) * .10 * (1. - carry * .55) * (1. - minf(absf(whip) * 14., .75)) - turn * .08 + whip, 0))
	apply(dt)
	roar = move_toward(roar, 0, dt * .7)
	param("charge", breath)
	breath_fx.emitting = false
	if breath_fx.emitting:
		breath_fx.global_transform = Transform3D(global_basis.orthonormalized() * Basis.from_euler(Vector3(look.y * .9 - .2, look.x * 1.2, 0)), bone_pos("head", Vector3(0, -.15, -2.)))

func do_roar(vol := 6.) -> void:
	roar = 1.6
	Sfx.play3d("roar_dragon", global_position, vol, randf_range(.85, 1.1) * (1.5 / info.s))

## where the ring sits: the bare patch of the back between the crests, followed through every beat, bank and climb
const SEAT := Vector3(0, 1.13, .35)
func saddle() -> Transform3D:
	var a := sk.get_bone_global_pose(ids.chest)
	var b := sk.get_bone_global_pose(ids.hip)
	var p: Vector3 = (a * (SEAT - rest.chest)).lerp(b * (SEAT - rest.hip), .5)
	var u := (a.basis.y + b.basis.y).normalized()
	var x := (a.basis.x + b.basis.x).normalized()
	var G := sk.global_transform
	var B := Basis(x, u, x.cross(u))
	return Transform3D((G.basis.orthonormalized() * B).orthonormalized(), G * p + G.basis.y.normalized() * .03)

func shape() -> Array:
	var k := scale.x
	var out := [[bone_pos("head", Vector3(0, 0, -1.)), bone_pos("n2"), .5 * k], [bone_pos("n2"), bone_pos("chest"), .6 * k], [bone_pos("chest"), bone_pos("hip"), 1.0 * k], [bone_pos("hip"), bone_pos("t3"), .5 * k], [bone_pos("t3"), bone_pos("t8"), .22 * k]]
	var W: float = info.wing
	for s in ["L", "R"]:
		var q := -1. if s == "L" else 1.
		var p3 := bone_pos("w3" + s)
		var T := []
		for f in 4:
			T.append(bone_pos("f%d%s" % [f, s], [Vector3(q * 9.6 * W, 1.1, -.6), Vector3(q * 8.7 * W, 1.0, 2.2), Vector3(q * 6.9 * W, .95, 3.9), Vector3(q * 4.9 * W, .9, 4.3)][f] - rest["w3" + s]))
		for f in 3:
			out.append([p3, T[f], T[f + 1]])
		var p2 := bone_pos("w2" + s)
		var p1 := bone_pos("w1" + s)
		var hp := bone_pos("hip", Vector3(q * .6, .5, .7))
		out.append([p2, p3, T[3]])
		out.append([p1, p2, T[3]])
		out.append([p1, T[3], hp])
	return out
