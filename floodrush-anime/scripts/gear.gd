class_name Gear
## What ducks are for: lasting upgrades, what each rider is good at, and the price of a second chance.
const UP := {
	magnet = ["Longer magnet", [100, 200, 350, 550, 800]],
	boost = ["Stronger boost", [120, 240, 400, 600, 900]],
	shield = ["Starting shield", [700]],
	chamber = ["Fourth air chamber", [1500]]}
const SKILL := [ ## same order as RiderModel.CHARS
	["Quick paddler", "Steers faster"],
	["Spring legs", "Hops higher"],
	["Lucky charm", "Power-ups last 25% longer"],
	["Born swimmer", "Boost lasts longer"],
	["Light fingers", "Every fifth duck counts twice"]]
enum { OTTER, FROG, PANDA, SEAL, RACCOON }
const HOP := 6.9

static func lvl(k: String) -> int:
	return clampi(int(Save.d.up.get(k, 0)), 0, top(k))

static func top(k: String) -> int:
	return (UP[k][1] as Array).size()

## ducks for the next level, 0 when there is none
static func price(k: String) -> int:
	return UP[k][1][lvl(k)] if lvl(k) < top(k) else 0

static func buy(k: String) -> bool:
	var c := price(k)
	if c == 0 or Save.d.ducks < c:
		return false
	Save.d.ducks -= c
	Save.d.up[k] = lvl(k) + 1
	Save.save()
	return true

## seconds a pick-up lasts for this rider
static func lasts(k: String, who: int) -> float:
	return (Powers.TIME[k] + (1.5 * lvl("magnet") if k == "magnet" else 0.)) * (1.25 if who == PANDA else 1.)

## seconds a full boost lasts
static func burn(who: int, l := -1) -> float:
	return (3. + .5 * (lvl("boost") if l < 0 else l)) * (1.4 if who == SEAL else 1.)

static func text(k: String) -> String:
	var l := lvl(k)
	var more := l < top(k)
	match k:
		"magnet":
			return _step(11. + 1.5 * l, 1.5 if more else 0., "s of pull")
		"boost":
			return _step(burn(-1, l), .5 if more else 0., "s on a full tank")
		"shield":
			return "Every run starts in a bubble"
	return "Survive one more crash"

static func _step(a: float, d: float, unit: String) -> String:
	return ("%s to %s %s" % [_n(a), _n(a + d), unit]) if d > 0. else "%s %s" % [_n(a), unit]

static func _n(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v

static func fit(P: PlayerTube, who: int) -> void:
	P.agile = 1.3 if who == OTTER else 1.
	P.leap = HOP * (1.13 if who == FROG else 1.)
	P.burn = 1. / burn(who)
	P.push = 9. + .4 * lvl("boost")
	P.full = 3 + lvl("chamber")

## a second chance gets dearer the further the run has come
static func rescue(dist: float) -> int:
	return mini(100 + 50 * int(dist / 1000.), 500)
