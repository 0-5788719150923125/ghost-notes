extends RefCounted
class_name Types

## Types - what a setting is, by inheritance (next/small_core.md). `data/types.json` is a tree of named types: each names its
## parent in `is` and writes only what differs - its `control` (how the one form draws it), `default`, `min`, `max`, `step`,
## `suffix`, `whole`, and `between` (how a value goes from one key to the next: `smooth`, `arc` the shortest way round, `step`,
## `mix` for a color). A row names a type and writes only what is its own:
##
##   {"type": "fraction", "label": "Flicker"}   ->   min 0, max 1, step 0.01, default 0, control "number"
##
## A LENGTH'S TYPE SAYS HOW MANY METERS ONE OF ITS NUMBERS IS (`meters`: 1 for `length`, 0.01 for `centimeters`), and is shown by
## it in the unit that suits it ([Measure]), as a speed is (`per` "s").
##
## so a step or a bound changed on a type reaches every row that leaves it to the type. A row's `default` is its own: where
## it writes none the value is unset (drawn or left alone), and the type's default is only where a form starts it. Each name is
## one type's own: there is no other name for a type. A row's `range` `[lo, hi]` is read as its `min` and `max`. An unknown type
## is an error that names it, never a guess. A roll's grid is its own (`roll`'s third number, [Roll]): a step changed on a type
## moves how a slider steps, never what a seed draws.
##
## Read once, on first use, under a lock: a part built on a worker resolves its rows too. Pure after that.
##
## Test: tests/core/types_unit.gd.

const PATH := "res://data/types.json"
## What a row may write that a type holds, merged under the row's own.
const INHERITED := ["control", "default", "min", "max", "step", "suffix", "whole", "log", "between", "meters", "per"]

static var _written := {}            # name -> its row as written
static var _merged := {}             # name -> its chain merged, `type` its own name
static var _loaded := false
static var _told := {}               # an unknown name already reported
static var _lock := Mutex.new()


## Every type as written, by name.
static func rows() -> Dictionary:
	_load()
	return _written


## Whether [param name] is a type.
static func known(name: String) -> bool:
	_load()
	return _written.has(name)


## Type [param name] with its chain merged: {} and an error for a name the tree does not have.
static func of(name: String) -> Dictionary:
	_load()
	_lock.lock()
	if not _merged.has(name):
		_merged[name] = _merge(name, [])
	var out: Dictionary = _merged[name]
	_lock.unlock()
	return out


## [param row] over its type's chain: every inherited key the row does not write taken from its type, `range` read as `min` and
## `max`, and `control` how the form draws it. A row with no `type` is returned as it is, `control` "data"; one naming no type
## is too, and the name reported.
static func resolve(row: Dictionary) -> Dictionary:
	var out := row.duplicate()
	var t := String(row.get("type", ""))
	if row.get("range") is Array and (row["range"] as Array).size() == 2:
		if not out.has("min"):
			out["min"] = row["range"][0]
		if not out.has("max"):
			out["max"] = row["range"][1]
	if t.is_empty():
		if not out.has("control"):
			out["control"] = "data"
		return out
	var base := of(t)
	if base.is_empty():
		out["control"] = "data"
		return out
	for k: String in INHERITED:
		if not out.has(k) and base.has(k):
			out[k] = base[k]
	return out


static func _merge(name: String, seen: Array) -> Dictionary:
	if not _written.has(name):
		if not _told.has(name):
			_told[name] = true
			push_error("ghost: Types - no type named '%s' (data/types.json)" % name)
		return {}
	if seen.has(name):
		push_error("ghost: Types - '%s' inherits from itself" % name)
		return {}
	var row: Dictionary = _written[name]
	var out := {}
	if row.has("is"):
		out = _merge(String(row["is"]), seen + [name]).duplicate()
	for k: Variant in row:
		if k != "is":
			out[k] = row[k]
	out["type"] = name
	return out


static func _load() -> void:
	if _loaded:
		return
	_lock.lock()
	if not _loaded:
		var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if got is Dictionary:
			_written = got
		else:
			push_error("ghost: Types - %s is not a JSON map" % PATH)
		_loaded = true
	_lock.unlock()
