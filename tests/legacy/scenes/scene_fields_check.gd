extends "res://tests/probe_case.gd"

## scene_fields_check - what a scene can be told ([method GhostScene.choice], [method GhostScene.number],
## [method GhostScene.fields_of]). Every scene with settings, each setting in turn, a scene written
## as data on its declaration's rows (`data/scenes/`) as a coded one on its `FIELDS`:
##
##   tests/run_boot_probe.sh tests/legacy/scenes/scene_fields_check.gd 600
##
##   - rows are whole: a label, a blurb, and either type "choice" with options from a table of the
##     scene (names for every index option) or a number type ([Types]) with a low-to-high range;
##   - told, taken: told an option the seed would not have drawn (a number: the end of its range
##     farther from the seed's), the scene comes out as that and differs from the seed's - a number on
##     at least one build that draws it (searched over seeds);
##   - telling moves nothing else: told the option the seed draws (a number: its whole range), the scene
##     is the seed's to the last member, as the die is thrown either way;
##   - a number is held to what it is told: told the upper half of its range it lands in it, told past
##     its range it stops at the end;
##   - the inspector's rows ([method SceneRoster.fields_of]): unset first, then each option by name; a
##     number's row shows its range while unset;
##   - the control: a made-up scene that picks from its table and draws its number itself, never asking
##     `choice` or `number`, must fail "told, taken" for both.

const SEED := 7
## The seeds a number is looked for on when a build need not draw it: 7 first, then the rest in order.
const SEEDS := 48
## A scene's state is written out this deep into what it made (its lens, layers, particles).
const DEPTH := 2


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scripts: Array = []             # each scene by name
	var behaviors := {}
	for i in SceneRoster.SCENES.size():
		var s := SceneRoster.name_at(i)
		if not scripts.has(s):
			scripts.append(s)
			behaviors[s] = String(SceneRoster.SCENES[i]["behavior"])
	# ...and every scene file a storyboard may name that has settings, in the rotation or not
	for f in DirAccess.get_files_at("res://src/legacy/scenes"):
		if f.ends_with(".gd"):
			var s := f.get_basename()
			if SceneRoster.script_of(s) != null and not scripts.has(s) and not _fields(s).is_empty():
				scripts.append(s)
				behaviors[s] = "drift"
	for f in DirAccess.get_files_at(GhostScene.DECLARED):
		var s := f.get_basename()
		if f.ends_with(".json") and not scripts.has(s) and not _fields(s).is_empty():
			scripts.append(s)
			behaviors[s] = "drift"
	var whole := 0
	var broken: PackedStringArray = []
	var taken := 0
	var not_taken: PackedStringArray = []
	var still := 0
	var moved: PackedStringArray = []
	var settings := 0
	var numbers := 0
	var held := 0
	var loose: PackedStringArray = []
	var first_num: Array = []
	var declared := 0
	for s: Variant in scripts:
		var fields := _fields(s)
		var name := String(s)
		for key: Variant in fields:
			settings += 1
			declared += 0 if GhostScene.declaration_named(s).is_empty() else 1
			var row: Dictionary = fields[key]
			if String(Types.of(String(row.get("type", ""))).get("control", "")) == "number":
				var n := _number_setting(s, behaviors[s], String(key), row)
				whole += 1 if n["whole"] else 0
				taken += 1 if n["taken"] else 0
				still += 1 if n["still"] else 0
				numbers += 1
				held += 1 if n["held"] else 0
				if not n["whole"]:
					broken.append("%s.%s" % [name, key])
				if not n["taken"]:
					not_taken.append("%s.%s" % [name, key])
				if not n["still"]:
					moved.append("%s.%s" % [name, key])
				if not n["held"]:
					loose.append("%s.%s" % [name, key])
				if first_num.is_empty():
					first_num = [name, String(key), row["range"]]
				continue
			var options := _table(s, String(row.get("options", "")))
			var names := _table(s, String(row.get("names", "")))
			var ok_row := not String(row.get("label", "")).is_empty() and not String(row.get("blurb", "")).is_empty() \
				and String(row.get("type", "")) == "choice" and not options.is_empty() and row.get("default") == null
			if row.has("names"):
				for o: Variant in options:
					ok_row = ok_row and typeof(o) == TYPE_INT and int(o) < names.size()
			if ok_row:
				whole += 1
			else:
				broken.append("%s.%s" % [name, key])
				continue
			var r := _told(s, behaviors[s], String(key), options)
			taken += 1 if r["taken"] else 0
			still += 1 if r["still"] else 0
			if not r["taken"]:
				not_taken.append("%s.%s" % [name, key])
			if not r["still"]:
				moved.append("%s.%s" % [name, key])
	print("every setting of every scene (%d, %d of them declared)" % [settings, declared])
	_ok(declared > 0, "the scenes written as data are among them (%d settings)" % declared)
	_ok(settings > 40 and whole == settings, "its rows are whole (%d of %d; %s)" % [whole, settings, ", ".join(broken)])
	_ok(taken == whole, "told an option the seed would not draw, the scene takes it (%d of %d; not: %s)"
		% [taken, whole, ", ".join(not_taken)])
	_ok(still == whole, "told the option the seed draws, nothing else moves (%d of %d; moved: %s)"
		% [still, whole, ", ".join(moved)])
	_ok(numbers > 0 and held == numbers,
		"a number is held to the half it is told, and stops at its range's end (%d of %d; not: %s)"
		% [held, numbers, ", ".join(loose)])

	print("the inspector's rows")
	var snow := SceneRoster.fields_of("snowfall")
	_ok(snow.has("snow") and (snow["snow"]["options"] as Array) == ["", "powder", "flurry", "blizzard", "hoar"]
		and String(snow["snow"]["type"]) == "choice", "unset first, then each option (%s)"
			% str((snow.get("snow", {}) as Dictionary).get("options", [])))
	var fractal := SceneRoster.fields_of("fractal_zoom")
	_ok(fractal.has("family") and (fractal["family"]["options"] as Array).count("julia") == 1,
		"an option written more than once, to be drawn more often, is shown once (%s)"
			% str((fractal.get("family", {}) as Dictionary).get("options", [])))
	var told_julia := _build("fractal_zoom", "drift", {"family": "julia"})
	_ok(String(told_julia.chosen.get("family", "")) == "julia", "...and is told by its name (%s)"
		% str(told_julia.chosen.get("family")))
	told_julia.free()
	if not first_num.is_empty():
		var num_rows := SceneRoster.fields_of(String(first_num[0]))
		var nrow: Dictionary = num_rows.get(first_num[1], {})
		_ok(String(nrow.get("type", "")) == "sampled" and nrow.get("default") == {"roll": first_num[2]},
			"a number's row shows its range while unset (%s.%s: %s)" % [first_num[0], first_num[1], str(nrow.get("default"))])

	print("the control")
	var gd := GDScript.new()
	gd.source_code = "extends GhostScene\nconst KINDS := [\"a\", \"b\", \"c\"]\nconst FIELDS := {\"kind\": {\"label\": \"Kind\", " \
		+ "\"type\": \"choice\", \"options\": \"KINDS\", \"default\": null, \"blurb\": \"x\"}, \"size\": {\"label\": " \
		+ "\"Size\", \"type\": \"number\", \"range\": [1.0, 2.0], \"default\": null, \"blurb\": \"x\"}}\nvar kind := \"\"\n" \
		+ "var girth := 0.0\nfunc build_params(rng: RandomNumberGenerator) -> Dictionary:\n\tkind = KINDS[rng.randi() % KINDS.size()]\n" \
		+ "\tchosen[\"kind\"] = kind\n\tgirth = rng.randf_range(1.0, 2.0)\n\tchosen[\"size\"] = girth\n" \
		+ "\treturn {\"kind\": kind}\n"
	gd.reload()
	var c := _told(gd, "drift", "kind", ["a", "b", "c"])
	_ok(not c["taken"], "a scene that picks from its table itself, never asking, is caught")
	var cn := _number_setting(gd, "drift", "size", GhostScene.fields_of(gd)["size"])
	_ok(not cn["taken"], "a scene that draws its number itself, never asking, is caught")

	print("scene_fields_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## Setting [param key] of [param script] told: `taken` - an option the seed does not draw is what the
## scene came out as, and the scene differs; `still` - the option it draws, told, leaves it the same.
func _told(script: Variant, behavior: String, key: String, options: Array) -> Dictionary:
	var plain := _build(script, behavior, {})
	var drawn: Variant = plain.chosen.get(key)
	var base := _dump(plain)
	plain.free()
	var other: Variant = null
	for o: Variant in options:
		if str(o) != str(drawn):
			other = o
			break
	var same := _build(script, behavior, {key: drawn})
	var still := _dump(same) == base and str(same.chosen.get(key)) == str(drawn)
	same.free()
	var taken := false
	if other != null:
		var told := _build(script, behavior, {key: other})
		taken = str(told.chosen.get(key)) == str(other) and _dump(told) != base
		told.free()
	return {"taken": taken, "still": still}


## The number [param key] of [param script] ([param row] its FIELDS row), on the builds that draw it (up
## to four, over [constant SEEDS] seeds): `whole` - its row is; `taken` - on one, told the end of its
## range farther from the seed's draw, it comes out as that end and the scene differs; `still` - on
## each, told its whole range, the scene is the seed's; `held` - on each, told its upper half it lands in
## it, told past its top it stops there. A number no build draws is none of these.
func _number_setting(script: Variant, behavior: String, key: String, row: Dictionary) -> Dictionary:
	var out := {"whole": false, "taken": false, "still": true, "held": true}
	var r: Variant = row.get("range")
	out["whole"] = not String(row.get("label", "")).is_empty() and not String(row.get("blurb", "")).is_empty() \
		and r is Array and (r as Array).size() == 2 and float(r[0]) < float(r[1]) and row.get("default") == null
	if not out["whole"]:
		return {"whole": false, "taken": false, "still": false, "held": false}
	var lo := float(r[0])
	var hi := float(r[1])
	var drawn_on := 0
	var seeds: Array = [SEED]
	for s in range(1, SEEDS + 1):
		if s != SEED:
			seeds.append(s)
	for s: Variant in seeds:
		var plain := _build(script, behavior, {}, s)
		var drawn: Variant = plain.chosen.get(key)
		if drawn == null:
			plain.free()
			continue
		drawn_on += 1
		var base := _dump(plain)
		plain.free()
		var far := hi if float(drawn) - lo < hi - float(drawn) else lo
		var told := _build(script, behavior, {key: far}, s)
		out["taken"] = out["taken"] \
			or (told.chosen.get(key) != null and is_equal_approx(float(told.chosen[key]), far) and _dump(told) != base)
		told.free()
		var same := _build(script, behavior, {key: {"roll": [r[0], r[1]]}}, s)
		out["still"] = out["still"] and _dump(same) == base and str(same.chosen.get(key)) == str(drawn)
		same.free()
		var mid := (lo + hi) * 0.5
		var upper := _build(script, behavior, {key: {"roll": [mid, hi]}}, s)
		var u: Variant = upper.chosen.get(key)
		upper.free()
		var past := _build(script, behavior, {key: hi + (hi - lo)}, s)
		var p: Variant = past.chosen.get(key)
		past.free()
		var least := floorf(mid) if typeof(r[0]) == TYPE_INT else mid - 1e-9
		out["held"] = out["held"] and u != null and float(u) >= least and float(u) <= hi + 1e-9 \
			and p != null and is_equal_approx(float(p), hi)
		if drawn_on >= 4 or (out["taken"] and drawn_on >= 2):
			break
	if drawn_on == 0:
		return {"whole": true, "taken": false, "still": false, "held": false}
	return out


## A scene built from [param script]: a scene's name ([method SceneRoster.make]), or a made-up script.
func _build(script: Variant, behavior: String, set: Dictionary, seed := SEED) -> GhostScene:
	var sc: GhostScene = SceneRoster.make(script) if script is String else (script as GDScript).new()
	if not set.is_empty():
		sc.spec = {"set": set}
	sc.init_with_seed(seed, behavior)
	return sc


## What scene [param s] (a name) can be told: its declaration's rows, else its script's.
func _fields(s: String) -> Dictionary:
	var d := GhostScene.declaration_named(s)
	return GhostScene.fields_in(d) if not d.is_empty() else GhostScene.fields_of(SceneRoster.script_of(s))


## Scene [param s]'s table [param t] as a list: its declaration's, else its script's.
func _table(s: String, t: String) -> Array:
	var d := GhostScene.declaration_named(s)
	return GhostScene.table_in(d, t) if not d.is_empty() else GhostScene.table_of(SceneRoster.script_of(s), t)


## A scene's state as text: what it rolled and every plain member, and [constant DEPTH] deep into the
## objects it made (their script's members; an object without one by its class - their ids change), the scene a layer holds
## by its class.
func _dump(sc: GhostScene) -> String:
	var out: PackedStringArray = [_text(sc.params, 0)]
	for prop in sc.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var nm := String(prop["name"])
		if nm in ["spec", "feed", "params", "chosen"]:
			continue
		out.append("%s=%s" % [nm, _text(sc.get(nm), 0)])
	return "\n".join(out)


func _text(v: Variant, depth: int) -> String:
	match typeof(v):
		TYPE_OBJECT:
			if v == null or not is_instance_valid(v):
				return "<null>"
			if depth >= DEPTH or (v as Object).get_script() == null or v is ShowFeed or v is GhostScene:
				return "<%s>" % (v as Object).get_class()
			var parts: PackedStringArray = []
			for prop in (v as Object).get_property_list():
				if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
					parts.append("%s=%s" % [prop["name"], _text((v as Object).get(prop["name"]), depth + 1)])
			return "<%s %s>" % [(v as Object).get_class(), " ".join(parts)]
		TYPE_ARRAY:
			var parts: PackedStringArray = []
			for x: Variant in v:
				parts.append(_text(x, depth))
			return "[" + ", ".join(parts) + "]"
		TYPE_DICTIONARY:
			var parts: PackedStringArray = []
			for k: Variant in v:
				parts.append("%s: %s" % [str(k), _text(v[k], depth)])
			return "{" + ", ".join(parts) + "}"
	return var_to_str(v)
