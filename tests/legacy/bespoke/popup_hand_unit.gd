extends "res://tests/unit_case.gd"

## popup_hand_unit - a pop-up's paper pieces moved, sized and turned by hand ([method PopupDesign.set_by_hand], [constant
## PopupDesign.HAND]), on a small design made here, with no tree:
##
## - a cut-out's place, size and turn set by hand are kept in its `hand`, beside what the engineer wrote, and the book stands
##   the two laid together ([method PopupDesign.by_hand]); unset, the engineer's holds again and no `hand` is left (control:
##   the design handed in is never changed);
## - a piece always rests on its page: pushed past the page's edge, behind its head or onto the words it stops inside, and still
##   stands at least [constant PopupDesign.LEAST_TALL] there ([method PopupPart.footprint]); sized by hand it may stand taller
##   than folds flat inside the shut book (control: the engineer's same size is held to that), as tall as its feet have page for;
##   sized past that, it is held to what stands at its place - saying why, and which way it has more room - and never under the
##   floor (control: the same piece written straight into the design at the place asked stands under the floor, or its feet leave
##   the page);
## - a hand-set size stands the piece taller in the book, the spread's other cut-outs as tall as before (control: unset, it
##   stands as it did);
## - its folds turned as one turn every panel's foot ([method PopupPart.footprint] `turn`; control: unturned, they stand as
##   written);
## - the scenery takes a height and a place, a floor which part of its picture is printed; a field a layer has not, a layer the
##   design has not and a value that is no number are refused, each saying why.
##
##   a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=popup_hand_unit`)

const SHAPE := 0.5

var _fails := 0


func _init() -> void:
	_kept()
	_rests()
	_sized()
	_turned()
	_others()
	print("popup_hand_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)
	else:
		print("  ok   " + what)


func _design() -> Dictionary:
	return {"sizes": {"person": 1.8}, "spreads": [{"scale": 0.12,
		"back": {"picture": "hills", "z": -0.5, "height": 0.4, "folds": [0.5], "turns": [-6, 6], "at": 1, "aspect": 2.4},
		"floor": {"picture": "sand"},
		"pieces": [
			{"picture": "a pillar", "z": -0.2, "x": -0.3, "size": 0.9, "folds": [0.5], "turns": [-18, 18], "at": 1},
			{"picture": "a soldier", "z": 0.0, "x": 0.3, "kind": "person", "folds": [0.5], "turns": [-18, 18], "at": 1}]}]}


func _by_hand(design: Dictionary, layer: String, field: String, value: Variant) -> Dictionary:
	var got := PopupDesign.set_by_hand(design, 0, layer, field, value, SHAPE)
	return got["design"] if got.has("design") else {}


## How tall cut-out [param i] of [param design]'s spread stands in the book, the spread stood together.
func _stands(design: Dictionary, i: int) -> float:
	var stood := PopupDesign.by_hand(design)
	var entry := PopupDesign.scene_of(stood, 0)
	var pieces: Array = []
	var asks := PackedFloat32Array()
	var aspects := PackedFloat32Array()
	for p: Variant in entry["pieces"]:
		var ask := PopupDesign.asked_height(stood, entry, p)
		pieces.append(PopupPart.V.merged(p, true).merged({"height": ask}, true))
		asks.append(PopupPart.shared_ask(p, ask))
		aspects.append(SHAPE)
	var together := PopupPart.stood_heights(pieces, asks, aspects, PopupDesign.words_z())[i]
	# (one set by hand stands by itself, held to its own place)
	return together if together > 0.0 else float(PopupPart.footprint(pieces[i], SHAPE, PopupDesign.words_z())["height"])


## The foot of cut-out [param i] as the book stands it: `{feet, height}` at the height [method _stands] gives.
func _foot(design: Dictionary, i: int) -> Dictionary:
	var p: Dictionary = PopupDesign.scene_of(PopupDesign.by_hand(design), 0)["pieces"][i]
	return PopupPart.footprint(PopupPart.V.merged(p, true).merged({"height": _stands(design, i)}, true), SHAPE,
		PopupDesign.words_z())


func _inside(foot: Dictionary) -> bool:
	for f in (foot["feet"] as PackedVector2Array):
		if absf(f.x) > PopupPart.REACH_X + 1e-4 or f.y < PopupPart.BACK_Z - 1e-4 or f.y > PopupDesign.words_z() + 1e-4:
			return false
	return true


func _kept() -> void:
	var d := _design()
	var before := JSON.stringify(d)
	var moved := _by_hand(_by_hand(_by_hand(d, "piece 0", "x", 0.1), "piece 0", "z", -0.3), "piece 0", "turn", 12.0)
	var p: Dictionary = PopupDesign.layer_of(moved, 0, "piece 0")
	_ok(p.get("hand") == {"x": 0.1, "z": -0.3, "turn": 12.0} and is_equal_approx(float(p["x"]), -0.3),
		"a cut-out's place and turn set by hand are kept in its hand, beside what was written (%s)" % str(p.get("hand")))
	var stood: Dictionary = PopupDesign.scene_of(PopupDesign.by_hand(moved), 0)["pieces"][0]
	_ok(is_equal_approx(float(stood["x"]), 0.1) and is_equal_approx(float(stood["z"]), -0.3)
		and is_equal_approx(float(stood["turn"]), 12.0), "the book stands it where the hand put it")
	var back := _by_hand(_by_hand(_by_hand(moved, "piece 0", "x", null), "piece 0", "z", null), "piece 0", "turn", null)
	_ok(JSON.stringify(back) == before, "unset, what was written holds again and no hand is left")
	_ok(JSON.stringify(d) == before and is_same(PopupDesign.by_hand(d), d),
		"control: the design handed in is never changed, and one with nothing set by hand is stood as it is")


func _rests() -> void:
	var d := _design()
	var asked := {"x": [2.0, -2.0], "z": [-3.0, 3.0]}
	var held := 0
	var broke := 0
	var tried := 0
	for field: Variant in asked:
		for v: Variant in asked[field]:
			tried += 1
			var moved := _by_hand(d, "piece 0", String(field), v)
			var foot := _foot(moved, 0)
			held += int(not moved.is_empty() and _inside(foot) and float(foot["height"]) >= PopupDesign.LEAST_TALL - 1e-4)
			# the control: the place asked written straight into the design
			var raw := d.duplicate(true)
			raw["spreads"][0]["pieces"][0][field] = v
			var rf := _foot(raw, 0)
			broke += int(not _inside(rf) or float(rf["height"]) < PopupDesign.LEAST_TALL)
	_ok(held == tried, "pushed off the page each way, a cut-out stops inside it and still stands (%d of %d)" % [held, tried])
	_ok(broke == tried, "control: written straight in at the place asked, it leaves the page or stands under the floor (%d of %d)"
		% [broke, tried])
	# a turn that would lay it off the page is held too
	var near := _by_hand(d, "piece 0", "x", 0.85)
	var turned := _by_hand(near, "piece 0", "turn", 45.0)
	_ok(_inside(_foot(turned, 0)) and float(_foot(turned, 0)["height"]) >= PopupDesign.LEAST_TALL - 1e-4,
		"turned at the page's edge, it still stands inside the page")


func _sized() -> void:
	var d := _design()
	var was := _stands(d, 0)
	var other := _stands(d, 1)
	var grown := _by_hand(d, "piece 0", "size", 1.5)
	_ok(_stands(grown, 0) > was * 1.5 and is_equal_approx(_stands(grown, 1), other),
		"a size set by hand stands the piece taller (%.3f from %.3f), the other cut-out as tall as before"
			% [_stands(grown, 0), was])
	# (near the page's edge, where its feet have little page)
	var edge := _by_hand(d, "piece 0", "x", -0.8)
	var most := float(PopupDesign.HAND["piece"]["size"]["max"])
	var huge := _by_hand(edge, "piece 0", "size", most)
	var hf := _foot(huge, 0)
	_ok(float(PopupDesign.layer_of(huge, 0, "piece 0")["hand"]["size"]) < most and _inside(hf)
		and is_equal_approx(_stands(huge, 1), other),
		"sized past what fits, it is held to what stands at its place, and shrinks nothing else (size %.2f)"
			% float(PopupDesign.layer_of(huge, 0, "piece 0")["hand"]["size"]))
	# held smaller than asked, it says why; asked again where it cannot grow at all, nothing is set and it says so
	var first := PopupDesign.set_by_hand(edge, 0, "piece 0", "size", most, SHAPE)
	var again := PopupDesign.set_by_hand(huge, 0, "piece 0", "size", most, SHAPE)
	# sized by hand it may stand taller than folds flat inside the shut book (control: the engineer's own size is held to that)
	var own := edge.duplicate(true)
	own["spreads"][0]["pieces"][0]["size"] = 5.0
	var by_hand := _by_hand(edge, "piece 0", "size", 5.0)
	_ok(_stands(by_hand, 0) > _stands(own, 0) * 1.2 and _inside(_foot(by_hand, 0)),
		"sized by hand it stands taller than what folds flat, its feet on the page (%.3f; the engineer's same size stands %.3f)"
			% [_stands(by_hand, 0), _stands(own, 0)])
	_ok(String(first.get("held", "")).begins_with("It is as large as it can stand here") and first.has("design")
		and not again.has("design") and String(again.get("error", "")) == String(first["held"])
		and not PopupDesign.set_by_hand(d, 0, "piece 0", "size", 1.5, SHAPE).has("held"),
		"held smaller than asked it says why, and where it cannot grow nothing is set (control: a size that fits says nothing): %s"
			% String(first.get("held", "")))
	var tiny := _by_hand(d, "piece 0", "size", 0.02)
	_ok(_stands(tiny, 0) >= PopupDesign.LEAST_TALL - 1e-4, "sized to nothing, it still stands the floor (%.3f)"
		% _stands(tiny, 0))
	var raw := d.duplicate(true)
	raw["spreads"][0]["pieces"][0]["size"] = 50.0
	_ok(_stands(raw, 1) < other * 0.5, "control: the same size written straight in shrinks the whole spread (%.3f from %.3f)"
		% [_stands(raw, 1), other])
	_ok(is_equal_approx(_stands(_by_hand(grown, "piece 0", "size", null), 0), was), "control: unset, it stands as it did")
	# a picture wider than the one it was held for stands lower by itself, the rest as they were
	var wide: Dictionary = PopupDesign.scene_of(PopupDesign.by_hand(huge), 0)["pieces"][0]
	var ask := PopupDesign.asked_height(PopupDesign.by_hand(huge), PopupDesign.scene_of(huge, 0), wide)
	var alone := PopupPart.stood_heights([PopupPart.V.merged(wide, true).merged({"height": ask}, true),
		PopupPart.V.merged(d["spreads"][0]["pieces"][1], true).merged({"height": other}, true)],
		PackedFloat32Array([PopupPart.shared_ask(wide, ask), other]), PackedFloat32Array([SHAPE * 3.0, SHAPE]),
		PopupDesign.words_z())
	_ok(alone[0] < 0.0 and is_equal_approx(alone[1], other),
		"a piece set by hand stands by itself: too wide for its place, it shrinks nothing else")
	_ok(PopupPart.stood_heights([PopupPart.V.merged(wide, true).merged({"height": ask}, true),
		PopupPart.V.merged(d["spreads"][0]["pieces"][1], true).merged({"height": other}, true)],
		PackedFloat32Array([ask, other]), PackedFloat32Array([SHAPE * 3.0, SHAPE]), PopupDesign.words_z())[1] < other * 0.9,
		"control: asked of the shared fit, it shrinks the other")


func _turned() -> void:
	var d := _design()
	var plain := _foot(d, 0)
	var turned := _foot(_by_hand(d, "piece 0", "turn", 20.0), 0)
	var a: PackedVector2Array = plain["feet"]
	var b: PackedVector2Array = turned["feet"]
	# each panel stands 20 degrees on from where it was written, its right end farther back, the crease where it was
	var right := rad_to_deg((a[2] - a[1]).angle_to(b[2] - b[1]))
	var left := rad_to_deg((a[0] - a[1]).angle_to(b[0] - b[1]))
	_ok(b[1].is_equal_approx(a[1]) and absf(absf(right) - 20.0) < 0.5 and absf(right - left) < 0.5 and b[2].y < a[2].y,
		"its folds turned as one turn every panel about the crease (%.1f and %.1f degrees)" % [left, right])
	_ok(_foot(_by_hand(_by_hand(d, "piece 0", "turn", 20.0), "piece 0", "turn", null), 0)["feet"] == a,
		"control: unturned, it stands as written")


func _others() -> void:
	var d := _design()
	var tall := _by_hand(d, "back", "height", 5.0)
	var h := float(PopupDesign.layer_of(tall, 0, "back")["hand"]["height"])
	_ok(h <= 1.2 and h >= PopupDesign.LEAST_TALL, "the scenery's height is held to what stands (%.2f)" % h)
	var floor := _by_hand(_by_hand(d, "floor", "size", 9.0), "floor", "x", -4.0)
	_ok(PopupDesign.layer_of(floor, 0, "floor").get("hand") == {"size": 3.0, "x": -1.0},
		"a floor takes which part of its picture is printed, within the picture")
	_ok(PopupDesign.layers_of(d).map(func(l: Dictionary) -> String: return String(l["layer"]))
		== ["back", "floor", "piece 0", "piece 1"], "every layer of a made scene is listed, in order")
	_ok(PopupDesign.set_by_hand(d, 0, "floor", "turn", 3.0).has("error")
		and PopupDesign.set_by_hand(d, 0, "piece 7", "x", 0.0).has("error")
		and PopupDesign.set_by_hand(d, 3, "back", "x", 0.0).has("error")
		and PopupDesign.set_by_hand(d, 0, "piece 0", "x", "left").has("error"),
		"a field a layer has not, a layer or a scene the design has not, and a value that is no number are refused")
