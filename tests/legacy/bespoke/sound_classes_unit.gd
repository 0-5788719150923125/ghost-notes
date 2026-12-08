extends "res://tests/unit_ok_case.gd"

## Test for the Studio's sounds as classes ([SoundClasses]): an act's sound parted by class and made class by class, each a
## generator its calls share.
##
##   a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=sound_classes_unit`)
##
## - AN ACT'S SOUND IS PARTED BY CLASS: its hits and its hand's contacts are its verb on its thing (`tap piece`), a contact of a
##   kind the set marks `own` (a slosh) its thing's own (`slosh piece`); the control: a rub, not `own`, stays in the verb's.
## - EVERY CALL OF A CLASS SHARES ITS SEED: two acts of one class made with its seed, another seed for the class re-keys every one
##   of its calls and none of another class's (the control: the slosh's keys stay).
## - A CLASS'S KNOBS ARE UNDER ITS ACT'S: its words tune each call, an act's own tune winning on the same knob; a class taken off
##   makes no windows (the control: on, it makes them).
## - KEPT BY VERSION: a class kept in a scratch library is named `{kept, v}` and read back; one put on a row as made is heard as
##   made (no plan changes), one with words is not (the control).
## - ITS WRITER IS TOLD THE SHOW'S SOUNDS: each on the episode's list but one taken off, locked unless its padlock is open, said
##   as the show's own or the writer's to use or leave.

const ROOT := "user://sound_classes_unit"


func _init() -> void:
	var was_root := Library.root
	Files.remove_tree(ROOT)
	var was_aside := KeptVersions.root_aside
	Library.root = ROOT
	Library.discard = Files.remove_tree
	KeptVersions.root_aside = ROOT
	_parted()
	_seeded()
	_tuned()
	_kept()
	_told()
	Library.root = was_root
	Library.discard = Callable()
	KeptVersions.root_aside = was_aside
	Files.remove_tree(ROOT)
	print("sound_classes_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## A sound of [param secs] seconds: a contact of each of [param kinds] (each `[kind, on]`), its lanes a steady stroke at
## [param speed], and a hit at its middle.
static func _sound(kinds: Array, secs := 2.0, speed := 0.05) -> Dictionary:
	var n := int(secs * Gesture.RATE)
	var contacts: Array = []
	for k: Variant in kinds:
		var v := PackedFloat32Array()
		var f := PackedFloat32Array()
		var x := PackedFloat32Array()
		v.resize(n)
		v.fill(speed)
		f.resize(n)
		f.fill(0.5)
		x.resize(n)
		for i in n:
			x[i] = sin(float(i) / Gesture.RATE) * 0.02
		contacts.append({"kind": String((k as Array)[0]), "on": String((k as Array)[1]), "by": "finger",
			"lanes": {"speed": v, "force": f, "x": x}})
	return {"secs": secs, "tail": 0.5, "lane_rate": float(Gesture.RATE), "contacts": contacts,
		"hits": [{"t": secs * 0.5, "on": "glass", "by": "finger", "speed": 0.3, "at": [0.0, 0.0, 0.0]}]}


func _parted() -> void:
	var parts := SoundClasses.split(_sound([["rub", "glass"], ["slosh", "glass"]]), "tap", "piece")
	var tap: Dictionary = parts.get("tap piece", {})
	var slosh: Dictionary = parts.get("slosh piece", {})
	_ok(parts.keys() == ["tap piece", "slosh piece"] and (tap.get("hits", []) as Array).size() == 1
		and (tap.get("contacts", []) as Array).size() == 1 and String(tap["contacts"][0]["kind"]) == "rub"
		and (slosh.get("hits", []) as Array).is_empty() and (slosh.get("contacts", []) as Array).size() == 1,
		"an act's sound is parted by class: its hits and rub its verb's (tap piece), its slosh its thing's own (%s)"
			% str(parts.keys()))
	_ok(SoundClasses.of_contact({"kind": "rub"}, "tap", "piece") == "tap piece"
		and SoundClasses.of_contact({"kind": "slosh"}, "tap", "piece") == "slosh piece",
		"the control: a kind the set does not mark own stays in the verb's class")


func _seeded() -> void:
	var a := SoundClasses.keyed(_sound([["rub", "glass"], ["slosh", "glass"]]), false, "tap", "piece", {})
	var b := SoundClasses.keyed(_sound([["rub", "glass"], ["slosh", "glass"]], 2.0, 0.08), false, "tap", "piece", {})
	var seed_tap := SoundClasses.seed_of("tap piece")
	var voices := PackedInt32Array()
	var specs_a: Dictionary = a["specs"]
	var specs_b: Dictionary = b["specs"]
	for k: String in (a["keys"] as PackedStringArray) + (b["keys"] as PackedStringArray):
		voices.append(int((specs_a.get(k, specs_b.get(k)) as Dictionary)["voice"]))
	_ok(a["classes"] == PackedStringArray(["tap piece", "slosh piece"]) and a["keys"][0] != b["keys"][0]
		and voices[0] == seed_tap and voices[2] == seed_tap,
		"two acts calling tap piece are each its seed (%d), each its own motion" % seed_tap)
	var other := {"tap piece": {"words": "", "seed": seed_tap + 1, "tune": {}, "off": false}}
	var c := SoundClasses.keyed(_sound([["rub", "glass"], ["slosh", "glass"]]), false, "tap", "piece", other)
	_ok(c["keys"][0] != a["keys"][0] and c["keys"][1] == a["keys"][1],
		"another seed for tap piece re-keys its call, and the control - the slosh's - stays")


func _tuned() -> void:
	var classes := SoundClasses.resolve({"slosh piece": {"words": "slosh level -6 dB, slosh bloops 2", "seed": 5}})
	var s := _sound([["rub", "glass"], ["slosh", "glass"]])
	var a := SoundClasses.keyed(s, false, "tap", "piece", classes)
	var slosh_spec: Dictionary = a["specs"][a["keys"][1]]
	s["tune"] = {"slosh": {"level": -12.0}}
	var b := SoundClasses.keyed(s, false, "tap", "piece", classes)
	var told: Dictionary = (b["specs"][b["keys"][1]] as Dictionary)["tune"]
	_ok(slosh_spec.get("tune") == {"slosh": {"level": -6.0, "bloops": 2.0}} and int(slosh_spec["voice"]) == 5
		and told == {"slosh": {"level": -12.0, "bloops": 2.0}},
		"a class's knobs tune each call, its act's own winning on the same knob (%s, %s)" % [str(slosh_spec.get("tune")), told])
	var off := SoundClasses.keyed(s, false, "tap", "piece", SoundClasses.resolve({"slosh piece": {"off": true}}))
	_ok(off["classes"] == PackedStringArray(["tap piece"]) and (a["classes"] as PackedStringArray).size() == 2,
		"a class taken off makes no windows (the control: on, it makes them)")


func _kept() -> void:
	var ref := SoundClasses.refer("tap piece", {"words": "hit ring 2", "seed": 41}, "refined")
	var back := SoundClasses.resolve({"tap piece": ref})
	_ok(Library.is_ref(ref) and String(ref["kept"]) == "tap piece" and String(back["tap piece"]["words"]) == "hit ring 2"
		and int(back["tap piece"]["seed"]) == 41 and back["tap piece"]["tune"] == {"hit": {"ring": 2.0}},
		"a class kept in the library is named by version and read back (%s)" % str(ref))
	var made := SoundClasses.refer("rub fur", SoundClasses.made("rub fur"), "as made")
	_ok(Library.is_ref(made) and SoundClasses.heard_of({"rub fur": made}).is_empty()
		and SoundClasses.heard_of({"tap piece": ref}).has("tap piece"),
		"a class put on a row as made is heard as made, and the control - one with words - is not")
	_ok(SoundClasses.is_off({"a": {"off": true}}, "a") and not SoundClasses.is_off({"a": ref}, "a"),
		"a class taken off is off, a kept one is not")


func _told() -> void:
	var own := {"rows": {"hands.sounds": {"tap piece": {"words": "", "seed": 1}, "slosh piece": {"words": "", "seed": 2},
		"rub fur": {"off": true}}}, "unlocked": ["sound:slosh piece"]}
	var told := HandsPart.sounds_told(own)
	_ok(told == [{"name": "tap piece", "locked": true}, {"name": "slosh piece", "locked": false}],
		"the writer is told each sound on the list, locked unless opened, none taken off (%s)" % str(told))
	var said := Rules.say("table/studio.reader", {"vocabulary": "", "sounds": told, "has_sounds": true})
	var none := Rules.say("table/studio.reader", {"vocabulary": "", "sounds": [], "has_sounds": false})
	_ok(said.contains("tap piece: the show's own") and said.contains("slosh piece: yours to use or leave")
		and not none.contains("THE SHOW'S SOUNDS"),
		"each is said as the show's own or the writer's to use or leave (the control: no list, no words of it)")
