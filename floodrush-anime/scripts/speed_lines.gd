class_name SpeedLines extends CanvasLayer
## Speed lines and impact star over the 3D picture, under the interface. Draws nothing at all while there is nothing to show.
var amt := 0.
var flash := 0.
var at := Vector2(.5, .55)
var m := ShaderMaterial.new()
var r := ColorRect.new()

func _ready() -> void:
	layer = 0
	m.shader = load("res://shaders/speed.gdshader")
	r.material = m
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)

func show_at(rush: float, dt: float) -> void:
	amt = lerpf(amt, rush, 1. - exp(-dt * 7.))
	flash = move_toward(flash, 0., dt * 5.)
	r.visible = amt > .03 or flash > .01
	if r.visible:
		m.set_shader_parameter("amt", amt)
		m.set_shader_parameter("flash", flash)
		m.set_shader_parameter("at", at)
