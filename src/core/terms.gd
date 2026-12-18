extends RefCounted
class_name Terms

## Terms - a law's body: named terms in order, each a [Formula] that may read the names it is handed and the terms before it.
## [method compile] checks and compiles a list once; [method work] works it into a dictionary of numbers at one moment, and
## [method fast] makes it a script for a caller that works it many times. What is looped over (the moments of an act, the
## members of a group) is the caller's ([VerbLaws.strokes], [GroupLaws.baked]).
##
## A term may read `was_NAME`: term NAME's value a step before, for a caller that works the terms step after step ([method work]
## with `stepped`; the first step reads what the caller put under NAME, else 0). A list whose terms read one is stepped.
##
## A term is refused, naming it, where its formula does not compile (which also catches a term naming one after it), where its
## name is taken twice, begins `was_`, or is one of the handed names, a [constant Formula.CONSTANTS] or a
## [constant Formula.FUNCS]; a list past [constant MOST] terms is refused whole.

## Rows of numbers a caller sets (a law's or a bend's `takes`: each `{default, range}`), worked out: each [param given]'s value
## where it sets one, else its default, held to its range.
static func taken(takes: Dictionary, given: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in takes:
		var row: Dictionary = takes[k]
		var r: Array = row.get("range", [-INF, INF])
		out[String(k)] = clampf(float(given.get(k, row.get("default", 0.0))), float(r[0]), float(r[1]))
	return out


## The most terms a law may have, and the longest a term's formula may be (a longer one is a term waiting for a name).
const MOST := 64
const LONGEST := 60


## [param terms] (`[[name, formula], ...]`) compiled against the handed [param names]: `{ok, code, error, stepped}` - `code`
## `[[name, steps], ...]` for [method work], `error` which term is refused and why, `stepped` whether a term reads `was_NAME`.
static func compile(terms: Array, names: PackedStringArray) -> Dictionary:
	if terms.size() > MOST:
		return {"ok": false, "code": [], "error": "%d terms, past the most a law may have (%d)" % [terms.size(), MOST],
			"stepped": false}
	var was := PackedStringArray()
	for term: Variant in terms:
		was.append("was_" + String((term as Array)[0]))
	var known := names.duplicate()
	known.append_array(was)
	var out: Array = []
	var stepped := false
	for term: Variant in terms:
		var nm := String((term as Array)[0])
		var why := ""
		if nm.begins_with("was_"):
			why = "begins \"was_\", which names a term's value a step before"
		elif known.has(nm):
			why = "is a name handed to the law" if names.has(nm) else "is named twice"
		elif Formula.CONSTANTS.has(nm):
			why = "is one of the constants (%s)" % ", ".join(PackedStringArray(Formula.CONSTANTS.keys()))
		elif Formula.FUNCS.has(nm):
			why = "is the name of a function"
		if not why.is_empty():
			return {"ok": false, "code": [], "error": "the term \"%s\" %s" % [nm, why], "stepped": false}
		var made := Formula.compile(String((term as Array)[1]), known)
		if not bool(made["ok"]):
			return {"ok": false, "code": [], "error": "the term \"%s\" does not read: %s" % [nm, String(made["error"])],
				"stepped": false}
		for read: String in Formula.names_in(String((term as Array)[1])):
			stepped = stepped or was.has(read)
		out.append([nm, made["code"]])
		known.append(nm)
	return {"ok": true, "code": out, "error": "", "stepped": stepped}


## Each term of [param code] ([method compile]) worked in order into [param vars], which holds the handed names; [param stepped]:
## each term's value as [param vars] held it is handed first as `was_NAME` (a step after a step).
static func work(code: Array, vars: Dictionary, stepped := false) -> void:
	if stepped:
		for term: Array in code:
			vars["was_" + String(term[0])] = float(vars.get(term[0], 0.0))
	for term: Array in code:
		vars[term[0]] = Formula.run(term[1], vars)


## [param code] ([method compile], or some of its terms) made into a script that works it as compiled GDScript, some ten times
## faster than [method work], for a caller that works the same terms many times (a group's members at every moment, [GroupLaws]):
## its `run(v: PackedFloat64Array) -> PackedFloat64Array` reads each name it needs from `v` at its index in [param slots] (every
## name handed and every term, in one order) and writes each term back there. It works what [method work] works, to the bit:
## every function and operator as [method Formula.run] has it, a term that is no finite number 0. Made once a process for each
## code and slots (safe on any thread). Only numbers, slot indices and the functions of [constant Formula.FUNCS] reach its
## source, never a name or a formula's text, and [method closed] holds it to that: a source it refuses, or one that does not
## compile, is an error and the script of no terms (its `run` hands `v` back). Hand it only what [method compile] or
## [method Formula.compile] returned. [param stepped]: it first copies each of its terms into its `was_NAME` slot (where
## [param slots] has one), as [method work] does a step after a step.
static func fast(code: Array, slots: PackedStringArray, stepped := false) -> GDScript:
	var key := hash([code, slots, stepped])
	_lock.lock()
	var got: GDScript = _scripts.get(key)
	if got == null:
		if _scripts.size() >= KEPT:
			_scripts.clear()
		got = GDScript.new()
		var src := _source(code, slots, stepped)
		if not closed(src):
			push_error("Terms: a law's script names more than numbers, slots and the fixed functions; it works nothing")
			src = _source([], slots)
		got.source_code = src
		var err := got.reload()
		if err != OK:
			push_error("Terms: a law's script did not compile (%s); it works nothing" % error_string(err))
			got = GDScript.new()
			got.source_code = _source([], slots)
			got.reload()
		_scripts[key] = got
	_lock.unlock()
	return got


## [param code] ([method compile]) as lines of a shader's function: each term `float sN = ...;` at its index in [param slots],
## a term that is no finite number 0, every function as [method Formula._call] works it (`shaders/terms.gdshaderinc`, which the
## shader includes) but `pow` of a negative base by a fraction, which is 0 where [method work] makes the whole term 0. Every name
## a term reads must be a local already ([param local]: slot indices the caller declared, `float sN`). `{ok, lines, error}`: a
## term calling `noise` or `noise2` is refused (their hash is not the same number in a shader's 32 bits), and so is a source
## naming more than numbers, slots and the fixed functions ([constant _GLSL_CLOSED]).
static func glsl(code: Array, slots: PackedStringArray, local: Dictionary) -> Dictionary:
	var lines := PackedStringArray()
	var have := local.duplicate()
	for term: Array in code:
		for step: Array in term[1]:
			if int(step[0]) == Formula.CALL and String(step[1]) in ["noise", "noise2", "patch"]:
				return {"ok": false, "lines": lines, "error": "the term \"%s\" calls %s, which a shader cannot work as a law does"
					% [String(term[0]), String(step[1])]}
		var at := slots.find(String(term[0]))
		lines.append("float s%d = %s;" % [at, _infix(term[1], slots, have, PackedStringArray(), true)])
		lines.append("if (isnan(s%d) || isinf(s%d)) { s%d = 0.0; }" % [at, at, at])
		have[at] = true
	var words := RegEx.create_from_string("\\b[A-Za-z_]\\w*")
	var slot := RegEx.create_from_string("^s\\d+$")
	for line in lines:
		for m: RegExMatch in words.search_all(line):
			if not _GLSL_CLOSED.has(m.get_string()) and slot.search(m.get_string()) == null:
				return {"ok": false, "lines": PackedStringArray(), "error": "a term's shader names \"%s\"" % m.get_string()}
	return {"ok": true, "lines": lines, "error": ""}


## Every word a term's shader line ([method glsl]) may name.
const _GLSL_CLOSED := {"float": true, "if": true, "isnan": true, "isinf": true, "sin": true, "cos": true, "tan": true,
	"atan": true, "asin": true, "acos": true, "abs": true, "min": true, "max": true, "mix": true, "floor": true, "ceil": true,
	"sign": true, "exp": true, "degrees": true, "radians": true, "clamp": true, "terms_ov": true, "terms_md": true,
	"terms_cl": true, "terms_ea": true, "terms_pp": true, "terms_fr": true, "terms_sq": true, "terms_lg": true,
	"terms_st": true, "terms_ss": true, "terms_pw": true, "terms_rd": true}


## Whether [param source] (a [method _source]) names nothing but its own locals and slots, the fixed functions it writes and its
## helpers, in the lines that work the terms: so nothing of an agent's text runs as GDScript.
static func closed(source: String) -> bool:
	var words := RegEx.create_from_string("\\b[A-Za-z_]\\w*")
	var local := RegEx.create_from_string("^s\\d+$")
	for line: String in source.split("\n"):
		if line == "\treturn v":
			return true
		for m: RegExMatch in words.search_all(line):
			var w := m.get_string()
			if not _CLOSED.has(w) and local.search(w) == null:
				return false
	return false


## Every word [method closed] lets a made script's working lines name.
const _CLOSED := {"extends": true, "RefCounted": true, "static": true, "func": true, "run": true, "v": true,
	"PackedFloat64Array": true, "var": true, "float": true, "if": true, "not": true, "return": true, "is_finite": true,
	"_ov": true, "_md": true, "_cl": true, "_ea": true, "_pp": true, "_fr": true, "_sq": true, "_lg": true, "_st": true,
	"sin": true, "cos": true, "tan": true, "atan": true, "atan2": true, "asin": true, "acos": true, "clampf": true,
	"absf": true, "minf": true, "maxf": true, "lerpf": true, "floorf": true, "ceilf": true, "roundf": true, "signf": true,
	"pow": true, "exp": true, "smoothstep": true, "rad_to_deg": true, "deg_to_rad": true, "Formula": true, "noise1": true,
	"noise2": true, "patch": true}


## How many made scripts [method fast] keeps at once.
const KEPT := 64
static var _scripts := {}
static var _lock := Mutex.new()


## The source [method fast] compiles: each term a typed local, read names loaded first, each term written back; [param stepped],
## each of its terms copied into its `was_NAME` slot first.
static func _source(code: Array, slots: PackedStringArray, stepped := false) -> String:
	var lines := PackedStringArray(["extends RefCounted", "", "static func run(v: PackedFloat64Array) -> PackedFloat64Array:"])
	if stepped:
		for term: Array in code:
			var was := slots.find("was_" + String(term[0]))
			if was >= 0:
				lines.append("\tv[%d] = v[%d]" % [was, slots.find(String(term[0]))])
	var local := {}
	var body := PackedStringArray()
	for term: Array in code:
		var at := slots.find(String(term[0]))
		var expr := _infix(term[1], slots, local, lines)
		body.append("\tvar s%d: float = %s" % [at, expr])
		body.append("\tif not is_finite(s%d): s%d = 0.0" % [at, at])
		body.append("\tv[%d] = s%d" % [at, at])
		local[at] = true
	# (names read before any term is worked are loaded with the lines above the body: [method _infix] adds them)
	lines.append_array(body)
	lines.append("\treturn v")
	lines.append_array(_HELPERS)
	return "\n".join(lines) + "\n"


## Steps [param steps] ([method Formula.compile]) as one GDScript expression over locals `sN`; a name not yet [param local]
## is loaded from `v` by a line added to [param head].
static func _infix(steps: Array, slots: PackedStringArray, local: Dictionary, head: PackedStringArray, glsl := false) -> String:
	var st: Array[String] = []
	var lit: Array = []                       # per stack entry, its literal value, or null
	for step: Array in steps:
		var kind: int = step[0]
		if kind == Formula.NUM:
			var x := float(step[1])
			st.append(_num(x))
			lit.append(x)
		elif kind == Formula.VAR:
			var at := slots.find(String(step[1]))
			if at < 0:
				st.append("0.0")
				lit.append(0.0)
				continue
			if not local.has(at) and glsl:
				st.append("0.0")
				lit.append(0.0)
				continue
			if not local.has(at):
				head.append("\tvar s%d: float = v[%d]" % [at, at])
				local[at] = true
			st.append("s%d" % at)
			lit.append(null)
		elif kind == Formula.OP:
			var op: int = step[1]
			if op == Formula.NEG:
				st[-1] = "(-%s)" % st[-1]
				lit[-1] = null
				continue
			var b: String = st.pop_back()
			var bl: Variant = lit.pop_back()
			var a: String = st.pop_back()
			lit.pop_back()
			match op:
				Formula.PLUS: st.append("(%s + %s)" % [a, b])
				Formula.MINUS: st.append("(%s - %s)" % [a, b])
				Formula.TIMES: st.append("(%s * %s)" % [a, b])
				Formula.OVER:
					st.append("(%s / %s)" % [a, b] if bl != null and float(bl) != 0.0
						else ("terms_ov(%s, %s)" if glsl else "_ov(%s, %s)") % [a, b])
				Formula.MODULO: st.append(("terms_md(%s, %s)" if glsl else "_md(%s, %s)") % [a, b])
				_: st.append(("terms_pw(%s, %s)" if glsl else "pow(%s, %s)") % [a, b])
			lit.append(null)
		else:
			var n: int = step[2]
			var args: Array[String] = []
			for k in n:
				args.push_front(st.pop_back())
				lit.pop_back()
			st.append(_shaded(String(step[1]), args) if glsl else _called(String(step[1]), args))
			lit.append(null)
	return st[0] if st.size() == 1 else "0.0"


static func _num(x: float) -> String:
	if not is_finite(x):
		return "0.0"
	var t := var_to_str(x)
	return "(%s)" % t if x < 0.0 else t


## A call of [constant Formula.FUNCS]' [param f] on [param a], as [method Formula._call] works it.
static func _called(f: String, a: Array[String]) -> String:
	match f:
		"sin", "cos", "tan", "atan", "smoothstep", "pow", "atan2":
			return "%s(%s)" % [f, ", ".join(PackedStringArray(a))]
		"asin", "acos": return "%s(clampf(%s, -1.0, 1.0))" % [f, a[0]]
		"abs": return "absf(%s)" % a[0]
		"min": return "minf(%s, %s)" % [a[0], a[1]]
		"max": return "maxf(%s, %s)" % [a[0], a[1]]
		"clamp": return "_cl(%s, %s, %s)" % [a[0], a[1], a[2]]
		"lerp": return "lerpf(%s, %s, %s)" % [a[0], a[1], a[2]]
		"ease": return "_ea(%s)" % a[0]
		"pingpong": return "_pp(%s, %s)" % [a[0], a[1]]
		"fract": return "_fr(%s)" % a[0]
		"floor": return "floorf(%s)" % a[0]
		"ceil": return "ceilf(%s)" % a[0]
		"round": return "roundf(%s)" % a[0]
		"sqrt": return "_sq(%s)" % a[0]
		"exp": return "exp(minf(%s, 80.0))" % a[0]
		"log": return "_lg(%s)" % a[0]
		"sign": return "signf(%s)" % a[0]
		"step": return "_st(%s, %s)" % [a[0], a[1]]
		"mod": return "_md(%s, %s)" % [a[0], a[1]]
		"noise": return "Formula.noise1(%s)" % a[0]
		"noise2": return "Formula.noise2(%s, %s)" % [a[0], a[1]]
		"patch": return "Formula.patch(%s, %s)" % [a[0], a[1]]
		"deg": return "rad_to_deg(%s)" % a[0]
		"rad": return "deg_to_rad(%s)" % a[0]
	return "0.0"


## A call of [constant Formula.FUNCS]' [param f] on [param a] in a shader, as [method Formula._call] works it
## (`shaders/terms.gdshaderinc`); `noise` and `noise2` are 0 ([method glsl] refuses them first).
static func _shaded(f: String, a: Array[String]) -> String:
	match f:
		"sin", "cos", "tan", "atan": return "%s(%s)" % [f, a[0]]
		"atan2": return "atan(%s, %s)" % [a[0], a[1]]
		"asin", "acos": return "%s(clamp(%s, -1.0, 1.0))" % [f, a[0]]
		"abs": return "abs(%s)" % a[0]
		"min", "max": return "%s(%s, %s)" % [f, a[0], a[1]]
		"clamp": return "terms_cl(%s, %s, %s)" % [a[0], a[1], a[2]]
		"lerp": return "mix(%s, %s, %s)" % [a[0], a[1], a[2]]
		"smoothstep": return "terms_ss(%s, %s, %s)" % [a[0], a[1], a[2]]
		"pow": return "terms_pw(%s, %s)" % [a[0], a[1]]
		"ease": return "terms_ea(%s)" % a[0]
		"pingpong": return "terms_pp(%s, %s)" % [a[0], a[1]]
		"fract": return "terms_fr(%s)" % a[0]
		"floor", "ceil", "sign": return "%s(%s)" % [f, a[0]]
		"round": return "terms_rd(%s)" % a[0]
		"sqrt": return "terms_sq(%s)" % a[0]
		"exp": return "exp(min(%s, 80.0))" % a[0]
		"log": return "terms_lg(%s)" % a[0]
		"step": return "terms_st(%s, %s)" % [a[0], a[1]]
		"mod": return "terms_md(%s, %s)" % [a[0], a[1]]
		"deg": return "degrees(%s)" % a[0]
		"rad": return "radians(%s)" % a[0]
	return "0.0"


## What a made script's calls lean on, each as [method Formula.run] and [method Formula._call] have it.
const _HELPERS := ["", "static func _ov(a: float, b: float) -> float:", "\treturn a / b if b != 0.0 else 0.0",
	"static func _md(a: float, b: float) -> float:", "\treturn fposmod(a, b) if b != 0.0 else 0.0",
	"static func _cl(x: float, a: float, b: float) -> float:", "\treturn clampf(x, minf(a, b), maxf(a, b))",
	"static func _ea(x: float) -> float:", "\tvar c := clampf(x, 0.0, 1.0)", "\treturn c * c * c * (c * (c * 6.0 - 15.0) + 10.0)",
	"static func _pp(a: float, b: float) -> float:", "\treturn pingpong(a, b) if b != 0.0 else 0.0",
	"static func _fr(x: float) -> float:", "\treturn x - floorf(x)",
	"static func _sq(x: float) -> float:", "\treturn sqrt(x) if x >= 0.0 else 0.0",
	"static func _lg(x: float) -> float:", "\treturn log(x) if x > 0.0 else 0.0",
	"static func _st(e: float, x: float) -> float:", "\treturn 1.0 if x >= e else 0.0"]
