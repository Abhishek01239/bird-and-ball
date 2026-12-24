extends Node
## When an ad may be shown, and what the player gets for it. The Android side (addons/frost_ads) only does what it is told.
## Rules: never during a ride, never at launch or on leaving, nothing before Google's consent SDK allows it,
## a reward only after the SDK reports it as earned, and without network or ads the game is simply the game.
const REWARDED := "rewarded"
const INTERSTITIAL := "interstitial"
const TEST := {rewarded = "ca-app-pub-3940256099942544/5224354917", interstitial = "ca-app-pub-3940256099942544/1033173712"} ## Google's public test units
const TEST_PUB := "3940256099942544"

const FIRST := 4 ## finished runs before a new player sees the first interstitial
const EVERY := 3 ## runs from one interstitial to the next
const GAP := 180. ## seconds since any full-screen ad, chosen or not
const WARM := 120. ## seconds since the game was opened
const SHORT := 20. ## a ride shorter than this is not followed by an ad
const SESSION := 5
const DAY := 12
const BONUS := 100 ## ducks for an optional ad in the goals screen
const BONUS_DAY := 5
const WAIT := 10. ## seconds an ad may take to appear before the game goes on without it

var cfg := ConfigFile.new()
var B: Object = null ## the Android plugin, or a stand-in during tests
var test := true ## test ads
var calm := Callable() ## true while the player is in a menu: consent form allowed
var idle := Callable() ## true while no ride is running: loading allowed
var on := false ## the SDK has started
var starting := false
var asked := false
var ask_at := 0. ## when to look up consent
var tries := 0
var form := false ## Google's consent form is waiting to be shown
var form_open := false
var skew := 0. ## tests move the clock with this
var born := 0. ## when this session began
var last := -1e9 ## last full-screen ad
var runs := 0 ## finished since the last interstitial
var shown := 0
var load_t := {rewarded = -1e9, interstitial = -1e9} ## loading since
var loading := {rewarded = false, interstitial = false}
var retry := {rewarded = 0., interstitial = 0.}
var fails := {rewarded = 0, interstitial = 0}
var job := {} ## the ad on the screen
var poll := 0.

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	cfg.load("res://release.cfg")
	test = OS.is_debug_build() or OS.has_feature("test_ads")
	born = now()

func now() -> float:
	return Time.get_ticks_msec() / 1000. + skew

## called once the first menu is up
func boot() -> void:
	if B:
		return
	var a := OS.get_cmdline_user_args()
	if "--fakeads" in a:
		use(load("res://tests/fake_ads.gd").new())
	elif not "--qa" in a and Engine.has_singleton("FrostAds"):
		use(Engine.get_singleton("FrostAds"))

func use(b: Object) -> void:
	B = b
	if b == null:
		return
	b.connect("consent_updated", func(e: String) -> void:
		_log("consent", e)
		_again(e))
	b.connect("form_ready", func() -> void: form = true)
	b.connect("form_closed", func(e: String) -> void:
		form_open = false
		_log("form", e)
		_again(e))
	b.connect("started", func(e: String) -> void:
		starting = false
		on = e == ""
		_log("start", e))
	b.connect("loaded", func(k: String) -> void:
		loading[k] = false
		fails[k] = 0)
	b.connect("load_failed", func(k: String, e: String) -> void:
		loading[k] = false
		retry[k] = now() + minf(20. * pow(2., fails[k]), 300.)
		fails[k] += 1
		_log("load " + k, e))
	b.connect("opened", func(k: String) -> void:
		if job.get("kind", "") == k:
			job.open = true
			AudioServer.set_bus_mute(0, true))
	b.connect("earned", _earned)
	b.connect("closed", func(k: String) -> void:
		if job.get("kind", "") == k:
			job.end = .4) # the report that a reward was earned may come just after
	b.connect("show_failed", func(k: String, e: String) -> void:
		_log("show " + k, e)
		if job.get("kind", "") == k:
			_finish())

## the lookup or the form did not get through: try again later, a few times
func _again(e: String) -> void:
	if e != "" and tries < 4 and not B.canRequest():
		tries += 1
		asked = false
		ask_at = now() + 30. * pow(2., tries)

func _log(what: String, e: String) -> void:
	if e != "" and test:
		print("ads: %s: %s" % [what, e])

# ---- who is playing

func mode() -> String:
	return cfg.get_value("audience", "mode", "")

## "child", "teen", "adult", or "" while unknown. Unknown is never treated as adult in a store build.
func age() -> String:
	match mode():
		"children":
			return "child"
		"teens": # some players may be under the age of consent, which differs by country: Google's form handles the rest
			return "adult"
		"adults":
			return "adult"
		"mixed":
			return Save.d.age
	return cfg.get_value("test", "act_as", "child") if test else ""

func needs_age() -> bool:
	return B != null and mode() == "mixed" and Save.d.age == ""

## only the band is kept, never the year. A birthday later this year counts as not reached yet.
func set_year(y: int) -> void:
	var n: int = Time.get_date_dict_from_system().year - y - 1
	Save.d.age = "child" if n < 13 else ("teen" if n < 18 else "adult")
	Save.save()

func unit(k: String) -> String:
	if test:
		return TEST[k]
	var s: String = cfg.get_value("admob", k, "")
	return s if RegEx.create_from_string("^ca-app-pub-\\d{16}/\\d{10}$").search(s) and not TEST_PUB in s else ""

func has_app() -> bool:
	var s: String = cfg.get_value("admob", "app_id", "")
	return test or (RegEx.create_from_string("^ca-app-pub-\\d{16}~\\d{10}$").search(s) != null and not TEST_PUB in s)

## may this player be shown ads at all?
func allowed() -> bool:
	if B == null or not has_app():
		return false
	match age():
		"":
			return false
		"child":
			return test or cfg.get_value("audience", "families_sdk_verified", false) == true
	return true

# ---- consent and loading

func _process(dt: float) -> void:
	if B == null:
		return
	if not job.is_empty():
		var d := minf(dt, .1) # the game sleeps while an ad covers it; only time spent awake counts
		if job.has("end"):
			job.end -= d
			if job.end <= 0.:
				_finish()
		elif not job.open:
			job.t += d
			if job.t > WAIT:
				_finish()
		return
	poll -= dt
	if poll > 0.:
		return
	poll = .5
	if not allowed():
		return
	if not asked and now() >= ask_at:
		asked = true
		B.gather(age() != "adult", int(cfg.get_value("test", "geography", 0)) if test else 0, String(cfg.get_value("test", "device", "")) if test else "")
		return
	if form and not form_open and calm.is_valid() and calm.call():
		form = false
		form_open = B.showForm()
	if not on:
		if not starting and not form_open and B.canRequest():
			starting = true
			B.start(age(), cfg.get_value("audience", "max_ad_rating", "G"))
		return
	if idle.is_valid() and not idle.call():
		return # fetching an ad costs frames: not during a ride
	_fetch(REWARDED)
	if age() != "child" and Save.d.runs >= FIRST - 1 and shown < SESSION and _today().n < DAY:
		_fetch(INTERSTITIAL)

func _fetch(k: String) -> void:
	if loading[k] and now() - load_t[k] > 90.:
		loading[k] = false
	if loading[k] or now() < retry[k] or unit(k) == "" or not B.canRequest() or B.isReady(k):
		return
	loading[k] = true
	load_t[k] = now()
	B.load(k, unit(k))

func _today() -> Dictionary:
	var day := Time.get_date_string_from_system()
	if Save.d.ads.get("day", "") != day:
		Save.d.ads = {day = day, n = 0, bonus = 0}
	return Save.d.ads

func busy() -> bool:
	return not job.is_empty()

# ---- showing

func _ready_for(k: String) -> bool:
	return B != null and on and not busy() and not form_open and allowed() and B.canRequest() and B.isReady(k)

func can_reward() -> bool:
	return _ready_for(REWARDED)

func bonus_left() -> int:
	return maxi(0, BONUS_DAY - int(_today().bonus))

## earned runs at once when the SDK confirms the reward, done(earned) when the player is back
func reward(earned: Callable, done: Callable) -> bool:
	if not can_reward():
		return false
	_show(REWARDED, earned, done)
	return true

## a run has ended: is it time for an interstitial?
func due(secs: float, best: bool) -> bool:
	runs += 1
	return secs >= SHORT and not best and runs >= EVERY and Save.d.runs >= FIRST and shown < SESSION and int(_today().n) < DAY \
		and now() - born >= WARM and now() - last >= GAP and age() != "child" and _ready_for(INTERSTITIAL)

func interstitial(done: Callable) -> void:
	if not _ready_for(INTERSTITIAL):
		done.call(false)
		return
	_show(INTERSTITIAL, Callable(), done)

func _show(k: String, earned: Callable, done: Callable) -> void:
	job = {kind = k, earned = earned, done = done, got = false, open = false, t = 0.}
	B.mute(Save.d.music < .01 and Save.d.sfx < .01) # a silent game gets silent ads
	B.show(k)

func _earned() -> void:
	if job.get("kind", "") != REWARDED or job.got:
		return
	job.got = true
	if job.earned.is_valid():
		job.earned.call()

func _finish() -> void:
	var j := job
	job = {}
	AudioServer.set_bus_mute(0, false)
	if j.open:
		last = now()
		if j.kind == INTERSTITIAL:
			runs = 0
			shown += 1
			_today().n = int(_today().n) + 1
			Save.save()
	j.done.call(j.got if j.kind == REWARDED else j.open)

func count_bonus() -> void:
	_today().bonus = int(_today().bonus) + 1

# ---- privacy

func policy_url() -> String:
	var s: String = cfg.get_value("privacy", "policy_url", "")
	return s if s.begins_with("https://") else ""

func can_choose() -> bool:
	return B != null and not form_open and B.privacyRequired()

func choose() -> void:
	if can_choose():
		form_open = true
		B.showPrivacy()

## after the player's data was deleted: no ads until the next start, when age and consent are looked at afresh
func forget() -> void:
	if B:
		for s in B.get_signal_list():
			for c in B.get_signal_connection_list(s.name):
				if c.callable.get_object() == self:
					B.disconnect(s.name, c.callable)
	B = null
	on = false
	form = false
	form_open = false
