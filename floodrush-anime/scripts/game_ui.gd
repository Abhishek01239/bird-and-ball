class_name GameUI extends CanvasLayer
## All screens, built in code on a 1080-wide canvas. Stretches to any tall aspect and respects display cut-outs.
const YEL := Color(1., .77, .10)
const NAVY := Color(.035, .10, .20)
const BLUE := Color(.06, .30, .86)
const PAPER := Color(.97, .98, .99)
var G: Node
const COLUMN := 1060. ## widest a menu gets
const EDGE := ["top", "bottom", "left", "right"]
var root := Control.new()
var holder: MarginContainer ## of the open card
var safe := MarginContainer.new()
var hud: Control
var menu: Control
var sheet: Control
var flash := ColorRect.new()
var L := {}
var fb: Font
var fs: Font
var fly: Array = [] ## [label, progress, from]
var fly_i := 0
var shown := 0. ## score as displayed
var ban_t := 0.
var pop_t := 0.
var duck_t := 0.
var duck_was := -1.
var flash_t := 0.
var cd := 0.
var cd_cb: Callable
var tut := -1
var tut_t := 0.
var pick_c := 0
var pick_t := 0
var steer_row: Control
var offer := {} ## second chance on the table: time left and where to go when it runs out

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	fb = load("res://assets/fonts/chakra-petch-latin-700-normal.woff2")
	fs = load("res://assets/fonts/chakra-petch-latin-600-normal.woff2")
	var th := Theme.new()
	th.default_font = fs
	th.default_font_size = 38
	root.theme = th
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(.9, .05, .02, 0.)
	root.add_child(flash)
	safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(safe)
	get_viewport().size_changed.connect(_safe)
	_safe()
	_hud()
	hud.visibility_changed.connect(_safe)
	hud.visible = false

func _safe() -> void:
	var win := Vector2(DisplayServer.window_get_size())
	var k := get_viewport().get_visible_rect().size.x / maxf(1., win.x)
	var r := DisplayServer.get_display_safe_area()
	var m := [0., 0., 0., 0.]
	if OS.has_feature("mobile"):
		m = [r.position.y * k, maxf(0., (win.y - r.end.y) * k), r.position.x * k, maxf(0., (win.x - r.end.x) * k)]
	m = [m[0] + 40, m[1] + 48, m[2] + 44, m[3] + 44]
	# on tablets, unfolded phones and wide windows menus stay a column in the middle; only the game's own display uses the corners
	var spare := maxf(0., (get_viewport().get_visible_rect().size.x - m[2] - m[3] - COLUMN) * .5)
	for i in 4:
		var side := spare if i > 1 else 0.
		safe.add_theme_constant_override("margin_" + EDGE[i], int(m[i] + (0. if hud and hud.visible else side)))
		if is_instance_valid(holder):
			holder.add_theme_constant_override("margin_" + EDGE[i], int(m[i] + side))

# ---- pieces
func sb(c: Color, rad := 30, pad := 28, line := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(rad)
	s.set_content_margin_all(pad)
	s.anti_aliasing_size = 1.5
	if line.a > 0.:
		s.border_color = line
		s.set_border_width_all(5)
	return s

func label(t: String, size := 38, c := NAVY, bold := false, al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = al
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bold:
		l.add_theme_font_override("font", fb)
	return l

## text that sits directly on the picture
func over(t: String, size: int, c := Color.WHITE, al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := label(t, size, c, true, al)
	l.add_theme_color_override("font_outline_color", Color(NAVY, .85))
	l.add_theme_constant_override("outline_size", maxi(8, size / 8))
	return l

func btn(t: String, cb: Callable, kind := 0, h := 128) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, h)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", fb)
	b.add_theme_font_size_override("font_size", [44, 72, 44][kind])
	var c: Color = [PAPER, YEL, Color(.86, .90, .95)][kind]
	for st in [["normal", c], ["hover", c], ["pressed", c.darkened(.14)], ["disabled", Color(.80, .84, .88)]]:
		b.add_theme_stylebox_override(st[0], sb(st[1], h / 2 if kind == 1 else 34, 24))
	for q in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(q, NAVY)
	b.add_theme_color_override("font_disabled_color", Color(NAVY, .5))
	b.pressed.connect(func() -> void:
		Sfx.play("click", -4.)
		cb.call())
	return b

func box(c: BoxContainer, sep := 20) -> BoxContainer:
	c.add_theme_constant_override("separation", sep)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func col(sep := 20) -> BoxContainer:
	return box(VBoxContainer.new(), sep)

func row(sep := 20) -> BoxContainer:
	return box(HBoxContainer.new(), sep)

func gap(h := 0) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if h > 0:
		c.custom_minimum_size.y = h
	else:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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

func _clear() -> void:
	if menu:
		menu.queue_free()
		menu = null
	close_sheet()

func close_sheet() -> void:
	if sheet:
		sheet.queue_free()
		sheet = null

## white card pinned to the bottom (or centre) of the screen
func card(dim := .45, bottom := true) -> BoxContainer:
	close_sheet()
	var full := Control.new()
	full.set_anchors_preset(Control.PRESET_FULL_RECT)
	full.mouse_filter = Control.MOUSE_FILTER_STOP
	var d := ColorRect.new()
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.color = Color(NAVY, dim)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full.add_child(d)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder = m
	_safe()
	full.add_child(m)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(PAPER, 56, 48))
	p.size_flags_vertical = Control.SIZE_SHRINK_END if bottom else Control.SIZE_SHRINK_CENTER
	m.add_child(p)
	var v := col(24)
	p.add_child(v)
	root.add_child(full)
	sheet = full
	return v

# ---- menu
class Ring extends Control:
	## life-ring emblem behind the title
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * .5
		var r := minf(size.x, size.y) * .40
		draw_arc(c, r, 0, TAU, 96, NAVY, r * .47, true)
		draw_arc(c, r, 0, TAU, 96, PAPER, r * .40, true)
		for i in 4:
			var a := PI * .25 + i * PI * .5
			draw_arc(c, r, a - .36, a + .36, 24, BLUE, r * .40, true)

func menu_open() -> void:
	_clear()
	hud.visible = false
	ban_t = 0.
	G.M.build(int(Save.d.char), int(Save.d.tube))
	var v := col(24)
	menu = v
	safe.add_child(v)
	var top := row()
	top.add_child(_stat("Best distance", num(Save.d.best) + " m"))
	top.add_child(gap())
	top.add_child(_stat("Ducks", num(Save.d.ducks)))
	v.add_child(top)
	var t := col(-34)
	t.add_child(over("FROSTLINE DASH", 58, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	t.add_child(over("FLOOD RUSH", 148, YEL, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(gap(6))
	v.add_child(t)
	v.add_child(gap())
	var w := row(16)
	w.add_child(btn("<", func() -> void: _world(-1), 0, 110))
	var wl := btn(Planner.ZONES[G.W.planner.force_zone if G.W.planner.force_zone > 0 else 0].capitalize(), func() -> void: _world(1), 0, 110)
	w.add_child(wide(wl))
	w.add_child(btn(">", func() -> void: _world(1), 0, 110))
	for i in [0, 2]:
		(w.get_child(i) as Button).custom_minimum_size.x = 150
	v.add_child(w)
	var w8 := Goals.waiting()
	var gb := btn("Daily goals" + (" (%d)" % w8 if w8 > 0 else ""), goals, 0, 116)
	if w8 > 0:
		for st in ["normal", "hover", "pressed"]:
			gb.add_theme_stylebox_override(st, sb(PAPER, 34, 24, YEL))
	var gr := row()
	gr.add_child(wide(gb))
	gr.add_child(wide(btn("Upgrades", upgrades, 0, 116)))
	v.add_child(gr)
	v.add_child(btn("PLAY", G.start, 1, 190))
	var r := row()
	r.add_child(wide(btn("Rider", func() -> void: locker(0))))
	r.add_child(wide(btn("Tube", func() -> void: locker(1))))
	r.add_child(wide(btn("Settings", settings)))
	v.add_child(r)
	var pr := btn("Privacy", privacy, 0, 64)
	pr.flat = true
	pr.add_theme_font_size_override("font_size", 34)
	for q in ["font_color", "font_hover_color", "font_pressed_color"]:
		pr.add_theme_color_override(q, Color.WHITE)
	pr.add_theme_constant_override("outline_size", 10)
	pr.add_theme_color_override("font_outline_color", Color(NAVY, .8))
	pr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pr.custom_minimum_size.x = 320
	v.add_child(pr)
	if Ads.needs_age():
		age_open()

## the gift of the day, a week at a glance, and three goals
func goals() -> void:
	if menu:
		menu.visible = false
	Goals.roll()
	var v := card(.35, false)
	var h := row()
	h.add_child(label("Daily goals", 72, NAVY, true))
	h.add_child(gap())
	h.add_child(label(num(Save.d.ducks) + " ducks", 40, NAVY, true))
	v.add_child(h)
	var ready := Goals.gift_ready()
	var day := Goals.gift_day() if ready else posmod(int(Save.d.streak) - 1, 7)
	var r := row(10)
	for i in 7:
		var p := PanelContainer.new()
		var on := i == day
		var past := i < day or (on and not ready)
		p.add_theme_stylebox_override("panel", sb(YEL if on and ready else (BLUE if past else Color(.86, .90, .95)), 22, 8))
		var c := col(-6)
		var ink := Color.WHITE if past else NAVY
		c.add_child(label("Day %d" % (i + 1), 26, ink, false, HORIZONTAL_ALIGNMENT_CENTER))
		c.add_child(label(str(Goals.GIFT[i]), 36, ink, true, HORIZONTAL_ALIGNMENT_CENTER))
		p.add_child(c)
		r.add_child(wide(p))
	v.add_child(r)
	var gift := btn("Collect today's %d ducks" % Goals.GIFT[day] if ready else "Come back tomorrow for the next gift", func() -> void:
		if Goals.gift() > 0:
			Sfx.play("goal", -2.)
		goals(), 1, 120)
	gift.add_theme_font_size_override("font_size", 42)
	gift.disabled = not ready
	v.add_child(gift)
	var L: Array = Save.d.goals.list
	for i in L.size():
		v.add_child(_goal(L[i], i))
	v.add_child(label("All three collected: %d bonus ducks" % Goals.BONUS if not Save.d.goals.bonus else "All done. New goals tomorrow", 34, Color(NAVY, .72), false, HORIZONTAL_ALIGNMENT_CENTER))
	if Ads.can_reward() and Ads.bonus_left() > 0:
		v.add_child(btn("Watch an ad: +%d ducks (%d left today)" % [Ads.BONUS, Ads.bonus_left()], func() -> void:
			Ads.reward(func() -> void:
				Ads.count_bonus()
				Goals.pay(Ads.BONUS)
				Save.save(), func(ok: bool) -> void:
				if ok:
					Sfx.play("goal", -2.)
				if G.st == G.MENU:
					goals()), 2, 110))
	v.add_child(btn("Done", menu_open, 2))

func _goal(g: Dictionary, i: int) -> Control:
	var r := row(24)
	var c := col(8)
	wide(c)
	c.add_child(label(Goals.text(g), 40, NAVY, true))
	var bar := ProgressBar.new()
	bar.max_value = g.goal
	bar.value = g.have
	bar.show_percentage = false
	bar.custom_minimum_size.y = 24
	bar.add_theme_stylebox_override("background", sb(Color(.80, .85, .91), 12, 0))
	bar.add_theme_stylebox_override("fill", sb(BLUE if g.have < g.goal else YEL, 12, 0))
	c.add_child(bar)
	c.add_child(label("%s of %s" % [num(g.have), num(g.goal)], 30, Color(NAVY, .72)))
	r.add_child(c)
	var b := btn("Collected" if g.got else "%s%d" % ["+", int(g.pay)], func() -> void:
		if Goals.claim(i) > 0:
			Sfx.play("goal", -2.)
		goals(), 1, 110)
	b.custom_minimum_size.x = 230
	b.add_theme_font_size_override("font_size", 34 if g.got else 46)
	b.disabled = not Goals.ready(g)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(b)
	return r

## choose where the ride starts; the world behind the menu is the preview
func _world(d: int) -> void:
	Save.d.world = posmod(int(Save.d.world) + d, Planner.ZONES.size())
	Save.save()
	G.W.planner.force_zone = Save.d.world
	G.new_world()
	menu_open()

func _stat(a: String, b: String) -> Control:
	var p := PanelContainer.new()
	var s := sb(PAPER, 34, 20)
	s.content_margin_left = 30
	s.content_margin_right = 30
	p.add_theme_stylebox_override("panel", s)
	var v := col(-4)
	v.add_child(label(a, 30, Color(NAVY, .72)))
	v.add_child(label(b, 50, NAVY, true))
	p.add_child(v)
	return p

## rider / tube selection: the live model behind the card is the preview
func locker(k: int) -> void:
	pick_c = int(Save.d.char)
	pick_t = int(Save.d.tube)
	_locker(k)

func _locker(k: int) -> void:
	if menu:
		menu.visible = false
	G.M.build(pick_c, pick_t)
	var v := card(0.)
	var T: Array = RiderModel.CHARS if k == 0 else RiderModel.TUBES
	var i := pick_c if k == 0 else pick_t
	var e: Array = T[i]
	var cost: int = e[-1]
	var own: Array = Save.d.chars if k == 0 else Save.d.tubes
	var step := func(d: int) -> void:
		if k == 0:
			pick_c = posmod(pick_c + d, T.size())
		else:
			pick_t = posmod(pick_t + d, T.size())
		_locker(k)
	var h := row()
	h.add_child(label("Rider" if k == 0 else "Tube", 40, Color(NAVY, .72)))
	h.add_child(gap())
	h.add_child(label(num(Save.d.ducks) + " ducks", 40, NAVY, true))
	v.add_child(h)
	var r := row()
	var a := btn("<", step.bind(-1), 2, 150)
	a.custom_minimum_size.x = 150
	r.add_child(a)
	var n := col(-6)
	wide(n)
	n.add_child(label(String(e[0]).capitalize(), 76, NAVY, true, HORIZONTAL_ALIGNMENT_CENTER))
	n.add_child(label("%s%d of %d" % [e[1] + ", " if k == 0 else "", i + 1, T.size()], 36, Color(NAVY, .72), false, HORIZONTAL_ALIGNMENT_CENTER))
	if k == 0:
		n.add_child(gap(16))
		n.add_child(label(Gear.SKILL[i % 5][0], 46, BLUE, true, HORIZONTAL_ALIGNMENT_CENTER))
		n.add_child(label(Gear.SKILL[i % 5][1], 38, NAVY, false, HORIZONTAL_ALIGNMENT_CENTER))
	r.add_child(n)
	var b := btn(">", step.bind(1), 2, 150)
	b.custom_minimum_size.x = 150
	r.add_child(b)
	v.add_child(r)
	var act: Button
	if i in own:
		act = btn("Use this %s" % ("rider" if k == 0 else "tube"), func() -> void:
			Save.d["char" if k == 0 else "tube"] = i
			Save.save()
			menu_open(), 1, 150)
	else:
		act = btn("Unlock for %s ducks" % num(cost) if Save.d.ducks >= cost else "%s more ducks needed" % num(cost - Save.d.ducks), func() -> void:
			if buy(k, i):
				Sfx.play("unlock", -3.)
			_locker(k), 1, 150)
		act.disabled = Save.d.ducks < cost
	act.add_theme_font_size_override("font_size", 52)
	v.add_child(act)
	v.add_child(btn("Back", menu_open, 2))

## ducks buy lasting improvements: a row each, with its level and what the next one brings
func upgrades() -> void:
	if menu:
		menu.visible = false
	var v := card(.35, false)
	var h := row()
	h.add_child(label("Upgrades", 72, NAVY, true))
	h.add_child(gap())
	h.add_child(label(num(Save.d.ducks) + " ducks", 40, NAVY, true))
	v.add_child(h)
	for k: String in Gear.UP:
		var r := row(24)
		var c := col(4)
		wide(c)
		c.add_child(label(Gear.UP[k][0], 46, NAVY, true))
		c.add_child(label(Gear.text(k), 36, Color(NAVY, .72)))
		var s := Steps.new()
		s.n = Gear.lvl(k)
		s.m = Gear.top(k)
		s.custom_minimum_size = Vector2(0, 26)
		c.add_child(s)
		r.add_child(c)
		var p := Gear.price(k)
		var b := btn(num(p) if p > 0 else ("Max" if Gear.top(k) > 1 else "Owned"), func() -> void:
			if Gear.buy(k):
				Sfx.play("unlock", -3.)
			upgrades(), 0, 116)
		b.custom_minimum_size.x = 230
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = p == 0 or Save.d.ducks < p
		if not b.disabled:
			for st in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(st, sb(YEL if st != "pressed" else YEL.darkened(.14), 34, 24))
		r.add_child(b)
		v.add_child(r)
	v.add_child(gap(4))
	v.add_child(btn("Done", menu_open, 2))

func buy(k: int, i: int) -> bool:
	var T: Array = RiderModel.CHARS if k == 0 else RiderModel.TUBES
	var own: Array = Save.d.chars if k == 0 else Save.d.tubes
	var cost: int = T[i][-1]
	if i in own or Save.d.ducks < cost:
		return false
	Save.d.ducks -= cost
	own.append(i)
	Save.save()
	return true

func _slider(v: BoxContainer, t: String, key: String, lo: float, hi: float) -> void:
	var r := row(28)
	var l := label(t, 40)
	l.custom_minimum_size.x = 300
	r.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = .01
	s.value = Save.d[key]
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size.y = 96
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bar := sb(Color(.80, .85, .91), 12, 0)
	bar.content_margin_top = 12
	bar.content_margin_bottom = 12
	var fill := bar.duplicate()
	fill.bg_color = BLUE
	s.add_theme_stylebox_override("slider", bar)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			im.set_pixel(x, y, Color(BLUE, clampf(31. - Vector2(x - 31.5, y - 31.5).length(), 0., 1.)))
	var tx := ImageTexture.create_from_image(im)
	for q in ["grabber", "grabber_highlight"]:
		s.add_theme_icon_override(q, tx)
	s.value_changed.connect(func(x: float) -> void:
		Save.d[key] = x
		Sfx.volumes())
	r.add_child(wide(s))
	v.add_child(r)

func _choice(v: BoxContainer, t: String, opts: Array, cur: int, cb: Callable) -> void:
	var r := row(12)
	var l := label(t, 40)
	l.custom_minimum_size.x = 300
	r.add_child(l)
	for i in opts.size():
		var b := btn(opts[i], func() -> void:
			cb.call(i)
			settings(), 0, 100)
		b.add_theme_font_size_override("font_size", 36 if opts.size() < 5 else 30)
		var on := i == cur
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, sb(BLUE if on else Color(.86, .90, .95), 26, 12))
		for q in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(q, Color.WHITE if on else NAVY)
		r.add_child(wide(b))
	v.add_child(r)

func settings() -> void:
	if menu:
		menu.visible = false
	var v := card(.35, false)
	v.add_child(label("Settings", 72, NAVY, true))
	_slider(v, "Music", "music", 0., 1.)
	_slider(v, "Sound", "sfx", 0., 1.)
	_slider(v, "Steering", "sens", .5, 1.8)
	_choice(v, "Graphics", ["Auto", "Low", "Medium", "High", "Ultra"], 0 if Perf.auto else Perf.level + 1, func(i: int) -> void:
		Save.d.quality = i - 1
		if i == 0:
			Save.d.learned = -1
			Save.d.cap = -1
		Perf.pick(i - 1)
		Perf.apply(G.W, G.A))
	v.add_child(label("Auto chose %s for this phone" % Perf.NAMES[Perf.level] if Perf.auto else "Auto picks what suits this phone", 30, Color(NAVY, .72), false, HORIZONTAL_ALIGNMENT_RIGHT))
	for q in [["Buttons", "buttons"], ["Camera shake", "shake"], ["Vibration", "haptic"], ["High refresh", "fast"]]:
		_choice(v, q[0], ["Off", "On"], int(Save.d[q[1]]), func(i: int) -> void:
			Save.d[q[1]] = i == 1
			Perf.fps())
	v.add_child(btn("Privacy", privacy, 2, 100))
	v.add_child(btn("Done", func() -> void:
		Save.save()
		if G.st == G.PAUSE:
			pause_open()
		else:
			menu_open(), 1, 150))

# ---- privacy
func _para(v: BoxContainer, t: String, size := 36, c := Color(NAVY, .85)) -> void:
	var l := label(t, size, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)

func _leave() -> void:
	if G.st == G.PAUSE:
		pause_open()
	else:
		menu_open()

func privacy() -> void:
	if menu:
		menu.visible = false
	var v := card(.35, false)
	v.add_child(label("Privacy", 72, NAVY, true))
	_para(v, "Your progress and settings are kept only on this phone. There is no account, and the game itself sends nothing to its developer.")
	_para(v, "Ads come from Google AdMob. To show and measure them, Google receives information from this phone, such as its advertising ID, IP address and what happens with the ads.")
	if Ads.policy_url() != "":
		v.add_child(btn("Read the privacy policy", func() -> void: OS.shell_open(Ads.policy_url()), 2, 110))
	elif Ads.test:
		_para(v, "Test build: the address of the full policy has not been set yet.", 32, Color(.72, .20, .10))
	if Ads.can_choose():
		v.add_child(btn("Change ad privacy choices", Ads.choose, 2, 110))
	if G.st == G.MENU:
		v.add_child(btn("Delete my game data", wipe_ask, 2, 110))
	v.add_child(btn("Done", _leave, 1, 150))

func wipe_ask() -> void:
	if menu:
		menu.visible = false
	var v := card(.45, false)
	v.add_child(label("Delete game data?", 64, NAVY, true))
	_para(v, "This removes your best distance, ducks, riders, tubes, upgrades, goals and settings from this phone. It cannot be undone.")
	_para(v, "It does not reach data Google already holds from ads. You can reset or delete the advertising ID in Android's settings under Privacy, Ads.")
	v.add_child(btn("Keep my data", privacy, 1, 150))
	v.add_child(btn("Delete everything", func() -> void:
		Save.wipe()
		Ads.forget()
		Goals.roll()
		Sfx.volumes()
		Perf.pick(-1)
		Perf.apply(G.W, G.A)
		Perf.fps()
		G.W.planner.force_zone = 0
		G.new_world()
		menu_open(), 2, 110))

## asked once, only when the game is offered to children and adults alike; says nothing about why an answer would matter
func age_open(y := "") -> void:
	if menu:
		menu.visible = false
	var v := card(.55, false)
	v.add_child(label("What year were you born?", 60, NAVY, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(label((y + "____").left(4), 130, NAVY, true, HORIZONTAL_ALIGNMENT_CENTER))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 16)
	for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", "<"]:
		if k == "":
			g.add_child(wide(Control.new()))
			continue
		g.add_child(wide(btn(k, func() -> void: age_open(y.left(-1) if k == "<" and y != "" else (y + k).left(4) if k != "<" else y), 2, 120)))
	v.add_child(g)
	var now: int = Time.get_date_dict_from_system().year
	var b := btn("Continue", func() -> void:
		Ads.set_year(int(y))
		menu_open(), 1, 150)
	b.disabled = y.length() < 4 or int(y) < now - 120 or int(y) > now
	v.add_child(b)

func back() -> bool:
	if Ads.needs_age():
		return false
	if sheet and G.st == G.MENU:
		Save.save()
		menu_open()
		return true
	return false

## levels bought so far
class Steps extends Control:
	var n := 0
	var m := 5
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for i in m:
			draw_style_box(_box(BLUE if i < n else Color(.80, .85, .91)), Rect2(i * 74., 8., 62., 16.))
	func _box(c: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(8)
		return s

## time left to decide
class Fuse extends Control:
	var k := 1.
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(8)
		s.bg_color = Color(.80, .85, .91)
		draw_style_box(s, Rect2(0, 0, size.x, 16))
		if k > .02:
			var f := s.duplicate()
			f.bg_color = BLUE
			draw_style_box(f, Rect2(0, 0, maxf(16., size.x * k), 16))

# ---- HUD
class Gauge extends Control:
	## the tube itself is the gauge: one arc for each air chamber, boost filling the middle; hold it to boost
	var n := 3
	var m := 3
	var v := 0.
	var on := false
	var tm := 0.
	func _draw() -> void:
		var c := size * .5
		var r := minf(size.x, size.y) * .5
		draw_circle(c, r, Color(NAVY, .55), true, -1., true)
		var w1 := TAU / m
		for i in m:
			var a := -PI * .5 + i * w1 + .07
			var live := i < n
			draw_arc(c, r * .84, a, a + w1 - .14, 28, (BLUE.lightened(.18) if n > 1 or fmod(tm, .5) < .3 else Color(1, .2, .1)) if live else Color(1, 1, 1, .16), r * .26, true)
			if live:
				var b := a + (w1 - .14) * .5
				draw_arc(c, r * .84, b - .20, b + .20, 10, PAPER, r * .26, true)
		var q := r * .60
		draw_circle(c, q, Color(NAVY, .7), true, -1., true)
		if v > .01:
			var y := q * (1. - 2. * v)
			var a0 := asin(clampf(y / q, -1., 1.))
			var P := PackedVector2Array()
			for i in 33:
				var a := lerpf(a0, PI - a0, i / 32.)
				P.append(c + Vector2(cos(a), sin(a)) * q)
			if v > .03:
				draw_colored_polygon(P, YEL if not on else Color(1, .93, .55))
		var ink := NAVY if v > .55 else PAPER
		for i in 2:
			var o := c + Vector2(0, (i - .5) * r * .30 + r * .02)
			var w := r * .24
			draw_polyline(PackedVector2Array([o + Vector2(-w, w * .5), o + Vector2(0, -w * .5), o + Vector2(w, w * .5)]), ink, r * .10, true)

## running power-ups: an icon in a ring that empties
class Pows extends Control:
	var on: Array = [] ## [key, share left]
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var x := 46.
		for e in on:
			var c := Vector2(x, 48.)
			var col: Color = Powers.COL[e[0]]
			draw_circle(c, 42., Color(NAVY, .62), true, -1., true)
			draw_arc(c, 39., -PI * .5, -PI * .5 + TAU * clampf(e[1], .001, 1.), 40, col, 7., true)
			var v := PackedVector2Array()
			for q in Powers.poly(e[0]):
				v.append(c + Vector2(q.x, -q.y) * 21.)
			draw_colored_polygon(v, col.lightened(.25) if e[1] > .2 or fmod(Time.get_ticks_msec() / 1000., .3) < .15 else Color(1, 1, 1))
			x += 98.

## how close the danger is: a bar that fills toward the player, with its name
class Threat extends Control:
	var a := 0.
	var v := 0.
	var t := ""
	var foe := false ## a boss: the bar is its strength
	var tm := 0.
	var was := false
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if a < .01:
			return
		var w := minf(size.x * .56, 540.)
		var x := (size.x - w) * .5
		var hot := v > .68 and not foe
		var col := Color(1., .22, .12) if hot else Color(1., .62, .12)
		if foe:
			col = Color(.78, .20, .92)
		if hot:
			col = col.lerp(Color.WHITE, .35 * maxf(0., sin(tm * 14.)))
		draw_style_box(_box(Color(NAVY, .62 * a)), Rect2(x, 4, w, 54))
		if v > .02:
			draw_style_box(_box(Color(col, .92 * a)), Rect2(x + 6, 10, maxf(42., (w - 12) * v), 42))
		var f := get_theme_default_font()
		var W := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		draw_string_outline(f, Vector2(x + (w - W) * .5, 43), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 8, Color(NAVY, .8 * a))
		draw_string(f, Vector2(x + (w - W) * .5, 43), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1, 1, 1, a))
	func _box(c: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(27)
		return s

class Pause extends Control:
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		set_anchors_preset(PRESET_FULL_RECT)
	func _draw() -> void:
		for i in 2:
			draw_rect(Rect2(size.x * (.33 if i == 0 else .54), size.y * .3, size.x * .13, size.y * .4), NAVY)

func _hud() -> void:
	var v := col(6)
	hud = v
	safe.add_child(v)
	var top := row(24)
	v.add_child(top)
	var lc := col(-20)
	L.dist = over("0 m", 108)
	L.score = over("0", 50, Color(.86, .94, 1.))
	lc.add_child(L.dist)
	lc.add_child(L.score)
	L.pows = Pows.new()
	L.pows.custom_minimum_size = Vector2(400, 0)
	lc.add_child(gap(26))
	lc.add_child(L.pows)
	top.add_child(lc)
	top.add_child(gap())
	var rc := col(8)
	var pb := btn("", func() -> void: G.pause(true), 0, 120)
	pb.custom_minimum_size = Vector2(120, 120)
	pb.size_flags_horizontal = Control.SIZE_SHRINK_END
	pb.add_child(Pause.new())
	rc.add_child(pb)
	L.ducks = over("0", 58, YEL, HORIZONTAL_ALIGNMENT_RIGHT)
	rc.add_child(L.ducks)
	top.add_child(rc)
	# events and dangers share one narrow strip under the numbers, clear of the route ahead
	var th := Threat.new()
	th.custom_minimum_size = Vector2(0, 62)
	L.threat = th
	v.add_child(th)
	L.b1 = over("", 56, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	L.b2 = over("", 36, Color(.90, .95, 1.), HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(L.b1)
	v.add_child(L.b2)
	v.add_child(gap())
	L.pop = over("", 54, YEL, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(L.pop)
	var pr := btn("MOUNT", func() -> void: G.E.interact(), 1, 170)
	pr.custom_minimum_size = Vector2(560, 170)
	pr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pr.visible = false
	L.prompt = pr
	v.add_child(pr)
	L.tut = over("", 58, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(L.tut)
	v.add_child(gap(30))
	var b := row(24)
	steer_row = b
	for d in [-1., 1.]:
		var s := btn("<" if d < 0. else ">", func() -> void: pass, 0, 210)
		s.custom_minimum_size = Vector2(210, 210)
		s.add_theme_font_size_override("font_size", 90)
		for st in ["normal", "hover", "pressed"]:
			s.add_theme_stylebox_override(st, sb(Color(PAPER, .55 if st != "pressed" else .85), 105, 10))
		s.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventScreenTouch:
				if e.pressed:
					G.I.btn_dir = d
				elif G.I.btn_dir == d:
					G.I.btn_dir = 0.)
		b.add_child(s)
		L["steer%d" % int(d)] = s
	b.add_child(gap())
	var g := Gauge.new()
	g.custom_minimum_size = Vector2(230, 230)
	g.mouse_filter = Control.MOUSE_FILTER_STOP
	g.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			G.I.btn_boost = e.pressed)
	L.gauge = g
	b.add_child(g)
	v.add_child(b)
	L.count = over("", 260, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	L.count.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	L.count.anchor_top = .24
	L.count.anchor_bottom = .24
	safe.add_child(L.count)
	for i in 6:
		var q := over("", 48, YEL, HORIZONTAL_ALIGNMENT_CENTER)
		q.visible = false
		q.z_index = 2
		add_child(q)
		fly.append([q, 1., Vector2.ZERO])

func hud_open(again := false) -> void:
	_clear()
	hud.visible = true
	L.pop.text = ""
	L.count.text = ""
	flash_t = 0.
	offer = {}
	if again:
		return
	shown = 0.
	for d in [-1, 1]:
		L["steer%d" % d].visible = Save.d.buttons
	tut = 0 if not Save.d.seen and not G.qa.has("bot") else -1
	tut_t = 0.
	flash_t = 0.

func banner(a: String, b: String) -> void:
	L.b1.text = a.capitalize()
	L.b2.text = b
	ban_t = 1.9

func pop(t: String) -> void:
	L.pop.text = t
	pop_t = 1.1

func hurt() -> void:
	flash_t = 1.

## points rise from the duck and fly to the counter
func gain(at: Vector3, t: String) -> void:
	var cam := get_viewport().get_camera_3d()
	if not hud.visible or cam == null or cam.is_position_behind(at):
		return
	fly_i = (fly_i + 1) % fly.size()
	var f: Array = fly[fly_i]
	f[0].text = t
	f[1] = 0.
	f[2] = cam.unproject_position(at + Vector3(0, .9, 0))
	f[0].visible = true

func bump_ducks() -> void:
	duck_t = 1.

func countdown(cb: Callable) -> void:
	close_sheet()
	hud.visible = true
	cd = 2.1
	cd_cb = cb

func pause_open() -> void:
	cd = 0.
	var v := card(.5, false)
	v.add_child(label("Paused", 84, NAVY, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(label("%s m, %s ducks" % [num(G.dist), num(G.ducks)], 42, Color(NAVY, .72), false, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(btn("Resume", func() -> void: G.pause(false), 1, 170))
	v.add_child(btn("Settings", settings, 2))
	v.add_child(btn("Quit to menu", G.to_menu, 2))

const DECIDE := 7.
## once a run, for ducks: ride on from here
func rescue_open(why: String, best: bool, left := DECIDE) -> void:
	hud.visible = false
	var v := card(.30)
	var c := Gear.rescue(G.dist)
	v.add_child(label("Ride on from here?", 72, NAVY, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(label(num(G.dist) + " m", 120, NAVY, true, HORIZONTAL_ALIGNMENT_CENTER))
	var pay: bool = G.can_pay()
	var ad := Ads.can_reward()
	var how := "Watch a short ad or use ducks" if ad and pay else ("Watch a short ad to ride on" if ad else "One second chance per run")
	v.add_child(label("%s. You have %s ducks." % [how, num(Save.d.ducks)], 38, Color(NAVY, .72), false, HORIZONTAL_ALIGNMENT_CENTER))
	var f := Fuse.new()
	f.custom_minimum_size = Vector2(0, 16)
	v.add_child(f)
	if ad:
		var a := btn("WATCH AD, RIDE ON", func() -> void:
			Ads.reward(Callable(), func(ok: bool) -> void:
				if G.st != G.DEAD:
					return
				if ok and G.rescue(true):
					return
				offer.t = maxf(offer.t, 4.) # closed early or failed: nothing was used up
				if G.can_rescue():
					rescue_open(why, best, offer.t)
				else:
					finish(why, best)), 1, 170)
		a.add_theme_font_size_override("font_size", 60)
		v.add_child(a)
	if pay:
		var b := btn("RIDE ON  %s ducks" % num(c), func() -> void: G.rescue(), 2 if ad else 1, 120 if ad else 170)
		b.add_theme_font_size_override("font_size", 44 if ad else 60)
		v.add_child(b)
	v.add_child(btn("End run", func() -> void: finish(why, best), 2))
	offer = {t = left, why = why, best = best, fuse = f}

## the run is over for good: now and then an ad, announced, then the results
func finish(why: String, best: bool) -> void:
	offer = {}
	G.offered = false
	doubled = false
	if not Ads.due(G.ride_t, best):
		over_open(why, best)
		return
	hud.visible = false
	var v := card(.30, false)
	v.add_child(label("Run over", 64, NAVY, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(label(num(G.dist) + " m", 150, NAVY, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(label("A short ad, then your results", 42, Color(NAVY, .72), false, HORIZONTAL_ALIGNMENT_CENTER))
	var mine := sheet.get_instance_id()
	# time for the fingers to leave the screen
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		if sheet and sheet.get_instance_id() == mine and G.st == G.DEAD:
			Ads.interstitial(func(_seen: bool) -> void:
				if G.st == G.DEAD:
					over_open(why, best)))

var doubled := false ## the ducks of this run have been doubled
func over_open(why: String, best: bool) -> void:
	offer = {}
	G.offered = false
	hud.visible = false
	var v := card(.30)
	v.add_child(label("New best!" if best else ("The tube popped" if why == "pop" else "Swept off the edge"), 64, BLUE if best else NAVY, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(label(num(G.dist) + " m", 150, NAVY, true, HORIZONTAL_ALIGNMENT_CENTER))
	for q in [["Best distance", num(Save.d.best) + " m"], ["Score", num(G.score)], ["Creatures met", "%d of %d" % [Save.d.beasts.size(), Wild.total()]], ["Ducks collected", "%s (%s total)" % [num(G.ducks), num(Save.d.ducks)]]]:
		var r := row()
		r.add_child(label(q[0], 42, Color(NAVY, .72)))
		r.add_child(gap())
		r.add_child(label(q[1], 42, NAVY, true))
		v.add_child(r)
	var L: Array = Save.d.goals.get("list", [])
	var got := L.filter(func(g: Dictionary) -> bool: return g.have >= g.goal).size()
	var gr := row()
	gr.add_child(label("Daily goals", 42, Color(NAVY, .72)))
	gr.add_child(gap())
	gr.add_child(label("%d of %d%s" % [got, L.size(), ", collect in menu" if L.any(Goals.ready) else ""], 42, NAVY, true))
	v.add_child(gr)
	if doubled:
		v.add_child(label("Doubled: +%s ducks" % num(G.ducks), 42, BLUE, true, HORIZONTAL_ALIGNMENT_CENTER))
	elif G.ducks >= 10 and Ads.can_reward():
		v.add_child(btn("Watch an ad: +%s ducks" % num(G.ducks), func() -> void:
			var n: int = G.ducks
			Ads.reward(func() -> void:
				doubled = true
				Goals.pay(n)
				Save.save(), func(ok: bool) -> void:
				if ok:
					Sfx.play("goal", -2.)
				if G.st == G.DEAD:
					over_open(why, best)), 2, 120))
	v.add_child(gap(4))
	v.add_child(btn("RIDE AGAIN", G.start, 1, 170))
	v.add_child(btn("Main menu", G.to_menu, 2))

func tick(dt: float) -> void:
	if not hud.visible:
		flash.color.a = 0.
		return
	L.dist.text = num(G.dist) + " m"
	shown = G.score if absf(G.score - shown) < 1. or G.score < shown else lerpf(shown, G.score, 1. - exp(-dt * 9.))
	L.score.text = num(roundf(shown)) + ("  x2" if G.B.mult() > 1 else "")
	var on := []
	if G.P.shield:
		on.append(["shield", 1.])
	for k in G.B.left:
		if G.B.left[k] > 0.:
			on.append([k, G.B.left[k] / G.B.full[k]])
	if not on.is_empty() or not L.pows.on.is_empty():
		L.pows.on = on
		L.pows.queue_redraw()
	L.ducks.text = "%s ducks" % num(G.ducks)
	duck_t = move_toward(duck_t, 0., dt * 5.)
	L.ducks.pivot_offset = L.ducks.size * Vector2(1., .5)
	L.ducks.scale = Vector2.ONE * (1. + .16 * sin(duck_t * PI))
	for f in fly:
		if f[1] < 1.:
			f[1] = minf(1., f[1] + dt * 1.7)
			var k: float = f[1] * f[1] * f[1]
			var to: Vector2 = L.ducks.global_position + L.ducks.size * Vector2(.7, .5)
			f[0].global_position = f[2].lerp(to, k) - Vector2(0, 60. * sin(f[1] * PI * .5) * (1. - k)) - f[0].size * .5
			f[0].scale = Vector2.ONE * lerpf(1., .6, k)
			f[0].modulate.a = clampf((1. - f[1]) * 5., 0., 1.)
			f[0].visible = f[1] < 1.
	var th: Threat = L.threat
	var D: Disaster = G.E.D
	var chase: bool = G.E.ev in ["avalanche", "sandstorm"]
	th.a = move_toward(th.a, 1. if G.E.ev == "boss" or G.E.ev != "" and (chase or D.level > .05) and D.threat != "" else 0., dt * 5.)
	th.foe = G.E.ev == "boss" or (th.foe and G.E.ev == "")
	th.v = lerpf(th.v, D.level, 1. - exp(-dt * 6.)) if not th.foe else G.E.B.shown
	th.t = G.E.B.title() if th.foe else "TRAIN" if G.E.ev == "train" else D.threat
	th.tm += dt
	if th.a > 0. or th.was:
		th.queue_redraw()
	th.was = th.a > 0.
	if duck_t != duck_was: # restyling text is slow: only while it flashes
		duck_was = duck_t
		L.ducks.add_theme_color_override("font_color", YEL.lerp(Color.WHITE, duck_t))
	var g: Gauge = L.gauge
	g.n = G.P.chambers
	g.m = G.P.full
	g.v = lerpf(g.v, G.P.boost, 1. - exp(-dt * 12.))
	g.on = G.P.boosting
	g.tm += dt
	g.queue_redraw()
	ban_t -= dt
	var a := clampf(ban_t * 1.6, 0., 1.)
	L.b1.modulate.a = a
	L.b2.modulate.a = a
	pop_t -= dt
	L.pop.modulate.a = clampf(pop_t * 2.5, 0., 1.)
	flash_t = move_toward(flash_t, 0., dt * 2.6)
	flash.color.a = flash_t * .28
	L.prompt.visible = G.E.prompt != ""
	if L.prompt.visible:
		L.prompt.text = G.E.prompt
		L.prompt.modulate.a = .93 + .07 * sin(G.W.time * 9.)
	_tutor(dt)

func _process(dt: float) -> void:
	# runs while paused
	if not offer.is_empty():
		if G.st != G.DEAD:
			offer = {}
		else:
			if not Ads.busy():
				offer.t -= dt
			offer.fuse.k = clampf(offer.t / DECIDE, 0., 1.)
			offer.fuse.queue_redraw()
			if offer.t <= 0.:
				finish(offer.why, offer.best)
	if cd > 0. and G.st == G.PAUSE:
		cd -= dt
		L.count.text = str(ceili(cd / .7)) if cd > 0. else ""
		ban_t = 0.
		if cd <= 0.:
			L.count.text = ""
			cd_cb.call()

## first run: one instruction at a time, each cleared by doing it
func _tutor(dt: float) -> void:
	if tut < 0 or G.st != G.RUN:
		L.tut.text = ""
		return
	tut_t += dt
	var P: PlayerTube = G.P
	var ok := false
	match tut:
		0:
			L.tut.text = "Drag left or right to steer"
			ok = absf(P.tx) > 1.2 and tut_t > 1.6
		1:
			L.tut.text = "Flick up to hop"
			ok = P.air and P.vy > 0.
		2:
			L.tut.text = "Flick down to duck"
			ok = P.duck > .4
		3:
			L.tut.text = "Hold to boost"
			ok = P.boosting and tut_t > .4
	if ok or tut_t > 9.:
		tut += 1
		tut_t = 0.
		if tut > 3:
			tut = -1
			Save.d.seen = true
			Save.save()
