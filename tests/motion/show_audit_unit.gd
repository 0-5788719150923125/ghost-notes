extends "res://tests/unit_ok_case.gd"

## show_audit_unit - what must always hold of things a show moves ([ShowAudit]), each rule on streams of frames made here. It
## holds:
##
## - a clean show - two blocks held and drifting each its own way, a brush, a table under them - breaks no rule, at 30 frames a
##   second and at 60, and its report says so;
## - `through`: a block driven into another is found (control: two things inside each other from the first frame are as built,
##   said apart and not found - until they go deeper than they were built); a block in the corner of a ball's box is outside the
##   ball (control: inside it, found); two soft parts give to each other, and hairs that bend to anything (control: a soft part in
##   a hard one is found);
## - `eye`: a thing in front of the eye nearer than the clearance is found (control: as near, behind the eye, not); its worst
##   is said as how far from the eye the thing came, never how far inside the clearance (control: another rule says its own);
## - `speed`: a thing in view at 3 m/s is found (control: as fast out of view, not); a move eased over [method
##   ShowAudit.least_secs] is never found (control: the same way in 4/5 of that time is);
## - `accel`: a step from still to 1.4 m/s is found at both rates (control: the same speed reached over a second, not);
## - `reverse`: a thing swung 10 cm back and forth at 0.8 m/s is found (control: a knock's 1.5 cm, not);
## - `pop`: a thing hidden and shown again in view is found, and one that jumps 30 cm in a frame (control: hidden and shown behind
##   the eye, not);
## - `still`: a held thing perfectly still for 3 s is found (controls: one drifting a millimeter, and one still but not held,
##   not);
## - `unison`: two blocks moving as one are found (controls: each its own way, and two things of different kinds moving as one,
##   not);
## - `sunk`: a block pressed down through a table's top is found, said as into the table (controls: set down on it, not; under
##   the table, out of its top's outline or below its underside, not; a thing marked the ground itself, not; in it from the first
##   frame, as built).
##
##   a unit of tests/motion/motion_units_check.gd (`-- --only=show_audit_unit`)

const BLOCK := AABB(Vector3(-0.075, -0.01, -0.025), Vector3(0.15, 0.02, 0.05))
const BRUSH := AABB(Vector3(-0.01, -0.09, -0.01), Vector3(0.02, 0.18, 0.02))
const TABLE := AABB(Vector3(-0.5, -0.02, -0.3), Vector3(1.0, 0.02, 0.6))


func _init() -> void:
	# a clean show, at two rates
	for rate: Variant in [30.0, 60.0]:
		var clean := ShowAudit.run(_stream(8.0, rate, func(_t: float) -> Dictionary: return {}))
		_ok(clean.findings().is_empty() and clean.report().contains("clean"),
			"a clean show breaks no rule at %d frames a second%s" % [int(rate), _said(clean)])

	# through: one block driven into the other
	var into := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		var d := clampf((t - 2.0) / 1.0, 0.0, 1.0) * 0.17
		return {"block_b": {"xf": _at(Vector3(0.12 - d, 0.0, -1.0) + _drift(1, t))}}))
	_ok(_worst(into, "through") > 1.5, "a block driven into another is found (%.1f cm)%s"
		% [_worst(into, "through"), _said(into)])
	# ...as built: in each other from the first frame, not found and said apart; deeper than built, found
	var still_in := func(t: float) -> Dictionary:
		return {"block_b": {"xf": _at(Vector3(-0.12 + 0.14, 0.0, -1.0) + _drift(5, t))},
			"block_a": {"xf": _at(Vector3(-0.12, 0.0, -1.0) + _drift(5, t))}}
	var built := ShowAudit.run(_stream(6.0, 30.0, still_in))
	_ok(built.of("through").is_empty() and built.built().size() == 1 and built.report().contains("as built"),
		"control: two things in each other as built are said apart, not found (%s)%s"
			% [str(built.built()), _said(built, "through")])
	var deeper := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		var d: Dictionary = still_in.call(t)
		if t > 3.0:
			(d["block_b"] as Dictionary)["xf"] = _at(Vector3(-0.12 + 0.14 - 0.03, 0.0, -1.0) + _drift(5, t))
		return d))
	_ok(deeper.of("through").size() == 1, "...and found once they go deeper than built%s" % _said(deeper, "through"))
	# ...a ball's box corner is not the ball
	var ball := {"kind": "ball", "box": AABB(Vector3(-0.1, -0.1, -0.1), Vector3(0.2, 0.2, 0.2)), "held": false,
		"parts": [{"xf": Transform3D.IDENTITY, "box": AABB(Vector3(-0.1, -0.1, -0.1), Vector3(0.2, 0.2, 0.2)), "round": true}]}
	var corner := ShowAudit.run(_pair(ball, Vector3(0.0, 0.0, -1.0), _cube(0.02), Vector3(0.095, 0.095, -1.0 + 0.095)))
	var inside := ShowAudit.run(_pair(ball, Vector3(0.0, 0.0, -1.0), _cube(0.02), Vector3(0.05, 0.05, -1.0 + 0.05)))
	_ok(corner.of("through").is_empty() and inside.of("through").size() == 1,
		"a block in the corner of a ball's box is outside the ball; inside it, found (%.1f cm)" % _worst(inside, "through"))
	# ...two soft parts give to each other; a soft one in a hard one does not
	var hairs := _cube(0.06)
	hairs["parts"] = [{"xf": Transform3D.IDENTITY, "box": hairs["box"], "soft": true}]
	var soft_soft := ShowAudit.run(_pair(hairs, Vector3(0.0, 0.0, -1.0), hairs, Vector3(0.03, 0.0, -1.0)))
	var soft_hard := ShowAudit.run(_pair(hairs, Vector3(0.0, 0.0, -1.0), _cube(0.06), Vector3(0.03, 0.0, -1.0)))
	var brush_hairs := _cube(0.06)
	brush_hairs["parts"] = [{"xf": Transform3D.IDENTITY, "box": brush_hairs["box"], "soft": true, "bends": true}]
	var bent := ShowAudit.run(_pair(brush_hairs, Vector3(0.0, 0.0, -1.0), _cube(0.06), Vector3(0.03, 0.0, -1.0)))
	_ok(soft_soft.of("through").is_empty() and bent.of("through").is_empty() and soft_hard.of("through").size() == 1,
		"two soft parts give to each other, and hairs that bend to a hard part; a soft part in a hard one is found")

	# eye: in front of it and near; behind it, not
	var at_eye := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		return {"brush": {"xf": _at(Vector3(0.0, 0.0, -0.06) if t > 2.0 and t < 3.0 else Vector3(0.2, -0.1, -0.8))}}))
	var behind := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		return {"brush": {"xf": _at(Vector3(0.0, 0.0, 0.06) if t > 2.0 and t < 3.0 else Vector3(0.2, -0.1, -0.8))}}))
	_ok(at_eye.of("eye").size() == 1 and behind.of("eye").is_empty(),
		"a thing in front of the eye nearer than its clearance is found (%.1f cm inside it); behind the eye, not%s"
			% [_worst(at_eye, "eye"), _said(behind, "eye")])
	var told := ShowAudit.amount("eye", 5.0)
	_ok(told == "10.0 cm from the eye" and ShowAudit.amount("through", 5.0) == "5.0 cm",
		"a thing 5 cm inside the eye's clearance is said as 10 cm from the eye (%s); another rule says its own amount" % told)

	# speed: in view, and out of it
	var fast := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		return {"brush": {"xf": _at(Vector3(-0.5 + clampf(t - 2.0, 0.0, 0.3) * 3.0, 0.0, -1.5))}}))
	var fast_unseen := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		return {"brush": {"xf": _at(Vector3(-0.5 + clampf(t - 2.0, 0.0, 0.3) * 3.0, 0.0, 1.5))}}))
	_ok(fast.of("speed").size() == 1 and _worst(fast, "speed") > 2.5 and fast_unseen.of("speed").is_empty(),
		"a thing in view at 3 m/s is found (%.2f m/s); out of view, not" % _worst(fast, "speed"))
	# a move planned at the audit's own pace (least_secs), eased smoothly, is never too fast; the same way in 4/5 of that time is
	var way := 1.2
	var planned := func(secs: float) -> Callable:
		return func(t: float) -> Dictionary:
			var u := clampf((t - 1.0) / secs, 0.0, 1.0)
			return {"brush": {"xf": _at(Vector3(-0.6 + way * u * u * u * (10.0 - 15.0 * u + 6.0 * u * u), 0.0, -3.0))}}
	var paced := ShowAudit.run(_stream(5.0, 60.0, planned.call(ShowAudit.least_secs(way))))
	var rushed := ShowAudit.run(_stream(5.0, 60.0, planned.call(ShowAudit.least_secs(way) * 0.8)))
	_ok(paced.of("speed").is_empty() and not rushed.of("speed").is_empty(),
		"a %.1f m move eased over least_secs (%.2f s) is never too fast (%.2f m/s at most); the control, in 4/5 of it, is (%.2f m/s)"
			% [way, ShowAudit.least_secs(way), float((paced.peaks().get("speed", {}) as Dictionary).get("value", 0.0)),
				_worst(rushed, "speed")])

	# accel: a step in speed at either rate; the same speed reached smoothly, not
	for rate: Variant in [30.0, 60.0]:
		var step := ShowAudit.run(_stream(5.0, rate, func(t: float) -> Dictionary:
			return {"brush": {"xf": _at(Vector3(-0.6 + maxf(t - 2.0, 0.0) * 1.4, 0.0, -2.0))}}))
		_ok(step.of("accel").size() >= 1 and step.of("speed").is_empty(),
			"a step from still to 1.4 m/s is found at %d frames a second (%.1f m/s²)" % [int(rate), _worst(step, "accel")])
	var smooth := ShowAudit.run(_stream(6.0, 60.0, func(t: float) -> Dictionary:
		var s := clampf(t - 2.0, 0.0, 1.0)
		var x := 1.4 * (s * s * s * (1.0 - 0.5 * s)) if s < 1.0 else 0.7 + 1.4 * (t - 3.0)
		return {"brush": {"xf": _at(Vector3(-0.6 + x, 0.0, -3.0))}}))
	_ok(smooth.of("accel").is_empty(), "control: the same speed reached over a second is not%s" % _said(smooth, "accel"))

	# reverse: swung back and forth; a knock's short way, not
	var swung := ShowAudit.run(_stream(6.0, 60.0, func(t: float) -> Dictionary:
		var x := 0.0 if t < 2.0 or t > 3.0 else pingpong((t - 2.0) * 0.8, 0.1)
		return {"brush": {"xf": _at(Vector3(x, 0.0, -1.0))}}))
	var knock := ShowAudit.run(_stream(6.0, 60.0, func(t: float) -> Dictionary:
		var x := 0.0 if t < 2.0 or t > 3.0 else pingpong((t - 2.0) * 0.8, 0.015)
		return {"brush": {"xf": _at(Vector3(x, 0.0, -1.0))}}))
	_ok(swung.of("reverse").size() == 1 and knock.of("reverse").is_empty(),
		"a thing swung 10 cm back and forth at 0.8 m/s is found (%.2f m/s); a knock's 1.5 cm, not" % _worst(swung, "reverse"))

	# pop: hidden and shown in view, a jump; hidden behind the eye, not
	var popped := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		return {"brush": {"xf": _at(Vector3(0.2, 0.0, -1.0)), "shown": t < 2.0 or t > 2.5}}))
	var jumped := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		return {"brush": {"xf": _at(Vector3(0.2 if t < 2.0 else -0.1, 0.0, -1.0))}}))
	var hid_behind := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		return {"brush": {"xf": _at(Vector3(0.2, 0.0, 1.0)), "shown": t < 2.0 or t > 2.5}}))
	_ok(popped.of("pop").size() == 1 and _said_has(popped, "vanishes") and jumped.of("pop").size() == 1 and _worst(jumped, "pop")
		> 29.0
		and jumped.of("speed").is_empty() and hid_behind.of("pop").is_empty(),
		"a thing hidden and shown in view is found, and one that jumps 30 cm (%.1f cm, never a speed too); behind the eye, not"
			% _worst(jumped, "pop"))

	# still: held and perfectly still; drifting, or not held, not
	var frozen := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		return {"block_a": {"xf": _at(Vector3(-0.12, 0.0, -1.0) + (_drift(1, t) if t < 2.0 or t > 5.0 else _drift(1, 2.0)))}}))
	var drifting := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		return {"block_a": {"xf": _at(Vector3(-0.12, 0.0, -1.0) + _drift(1, 2.0) + Vector3(0.001 * sin(t * 2.0), 0.0, 0.0))}}))
	var laid := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		return {"block_a": {"xf": _at(Vector3(-0.12, 0.0, -1.0) + (_drift(1, t) if t < 2.0 or t > 5.0 else _drift(1, 2.0))),
			"held": t < 2.0 or t > 5.0}}))
	_ok(frozen.of("still").size() == 1 and _worst(frozen, "still") > 2.5 and drifting.of("still").is_empty()
		and laid.of("still").is_empty(),
		"a held thing still for 3 s is found (%.1f s); drifting a millimeter, or laid down, not" % _worst(frozen, "still"))

	# unison: two blocks as one; each its own way, or two kinds as one, not
	var as_one := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		return {"block_b": {"xf": _at(Vector3(0.12, 0.0, -1.0) + _drift(1, t))}}))
	var two_kinds := ShowAudit.run(_stream(6.0, 30.0, func(t: float) -> Dictionary:
		return {"block_b": {"kind": "brush", "xf": _at(Vector3(0.12, 0.0, -1.0) + _drift(1, t))}}))
	_ok(as_one.of("unison").size() == 1 and _worst(as_one, "unison") > 0.99 and two_kinds.of("unison").is_empty(),
		"two blocks moving as one are found (%.3f); two kinds moving as one, not (each its own way: the clean show)"
			% _worst(as_one, "unison"))

	# sunk: a block pressed down into a table's top; set on it, under it or past its edge, not
	var top := {"name": "the table", "y": -0.3, "thick": 0.02,
		"outline": PackedVector2Array([Vector2(-0.5, -1.3), Vector2(0.5, -1.3), Vector2(0.5, -0.7), Vector2(-0.5, -0.7)])}
	var sunk_at := func(spot: Callable, ground := false) -> ShowAudit:
		var frames := _stream(4.0, 30.0, func(t: float) -> Dictionary:
			return {"cup": {"xf": _at(spot.call(t)), "ground": ground}, "table": {"ground": true}})
		for f: Variant in frames:
			(f as Dictionary)["surfaces"] = [top]
		return ShowAudit.run(frames)
	var pressed: ShowAudit = sunk_at.call(func(t: float) -> Vector3:
		return Vector3(0.2, -0.29 - clampf(t - 1.0, 0.0, 1.0) * 0.02, -1.0))
	var set_on: ShowAudit = sunk_at.call(func(_t: float) -> Vector3: return Vector3(0.2, -0.29, -1.0))
	var beneath: ShowAudit = sunk_at.call(func(t: float) -> Vector3: return Vector3(0.2, -0.4 - t * 0.01, -1.0))
	var past: ShowAudit = sunk_at.call(func(t: float) -> Vector3: return Vector3(0.7, -0.29 - clampf(t - 1.0, 0.0, 1.0) * 0.02, -1.0))
	var floor_itself: ShowAudit = sunk_at.call(func(t: float) -> Vector3:
		return Vector3(0.2, -0.29 - clampf(t - 1.0, 0.0, 1.0) * 0.02, -1.0), true)
	var built_in: ShowAudit = sunk_at.call(func(_t: float) -> Vector3: return Vector3(0.2, -0.305, -1.0))
	_ok(pressed.of("sunk").size() == 1 and _worst(pressed, "sunk") > 1.5 and _said_has(pressed, "into the table"),
		"a block pressed down through the table's top is found (%.1f cm)%s" % [_worst(pressed, "sunk"), _said(pressed, "sunk")])
	_ok(set_on.of("sunk").is_empty() and beneath.of("sunk").is_empty() and past.of("sunk").is_empty()
		and floor_itself.of("sunk").is_empty(),
		"control: set on the top, under the table, past its edge or the ground itself, not%s%s%s"
			% [_said(set_on, "sunk"), _said(beneath, "sunk"), _said(past, "sunk")])
	_ok(built_in.of("sunk").is_empty() and built_in.report().contains("into the table"),
		"control: in the top from the first frame, said as built (%s)" % str(built_in.built()))

	# the report names each wrong and when
	var rep := into.report()
	_ok(rep.contains("through") and rep.contains("block_a, block_b") and rep.contains("cm at"),
		"the report names the rule, the things and the worst:\n" + rep)
	print("show_audit_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


# --- streams -----------------------------------------------------------------------------------------------------------

## A show [param secs] long at [param rate] frames a second, seen from an eye at the origin looking down -z: two blocks held, each
## drifting its own way, a brush beside them and a table under them - each frame's things changed as [param change] says for its
## time (`{key: fields}`, laid over the clean ones; a key of its own adds a thing).
func _stream(secs: float, rate: float, change: Callable) -> Array:
	var out: Array = []
	var n := int(secs * rate)
	for i in n + 1:
		var t := float(i) / rate
		var things := {
			"block_a": {"kind": "block", "box": BLOCK, "held": true, "xf": _at(Vector3(-0.12, 0.0, -1.0) + _drift(1, t))},
			"block_b": {"kind": "block", "box": BLOCK, "held": true, "xf": _at(Vector3(0.12, 0.0, -1.0) + _drift(2, t))},
			"brush": {"kind": "brush", "box": BRUSH, "held": false, "xf": _at(Vector3(0.4, -0.1, -1.2))},
			"table": {"kind": "table", "box": TABLE, "held": false, "xf": _at(Vector3(0.0, -0.3, -1.0))},
		}
		var over: Dictionary = change.call(t)
		for k: Variant in over:
			if not things.has(k):
				things[k] = {"kind": String(k), "box": BLOCK, "held": false}
			(things[k] as Dictionary).merge(over[k], true)
		out.append({"t": t, "eye": {"xf": Transform3D.IDENTITY, "near": 0.02, "fov": 40.0, "aspect": 16.0 / 9.0},
			"things": things})
	return out


## Two things alone, 2 s at 30 frames a second: [param a] at [param pa], and [param b] set down at [param pb] a second in, from
## well clear of it (each `{kind, box, held, parts}`).
func _pair(a: Dictionary, pa: Vector3, b: Dictionary, pb: Vector3) -> Array:
	var out: Array = []
	for i in 61:
		var x := a.duplicate()
		x["xf"] = _at(pa)
		var y := b.duplicate()
		y["xf"] = _at(pb if i >= 30 else pb + Vector3(0.5, 0.0, 0.0))
		out.append({"t": float(i) / 30.0, "eye": {"xf": Transform3D.IDENTITY, "near": 0.02, "fov": 40.0, "aspect": 16.0 / 9.0},
			"things": {"a": x, "b": y}})
	return out


## A cube [param side] meters across, as a thing.
static func _cube(side: float) -> Dictionary:
	return {"kind": "cube", "box": AABB(Vector3.ONE * -side * 0.5, Vector3.ONE * side), "held": false}


static func _at(p: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, p)


## A held thing's slow drift, each [param seed] its own: a few centimeters on waves of a few seconds.
static func _drift(seed: int, t: float) -> Vector3:
	var r := RandomNumberGenerator.new()
	r.seed = seed * 7919
	var out := Vector3.ZERO
	for axis in 3:
		for k in 2:
			var hz := r.randf_range(0.2, 0.7)
			out[axis] += r.randf_range(0.006, 0.014) * sin(TAU * hz * t + r.randf_range(0.0, TAU))
	return out


# --- checks ------------------------------------------------------------------------------------------------------------


## The worst of rule [param rule]'s findings in [param a], 0 for none.
static func _worst(a: ShowAudit, rule: String) -> float:
	var w := 0.0
	for f: Variant in a.of(rule):
		w = maxf(w, float((f as Dictionary)["worst"]))
	return w


## Whether any finding of [param a] says [param words].
static func _said_has(a: ShowAudit, words: String) -> bool:
	return a.findings().any(func(f: Dictionary) -> bool: return String(f["say"]).contains(words))


## What [param a] found (of [param rule] alone, where named), to say beside a failure; "" for nothing.
static func _said(a: ShowAudit, rule := "") -> String:
	var fs := a.findings() if rule.is_empty() else a.of(rule)
	return "" if fs.is_empty() else "\n" + a.report()
