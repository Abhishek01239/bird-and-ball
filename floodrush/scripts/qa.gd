class_name QA extends Node
## Test harness (only active with command-line user args): deterministic screenshots without rendering every frame.
var G: Node
var shots: Array = []
var out := ""
var t := 0.0
var i := 0
var seen := 0
var warm := 5
var taps: Array = [] ## [button text, seconds it has to be on the screen first]

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	process_priority = 100
	for q in String(G.qa.get("tap", "")).split(",", false):
		taps.append([q.get_slice(":", 0).replace("_", " "), float(q.get_slice(":", 1))])
	if G.qa.has("skip"):
		_draw3d(false)
		return
	for s in String(G.qa.shots).split(","):
		if s != "":
			shots.append(float(s))
	out = G.qa.get("out", "user://shot")
	_draw3d(false)

func _process(dt: float) -> void:
	t += dt
	if not taps.is_empty():
		for b in G.U.find_children("*", "Button", true, false):
			if taps[0][0] in b.text and (b.is_visible_in_tree() or not G.U.visible) and not b.disabled:
				taps[0][1] -= dt
				if taps[0][1] <= 0.:
					taps.pop_front()
					b.pressed.emit()
				break
	if G.qa.has("skip"):
		if i == 0 and t >= float(G.qa.skip) - .2:
			i = 1
			_draw3d(true)
		return
	if G.qa.has("trace"):
		print(Time.get_ticks_msec(), " t=", t, " i=", i)
	if G.qa.has("when"): # shots a set time after each launch of the named attack
		var c: int = G.E.D.used.get(G.qa.when, 0)
		if c > seen:
			seen = c
			shots.append(t + float(G.qa.get("after", "1.0")))
		if i >= int(G.qa.get("count", "2")) or t > 90.:
			get_tree().quit()
	if i >= shots.size():
		return
	if t > shots[i] - warm / 60.0:
		_draw3d(true)
	if t >= shots[i]:
		var n := i
		i += 1
		await RenderingServer.frame_post_draw
		print("RENDER s=%d draws=%d prims=%d vram=%dMB" % [G.P.s, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [out, n])
		_draw3d(false)
		if i >= shots.size() and not G.qa.has("when"):
			get_tree().quit()

func _draw3d(on: bool) -> void:
	RenderingServer.render_loop_enabled = on
	RenderingServer.viewport_set_disable_3d(get_viewport().get_viewport_rid(), not on)
	G.U.visible = on and not G.qa.has("noui")
