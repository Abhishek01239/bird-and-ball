class_name GameUI extends CanvasLayer
## All screens. Built in code against a 1080-wide canvas; expands to any tall aspect ratio and respects display cutouts.
var G: Node
var root := Control.new()
var safe := MarginContainer.new()
var hud: Control
var panel: Control
var menu: Control
var L := {}
var theme_ := Theme.new()
var fb: Font
var fs: Font
var ban: Control
var ban_t := 0.
var toasts: Array = []
var toast_t := 0.
var pop_t := 0.
var prompt_t := ""
var flash_r := ColorRect.new()
var vig := ColorRect.new()
var cd := 0.
var cd_cb: Callable
var cd_n := 0
var accent := Color(.45, .85, 1)
var tab := 0
var tut := -1
var tut_t := 0.
const INK := Color(.035, .06, .11, .82)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	fb = load("res://assets/fonts/chakra-petch-latin-700-normal.woff2")
	fs = load("res://assets/fonts/chakra-petch-latin-600-normal.woff2")
	theme_.default_font = fs
	theme_.default_font_size = 36
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = theme_
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	for r in [vig, flash_r]:
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(r)
	flash_r.color = Color(1, 0, 0, 0)
	var vm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform vec4 tint : source_color = vec4(0.0,0.02,0.06,1.0); uniform float speed = 0.0; uniform float danger = 0.0; float h(float n){return fract(sin(n)*43758.5);} void fragment(){ vec2 p = UV-0.5; float v = smoothstep(0.35,0.95,length(p*vec2(1.0,0.9))); float a = atan(p.y+0.04,p.x); float k = floor(a*28.0); float st = step(0.80,h(k+floor(TIME*14.0)))*smoothstep(0.34,0.62,length(p))*speed; vec3 c = mix(tint.rgb, vec3(1.0,0.1,0.05), danger); COLOR = vec4(mix(c,vec3(1.0),st*0.5), v*(0.45+0.3*danger)+st*0.09); }"
	vm.shader = sh
	vig.material = vm
	safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(safe)
	get_viewport().size_changed.connect(_safe)
	_safe()
	_build_hud()
	hud.visible = false

func _safe() -> void:
	var win := Vector2(DisplayServer.window_get_size())
	var vis := get_viewport().get_visible_rect().size
	var k := vis.x / maxf(1., win.x)
	var r := DisplayServer.get_display_safe_area()
	var top := 0.
	var bot := 0.
	var lf := 0.
	var rt := 0.
	if OS.has_feature("mobile"):
		top = r.position.y * k
		bot = maxf(0., (win.y - r.end.y) * k)
		lf = r.position.x * k
		rt = maxf(0., (win.x - r.end.x) * k)
	for m in [["top", top + 36], ["bottom", bot + 40], ["left", lf + 40], ["right", rt + 40]]:
		safe.add_theme_constant_override("margin_" + m[0], int(m[1]))

# ---- widgets
func sb(c: Color, rad := 22, border := Color.TRANSPARENT, pad := 26) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(rad)
	s.corner_radius_top_left = 4
	s.corner_radius_bottom_right = 4
	s.set_content_margin_all(pad)
	if border.a > 0.:
		s.border_color = border
		s.set_border_width_all(3)
	return s

func label(t: String, size := 36, c := Color.WHITE, bold := false, al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = al
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bold:
		l.add_theme_font_override("font", fb)
	return l

func shadow(l: Label) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, .02, .06, .65))
	l.add_theme_constant_override("shadow_offset_y", 4)
	l.add_theme_constant_override("shadow_outline_size", 10)
	return l

func btn(t: String, cb: Callable, primary := false, h := 124) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, h)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", fb)
	b.add_theme_font_size_override("font_size", 58 if primary else 40)
	var c := accent if primary else INK
	var tc := Color(.02, .06, .12) if primary else Color.WHITE
	for st in [["normal", c], ["hover", c.lightened(.06)], ["pressed", c.darkened(.22)], ["disabled", Color(.08, .1, .14, .7)]]:
		b.add_theme_stylebox_override(st[0], sb(st[1], 30, Color.TRANSPARENT if primary else Color(1, 1, 1, .16)))
	for q in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(q, tc)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, .4))
	b.pressed.connect(func(): Sfx.play("click", -4); cb.call())
	return b

func col(sep := 18) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

func row(sep := 18) -> HBoxContainer:
	var v := HBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

func gap() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func wide(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

func num(v: float) -> String:
	var s := str(int(v))
	var o := ""
	for i in s.length():
		o += s[i]
		if (s.length() - i - 1) % 3 == 0 and i < s.length() - 1:
			o += ","
	return o

func clock(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]

# ---- menu
func _clear() -> void:
	if menu:
		menu.queue_free()
		menu = null
	close_panel()

func show_menu() -> void:
	_clear()
	hud.visible = false
	ban_t = 0.
	var v := col(20)
	menu = v
	safe.add_child(v)
	accent = Color(.45, .85, 1)
	var top := row()
	top.add_child(_chip("SHARDS", num(Save.d.shards), Color(.45, .95, 1)))
	top.add_child(gap())
	top.add_child(_chip("BEST DISTANCE", num(Save.d.best) + " m", Color(1, .85, .45)))
	v.add_child(top)
	v.add_child(_sp(30))
	v.add_child(shadow(label("FROSTLINE", 146, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)))
	var s := shadow(label("W I L D   D I M E N S I O N", 48, accent, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(s)
	v.add_child(gap())
	v.add_child(btn("START RUN", func(): G.start_run(), true, 176))
	var r := row(20)
	r.add_child(wide(btn("GARAGE", func(): open("garage"))))
	r.add_child(wide(btn("CREATURES", func(): open("creatures"))))
	v.add_child(r)
	var r2 := row(20)
	r2.add_child(wide(btn("RECORDS", func(): open("records"))))
	r2.add_child(wide(btn("SETTINGS", func(): open("settings"))))
	v.add_child(r2)

func _sp(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _chip(a: String, b: String, c: Color) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(INK, 22, Color.TRANSPARENT, 18))
	var v := col(0)
	v.add_child(label(a, 24, Color(1, 1, 1, .62)))
	v.add_child(label(b, 42, c, true))
	p.add_child(v)
	return p

# ---- HUD
func _build_hud() -> void:
	var v := col(8)
	hud = v
	safe.add_child(v)
	var top := row(24)
	v.add_child(top)
	var lc := col(-6)
	L.dist = shadow(label("0", 104, Color.WHITE, true))
	lc.add_child(L.dist)
	L.best = shadow(label("METRES", 28, Color(1, 1, 1, .75)))
	lc.add_child(L.best)
	top.add_child(lc)
	top.add_child(gap())
	var rc := col(10)
	var pb := btn("II", func(): G.pause_game(), false, 104)
	pb.custom_minimum_size = Vector2(104, 104)
	pb.size_flags_horizontal = Control.SIZE_SHRINK_END
	rc.add_child(pb)
	L.shards = shadow(label("0", 46, Color(.5, .96, 1), true, HORIZONTAL_ALIGNMENT_RIGHT))
	rc.add_child(L.shards)
	L.shield = Shield.new()
	rc.add_child(L.shield)
	top.add_child(rc)
	v.add_child(_sp(40))
	ban = col(2)
	L.b1 = shadow(label("", 74, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
	L.b1.autowrap_mode = TextServer.AUTOWRAP_WORD
	L.b2 = shadow(label("", 38, Color.WHITE, false, HORIZONTAL_ALIGNMENT_CENTER))
	ban.add_child(L.b1)
	ban.add_child(L.b2)
	v.add_child(ban)
	L.toast = shadow(label("", 34, Color(1, .88, .5), true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(L.toast)
	v.add_child(gap())
	L.pop = shadow(label("", 44, Color(1, .9, .5), true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(L.pop)
	L.prompt = btn("MOUNT", func(): G.D.interact(), true, 150)
	L.prompt.visible = false
	L.prompt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	L.prompt.custom_minimum_size.x = 520
	v.add_child(L.prompt)
	var br := row(20)
	L.btns = br
	var B := btn("BOOST", func(): pass)
	B.custom_minimum_size = Vector2(230, 150)
	B.button_down.connect(func(): G.T.btn_boost = true)
	B.button_up.connect(func(): G.T.btn_boost = false)
	br.add_child(B)
	br.add_child(gap())
	var S := btn("SLIDE", func(): G.P.duck())
	S.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	S.custom_minimum_size = Vector2(210, 150)
	br.add_child(S)
	var J := btn("JUMP", func(): G.P.jump())
	J.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	J.custom_minimum_size = Vector2(210, 150)
	br.add_child(J)
	v.add_child(br)
	var bot := row(20)
	L.speed = shadow(label("0 km/h", 40, Color.WHITE, true))
	L.speed.custom_minimum_size.x = 210
	bot.add_child(L.speed)
	L.bar = Bar.new()
	wide(L.bar)
	L.bar.custom_minimum_size.y = 34
	L.bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bot.add_child(L.bar)
	v.add_child(bot)

class Bar extends Control:
	var v := 0.
	var c := Color.WHITE
	var hot := false
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var n := 20
		var w := size.x / n
		for i in n:
			var on := float(i) / n < v
			var x := i * w
			var k := 10.
			draw_colored_polygon(PackedVector2Array([Vector2(x + k, 0), Vector2(x + w - 5 + k, 0), Vector2(x + w - 5, size.y), Vector2(x, size.y)]), (Color.WHITE if hot and i % 2 == 0 else c) if on else Color(0, .03, .08, .5))

class Shield extends Control:
	var n := 2
	var c := Color.WHITE
	func _init() -> void:
		custom_minimum_size = Vector2(104, 34)
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for i in 2:
			var x := size.x - 96 + i * 50
			var p := PackedVector2Array([Vector2(x + 8, 0), Vector2(x + 46, 0), Vector2(x + 38, 30), Vector2(x, 30)])
			draw_colored_polygon(p, c if i < n else Color(0, .03, .08, .55))

func show_hud() -> void:
	_clear()
	hud.visible = true
	ban_t = 0.
	toasts.clear()
	toast_t = 0.
	prompt("")
	L.btns.visible = Save.d.buttons

func banner(a: String, b: String, lvl: int) -> void:
	L.b1.text = a
	L.b2.text = b
	var c: Color = [Color.WHITE, Color(1, .62, .32), Color(.45, 1, .85)][lvl]
	L.b1.add_theme_color_override("font_color", c)
	ban_t = 2.6

func biome(a: String, b: String, c: Color) -> void:
	accent = c
	banner(a, b, 0)
	L.b1.add_theme_color_override("font_color", c.lightened(.25))

func toast(a: String) -> void:
	toasts.append(a)

func pop(a: String) -> void:
	L.pop.text = a
	pop_t = .8

func prompt(a: String) -> void:
	prompt_t = a
	L.prompt.visible = a != ""
	L.prompt.text = a

func flash(c: Color) -> void:
	flash_r.color = c

func tutorial() -> void:
	tut = 0
	tut_t = 1.6

func tick(dt: float) -> void:
	flash_r.color.a = move_toward(flash_r.color.a, 0., dt * 1.4)
	var m := vig.material as ShaderMaterial
	var P: Player = G.P
	if hud.visible and not get_tree().paused:
		L.dist.text = num(P.s)
		L.best.text = "METRES" if P.s < Save.d.best or Save.d.best < 1 else "NEW BEST"
		L.shards.text = num(P.shards)
		L.speed.text = "%d km/h" % int(P.speed * 3.6)
		L.bar.v = P.boost / 100.
		L.bar.c = accent
		L.bar.hot = P.boosting
		L.bar.queue_redraw()
		if L.shield.n != P.shields:
			L.shield.n = P.shields
			L.shield.queue_redraw()
		m.set_shader_parameter("speed", clampf((P.speed - 32.) / 22., 0., 1.) * .7 + (.35 if P.boosting else 0.))
		m.set_shader_parameter("danger", 1. if P.shields < 2 else 0.)
		ban_t -= dt
		ban.modulate.a = clampf(minf(ban_t * 2.5, (2.6 - ban_t) * 6.), 0., 1.)
		pop_t -= dt
		L.pop.modulate.a = clampf(pop_t * 3., 0., 1.)
		toast_t -= dt
		if toast_t <= 0. and not toasts.is_empty():
			L.toast.text = toasts.pop_front()
			toast_t = 2.4
		L.toast.modulate.a = clampf(minf(toast_t * 3., (2.4 - toast_t) * 6.), 0., 1.)
		if prompt_t != "":
			L.prompt.modulate = Color.WHITE.lerp(Color(1.25, 1.25, 1.25), .5 + .5 * sin(Time.get_ticks_msec() * .012))
		if tut >= 0:
			tut_t -= dt
			if tut_t <= 0.:
				var S := [["DRAG TO CARVE", "Slide your thumb left and right"], ["FLICK UP TO JUMP", "Flick again off walls and rails"], ["FLICK DOWN TO SLIDE", "In the air it slams you down"], ["HOLD TO BOOST", "Shards and close calls refill it"], ["DOUBLE TAP", "Ride creatures when prompted"]]
				if tut < S.size():
					banner(S[tut][0], S[tut][1], 2)
					tut += 1
					tut_t = 3.1
			else:
				tut = -1
				Save.d.tutorial = true
	else:
		m.set_shader_parameter("speed", 0.)
		m.set_shader_parameter("danger", 0.)
	if cd > 0.:
		cd -= dt * 1.7
		var n := ceili(cd)
		if n != cd_n:
			cd_n = n
			Sfx.play("click", -2)
		L.cd.text = str(maxi(1, n))
		if cd <= 0.:
			L.cd.queue_free()
			cd_cb.call()

# ---- panels
func close_panel() -> bool:
	if panel:
		var closable: bool = panel.get_meta("closable", true)
		if not closable:
			return false
	if panel:
		panel.queue_free()
		panel = null
		if G.state == 0 and menu == null:
			show_menu()
		return true
	return false

func _panel(title: String, closable := true) -> VBoxContainer:
	if panel:
		panel.queue_free()
		panel = null
	if menu:
		menu.queue_free()
		menu = null
	panel = Control.new()
	panel.set_meta("closable", closable)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(panel)
	var bg := ColorRect.new()
	bg.color = Color(.015, .035, .075, .80)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(bg)
	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(mc)
	for k in ["top", "bottom", "left", "right"]:
		mc.add_theme_constant_override("margin_" + k, safe.get_theme_constant("margin_" + k) + (24 if k in ["top", "bottom"] else 14))
	var v := col(20)
	mc.add_child(v)
	var h := row()
	h.add_child(label(title, 78, Color.WHITE, true))
	h.add_child(gap())
	if closable:
		var x := btn("X", func(): close_panel(), false, 108)
		x.custom_minimum_size.x = 108
		h.add_child(x)
	v.add_child(h)
	return v

func _scroll(v: VBoxContainer) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(s)
	var c := col(16)
	wide(c)
	s.add_child(c)
	return c

func open(k: String) -> void:
	call("_" + k)

func _card(c := INK) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(c, 24, Color.TRANSPARENT, 24))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p

func _garage() -> void:
	var v := _panel("GARAGE")
	v.add_child(label(num(Save.d.shards) + " shards", 42, Color(.5, .96, 1), true))
	var tabs := row(16)
	for i in 2:
		tabs.add_child(wide(btn(["RIDERS", "BOARDS"][i], func(): tab = i; _garage(), tab == i, 104)))
	v.add_child(tabs)
	for t in tabs.get_children():
		t.add_theme_font_size_override("font_size", 40)
	var L_ := _scroll(v)
	var list: Array = Rider.CHARS if tab == 0 else Rider.BOARDS
	var own: Array = Save.d.chars if tab == 0 else Save.d.boards
	var key := "char" if tab == 0 else "board"
	for i in list.size():
		var d: Dictionary = list[i]
		var p := _card()
		var r := row(24)
		p.add_child(r)
		r.add_child(_preview(i))
		var c := col(4)
		wide(c)
		c.add_child(label(d.name, 48, Color.WHITE, true))
		c.add_child(label(d.get("desc", "Hoverboard and trail colour"), 30, Color(1, 1, 1, .65)))
		r.add_child(c)
		var has: bool = own.has(d.id)
		var eq: bool = int(Save.d[key]) == i
		var b := btn("EQUIPPED" if eq else ("EQUIP" if has else num(d.cost)), func(): _buy(i), not eq and has, 104)
		b.add_theme_font_size_override("font_size", 36)
		b.custom_minimum_size.x = 250
		b.disabled = eq or (not has and Save.d.shards < d.cost)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(b)
		L_.add_child(p)

## live 3D thumbnail
func _preview(i: int) -> Control:
	var sv := SubViewportContainer.new()
	sv.custom_minimum_size = Vector2(210, 210)
	sv.stretch = true
	sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	sv.add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, 150, 0)
	l.light_energy = 1.6
	vp.add_child(l)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(.06, .10, .17)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.6, .75, 1)
	e.ambient_light_energy = .8
	cam.environment = e
	if tab == 0:
		var rd := Rider.new().build(i, int(Save.d.board))
		rd.state = "ride"
		vp.add_child(rd)
		rd.animate(.5)
		for j in rd.jets:
			j.visible = false
		cam.look_at_from_position(Vector3(1.6, 1.7, -2.1), Vector3(0, .95, 0))
		cam.fov = 42
	else:
		var m := Rider.board_mesh(i)
		vp.add_child(m)
		cam.look_at_from_position(Vector3(1.3, 1.5, -1.5), Vector3(0, .05, 0))
		cam.fov = 48
	return sv

func _buy(i: int) -> void:
	var d: Dictionary = (Rider.CHARS if tab == 0 else Rider.BOARDS)[i]
	var own: Array = Save.d.chars if tab == 0 else Save.d.boards
	if not own.has(d.id):
		if Save.d.shards < d.cost:
			return
		else:
			Save.d.shards -= d.cost
			own.append(d.id)
			Sfx.play("unlock")
	Save.d["char" if tab == 0 else "board"] = i
	Save.save()
	G.P.setup(G.W, int(Save.d.char), int(Save.d.board))
	G.P.reset()
	_garage()

func _species() -> Array:
	var o := []
	for k in Dragon.KINDS:
		o.append(["dragon_" + k, Dragon.KINDS[k].name, ["Breathes fire down telegraphed lanes. Can be ridden.", "Freezes the trail with cold breath. Can be ridden.", "Hunts between towers in charged air. Can be ridden.", "Largest of its kind. Rules the old canopy. Can be ridden.", "A legend seen under strange skies. Can be ridden."][o.size()]])
	for k in Beast.KINDS:
		o.append([k, Beast.KINDS[k].name, "Paces its prey, then pounces on the lane you hold." if "stalker" in k else "A walking mountain. Pass between its legs."])
	for k in Serpent.KINDS:
		o.append([k, Serpent.KINDS[k].name, "Rises from the deep and strikes where you stand." if k == "sea_serpent" else "Bursts through the trail. Its tunnel is a shortcut."])
	for k in Drifter.KINDS:
		o.append([k, Drifter.KINDS[k].name, {whale = "Her breach raises a wave you can surf.", manta = "Dives low along a single lane.", jelly = "Bends gravity. Lets you fly for a while."}[k]])
	return o

func _creatures() -> void:
	var S := _species()
	var v := _panel("CREATURES")
	v.add_child(label("%d of %d discovered" % [Save.d.creatures.size(), S.size()], 40, Color(.5, 1, .85), true))
	var c := _scroll(v)
	for s in S:
		var n := int(Save.d.creatures.get(s[0], 0))
		var p := _card()
		var q := col(4)
		p.add_child(q)
		var r := row()
		r.add_child(label(s[1] if n > 0 else "UNDISCOVERED", 44, Color.WHITE if n > 0 else Color(1, 1, 1, .4), true))
		r.add_child(gap())
		if n > 0:
			r.add_child(label("met %d×" % n, 34, Color(.5, 1, .85)))
		q.add_child(r)
		var d := label(s[2] if n > 0 else "Travel further to meet it.", 32, Color(1, 1, 1, .7 if n > 0 else .35))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD
		q.add_child(d)
		c.add_child(p)

func _stat(v: Container, a: String, b: String, c := Color.WHITE) -> void:
	var r := row()
	r.add_child(label(a, 38, Color(1, 1, 1, .7)))
	r.add_child(gap())
	r.add_child(label(b, 44, c, true))
	v.add_child(r)

func _records() -> void:
	var v := _panel("RECORDS")
	var c := _scroll(v)
	var p := _card()
	var q := col(10)
	p.add_child(q)
	c.add_child(p)
	var d: Dictionary = Save.d
	for s in [["Best distance", num(d.best) + " m"], ["High score", num(d.score)], ["Longest survival", clock(d.best_time)], ["Top speed", "%d km/h" % d.top_speed], ["Total distance", "%.1f km" % (d.total / 1000.)], ["Time ridden", clock(d.time)], ["Creatures ridden", num(d.rides)], ["Dimensions seen", "%d of %d" % [d.biomes.size(), Biomes.COUNT]]]:
		_stat(q, s[0], s[1])
	c.add_child(label("ACHIEVEMENTS", 44, Color(1, .85, .45), true))
	for a in Save.ACH:
		var k := _card()
		var on: bool = d.ach.has(a[0])
		var r := row()
		var t := col(2)
		wide(t)
		t.add_child(label(a[1], 42, Color.WHITE if on else Color(1, 1, 1, .5), true))
		t.add_child(label(a[2], 32, Color(1, 1, 1, .65 if on else .4)))
		r.add_child(t)
		r.add_child(label("DONE" if on else "+%d" % a[3], 38, Color(.5, 1, .85) if on else Color(.5, .9, 1, .7), true))
		k.add_child(r)
		c.add_child(k)

func _settings() -> void:
	var v := _panel("SETTINGS")
	var c := _scroll(v)
	var q := row(14)
	c.add_child(label("GRAPHICS", 38, Color(1, 1, 1, .7)))
	for i in 3:
		var b := btn(Perf.NAMES[i], func(): Perf.set_level(i, G.W, G.A); Save.save(); _settings(), Perf.level == i, 112)
		b.add_theme_font_size_override("font_size", 38)
		q.add_child(wide(b))
	c.add_child(q)
	for s in [["MUSIC", "music", 0., 1.], ["SOUND EFFECTS", "sfx", 0., 1.], ["STEERING SENSITIVITY", "sens", .5, 1.8]]:
		c.add_child(_sp(8))
		c.add_child(label(s[0], 38, Color(1, 1, 1, .7)))
		var h := HSlider.new()
		h.min_value = s[2]
		h.max_value = s[3]
		h.step = .01
		h.value = Save.d[s[1]]
		h.custom_minimum_size.y = 84
		for st in [["slider", Color(1, 1, 1, .16)], ["grabber_area", accent], ["grabber_area_highlight", accent]]:
			var x := sb(st[1], 10, Color.TRANSPARENT, 11)
			h.add_theme_stylebox_override(st[0], x)
		h.value_changed.connect(func(x: float): Save.d[s[1]] = x; Sfx.volumes())
		h.drag_ended.connect(func(_c): Save.save())
		c.add_child(h)
	for s in [["ON-SCREEN BUTTONS", "buttons"], ["VIBRATION", "vibrate"]]:
		var r := row()
		var l := label(s[0], 38, Color(1, 1, 1, .8))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(l)
		r.add_child(gap())
		var b := btn("ON" if Save.d[s[1]] else "OFF", func(): Save.d[s[1]] = not Save.d[s[1]]; Save.save(); _settings(), Save.d[s[1]], 104)
		b.custom_minimum_size.x = 190
		b.add_theme_font_size_override("font_size", 40)
		r.add_child(b)
		c.add_child(r)

func show_pause() -> void:
	var v := _panel("PAUSED", false)
	v.add_child(gap())
	v.add_child(btn("RESUME", func(): G.resume_game(), true, 176))
	v.add_child(btn("RESTART", func(): G.start_run()))
	v.add_child(btn("MAIN MENU", func(): G.to_menu()))
	v.add_child(gap())
	hud.visible = false

func countdown(cb: Callable) -> void:
	if panel:
		panel.queue_free()
		panel = null
	if cd > 0.:
		return
	hud.visible = true
	cd = 3.
	cd_n = 0
	cd_cb = cb
	var l := shadow(label("3", 300, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(l)
	L.cd = l

func show_death(d: Dictionary) -> void:
	hud.visible = false
	var v := _panel("RUN OVER", false)
	v.add_child(label(d.cause, 38, Color(1, .62, .42)))
	v.add_child(_sp(16))
	v.add_child(label("NEW PERSONAL BEST" if d.rec else "DISTANCE", 38, Color(1, .85, .45) if d.rec else Color(1, 1, 1, .7), true))
	v.add_child(label(num(d.dist) + " m", 150, Color.WHITE, true))
	var c := _scroll(v)
	var p := _card()
	var q := col(10)
	p.add_child(q)
	c.add_child(p)
	for s in [["Personal best", num(d.best) + " m"], ["Score", num(d.score)], ["Survival time", clock(d.time)], ["Top speed", "%d km/h" % d.speed], ["Creatures met", str(d.creatures)], ["Creatures ridden", str(d.rides)], ["Dimensions crossed", str(d.biomes)]]:
		_stat(q, s[0], s[1])
	_stat(q, "Shards collected", "+" + num(d.shards), Color(.5, .96, 1))
	for a in d.ach:
		var k := _card(Color(.25, .2, .05, .85))
		k.add_child(label("ACHIEVEMENT  %s  +%d" % [a[1], a[3]], 36, Color(1, .88, .5), true))
		c.add_child(k)
	v.add_child(btn("RIDE AGAIN", func(): G.start_run(), true, 176))
	v.add_child(btn("MAIN MENU", func(): G.to_menu()))
