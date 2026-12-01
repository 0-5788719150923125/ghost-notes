extends "res://tests/unit_case.gd"

## Does the layout engine lay things out as its recipe says ([Layout]; next/formats_as_data.md)? Each item names its control,
## which must fail the assertion.
##
## - A term ([method Layout.value]) is a number, a name handed (negated by `-`) or a list added in order, and a keep-out set takes
##   in another by its key ([method Layout.keep_out]) (control: a list with a term left out adds to something else).
## - A scatter ([method Layout.scatter]) never sets a thing in a keep-out stretch nor on a thing down, and one marked `tall` keeps
##   out only what stands (control: the same draws with no keep-out land in it).
## - A pack ([method Layout.pack]) sets each thing clear of its class's keep-out boxes and of every thing set before it, flat
##   things before tall ones, the same from the same generators (control: packed with no keep-out, something lies in it).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=layout_unit`)

var _fails := 0


func _init() -> void:
	_terms()
	_scatter()
	_pack()
	print("layout_unit: %s (%d failures)" % ["ALL OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _terms() -> void:
	var ctx := {"a": 0.25, "b": 0.5, "r": Rect2(0, 0, 1, 1)}
	_ok(is_equal_approx(Layout.value(0.1, ctx), 0.1) and is_equal_approx(Layout.value("-a", ctx), -0.25)
		and is_equal_approx(Layout.value(["a", "b", -0.05], ctx), 0.7), "a term is a number, a name negated or not, a sum")
	_ok(not is_equal_approx(Layout.value(["a", -0.05], ctx), 0.7), "control: a term left out adds to something else")
	_ok(Layout.rect("r", ctx) == Rect2(0, 0, 1, 1) and Layout.rect([0.0, "a", 1.0, "b"], ctx) == Rect2(0, 0.25, 1, 0.5),
		"a rect named or written")
	var sets := {"low": [[[0.0, 0.0], [1.0, 1.0]]], "high": ["low", [[2.0, 2.0], ["b", 3.0]]]}
	_ok(Layout.keep_out(sets, "high", ctx).size() == 2 and Layout.keep_out(sets, "low", ctx).size() == 1,
		"a keep-out set takes in another by its key")


func _scatter() -> void:
	var rule := {"tries": 200, "gap": 0.01, "keep_out": [{"x": [-0.2, 0.2]}, {"tall": true, "z": [0.1, null]}]}
	var none := {"tries": 200, "gap": 0.01, "keep_out": []}
	var within := Rect2(-0.5, -0.5, 1.0, 1.0)
	var bad := 0
	var bad_none := 0
	var tall_low := 0
	for seed in 40:
		for tall in [false, true]:
			var r := RandomNumberGenerator.new()
			r.seed = seed
			var p := Layout.scatter(rule, r, 0.03, tall, [Vector3(0.3, 0.0, 0.05)], within, true, {})
			if p.x == INF:
				continue
			if absf(p.x) < 0.2 or p.distance_to(Vector2(0.3, 0.0)) < 0.09:
				bad += 1
			if tall and p.y > 0.1:
				tall_low += 1
			var r2 := RandomNumberGenerator.new()
			r2.seed = seed
			var q := Layout.scatter(none, r2, 0.03, tall, [], within, true, {})
			if absf(q.x) < 0.2:
				bad_none += 1
	_ok(bad == 0 and tall_low == 0, "a scatter keeps out of its stretches and off what is down (%d, %d)" % [bad, tall_low])
	_ok(bad_none > 0, "control: with no keep-out, some land in the stretch")


func _pack_rule(keep: bool) -> Dictionary:
	return {"tries": 120, "gap": 0.01, "reach": [-0.6, -0.4, 1.2, 0.8],
		"seen": [[-0.6, -0.4], [0.6, -0.4], [0.6, 0.4], [-0.6, 0.4]],
		"back": -0.4, "rise": {"from": "flat", "to": "tall", "at": 0.05},
		"keep_out": {"flat": [[[-0.15, -9.0], [0.15, 0.2]]] if keep else [], "tall": ["flat", [[-0.3, -9.0], [0.3, 9.0]]] if keep
			else []},
		"classes": {"flat": {"rank": 0, "keep_out": "flat", "snug": {"right": 0.15, "left": -0.15}},
			"tall": {"rank": 1, "keep_out": "tall", "snug": {"right": 0.3, "left": -0.3}}},
		"turn": {"long": 1.6, "askew": 0.3, "sway": 0.2, "square": 0.5},
		"lean": {"share": 0.5, "own": 0.7, "other": 0.3, "snug": 0.75, "off": 0.001, "spread": 0.18},
		"score": {"jitter": 0.04, "seen": 0.8, "rest": 0.25, "edge": 0.05, "edge_from": 0.01, "side": 0.03,
			"near": [-0.15, -0.4, 0.3, 0.6]}}


func _items(seed: int) -> Array:
	var out: Array = []
	var sizes := [Vector3(0.12, 0.02, 0.04), Vector3(0.08, 0.1, 0.08), Vector3(0.05, 0.01, 0.05), Vector3(0.2, 0.03, 0.15)]
	for i in sizes.size():
		var r := RandomNumberGenerator.new()
		r.seed = hash([seed, i])
		out.append({"size": AABB(-sizes[i] * Vector3(0.5, 0.0, 0.5), sizes[i]), "class": "flat", "rng": r})
	return out


func _pack() -> void:
	var rule := _pack_rule(true)
	var flat_zone := Layout.box(Vector2(-0.15, -9.0), Vector2(0.15, 0.2))
	var tall_zone := Layout.box(Vector2(-0.3, -9.0), Vector2(0.3, 9.0))
	var bad := 0
	var order_bad := 0
	var again_bad := 0
	for seed in 12:
		var got := Layout.pack(rule, _items(seed), {}, [], seed % 2 == 0)
		var feet: Array = []
		var seen_tall := false
		for g in got:
			if not g.has("at"):
				continue
			var tall := int(g["i"]) == 1
			if tall:
				seen_tall = true
			elif seen_tall:
				order_bad += 1
			if Layout.overlap(g["bare"], flat_zone) or tall and Layout.overlap(g["bare"], tall_zone):
				bad += 1
			for f in feet:
				if Layout.overlap(g["foot"], f):
					bad += 1
			feet.append(g["foot"])
		if str(Layout.pack(rule, _items(seed), {}, [], seed % 2 == 0)) != str(got):
			again_bad += 1
	_ok(bad == 0 and order_bad == 0, "a pack keeps each thing clear of its boxes and of what is down, flat first (%d, %d)"
		% [bad, order_bad])
	_ok(again_bad == 0, "the same generators pack the same (%d)" % again_bad)
	var in_zone := 0
	for seed in 12:
		for g in Layout.pack(_pack_rule(false), _items(seed), {}, [], true):
			if g.has("at") and Layout.overlap(g["bare"], flat_zone):
				in_zone += 1
	_ok(in_zone > 0, "control: packed with no keep-out, something lies in the stretch")
