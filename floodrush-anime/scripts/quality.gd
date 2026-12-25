extends Node
## Graphics presets plus a governor that keeps the frame rate up. Gameplay is identical at every level.
## "Auto" picks a level from the graphics chip, then follows what the phone really does: too slow lowers the resolution and, if that is not enough, the level;
## steady full speed tries the next level when the next ride is built, and goes straight back if the phone cannot hold it.
const NAMES := ["Low", "Medium", "High", "Ultra"]
const PIX := [.72e6, 1.05e6, 1.9e6, 3.7e6] ## pixels of the 3D picture each level starts with; the interface is always drawn at full size
const FULL := [.77, .92, 1., 1.] ## never more than this share of the screen
var level := 1
var auto := true
var particles := 1.
var scale3d := 1.
var top := 1. ## highest scale worth trying: lowered when going up made the game slow
var floor3d := .5
var start3d := 1. ## what this level began with
var acc := 0.
var frames := 0
var low := 0
var good := 0
var rose := false
var rest := 4. ## seconds to ignore after a start or a change, while things load
const STEADY := 25 ## seconds of full speed before a higher level is tried
const AGAIN := 10 ## rides before a level that was too much is tried once more
var steady := 0
var trial := 0 ## seconds left in which a level just raised has to prove itself
var force := false ## tests: run the governor off the phone too
var world: WorldGen
var sky: SkyLight
var sized := Vector2i.ZERO

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	pick(int(Save.d.quality))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--q="):
			level = clampi(int(a.substr(4)), 0, 3)
			auto = false
	particles = [.4, .75, 1., 1.3][level]

## -1 is automatic; what an earlier run learned about this phone is kept
func pick(q: int) -> void:
	auto = q < 0
	level = clampi(q, 0, 3)
	steady = 0
	trial = 0
	if auto:
		level = detect() if int(Save.d.learned) < 0 else mini(int(Save.d.learned), most())

func _old() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"

func _ram() -> int:
	return OS.get_memory_info().get("physical", 0) / 1048576

## the highest level Auto may ever try here: speed can be measured, running out of memory cannot
func most() -> int:
	if not (OS.has_feature("mobile") or force):
		return 3
	return 1 if _old() else mini(room(_ram()), 1 if OS.has_feature("32") else 3)

static func room(ram: int) -> int:
	return 3 if ram <= 0 or ram >= 7000 else (2 if ram >= 5200 else (1 if ram >= 3300 else 0))

## between two rides: the moment to try more, because the world is built anew anyway
func calm() -> void:
	if world == null or not auto or steady < STEADY or level >= most():
		return
	if int(Save.d.cap) >= 0 and level + 1 >= int(Save.d.cap) and int(Save.d.runs) < int(Save.d.cap_run) + AGAIN:
		return
	level += 1
	apply(world, sky)
	trial = 40
	rest = 4.

func _lower() -> void:
	Save.d.cap = level
	Save.d.cap_run = int(Save.d.runs)
	level -= 1
	Save.d.learned = level
	Save.save()
	trial = 0
	apply(world, sky)
	rest = 2.

func detect() -> int:
	if not OS.has_feature("mobile"):
		return 2
	if _old():
		return 0
	return rate(RenderingServer.get_video_adapter_name(), _ram(), OS.get_processor_count())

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
		r = 3 if (num >= 740 and num < 800) or num >= 830 else 2 if (num >= 730 and num < 800) or num >= 825 else (1 if num >= 642 else 0)
	elif "immortalis" in g:
		r = 3
	elif "mali" in g:
		r = 0 if "mali-t" in g or num < 76 or num == 310 else (2 if num >= 715 else 1)
	elif "xclipse" in g:
		r = 3 if num >= 940 else (2 if num >= 920 else 1)
	elif "powervr" in g or "img" in g:
		r = 0
	elif cores < 6:
		r = 0
	return mini(r, room(ram))

func _start(win: Vector2i) -> void:
	sized = win
	var s := minf(FULL[level], sqrt(PIX[level] / maxf(float(win.x) * win.y, 1.))) if OS.has_feature("mobile") or force else [.77, .92, 1., 1.][level] as float
	start3d = s
	top = minf(FULL[level], s * 1.25)
	floor3d = maxf(.36, s * .72)
	_scale(s)

func apply(W: WorldGen, A: SkyLight) -> void:
	world = W
	sky = A
	var v := get_viewport()
	steady = 0
	particles = [.4, .75, 1., 1.3][level]
	_start(get_window().size)
	v.msaa_3d = Viewport.MSAA_2X if level < 2 else Viewport.MSAA_4X
	v.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][level]
	v.texture_mipmap_bias = [-.2, -.35, -.5, -.5][level]
	W.lod = mini(level, 2)
	W.rich = level > 2
	W.ahead = [170., 220., 300., 300.][level]
	Mats.warm(level)
	# without Vulkan, light with a shadow is drawn in a second pass and added as screen colours, which comes out far too bright and costs every draw call again
	var old := _old()
	A.sun.shadow_enabled = level > 0 and not old
	A.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if level < 2 else (DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level < 3 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
	A.sun.directional_shadow_max_distance = [30., 36., 90., 150.][level]
	RenderingServer.directional_shadow_atlas_set_size([512, 2048, 4096, 4096][level], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][level])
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
	trial = maxi(trial - 1, 0)
	# full speed at the full picture of this level: there may be room for more
	if f <= 57. or scale3d < start3d - .005:
		steady = 0
	else:
		steady += 1
		if trial == 0 and auto and level > int(Save.d.learned) and steady >= 10:
			Save.d.learned = level # held: the next start begins here
			Save.save()
	# far too slow counts at once, a little slow has to last
	if low >= (1 if f < 44. else 2):
		low = 0
		if rose:
			top = maxf(floor3d, scale3d - .04)
			rose = false
		if auto and trial > 0 and level > 0:
			_lower()
		elif scale3d > floor3d + .005:
			_scale(maxf(floor3d, scale3d * clampf(sqrt(f / 60.), .78, .95)))
		elif auto and level > 0:
			_lower()
	elif good >= 10 and scale3d < top - .005:
		_scale(minf(top, scale3d + .04))
		rose = true
		good = 0
	elif good >= 5:
		rose = false
