extends Node
## Persistent profile (user://profile.json) with an atomic write and a backup copy.
const PATH := "user://profile.json"
const ACH := [["first_km", "First Kilometre", "Travel 1 km in a run", 50], ["ten_k", "Long Hauler", "Travel 5 km in a run", 300], ["rider", "Creature Surfer", "Ride 5 creatures", 150], ["zoo", "Naturalist", "Discover 8 creatures", 200], ["biomes", "Dimension Hopper", "Visit every dimension", 250], ["storm", "Unshaken", "Survive 25 events", 200], ["speed", "Terminal Velocity", "Reach 180 km/h", 150], ["rich", "Shard Baron", "Collect 2,000 shards in total", 200]]
var d := {best = 0., total = 0., time = 0., best_time = 0., score = 0, top_speed = 0., shards = 0, earned = 0, runs = 0, chars = ["nova"], boards = ["glacier"], char = 0, board = 0, creatures = {}, biomes = [], ach = [], events = 0, rides = 0, trains = 0, music = .7, sfx = .9, quality = -1, sens = 1., buttons = false, vibrate = true, tutorial = false}

func _init() -> void:
	for p in [PATH, PATH + ".bak"]:
		if FileAccess.file_exists(p):
			var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
			if j is Dictionary:
				d.merge(j, true)
				d.char = clampi(int(d.char), 0, 4)
				d.board = clampi(int(d.board), 0, 5)
				break

func save() -> void:
	if OS.has_feature("qa") or "--qa" in OS.get_cmdline_user_args():
		return
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d))
	f.close()
	var dir := DirAccess.open("user://")
	if dir.file_exists("profile.json"):
		dir.rename("profile.json", "profile.json.bak")
	dir.rename("profile.json.tmp", "profile.json")

func discover(k: String) -> bool:
	if k == "rider":
		return false
	var fresh: bool = not d.creatures.has(k)
	d.creatures[k] = int(d.creatures.get(k, 0)) + 1
	return fresh

func bump(k: String) -> void:
	d[k] = int(d.get(k, 0)) + 1

func visit(b: int) -> void:
	if not d.biomes.any(func(x): return int(x) == b):
		d.biomes.append(b)

func check(dist: float, kmh: float) -> Array:
	var ok := {first_km = dist >= 1000., ten_k = dist >= 5000., rider = d.rides >= 5, zoo = d.creatures.size() >= 8, biomes = d.biomes.size() >= Biomes.COUNT, storm = d.events >= 25, speed = kmh >= 180., rich = d.earned >= 2000}
	var out := []
	for a in ACH:
		if ok[a[0]] and not d.ach.has(a[0]):
			d.ach.append(a[0])
			d.shards += a[3]
			out.append(a)
	return out
