extends Node
## Buses, pooled one-shots, water that follows speed and depth, tunnel echo, zone ambience and two-layer adaptive music.
const AMB := ["amb_city", "amb_drain", "amb_hills", "amb_mill", "amb_snow", "amb_wind", "amb_ocean", "amb_alien", "amb_ember", "amb_pass", "amb_rail", "amb_dune"]
const THREAT := ["avalanche", "rails", "sandstorm", "lava"]
var pool: Array[AudioStreamPlayer] = []
var bank := {}
var loops := {}
var vol := {} ## loop -> smoothed linear gain
var i := 0
var last := {}
var pool3: Array[AudioStreamPlayer3D] = []
var j := 0
var wild: Wild
var boss := 0. ## an encounter is running
var heat := 0.
var deaf := DisplayServer.get_name() == "headless" ## tests run many times faster than life, which the engine's mixer thread does not survive for long
var rev := AudioEffectReverb.new()
var lpf := AudioEffectLowPassFilter.new()

func snd(n: String, loop := false) -> AudioStream:
	var k := n + ("*" if loop else "")
	if not bank.has(k):
		var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % n)
		if loop:
			s = s.duplicate()
			s.loop = true
		bank[k] = s
	return bank[k]

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for n in ["Music", "SFX"]:
		AudioServer.add_bus()
		var b := AudioServer.bus_count - 1
		AudioServer.set_bus_name(b, n)
		AudioServer.set_bus_send(b, "Master")
	rev.room_size = .82
	rev.damping = .35
	rev.predelay_msec = 45.
	rev.wet = 0.
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), rev)
	lpf.cutoff_hz = 20000.
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), lpf)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for q in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		pool.append(p)
	for q in 8:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 26.
		p.max_distance = 340.
		p.max_db = 5.
		p.attenuation_filter_cutoff_hz = 9000.
		add_child(p)
		pool3.append(p)
	for n in ["w_calm", "w_rush", "hiss", "wind", "fall"] + THREAT + AMB + ["music_calm", "music_hot"]:
		var p := AudioStreamPlayer.new()
		p.bus = "Music" if n.begins_with("music") else "SFX"
		p.stream = snd(n, true)
		p.volume_db = -80.
		add_child(p)
		loops[n] = p
		vol[n] = 0.
	for n in loops:
		if not deaf:
			loops[n].play()
	volumes()

func volumes() -> void:
	for q in [["Music", Save.d.music], ["SFX", Save.d.sfx]]:
		var b := AudioServer.get_bus_index(q[0])
		AudioServer.set_bus_volume_db(b, linear_to_db(maxf(.0001, q[1])))
		AudioServer.set_bus_mute(b, q[1] < .01)

func play(n: String, db := 0., pitch := 1.) -> void:
	if deaf:
		return
	var now := Time.get_ticks_msec()
	if now - last.get(n, -99) < 35:
		return
	last[n] = now
	i = (i + 1) % pool.size()
	var p := pool[i]
	p.stream = snd(n)
	p.volume_db = db
	p.pitch_scale = maxf(.05, pitch)
	p.play()

func play3d(n: String, at: Vector3, db := 0., pitch := 1.) -> void:
	if deaf:
		return
	j = (j + 1) % pool3.size()
	var p := pool3[j]
	p.stream = snd(n)
	p.volume_db = db
	p.pitch_scale = maxf(.05, pitch)
	p.global_position = at
	p.play()

func _to(n: String, g: float, dt: float, rate := 6.) -> void:
	vol[n] = lerpf(vol[n], g, 1. - exp(-dt * rate))
	if deaf:
		return
	# only touch the mixer when the change can be heard: every write hands the audio thread a new set of bus volumes
	var db := linear_to_db(maxf(.0001, vol[n]))
	if absf(db - loops[n].volume_db) > (.15 if db > -60. else 12.):
		loops[n].volume_db = db

## pause and game over: water dies away, music goes under
func quiet() -> void:
	for n in ["w_rush", "hiss", "wind"] + THREAT:
		vol[n] = 0.
		loops[n].volume_db = -80.
	lpf.cutoff_hz = 900.

func flow(P: PlayerTube, q: WorldGen.Sec, st: int, dt: float) -> void:
	var run := st == 1
	var sp := clampf((P.vs - 6.) / 22., 0., 1.)
	var wet := 0. if P.air or (P.ride and not P.ride_wet) else 1.
	var deep := clampf(q.depth / .5, 0., 1.)
	_to("w_calm", (.30 - .14 * sp) * (.4 + .6 * wet), dt)
	_to("w_rush", (.06 + .42 * sp * sp) * wet * (.45 + .55 * deep) if run else 0., dt)
	loops.w_rush.pitch_scale = .82 + sp * .4
	_to("hiss", (.05 + .30 * sp) * wet * (1. - deep) if run else 0., dt, 12.)
	loops.hiss.pitch_scale = .8 + sp * .5
	_to("wind", clampf(P.air_t * .8, 0., .6) if P.air and run else (.10 * sp if run else 0.), dt, 5.)
	# nearest falling water: marked jets, and the lip of any drop ahead
	var near := 99.
	for sec in P.W.secs:
		if sec.s0 > P.s + 60. or sec.s1 < P.s - 30.:
			continue
		for f in sec.falls:
			near = minf(near, absf(f - P.s))
		if sec.g1 > 0. and sec.g1 < INF:
			near = minf(near, absf(sec.g1 - P.s))
	_to("fall", .55 * pow(clampf(1. - near / 46., 0., 1.), 2.), dt, 7.)
	for z in AMB.size():
		_to(AMB[z], .30 if z == (1 if q.dark > .5 and q.kind != "hall" else q.zone) else 0., dt, 1.5)
	var D: Disaster = wild.D if wild else null
	var ev: String = wild.ev if run and wild else ""
	var lv := D.level if D else 0.
	_to("avalanche", .22 + .55 * lv if ev == "avalanche" else 0., dt, 2.)
	loops.avalanche.pitch_scale = .85 + .25 * lv
	_to("rails", .60 * lv if ev == "train" else 0., dt, 4.)
	_to("sandstorm", .20 + .45 * maxf(lv, absf(P.wind) / 60.) if ev == "sandstorm" else 0., dt, 2.)
	_to("lava", .34 if q.zone == 8 and run else 0., dt, 1.5)
	rev.wet = lerpf(rev.wet, q.dark * .34, 1. - exp(-dt * 4.))
	heat = lerpf(heat, clampf(sp * .9 + (.35 if P.boosting else 0.) + boss * .6, 0., 1.) if run else 0., 1. - exp(-dt * .7))
	_to("music_calm", .46 if st == 0 else (.40 if run else .30), dt, 2.)
	_to("music_hot", heat * .46, dt, 3.)
	var slow: float = wild.G.B.rate if wild else 1.
	lpf.cutoff_hz = lerpf(lpf.cutoff_hz, (18000. if slow > .9 else 1600.) if st < 2 else 1100., 1. - exp(-dt * 3.))
