extends RefCounted
class_name HistoryListed

## HistoryListed - which notes and episodes a machine has now, kept in the history beside them as `listed/<machine>.json`. The
## history never forgets a thing thrown away ([History]), so a machine that has nothing but it - a phone ([LinkedNotes]) - reads
## here what still stands, in the order the desktop shows it:
##
##   {"notes": {its folder's name: the day its author last worked on it}, "episodes": {show: [[seed, title], ...]}}
##
## A day, not a moment: the list says something new only as a note is first worked on that day. Written on a worker with what else
## is kept ([method of_world]). Test: tests/note/history_listed_unit.gd.

const DIR := "listed"
const DAY := 86400

## This machine's name in the list; a test's own.
static var machine := ""


static func place() -> String:
	return "%s/%s.json" % [DIR, (OS.get_unique_id() if machine.is_empty() else machine).sha256_text().left(12)]


## This machine's list. [param days] are its notes' ([method days_of]); its episodes are read off the folder [param shows].
static func of_world(days: Dictionary, shows: String) -> PackedByteArray:
	var made := {}
	for show in DirAccess.get_directories_at(shows) if DirAccess.dir_exists_absolute(shows) else PackedStringArray():
		var all: Array = []
		for seed in DirAccess.get_directories_at(shows.path_join(show)):
			var dir := shows.path_join(show).path_join(seed)
			for file: String in ["plan.json", "direction.md"] if seed.is_valid_int() else []:
				if FileAccess.file_exists(dir.path_join(file)):
					all.append([int(seed), _title_in(dir.path_join(file)), FileAccess.get_modified_time(dir.path_join(file))])
					break
		all.sort_custom(func(a: Array, b: Array) -> bool: return int(a[2]) > int(b[2]))
		if not all.is_empty():
			made[show] = all.map(func(e: Array) -> Array: return e.slice(0, 2))
	return (JSON.stringify({"notes": days, "episodes": made}, "\t", true) + "\n").to_utf8_buffer()


static func _title_in(path: String) -> String:
	if path.get_extension() != "json":
		return ""
	var plan: Variant = Files.held(path, _plan_title)
	return String(plan) if plan is String else ""


static func _plan_title(path: String) -> String:
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return str((plan as Dictionary).get("episode_title", "")) if plan is Dictionary else ""


## Each of [param notes] (path -> its folder's name) with the day it was last worked on, by its folder's name. On the app's
## thread.
static func days_of(notes: Dictionary) -> Dictionary:
	var out := {}
	for path: String in notes:
		out[notes[path]] = floori(NoteStore.placed_at(path) / float(DAY))
	return out


## Several machines' lists ([param texts]) as one, the newest day of each note: `{notes, episodes}`.
static func joined(texts: Array) -> Dictionary:
	var notes := {}
	var episodes := {}
	for t: Variant in texts:
		var one: Variant = JSON.parse_string(String(t))
		if not (one is Dictionary):
			continue
		var days: Variant = (one as Dictionary).get("notes")
		for key: String in days if days is Dictionary else {}:
			notes[key] = maxi(int(days[key]), int(notes.get(key, 0)))
		var shows: Variant = (one as Dictionary).get("episodes")
		for show: String in shows if shows is Dictionary else {}:
			var all: Array = episodes.get_or_add(show, [])
			for e: Variant in shows[show] if shows[show] is Array else []:
				if e is Array and (e as Array).size() == 2 and not all.any(func(h: Array) -> bool: return int(h[0]) == int(e[0])):
					all.append([int(e[0]), String(e[1])])
	return {"notes": notes, "episodes": episodes}
