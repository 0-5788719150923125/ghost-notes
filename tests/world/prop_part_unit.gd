extends "res://tests/unit_ok_case.gd"

## prop_part_unit - a prop's parts are records as they are built ([PropPart], [method Props.build]):
##
## - A PART MADE SAFE READS AS WRITTEN: every shape's own fields ([method Props._sanitize_part]) made a record ([method
##   PropPart.of]) read back the same (CONTROL: written out again, [method PropPart.to_dict], it is the dictionary it was made
##   from, field for field, where that differs from a new part).
## - A GROUP'S PARTS ARE RECORDS: a group's `parts` are parts, nested as written.
## - A FIELD THAT IS NONE OF A PART'S IS AN ERROR AS IT IS READ: [method PropPart.of] names it (`## script errors: 1`).
## - A COPY IS ITS OWN: a field changed on a copy leaves the part as it was.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=prop_part_unit`)
## script errors: 1

func _init() -> void:
	print("-- a part made safe reads as written")
	var mats := {"wood": Props.sanitize_material({"kind": "wood"}, "#8a6a3a")}
	var raw := [
		{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 8]], "material": "wood", "lobes": 6},
		{"shape": "box", "size": [6, 3, 4], "material": "wood", "at": [1, 2, 3], "turn": 30},
		{"shape": "sheet", "outline": "leaf", "size": [3, 6], "material": "wood", "bend": 0.2},
		{"shape": "strand", "kind": "rope", "lay": "coil", "length": 80, "material": "wood"},
		{"shape": "face", "size": [10, 7], "text": "Ox", "material": "wood", "lit": 0.5},
		{"shape": "box", "size": [2, 2, 2], "material": "wood", "wick": true, "flame": 3.0},
	]
	for r: Variant in raw:
		var safe := Props._sanitize_part(r as Dictionary, mats, [])
		var p := PropPart.of(safe)
		var back := p.to_dict()
		var plain := PropPart.new()
		var same := true
		for k: Variant in safe:
			if typeof(safe[k]) != typeof(plain.get(String(k))) and plain.get(String(k)) != null:
				continue
			if safe[k] != plain.get(String(k)) and (not back.has(k) or var_to_str(back[k]) != var_to_str(safe[k])):
				same = false
				print("    %s: %s became %s" % [k, var_to_str(safe[k]), var_to_str(back.get(k))])
		_ok(same and p.shape == String(safe["shape"]) and p.material == "wood",
			"%s: read back as it was made safe" % String(safe["shape"]))
	var box := PropPart.of(Props._sanitize_part(raw[1] as Dictionary, mats, []))
	_ok(box.size == Vector3(6, 3, 4) and box.at == Vector3(1, 2, 3) and box.turn == Vector3(0, 30, 0),
		"a box's size, place and turn are its fields: %s %s %s" % [box.size, box.at, box.turn])
	var lit := PropPart.of(Props._sanitize_part(raw[5] as Dictionary, mats, []))
	_ok(lit.wick and lit.wicks == 1 and is_equal_approx(float(lit.flame), 3.0) and PropPart.new().flame == null,
		"a flame's height is written where written, and none on a new part")

	print("-- a group's parts are records")
	var group := PropPart.of({"parts": [{"shape": "box"}, {"parts": [{"shape": "ball"}]}], "at": Vector3.ONE})
	_ok(group.is_group() and group.parts.size() == 2 and group.parts[1].is_group() and group.parts[1].parts[0].shape == "ball",
		"a group's parts are parts, nested as written")
	_ok(not PropPart.of({"shape": "box"}).is_group(), "CONTROL: a part with no parts is no group")

	print("-- a field that is none of a part's")
	var odd := PropPart.of({"shape": "box", "nonsense": 1})
	_ok(odd.shape == "box", "the rest is read (and the error said above)")

	print("-- a copy is its own")
	var c := box.copy()
	c.size = Vector3(1, 1, 1)
	c.material = "iron"
	_ok(box.size == Vector3(6, 3, 4) and box.material == "wood" and c.size == Vector3(1, 1, 1),
		"a copy's size and material changed leave the part as it was")
	quit(1 if _fails > 0 else 0)
