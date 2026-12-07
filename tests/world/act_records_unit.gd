extends "res://tests/unit_ok_case.gd"

## act_records_unit - acts are records ([Act], [ActTrack], [ActCue]) from where they enter ([method Motions.sanitize_acts]):
##
## - A MISSPELLED FIELD IS SAID WHERE IT ENTERS: a track's `betwen` and an act's `lenght` are each noted, naming the field and the
##   fields there are, and left out; the rest of the act is taken (CONTROL: the same act spelled right is taken with no note, its
##   `between` and `length` as written).
## - A TRACK READS BACK AS IT WAS MADE SAFE: each law's canonical form ([method Motions.sanitize_law]) made a record ([method
##   ActTrack.of]) and written out again ([method ActTrack.to_dict]) is the same form, the work's side keys with it.
## - A FIELD THAT IS NONE OF A TRACK'S IS AN ERROR AS IT IS READ: [method ActTrack.of] names it (`## script errors: 1`).
## - A COPY IS ITS OWN: an act's copy writes out as the act does, the work's fields with it, and has tracks of its own: a field
##   changed on one is not changed on the other.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=act_records_unit`)
## script errors: 1

func _init() -> void:
	print("-- a misspelled field")
	var right := {"acts": [{"name": "lift cup", "beat": 1, "length": 4.0,
		"tracks": [{"law": "carry", "thing": "cup", "between": [0.2, 0.8], "by": [0, 10, 0]}]}]}
	var notes := PackedStringArray()
	var acts := Motions.sanitize_acts(right, 2, notes)
	_ok(acts.size() == 1 and notes.is_empty(), "CONTROL: spelled right, the act is taken with no note: %s" % ", ".join(notes))
	if acts.size() == 1:
		var tr := acts[0].tracks[0]
		_ok(tr.has_between and tr.between.is_equal_approx(Vector2(0.2, 0.8)) and is_equal_approx(acts[0].length, 4.0),
			"...its between %s and length %.1f as written" % [tr.between, acts[0].length])
	var wrong := {"acts": [{"name": "lift cup", "beat": 1, "lenght": 4.0,
		"tracks": [{"law": "carry", "thing": "cup", "betwen": [0.2, 0.8], "by": [0, 10, 0]}]}]}
	notes = PackedStringArray()
	acts = Motions.sanitize_acts(wrong, 2, notes)
	var said := "\n".join(notes)
	_ok(said.contains("`betwen`") and said.contains("carry") and said.contains("between"),
		"a track's `betwen` is said, naming its law and the field it has: %s" % said)
	_ok(said.contains("`lenght`") and said.contains("length"), "an act's `lenght` is said, naming the field it has")
	_ok(acts.size() == 1 and acts[0].tracks.size() == 1 and acts[0].tracks[0].between == Vector2(0.0, 1.0)
		and is_equal_approx(acts[0].length, 6.0) and acts[0].tracks[0].by == Vector3(0, 10, 0),
		"...and each is left out, the act taken with its own between and length, the rest as written")

	print("-- a track reads back as it was made safe")
	var laws := [
		{"law": "carry", "thing": "cup", "by": [0, 10, 0], "lift": 4.0},
		{"law": "turn", "thing": "lid", "by": [0, 90, 0], "jitter": 0.2, "jitter_rate": 1.5},
		{"law": "path", "thing": "cup", "keys": [{"at": 0.0}, {"at": 1.0, "by": [5, 0, 0]}]},
		{"law": "circle", "thing": "spoon", "around": "cup", "radius": [3, 2], "period": 2.0},
		{"law": "to", "thing": "lamp", "state": "glow", "value": 0.5},
	]
	for raw: Variant in laws:
		var made := Motions.sanitize_law(raw as Dictionary, PackedStringArray())
		if made.is_empty():
			_ok(false, "%s is made safe" % (raw as Dictionary)["law"])
			continue
		made["_ch"] = "t0:pose"
		made["_ti"] = 0
		var back := ActTrack.of(made).to_dict()
		_ok(var_to_str(back) == var_to_str(made), "%s: %s" % [made["law"], "the same" if var_to_str(back) == var_to_str(made)
			else "%s became %s" % [var_to_str(made), var_to_str(back)]])

	print("-- a field that is none of a track's")
	var odd := ActTrack.of({"law": "carry", "thing": "cup", "nonsense": 1})
	_ok(odd.thing == "cup", "the rest is read (and the error said above)")

	print("-- a copy is its own")
	acts = Motions.sanitize_acts(right, 2)
	if acts.size() == 1:
		acts[0].tracks[0].ch = "t0:pose"
		acts[0].tracks[0].ti = 0
		acts[0].tracks[0].keep_hand(7)
		var c := acts[0].copy()
		_ok(var_to_str(c.tracks[0].to_dict()) == var_to_str(acts[0].tracks[0].to_dict()) and c.tracks[0].hand_seed == 7,
			"a copy writes out as the act it was made from, the work's fields with it: %s" % var_to_str(c.tracks[0].to_dict()))
		c.tracks[0].thing = "saucer"
		c.length = 9.0
		_ok(acts[0].tracks[0].thing == "cup" and is_equal_approx(acts[0].length, 4.0) and c.tracks.size() == 1
			and not is_same(c.tracks[0], acts[0].tracks[0]), "a copy's track and length changed leave the act's as they were")
	quit(1 if _fails > 0 else 0)
