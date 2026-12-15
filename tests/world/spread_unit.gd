extends "res://tests/unit_ok_case.gd"

## spread_unit - where the things of many stand over a top ([Spread]), on footprints made here. It holds:
##
## - thirty things of many sizes spread over a top stand clear of each other and of the stretch kept clear, wholly inside the
##   stretch they are spread over (control: the same thirty over a stretch too small for them are found in each other);
## - a thing's spot is its own number's and those before it: the first ten stand where they stood alone;
## - a tall thing never stands between a clear stretch and the viewer (control: with no `low` written, some do);
## - on a top with an outline, every corner of every footprint is over it (control: the same spread with no top runs past it).
## - over a wide top, a rule with a `pull` stands eight things round the stretch kept clear, clear of each other, and thirty-six
##   still clear of each other (control: with no pull the eight stand farther out).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=spread_unit`)

const TOLD := {"over": [-0.6, -0.42, 0.6, 0.3], "clear": [-0.25, -0.2, 0.25, 0.2], "gap": 0.03, "low": 0.045}


func _initialize() -> void:
	print("spread_unit")
	var rule := StoodOn.spread_rule(TOLD, [])
	var all := _spread(30, rule)
	_ok(_worst(all, rule) >= 0.0, "thirty things stand clear of each other and of what is kept clear (the closest %.3f m apart)"
		% _worst(all, rule))
	var over: Rect2 = rule["over"]
	_ok(all.all(func(r: Rect2) -> bool: return over.encloses(r)), "...each wholly inside the stretch they are spread over")
	var tight := StoodOn.spread_rule({"over": [-0.2, -0.2, 0.2, 0.2], "gap": 0.03}, [])
	_ok(_worst(_spread(30, tight), tight) < 0.0, "...control: over a stretch too small for them they are found in each other")
	_ok(_spread(10, rule) == all.slice(0, 10),
		"a thing's spot is its own number's and those before it: one added after moves none")

	# (a top whose only roomy stretch is in front of what is kept clear)
	var front := func(r: Rect2) -> bool: return r.position.y >= 0.2 and r.end.x > -0.25 and r.position.x < 0.25
	var roomy := {"over": [-0.4, -0.2, 0.4, 0.6], "clear": TOLD["clear"], "gap": 0.03}
	var ruled := StoodOn.spread_rule(roomy.merged({"low": 0.045}), [])
	var unruled := StoodOn.spread_rule(roomy, [])
	var tall: Array = []
	var free: Array = []
	for i in 40:
		var foot := Rect2(-0.04, -0.04, 0.08, 0.08)
		tall.append(Rect2(foot.position + StoodOn.spread(foot, 0.2, ruled, [], 100 + i), foot.size))
		free.append(Rect2(foot.position + StoodOn.spread(foot, 0.2, unruled, [], 100 + i), foot.size))
	_ok(not tall.any(front), "a tall thing never stands between a clear stretch and the viewer")
	_ok(free.any(front), "...control: with no `low` written, some do")

	var top := [{"name": "a top", "y": 0.0, "thick": 0.04,
		"outline": PackedVector2Array([Vector2(-0.4, -0.3), Vector2(0.4, -0.3), Vector2(0.4, 0.25), Vector2(-0.4, 0.25)])}]
	var on := Rect2(-0.4, -0.3, 0.8, 0.55)
	_ok(_spread(16, StoodOn.spread_rule(TOLD, top)).all(func(r: Rect2) -> bool: return on.grow(0.0001).encloses(r)),
		"on a top with an outline every footprint is wholly over it")
	_ok(not all.all(func(r: Rect2) -> bool: return on.grow(0.0001).encloses(r)), "...control: with no top the spread runs past it")

	var wide := {"over": [-0.86, -0.56, 0.86, 0.58], "clear": TOLD["clear"], "gap": 0.025, "low": 0.045, "room": 0.12}
	var pulled := StoodOn.spread_rule(wide.merged({"pull": 0.15}), [])
	var loose := StoodOn.spread_rule(wide, [])
	var near := _spread(8, pulled)
	var out_far := func(rects: Array) -> float:
		var most := 0.0
		for r: Rect2 in rects:
			most = maxf(most, StoodOn.apart(r, (pulled["clear"] as Array)[0]))
		return most
	_ok(_worst(near, pulled) >= 0.0 and float(out_far.call(near)) < 0.4 and _worst(_spread(36, pulled), pulled) >= 0.0,
		"with a pull, eight things stand round what is kept clear (the farthest %.2f m from it), and thirty-six still clear of each other"
			% float(out_far.call(near)))
	_ok(float(out_far.call(_spread(8, loose))) > float(out_far.call(near)) + 0.1,
		"...control: with no pull the eight stand farther out (%.2f m)" % float(out_far.call(_spread(8, loose))))

	print("spread_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)


## [param n] things of many sizes spread by [param rule], each after those before it: their footprints where they stand.
func _spread(n: int, rule: Dictionary) -> Array:
	var out: Array = []
	for i in n:
		var w := 0.03 + 0.012 * float(i % 9)
		var d := 0.03 + 0.016 * float((i * 5) % 7)
		var foot := Rect2(-w * 0.5, -d * 0.5, w, d)
		out.append(Rect2(foot.position + StoodOn.spread(foot, 0.02 + 0.03 * float(i % 5), rule, out, 7 + i), foot.size))
	return out


## The least any two of [param rects], or one of them and a stretch [param rule] keeps clear, are apart (m).
func _worst(rects: Array, rule: Dictionary) -> float:
	var worst := INF
	for i in rects.size():
		for c: Rect2 in rule["clear"]:
			worst = minf(worst, StoodOn.apart(rects[i], c))
		for j in range(i + 1, rects.size()):
			worst = minf(worst, StoodOn.apart(rects[i], rects[j]))
	return worst
