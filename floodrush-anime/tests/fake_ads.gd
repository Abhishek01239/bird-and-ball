extends Node
## Stands in for the Android plugin in tests and films. It never talks to anyone.
signal consent_updated(e: String)
signal form_ready
signal form_closed(e: String)
signal started(e: String)
signal loaded(k: String)
signal load_failed(k: String, e: String)
signal opened(k: String)
signal closed(k: String)
signal show_failed(k: String, e: String)
signal earned
var consent := "ok" ## ok: not needed | ask: form needed | offline: the update fails
var agreed := false
var net := true ## ads can be loaded
var outcome := "earn" ## earn, late (reward reported after closing), skip (closed early), fail (cannot be shown), hang (nothing happens)
var auto := true ## answers by itself; otherwise the test sends the signals
var ready_ := {rewarded = false, interstitial = false}
var calls: Array = [] ## everything the game asked for, in order
var film := "--fakeads" in OS.get_cmdline_user_args()

func gather(under: bool, geo: int, _dev: String) -> void:
	calls.append(["gather", under, geo])
	consent_updated.emit.call_deferred("no network" if consent == "offline" else "")
	if consent == "ask":
		form_ready.emit.call_deferred()

func consentRequired() -> bool:
	return consent == "ask" and not agreed

func canRequest() -> bool:
	return consent == "ok" or agreed

func showForm() -> bool:
	calls.append(["form"])
	if auto:
		answer.call_deferred(true)
	return true

func answer(yes: bool) -> void:
	agreed = yes
	form_closed.emit("")

func privacyRequired() -> bool:
	return consent == "ask"

func showPrivacy() -> void:
	calls.append(["privacy"])
	form_closed.emit.call_deferred("")

func start(a: String, r: String) -> void:
	calls.append(["start", a, r])
	started.emit.call_deferred("")

func mute(b: bool) -> void:
	calls.append(["mute", b])

func load(k: String, u: String) -> void:
	calls.append(["load", k, u])
	if net:
		ready_[k] = true
		loaded.emit.call_deferred(k)
	else:
		load_failed.emit.call_deferred(k, "no network")

func isReady(k: String) -> bool:
	return ready_[k] and canRequest()

func show(k: String) -> void:
	calls.append(["show", k])
	ready_[k] = false
	if outcome == "fail":
		show_failed.emit.call_deferred(k, "broken")
		return
	if outcome == "hang":
		return
	opened.emit(k)
	if not auto:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if film:
		await _card(tree, k)
	else:
		await tree.create_timer(.2).timeout
	if k == "rewarded" and outcome == "earn":
		earned.emit()
	closed.emit(k)
	if k == "rewarded" and outcome == "late":
		await tree.create_timer(.1).timeout
		earned.emit()

func _card(tree: SceneTree, k: String) -> void:
	var c := CanvasLayer.new()
	c.layer = 90
	var r := ColorRect.new()
	r.color = Color(.12, .13, .16)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(r)
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 54)
	c.add_child(l)
	tree.root.add_child(c)
	for i in [3, 2, 1]:
		l.text = "Stand-in for a Google %s ad\n\n(real ads need a phone)\n\n%d" % [k, i]
		await tree.create_timer(.8).timeout
	c.queue_free()
