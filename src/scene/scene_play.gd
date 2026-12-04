extends RefCounted
class_name ScenePlay

## ScenePlay - the one player of a scene written as data: its declaration ([member GhostScene.declaration], found by the
## scene file's name, `data/scenes/<pick key>.json`) built from the scene's seed into [Layer]s and played every frame.
## [GhostScene] hands a declared scene's build, update and draw here; its file stays for its name.
##
## A declaration is a row (`label`, `blurb`) with:
##
##   framing   "field" or "subject" ([member GhostScene.framing])
##   fields    what a storyboard entry may tell it, by name: a number (`type` a [Types] name, `range` [lo, hi]) or a choice
##             (`type` "choice", `options` the name of one of its tables, `names` another for index options), each read by
##             [method GhostScene.number] and [method GhostScene.choice]
##   tables    its own tables, each `{blurb, rows}`: a choice's options, what a `pick` draws among
##   steps     in order, each a `let` (a value given a name the rest may read) or a `layer` ([Layer] key, `set` its settings,
##             and optionally `when` a value that must hold, `chance` it is made at all, `repeat` how many, `index` the count)
##   view      the camera's drift each frame: `move` and `zoom` ([method GhostScene.drift_view])
##   params    the definition it reports ([member GhostScene.params]), by name
##
## A value is a constant (a number, words, a toggle, a list) or a row naming its source, then its mapping ([ShowValue]):
##
##   {"of": "air.count"}            a let, a row of it, an item of a list (`air.range.0`) or a part of the scene's Scheme
##                                  (`scheme.hue`, `.accent`, `.sat`, ...); `is` beside a source asks whether it equals a value
##   {"roll": [0.1, 0.2]}           drawn from the seed in a range, or a range a let holds; a whole `type` draws whole numbers
##   {"field": "haze"}              a setting an entry may tell, else drawn ([method GhostScene.number], `choice`)
##   {"pick": "airs"}               a row of a table, drawn
##   {"chance": 0.6}                true that often
##   {"scheme": ["teal", "ash"]}    a [Scheme] drawn among those moods, or "any"; `vary` and `hue_at` ask the let `scheme`
##   {"if": v, "then": a, "else": b}  only the value taken is worked out (and draws); a `let` may be one
##   {"signal": ...} {"keys": ...}  a value that moves as the show plays: only where one is read each frame (`view`)
##
## EVERY DRAW HAPPENS WHERE IT IS WRITTEN, in the order written (a layer's settings in their order, then the layer's own
## draws; a value's source before its mapping's; `view` and `params` after the steps), so a coded scene ported to a
## declaration draws what it drew and the same seed plays the same show. AN UNKNOWN NAME IS AN ERROR (a layer, a layer's
## setting, a let, a table, a field, a mood), reported and named in [member error]; a setting that failed is left to the layer.
##
## The declaration is read once and held ([method GhostScene.declaration_of]). What a frame runs reads typed fields
## ([method ShowValue.at]).
##
## Test: tests/scene/scene_play_unit.gd.

## What the repeat of a layer step calls its count, from 0.
const INDEX := "index"
## A number's mapping, worked out in this order after its source ([method ShowValue.mapped]).
const MAPPING := ["times", "over", "plus", "wrap", "min", "max"]

## What was wrong with the declaration: "" for nothing.
var error := ""

var _decl := {}
var _name := ""
var _lets := {}
var _scene: GhostScene                  # while it builds
var _rng: RandomNumberGenerator         # while it builds
var _move := ShowValue.constant(0.05)
var _zoom := ShowValue.constant(0.08)
var _now := ShowValue.Now.new()


## Build [param scene]'s declaration into it from [param rng]: its layers added, its framing set; the params it reports.
func build(scene: GhostScene, rng: RandomNumberGenerator) -> Dictionary:
	_decl = scene.declaration
	_name = scene.scene_name if not scene.scene_name.is_empty() \
		else String(scene.get_script().resource_path).get_file().get_basename()
	_scene = scene
	_rng = rng
	_lets = {}
	scene.framing = String(_decl.get("framing", "subject"))
	for step in _decl.get("steps", []):
		if not step is Dictionary:
			_fail("a step is a row: %s" % str(step))
		elif (step as Dictionary).has("let"):
			_let(step)
		elif (step as Dictionary).has("layer"):
			_layer(step)
		else:
			_fail("a step is a `let` or a `layer`: %s" % JSON.stringify(step))
	var view: Dictionary = _decl.get("view", {})
	_move = _over_time(view.get("move", 0.05))
	_zoom = _over_time(view.get("zoom", 0.08))
	var out := {}
	var params: Dictionary = _decl.get("params", {})
	for k in params:
		out[k] = _value(params[k])
	_scene = null
	_rng = null
	return out


## A frame: the organic clock, the camera's drift, the layers.
func update(scene: GhostScene, f: AudioFeatures, delta: float) -> void:
	_now.frame += 1
	_now.dt = delta
	_now.features = f
	_now.t = scene.feed.show_time() if scene.feed != null else _now.t + delta
	scene.tick(f, delta)
	scene.drift_view(f, float(_move.at(_now)), float(_zoom.at(_now)))
	scene.update_layers(f, delta)
	scene.queue_redraw()


## Paint the layers through the scene's view.
func draw(scene: GhostScene) -> void:
	scene.begin_draw()
	scene.draw_layers()


# ---------------------------------------------------------------------------
# The steps
# ---------------------------------------------------------------------------

func _let(step: Dictionary) -> void:
	var name := String(step["let"])
	if name == INDEX:
		_fail("a let may not be named '%s': a repeat's count is" % INDEX)
	_lets[name] = _value(step)


func _layer(step: Dictionary) -> void:
	var key := String(step["layer"])
	if not Layer.REGISTRY.has(key):
		_fail("no layer named '%s'" % key)
		return
	var set: Dictionary = step.get("set", {})
	var rows := Layer.fields_of(key)
	for k in set:
		if not rows.has(k):
			_fail("the layer '%s' has no setting '%s'" % [key, k])
	if step.has("when") and not _truthy(_value(step["when"])):
		return
	if step.has("chance"):
		var r := _rng.randf()
		if not r < float(_value(step["chance"])):
			return
	var repeats := step.has("repeat")
	var n := int(_value(step["repeat"])) if repeats else 1
	for i in n:
		if repeats:
			_lets[INDEX] = i
		var cfg := {}
		for k in set:
			var v: Variant = _value(set[k])
			if v != null and rows.has(k):        # what failed is reported, and the layer keeps its own
				cfg[k] = v
		_scene.add_layer(key, _rng, cfg)
	_lets.erase(INDEX)


# ---------------------------------------------------------------------------
# Values
# ---------------------------------------------------------------------------

## [param v] worked out now, drawing what it draws: a constant as it is, a row by its source and then its mapping.
func _value(v: Variant) -> Variant:
	if not v is Dictionary:
		return v
	var d: Dictionary = v
	var x: Variant = null
	if d.has("of"):
		x = _of(String(d["of"]))
	elif d.has("roll"):
		x = _roll(d)
	elif d.has("field"):
		x = _field(String(d["field"]))
	elif d.has("pick"):
		x = _pick(d["pick"])
	elif d.has("chance"):
		var r := _rng.randf()
		x = r < float(_value(d["chance"]))
	elif d.has("scheme"):
		x = _scheme(d["scheme"])
	elif d.has("vary"):
		var s := _the_scheme()
		x = s.vary(_rng, float(_value(d["vary"]))) if s != null else 0.0
	elif d.has("hue_at"):
		var s := _the_scheme()
		var at: Array = d["hue_at"]
		x = s.hue_at(int(_value(at[0])), int(_value(at[1]))) if s != null and at.size() == 2 else 0.0
	elif d.has("if"):
		x = _value(d.get("then") if _truthy(_value(d["if"])) else d.get("else"))
	elif d.has("v"):
		x = d["v"]
	elif d.has("signal") or d.has("keys"):
		_fail("a value that moves as the show plays is read each frame (`view`), never told once: %s" % JSON.stringify(d))
		return null
	else:
		_fail("a value names its source (of, roll, field, pick, chance, scheme, vary, hue_at, if, v): %s" % JSON.stringify(d))
		return null
	if d.has("is"):
		return _same(x, _value(d["is"]))
	if not (x is float or x is int):
		return x
	var mapping := {}
	for k in MAPPING:
		if d.has(k):
			mapping[k] = float(_value(d[k]))
	if mapping.is_empty() and not d.has("type"):
		return x
	return ShowValue.mapped(x, mapping, String(d.get("type", "number")))


## A value read each frame: a signal or keys as they are, anything else worked out now and held.
func _over_time(v: Variant) -> ShowValue:
	if v is Dictionary and ((v as Dictionary).has("signal") or (v as Dictionary).has("keys")):
		var s := ShowValue.of(v)
		if not s.error.is_empty():
			_fail(s.error)
		return s
	return ShowValue.constant(_value(v))


func _of(path: String) -> Variant:
	var parts := path.split(".")
	if not _lets.has(parts[0]):
		_fail("no value named '%s' (a let not yet made, or none)" % parts[0])
		return null
	var v: Variant = _lets[parts[0]]
	for i in range(1, parts.size()):
		var k := parts[i]
		if v is Dictionary and (v as Dictionary).has(k):
			v = (v as Dictionary)[k]
		elif v is Array and k.is_valid_int() and int(k) >= 0 and int(k) < (v as Array).size():
			v = (v as Array)[int(k)]
		elif v is Object and k in v:
			v = (v as Object).get(k)
		else:
			_fail("'%s' has no '%s'" % [path, k])
			return null
	return v


func _roll(d: Dictionary) -> Variant:
	var r: Variant = d["roll"]
	var span: Variant = [_value(r[0]), _value(r[1])] if r is Array and (r as Array).size() == 2 else _value(r)
	if not (span is Array and (span as Array).size() == 2):
		_fail("a roll is drawn in [lo, hi]: %s" % JSON.stringify(d))
		return 0.0
	if _whole(String(d.get("type", "number"))):
		return _rng.randi_range(int(span[0]), int(span[1]))
	return _rng.randf_range(float(span[0]), float(span[1]))


func _pick(p: Variant) -> Variant:
	var rows: Variant = _table(String(p)) if p is String else _value(p)
	if rows is Dictionary and not (rows as Dictionary).is_empty():
		var keys: Array = (rows as Dictionary).keys()
		return _named_row(rows, keys[_rng.randi() % keys.size()])
	if rows is Array and not (rows as Array).is_empty():
		return rows[_rng.randi() % (rows as Array).size()]
	_fail("nothing to pick among: %s" % str(p))
	return null


func _scheme(s: Variant) -> Scheme:
	if s is String and s == "any":
		return Scheme.pick(_rng)
	var names: Variant = s if s is Array else _value(s)
	if not names is Array:
		_fail("a scheme is drawn among moods, or \"any\": %s" % str(s))
		return Scheme.pick(_rng)
	for n in names:
		if not Scheme.MOODS.has(String(n)):
			_fail("no mood named '%s' (Scheme.MOODS)" % n)
	return Scheme.among(names, _rng)


func _the_scheme() -> Scheme:
	var s: Variant = _lets.get("scheme")
	if not s is Scheme:
		_fail("`vary` and `hue_at` ask the let `scheme`, and there is none")
		return null
	return s


# ---------------------------------------------------------------------------
# What an entry may tell it: the scene's own choice and number, on the declaration's rows
# ---------------------------------------------------------------------------

## A field, told or drawn by the scene ([method GhostScene.choice], [method GhostScene.number]): a number, a choice's
## option, or the row it names when its table is a map.
func _field(key: String) -> Variant:
	var row: Variant = (_decl.get("fields", {}) as Dictionary).get(key)
	if not row is Dictionary:
		_fail("no field named '%s'" % key)
		return null
	var table := String((row as Dictionary).get("options", ""))
	if String((row as Dictionary).get("type", "")) != "choice":
		var r: Variant = (row as Dictionary).get("range")
		if not (r is Array and (r as Array).size() == 2):
			_fail("the field '%s' has no range [lo, hi]" % key)
			return 0.0
		return _scene.number(key, _rng)
	if GhostScene.table_in(_decl, table).is_empty():
		_fail("the field '%s' has no options (a table of the scene)" % key)
		return null
	var got: Variant = _scene.choice(key, _rng)
	var rows: Variant = _table(table)
	return _named_row(rows, got) if rows is Dictionary else got


# ---------------------------------------------------------------------------
# Tables
# ---------------------------------------------------------------------------

func _table(name: String) -> Variant:
	var tables: Dictionary = _decl.get("tables", {})
	if not tables.has(name):
		_fail("no table named '%s'" % name)
		return null
	return (tables[name] as Dictionary).get("rows") if tables[name] is Dictionary else null


## Row [param key] of the map [param rows], with its `name` the key where it writes none.
static func _named_row(rows: Dictionary, key: Variant) -> Variant:
	var row: Variant = rows.get(key)
	if not row is Dictionary or (row as Dictionary).has("name"):
		return row
	var out: Dictionary = (row as Dictionary).duplicate()
	out["name"] = key
	return out


static func _whole(type: String) -> bool:
	return Types.known(type) and bool(Types.of(type).get("whole", false))


## Whether [param a] is [param b]: numbers by value, anything else of one type by equality.
static func _same(a: Variant, b: Variant) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return float(a) == float(b)
	return typeof(a) == typeof(b) and a == b


static func _truthy(v: Variant) -> bool:
	if v is bool:
		return v
	if v is float or v is int:
		return float(v) != 0.0
	if v is String or v is Array or v is Dictionary:
		return not v.is_empty()
	return v != null


func _fail(why: String) -> void:
	error = why if error.is_empty() else error + "; " + why
	push_error("ghost: ScenePlay %s - %s" % [_name, why])
