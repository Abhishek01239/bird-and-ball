class_name Beast extends Creature
## Quadrupeds: walking colossi and running predators from one parametric rig.
const KINDS := {
	frost_colossus = {name = "Glacier Titan", s = 5.2, c = Color(.56, .64, .74), b = Color(.30, .37, .50), g = Color(.4, .85, 1), leg = 2.5, body = 1.0, neck = .9, fur = 1.4, horn = "tusk", skin = 1},
	moss_colossus = {name = "Mossback Ancient", s = 5.4, c = Color(.30, .36, .18), b = Color(.45, .36, .24), g = Color(.75, 1, .35), leg = 2.5, body = 1.05, neck = 1.3, fur = 1.2, horn = "antler", skin = 1},
	dune_colossus = {name = "Dune Strider", s = 5.2, c = Color(.78, .56, .36), b = Color(.92, .76, .54), g = Color(1, .7, .2), leg = 3.0, body = .82, neck = 1.7, fur = 0., horn = "crest", skin = 0},
	void_colossus = {name = "Starhide Walker", s = 5.4, c = Color(.22, .16, .42), b = Color(.45, .28, .62), g = Color(.3, 1, .9), leg = 3.1, body = .85, neck = 1.2, fur = 0., horn = "crest", skin = 0},
	frost_stalker = {name = "Whiteout Stalker", s = 1.25, c = Color(.68, .73, .80), b = Color(.36, .42, .52), g = Color(.35, .85, 1), leg = 1.25, body = .62, neck = .55, fur = .8, horn = "none", skin = 1},
	forest_stalker = {name = "Thornback Prowler", s = 1.35, c = Color(.20, .17, .13), b = Color(.42, .32, .20), g = Color(1, .65, .15), leg = 1.3, body = .64, neck = .55, fur = .8, horn = "spine", skin = 1}}
var kind := ""
var info: Dictionary
var gait := 0.0
var speed := 0.0
var run := 0.0
var roar := 0.0
var lunge := 0.0
var look := 0.0
var step_cb: Callable
var was := [0., 0., 0., 0.]

func build(k: String) -> Beast:
	kind = k
	info = KINDS[k]
	species = k
	var B := new_mb()
	var C: Color = info.c
	var L: float = info.leg
	var R: float = info.body
	var N: float = info.neck
	var big: bool = info.s > 3
	bone("root", "", Vector3(0, L, 0))
	bone("chest", "root", Vector3(0, L + .1, -.7))
	bone("hip", "root", Vector3(0, L, .8))
	bone("n1", "chest", Vector3(0, L + .35, -1.5))
	bone("n2", "n1", Vector3(0, L + .35 + N * .35, -1.5 - N * .55))
	bone("head", "n2", Vector3(0, L + .35 + N * .7, -1.5 - N * 1.0))
	var H: Vector3 = rest.head
	bone("jaw", "head", H + Vector3(0, -.12, -.1))
	for i in 5:
		bone("t%d" % i, "hip" if i == 0 else "t%d" % (i - 1), Vector3(0, L + .05 - i * .1, 1.7 + i * .5))
	for s in ["L", "R"]:
		var q := -1. if s == "L" else 1.
		for e in [["f", -1.05], ["h", 1.15]]:
			var x: float = q * R * .62
			bone(e[0] + "1" + s, "chest" if e[0] == "f" else "hip", Vector3(x, L - .15, e[1]))
			bone(e[0] + "2" + s, e[0] + "1" + s, Vector3(x, L * .52, e[1] + (.08 if e[0] == "f" else -.12)))
			bone(e[0] + "3" + s, e[0] + "2" + s, Vector3(x, L * .10, e[1] + (0. if e[0] == "f" else .06)))
	var iv := [[H.z - .1, rest.n2.z, "n2"], [rest.n2.z, -1.5, "n1"], [-1.5, .1, "chest"], [.1, 1.7, "hip"]]
	for i in 5:
		iv.append([1.7 + i * .5, 2.2 + i * .5, "t%d" % i])
	var prof := [[4.1, .03, -.42], [3.4, .09, -.3], [2.7, .16, -.15], [2.0, .34, 0.], [1.4, .84, .0], [.6, .98, .02], [-.3, 1.02, .06], [-1.0, 1.0, .12], [-1.5, .74, .28], [lerpf(-1.5, H.z, .4), .50, .35 + N * .27], [lerpf(-1.5, H.z, .75), .40, .35 + N * .52], [H.z, .36, .35 + N * .7]]
	var rg := []
	for p in prof:
		var bn := chain(p[0], iv)
		rg.append({p = Vector3(0, L + p[2], p[0]), r = Vector3.RIGHT, u = Vector3.UP, x = p[1] * R, y = p[1] * R * 1.05, yb = p[1] * R * (1.12 if big else .95), c = C, b0 = bn[0], b1 = bn[1], w = bn[2]})
	B.loft(rg, 16, true, 1.5, 8., info.b)
	# head
	B.bind(ids.head)
	var hs := .95 if big else .8
	var hr := []
	for p in [[.30, .24, .26, .02], [.10, .37, .36, .05], [-.14, .41, .36, .06], [-.34, .37, .30, .03], [-.50, .27, .23, -.03], [-.70, .21, .19, -.07], [-.90, .20, .18, -.09], [-1.02, .15, .13, -.10], [-1.08, .06, .06, -.10]]:
		hr.append({p = H + Vector3(0, p[3], p[0]) * hs, r = Vector3.RIGHT, u = Vector3.UP, x = p[1] * hs, y = p[2] * hs, yb = p[2] * hs * .55, c = C.lightened(.05) if p[0] > -.6 else C.darkened(.18)})
	B.loft(hr, 14, true, 2., 4.)
	B.ball(H + Vector3(0, .0, -1.06) * hs, Vector3(.10, .07, .07) * hs, Color(.06, .05, .06), 9, 6)
	for q in [-1., 1.]:
		B.ball(H + Vector3(q * .24, .24, -.36) * hs, Vector3(.15, .065, .16) * hs, C.darkened(.28), 9, 6)
		B.ball(H + Vector3(q * .27, -.10, -.22) * hs, Vector3(.13, .16, .22) * hs, C.darkened(.08), 9, 6)
	for q in [-1., 1.]:
		B.ball(H + Vector3(q * .275, .115, -.45) * hs, Vector3(.045, .042, .07) * hs, Color(info.g, 0), 7, 5)
		cone(B, H + Vector3(q * .26, .24, .0) * hs, H + Vector3(q * .42, .5, .1) * hs, H + Vector3(q * .46, .66, .22) * hs, .1 * hs, C.darkened(.2), "head")
		for i in 4:
			B.tube([H + Vector3(q * (.17 - i * .015), -.14, -.6 - i * .13) * hs, H + Vector3(q * (.17 - i * .015), -.235, -.62 - i * .13) * hs], [.03 * hs, .003], Color(.96, .93, .85), 4)
		match info.horn:
			"tusk":
				cone(B, H + Vector3(q * .24, -.1, -.6) * hs, H + Vector3(q * .62, -.55, -1.25) * hs, H + Vector3(q * .5, .1, -1.9) * hs, .12, Color(.92, .90, .84), "head", Color(1, 1, 1), 8)
				cone(B, H + Vector3(q * .3, .22, -.05), H + Vector3(q * .95, .42, .25), H + Vector3(q * 1.25, .95, -.15), .13, Color(.35, .38, .45), "head", Color(.7, .85, .95), 7)
			"antler":
				var a := H + Vector3(q * .2, .3, 0)
				var e := a + Vector3(q * .9, 1.25, .35)
				cone(B, a, a + Vector3(q * .75, .55, .4), e, .1, Color(.42, .33, .22), "head", Color(.75, .66, .48), 7)
				for i in 4:
					var p := a.lerp(e, .3 + i * .2) + Vector3(q * .22 * sin(PI * (.3 + i * .2)), -.05, .08)
					cone(B, p, p + Vector3(q * .12, .3, -.18), p + Vector3(q * .05, .62, -.3), .055, Color(.5, .4, .27), "head", Color(.8, .72, .5), 5)
			"crest":
				cone(B, H + Vector3(q * .16, .3, -.1), H + Vector3(q * .3, .75, .4), H + Vector3(q * .2, 1.0, 1.05), .13, C.darkened(.35), "head", Color(info.g, .5), 7)
	B.bind(ids.jaw)
	B.loft([{p = H + Vector3(0, -.20, .0) * hs, r = Vector3.RIGHT, u = Vector3.UP, x = .27 * hs, y = .06, yb = .12 * hs, c = C}, {p = H + Vector3(0, -.24, -.5) * hs, r = Vector3.RIGHT, u = Vector3.UP, x = .22 * hs, y = .05, yb = .1 * hs, c = C}, {p = H + Vector3(0, -.22, -1.0) * hs, r = Vector3.RIGHT, u = Vector3.UP, x = .10 * hs, y = .04, yb = .06 * hs, c = C}], 10, true, 2., 3., info.b)
	B.box(H + Vector3(0, -.19, -.45) * hs, Vector3(.28, .03, .8) * hs, Color(.75, .25, .22))
	# legs
	for s in ["L", "R"]:
		for e in ["f", "h"]:
			var a: Vector3 = rest[e + "1" + s]
			var kn: Vector3 = rest[e + "2" + s]
			var f: Vector3 = rest[e + "3" + s]
			var th := (.36 if big else .24) * (1.1 if e == "h" else 1.)
			limb(B, [a + Vector3(0, .25, 0), a + Vector3(0, -.15, 0), a.lerp(kn, .6), kn, kn.lerp(f, .6), f], [th * 1.15, th * 1.2, th * .85, th * .62, th * .5, th * .55], [C, C, C, C.darkened(.1), C.darkened(.2), C.darkened(.3)], [["chest" if e == "f" else "hip"], [e + "1" + s], [e + "1" + s], [e + "1" + s, e + "2" + s], [e + "2" + s], [e + "2" + s, e + "3" + s]], 10)
			B.bind(ids[e + "3" + s])
			B.ball(f + Vector3(0, -L * .05 + .02, -.08), Vector3(th * .75, L * .055 + .03, th * .95), C.darkened(.35), 9, 6)
			for i in 3:
				B.tube([f + Vector3((i - 1) * th * .42, -L * .06, -th * .6), f + Vector3((i - 1) * th * .5, -L * .095, -th * 1.25)], [th * .17, .01], Color(.14, .12, .12), 5)
	# coat: overlapping fur/moss tufts, spines or plates
	var r := RandomNumberGenerator.new()
	r.seed = hash(k)
	if info.fur > 0. and not B.dry:
		for i in 1100:
			var z := lerpf(1.95, H.z + .25, i / 1100.) + r.randf_range(-.08, .08)
			var a := r.randf_range(-.75, PI + .75)
			var near_ring := 0
			for j in rg.size() - 1:
				if z <= rg[j].p.z and z >= rg[j + 1].p.z:
					near_ring = j
			var g0: Dictionary = rg[near_ring]
			var g1: Dictionary = rg[near_ring + 1]
			var fq := clampf((g0.p.z - z) / maxf(.001, g0.p.z - g1.p.z), 0., 1.)
			var pr := lerpf(g0.x, g1.x, fq)
			var bn := chain(z, iv)
			B.bind(bn[0], bn[1], bn[2])
			var d := Vector3(cos(a), sin(a), 0)
			var p := Vector3(0, lerpf(g0.p.y, g1.p.y, fq), z) + d * pr * .97
			var mane := 1. + (.45 if big else 1.1) * smoothstep(-.6, -1.5, z) + .8 * smoothstep(.0, -.6, sin(a))
			var len_: float = info.fur * r.randf_range(.10, .20) * R * mane
			var tip := p + d * len_ * .34 + Vector3(0, -len_ * .45, len_ * .85)
			var sd := Vector3(-d.y, d.x, 0) * len_ * .30
			var cc := C.lerp(info.b, r.randf() * .75).lightened(r.randf() * .10)
			var v0 := B.vert(p + sd, cc.darkened(.22), Vector2(r.randf(), 0))
			B.vert(p - sd, cc.darkened(.22), Vector2(r.randf(), .1))
			B.vert(tip, cc.lightened(.12), Vector2(r.randf(), .3))
			B.tri(v0, v0 + 1, v0 + 2)
			for j in 3:
				B.forced_n[v0 + j] = (d + Vector3(r.randf() - .5, r.randf() * .4, r.randf() - .5) * .5).normalized()
	if info.horn in ["crest", "spine", "antler"]:
		for i in 12:
			var z := -1.5 + i * .3
			var bn := chain(z, iv)
			var h := (.5 if info.horn != "antler" else .32) * sin(PI * (i + 1) / 13.) + .1
			var y := L + .08 + R * (.98 if z > -1.1 else .85) * (1. if z < 1.3 else .7)
			B.bind(bn[0], bn[1], bn[2])
			B.tube([Vector3(0, y - .15, z), Vector3(0, y + h * .6, z + .12), Vector3(0, y + h, z + .3)], [.16 * h + .06, .1 * h + .03, .005], C.darkened(.4), 6, Color(info.g, .45))
	finish(B, {glow_col = info.g, glow = 2.2, scale_tile = 2., scale_amt = .7 if info.skin == 0 else .55, rough = .9, rim = .12, skin = info.skin})
	scale = Vector3.ONE * info.s
	return self

func animate(dt: float) -> void:
	t += dt
	gait += dt * speed
	var g := gait
	snap("root", Vector3(sin(g * 2. + .5) * .10 * run - lunge * .25, 0, sin(g) * .03 * (1 - run)))
	sk.set_bone_pose_position(ids.root, rest.root + Vector3(0, absf(sin(g)) * lerpf(.05, .28, run) - .1 * run, 0))
	var off := {fL = 0., hR = lerpf(PI * .5, 2.6, run), fR = lerpf(PI, .7, run), hL = lerpf(PI * 1.5, 3.3, run)}
	var i := 0
	for kk in off:
		var k := String(kk)
		var a: float = g + off[k]
		var e: String = k[0]
		var s: String = k[1]
		var sw := sin(a)
		var lift := maxf(0., cos(a))
		var A := lerpf(.34, .85, run)
		snap(e + "1" + s, Vector3(sw * A + (lunge * .9 if e == "f" else -lunge * .7), 0, 0))
		snap(e + "2" + s, Vector3(-lift * lerpf(.75, 1.5, run) - (.1 if e == "f" else -.1) - .15 * run, 0, 0))
		snap(e + "3" + s, Vector3(lift * .6 - sw * A * .5, 0, 0))
		if was[i] > 0. and cos(a) <= 0. and step_cb.is_valid():
			step_cb.call(k)
		was[i] = cos(a)
		i += 1
	pose("chest", Vector3(-sin(g * 2.) * .08 * run, sin(g) * .05, 0))
	pose("n1", Vector3(sin(g * 2. - .5) * .06 + roar * .12, look * .4, 0))
	pose("n2", Vector3(sin(g * 2. - .9) * .05 + roar * .15, look * .35, 0))
	pose("head", Vector3(-.12 + roar * .1 + sin(t) * .04, look * .35, 0))
	pose("jaw", Vector3(-maxf(roar * .5, lunge * .6) - .04, 0, 0))
	for j in 5:
		pose("t%d" % j, Vector3(-.10 + sin(t * 1.4 - j * .5) * .07, sin(t * 1.1 + g * .5 - j * .55) * .16, 0))
	apply(dt)
	roar = move_toward(roar, 0, dt * .5)

func do_roar(snd := "roar_beast", vol := 6.) -> void:
	roar = 1.3
	Sfx.play3d(snd, global_position, vol, randf_range(.9, 1.1))
