extends "res://tests/unit_case.gd"

## scene_play_unit - a scene written as data ([code]src/scene/scene_play.gd[/code], played by [GhostScene]). No renderer,
## no tree.
##
##   a unit of tests/scene/scene_units_check.gd (`-- --only=scene_play_unit`)
##
## - A declaration draws what its coded twin draws, in the order written: the same layers told the same settings, the same
##   state, the same params, on every seed. Control: the same declaration with one draw moved is not its twin.
## - What an entry tells it is taken (a choice by name, a number: the scene's own `choice` and `number` on the
##   declaration's rows), and telling the drawn values moves nothing.
## - An unknown name is an error that names it (a layer, a layer's setting, a let, a table, a mood), and a value that moves
##   has no place in a layer's settings. Control: the fixture's own error is empty.
## - A `make` draws where it is written, its primitive handed the values it takes; a layer named by `as` is told more by a
##   later `tell`; a setting whose row `moves` takes a moving value, its numbers drawn where written; the
##   elements layer so told holds and plays what a coded twin's does; `view: false` leaves the camera still. Control: a
##   declaration with drift moves it.
## - A layer step's `live` member is set every frame: the music's key, eased as a vector from none, as a coded twin eases it;
##   an unknown member and a mapped key are errors. Control: the same layer with no `live` keeps the member at zero.
## - A layer of the depth band `under` is painted before the rest wherever it is made, the rest in their order. Control: told
##   `back`, it keeps its place.
## - A row of a table is read by its name where no let has it, drawing nothing. Control: a pick draws.
## - Every declaration in data/scenes/ is its scene alone (no scene file of its name stands in for it), builds clean on every
##   seed, reaches each option of its choices, and the roster's inspector rows show its settings.

const Elements := preload("res://src/layers/elements.gd")
const SEEDS := 24

## A small declaration with every source a build reads.
const FIXTURE := {
	"label": "Fixture", "blurb": "A unit's scene.", "framing": "field",
	"view": {"move": 0.01, "zoom": {"signal": "energy", "times": 0.1}},
	"fields": {
		"kind": {"label": "Kind", "type": "choice", "options": "kinds", "blurb": "Which kind."},
		"n": {"label": "Pools", "type": "count", "range": [2, 6], "blurb": "How many pools."},
	},
	"tables": {"kinds": {"blurb": "Two kinds.",
		"rows": {"a": {"r": [0.1, 0.2], "lit": true}, "b": {"r": [0.5, 0.6], "lit": false}}}},
	"steps": [
		{"let": "scheme", "scheme": ["teal", "ash"]},
		{"let": "kind", "field": "kind"},
		{"layer": "bed", "set": {
			"hue": {"of": "scheme.accent"},
			"sat": {"roll": [0.4, 0.8], "times": {"of": "scheme.sat"}, "min": 0.05, "max": 1.0},
			"val": {"roll": [{"of": "kind.r.0"}, {"of": "kind.r.1"}]},
			"pools": {"field": "n"}}},
		{"let": "k", "roll": [1, 3], "type": "count"},
		{"layer": "fog", "repeat": {"of": "k"}, "set": {
			"hue": {"hue_at": [{"of": "index", "plus": 1}, {"of": "k", "plus": 1}]},
			"alpha": {"roll": [0.02, 0.04]},
			"count": {"roll": [3, 5], "type": "count"},
			"swirl": {"chance": 0.5}}},
		{"layer": "dust", "when": {"of": "kind.lit"}, "chance": 0.5, "set": {"hue": {"vary": 0.5}, "count": 12}},
	],
	"params": {"mood": {"of": "scheme.name"}, "kind": {"of": "kind.name"}, "k": {"of": "k"},
		"light": {"if": {"of": "kind.lit"}, "then": "lit", "else": "dark"}, "first": {"of": "kind.name", "is": "a"}},
}

## The grammar on the elements layer: a primitive made, a layer told after its making, moving settings, no drift.
const ELEMENTS := {
	"label": "Elements", "blurb": "A unit's elements.", "framing": "field", "view": false,
	"tables": {"figures": {"blurb": "One figure.", "rows": {"braid": {"ratio": "integer", "w2": [0.0, 0.2], "span": [1.0, 1.0],
		"amp": [0.2, 0.3], "damp": [0.0, 0.01], "width": [1.0, 2.0]}}}},
	"steps": [
		{"let": "scheme", "scheme": ["teal", "ash"]},
		{"let": "n", "roll": [2, 4], "type": "count"},
		{"layer": "elements", "as": "field",
			"set": {"layout": "iso", "shape": "cube", "grid": {"of": "n"}, "gate": {"roll": [0.2, 0.6]}}},
		{"let": "pens", "make": "pens", "figure": {"pick": "figures"}, "count": {"of": "n"}, "alpha": 0.8},
		{"tell": "field", "set": {
			"hue": {"roll": [0, 1]},
			"level": {"signal": "band", "at": "place", "times": {"roll": [0.5, 1.5]}, "gate": [0.2, 0.8], "follow": 0.5},
			"gate_drive": {"mix": [0.1, {"signal": "energy", "times": {"roll": [0.2, 0.4]}}]}}},
	],
	"params": {"pens": {"of": "pens"}},
}

## A layer's member set each frame from the music's key.
const LIVE := {
	"label": "Live", "blurb": "A unit's live member.", "framing": "field", "view": false,
	"steps": [{"layer": "vapor", "set": {"count": 3}, "live": {"tonal": {"signal": "key", "smooth": 0.5}}}],
}

var _fails := 0
var _stub: GDScript


## A show whose music's key turns as it plays.
class KeyFeed:
	extends ShowFeed
	var t := 0.0

	func show_time() -> float:
		return t

	func signature() -> PackedFloat32Array:
		var sig := PackedFloat32Array()
		sig.resize(12)
		for k in 12:
			sig[k] = maxf(0.0, sin(t * 0.9 + float(k) * 0.9))
		return sig


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	_stub = GDScript.new()
	_stub.source_code = "extends GhostScene\n"
	_stub.reload()
	_twin()
	_told()
	_elements()
	_live()
	_under()
	_tables()
	_errors()
	_declarations()
	print("scene_play_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


# ---------------------------------------------------------------------------
# A declaration and its coded twin
# ---------------------------------------------------------------------------

func _twin() -> void:
	var same := 0
	var kinds := {}
	for seed in SEEDS:
		var made := _declared(FIXTURE, seed)
		var want := _coded(seed)
		if _text(made[0]) == _text(want[0]) and made[1] == want[1]:
			same += 1
		kinds[String((made[0] as Dictionary).get("kind", ""))] = true
	_ok(same == SEEDS, "a declaration draws what its coded twin draws, on %d of %d seeds" % [same, SEEDS])
	_ok(kinds.size() == 2, "the seeds reach both kinds")
	var moved: Dictionary = FIXTURE.duplicate(true)
	var steps: Array = moved["steps"]
	var k: Variant = steps[3]
	steps.remove_at(3)
	steps.insert(2, k)                     # the roll before the bed instead of after it
	var differ := 0
	for seed in SEEDS:
		if _declared(moved, seed)[1] != _coded(seed)[1]:
			differ += 1
	_ok(differ > SEEDS / 2, "control: one draw moved earlier is not its twin (%d of %d seeds differ)" % [differ, SEEDS])


## The fixture as a scene built from [param seed]: [params, its layers' settings and state].
func _declared(decl: Dictionary, seed: int, told := {}) -> Array:
	var s: GhostScene = _stub.new()
	s.declaration = decl
	if not told.is_empty():
		s.spec = {"set": told}
	s.init_with_seed(seed)
	var out := [s.params, _layers(s.layers), (s.get("_play") as ScenePlay).error, s.chosen.duplicate()]
	s.free()
	return out


## The fixture written as a coded scene draws it: [params, its layers' settings and state].
func _coded(seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var layers: Array = []
	var sch := Scheme.among(["teal", "ash"], rng)
	var kind: String = ["a", "b"][rng.randi() % 2]
	var r: Array = [0.1, 0.2] if kind == "a" else [0.5, 0.6]
	layers.append(Layer.make("bed", rng, {"hue": sch.accent, "sat": clampf(sch.sat * rng.randf_range(0.4, 0.8), 0.05, 1.0),
		"val": rng.randf_range(r[0], r[1]), "pools": rng.randi_range(2, 6)}))
	var k := rng.randi_range(1, 3)
	for i in k:
		layers.append(Layer.make("fog", rng, {"hue": sch.hue_at(i + 1, k + 1), "alpha": rng.randf_range(0.02, 0.04),
			"count": rng.randi_range(3, 5), "swirl": rng.randf() < 0.5}))
	if kind == "a" and rng.randf() < 0.5:
		layers.append(Layer.make("dust", rng, {"hue": sch.vary(rng, 0.5), "count": 12}))
	return [{"mood": sch.name, "kind": kind, "k": k, "light": "lit" if kind == "a" else "dark", "first": kind == "a"},
		_layers(layers)]


func _layers(layers: Array) -> String:
	var out := PackedStringArray()
	for l: Variant in layers:
		var layer: Layer.Base = l
		out.append("cfg %s" % _text(layer.cfg))
		for prop in layer.get_property_list():
			# `scene` is who holds the layer, which the twin's, made alone, has not
			if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and not ["cfg", "scene"].has(prop["name"]):
				out.append("  %s=%s" % [prop["name"], _text(layer.get(prop["name"]))])
	return "\n".join(out)


## A value as text, a number by its exact bits whatever its sort.
func _text(v: Variant) -> String:
	if v is RandomNumberGenerator:
		return "rng@%d" % (v as RandomNumberGenerator).state
	if v is int or v is float:
		return var_to_str(float(v))
	if v is Dictionary:
		var parts := PackedStringArray()
		for key: Variant in v:
			parts.append("%s:%s" % [key, _text(v[key])])
		return "{%s}" % ", ".join(parts)
	if v is Array:
		var items := PackedStringArray()
		for x: Variant in v:
			items.append(_text(x))
		return "[%s]" % ", ".join(items)
	if v is Object:
		return "<%s>" % (v as Object).get_class()
	return var_to_str(v)


# ---------------------------------------------------------------------------
# What an entry tells it
# ---------------------------------------------------------------------------

func _told() -> void:
	var taken := 0
	var still := 0
	for seed in 8:
		var plain := _declared(FIXTURE, seed)
		var other := "b" if String((plain[0] as Dictionary)["kind"]) == "a" else "a"
		var told := _declared(FIXTURE, seed, {"kind": other, "n": 5})
		if String((told[0] as Dictionary)["kind"]) == other and (told[3] as Dictionary).get("n") == 5 \
				and String((told[3] as Dictionary).get("kind")) == other:
			taken += 1
		var drawn := _declared(FIXTURE, seed, {"kind": (plain[3] as Dictionary)["kind"], "n": [2, 6]})
		if drawn[1] == plain[1] and _text(drawn[0]) == _text(plain[0]):
			still += 1
	_ok(taken == 8, "a choice told by name and a number told are taken (%d of 8)" % taken)
	_ok(still == 8, "telling the drawn choice and a number's whole range moves nothing (%d of 8)" % still)


# ---------------------------------------------------------------------------
# Lists, a layer told later, moving settings
# ---------------------------------------------------------------------------

func _elements() -> void:
	var f := AudioFeatures.new()
	f.energy = 0.7
	f.bands.resize(AudioFeatures.BAND_COUNT)
	for b in AudioFeatures.BAND_COUNT:
		f.bands[b] = float(b) / float(AudioFeatures.BAND_COUNT)
	var same := 0
	for seed in 8:
		var s: GhostScene = _stub.new()
		s.declaration = ELEMENTS
		s.init_with_seed(seed)
		var zoom := s.view.zoom
		for i in 3:
			s.update(f, 0.1)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var sch := Scheme.among(["teal", "ash"], rng)
		var n := rng.randi_range(2, 4)
		var layer := Layer.make("elements", rng, {"layout": "iso", "shape": "cube", "grid": n, "gate": rng.randf_range(0.2, 0.6)})
		rng.randi()
		var figure: Dictionary = (ELEMENTS["tables"]["figures"]["rows"]["braid"] as Dictionary).duplicate()
		figure["name"] = "braid"
		var pens := Harmonograph.pens(rng, figure, n, 0.8, sch)
		layer.call("tell", {"hue": rng.randf_range(0.0, 1.0),
			"level": {"signal": "band", "at": "place", "times": rng.randf_range(0.5, 1.5), "gate": [0.2, 0.8], "follow": 0.5},
			"gate_drive": {"mix": [0.1, {"signal": "energy", "times": rng.randf_range(0.2, 0.4)}]}})
		for i in 3:
			layer.update(f, 0.1, Vector2.ONE)
		var played: PackedFloat32Array = (s.layers[0] as Elements)._levels
		if _text(s.params) == _text({"pens": pens}) and _layers(s.layers).get_slice("\n", 0) \
			== _layers([layer]).get_slice("\n", 0) \
				and played == layer.get("_levels") and played.size() == n * n and played[n * n - 1] > 0.0 \
				and (s.get("_play") as ScenePlay).error.is_empty() and s.view.zoom == zoom:
			same += 1
		s.free()
	_ok(same == 8,
		"a primitive made, a layer told later and its moving settings draw and play what a coded twin does, the camera still (%d of 8)"
		% same)
	var drifting: GhostScene = _stub.new()
	drifting.declaration = FIXTURE
	drifting.init_with_seed(1)
	var before := drifting.view.zoom
	drifting.update(f, 0.1)
	_ok(drifting.view.zoom != before, "control: a declaration with drift moves the camera")
	drifting.free()


# ---------------------------------------------------------------------------
# A member set each frame
# ---------------------------------------------------------------------------

func _live() -> void:
	var f := AudioFeatures.new()
	var played := []
	for live: bool in [true, false]:
		var feed := KeyFeed.new()
		var decl: Dictionary = LIVE.duplicate(true)
		if not live:
			(decl["steps"][0] as Dictionary).erase("live")
		var s: GhostScene = _stub.new()
		s.feed = feed
		s.declaration = decl
		s.init_with_seed(3)
		var vec := Vector2.ZERO
		var same := 0
		var tonal := 0.0
		for i in 12:
			feed.t = 0.1 * i
			s.update(f, 0.1)
			var raw := s.chroma_hue()
			vec = vec.lerp(Vector2(cos(raw.x * TAU), sin(raw.x * TAU)) * raw.y, 1.0 - exp(-0.1 / 0.5))
			var got: Vector2 = (s.layers[0] as Layer.Vapor).tonal
			same += 1 if got == Vector2(fposmod(vec.angle() / TAU, 1.0), clampf(vec.length(), 0.0, 1.0)) else 0
			tonal = maxf(tonal, got.y)
		played.append([same, tonal, (s.get("_play") as ScenePlay).error])
		s.free()
		feed.free()
	_ok(played[0][0] == 12 and played[0][1] > 0.1 and String(played[0][2]).is_empty(),
		"a live member is set each frame: the music's key eased as a vector from none (%d of 12, strength to %.2f)"
			% [played[0][0], played[0][1]])
	_ok(played[1][1] == 0.0, "control: with no `live` the member stays at zero (strength %.2f)" % played[1][1])


func _under() -> void:
	for band: String in ["under", "back"]:
		var scene := GhostScene.new()
		scene.declaration = {"label": "Under", "blurb": "A unit's scene.", "steps": [{"layer": "dust"}, {"layer": "fog"},
			{"layer": "bed", "set": {"z": band}}]}
		scene.init_with_seed(1, "drift")
		var first: Layer.Base = scene.layers[0]
		_ok((first is Layer.Bed) == (band == "under") and scene.layers.size() == 3
			and scene.layers.find_custom(func(l: Layer.Base) -> bool: return l is Layer.Dust)
				< scene.layers.find_custom(func(l: Layer.Base) -> bool: return l is Layer.Fog),
			"a ground made last and told `%s` is painted %s" % [band, "first" if band == "under" else "last"])
		scene.free()


func _tables() -> void:
	var rows := {"a": {"r": 1.5}, "b": {"r": 2.5}}
	var after := {}
	for step: Dictionary in [{"let": "x", "of": "kinds.b.r"}, {"let": "x", "pick": "kinds"}]:
		var dice := RandomNumberGenerator.new()
		dice.seed = 6
		var was := dice.state
		var scene := GhostScene.new()
		scene.declaration = {"label": "Tables", "blurb": "A unit's scene.", "tables": {"kinds": {"blurb": "Two.", "rows": rows}},
			"steps": [step, {"let": "kinds", "v": {"b": {"r": 9.0}}}], "params": {"x": {"of": "x"}, "after": {"of": "kinds.b.r"}}}
		var play := ScenePlay.new()
		var params := play.build(scene, dice)
		after[step.keys()[1]] = [params, dice.state == was, play.error]
		scene.free()
	_ok(after["of"][0]["x"] == 2.5 and after["of"][1] and after["of"][2] == "",
		"a row of a table is read by its name, drawing nothing")
	_ok(after["of"][0]["after"] == 9.0, "a let of the same name comes before it")
	_ok(not after["pick"][1], "control: a pick draws")


# ---------------------------------------------------------------------------
# Names
# ---------------------------------------------------------------------------

func _errors() -> void:
	_ok(String(_declared(FIXTURE, 1)[2]).is_empty(), "control: the fixture builds with no error")
	var cases := {
		"no layer named 'smog'": {"layer": "smog"},
		"has no setting 'glow'": {"layer": "fog", "set": {"glow": 1.0}},
		"no value named 'nothing'": {"layer": "fog", "set": {"hue": {"of": "nothing"}}},
		"no table named 'airs'": {"let": "air", "pick": "airs"},
		"no mood named 'plaid'": {"let": "scheme", "scheme": ["plaid"]},
		"read each frame": {"layer": "fog", "set": {"alpha": {"signal": "energy"}}},
		"no layer named 'mist'": {"tell": "mist", "set": {}},
		"is told nothing after": {"layer": "fog", "as": "f", "set": {}},
		"no member 'glow' to set": {"layer": "fog", "live": {"glow": {"signal": "energy"}}},
		"it takes no 'times'": {"layer": "vapor", "live": {"tonal": {"signal": "key", "times": 2}}},
		"no primitive named 'kites'": {"let": "k", "make": "kites"},
		"takes `count`": {"let": "p", "make": "pens", "figure": {}, "alpha": 1.0},
	}
	for why: Variant in cases:
		var bad: Dictionary = FIXTURE.duplicate(true)
		(bad["steps"] as Array).append(cases[why])
		if why == "is told nothing after":
			(bad["steps"] as Array).append({"tell": "f", "set": {"alpha": 0.1}})
		var err := String(_declared(bad, 1)[2])
		_ok(err.contains(why), "an error names it: %s" % why)


# ---------------------------------------------------------------------------
# The declarations shipped
# ---------------------------------------------------------------------------

func _declarations() -> void:
	var names: Array = []
	for f in DirAccess.get_files_at(GhostScene.DECLARED):
		if f.ends_with(".json"):
			names.append(f.get_basename())
	_ok(not names.is_empty(), "data/scenes/ holds declarations")
	for name: Variant in names:
		_ok(SceneRoster.path_of(name).ends_with(".json"), "%s: no scene file of its name stands in for it" % name)
		var errors := 0
		var chosen := {}
		var seeds := _seeds_for(GhostScene.declaration_named(name))
		for seed in seeds:
			var s := SceneRoster.make(name)
			s.init_with_seed(seed * 7919 + 1)
			if not (s.get("_play") as ScenePlay).error.is_empty():
				errors += 1
			if s.layers.is_empty():
				errors += 1
			for key: Variant in s.chosen:
				if not chosen.has(key):
					chosen[key] = {}
				chosen[key][str(s.chosen[key])] = true
			s.free()
		_ok(errors == 0, "%s builds clean with layers on %d seeds" % [name, seeds])
		var rows := SceneRoster.fields_of(name)
		var d := GhostScene.declaration_named(name)
		var fields := GhostScene.fields_in(d)
		_ok(rows.size() == fields.size() and not rows.is_empty(),
			"%s: the inspector shows its %d settings" % [name, rows.size()])
		for key: Variant in fields:
			var row: Dictionary = fields[key]
			if String(row["type"]) == "choice":
				var options := {}          # a row written twice comes up twice as often
				for o: Variant in GhostScene.table_in(d, String(row.get("options", ""))):
					options[str(o)] = true
				var reached := (chosen.get(key, {}) as Dictionary).size()
				_ok(reached == options.size(), "%s: the seeds reach every %s (%d of %d)" % [name, key, reached, options.size()])
				_ok((rows[key]["options"] as Array).front() == "", "%s: %s's row leaves it to the seed first" % [name, key])
			else:
				_ok(String(rows[key]["type"]) == "sampled" and rows[key]["default"] == {"roll": row["range"]},
					"%s: %s's row shows its range %s" % [name, key, str(row["range"])])


## How many seeds reach every option of declaration [param d]'s choices: more for one with a long table.
func _seeds_for(d: Dictionary) -> int:
	var most := SEEDS
	var fields := GhostScene.fields_in(d)
	for key: Variant in fields:
		if String(fields[key]["type"]) == "choice":
			most = maxi(most, 6 * GhostScene.table_in(d, String((fields[key] as Dictionary).get("options", ""))).size())
	return most
