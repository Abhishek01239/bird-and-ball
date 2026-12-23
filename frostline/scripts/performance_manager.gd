extends Node
## Graphics presets plus an adaptive resolution governor. Gameplay is identical at every level.
const NAMES := ["LOW", "MEDIUM", "HIGH"]
var level := 1
var particles := 1.
var scale3d := 1.
var acc := 0.
var frames := 0
var low := 0
var good := 0
var adaptive := true

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	level = detect() if int(Save.d.quality) < 0 else int(Save.d.quality)
	particles = [.4, .75, 1.][level]

func detect() -> int:
	if not OS.has_feature("mobile"):
		return 2
	var ram: int = OS.get_memory_info().get("physical", 0) / 1048576
	return 0 if ram < 3500 or OS.get_processor_count() < 6 else (1 if ram < 7500 else 2)

func set_level(l: int, W: World, A: Atmosphere) -> void:
	level = l
	Save.d.quality = l
	apply(W, A)

func apply(W: World, A: Atmosphere) -> void:
	var v := get_viewport()
	particles = [.4, .75, 1.][level]
	scale3d = [.62, .80, 1.][level]
	v.scaling_3d_scale = scale3d
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	W.density = [.45, .75, 1.][level]
	W.ahead = [5, 6, 7][level]
	W.prop_shadows = level > 0
	A.sun.shadow_enabled = level > 0
	A.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if level < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	A.sun.directional_shadow_max_distance = [30., 48., 75.][level]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 3072][level], true)
	A.env.glow_enabled = level > 0
	for k in A.fxs:
		(A.fxs[k] as GPUParticles3D).amount = int([.35, .7, 1.][level] * {snow = 420, leaves = 110, sand = 300, spores = 150, embers = 180}[k])
	Engine.max_fps = 60 if level > 0 or not OS.has_feature("mobile") else 45

func _process(dt: float) -> void:
	if not adaptive or not OS.has_feature("mobile") or get_tree().paused:
		return
	acc += dt
	frames += 1
	if acc >= 2.:
		var f := frames / acc
		acc = 0.
		frames = 0
		if f < 40.:
			low += 1
			good = 0
		elif f > 56.:
			good += 1
			low = 0
		if low >= 2 and scale3d > .5:
			scale3d = maxf(.5, scale3d - .1)
			get_viewport().scaling_3d_scale = scale3d
			low = 0
		elif low >= 3 and scale3d <= .5:
			Engine.max_fps = 30
			low = 0
		elif good >= 6 and scale3d < [.62, .8, 1.][level]:
			scale3d += .05
			get_viewport().scaling_3d_scale = scale3d
			good = 0
