class_name Bot
## Test pilot: scores lateral positions against the solids ahead, ducks beams, hops when boxed in.
static func drive(P: PlayerTube, W: WorldGen) -> void:
	var q := W.sec_at(P.s)
	var best := P.x
	var bc := 1e9
	var hw := minf(q.hw(P.s), W.sec_at(P.s + 14.).hw(P.s + 14.)) - .9
	var look := 10. + P.vs * 1.15
	var boxes := []
	for sec in W.secs:
		if sec.s1 < P.s or sec.s0 > P.s + look:
			continue
		for b: WorldGen.Box in sec.boxes:
			if b.live and b.s1 > P.s and b.s0 < P.s + look and b.kind in [WorldGen.SOLID, WorldGen.LOWBAR, WorldGen.ROT, WorldGen.GRIT]:
				boxes.append(b)
	var duck := false
	if P.ride:
		best = 0.
		for l in W.sec_at(P.s + 8.).loot + q.loot:
			if l[4] and l[0] > P.s + 3. and l[0] < bc:
				bc = l[0]
				best = l[1]
		P.tx = best
		P.want_boost = false
		return
	for i in 33:
		var x := lerpf(-hw, hw, i / 32.)
		var c := absf(x - P.x) * .22 + absf(x) * .03
		for b: WorldGen.Box in boxes:
			if x > b.x0 - .85 and x < b.x1 + .85:
				var d := maxf(b.s0 - P.s, 0.)
				if b.kind == WorldGen.LOWBAR:
					c += .5
				elif b.hf < .55:
					c -= .3
				elif b.kind == WorldGen.GRIT:
					c += 2.
				else:
					c += 40. * (1.2 - d / look)
			# crossing in front of something close
			if b.kind == WorldGen.SOLID and b.hf > .5 and b.s0 - P.s < 5. and minf(x, P.x) < b.x1 + .6 and maxf(x, P.x) > b.x0 - .6:
				c += 6.
		for h in W.haz:
			if x > h.x - h.hw - .95 and x < h.x + h.hw + .95 and h.s + h.hl > P.s and h.s - h.hl < P.s + look:
				c += 30.
		for sec in [q, W.sec_at(P.s + 20.)]:
			for l in sec.loot:
				if l[4] and l[0] > P.s and l[0] < P.s + 26. and absf(l[1] - x) < .5:
					c -= .28 if l[3] == 0 else .9
		if c < bc:
			bc = c
			best = x
	for b: WorldGen.Box in boxes:
		if b.kind == WorldGen.LOWBAR and b.s0 - P.s < P.vs * .22 and P.x > b.x0 - .6 and P.x < b.x1 + .6:
			duck = true
	P.tx = best
	if duck:
		P.duck = .3
	if q.g0 < INF and P.s < q.g0 and q.g0 - P.s < 1.6 and not P.air and q.kind != "drop":
		P.jump()
	P.want_boost = P.boost > .6 and boxes.is_empty() or (P.boosting and P.boost > .1)
