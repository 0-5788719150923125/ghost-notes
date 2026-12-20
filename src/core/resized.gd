extends RefCounted
class_name Resized

## Resized - a formula ([Formula]) written again for lengths in another unit: the same arithmetic, its numbers changed and its
## names left as they are. Each name it reads is so many times what it was (`by`: name -> times, 1 where it is not told), and its
## own result is to be `to` times what it was:
##
##   lerp(28, 40, r2)          to 10                ->  lerp(280, 400, r2)
##   patch(x * 0.02, z * 0.02) x and z by 10        ->  patch(x * 0.002, z * 0.002)
##   step(6, clear)            clear by 10          ->  step(60, clear)
##   w * 1.5                   w by 10, to 10       ->  w * 1.5
##
## Worked down from the result: a sum asks the same of both its sides, a product shares it between them, a comparison asks only
## that its sides agree, and what takes a bare number (a sine, a noise, a whole number) is handed one. A number takes what is
## asked of it; only where there is none to take it is a `* 10` written in. Of the ways to share it, the one that writes least.
##
## [method formula] hands back the text as it was where nothing changes, and "" where it is no formula. Pure.
##
## Test: tests/core/resized_unit.gd.

## How many figures of a number are written: what a division leaves past them is dropped.
const FIGURES := 13
## Calls whose arguments and result are all in one unit.
const ALIKE := ["abs", "min", "max", "clamp", "mod", "pingpong"]
## Calls that only compare their arguments: in any one unit, the result is the same.
const COMPARED := ["step", "smoothstep", "atan2", "sign"]
const NEAR := 1.0e-12
## How tightly each operator binds (as [constant Formula.OPS]); a value, tightest.
const BINDS := {"+": 1, "-": 1, "*": 2, "/": 2, "%": 2, "neg": 3, "^": 4}
const TIGHT := 9


static func formula(text: String, by: Dictionary, to := 1.0) -> String:
	var asks := not is_one(to)
	if not asks:
		for n in Formula.names_in(text):
			asks = asks or not is_one(float(by.get(n, 1.0)))
	if not asks:
		return text
	var tree := parsed(text)
	if tree.is_empty():
		return ""
	return String(_written(tree, by, to, {})["text"])


## How many numbers [method formula] has to write into [param text]; 0 where it only changes those that are there.
static func cost(text: String, by: Dictionary, to := 1.0) -> int:
	var tree := parsed(text)
	return int(_written(tree, by, to, {})["cost"]) if not tree.is_empty() else 0


static func is_one(v: float) -> bool:
	return absf(v - 1.0) <= NEAR


# --- the tree --------------------------------------------------------------------------------------

## [param text] as a tree: `["num", value, as written]`, `["var", name]`, `["op", sign, ...sides]`, `["call", name, ...args]`;
## [] where it does not read.
static func parsed(text: String) -> Array:
	var names := Formula.names_in(text)
	var got := Formula.compile(text, names)
	if not bool(got["ok"]):
		return []
	# (constants are numbers once compiled: they are told apart by a name no formula can write)
	var st: Array = []
	var signs := {}
	for k: String in Formula.OP_CODES:
		signs[Formula.OP_CODES[k]] = k
	for s: Array in got["code"]:
		match int(s[0]):
			Formula.NUM:
				st.append(["num", float(s[1])])
			Formula.VAR:
				st.append(["var", String(s[1])])
			Formula.OP:
				var op := String(signs[int(s[1])])
				var b: Array = st.pop_back()
				if op == "neg":
					st.append(["num", -float(b[1])] if b[0] == "num" else ["op", "neg", b])
				else:
					st.append(["op", op, st.pop_back(), b])
			Formula.CALL:
				var args: Array = []
				for i in int(s[2]):
					args.push_front(st.pop_back())
				st.append(["call", String(s[1])] + args)
	return st[0] if st.size() == 1 else []


# What the units of node `n` are by themselves, every one a name in it is read in: the values worth asking of it.
static func _own(n: Array, by: Dictionary, out: Dictionary) -> void:
	match String(n[0]):
		"var":
			out[float(by.get(n[1], 1.0))] = true
		"op", "call":
			for i in range(2, n.size()):
				_own(n[i], by, out)


# Node `n` written so it is `to` times what it was: `{text, binds, cost}`, `cost` how many `* k` had to be written in.
static func _written(n: Array, by: Dictionary, to: float, kept: Dictionary) -> Dictionary:
	var id := [n, to]
	if kept.has(id):
		return kept[id]
	var out := {}
	match String(n[0]):
		"num":
			out = _scaled(float(n[1]), to)
		"var":
			out = _times({"text": String(n[1]), "binds": TIGHT, "cost": 0}, to / float(by.get(n[1], 1.0)))
		"op":
			out = _op(n, by, to, kept)
		"call":
			out = _call(n, by, to, kept)
	kept[id] = out
	return out


# (a constant is changed last of all: `pi / 80`, never 0.314 of something)
static func _scaled(v: float, to: float) -> Dictionary:
	var out := _num(Measure.rounded(v * to, FIGURES) if not is_one(to) else v)
	if not is_one(to) and String(_num(v)["text"]) in Formula.CONSTANTS:
		out["cost"] = 1
	return out


static func _num(v: float) -> Dictionary:
	for k: String in Formula.CONSTANTS:
		if v == float(Formula.CONSTANTS[k]):
			return {"text": k, "binds": TIGHT, "cost": 0}
	return {"text": Measure.number(v), "binds": TIGHT if v >= 0.0 else int(BINDS["neg"]), "cost": 0}


static func _times(d: Dictionary, k: float) -> Dictionary:
	k = Measure.rounded(k, FIGURES)
	if is_one(k):
		return d
	return {"text": "%s * %s" % [_held(d, 2), Measure.number(k)], "binds": 2, "cost": int(d["cost"]) + 1}


# `d` in parentheses where it binds looser than `least`.
static func _held(d: Dictionary, least: int) -> String:
	return String(d["text"]) if int(d["binds"]) >= least else "(%s)" % d["text"]


static func _op(n: Array, by: Dictionary, to: float, kept: Dictionary) -> Dictionary:
	var op := String(n[1])
	if op == "neg":
		var one := _written(n[2], by, to, kept)
		return {"text": "-" + _held(one, 4), "binds": 3, "cost": one["cost"]}
	if op == "^":
		# (a power is worked on bare numbers, or, where it is a number itself, on any unit: its own power comes out)
		var up := _written(n[3], by, 1.0, kept)
		var tries := {1.0: true}
		var by_num := float(n[3][1]) if n[3][0] == "num" else 0.0
		if by_num != 0.0:
			_own(n[2], by, tries)
			tries[pow(to, 1.0 / by_num)] = true
		var least := {}
		for u: float in tries:
			var base := _written(n[2], by, u, kept)
			var got := _times({"text": "%s ^ %s" % [_held(base, TIGHT), _held(up, 4)], "binds": 4,
				"cost": int(base["cost"]) + int(up["cost"])}, to / pow(u, by_num) if by_num != 0.0 else to)
			if least.is_empty() or int(got["cost"]) < int(least["cost"]):
				least = got
		return least
	if op in ["+", "-", "%"]:
		return _pair(op, _written(n[2], by, to, kept), _written(n[3], by, to, kept))
	# a product's two sides share what is asked: either side as it is of itself, the other the rest
	var best := {}
	var asks := {1.0: true, to: true}
	var left := {}
	var right := {}
	_own(n[2], by, left)
	_own(n[3], by, right)
	for f: float in left:
		asks[f] = true
	for f: float in right:
		asks[to / f if op == "*" else to * f] = true
	for a: float in asks:
		var b := to / a if op == "*" else a / to
		var got := _pair(op, _written(n[2], by, a, kept), _written(n[3], by, b, kept))
		if best.is_empty() or int(got["cost"]) < int(best["cost"]):
			best = got
	return best


static func _pair(op: String, a: Dictionary, b: Dictionary) -> Dictionary:
	# (times one is nothing said)
	if op in ["*", "/"] and String(b["text"]) == "1":
		return a
	if op == "*" and String(a["text"]) == "1":
		return b
	var binds: int = BINDS[op]
	var right := _held(b, binds + (0 if op in ["+", "*"] else 1))
	# (a side below 0 after a sign reads as one thing)
	if right.begins_with("-"):
		right = "(%s)" % right
	return {"text": "%s %s %s" % [_held(a, binds), op, right], "binds": binds, "cost": int(a["cost"]) + int(b["cost"])}


static func _call(n: Array, by: Dictionary, to: float, kept: Dictionary) -> Dictionary:
	var f := String(n[1])
	var args := n.slice(2)
	if f in ALIKE:
		return _said(f, args.map(func(a: Array) -> Dictionary: return _written(a, by, to, kept)))
	if f == "lerp":
		return _said(f, [_written(args[0], by, to, kept), _written(args[1], by, to, kept), _written(args[2], by, 1.0, kept)])
	if f in COMPARED:
		var own := {}
		_own(n, by, own)
		own[1.0] = true
		var best := {}
		for u: float in own:
			var got := _said(f, args.map(func(a: Array) -> Dictionary: return _written(a, by, u, kept)))
			if best.is_empty() or int(got["cost"]) < int(best["cost"]):
				best = got
		return _times(best, to)
	if f == "sqrt":
		return _said(f, [_written(args[0], by, to * to, kept)])
	return _times(_said(f, args.map(func(a: Array) -> Dictionary: return _written(a, by, 1.0, kept))), to)


static func _said(f: String, args: Array) -> Dictionary:
	var cost := 0
	var texts := PackedStringArray()
	for a: Dictionary in args:
		texts.append(String(a["text"]))
		cost += int(a["cost"])
	return {"text": "%s(%s)" % [f, ", ".join(texts)], "binds": TIGHT, "cost": cost}
