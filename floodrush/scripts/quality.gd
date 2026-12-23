extends Node
## Graphics presets plus an adaptive resolution governor. Gameplay is identical at every level.
const NAMES := ["LOW", "MEDIUM", "HIGH"]
const SC := [.77, .92, 1.]
const FLOOR := [.6, .66, .7]
var level := 1
var particles := 1.
var scale3d := 1.
var acc := 0.
var frames := 0
var low := 0
var good := 0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	level = detect() if int(Save.d.quality) < 0 else clampi(int(Save.d.quality), 0, 2)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--q="):
			level = int(a.substr(4))
	particles = [.4, .75, 1.][level]

func detect() -> int:
	if not OS.has_feature("mobile"):
		return 2
	var ram: int = OS.get_memory_info().get("physical", 0) / 1048576
	return 0 if ram < 3300 or OS.get_processor_count() < 6 else (1 if ram < 7000 else 2)

func apply(W: WorldGen, A: SkyLight) -> void:
	var v := get_viewport()
	particles = [.4, .75, 1.][level]
	scale3d = SC[level]
	v.scaling_3d_scale = scale3d
	v.msaa_3d = [Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	v.texture_mipmap_bias = [-.2, -.35, -.5][level]
	W.lod = level
	W.ahead = [190., 240., 300.][level]
	Mats.warm(level)
	A.sun.shadow_enabled = level > 0
	A.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if level < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	A.sun.directional_shadow_max_distance = [36., 64., 110.][level]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][level], true)
	A.env.glow_enabled = level > 0
	fps()

## 60 by default; phones with a faster panel can follow it
func fps() -> void:
	Engine.max_fps = 0 if Save.d.fast else 60

func _process(dt: float) -> void:
	if not OS.has_feature("mobile") or get_tree().paused:
		return
	acc += dt
	frames += 1
	if acc < 2.:
		return
	var f := frames / acc
	acc = 0.
	frames = 0
	if f < 50.:
		low += 1
		good = 0
	elif f > 56.:
		good += 1
		low = 0
	if low >= 2 and scale3d > FLOOR[level]:
		scale3d = maxf(FLOOR[level], scale3d - .06)
		get_viewport().scaling_3d_scale = scale3d
		low = 0
	elif good >= 6 and scale3d < SC[level]:
		scale3d += .05
		get_viewport().scaling_3d_scale = scale3d
		good = 0
