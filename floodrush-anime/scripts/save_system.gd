extends Node
## Persistent profile (user://profile.json), written atomically with a backup copy.
const PATH := "user://profile.json"
const FRESH := {best = 0., ducks = 0, earned = 0, runs = 0, total = 0., chars = [5, 0], tubes = [0], char = 5, tube = 0, quality = -1, learned = -1, cap = -1, cap_run = 0, music = .7, sfx = .9, sens = 1., buttons = false, shake = true, haptic = true, seen = false, fast = false, world = 0, beasts = [], rides = 0, goals = {}, streak = 0, gift = "", bosses = 0, up = {}, ads = {}, age = ""}
var d := FRESH.duplicate(true)

func _init() -> void:
	for p in [PATH, PATH + ".bak"]:
		if FileAccess.file_exists(p):
			var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
			if j is Dictionary:
				for k in j:
					if d.has(k) and typeof(j[k]) == (TYPE_FLOAT if d[k] is int else typeof(d[k])):
						d[k] = int(j[k]) if d[k] is int else j[k]
				for k in ["chars", "tubes"]:
					var a := []
					for q in d[k]:
						a.append(int(q))
					d[k] = a
				break

func save() -> void:
	if "--qa" in OS.get_cmdline_user_args():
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

## everything the game has stored about the player on this phone
func wipe() -> void:
	d = FRESH.duplicate(true)
	if "--qa" in OS.get_cmdline_user_args():
		return
	for p in [PATH, PATH + ".bak", PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
