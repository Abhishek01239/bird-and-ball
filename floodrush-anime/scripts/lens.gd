class_name Lens extends CanvasLayer
## Draws shaders/lens.gdshader over the 3D picture and under the interface. Reading the picture back is only worth it on the top level.
static var at: Lens
var rush := 0.
var m := ShaderMaterial.new()

func _init() -> void:
	at = self
	layer = 0
	add_to_group("lens")

func _ready() -> void:
	m.shader = load("res://shaders/lens.gdshader")
	var r := ColorRect.new()
	r.material = m
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)

func _process(_dt: float) -> void:
	if visible:
		m.set_shader_parameter("rush", rush)
