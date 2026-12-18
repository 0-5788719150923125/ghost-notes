extends "res://tests/unit_ok_case.gd"

## terms_unit - a law's body, named terms in order ([code]src/core/terms.gd[/code]). No renderer.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=terms_unit`)
##
## - Three terms, each reading the handed names and the terms before it, work to the numbers worked by hand.
## - A term named as a constant (`e`) is refused by its name (control: the same term under another name compiles).
## - A term naming one after it does not compile (control: the same terms in order do).
## - A name taken twice, a handed name, a function's name and a list past the most are refused.
## - Made fast ([method Terms.fast]), terms work to the bit what [method Terms.work] works: every function and operator, over
##   numbers that divide by zero, leave a function's domain and overflow, the handed names in any order of slots and some terms
##   worked by one script and the rest by another. The control: a script whose `-` is turned to `+` disagrees.
## - A made script names only numbers, slots and the fixed functions ([method Terms.closed]): a law calling every function,
##   its terms and names called `os`, `load`, `get_tree` and `instance_from_id`, makes a source that passes and holds none of
##   those words. The control: the same source with a line calling `OS` appended fails.
## - As a shader's lines ([method Terms.glsl]), a law calling every function but noise names only its slots and the fixed
##   functions, and a term calling `noise` is refused (control: the same term calling `sin` is not).


func _initialize() -> void:
	print("terms_unit")
	var three := [["a", "t * 2"], ["b", "a + k"], ["c", "a * b - 1"]]
	var made := Terms.compile(three, PackedStringArray(["t", "k"]))
	var vars := {"t": 1.5, "k": 4.0}
	if bool(made["ok"]):
		Terms.work(made["code"], vars)
	_ok(bool(made["ok"]) and is_equal_approx(float(vars.get("a", NAN)), 3.0) and is_equal_approx(float(vars.get("b", NAN)), 7.0)
		and is_equal_approx(float(vars.get("c", NAN)), 20.0), "three terms work to the numbers worked by hand (a 3, b 7, c 20)")

	var as_e := Terms.compile([["e", "t * 0.8"], ["w", "t * e"]], PackedStringArray(["t"]))
	_ok(not bool(as_e["ok"]) and String(as_e["error"]).contains("\"e\""),
		"a term named as a constant is refused by its name (%s)" % String(as_e["error"]))
	_ok(bool(Terms.compile([["oval", "t * 0.8"], ["w", "t * oval"]], PackedStringArray(["t"]))["ok"]),
		"control: the same term under another name compiles")

	var later := Terms.compile([["a", "b + 1"], ["b", "t"]], PackedStringArray(["t"]))
	_ok(not bool(later["ok"]) and String(later["error"]).contains("\"a\""), "a term naming one after it does not compile")
	_ok(bool(Terms.compile([["b", "t"], ["a", "b + 1"]], PackedStringArray(["t"]))["ok"]), "control: the same terms in order do")

	var twice := Terms.compile([["a", "t"], ["a", "t * 2"]], PackedStringArray(["t"]))
	var handed := Terms.compile([["t", "1"]], PackedStringArray(["t"]))
	var called := Terms.compile([["sin", "1"]], PackedStringArray())
	var many: Array = []
	for i in Terms.MOST + 1:
		many.append(["n%d" % i, "1"])
	_ok(not bool(twice["ok"]) and not bool(handed["ok"]) and not bool(called["ok"])
		and not bool(Terms.compile(many, PackedStringArray())["ok"]),
		"a name taken twice, a handed name, a function's name and a list past the most are refused")
	_fast()
	_closed()
	_glsl()
	quit(1 if _fails > 0 else 0)


## A law's terms as a shader's lines: only slots and fixed functions, noise refused.
func _glsl() -> void:
	var calls: Array = []
	for f: String in Formula.FUNCS:
		if f in ["noise", "noise2", "patch"]:
			continue
		var args := PackedStringArray()
		for k in int(Formula.FUNCS[f]):
			args.append("os + %d" % k)
		calls.append(["load_%s" % f, "%s(%s) / os %% 2 ^ os" % [f, ", ".join(args)]])
	var slots := PackedStringArray(["os"])
	for c: Array in calls:
		slots.append(String(c[0]))
	var made := Terms.compile(calls, PackedStringArray(["os"]))
	var lines := Terms.glsl(made["code"], slots, {0: true})
	var text := "\n".join(lines["lines"])
	var named := RegEx.create_from_string("\\b(os|load_\\w*)\\b").search(text) != null
	_ok(bool(made["ok"]) and bool(lines["ok"]) and not named and text.count("float s") == calls.size(),
		"a law calling every function, as shader lines, names only slots and fixed functions (%s)" % String(lines["error"]))
	var noisy := Terms.compile([["n", "noise(t)"]], PackedStringArray(["t"]))
	var calm := Terms.compile([["n", "sin(t)"]], PackedStringArray(["t"]))
	var slots2 := PackedStringArray(["t", "n"])
	_ok(not bool(Terms.glsl(noisy["code"], slots2, {0: true})["ok"]), "a term calling noise is refused as shader lines")
	_ok(bool(Terms.glsl(calm["code"], slots2, {0: true})["ok"]), "control: the same term calling sin is not")


## A made script holds no name of the law's: its terms' and its handed names never reach the source.
func _closed() -> void:
	var calls := PackedStringArray()
	for f: String in Formula.FUNCS:
		var args := PackedStringArray()
		for k in int(Formula.FUNCS[f]):
			args.append("load")
		calls.append("%s(%s)" % [f, ", ".join(args)])
	var terms: Array = []
	for k in calls.size():
		terms.append(["t%d" % k, calls[k]])
	terms.append(["os", "load + get_tree"])
	terms.append(["instance_from_id", "os * 2"])
	var names := PackedStringArray(["load", "get_tree"])
	var made := Terms.compile(terms, names)
	var slots := names.duplicate()
	for t: Array in terms:
		slots.append(String(t[0]))
	var src := Terms._source(made["code"], slots) if bool(made["ok"]) else ""
	var named := false
	for w: String in ["os", "load", "get_tree", "instance_from_id"]:
		named = named or RegEx.create_from_string("\\b%s\\b" % w).search(src) != null
	_ok(bool(made["ok"]) and Terms.closed(src) and not named,
		"a law calling every function, its names os, load, get_tree and instance_from_id, makes a closed source naming none (%s)"
			% String(made.get("error", "")))
	var opened := src.replace("\treturn v", "\tvar s9: float = OS.get_ticks_msec()\n\treturn v")
	_ok(not Terms.closed(opened), "control: the same source with a line calling OS is not closed")


## Every function and operator, worked by [method Terms.work] and by [method Terms.fast]'s script, over awkward numbers.
func _fast() -> void:
	var terms := [["a", "sin(x) + cos(y) * tan(x / 3) - atan(y)"], ["b", "asin(x) + acos(y * 2) + atan2(y, x)"],
		["c", "abs(x - y) + min(x, y) * max(x, 2) + clamp(y, 1, -1)"], ["d", "lerp(a, b, 0.3) + smoothstep(0, 1, x)"],
		["e2", "ease(y) + pingpong(x, y) + fract(x * 7.5) + floor(y) + ceil(x)"],
		["f", "round(y * 3.4) + sqrt(x) + pow(y, 0.5) + exp(x * 100) + log(y)"],
		["g", "sign(x) + step(0.2, y) + mod(x, y) + noise(x * 9) + noise2(x, y)"],
		["h", "deg(x) - rad(y) + x / y + x % y - x ^ 2 - -y + 1 / (x - x)"], ["k", "a + b * c - d / e2 + f * g - h"],
		["big", "exp(1000) * 0 + sqrt(-1) + 1e308 * 10"]]
	var names := PackedStringArray(["x", "y"])
	var made := Terms.compile(terms, names)
	var slots := PackedStringArray(["y", "x"])
	for t: Array in terms:
		slots.append(String(t[0]))
	var code: Array = made["code"]
	var whole := Terms.fast(code, slots)
	var first := Terms.fast(code.slice(0, 4), slots)
	var rest := Terms.fast(code.slice(4), slots)
	var same := true
	var split_same := true
	var worst := ""
	for x: float in [0.0, 0.25, -0.7, 1.0, 3.5, -12.0, 1e-9]:
		for y: float in [0.0, 0.5, -0.25, 2.0, 1e-12, -3.0]:
			var vars := {"x": x, "y": y}
			Terms.work(code, vars)
			var v := PackedFloat64Array()
			v.resize(slots.size())
			v[0] = y
			v[1] = x
			var w: PackedFloat64Array = whole.call(&"run", v.duplicate())
			var s2: PackedFloat64Array = rest.call(&"run", first.call(&"run", v.duplicate()))
			for t: Array in terms:
				var k := slots.find(String(t[0]))
				var want := float(vars[t[0]])
				if w[k] != want:
					same = false
					worst = "%s at x %s y %s: %s, not %s" % [t[0], x, y, w[k], want]
				split_same = split_same and s2[k] == want
	_ok(same and split_same, "made fast, the terms work to the bit what work() works, whole and split in two (%s)" % worst)
	var wrong := GDScript.new()
	wrong.source_code = Terms._source(code, slots).replace(" - ", " + ")
	wrong.reload()
	var v := PackedFloat64Array()
	v.resize(slots.size())
	v[0] = 0.5
	v[1] = 0.25
	var vars := {"x": 0.25, "y": 0.5}
	Terms.work(code, vars)
	var got: PackedFloat64Array = wrong.call(&"run", v)
	_ok(got[slots.find("k")] != float(vars["k"]), "control: a script with its - turned to + disagrees (%s, %s)"
		% [got[slots.find("k")], vars["k"]])
