class_name Bot
## Test pilot: plans the cheapest line through a grid of the next metres, then steers, hops and slides along it.
const N := 37
const DX := .5
const DS := 2.

static func drive(P: PlayerTube, W: WorldGen) -> void:
	var q := W.sec_at(P.s)
	if P.ride:
		var near := 1e9
		var to := 0.
		for l in W.sec_at(P.s + 8.).loot + q.loot:
			if l[4] and l[0] > P.s + 3. and l[0] < near:
				near = l[0]
				to = l[1]
		P.tx = to
		P.want_boost = false
		return
	var look := 14. + P.vs * 1.3
	var M := int(look / DS)
	var C := PackedFloat32Array()
	C.resize(M * N)
	for j in M:
		var hw := W.sec_at(P.s + j * DS).hw(P.s + j * DS) - .85
		for i in N:
			var x := (i - N / 2) * DX
			C[j * N + i] = absf(x) * .012 + (60. if absf(x) > hw else 0.)
	var hops := []
	var tall := false
	for sec in W.secs:
		if sec.s1 < P.s or sec.s0 > P.s + look:
			continue
		for b: WorldGen.Box in sec.boxes:
			if not b.live or b.s1 < P.s or b.s0 > P.s + look or not b.kind in [WorldGen.SOLID, WorldGen.LOWBAR, WorldGen.ROT, WorldGen.GRIT]:
				continue
			var c := 45.
			if b.kind == WorldGen.LOWBAR:
				c = .5
			elif b.kind == WorldGen.GRIT:
				c = 1.5
			elif b.hf < .4:
				c = .1
			elif b.hf < .96:
				c = 5.
				hops.append([b.s0, b.x0, b.x1])
			tall = tall or c > 1.
			var m := .95 if c > 4. else .5
			_mark(C, M, P.s, b.s0 - .9, b.s1 + .5, b.x0 - m, b.x1 + m, c)
			if c > 40.: # keep a little extra air around it
				_mark(C, M, P.s, b.s0 - .9, b.s1 + .5, b.x0 - 1.5, b.x1 + 1.5, 1.2)
		for l in sec.loot:
			if l[4] and l[0] > P.s and l[0] < P.s + 34.:
				_mark(C, M, P.s, l[0] - 1., l[0] + .9, l[1] - .4, l[1] + .4, -.5 if l[3] == 0 else -2.)
	for h in W.haz:
		if h.has("hop"):
			if h.has("px"):
				_mark(C, M, P.s, h.s - 1.6, h.s + 1.2, h.px - 1.9, h.px + 1.9, 6.)
			continue
		var lane: bool = h.has("lane")
		_mark(C, M, P.s, P.s - 2. if lane else h.s - h.hl - 1.2, P.s + look if lane else h.s + h.hl + .8, h.x - h.hw - 1.1, h.x + h.hw + 1.1, 35. if not lane or absf(h.s - P.s) < h.hl + 90. else 0.)
	var V := PackedFloat32Array()
	V.resize(M * N)
	for i in N:
		V[(M - 1) * N + i] = C[(M - 1) * N + i]
	for j in range(M - 2, -1, -1):
		var o := (j + 1) * N
		for i in N:
			var v := V[o + i]
			if i > 0:
				v = minf(v, V[o + i - 1] + .12)
			if i < N - 1:
				v = minf(v, V[o + i + 1] + .12)
			V[j * N + i] = C[j * N + i] + v
	var at := clampi(roundi(P.x / DX) + N / 2, 0, N - 1)
	var here := at
	var aim := at
	for j in range(1, mini(5, M)):
		var b := at
		for d in [-1, 1]:
			var i: int = at + d
			if i >= 0 and i < N and V[j * N + i] + .12 < V[j * N + b] + (0. if b == at else .12):
				b = i
		at = b
		if j == 4:
			aim = at
	P.tx = P.x if aim == here else P.x + ((aim - N / 2) * DX - P.x) * 1.9
	P.tx -= P.wind / 34.
	for h in W.haz: # do not turn in while still beside a danger
		if not h.has("hop") and not h.has("lane") and P.s > h.s - h.hl - 2. and P.s < h.s + h.hl + 1.:
			var e: float = h.hw + .7
			if P.x > h.x + e - .3:
				P.tx = maxf(P.tx, h.x + e)
			elif P.x < h.x - e + .3:
				P.tx = minf(P.tx, h.x - e)
	for h in W.haz:
		if h.has("hop") and absf(h.x - P.x) < h.hw + 1.3 and h.s > P.s and h.s - h.hl - P.s < (P.vs + 7.) * .30 and not P.air:
			P.jump()
	for h in hops:
		if h[0] > P.s and h[0] - P.s < P.vs * .24 + .6 and P.x > h[1] - .8 and P.x < h[2] + .8 and not P.air:
			P.jump()
	for sec in [q, W.sec_at(P.s + 12.)]:
		for b: WorldGen.Box in sec.boxes:
			if b.live and b.kind == WorldGen.LOWBAR and b.s1 > P.s and b.s0 - P.s < P.vs * .24 and P.x > b.x0 - .7 and P.x < b.x1 + .7:
				if P.duck < .15:
					P.dive()
	if q.g0 < INF and P.s < q.g0 and q.g0 - P.s < 1.6 and not P.air and q.kind != "drop":
		P.jump()
	P.want_boost = P.boost > .6 and not tall and W.haz.is_empty() or (P.boosting and P.boost > .1)

static func _mark(C: PackedFloat32Array, M: int, s: float, s0: float, s1: float, x0: float, x1: float, c: float) -> void:
	for j in range(maxi(0, floori((s0 - s) / DS)), mini(M - 1, ceili((s1 - s) / DS)) + 1):
		for i in range(maxi(0, ceili(x0 / DX) + N / 2), mini(N - 1, floori(x1 / DX) + N / 2) + 1):
			C[j * N + i] += c
