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
## - Rows ([method Layout.row_at], [method Layout.row_home]) run across mirrored, each thing set down within its jitter and turn
##   (controls: unmirrored it lies elsewhere; a wider jitter lands past it); a fan's square thing faces its point ([method
##   Layout.fan_at]; control: the one before it does not).
## - A misfit ([method Layout.misfit]) is nought clear of everything and an `off` over the surface's end or in a stretch kept
##   clear (control: with no stretch kept clear, the same place fits).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=layout_unit`)

var _fails := 0


func _init() -> void:
	_terms()
	_scatter()
	_pack()
	_rows()
	_misfit()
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


func _rows() -> void:
	var rule := {"step": [0.1, 0.2], "turn": 5.0, "jitter": 0.01}
	var at := Layout.row_at(rule, Vector2(1.0, 0.0), -1.0, 2, 1)
	_ok(at.is_equal_approx(Vector2(0.8, 0.2)), "a row runs across mirrored, the rows a step apart (%s)" % str(at))
	_ok(not Layout.row_at(rule, Vector2(1.0, 0.0), 1.0, 2, 1).is_equal_approx(at), "control: not mirrored, it lies elsewhere")
	var near := func(jitter: float) -> bool:
		var r := RandomNumberGenerator.new()
		r.seed = 7
		var wide := rule.duplicate()
		wide["jitter"] = jitter
		for i in 40:
			var xf := Layout.row_home(wide, Vector2.ZERO, 0.5, r)
			if absf(xf.origin.x) > 0.01 or absf(xf.origin.z) > 0.01 or absf(xf.basis.get_euler().y) > deg_to_rad(5.0) + 1e-5 \
				or not is_equal_approx(xf.origin.y, 0.5):
				return false
		return true
	_ok(near.call(0.01), "each set down within its jitter and turn, on the surface")
	_ok(not near.call(0.05), "control: a wider jitter lands past it")
	var fan := {"step": 0.1, "fan": 6.0, "square": 1.0}
	var toward := Vector2(0.0, 2.0)
	var faces := func(k: int) -> bool:
		var xf := Layout.fan_at(fan, Vector2(0.5, 0.0), 1.0, k, toward, 0.0)
		var to := (toward - Vector2(xf.origin.x, xf.origin.z)).normalized()
		return Vector2(xf.basis.z.x, xf.basis.z.z).normalized().is_equal_approx(to)
	_ok(faces.call(1), "the square one of a fan faces the point")
	_ok(not faces.call(0), "control: the one before it is turned off it")


func _misfit() -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.1, 0.1, 0.1)
	mi.mesh = b
	var shape := Layout.shape(mi)
	var rule := {"misfit": {"edges": {"left": -1.0, "right": 1.0, "near": 0.5}, "low_over": 0.02, "margin": 0.01,
		"flat_margin": 0.005, "off": 10000.0, "in_thing": 1000.0, "away": [{"rect": "held", "grow": true}], "flat_off": []}}
	var ctx := {"held": Rect2(0.3, -0.1, 0.2, 0.2)}
	var none := {"bodies": {}, "parts": {}, "blocks": {}}
	var own := func(_box: AABB) -> Array: return []
	var at := func(x: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(x, 0.0, 0.0))
	_ok(Layout.misfit(rule, {}, shape, at.call(0.0), ctx, none, [], own) == 0.0, "a thing clear of everything fits")
	_ok(Layout.misfit(rule, {}, shape, at.call(0.98), ctx, none, [], own) >= 10000.0, "one over the surface's end does not")
	_ok(Layout.misfit(rule, {}, shape, at.call(0.4), ctx, none, [], own) >= 10000.0, "one in a stretch kept clear does not")
	var open := rule.duplicate(true)
	(open["misfit"] as Dictionary)["away"] = []
	_ok(Layout.misfit(open, {}, shape, at.call(0.4), ctx, none, [], own) == 0.0,
		"control: with no stretch kept clear, the same place fits")
	mi.free()
