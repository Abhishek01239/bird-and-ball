class_name QA extends Node
## Test harness (only active with command-line user args): deterministic screenshots without rendering every frame.
var G: Node
var shots: Array = []
var out := ""
var t := 0.0
var i := 0
var warm := 5

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	process_priority = 100
	for s in String(G.qa.shots).split(","):
		shots.append(float(s))
	out = G.qa.get("out", "user://shot")
	_draw3d(false)

func _process(dt: float) -> void:
	t += dt
	if G.qa.has("trace"):
		print(Time.get_ticks_msec(), " t=", t, " i=", i)
	if i >= shots.size():
		return
	if t > shots[i] - warm / 60.0:
		_draw3d(true)
	if t >= shots[i]:
		var n := i
		i += 1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [out, n])
		_draw3d(false)
		if i >= shots.size():
			get_tree().quit()

func _draw3d(on: bool) -> void:
	RenderingServer.render_loop_enabled = on
	RenderingServer.viewport_set_disable_3d(get_viewport().get_viewport_rid(), not on)
	G.U.visible = on
