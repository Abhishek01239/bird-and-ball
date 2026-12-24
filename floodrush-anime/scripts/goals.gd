class_name Goals
## Three goals a day and a gift for every day in a row. Lives in the saved profile; works offline from the device's date.
const POOL := {
	ducks = ["Collect %s ducks", [150, 400, 900]],
	dist = ["Ride %s m in total", [2000, 5000, 10000]],
	far = ["Ride %s m in one run", [800, 1800, 3500]],
	golden = ["Find %s golden ducks", [2, 5, 10]],
	air = ["Make %s big jumps", [3, 8, 15]],
	ride = ["Ride creatures %s times", [1, 3, 5]],
	escape = ["Escape %s disasters", [1, 2, 4]],
	power = ["Pick up %s power-ups", [4, 10, 18]],
	clean = ["Ride %s m without a crash", [500, 1000, 1800]],
	boss = ["Defeat %s in a boss chase", [0, 1, 2]]}
const PAY := [80, 180, 350]
const BONUS := 200
const GIFT := [50, 80, 120, 160, 220, 300, 500]
const HIGH := ["far", "clean"] ## best single value instead of a sum
static var done := Callable() ## told about each goal as it is reached

static func today() -> String:
	return Time.get_date_string_from_system()

static func _day(s: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(s + "T00:00:00") / 86400)

static func text(g: Dictionary) -> String:
	var n := int(g.goal)
	if g.k == "boss":
		return POOL.boss[0] % ("a boss" if n == 1 else "%d bosses" % n)
	var t: String = POOL[g.k][0]
	if n == 1:
		t = {ride = "Ride %s creature", escape = "Escape %s disaster"}.get(g.k, t)
	return t % (("%d,%03d" % [n / 1000, n % 1000]) if n >= 1000 else str(n))

## new goals when the date has moved on; whatever was reached and not collected is paid out first
static func roll(day := "") -> void:
	if day == "":
		day = today()
	var D: Dictionary = Save.d.goals
	var old: String = D.get("day", "")
	if old != "" and _day(day) <= _day(old):
		return # same day, or a clock set back
	for i in (D.get("list", []) as Array).size():
		claim(i)
	var r := RandomNumberGenerator.new()
	r.seed = hash(day)
	var keys: Array[String] = []
	for k: String in POOL:
		if k != "boss":
			keys.append(k)
	var L := []
	for tier in 3:
		var i := r.randi() % (keys.size() + (2 if tier == 2 else 0))
		var k: String = "boss" if i >= keys.size() else keys.pop_at(i)
		L.append({k = k, goal = POOL[k][1][tier], have = 0., pay = PAY[tier], got = false})
	Save.d.goals = {day = day, list = L, bonus = false}

static func add(k: String, n := 1.) -> void:
	for g in Save.d.goals.get("list", []):
		if g.k == k and g.have < g.goal:
			g.have = maxf(g.have, n) if k in HIGH else g.have + n
			if g.have >= g.goal:
				g.have = g.goal
				if done.is_valid():
					done.call(g)

static func ready(g: Dictionary) -> bool:
	return g.have >= g.goal and not g.got

static func pay(n: int) -> void:
	Save.d.ducks += n
	Save.d.earned += n

## pays goal i once; the third one brings the bonus
static func claim(i: int) -> int:
	var L: Array = Save.d.goals.get("list", [])
	if i >= L.size() or not ready(L[i]):
		return 0
	L[i].got = true
	var n := int(L[i].pay)
	if not Save.d.goals.bonus and L.all(func(g: Dictionary) -> bool: return g.got):
		Save.d.goals.bonus = true
		n += BONUS
	pay(n)
	Save.save()
	return n

## which day of the streak the next gift is (0..6), and whether it can be opened now
static func gift_day(day := "") -> int:
	var t := _day(day if day != "" else today())
	return int(Save.d.streak) % 7 if Save.d.gift != "" and t - _day(Save.d.gift) <= 1 else 0

static func gift_ready(day := "") -> bool:
	return Save.d.gift == "" or _day(day if day != "" else today()) > _day(Save.d.gift)

static func gift(day := "") -> int:
	if not gift_ready(day):
		return 0
	var i := gift_day(day)
	Save.d.streak = i + 1
	Save.d.gift = day if day != "" else today()
	pay(GIFT[i])
	Save.save()
	return GIFT[i]

static func waiting() -> int:
	var n := 1 if gift_ready() else 0
	for g in Save.d.goals.get("list", []):
		n += 1 if ready(g) else 0
	return n
