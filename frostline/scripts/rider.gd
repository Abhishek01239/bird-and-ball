class_name Rider extends Creature
## The player: skinned humanoid on a modelled hoverboard, driven by a blended pose state machine.
const CHARS := [
	{id = "nova", name = "NOVA", cost = 0, suit = Color(.10, .42, .72), trim = Color(.95, .96, 1), glow = Color(.25, .9, 1), desc = "Frostline courier"},
	{id = "ember", name = "EMBER", cost = 300, suit = Color(.62, .12, .08), trim = Color(.12, .11, .13), glow = Color(1, .5, .1), desc = "Rift diver"},
	{id = "moss", name = "MOSS", cost = 600, suit = Color(.20, .34, .14), trim = Color(.72, .58, .34), glow = Color(.7, 1, .3), desc = "Beast tracker"},
	{id = "volt", name = "VOLT", cost = 1000, suit = Color(.14, .12, .20), trim = Color(.95, .80, .10), glow = Color(1, .9, .2), desc = "Metro racer"},
	{id = "astra", name = "ASTRA", cost = 1800, suit = Color(.86, .84, .92), trim = Color(.46, .22, .72), glow = Color(1, .4, .95), desc = "Xeno pilot"}]
const BOARDS := [
	{id = "glacier", name = "GLACIER MK I", cost = 0, c = Color(.90, .94, 1), t = Color(.10, .35, .65), g = Color(.25, .85, 1), shape = 0},
	{id = "razor", name = "RAZORBACK", cost = 250, c = Color(.13, .13, .16), t = Color(.85, .15, .12), g = Color(1, .3, .15), shape = 1},
	{id = "manta", name = "SAND MANTA", cost = 500, c = Color(.85, .62, .34), t = Color(.30, .20, .14), g = Color(1, .8, .25), shape = 2},
	{id = "tide", name = "TIDEBREAKER", cost = 900, c = Color(.05, .42, .46), t = Color(.92, .92, .86), g = Color(.2, 1, .8), shape = 0},
	{id = "wyrm", name = "WYRMSCALE", cost = 1500, c = Color(.36, .08, .28), t = Color(.95, .75, .30), g = Color(1, .45, .85), shape = 1},
	{id = "singularity", name = "SINGULARITY", cost = 2500, c = Color(.06, .05, .12), t = Color(.40, .30, .85), g = Color(.65, .45, 1), shape = 2}]
var state := "ride"
var lean := 0.0
var air := 0.0
var vy := 0.0
var spin := 0.0
var squash := 0.0
var board: Node3D
var jets: Array[GPUParticles3D] = []
var trail: MeshInstance3D
var yaw_off := 0.0
var ch: Dictionary

func build(char_i: int, board_i: int) -> Rider:
	species = "rider"
	ch = CHARS[char_i]
	blend = 13.
	var B := new_mb()
	var S: Color = ch.suit
	var T: Color = ch.trim
	var G := Color(ch.glow, 0.)
	var D := S.darkened(.45)
	bone("hips", "", Vector3(0, .98, 0))
	bone("spine", "hips", Vector3(0, 1.12, 0))
	bone("chest", "spine", Vector3(0, 1.30, 0))
	bone("head", "chest", Vector3(0, 1.58, 0))
	for i in 4:
		bone("sc%d" % i, "chest" if i == 0 else "sc%d" % (i - 1), Vector3(0, 1.50, .12 + i * .20))
	for s in ["L", "R"]:
		var q := -1. if s == "L" else 1.
		bone("ua" + s, "chest", Vector3(q * .20, 1.47, 0))
		bone("la" + s, "ua" + s, Vector3(q * .47, 1.47, 0))
		bone("ha" + s, "la" + s, Vector3(q * .72, 1.47, 0))
		bone("ul" + s, "hips", Vector3(q * .10, .94, 0))
		bone("ll" + s, "ul" + s, Vector3(q * .11, .52, 0))
		bone("ft" + s, "ll" + s, Vector3(q * .11, .10, 0))
	var V := func(y: float, x: float, z: float, c: Color, a: String, b := "", w := 0., zo := 0.) -> Dictionary: return {p = Vector3(0, y, zo), r = Vector3.RIGHT, u = Vector3.BACK, x = x, y = z, c = c, b0 = ids[a], b1 = ids[b] if b != "" else 0, w = w}
	B.loft([V.call(.88, .13, .10, D, "hips"), V.call(.97, .165, .125, D, "hips"), V.call(1.05, .150, .110, T, "hips", "spine", .5), V.call(1.07, .152, .112, S, "spine", "hips", .4), V.call(1.20, .160, .115, S, "spine", "chest", .4), V.call(1.34, .195, .130, S, "chest"), V.call(1.45, .200, .125, S.lightened(.06), "chest"), V.call(1.52, .130, .100, S, "chest"), V.call(1.56, .075, .075, D, "chest", "head", .5), V.call(1.62, .070, .070, D, "head")], 16)
	B.bind(ids.chest)
	B.box(Vector3(0, 1.20, .17), Vector3(.24, .30, .12), T.darkened(.15), Basis.IDENTITY, null, .85)
	B.box(Vector3(0, 1.24, .235), Vector3(.05, .20, .02), G)
	for q in [-1, 1]:
		B.box(Vector3(q * .11, 1.18, -.115), Vector3(.05, .30, .03), T)
		B.ball(Vector3(q * .215, 1.485, 0), Vector3(.085, .075, .09), T, 9, 6)
	B.box(Vector3(0, 1.36, -.128), Vector3(.09, .05, .02), G)
	B.bind(ids.head)
	var h := Vector3(0, 1.72, 0)
	B.ball(h, Vector3(.135, .150, .155), T, 16, 11)
	B.ball(h + Vector3(0, .005, -.062), Vector3(.122, .090, .128), Color(.03, .05, .08), 14, 9)
	B.ball(h + Vector3(0, .012, -.072), Vector3(.112, .020, .126), Color(ch.glow, .25), 14, 5)
	B.box(h + Vector3(0, .125, .0), Vector3(.035, .045, .24), S)
	for q in [-1, 1]:
		B.loft([{p = h + Vector3(q * .118, -.01, .01), r = Vector3.BACK, u = Vector3.UP, x = .05, y = .05, c = S}, {p = h + Vector3(q * .15, -.01, .01), r = Vector3.BACK, u = Vector3.UP, x = .04, y = .04, c = G}], 10)
	# scarf
	for i in 5:
		var z := .10 + i * .19
		B.bind(ids["sc%d" % clampi(i - 1, 0, 3)], ids["sc%d" % clampi(i, 0, 3)], .5)
		var v := B.vert(Vector3(-.09 - i * .008, 1.52, z), Color(ch.glow).lerp(S, .25))
		B.vert(Vector3(.09 + i * .008, 1.52, z), Color(ch.glow).lerp(S, .25))
		if i > 0:
			B.tri(v - 2, v, v - 1)
			B.tri(v - 1, v, v + 1)
	for s in ["L", "R"]:
		var q := -1. if s == "L" else 1.
		limb(B, [Vector3(q * .13, 1.47, 0), Vector3(q * .26, 1.47, 0), Vector3(q * .40, 1.47, 0), Vector3(q * .47, 1.47, 0), Vector3(q * .56, 1.47, 0), Vector3(q * .70, 1.47, 0)], [.068, .068, .056, .052, .054, .040], [S, S, S, D, D, T], [["chest", "ua" + s], ["ua" + s], ["ua" + s], ["ua" + s, "la" + s], ["la" + s], ["la" + s, "ha" + s]], 10)
		B.bind(ids["ha" + s])
		B.ball(Vector3(q * .765, 1.47, 0), Vector3(.065, .032, .048), T.darkened(.3), 8, 6)
		B.bind(ids["la" + s])
		B.box(Vector3(q * .60, 1.505, 0), Vector3(.14, .03, .05), G)
		limb(B, [Vector3(q * .085, .97, 0), Vector3(q * .10, .86, 0), Vector3(q * .11, .66, 0), Vector3(q * .11, .52, 0), Vector3(q * .11, .40, .01), Vector3(q * .11, .13, 0)], [.095, .100, .078, .066, .070, .048], [D, D, D, S, S, S], [["hips", "ul" + s], ["ul" + s], ["ul" + s], ["ul" + s, "ll" + s], ["ll" + s], ["ll" + s, "ft" + s]], 11)
		B.bind(ids["ll" + s])
		B.ball(Vector3(q * .11, .53, -.055), Vector3(.055, .075, .035), T, 8, 6)
		B.bind(ids["ft" + s])
		B.loft([{p = Vector3(q * .11, .06, .10), r = Vector3.RIGHT, u = Vector3.UP, x = .055, y = .07, yb = .06, c = T}, {p = Vector3(q * .11, .07, .0), r = Vector3.RIGHT, u = Vector3.UP, x = .062, y = .10, yb = .07, c = T}, {p = Vector3(q * .11, .05, -.12), r = Vector3.RIGHT, u = Vector3.UP, x = .062, y = .05, yb = .05, c = T}, {p = Vector3(q * .11, .04, -.19), r = Vector3.RIGHT, u = Vector3.UP, x = .035, y = .03, yb = .04, c = T}], 10)
	finish(B, {glow_col = Color.WHITE, glow = .1, scale_amt = .28, scale_tile = 7., rough = .55, rim = .7, skin = 2})
	mat.set_shader_parameter("glow_col", ch.glow)
	mat.set_shader_parameter("glow", 2.6)
	sk.position.y = .16
	board = Node3D.new()
	add_child(board)
	board.add_child(board_mesh(board_i))
	var bg: Color = BOARDS[board_i].g
	for x in [-.18, .18]:
		var p := FX.make(22, .20, .17)
		var m: ParticleProcessMaterial = p.process_material
		m.direction = Vector3(0, 0, 1)
		m.spread = 5
		m.initial_velocity_min = 5
		m.initial_velocity_max = 8
		m.gravity = Vector3.ZERO
		m.scale_curve = FX.curve(1.2, .7, .05)
		m.color_ramp = FX.ramp(Color(bg.lightened(.6), .55), Color(bg, .28), Color(bg, 0))
		p.local_coords = true
		p.position = Vector3(x, .05, .98)
		board.add_child(p)
		jets.append(p)
	return self

static func board_mesh(i: int) -> MeshInstance3D:
	var d: Dictionary = BOARDS[i]
	var b := MB.new()
	var sh: int = d.shape
	var G := Color(d.g, 0)
	var rg := []
	for k in 15:
		var u := k / 14.
		var z := 1.02 - u * 2.04
		var w := .27 * pow(maxf(0.001, 1. - pow(absf(u * 2 - 1), [3.2, 5.0, 2.2][sh])), .5)
		if sh == 1:
			w *= lerpf(1.12, .62, u)
		if sh == 2:
			w *= 1.15 + .35 * sin(u * PI)
		var y := .06 + .20 * pow(maxf(0., u - .72) / .28, 2.) + .08 * pow(maxf(0., .16 - u) / .16, 2.)
		rg.append({p = Vector3(0, y, z), r = Vector3.RIGHT, u = Vector3.UP, x = maxf(.01, w), y = .035, yb = .05, c = d.c if absf(u - .5) > .16 else (d.t as Color)})
	b.loft(rg, 14)
	for q in [-1., 1.]:
		var pts := []
		for k in 11:
			var u := .08 + k * .084
			var w: float = lerpf(rg[int(u * 14)].x, rg[mini(int(u * 14) + 1, 14)].x, u * 14 - int(u * 14))
			pts.append(Vector3(q * (w + .012), lerpf(rg[int(u * 14)].p.y, rg[mini(int(u * 14) + 1, 14)].p.y, u * 14 - int(u * 14)), 1.02 - u * 2.04))
		var ra := []
		ra.resize(11)
		ra.fill(.018)
		b.tube(pts, ra, G, 5)
		b.loft([{p = Vector3(q * .18, .05, 1.02), r = Vector3.RIGHT, u = Vector3.UP, x = .075, y = .06, c = (d.t as Color).darkened(.3)}, {p = Vector3(q * .18, .05, .62), r = Vector3.RIGHT, u = Vector3.UP, x = .085, y = .07, c = d.t}, {p = Vector3(q * .18, .06, .42), r = Vector3.RIGHT, u = Vector3.UP, x = .03, y = .03, c = d.t}], 10)
		b.ball(Vector3(q * .18, .05, 1.02), Vector3(.055, .045, .02), G, 8, 5)
		if sh > 0:
			b.quad(Vector3(q * .24, .06, .30), Vector3(q * (.52 if sh == 2 else .40), .10, .75), Vector3(q * (.50 if sh == 2 else .42), .10, .98), Vector3(q * .22, .06, .85), d.t)
	for z in [-.42, .42]:
		b.ball(Vector3(0, .005, z), Vector3(.15, .03, .15), G, 12, 5)
	for z in [-.33, .33]:
		b.box(Vector3(0, .09, z), Vector3(.34, .025, .20), Color(.06, .06, .08))
	var m := MeshInstance3D.new()
	m.mesh = Props.one(b, "metal")
	return m

func animate(dt: float) -> void:
	t += dt
	var y := -PI * .5 + .35 + yaw_off
	var hip := Vector3(0, .82, 0)
	var bob := sin(t * 3.1) * .015
	var L := clampf(lean, -1.4, 1.4)
	# base: relaxed surf stance (left foot leads)
	var P := {hips = Vector3(-.10, y, L * .10), spine = Vector3(-.22, .10, 0), chest = Vector3(-.16, .25 + L * .15, 0), head = Vector3(.16, 1.0 - yaw_off * .6, 0), uaL = Vector3(.1, -.35, .85 + sin(t * 2.3) * .06), laL = Vector3(0, -.45, .15), uaR = Vector3(-.1, .30, -.75 - sin(t * 2.3) * .06), laR = Vector3(0, .55, -.1), ulL = Vector3(.55, -.1, -.40), llL = Vector3(-.85, 0, 0), ftL = Vector3(.32, 0, .40), ulR = Vector3(.55, .1, .40), llR = Vector3(-.85, 0, 0), ftR = Vector3(.32, 0, -.40)}
	match state:
		"ride":
			hip.y = .84 - absf(L) * .06
			P.uaL.z += -L * .35
			P.uaR.z += -L * .35
			P.chest.z = -L * .12
		"boost":
			hip = Vector3(0, .70, 0)
			P.spine = Vector3(-.55, .1, 0)
			P.chest = Vector3(-.40, .2, 0)
			P.head.x = .62
			P.uaL = Vector3(.4, .9, 1.15)
			P.laL = Vector3(0, -.2, 0)
			P.uaR = Vector3(.3, -.2, -1.2)
			P.laR.y = .15
			P.ulL.x = .95
			P.ulR.x = .95
			P.llL.x = -1.45
			P.llR.x = -1.45
			P.ftL.x = .5
			P.ftR.x = .5
		"drift":
			hip = Vector3(0, .62, 0)
			P.hips.y = y - signf(L) * .55
			P.spine.x = -.5
			P.uaL = Vector3(0, -.2, 1.2 if L > 0 else .1)
			P.uaR = Vector3(0, .2, -.1 if L > 0 else -1.2)
			P.ulL.x = 1.1
			P.ulR.x = 1.0
			P.llL.x = -1.7
			P.llR.x = -1.6
			P.ftL.x = .6
			P.ftR.x = .6
		"slide":
			hip = Vector3(0, .36, .10)
			P.spine = Vector3(-.75, .1, 0)
			P.chest = Vector3(-.65, .1, 0)
			P.head.x = .85
			P.uaL = Vector3(0, .5, 1.0)
			P.uaR = Vector3(0, -.3, -.2)
			P.ulL.x = 1.75
			P.ulR.x = 1.75
			P.llL.x = -2.35
			P.llR.x = -2.35
			P.ftL.x = .6
			P.ftR.x = .6
		"jump":
			hip.y = .74
			P.uaL = Vector3(.2, -.3, .1)
			P.uaR = Vector3(-.1, .3, -.05)
			P.ulL.x = .95
			P.ulR.x = 1.05
			P.llL.x = -1.45
			P.llR.x = -1.55
			P.ftL.x = .5
			P.ftR.x = .5
		"fall":
			hip.y = .90
			P.uaL = Vector3(sin(t * 9.) * .3, -.2, -.45)
			P.uaR = Vector3(cos(t * 9.) * .3, .2, .45)
			P.ulL.x = .4
			P.ulR.x = .45
			P.llL.x = -.65
			P.llR.x = -.7
			P.spine.x = -.05
		"grind":
			hip = Vector3(0, .72, 0)
			P.hips.y = y + 1.0
			P.head.y = .1
			P.uaL = Vector3(0, 0, .15 + sin(t * 6.) * .15)
			P.uaR = Vector3(0, 0, -.15 + sin(t * 6. + 1.) * .15)
			P.ulL.x = .9
			P.ulR.x = .9
			P.llL.x = -1.4
			P.llR.x = -1.4
		"wall":
			hip.y = .70
			P.uaL = Vector3(0, -.4, .3)
			P.uaR = Vector3(0, .4, -.4)
			P.ulL.x = .95
			P.ulR.x = .95
			P.llL.x = -1.45
			P.llR.x = -1.45
			P.spine.x = -.4
		"fly":
			hip.y = .72
			P.uaL = Vector3(0, sin(t * 1.6) * .1, -.05)
			P.uaR = Vector3(0, 0, .05)
			P.ulL.x = .9
			P.ulR.x = .9
			P.llL.x = -1.35
			P.llR.x = -1.35
			P.spine.x = -.45
		"crash":
			P.uaL = Vector3(sin(t * 14.), 0, -.8)
			P.uaR = Vector3(cos(t * 13.), 0, .8)
			P.ulL = Vector3(1.2 + sin(t * 11.) * .5, 0, -.3)
			P.ulR = Vector3(.2 + cos(t * 12.) * .6, 0, .3)
			P.llL.x = -1.2
			P.llR.x = -.8
			P.spine.x = -.5
			P.head.x = -.3
		"idle":
			hip.y = .93 + sin(t * 1.7) * .008
			P.hips = Vector3(0, y + .3, 0)
			P.spine.x = -.06
			P.chest = Vector3(-.03 + sin(t * 1.7) * .02, .2, 0)
			P.head = Vector3(.02, .6 + sin(t * .6) * .4, 0)
			P.uaL = Vector3(.1, -.2, 1.25)
			P.uaR = Vector3(.1, .2, -1.25)
			P.laL.y = -.3
			P.laR.y = .3
			P.ulL.x = .18
			P.ulR.x = .18
			P.llL.x = -.28
			P.llR.x = -.28
			P.ftL.x = .1
			P.ftR.x = .1
	hip.y += bob - squash * .28
	for n in P:
		pose(n, P[n])
	for i in 4:
		pose("sc%d" % i, Vector3(sin(t * 11. - i * 1.1) * .16 + clampf(vy * .02, -.4, .4), -y * (1. if i == 0 else 0.) + sin(t * 8. - i) * .16 - L * .12, 0))
	var hc: Vector3 = cur.get("_hip", hip)
	hc = hc.lerp(hip, 1. - exp(-14. * dt))
	cur["_hip"] = hc
	sk.set_bone_pose_position(ids.hips, hc)
	apply(dt)
	squash = move_toward(squash, 0, dt * 3.2)
	var by := 0.
	if state == "grind":
		by = 1.0
	if state == "drift":
		by = -signf(L) * .55
	board.rotation.y = lerp_angle(board.rotation.y, by + spin, 1. - exp(-12. * dt))
	sk.rotation.y = board.rotation.y * .25 + spin * .75
