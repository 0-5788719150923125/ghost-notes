extends "res://tests/unit_ok_case.gd"

## Test for what a character carries as plain shapes on its stand-in ([CarriedKit]), on the shipped rows
## (data/figures/carried.json, rules/cartoon/carried.md) and the shipped stand-in.
##
## - EVERY ROW IS DRAWN AND SAID: each has a label, a blurb, strokes, a known `fit`, bones the stand-in has, and its words for the
##   writer and the painter (rules/cartoon/carried.md `what` and `told`, by its key); the rules say no thing the data lacks
##   (CONTROL: a made-up key is in neither).
## - A KIT IS CHECKED: a known kit passes; an unknown thing, a sided thing with no side and a head it lacks are each named.
## - A KIT IS DRAWN AS WRITTEN OR NOT AT ALL: sanitized, the unknown is left out, a side and a head default, a thing twice on one
##   side is once, and no more than MOST are kept.
## - A RIGHT ONE IS THE LEFT MIRRORED: a sword at the left hip is drawn at +x and named as the thing, with no side (the builder
##   would mirror it again); at the right hip, at -x, its bones the right's (CONTROL: the left's points are at +x).
## - A KIT IS FITTED WITH THE BODY: worn and fitted to a build half again as wide, the sword at the hip is set out with the hips.
##   A stand-in's fit read back from what it was fitted at ([method StandInGuide.build_of]) fits it the same (CONTROL: none is
##   its own).
## - ITS OUTERMOST POINTS GO WITH THE POSE: a pack on the back turned with the chest half round is in front; a belt on the hips is
##   where it was (CONTROL: at rest the pack is behind).
## - A KIT IS SAID: a painter is told each thing on its side; a person reads its labels; a writer's reply is read whole or as a
##   list, and none is null; the writer is told every thing.
## - A BUILD IS READ BESIDE IT: the writer is asked how the character is built; a reply's build is read and held within reach,
##   one with none reads as none; a kept file's build is read back, and one kept before builds were read is null, so its words
##   are read again (CONTROL: words never read are null too).
##
## Run: a unit of tests/world/world_units_check.gd (`-- --only=carried_kit_unit`)


func _init() -> void:
	var rows := CarriedKit.rows()
	var stand := FigureFit.mannequin()
	var joints: Dictionary = FigureBody.rest_of(stand.get("joints", {}) as Dictionary)
	var said := {}           # a key -> the parts that say it
	var parts: Dictionary = Rules.parse(FileAccess.get_file_as_string(Rules.file_path("cartoon/carried")))["parts"]
	for part: String in ["what", "told"]:
		for piece in (parts[part] as Rules.Part).pieces if parts.has(part) else []:
			if piece.kind == Rules.IF and piece.want:
				said[piece.text] = (said.get(piece.text, []) as Array) + [part]

	# EVERY ROW IS DRAWN AND SAID
	var bad := PackedStringArray()
	for k: String in rows:
		var r: Dictionary = rows[k]
		var ok := not String(r.get("label", "")).is_empty() and not String(r.get("blurb", "")).is_empty() \
			and not (r.get("strokes", []) as Array).is_empty() and String(r.get("fit", "")) in ["body", "limb", "head"]
		for b: Variant in r.get("bones", []):
			ok = ok and joints.has(String(b))
		ok = ok and said.get(k, []) == ["what", "told"] and not Rules.say("cartoon/carried.told", {k: true}).is_empty()
		if not ok:
			bad.append(k)
	_ok(rows.size() >= 10 and bad.is_empty(), "every one of %d rows is drawn and said (bad: %s)" % [rows.size(), bad])
	var extra := PackedStringArray()
	for k: String in said:
		if not rows.has(k):
			extra.append(k)
	_ok(extra.is_empty(), "the rules say no thing the data lacks (%s)" % [extra])
	_ok(not rows.has("no_such") and not said.has("no_such") and Rules.say("cartoon/carried.told", {"no_such": true}).is_empty(),
		"CONTROL: a made-up thing is in neither, and said as nothing")

	# A KIT IS CHECKED
	var good := [{"thing": "sword_hip", "side": "left"}, {"thing": "long_back", "side": "right", "head": "axe"},
		{"thing": "belt"}]
	_ok(CarriedKit.why_not(good).is_empty(), "a known kit passes: %s" % CarriedKit.why_not(good))
	_ok(CarriedKit.why_not([{"thing": "lute"}]).contains("lute"), "an unknown thing is named")
	_ok(CarriedKit.why_not([{"thing": "sword_hip"}]).contains("side"), "a sided thing with no side is named")
	_ok(CarriedKit.why_not([{"thing": "long_back", "side": "left", "head": "trident"}]).contains("trident"),
		"a head it lacks is named")

	# A KIT IS DRAWN AS WRITTEN OR NOT AT ALL
	var s := CarriedKit.sanitized([{"thing": "lute"}, {"thing": "quiver"}, {"thing": "long_back", "side": "right"},
		{"thing": "quiver", "side": "left"}, {"thing": "belt", "side": "right"}])
	_ok(s == [{"thing": "quiver", "side": "left"}, {"thing": "long_back", "side": "right",
		"head": String((rows["long_back"]["heads"] as Dictionary).keys()[0])}, {"thing": "belt"}],
		"sanitized: unknown out, side and head defaulted, a twin once, no side on a thing with none: %s" % [s])
	var many: Array = []
	for k: String in rows:
		many.append({"thing": k, "side": "left"})
	_ok(CarriedKit.sanitized(many).size() == CarriedKit.MOST, "no more than %d kept" % CarriedKit.MOST)

	# A RIGHT ONE IS THE LEFT MIRRORED
	var left: Dictionary = CarriedKit.pieces([{"thing": "sword_hip", "side": "left"}])[0]
	var right: Dictionary = CarriedKit.pieces([{"thing": "sword_hip", "side": "right"}])[0]
	var lx := float(((left["strokes"] as Array)[0]["points"] as Array)[0][0])
	var rx := float(((right["strokes"] as Array)[0]["points"] as Array)[0][0])
	_ok(String(left["name"]) == "carried_sword_hip" and not left.has("side") and lx > 0.0,
		"CONTROL: the left one is at +x, named for the thing, no side: %s at %.1f" % [left["name"], lx])
	_ok(String(right["name"]) == "carried_sword_hip_r" and String(right.get("side", "")) == "r" and rx < 0.0
		and right["bones"] == ["hips"], "the right one is mirrored: %s at %.1f" % [right["name"], rx])
	var axe: Dictionary = CarriedKit.pieces([{"thing": "long_back", "side": "left", "head": "axe"}])[0]
	_ok((axe["strokes"] as Array).size() == (rows["long_back"]["strokes"] as Array).size() + 1,
		"a long one carries its head's strokes")

	# A KIT IS FITTED WITH THE BODY
	var worn := CarriedKit.worn(stand, [{"thing": "sword_hip", "side": "left"}])
	_ok((worn["pieces"] as Array).size() == (stand["pieces"] as Array).size() + 1 and worn["carries"] is Array,
		"worn: one piece more, the kit kept on the spec")
	var wide := FigureFit.fitted(worn, {"girth": float((stand["measured"] as Dictionary)["girth"]) * 1.5})
	var as_is := FigureFit.fitted(worn, {})
	var at_wide := float((((wide["pieces"] as Array).back() as Dictionary)["strokes"] as Array)[0]["points"][0][0])
	var at_is := float((((as_is["pieces"] as Array).back() as Dictionary)["strokes"] as Array)[0]["points"][0][0])
	_ok(absf(at_wide - at_is * 1.5) < 0.05, "fitted half again as wide, the sword is set out with the hips: %.2f -> %.2f"
		% [at_is, at_wide])
	var again := FigureFit.fitted(stand, StandInGuide.build_of({"girth": 1.5, "head": 1.1}))
	_ok(absf(float(again["fitted"]["girth"]) - 1.5) < 0.01 and absf(float(again["fitted"]["head"]) - 1.1) < 0.01
		and StandInGuide.build_of({}).is_empty(),
		"a fit read back from what it was fitted at fits it the same: %s; control: none is its own" % [again["fitted"]])
	_ok(CarriedKit.on_head(CarriedKit.worn(stand, [{"thing": "earring", "side": "left"}, {"thing": "belt"}]))
		== PackedStringArray(["carried_earring"]), "what shows round a head alone is what is worn on it")

	# ITS OUTERMOST POINTS GO WITH THE POSE
	var packed := CarriedKit.worn(stand, [{"thing": "pack"}, {"thing": "belt"}])
	var rest_f := FigureBody.frames(joints, {})
	var turned := FigureBody.frames(joints, {"chest": Quaternion(Vector3.UP, PI)})
	var pack_rest := _mean_z(packed, joints, rest_f, "carried_pack")
	var pack_turned := _mean_z(packed, joints, turned, "carried_pack")
	_ok(pack_rest < -10.0, "CONTROL: at rest the pack is behind: z %.1f" % pack_rest)
	_ok(pack_turned > 10.0, "turned half round with the chest, the pack is in front: z %.1f" % pack_turned)
	_ok(absf(_mean_z(packed, joints, turned, "carried_belt") - _mean_z(packed, joints, rest_f, "carried_belt")) < 0.01,
		"the belt on the hips is where it was")

	# A KIT IS SAID
	var told := CarriedKit.told([{"thing": "sword_hip", "side": "left"}, {"thing": "shield_arm", "side": "right"}])
	_ok(told.split("\n").size() == 2 and told.contains("left hip") and told.contains("right forearm"),
		"a painter is told each thing on its side: %s" % told)
	_ok(CarriedKit.told([]).is_empty(), "nothing carried, nothing told")
	_ok(CarriedKit.label([{"thing": "sword_hip", "side": "left"}]) == "Sword at the hip (left)",
		"a person reads its label: %s" % CarriedKit.label([{"thing": "sword_hip", "side": "left"}]))
	_ok(CarriedKit.from_reply("Here: {\"carries\": [{\"thing\": \"belt\"}]}") == [{"thing": "belt"}]
		and CarriedKit.from_reply("[{\"thing\": \"pack\"}]") == [{"thing": "pack"}] and CarriedKit.from_reply("none") == null,
		"a reply read whole or as a list; none is null")
	var asked := String(CarriedKit.prompt("Ann", "A ranger.").get("prompt", ""))
	var missing := PackedStringArray()
	for k: String in rows:
		if not asked.contains("- %s: " % k):
			missing.append(k)
	_ok(missing.is_empty() and asked.contains("A ranger."), "the writer is told every thing and the words (missing: %s)"
		% [missing])

	# A BUILD IS READ BESIDE IT
	_ok(asked.contains("`heads`") and asked.contains("`legs`") and asked.contains("`wide`"),
		"the writer is asked how the character is built")
	var reply := "{\"carries\": [], \"build\": {\"heads\": 4.5, \"legs\": 0.38, \"wide\": 40}}"
	_ok(CarriedKit.build_from_reply(reply) == {"heads": 4.5, "legs": 0.38, "wide": FigureFit.WIDE.y}
		and CarriedKit.build_from_reply("{\"carries\": []}").is_empty(),
		"a reply's build read and held within reach; none reads as none: %s" % [CarriedKit.build_from_reply(reply)])
	_ok(CarriedKit.build_in({"carries": [], "build": {"heads": 4.5}}) == {"heads": 4.5}
		and CarriedKit.build_in({"carries": []}) == null and CarriedKit.build_in({"carries": [], "build": {}}) == {},
		"a kept build read back; one kept before builds were read is null, so its words are read again")
	_ok(CarriedKit.build_for("words nobody has written, %d" % Time.get_ticks_usec()) == null,
		"CONTROL: words never read are null")
	quit(1 if _fails > 0 else 0)


func _mean_z(spec: Dictionary, rest: Dictionary, f: Dictionary, piece: String) -> float:
	var only := spec.duplicate()
	only["pieces"] = (spec["pieces"] as Array).filter(func(p: Dictionary) -> bool: return String(p.get("name", "")) == piece)
	var pts := CarriedKit.posed_points(only, rest, f)
	var z := 0.0
	for p: Vector3 in pts:
		z += p.z
	return z / maxf(float(pts.size()), 1.0)
