extends "res://tests/unit_case.gd"

## ease_unit - the one library of easings ([code]src/motion/ease.gd[/code]). No renderer.
##
##   a unit of tests/motion/motion_units_check.gd (`-- --only=ease_unit`)
##
## - Every kind of [constant Ease.KINDS] has a label, a blurb and a code of its own, and goes from 0 at 0 to 1 at 1, held
##   there outside 0..1 (spike 0 at both ends and 1 halfway; spring past 1 on its way and at 1 at the end) (control: an
##   unknown name is not known, is reported and eases linearly).
## - What it replaced gives the same bits over a sweep, the old formulas written here: Hands' minimum jerk and its eases, the
##   pages' smoothstep (unclamped, as their callers clamped it), the legal pad's turn, the web page's quad out and Track's
##   eases, the engine's smoothstep among them (control: smooth and smoother differ at nearly every point, so the sweep tells
##   formulas apart).
## - A shaped kind follows its shape: steps hold between their jumps, a bezier meets CSS's `ease` and `ease-in-out` at known
##   points and is a line with its handles on the diagonal, a spring's first swing goes past by about its overshoot.

const SWEEP := 2000

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	print("ease_unit")
	_kinds()
	_replaced()
	_shapes()
	quit(1 if _fails > 0 else 0)


func _kinds() -> void:
	var codes := {}
	var rows_ok := true
	var ends_bad: Array = []
	for name in Ease.KINDS:
		var row: Dictionary = Ease.KINDS[name]
		rows_ok = rows_ok and row.get("label") is String and row.get("blurb") is String and row.get("code") is int
		codes[Ease.code(StringName(name))] = name
		var lo := Ease.at(StringName(name), 0.0)
		var hi := Ease.at(StringName(name), 1.0)
		var below := Ease.at(StringName(name), -0.5)
		var above := Ease.at(StringName(name), 1.5)
		if name == "spike":
			if not (is_zero_approx(lo) and is_zero_approx(hi) and is_equal_approx(Ease.at(&"spike", 0.5), 1.0)):
				ends_bad.append(name)
		elif lo != 0.0 or hi != 1.0 or below != lo or above != hi:
			ends_bad.append(name)
	_ok(rows_ok, "every kind has a label, a blurb and a code")
	_ok(codes.size() == Ease.KINDS.size() and codes.size() == Ease.Kind.size() and not codes.has(-1),
		"every kind's code is its own, one for each Kind")
	_ok(ends_bad.is_empty(),
		"every kind goes from 0 at 0 to 1 at 1, held outside (spike 0, 1 halfway, 0) (%s)" % ", ".join(ends_bad))
	var past := 0.0
	for i in SWEEP + 1:
		past = maxf(past, Ease.at(&"spring", float(i) / SWEEP))
	_ok(past > 1.0, "a spring goes past 1 on its way (%.3f)" % past)
	_ok(not Ease.known(&"no_such_ease") and Ease.code(&"no_such_ease") == -1 and Ease.told(&"no_such_ease")
		and Ease.at(&"no_such_ease", 0.3) == 0.3, "control: an unknown name is not known, is reported and eases linearly")
	_ok(Ease.known(&"smooth") and not Ease.told(&"smooth"), "control: a known name is known and unreported")


func _replaced() -> void:
	var bad := {}
	for i in SWEEP + 1:
		var u := float(i) / SWEEP
		var wide := lerpf(-0.5, 1.5, u)            # past both ends, as a caller's unclamped share
		_same(bad, "Hands.smooth", Hands.smooth(wide), _old_hands_smooth(wide))
		for kind in ["both", "in", "out", "none"]:
			_same(bad, "Hands.ease_by " + kind, Hands.ease_by(wide, kind), _old_ease_by(wide, kind))
		_same(bad, "PenWay, PagePart, LegalPad smooth", Ease.smooth(u), _old_page_smooth(u))
		_same(bad, "a page's smooth with its clamp", Ease.smooth(wide), _old_page_smooth(clampf(wide, 0.0, 1.0)))
		_same(bad, "LegalPad.turn_progress", Ease.smooth(wide), _old_turn_progress(wide))
		_same(bad, "WebPage._ease_out", Ease.out_quad(wide), _old_ease_out(wide))
		_same(bad, "Track linear", Ease.by(Ease.Kind.LINEAR, u), _old_track(u, "linear"))
		_same(bad, "Track smooth", Ease.by(Ease.Kind.SMOOTH, u), _old_track(u, "smooth"))
		_same(bad, "Track in", Ease.by(Ease.Kind.IN_QUAD, u), _old_track(u, "in"))
		_same(bad, "Track out", Ease.by(Ease.Kind.OUT_QUAD, u), _old_track(u, "out"))
		_same(bad, "Track spike", Ease.by(Ease.Kind.SPIKE, u), _old_track(u, "spike"))
	_ok(bad.is_empty(), "what it replaced gives the same bits over the sweep (%s)" % ", ".join(bad.keys()))
	var differ := 0
	for i in range(1, SWEEP):
		var u := float(i) / SWEEP
		if Ease.smooth(u) != Ease.smoother(u):
			differ += 1
	_ok(differ > SWEEP * 0.9, "control: smooth and smoother differ at nearly every point of the sweep (%d)" % differ)


func _shapes() -> void:
	_ok(Ease.steps(0.0, 4) == 0.0 and Ease.steps(0.24, 4) == 0.0 and Ease.steps(0.25, 4) == 0.25 and Ease.steps(0.99, 4) == 0.75
		and Ease.steps(1.0, 4) == 1.0, "steps hold between their jumps")
	_ok(Ease.at(&"steps", 0.3) == 0.25, "steps take four where their shape gives none")
	var css := {0.1: 0.09479630571604324, 0.25: 0.40851059135539586, 0.5: 0.802403387584857, 0.75: 0.9604589783489741}
	var in_out := {0.1: 0.019722453548311196, 0.25: 0.1291619310473198, 0.5: 0.5, 0.9: 0.9802775464516889}
	var near := true
	for x in css:
		near = near and absf(Ease.bezier(x, 0.25, 0.1, 0.25, 1.0) - float(css[x])) < 1e-5
		near = near and absf(Ease.at(&"bezier", x) - float(css[x])) < 1e-5
	for x in in_out:
		near = near and absf(Ease.bezier(x, 0.42, 0.0, 0.58, 1.0) - float(in_out[x])) < 1e-5
	_ok(near, "a bezier meets CSS's ease and ease-in-out at known points (and is CSS's ease where its shape gives none)")
	var line := true
	for i in SWEEP + 1:
		var u := float(i) / SWEEP
		line = line and absf(Ease.bezier(u, 0.3, 0.3, 0.7, 0.7) - u) < 1e-6
	_ok(line, "a bezier with its handles on the diagonal is a line")
	var shape := Ease.shape_from(Ease.Kind.SPRING, [0.25])
	_ok(shape == Vector4(0.25, Ease.SPRING.y, 0.0, 0.0), "a written shape takes the places it gives, the rest the default")
	var top := 0.0
	for i in SWEEP + 1:
		top = maxf(top, Ease.spring(float(i) / SWEEP, 0.25, 3.0))
	_ok(absf(top - 1.25) < 0.03 and Ease.spring(1.0, 0.25, 3.0) == 1.0,
		"a spring's first swing goes past by about its overshoot and it ends at 1 (%.3f)" % top)


func _same(bad: Dictionary, what: String, got: float, want: float) -> void:
	if got != want:
		bad[what] = true


# The formulas as they were written where Ease now stands.

func _old_hands_smooth(x: float) -> float:
	var u := clampf(x, 0.0, 1.0)
	return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)


func _old_ease_by(x: float, kind: String) -> float:
	var u := clampf(x, 0.0, 1.0)
	match kind:
		"in":
			return u * u * u
		"out":
			return 1.0 - pow(1.0 - u, 3.0)
		"none":
			return u
	return _old_hands_smooth(u)


func _old_page_smooth(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)


func _old_turn_progress(u: float) -> float:
	var x := clampf(u, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _old_ease_out(u: float) -> float:
	var x := clampf(u, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x)


func _old_track(k: float, ease: String) -> float:
	match ease:
		"linear":
			return k
		"in":
			return k * k
		"out":
			return 1.0 - (1.0 - k) * (1.0 - k)
		"spike":
			return sin(PI * k)
		_:
			return smoothstep(0.0, 1.0, k)
