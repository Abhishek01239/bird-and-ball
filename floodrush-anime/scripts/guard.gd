class_name Guard
## Spawn validation. Every obstacle asks for its place before geometry is made, every finished section is swept once more,
## ducks are moved out of anything solid, and live dangers have to leave a way through.
const LANE := 1.9 ## narrowest gap allowed between two solids standing side by side (the tube is 1.1 wide)
const WAY := 2.2 ## at least one opening this wide stays free across every row
const NO := Vector2(NAN, NAN)

static func tall(b: WorldGen.Box) -> bool:
	return b.kind == WorldGen.ROT or (b.kind == WorldGen.SOLID and maxf(b.hf, b.hb) > .5 and b.bot < 1.2)

## footprint including everything it sweeps while it moves: [s0, s1, x0, x1]
static func area(b: WorldGen.Box) -> Array:
	if b.kind == WorldGen.ROT:
		var s := (b.s0 + b.s1) * .5
		var x := (b.x0 + b.x1) * .5
		return [s - b.arm, s + b.arm, x - b.arm, x + b.arm]
	return [b.s0, b.s1, b.x0 - b.dx - b.amp, b.x1 - b.dx + b.amp]

## how far apart two things have to be: [along, across]; either one is enough
static func room(a: WorldGen.Box, b: WorldGen.Box) -> Vector2:
	var A := a if a.s0 <= b.s0 else b
	var ta := tall(a)
	var tb := tall(b)
	if ta and tb:
		return Vector2(1.6, LANE)
	if a.kind == WorldGen.LOWBAR and b.kind == WorldGen.LOWBAR:
		return Vector2(8., .3)
	if a.kind == WorldGen.LOWBAR or b.kind == WorldGen.LOWBAR:
		var o := b if a.kind == WorldGen.LOWBAR else a
		if o.kind == WorldGen.KICK:
			return Vector2(12. if A == o else 4., .4)
		return Vector2(3. if tall(o) else .4, .4)
	if WorldGen.KICK in [a.kind, b.kind] and (ta or tb):
		return Vector2(.0 if A.kind == WorldGen.KICK else 3., .5)
	return Vector2(.3, .3)

static func hit(a: WorldGen.Box, b: WorldGen.Box, slack := 0.) -> bool:
	if a == b or (a.grp != 0 and a.grp == b.grp):
		return false
	# panes stand in the frame that holds them
	if WorldGen.GLASS in [a.kind, b.kind] and not (is_nan(a.gate) and is_nan(b.gate)):
		return false
	var p := area(a)
	var q := area(b)
	var r := room(a, b)
	return p[1] + r.x - slack > q[0] and q[1] + r.x - slack > p[0] and p[3] + r.y - slack > q[2] and q[3] + r.y - slack > p[2]

static func clear(c: WorldGen.Ctx, b: WorldGen.Box) -> bool:
	var q := c.sec
	if q.g0 < INF and b.s1 > q.g0 - 1. and b.s0 < q.g1 + 1.:
		return false
	if b.s0 < q.s0 + 1. or b.s1 > q.s1 - 1.:
		return false
	for o in q.boxes:
		if hit(o, b):
			return false
	return not tall(b) or way(q, b)

## is some opening left across the route beside `b`?
static func way(q: WorldGen.Sec, b: WorldGen.Box) -> bool:
	var hw := q.hw(b.s0) - .1
	var A := area(b)
	var iv := [[A[2], A[3]]]
	for o in q.boxes:
		if tall(o):
			var a := area(o)
			if a[1] > A[0] - 1.6 and a[0] < A[1] + 1.6:
				iv.append([a[2], a[3]])
	return widest(iv, hw) >= WAY

static func widest(iv: Array, hw: float) -> float:
	iv.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var at := -hw
	var best := 0.
	for i in iv:
		best = maxf(best, minf(i[0], hw) - at)
		at = maxf(at, i[1])
	return maxf(best, hw - at)

## nearest free place for something this big, or NO
static func fit(c: WorldGen.Ctx, s: float, x: float, hs: float, hx: float, kind := 0, h := 1., slide := 9., amp := 0.) -> Vector2:
	var b := WorldGen.Box.new()
	b.kind = kind
	b.hf = h
	b.hb = h
	b.grp = c.grp
	b.amp = amp
	if kind == WorldGen.ROT:
		b.arm = hx
	var hw := c.sec.hw(s) - hx - .15
	for ds: float in ([0.] if slide <= 0. else [0., 1.5, -1.5, 3.]):
		for i in int(slide / .5) + 1:
			for e: float in ([1.] if i == 0 else [1., -1.]):
				var xx := x + i * .5 * e
				if i > 0 and absf(xx) > hw:
					continue
				b.s0 = s + ds - hs
				b.s1 = s + ds + hs
				b.x0 = xx - hx
				b.x1 = xx + hx
				if clear(c, b):
					return Vector2(s + ds, xx)
	return NO

## after a section is built: loose things still touching something are taken out, drifting ones learn where to stop, ducks are cleared
static func sweep(c: WorldGen.Ctx) -> void:
	var q := c.sec
	for i in range(c.dyn.size() - 1, -1, -1):
		var b: WorldGen.Box = c.dyn[i][0]
		if b == null:
			continue
		for o in q.boxes:
			if hit(o, b, .25) and (b.kind == WorldGen.SOFT or not _loose(c, o)):
				q.boxes.erase(b)
				c.dyn.remove_at(i)
				break
	for b in q.boxes:
		if b.vs <= 0.:
			continue
		b.stop = q.s1 - 1.5
		for o in q.boxes:
			if o != b and o.s0 > b.s0 and o.x1 + o.amp > b.x0 - .3 and o.x0 - o.amp < b.x1 + .3:
				if o.vs > 0.:
					b.vs = minf(b.vs, o.vs)
				else:
					b.stop = minf(b.stop, area(o)[0] - .4)
	loot(c)

static func _loose(c: WorldGen.Ctx, o: WorldGen.Box) -> bool:
	for e in c.dyn:
		if e[0] == o:
			return o.kind == WorldGen.SOFT
	return false

## what a duck at (s, x, h above the surface) would be inside of
static func inside(q: WorldGen.Sec, s: float, x: float, h: float) -> WorldGen.Box:
	var o := q.off(s, x)
	for b in q.boxes:
		var a := area(b)
		if b.vs > 0.:
			a[1] = minf(maxf(b.stop, a[1]), a[1] + 14.)
		if s < a[0] - .7 or s > a[1] + .7 or x < a[2] - .75 or x > a[3] + .75:
			continue
		var t := lerpf(b.hf, b.hb, clampf((s - b.s0) / maxf(b.s1 - b.s0, .01), 0., 1.))
		if b.kind == WorldGen.GLASS or o + h - .32 > t or o + h + .45 < b.bot:
			continue
		if b.kind == WorldGen.KICK and o + h - .2 > t:
			continue
		return b
	return null

static func loot(c: WorldGen.Ctx) -> void:
	var q := c.sec
	var out := []
	var px := NAN
	var ps := -99.
	for l in q.loot:
		var s: float = l[0]
		var hw := q.hw(s) - .8
		if s > q.g0 - .5 and s < q.g1 + .5 and l[2] < .45:
			continue
		var x := clampf(l[1], -hw, hw)
		var b := inside(q, s, x, l[2])
		if b and b.kind == WorldGen.KICK:
			l[2] = lerpf(b.hf, b.hb, clampf((s - b.s0) / (b.s1 - b.s0), 0., 1.)) + .4 - q.off(s, x)
			b = inside(q, s, x, l[2])
		if b:
			var ok := false
			for i in range(1, 15):
				for e: float in [1., -1.]:
					var xx := x + i * .3 * e
					if not ok and absf(xx) <= hw and inside(q, s, xx, l[2]) == null:
						ok = true
						x = xx
				if ok:
					break
			if not ok:
				continue
		# a trail never jumps sideways faster than it can be steered
		if s - ps < 5. and s > ps and absf(x - px) > (s - ps) * .55:
			continue
		var twin := false
		for o in out:
			if absf(o[0] - s) < .9 and absf(o[1] - x) < .8 and absf(o[2] - l[2]) < .6:
				twin = true
				break
		if twin:
			continue
		l[1] = x
		px = x
		ps = s
		out.append(l)
	q.loot = out

## live dangers: does a rider at (s, x) still have a way past `blocks` [[s0, s1, x0, x1]] and everything standing there?
static func escape(W: WorldGen, s: float, x: float, m: float, blocks: Array) -> bool:
	const N := 49
	var live := PackedByteArray()
	live.resize(N)
	var iv := []
	for q in W.secs:
		if q.s1 < s or q.s0 > s + m:
			continue
		for b in q.boxes:
			if b.live and tall(b) and b.s1 > s and b.s0 < s + m:
				iv.append(area(b))
	iv.append_array(blocks)
	for i in N:
		live[i] = 1 if absf((i - 24) * .5 - x) < .3 else 0
	var u := s
	while u < s + m:
		u += 1.
		var hw := W.sec_at(u).hw(u) - .5
		var nx := PackedByteArray()
		nx.resize(N)
		var any := false
		for i in N:
			if not (live[i] or (i > 0 and live[i - 1]) or (i < N - 1 and live[i + 1])):
				continue
			var xx := (i - 24) * .5
			if absf(xx) > hw:
				continue
			var free := true
			for a in iv:
				if u > a[0] - .6 and u < a[1] + .6 and xx > a[2] - .6 and xx < a[3] + .6:
					free = false
					break
			if free:
				nx[i] = 1
				any = true
		if not any:
			return false
		live = nx
	return true

## is this strip free of standing obstacles?
static func open(W: WorldGen, s0: float, s1: float, x0: float, x1: float, pad := .3) -> bool:
	for q in W.secs:
		if q.s1 < s0 or q.s0 > s1:
			continue
		if q.g0 < s1 and q.g1 > s0:
			return false
		for b in q.boxes:
			if b.live and b.kind != WorldGen.SOFT and b.s1 > s0 and b.s0 < s1 and b.x1 + b.amp > x0 - pad and b.x0 - b.amp < x1 + pad:
				return false
	return true

# ---- audit (tests only)
static func audit(c: WorldGen.Ctx, lib: Dictionary) -> Array:
	var q := c.sec
	var out := []
	var K := ["solid", "glass", "soft", "ramp", "grit", "rotor", "beam"]
	for i in q.boxes.size():
		for j in range(i + 1, q.boxes.size()):
			var a := q.boxes[i]
			var b := q.boxes[j]
			if hit(a, b, .3) and maxf(area(a)[2], area(b)[2]) < q.hw(a.s0) and minf(area(a)[3], area(b)[3]) > -q.hw(a.s0):
				out.append("overlap %s %s-%s sec+%.0f/%.0f x %.1f..%.1f / %.1f..%.1f" % [q.kind, K[a.kind], K[b.kind], a.s0 - q.s0, b.s0 - q.s0, a.x0, a.x1, b.x0, b.x1])
	for l in q.loot:
		var b := inside(q, l[0], l[1], l[2] + .05)
		if b:
			out.append("duck %s in %s sec+%.0f x %.1f h %.1f" % [q.kind, K[b.kind], l[0] - q.s0, l[1], l[2]])
		if absf(l[1]) > q.hw(l[0]) - .5:
			out.append("duck %s out of reach sec+%.0f x %.1f" % [q.kind, l[0] - q.s0, l[1]])
	for key: String in c.items:
		if key.begins_with("stones") or key.begins_with("block") or not lib.has(key):
			continue
		var A: AABB = (lib[key][0] as Mesh).get_aabb()
		for e in c.items[key]:
			var T: Transform3D = e[0]
			var w := T * A
			var o := w.get_center()
			var s := q.s0 + 0.
			for k in 5:
				var F := c.tr.frame(s, 0., 0.)
				s = clampf(s + (Vector3(o.x, 0, o.z) - Vector3(F.origin.x, 0, F.origin.z)).dot(-F.basis.z), q.s0 - 25., q.s1 + 25.)
			var F := c.tr.frame(s, 0., 0.)
			var x := (o - F.origin).dot(F.basis.x)
			if s < q.s0 or s > q.s1:
				continue
			var r := .5 if key.begins_with("t_") or key.begins_with("fir") or key.begins_with("pine") or key.contains("palm") or key.contains("glow") or key in ["r_quiver", "r_searsia", "r_snag", "r_dead"] else minf(w.size.x, w.size.z) * .35
			var y := c.tr.y(s) - c.tr.oy
			if w.position.y > y + 3.2 or w.end.y < y + .45 or absf(x) - r > q.hw(s) - 1.:
				continue
			var cov := false
			for b in q.boxes:
				if s > b.s0 - r - .5 and s < b.s1 + r + .5 and x > b.x0 - r - .5 and x < b.x1 + r + .5:
					cov = true
			if not cov:
				out.append("scenery %s %s sec+%.0f x %.1f r %.1f hw %.1f" % [q.kind, key, s - q.s0, x, r, q.hw(s)])
	return out
