extends RefCounted
class_name FigureActions

## FigureActions - the actions a 3D figure of a class can act (next/figures_3d.md): key poses on a timeline, written once for
## the class, never for one body, so a goblin acts what a person acts. Those shipped with the app (data/figures/actions.json)
## and those kept in the library's `actions` shelf, an action a file, found by name the same way ([method row_of]); a take is
## an action and a seed ([FigureTake]). An action is written as actions.json's blurb says; [method checked] says what in one
## names something there is none of (a pose, a hand's shape, a face, a joint), as AN UNKNOWN NAME IS AN ERROR.
##
## Kept by a person's choice ([method keep]: the figure's view, or the animator working with them), never by itself.
## Test: tests/stage/figure_actions_unit.gd.

const FILE := "res://data/figures/actions.json"
const SHELF := "actions"
## The fields a kept action keeps.
const OWN := ["name", "label", "blurb", "class", "keys", "vary", "lag", "spring", "life", "settle", "by"]
## The most keys an action has, and the longest it runs (s).
const KEYS_MOST := 64
const LONGEST := 60.0

static var SHIPPED: Dictionary = _shipped()
## The kept ones: an action a file, listed and held until it changes ([Library]).
static var shelf := Library.new(SHELF, _read)


## The action named [param name], shipped or kept (a shipped one first), {} where there is none.
static func row_of(name: String) -> Dictionary:
	if SHIPPED.has(name):
		return SHIPPED[name]
	var e := shelf.find(name)
	if e.is_empty():
		return {}
	var out := {}
	for k: String in OWN:
		if e.has(k):
			out[k] = e[k]
	return out


## Every action's name: the shipped ones in their order, then the kept, sorted.
static func names() -> Array:
	var out: Array = SHIPPED.keys()
	for n: Variant in shelf.names():
		if not out.has(n):
			out.append(n)
	return out


## Whether [param name] is one the app comes with (it cannot be renamed, changed or taken away; it is kept again under another
## name).
static func shipped(name: String) -> bool:
	return SHIPPED.has(name)


## Action [param row] kept as [param name]: "" kept, else why not ([method checked]'s first fault, a shipped name, a session that
## cannot write the library).
static func keep(name: String, row: Dictionary) -> String:
	var n := name.strip_edges().left(FigurePoses.NAME_MOST)
	if n.is_empty():
		return "an action is kept under a name"
	if SHIPPED.has(n) or SHIPPED.has(Manuscript.slug(n)):
		return "\"%s\" is an action the app comes with: keep it under another name" % n
	var faults := checked(row)
	if not faults.is_empty():
		return faults[0]
	if not Library.writable():
		return "this session cannot write the library"
	var out := {"name": n, "class": String(row.get("class", FigureBody.CLASS))}
	for k: String in OWN:
		if row.has(k) and not out.has(k):
			out[k] = row[k]
	return shelf.write(n, out)


## The kept action [param name] taken to the trash: "" done, else why not.
static func forget(name: String) -> String:
	if SHIPPED.has(name):
		return "\"%s\" comes with the app" % name
	return shelf.remove(name)


## What is wrong with action [param row], each a line ([] for nothing): no keys, keys out of order or past [constant LONGEST], a
## pose, a side, a hand's shape, a face or a joint there is none of, a class other than the body's.
static func checked(row: Dictionary) -> Array:
	var out: Array = []
	if String(row.get("class", FigureBody.CLASS)) != FigureBody.CLASS:
		out.append("it is written for the class \"%s\": these figures are %s" % [row.get("class"), FigureBody.CLASS])
	var keys: Array = row.get("keys", []) if row.get("keys") is Array else []
	if keys.is_empty():
		out.append("it has no keys")
	if keys.size() > KEYS_MOST:
		out.append("it has %d keys: at most %d" % [keys.size(), KEYS_MOST])
	var last := -1.0
	for i in keys.size():
		if not (keys[i] is Dictionary):
			out.append("key %d is not a key" % (i + 1))
			continue
		var k: Dictionary = keys[i]
		var t := float(k.get("t", -1.0))
		if t < 0.0 or t > LONGEST:
			out.append("key %d's time %s is not between 0 and %d seconds" % [i + 1, k.get("t"), int(LONGEST)])
		elif t < last:
			out.append("key %d comes before the key written before it" % (i + 1))
		last = maxf(last, t)
		if not pose_known(k.get("pose")):
			out.append("key %d's pose \"%s\" is none there is" % [i + 1, k.get("pose", "")])
		elif k.get("pose") is Dictionary:
			for j: Variant in ((k["pose"] as Dictionary).get("turn", {}) as Dictionary):
				if not FigureBody.JOINTS.has(String(j)):
					out.append("key %d's pose turns \"%s\": no joint is called that" % [i + 1, j])
		if k.has("side") and not ["l", "r"].has(String(k["side"])):
			out.append("key %d's side \"%s\" is not l or r" % [i + 1, k["side"]])
		for h: Variant in (k.get("hands", {}) as Dictionary if k.get("hands") is Dictionary else {}):
			var shape := String((k["hands"] as Dictionary)[h])
			if not FigureBody.HANDS.has(shape):
				out.append("key %d's %s hand's shape \"%s\" is none there is" % [i + 1, h, shape])
		if k.get("face") is String and not FigureTake.FACES.has(String(k["face"])):
			out.append("key %d's face \"%s\" is none there is" % [i + 1, k["face"]])
		for j: Variant in (k.get("turn", {}) as Dictionary if k.get("turn") is Dictionary else {}):
			if not FigureBody.JOINTS.has(String(j)):
				out.append("key %d turns \"%s\": no joint is called that" % [i + 1, j])
	return out


## Whether key pose [param p] is one there is: a pose's name, shipped or kept, or a pose row written in the key (`{turn}`,
## `{reach}` or both, as a kept pose is written).
static func pose_known(p: Variant) -> bool:
	if p is Dictionary:
		return (p as Dictionary).get("turn") is Dictionary or (p as Dictionary).get("reach") is Dictionary
	return p is String and not String(p).is_empty() and FigureBody.has_pose(String(p))


static func _shipped() -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not (got is Dictionary):
		push_error("FigureActions: %s does not read" % FILE)
		return {}
	return ((got as Dictionary).get("actions", {}) as Dictionary)


static func _read(path: String) -> Dictionary:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (j is Dictionary) or not ((j as Dictionary).get("keys") is Array):
		return {}
	var e: Dictionary = j
	if not (e.get("name") is String):
		e["name"] = path.get_file().get_basename()
	return e
