extends Node
## Graphics presets plus a governor that keeps the frame rate up. Gameplay is identical at every level.
## "Auto" picks a level from the graphics chip, then lowers resolution and, if that is not enough, the level.
const NAMES := ["LOW", "MEDIUM", "HIGH"]
const PIX := [.72e6, 1.05e6, 1.9e6] ## pixels of the 3D picture each level starts with; the interface is always drawn at full size
const FULL := [.77, .92, 1.] ## never more than this share of the screen
var level := 1
var auto := true
var particles := 1.
var scale3d := 1.
var top := 1. ## highest scale worth trying: lowered when going up made the game slow
var floor3d := .5
var acc := 0.
var frames := 0
var low := 0
var good := 0
var rose := false
var rest := 4. ## seconds to ignore after a start or a change, while things load
var force := false ## tests: run the governor off the phone too
var world: WorldGen
var sky: SkyLight
var sized := Vector2i.ZERO

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	pick(int(Save.d.quality))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--q="):
			level = clampi(int(a.substr(4)), 0, 2)
			auto = false
	particles = [.4, .75, 1.][level]

## -1 is automatic; what an earlier run learned about this phone is kept
func pick(q: int) -> void:
	auto = q < 0
	level = clampi(q, 0, 2)
	if auto:
		level = detect()
		if int(Save.d.learned) >= 0:
			level = mini(level, int(Save.d.learned))

func detect() -> int:
	if not OS.has_feature("mobile"):
		return 2
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return 0
	return rate(RenderingServer.get_video_adapter_name(), OS.get_memory_info().get("physical", 0) / 1048576, OS.get_processor_count())

## how much a graphics chip can take. Memory says little: many phones with 8 GB have a small one.
static func rate(gpu: String, ram: int, cores: int) -> int:
	var g := gpu.to_lower()
	var num := 0
	for part in g.replace("-", " ").split(" "):
		var d := part.lstrip("gt")
		if d.left(1).is_valid_int():
			num = d.to_int()
			break
	var r := 1
	if "adreno" in g:
		r = 2 if (num >= 730 and num < 800) or num >= 825 else (1 if num >= 642 else 0)
	elif "immortalis" in g:
		r = 2
	elif "mali" in g:
		r = 0 if "mali-t" in g or num < 76 or num == 310 else (2 if num >= 715 else 1)
	elif "xclipse" in g:
		r = 2 if num >= 930 else 1
	elif "powervr" in g or "img" in g:
		r = 0
	elif cores < 6:
		r = 0
	return mini(r, 0 if ram > 0 and ram < 3300 else (1 if ram > 0 and ram < 5200 else 2))

func _start(win: Vector2i) -> void:
	sized = win
	var s := minf(FULL[level], sqrt(PIX[level] / maxf(float(win.x) * win.y, 1.))) if OS.has_feature("mobile") or force else [.77, .92, 1.][level] as float
	top = minf(FULL[level], s * 1.25)
	floor3d = maxf(.36, s * .72)
	_scale(s)

func apply(W: WorldGen, A: SkyLight) -> void:
	world = W
	sky = A
	var v := get_viewport()
	particles = [.4, .75, 1.][level]
	_start(get_window().size)
	v.msaa_3d = Viewport.MSAA_2X if level < 2 else Viewport.MSAA_4X
	v.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X][level]
	v.texture_mipmap_bias = [-.2, -.35, -.5][level]
	W.lod = level
	W.ahead = [170., 220., 300.][level]
	Mats.warm(level)
	# without Vulkan, light with a shadow is drawn in a second pass and added as screen colours, which comes out far too bright and costs every draw call again
	var old := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	A.sun.shadow_enabled = level > 0 and not old
	A.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if level < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	A.sun.directional_shadow_max_distance = [30., 36., 90.][level]
	RenderingServer.directional_shadow_atlas_set_size([512, 2048, 4096][level], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW][level])
	A.env.glow_enabled = level > 0 and not old
	W.get_tree().call_group("lens", "set_visible", level > 1)
	fps()
	if not v.size_changed.is_connected(_resized):
		v.size_changed.connect(_resized)

## a phone was unfolded, or its window changed size: a different number of pixels to fill
func _resized() -> void:
	var win := get_window().size
	if is_instance_valid(world) and OS.has_feature("mobile") and win != sized:
		_start(win)
		rest = 2.

func _scale(s: float) -> void:
	scale3d = s
	get_viewport().scaling_3d_scale = s

## 60 by default; phones with a faster panel can follow it
func fps() -> void:
	Engine.max_fps = 0 if Save.d.fast else 60

func _process(_dt: float) -> void:
	if not (OS.has_feature("mobile") or force) or world == null or get_tree().paused:
		return
	var dt := _dt / maxf(Engine.time_scale, .01)
	if rest > 0.:
		rest -= minf(dt, .1)
		return
	acc += dt
	frames += 1
	if acc >= 1.:
		judge(frames / acc)
		acc = 0.
		frames = 0

## once a second: `f` frames were drawn
func judge(f: float) -> void:
	if f < 54.:
		low += 1
		good = 0
	else:
		low = 0
		good = good + 1 if f > 57. else 0
	# far too slow counts at once, a little slow has to last
	if low >= (1 if f < 44. else 2):
		low = 0
		if rose:
			top = maxf(floor3d, scale3d - .04)
			rose = false
		if scale3d > floor3d + .005:
			_scale(maxf(floor3d, scale3d * clampf(sqrt(f / 60.), .78, .95)))
		elif auto and level > 0:
			level -= 1
			Save.d.learned = level
			Save.save()
			apply(world, sky)
			rest = 2.
	elif good >= 10 and scale3d < top - .005:
		_scale(minf(top, scale3d + .04))
		rose = true
		good = 0
	elif good >= 5:
		rose = false
