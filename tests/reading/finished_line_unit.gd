extends "res://tests/unit_ok_case.gd"

## finished_line_unit - a line put on its notes once ([FinishedLine]), in a cache of its own:
##
## - said again from the same take it is the one kept, sound and word times, and nothing is added (control: it was tuned: the
##   take moved, and its words with it);
## - its word put on other notes, its take another, or its rate: each is finished anew;
## - a line that is not sung is never kept, nor one whose take is not.

const ROOT := "user://finished_line_unit"
const RATE := 16000


func _init() -> void:
	var was := TakeCache.root
	TakeCache.root = ROOT
	Files.remove_tree(ROOT)
	FinishedLine.keeps = func() -> bool: return true
	var s := {"double": 0.0, "actor": "", "gaps": ""}
	var sung := _act()
	var first := _said(s, sung, "a")
	_ok(first[0] != _tone() and JSON.stringify(first[2]) != JSON.stringify(_spans()), "CONTROL: %s moved the take and its words"
		% sung)
	_ok(_kept() == 1, "it is kept: %d" % _kept())
	var wav := String(TakeCache.find(DirAccess.get_files_at(ROOT)[0].get_basename())["wav"])
	var at := FileAccess.get_modified_time(wav)
	var again := _said(s, sung, "a")
	_ok(again[0] == first[0] and JSON.stringify(again[2]) == JSON.stringify(first[2]) and _kept() == 1
		and FileAccess.get_modified_time(wav) == at, "the same line again is the one kept")
	_said(s, sung, "b")
	_ok(_kept() == 2, "of another take, another: %d" % _kept())
	_said(s, "", "c")
	_ok(_kept() == 2, "CONTROL: one not sung is not kept")
	_said(s, sung, "")
	_ok(_kept() == 2, "...nor one whose take is not")
	FinishedLine.keeps = func() -> bool: return false
	_said(s, sung, "d")
	_ok(_kept() == 2, "...nor any where nothing may be written")
	FinishedLine.keeps = Callable()
	Files.remove_tree(ROOT)
	TakeCache.root = was
	print("finished_line_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


# An act that puts a word on notes, as data/delivery/acts.json has them.
func _act() -> String:
	for k: String in DeliveryBank.ACTS:
		if (DeliveryBank.ACTS[k] as Dictionary).has("notes") \
			and not bool((DeliveryBank.ACTS[k] as Dictionary).get("machine", false)):
			return k
	return ""


func _tone() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(RATE * 3 / 2)
	for i in out.size():
		out[i] = 0.3 * (sin(TAU * 130.0 * i / RATE) + 0.4 * sin(TAU * 260.0 * i / RATE))
	return out


func _spans() -> Array:
	return [{"index": 0, "t0": 0.1, "t1": 0.5}, {"index": 1, "t0": 0.6, "t1": 1.3}]


func _said(s: Dictionary, act: String, key: String) -> Array:
	var got := [_tone(), PackedFloat32Array()]
	var spans := _spans()
	FinishedLine.said(got, RATE, s, {"tokens": [{"text": "harmonize", "acts": [[act, 1.0]] if not act.is_empty() else []},
		{"text": "now"}]}, spans, [], key)
	return [got[0], got[1], spans]


func _kept() -> int:
	return (DirAccess.get_files_at(ROOT) as Array).filter(func(f: String) -> bool: return f.ends_with(".wav")).size() \
		if DirAccess.dir_exists_absolute(ROOT) else 0
