extends "res://tests/unit_case.gd"

## pause_curve_unit - that the Pause dial's curve ([method Delivery.pause_multiplier], [method Delivery.rest_for]) is the
## one the Piper host keeps: every case of hosts/voice/pause_cases.json (a dial scale, a mark's dwell and top-up, how much
## longer a rest is and the rest itself), read by hosts/voice/test_pause_curve.py for piper.py too, holds here within 1e-9 -
## the dial under 0, at 1, and at and past its ceiling - and the gain and ceiling are the cases'. The control: the curve with
## no ceiling misses the cases past 10, so the clamp is what they hold.
##
## Run: a unit of tests/voice/voice_units_check.gd (`-- --only=pause_curve_unit`)

const CASES := "res://hosts/voice/pause_cases.json"
const NEAR := 1e-9

var fails := 0


func _init() -> void:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(CASES))
	_ok(doc is Dictionary and ((doc as Dictionary).get("cases", []) as Array).size() > 0, "the cases are read (%s)" % CASES)
	if doc is Dictionary:
		var d: Dictionary = doc
		_ok(Delivery.PAUSE_GAIN == float(d["pause_gain"]), "the gain is the cases' (%s)" % Delivery.PAUSE_GAIN)
		_ok(Delivery.MAX_PAUSE_SCALE == float(d["max_pause_scale"]), "the dial's ceiling is the cases' (%s)"
			% Delivery.MAX_PAUSE_SCALE)
		var cases: Array = d["cases"]
		var missed := _misses(cases, func(scale: float) -> float: return Delivery.pause_multiplier(scale),
			func(top_up: float, dwell: float, scale: float) -> float: return Delivery.rest_for(top_up, dwell, scale))
		_ok(missed.is_empty(), "every one of %d cases' multiplier and rest (missed: %s)" % [cases.size(), str(missed)])
		# ...the control: no ceiling
		var free := func(scale: float) -> float: return pow(maxf(scale, 0.0), Delivery.PAUSE_GAIN)
		var free_rest := func(top_up: float, dwell: float, scale: float) -> float:
			var m: float = free.call(scale)
			return maxf(0.0, top_up) if is_equal_approx(m, 1.0) else maxf(0.0, (dwell + top_up) * m - dwell)
		var over := {}
		for m: Variant in _misses(cases, free, free_rest):
			over[float((m as Array)[0])] = true
		_ok(not over.is_empty() and float(over.keys().min()) > Delivery.MAX_PAUSE_SCALE,
			"the control: the curve with no ceiling misses only the cases past it (at %s)" % str(over.keys()))
	print("pause_curve_unit: %s (%d failure%s)" % ["ALL OK" if fails == 0 else "FAILED", fails, "" if fails == 1 else "s"])
	quit(1 if fails > 0 else 0)


## The cases [param multiplier] (a dial scale to how much longer a rest is) and [param rest] (top-up, dwell, scale to
## seconds) put elsewhere than they say: `[scale, dwell, multiplier, rest, wanted]` each.
static func _misses(cases: Array, multiplier: Callable, rest: Callable) -> Array:
	var out: Array = []
	for c: Variant in cases:
		var cd: Dictionary = c
		var scale := float(cd["scale"])
		var m := float(multiplier.call(scale))
		var r := float(rest.call(float(cd["top_up"]), float(cd["dwell"]), scale))
		if absf(m - float(cd["multiplier"])) > NEAR or absf(r - float(cd["rest"])) > NEAR:
			out.append([scale, float(cd["dwell"]), m, r, float(cd["rest"])])
	return out


func _ok(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL: " + what)
