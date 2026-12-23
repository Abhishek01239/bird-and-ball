extends Node
## Buses, pooled one-shots, positional creature audio, ambience cross-fade and two-layer adaptive music.
var pool: Array[AudioStreamPlayer] = []
var pool3: Array[AudioStreamPlayer3D] = []
var bank := {}
var amb := {}
var music := []
var hum: AudioStreamPlayer
var gr: AudioStreamPlayer
var i := 0
var j := 0
var heat := 0.
var last := {}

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
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for q in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		pool.append(p)
	for q in 8:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 22.
		p.max_db = 6.
		p.max_distance = 400.
		p.attenuation_filter_cutoff_hz = 9000.
		add_child(p)
		pool3.append(p)
	for n in ["music_calm", "music_hot"]:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.stream = snd(n, true)
		p.volume_db = -60.
		add_child(p)
		music.append(p)
	hum = _loop("hover")
	gr = _loop("grind")
	for p in music:
		p.play()
	volumes()

func _loop(n: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = snd(n, true)
	p.volume_db = -60.
	add_child(p)
	p.play()
	return p

func volumes() -> void:
	for q in [["Music", Save.d.music], ["SFX", Save.d.sfx]]:
		var b := AudioServer.get_bus_index(q[0])
		AudioServer.set_bus_volume_db(b, linear_to_db(maxf(.0001, q[1])))
		AudioServer.set_bus_mute(b, q[1] < .01)

func play(n: String, db := 0., pitch := 1.) -> void:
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
	j = (j + 1) % pool3.size()
	var p := pool3[j]
	p.stream = snd(n)
	p.volume_db = db
	p.pitch_scale = maxf(.05, pitch)
	p.global_position = at
	p.play()

func hover(sp: float, boost: bool, grind: bool, lat: float) -> void:
	hum.volume_db = lerpf(hum.volume_db, -19. + (6. if boost else 0.), .15)
	hum.pitch_scale = clampf(.7 + sp * .016 + lat * .01 + (.3 if boost else 0.), .4, 2.5)
	gr.volume_db = lerpf(gr.volume_db, -12. if grind else -60., .3)

func quiet() -> void:
	hum.volume_db = -60.
	gr.volume_db = -60.

func ambience(a: String, b: String, k: float, storm: float) -> void:
	var w := {}
	w[a] = 1. - k if a != b else 1.
	if a != b:
		w[b] = k
	if storm > .02:
		w["amb_storm"] = storm * 1.4
	for n in w:
		if not amb.has(n):
			amb[n] = _loop(n)
	for n in amb:
		var t: float = w.get(n, 0.)
		amb[n].volume_db = lerpf(amb[n].volume_db, linear_to_db(maxf(.001, t * .42)), .06)

func mood(h: float, menu: bool) -> void:
	heat = lerpf(heat, h, .02)
	music[0].volume_db = linear_to_db(maxf(.001, (.55 if menu else .5) * (1. - heat * .55)))
	music[1].volume_db = linear_to_db(maxf(.001, heat * .62))

func suspend(on: bool) -> void:
	AudioServer.set_bus_mute(0, on)
