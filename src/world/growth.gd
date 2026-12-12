extends RefCounted
class_name Growth

## Growth - tapering, splitting runs grown through a space as a row says (a layout recipe's row, [Layout]): roots from a
## ceiling, round a desk and across it; ivy up a wall. The row names its `systems`, each grown one of three ways ([constant
## WAYS]):
##
## - `fall`: walks from points drawn in the row's stretches, drawn along a pull and wandering, splitting now and then into
##   thinner runs (a swelling at each split), thinning to the tip, turned out of the row's `volumes` they are kept from; on the
##   surface they `crawl` on, a share of their length, then they end.
## - `trace`: a run through waypoints, each leg so many points with offsets ([Formula]s of `u`, 0 to 1 along the leg).
## - `cross`: a run led in from beside an edge of a surface (`lead`), routed across it round what stands there ([SurfaceWay])
##   through the open room, meandering, as thick as its way lets it be; after a reach of its own it goes over the `leave` edge and
##   `hang`s, or ends on the surface. Fine tendrils go off its side.
##
## A value in a system is a number, `{"roll": [lo, hi]}` drawn from the growth's own numbers, or `{"formula": ...}` over the
## space's measures, the row's `told` and (in a leg) `u`, `r` (the run's thickness), `i` (its count) and `r1`..`r4` (numbers of
## its own, 0 to 1). A system with `mirror` grows once on each side of x = 0. No run goes through what fills the air ([method
## _cleared]): it goes round. A system's `skin` says how it is drawn ([constant SKINS]): a growing skin shows a share of each run
## by show time ([method share], [method show_at]).
##
## The space is the caller's ([method _init]): `measures` by name, `surfaces` as planes (`origin`, the `across` and `along` axes,
## `size`, its `up` where it is not along x across, and the rects standing on it, `feet`, in its own (u, v)), and `clear`, the
## boxes nothing goes through. The row's `told` are the properties a person sets or rolls ([Roll]); its `salt` keeps a seed's
## growth.
##
## Test: tests/world/growth_unit.gd (ivy on a wall, tests/fixtures/layouts/ivy_wall.json, and the Dispatch desk's roots row).

## How a system grows.
const WAYS := ["fall", "trace", "cross"]
## How a system's runs are drawn: whether a share of each shows by show time ([method show_at]) or all of it stands.
const SKINS := {"still": {"grows": false}, "growing": {"grows": true}}
## The edges of a surface, in its own (u, v): the `start` and `end` of `along`, the `left` and `right` of `across`.
const EDGES := ["start", "end", "left", "right"]
## A way across a surface through fewer cells than this is a step, not a route.
const LEAST_CELLS := 6
## How far a lead's drop is looked along the surface's up for what it would come down through (m).
const LOOK := 100.0

const _V := {"type": "value"}
const _VALUES := {"type": "list", "of": {"type": "value"}}
const _NUMBERS := {"type": "list", "of": {"type": "number"}}
const _LEG := {"type": "record", "fields": {
	"to": {"type": "list", "of": {"type": "value"}, "required": true, "blurb": "Where the leg ends: x, y, z."},
	"steps": {"type": "whole", "blurb": "How many points it adds, the last its end; left out, its end alone."},
	"off": {"type": "map", "of": {"type": "text"},
		"blurb": "Formulas moving its points off the straight line, by axis (x, y, z)."}}}
## What a growth's row holds.
const SCHEMA := {"type": "record", "fields": {
	"blurb": {"type": "text"},
	"told": {"type": "map", "required": true, "blurb": "The properties a person sets or rolls, each a typed field ([Roll])."},
	"line": {"type": "text", "required": true, "blurb": "How it is said in a line, `{{name}}` each told value."},
	"salt": {"type": "key", "required": true, "blurb": "Mixed into the seed: the same seed grows the same."},
	"step": {"type": "meters", "required": true, "blurb": "A walk's step."},
	"tip": {"type": "meters", "required": true, "blurb": "How thick a run is at its tip."},
	"clear_gap": {"type": "meters", "required": true,
		"blurb": "How far a run keeps from what it goes round, past its thickness."},
	"clear_join": {"type": "meters", "required": true,
		"blurb": "Boxes kept clear nearer each other than this are one: no run squeezes between them."},
	"dense_step": {"type": "meters", "required": true, "blurb": "The longest step along a run's line before it is filled in."},
	"clear_passes": {"type": "whole", "required": true, "blurb": "How many times a run's line is smoothed and cleared again."},
	"sides": {"type": "record", "required": true, "blurb": "Sides round a run: `thin`, or `thick` from `from` meters thick.",
		"fields": {"thin": {"type": "whole"}, "thick": {"type": "whole"}, "from": {"type": "meters"}}},
	"lump": {"type": "record", "required": true,
		"blurb": "How lumpy a run's skin is: `by` over two `waves` a meter, `turn` round.",
		"fields": {"by": {"type": "fraction"}, "waves": _NUMBERS, "turn": {"type": "number"}}},
	"grows": {"type": "record", "required": true,
		"blurb": "A growing skin: the share shown `at_start`, the seconds `by` which all is shown at a speed of one half, its `ease`.",
		"fields": {"at_start": {"type": "fraction"}, "by": {"type": "seconds"}, "ease": {"type": "number"}}},
	"volumes": {"type": "map",
		"blurb": "Where a walk kept from them never goes, each a `rect` (x, z, width, depth) `above` a height.",
		"of": {"type": "record", "fields": {"rect": _VALUES, "above": {"type": "meters"},
			"out": {"type": "list", "of": {"type": "choice", "options": ["left", "right", "back", "front"]},
				"blurb": "The sides a walk is turned out through: low x, high x, low z, high z (left out, all four)."}}}},
	"systems": {"type": "list", "required": true, "blurb": "The systems grown, in order.", "of": {"type": "one_of", "by": "way",
		"fields": {
			"name": {"type": "key", "required": true},
			"count": {"type": "value", "required": true, "blurb": "How many (walks, runs)."},
			"mirror": {"type": "toggle", "blurb": "Grown once on each side of x = 0."},
			"thick": {"type": "value", "required": true, "blurb": "How thick a run is where it starts."},
			"times": {"type": "value", "blurb": "Times its thickness."},
			"taper": {"type": "number", "required": true, "blurb": "How it thins to its tip: the power of the share left."},
			"skin": {"type": "choice", "options": ["still", "growing"]}},
		"shapes": {
			"fall": {"fields": {
				"from": {"type": "list", "required": true,
					"blurb": "Where walks start, each its `share` of them: x, y and z each a value or a stretch [lo, hi] of values.",
					"of": {"type": "record", "fields": {"share": {"type": "fraction"}, "x": {"type": "data"},
						"y": {"type": "data"}, "z": {"type": "data"}}}},
				"runs_each": {"type": "whole", "blurb": "Grown until there are this many runs a walk counted (left out: walks)."},
				"tries_each": {"type": "whole", "required": true, "blurb": "How many starts tried a walk, at most."},
				"heading": _NUMBERS, "spread": _NUMBERS, "jitter": _NUMBERS, "pull": _NUMBERS,
				"turn_away": {"type": "number", "required": true, "blurb": "How hard a walk turns out of a volume."},
				"wander": _V, "split": _V,
				"split_most": {"type": "whole", "required": true, "blurb": "How many times over a run splits, at most."},
				"split_least": {"type": "meters", "required": true}, "split_after": {"type": "meters", "required": true},
				"split_turn": _NUMBERS, "split_thin": {"type": "fraction", "required": true}, "split_length": _NUMBERS,
				"swell": {"type": "times", "required": true},
				"length": {"type": "value", "required": true},
				"crawl": {"type": "record", "fields": {"on": {"type": "key"}, "share": {"type": "fraction"}}},
				"kept_from": {"type": "list", "of": {"type": "key"}},
				"within": {"type": "record", "fields": {"x": _VALUES, "z": _VALUES}}}},
			"trace": {"fields": {"via": {"type": "list", "required": true, "of": _LEG}}},
			"cross": {"fields": {
				"on": {"type": "key", "required": true, "blurb": "The surface it crosses."},
				"enter": {"type": "list", "required": true, "blurb": "Where it may come on, along edges: from, to, every, apart.",
					"of": {"type": "record", "fields": {"edge": {"type": "choice", "options": EDGES, "required": true},
						"from": _V, "to": _V, "every": {"type": "meters"}, "apart": {"type": "meters"},
						"clear_in": {"type": "meters"}}}},
				"inset": {"type": "meters", "required": true}, "leave": {"type": "choice", "options": EDGES, "required": true},
				"drop_room": {"type": "meters"},
				"lead": {"type": "record", "fields": {"from": _VALUES, "steps": {"type": "whole"},
					"off": {"type": "map", "of": {"type": "text"}}, "out": {"type": "meters"}, "above": {"type": "meters"},
					"thick": {"type": "times"}}},
				"hang": {"type": "record", "fields": {"down": _V, "round": {"type": "whole"}, "step": {"type": "meters"},
					"out": {"type": "meters"}, "sway": {"type": "meters"}, "wave": {"type": "meters"},
					"wave_rate": {"type": "number"}, "taper": {"type": "number"}}},
				"edge_thick": {"type": "times", "required": true}, "over_thick": {"type": "times", "required": true},
				"lie": {"type": "fraction", "required": true},
				"reach": _NUMBERS, "reach_over": {"type": "times", "required": true},
				"reach_least": {"type": "meters", "required": true},
				"cell": {"type": "meters", "required": true}, "margin": {"type": "meters", "required": true},
				"room_wide": {"type": "meters", "required": true}, "room_dear": {"type": "number", "required": true},
				"meander": {"type": "number", "required": true}, "grain": {"type": "number", "required": true},
				"own_dear": {"type": "number", "required": true}, "edge_every": {"type": "whole", "required": true},
				"skin_gap": {"type": "meters", "required": true}, "thin_rate": {"type": "number", "required": true},
				"cut": {"type": "whole", "required": true}, "ease": {"type": "whole", "required": true},
				"sway": {"type": "meters", "required": true}, "sway_waves": _NUMBERS,
				"sway_mix": {"type": "fraction", "required": true}, "sway_ease": {"type": "meters", "required": true},
				"sway_in": {"type": "meters", "required": true},
				"choose": {"type": "record", "required": true, "fields": {"spread": {"type": "meters"},
					"apart": {"type": "meters"}, "apart_by": {"type": "number"}, "end_spread": {"type": "meters"},
					"end_apart": {"type": "meters"}, "end_apart_by": {"type": "number"}}},
				"tendrils": {"type": "record", "fields": {"count": _V, "steps": _V, "step": {"type": "meters"},
					"turn": {"type": "number"}, "thick": {"type": "fraction"}, "gap": {"type": "meters"}, "along": _NUMBERS,
					"angle": _NUMBERS, "inset": {"type": "meters"}, "lie": {"type": "fraction"}, "tip": {"type": "fraction"},
					"least": {"type": "whole"}}}}}}}}}}

var _row := {}
var _measures := {}
var _surfaces := {}
var _volumes := {}                # name -> {rect: Rect2, above: float, out: PackedStringArray}
var _clear: Array[AABB] = []
var _told := {}
var _ctx := {}                    # what a formula reads: the measures and the told values
var _codes := {}                  # a formula's text -> its steps
var _mats: Array[ShaderMaterial] = []    # the growing skins' materials, set by [method show_at]
var _speed := 1.0
## Every run grown: `{system, points, radii, grow_at, skin}`, and on a surface `on`, `from` (its first point there) and `off`
## (where it goes over the `leave` edge; -1 where it ends on the surface); a tendril `grow_from` (how much of its run is grown
## where it leaves it).
var runs: Array[Dictionary] = []
var _crossed: Array[Dictionary] = []


## A growth by [param row] (its [constant SCHEMA]) in [param space] (`{measures, surfaces, clear}`, the header's).
func _init(row: Dictionary, space: Dictionary) -> void:
	_row = row
	_measures = space.get("measures", {})
	_surfaces = space.get("surfaces", {})
	_clear = _merged(space.get("clear", []), float(row["clear_join"]))
	var ctx := _measures.duplicate()
	var vols: Dictionary = row.get("volumes", {})
	for k: Variant in vols:
		var v: Dictionary = vols[k]
		_volumes[k] = {"rect": Layout.rect(v["rect"], ctx), "above": float(v.get("above", -INF)),
			"out": PackedStringArray(v.get("out", ["left", "right", "back", "front"]))}


## What is wrong with growth row [param row] ([constant SCHEMA]); [param names] the measures its formulas may read.
static func problems(row: Dictionary, names: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var known := names.duplicate()
	for k: Variant in row.get("told", {}):
		known.append(String(k))
	var out := Schema.problems(row, _named(SCHEMA, known), "growth")
	var value := {"type": "value", "names": _leg_names(known)}
	for sys: Variant in row.get("systems", []):
		if not (sys is Dictionary):
			continue
		for f: Variant in (sys as Dictionary).get("from", []):
			for ax: String in ["x", "y", "z"]:
				var v: Variant = (f as Dictionary).get(ax) if f is Dictionary else null
				for one: Variant in (v as Array if v is Array and (v as Array).size() == 2 else [v]):
					out.append_array(Schema.problems(one, value, "growth.systems.%s.from.%s"
						% [(sys as Dictionary).get("name", "?"),
						ax]))
		var legs: Array = (sys as Dictionary).get("via", [])
		if (sys as Dictionary).has("lead"):
			legs = legs + [(sys as Dictionary)["lead"]]
		for leg: Variant in legs:
			var offs: Dictionary = (leg as Dictionary).get("off", {}) if leg is Dictionary else {}
			for ax: Variant in offs:
				var got := Formula.compile(String(offs[ax]), _leg_names(known))
				if not bool(got["ok"]):
					out.append("growth.systems.%s: the offset %s does not work out: %s"
						% [(sys as Dictionary).get("name", "?"), ax,
						got["error"]])
	return out


## [param shape] with every `value` row told the names its formula may read: [param names], and in a leg the leg's own.
static func _named(shape: Variant, names: PackedStringArray) -> Variant:
	if shape is Dictionary:
		var out := {}
		for k: Variant in shape:
			out[k] = _named(shape[k], names)
		if String(out.get("type", "")) == "value":
			out["names"] = _leg_names(names)
		return out
	if shape is Array:
		return (shape as Array).map(func(x: Variant) -> Variant: return _named(x, names))
	return shape


static func _leg_names(names: PackedStringArray) -> PackedStringArray:
	var out := names.duplicate()
	out.append_array(["u", "r", "i", "r1", "r2", "r3", "r4", "bx", "by", "bz", "edge"])
	return out


## What a growth by [param row] kept as [param spec] (`{seed, <its told set>}`, [method Roll.own_or_drawn]) is told, every field.
static func told(row: Dictionary, spec: Dictionary) -> Dictionary:
	return Roll.own_or_drawn(row["told"], spec)


## [param v] ([method told]) said as [param row]'s `line` has it.
static func line_of(row: Dictionary, v: Dictionary) -> String:
	var out := String(row["line"])
	for k: Variant in v:
		var x: Variant = v[k]
		var said := str(int(x)) if (x is float or x is int) and float(x) == floorf(float(x)) else str(x)
		out = out.replace("{{%s}}" % k, said)
	return out


## How much of a growing skin [param row] shows at show time [param t] at speed [param speed]: all of it at 1; its `at_start`
## for ever at 0; between, from that to all of it, easing out, by its `by` seconds at one half (sooner the faster).
static func share(row: Dictionary, t: float, speed: float) -> float:
	var g: Dictionary = row["grows"]
	if speed >= 1.0:
		return 1.0
	if speed <= 0.0:
		return float(g["at_start"])
	var u := clampf(t / (float(g["by"]) * (1.0 - speed) / speed), 0.0, 1.0)
	return lerpf(float(g["at_start"]), 1.0, 1.0 - pow(1.0 - u, float(g["ease"])))


## Grow every system for [param seed], as [param spec] keeps them (`{seed, <its told set>}`: rolled, grown from its own number
## instead) - into [member runs].
func grow(seed: int, spec := {}) -> void:
	_told = told(_row, spec)
	seed = int(spec["seed"]) if typeof(spec.get("seed")) in [TYPE_INT, TYPE_FLOAT] else seed
	_ctx = _measures.duplicate()
	for k: Variant in _told:
		if _told[k] is float or _told[k] is int:
			_ctx[k] = float(_told[k])
	_speed = float(_told.get("growth", 1.0))
	runs = []
	_crossed = []
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, String(_row["salt"])])
	for sys: Dictionary in _row["systems"]:
		for side: float in ([-1.0, 1.0] if bool(sys.get("mirror", false)) else [1.0]):
			match String(sys["way"]):
				"fall":
					_fall(sys, side, r)
				"trace":
					_trace(sys, side, r)
				"cross":
					_cross(sys, r)


## The runs lying on surface [param surface], each `{points, radii, from, off}` (its points from `from` on are on it, up to `off`
## where it goes over the `leave` edge; -1: it ends there).
func over(surface: String) -> Array:
	return runs.filter(func(run: Dictionary) -> bool: return String(run.get("on", "")) == surface)


## The runs on no surface: those that fall and those traced.
func off_surfaces() -> Array:
	return runs.filter(func(run: Dictionary) -> bool: return not run.has("on"))


## Each run that crossed a surface (not its tendrils): `{on, from, to, leaves, reach}` - where it came on and where it goes over
## the `leave` edge (`leaves`) or its tip is grown to, in the surface's (u, v), and how far that is along it (m).
func crossings() -> Array[Dictionary]:
	return _crossed


## The runs drawn: one mesh a skin.
func node() -> Node3D:
	var root := Node3D.new()
	root.name = "Growth"
	_mats = []
	for skin: String in SKINS:
		var mine: Array = runs.filter(func(run: Dictionary) -> bool: return String(run["skin"]) == skin)
		if mine.is_empty():
			continue
		var grows := bool((SKINS[skin] as Dictionary)["grows"])
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/growing_root.gdshader")
		m.set_shader_parameter("growth", share(_row, 0.0, _speed) if grows else 1.0)
		if grows:
			_mats.append(m)
		var mi := MeshInstance3D.new()
		mi.name = skin.capitalize()
		mi.mesh = mesh(mine)
		mi.material_override = m
		root.add_child(mi)
	return root


## The growing skins as grown at show time [param t].
func show_at(t: float) -> void:
	for m in _mats:
		m.set_shader_parameter("growth", share(_row, t, _speed))


# --- values ------------------------------------------------------------------------------------------------------------

func _code(text: String) -> Array:
	if not _codes.has(text):
		var got := Formula.compile(text, _leg_names(PackedStringArray(_ctx.keys())))
		if not bool(got["ok"]):
			push_error("Growth: the formula '%s' does not work out: %s" % [text, got["error"]])
		_codes[text] = got["code"] if bool(got["ok"]) else []
	return _codes[text]


## Value [param t]: a number, a roll drawn from [param r], or a formula over [param ctx].
func _val(t: Variant, r: RandomNumberGenerator, ctx: Dictionary = {}) -> float:
	if t is Dictionary and (t as Dictionary).has("roll"):
		return r.randf_range(float(t["roll"][0]), float(t["roll"][1]))
	if t is Dictionary and (t as Dictionary).has("formula"):
		var code := _code(String(t["formula"]))
		return Formula.run(code, _ctx if ctx.is_empty() else ctx) if not code.is_empty() else 0.0
	return float(t)


## Value [param t] as a whole number: a roll drawn whole.
func _whole(t: Variant, r: RandomNumberGenerator) -> int:
	if t is Dictionary and (t as Dictionary).has("roll"):
		return r.randi_range(int(t["roll"][0]), int(t["roll"][1]))
	return int(roundf(_val(t, r)))


## Three values [param t] as a point, x times [param side].
func _point_of(t: Array, r: RandomNumberGenerator, ctx: Dictionary, side: float) -> Vector3:
	var x := _val(t[0], r, ctx)
	var y := _val(t[1], r, ctx)
	var z := _val(t[2], r, ctx)
	return Vector3(x * side, y, z)


## A leg's offsets ([param leg]'s `off`) at [param ctx]'s `u`, x times [param side].
func _off(leg: Dictionary, ctx: Dictionary, side: float) -> Vector3:
	var offs: Dictionary = leg.get("off", {})
	var out := Vector3.ZERO
	for ax in 3:
		var nm: String = ["x", "y", "z"][ax]
		if offs.has(nm):
			var code := _code(String(offs[nm]))
			out[ax] = Formula.run(code, ctx) if not code.is_empty() else 0.0
	out.x *= side
	return out


static func _vec(t: Array) -> Vector3:
	return Vector3(float(t[0]), float(t[1]), float(t[2]))


static func _pair(t: Array) -> Vector2:
	return Vector2(float(t[0]), float(t[1]))


## A run's own numbers ([param ctx] and `r`, `i`, `r1`..`r4`).
func _run_ctx(r: RandomNumberGenerator, r0: float, i: int) -> Dictionary:
	var ctx := _ctx.duplicate()
	ctx["r"] = r0
	ctx["i"] = float(i)
	for k in 4:
		ctx["r%d" % (k + 1)] = r.randf()
	ctx["u"] = 0.0
	return ctx


# --- fall --------------------------------------------------------------------------------------------------------------

## System [param sys]'s walks (way `fall`), x times [param side].
func _fall(sys: Dictionary, side: float, r: RandomNumberGenerator) -> void:
	var count := _whole(sys["count"], r)
	var runs_each := int(sys.get("runs_each", 0))
	var tries_most := count * int(sys["tries_each"])
	var kept := PackedStringArray(sys.get("kept_from", []))
	var crawl: Dictionary = sys.get("crawl", {})
	var within: Dictionary = sys.get("within", {})
	var k := {
		"wander": _val(sys["wander"], r), "split": _val(sys["split"], r), "jitter": _vec(sys["jitter"]),
		"pull": _vec(sys["pull"]), "turn_away": float(sys["turn_away"]), "split_most": int(sys["split_most"]),
		"split_least": float(sys["split_least"]), "split_after": float(sys["split_after"]),
		"split_turn": _pair(sys["split_turn"]), "split_thin": float(sys["split_thin"]),
		"split_length": _pair(sys["split_length"]), "swell": float(sys["swell"]), "taper": float(sys["taper"]),
		"kept": kept, "floor": _surfaces.get(String(crawl.get("on", "")), {}), "crawl": float(crawl.get("share", 0.0)),
		"x": Vector2(_val(within["x"][0], r), _val(within["x"][1], r)) if within.has("x") else Vector2(-INF, INF),
		"z": Vector2(_val(within["z"][0], r), _val(within["z"][1], r)) if within.has("z") else Vector2(-INF, INF)}
	var times := _val(sys.get("times", 1.0), r)
	var heading := _vec(sys["heading"])
	var spread := _vec(sys.get("spread", [0.0, 0.0, 0.0]))
	var froms: Array = sys["from"]
	var made_n := 0
	var walks := 0
	var tries := 0
	while (made_n < count * runs_each if runs_each > 0 else walks < count) and tries < tries_most:
		tries += 1
		var pick := r.randf()
		var from: Dictionary = froms[froms.size() - 1]
		for f: Dictionary in froms:
			pick -= float(f["share"])
			if pick < 0.0:
				from = f
				break
		var at := Vector3(side * _drawn(from["x"], r), _drawn(from["y"], r), _drawn(from["z"], r))
		if not _kept_in(at, kept).is_empty():
			continue
		walks += 1
		var dir := heading
		for ax in 3:
			if spread[ax] != 0.0:
				dir[ax] += r.randf_range(-spread[ax], spread[ax])
		var made: Array[Dictionary] = []
		var r0 := _val(sys["thick"], r) * times
		_walk(r, at, dir.normalized(), r0, _val(sys["length"], r), 0, made, k)
		for m in made:
			m["system"] = String(sys["name"])
			m["skin"] = String(sys.get("skin", "still"))
			m["grow_at"] = 0
			runs.append(_drawn_clear(m))
		made_n += made.size()


## A stretch [param t] (`[lo, hi]` of values) drawn from, or a single value.
func _drawn(t: Variant, r: RandomNumberGenerator) -> float:
	if t is Array:
		return r.randf_range(_val(t[0], r), _val(t[1], r))
	return _val(t, r)


## The first of [param kept] (volume names) holding [param p]; "" for none.
func _kept_in(p: Vector3, kept: PackedStringArray) -> String:
	for nm in kept:
		var v: Dictionary = _volumes.get(nm, {})
		if not v.is_empty() and (v["rect"] as Rect2).has_point(Vector2(p.x, p.z)) and p.y > float(v["above"]):
			return nm
	return ""


## The way out of volume [param vol] nearest [param p], through the sides it is turned out of.
func _away(p: Vector3, vol: String) -> Vector3:
	var v: Dictionary = _volumes[vol]
	var box: Rect2 = v["rect"]
	var best := Vector3.ZERO
	var least := INF
	for side in v["out"] as PackedStringArray:
		var d: float
		var dir: Vector3
		match side:
			"left":
				d = p.x - box.position.x
				dir = Vector3.LEFT
			"right":
				d = box.end.x - p.x
				dir = Vector3.RIGHT
			"back":
				d = p.z - box.position.y
				dir = Vector3.FORWARD
			_:
				d = box.end.y - p.z
				dir = Vector3.BACK
		if d < least:
			least = d
			best = dir
	return best


## One walk from [param at] going [param dir], [param r0] thick, [param budget] meters long at most, by its system's numbers
## [param k]: a run `{points, radii}` into [param out], and the runs it splits into after it.
func _walk(r: RandomNumberGenerator, at: Vector3, dir: Vector3, r0: float, budget: float, depth: int, out: Array[Dictionary],
		k: Dictionary) -> void:
	var step := float(_row["step"])
	var jit: Vector3 = k["jitter"]
	var pull: Vector3 = k["pull"]
	var wander: float = k["wander"]
	var taper: float = k["taper"]
	var kept: PackedStringArray = k["kept"]
	var floor_s: Dictionary = k["floor"]
	var wx: Vector2 = k["x"]
	var wz: Vector2 = k["z"]
	var up := _up_of(floor_s) if not floor_s.is_empty() else Vector3.UP
	var base: Vector3 = floor_s.get("origin", Vector3.ZERO)
	var pts := PackedVector3Array([at])
	var rad := PackedFloat32Array([r0])
	var p := at
	var d := dir
	var gone := 0.0
	var on_floor := 0.0
	while gone < budget:
		d = (d + Vector3(r.randf_range(-jit.x, jit.x), r.randf_range(-jit.y, jit.y), r.randf_range(-jit.z, jit.z)) * wander
			+ pull).normalized()
		var next := p + d * step
		var vol := _kept_in(next, kept)
		if not vol.is_empty():
			var away := _away(next, vol)
			d = (d + away * float(k["turn_away"])).normalized()
			next = p + d * step
			if not _kept_in(next, kept).is_empty():
				next = p + away * step
		next.x = clampf(next.x, wx.x, wx.y)
		next.z = clampf(next.z, wz.x, wz.y)
		var thick := _radius(r0, gone / budget, taper)
		if not floor_s.is_empty():
			var h := (next - base).dot(up)
			if h < thick:
				next += up * (thick - h)
				d -= up * d.dot(up)
				on_floor += step
				if on_floor > budget * float(k["crawl"]):
					break
		p = next
		gone += step
		pts.append(p)
		rad.append(_radius(r0, gone / budget, taper))
		var last := rad.size() - 1
		if depth < int(k["split_most"]) and r.randf() < float(k["split"]) and rad[last] > float(k["split_least"]) \
				and gone > float(k["split_after"]):
			rad[last] *= float(k["swell"])
			var axis := d.cross(Vector3(r.randf(), r.randf(), r.randf()).normalized()).normalized()
			var turn: Vector2 = k["split_turn"]
			var cd := d.rotated(axis, deg_to_rad(r.randf_range(turn.x, turn.y))) if axis.is_normalized() else d
			var length: Vector2 = k["split_length"]
			_walk(r, p, cd, rad[last] * float(k["split_thin"]), (budget - gone) * r.randf_range(length.x, length.y), depth + 1,
				out, k)
	if pts.size() >= 3:
		out.append({"points": pts, "radii": rad})


func _radius(r0: float, u: float, taper: float) -> float:
	var tip := float(_row["tip"])
	return tip + (r0 - tip) * pow(clampf(1.0 - u, 0.0, 1.0), taper)


# --- trace -------------------------------------------------------------------------------------------------------------

## System [param sys]'s runs through waypoints (way `trace`), x times [param side].
func _trace(sys: Dictionary, side: float, r: RandomNumberGenerator) -> void:
	var legs: Array = sys["via"]
	var times := _val(sys.get("times", 1.0), r)
	for c in _whole(sys["count"], r):
		var r0 := _val(sys["thick"], r) * times
		var ctx := _run_ctx(r, r0, c)
		var at := _point_of(legs[0]["to"], r, ctx, side)
		var pts := PackedVector3Array([at])
		for n in range(1, legs.size()):
			var leg: Dictionary = legs[n]
			var to := _point_of(leg["to"], r, ctx, side)
			var steps := int(leg.get("steps", 1))
			for s in range(1, steps + 1):
				ctx["u"] = float(s) / float(steps)
				pts.append(at.lerp(to, float(ctx["u"])) + _off(leg, ctx, side))
			at = to
		var rad := PackedFloat32Array()
		for i in pts.size():
			rad.append(lerpf(r0, float(_row["tip"]), pow(float(i) / float(maxi(pts.size() - 1, 1)), float(sys["taper"]))))
		runs.append(_drawn_clear({"points": pts, "radii": rad, "system": String(sys["name"]),
			"skin": String(sys.get("skin", "still")), "grow_at": 0}))


# --- clearing ----------------------------------------------------------------------------------------------------------

## [param boxes] with any two nearer than [param gap] made one, the box round both: a run pushed out of one never lands in
## another, nor squeezes between them.
static func _merged(boxes: Array, gap: float) -> Array[AABB]:
	var out: Array[AABB] = []
	out.assign(boxes)
	var joined := true
	while joined:
		joined = false
		for i in out.size():
			for j in range(i + 1, out.size()):
				if out[i].grow(gap).intersects(out[j]):
					out[i] = out[i].merge(out[j])
					out.remove_at(j)
					joined = true
					break
			if joined:
				break
	return out


## [param pts] (each [param rad] thick) kept out of what no run goes through ([member _clear]) - the first [param upto] of them,
## all for -1: each stretch of points inside one box pushed out together through the side (x or z, never up or down) that moves
## it least - so a run passing through goes round the box's side, one only grazing it out by the face it touched.
func _cleared(pts: PackedVector3Array, rad: PackedFloat32Array, upto := -1) -> PackedVector3Array:
	if _clear.is_empty():
		return pts
	var gap := float(_row["clear_gap"])
	var out := pts.duplicate()
	var n := pts.size() if upto < 0 else mini(upto, pts.size())
	var i := 0
	while i < n:
		var box := -1
		for b in _clear.size():
			if _clear[b].grow(rad[i] + gap).has_point(out[i]):
				box = b
				break
		if box < 0:
			i += 1
			continue
		var j := i
		while j < n and _clear[box].grow(rad[j] + gap).has_point(out[j]):
			j += 1
		var best := 0
		var least := INF
		for face in 4:
			var cost := 0.0
			for k in range(i, j):
				cost += out[k].distance_to(_to_face(out[k], _clear[box].grow(rad[k] + gap), face))
			if cost < least:
				least = cost
				best = face
		for k in range(i, j):
			out[k] = _to_face(out[k], _clear[box].grow(rad[k] + gap), best)
		i = j
	return out


## [param p] moved out to side [param face] of [param g] (0 its low x, 1 high x, 2 low z, 3 high z).
static func _to_face(p: Vector3, g: AABB, face: int) -> Vector3:
	match face:
		0:
			p.x = g.position.x
		1:
			p.x = g.end.x
		2:
			p.z = g.position.z
		_:
			p.z = g.end.z
	return p


## [param run] with each step longer than [param most] filled in along a smooth curve through its own points (Catmull-Rom; its
## radii between): the line its tube is drawn along ([method mesh]), so what is kept clear is what is drawn.
static func _dense(run: Dictionary, most: float) -> Dictionary:
	var pts: PackedVector3Array = run["points"]
	var rad: PackedFloat32Array = run["radii"]
	var n := pts.size()
	if n < 2:
		return run
	var out_p := PackedVector3Array()
	var out_r := PackedFloat32Array()
	for i in n - 1:
		out_p.append(pts[i])
		out_r.append(rad[i])
		var steps := ceili(pts[i].distance_to(pts[i + 1]) / most)
		var a := pts[maxi(i - 1, 0)]
		var b := pts[i]
		var c := pts[i + 1]
		var d := pts[mini(i + 2, n - 1)]
		for k in range(1, steps):
			var u := float(k) / float(steps)
			var u2 := u * u
			out_p.append(0.5
				* (2.0 * b + (c - a) * u + (2.0 * a - 5.0 * b + 4.0 * c - d) * u2 + (3.0 * b - a - 3.0 * c + d) * u2 * u))
			out_r.append(lerpf(rad[i], rad[i + 1], u))
	out_p.append(pts[n - 1])
	out_r.append(rad[n - 1])
	var out := run.duplicate()
	out["points"] = out_p
	out["radii"] = out_r
	return out


## [param pts] kept clear as they will be drawn: cleared, smoothed as the tube is and cleared again, `clear_passes` times; the
## first [param upto] of them, all for -1.
func _kept_clear(pts: PackedVector3Array, rad: PackedFloat32Array, upto := -1) -> PackedVector3Array:
	var out := _cleared(pts, rad, upto)
	if _clear.is_empty():
		return out
	for _k in int(_row["clear_passes"]):
		out = _cleared(_smoothed(out, upto), rad, upto)
	return out


## [param run] as it is drawn, kept clear: filled in, cleared, then `clear_passes` times filled in where clearing left a jump,
## smoothed and cleared again, and filled in and cleared until no step is long - kept `drawn`, its tube drawn on just these
## points.
func _drawn_clear(run: Dictionary) -> Dictionary:
	var most := float(_row["dense_step"])
	var out := _dense(run, most)
	if _clear.is_empty():
		return out
	out["points"] = _cleared(out["points"], out["radii"])
	for _k in int(_row["clear_passes"]):
		out = _dense(out, most)
		out["points"] = _cleared(_smoothed(out["points"]), out["radii"])
	# (filled in and cleared until no step is long: a point pushed out to a far face leaves a step whose line cuts the corner)
	for _k in int(_row["clear_passes"]) * 2 + 1:
		out = _dense(out, most)
		out["points"] = _cleared(out["points"], out["radii"])
		if _longest(out["points"]) <= most * 1.5:
			break
		out = _cornered(out, most * 1.5)
	out["drawn"] = true
	return out


## [param run] sent round each box a step longer than [param most] would cut through: by the shortest of the box's corners (in
## x and z) or of its sides (two corners) whose way clears it - a run split between two faces of a box goes round its side.
func _cornered(run: Dictionary, most: float) -> Dictionary:
	var pts: PackedVector3Array = run["points"]
	var rad: PackedFloat32Array = run["radii"]
	var gap := float(_row["clear_gap"])
	var out_p := PackedVector3Array()
	var out_r := PackedFloat32Array()
	for i in pts.size():
		out_p.append(pts[i])
		out_r.append(rad[i])
		if i == pts.size() - 1 or pts[i].distance_to(pts[i + 1]) <= most:
			continue
		var a := pts[i]
		var b := pts[i + 1]
		var r := maxf(rad[i], rad[i + 1])
		for box in _clear:
			var g := box.grow(r + gap)
			if not _cuts(a, b, g):
				continue
			# (set a hair outside the grown box, so clearing leaves the corners where they are)
			var o := g.grow(0.001)
			var c := [Vector2(o.position.x, o.position.z), Vector2(o.end.x, o.position.z), Vector2(o.end.x, o.end.z),
				Vector2(o.position.x, o.end.z)]
			var ways: Array = [[c[0]], [c[1]], [c[2]], [c[3]], [c[0], c[1]], [c[1], c[2]], [c[2], c[3]], [c[3], c[0]]]
			var best: Array = []
			var least := INF
			for w: Array in ways:
				var via := w.duplicate()
				if via.size() == 2 and Vector2(a.x, a.z).distance_to(via[1]) < Vector2(a.x, a.z).distance_to(via[0]):
					via.reverse()
				var line := PackedVector3Array([a])
				for k in via.size():
					var q: Vector2 = via[k]
					line.append(Vector3(q.x, lerpf(a.y, b.y, float(k + 1) / float(via.size() + 1)), q.y))
				line.append(b)
				var length := 0.0
				var clear := true
				for k in range(1, line.size()):
					length += line[k].distance_to(line[k - 1])
					clear = clear and not _cuts(line[k - 1], line[k], g)
				if clear and length < least:
					least = length
					best = Array(line.slice(1, line.size() - 1))
			for q: Vector3 in best:
				out_p.append(q)
				out_r.append(r)
			break
	var out := run.duplicate()
	out["points"] = out_p
	out["radii"] = out_r
	return out


## Whether the straight step from [param a] to [param b] passes through box [param g].
static func _cuts(a: Vector3, b: Vector3, g: AABB) -> bool:
	for k in range(1, 16):
		if g.has_point(a.lerp(b, float(k) / 16.0)):
			return true
	return false


static func _longest(pts: PackedVector3Array) -> float:
	var most := 0.0
	for i in range(1, pts.size()):
		most = maxf(most, pts[i].distance_to(pts[i - 1]))
	return most


## [param pts] smoothed once as a tube is drawn: each point a quarter of the way to its neighbours' middle, its ends kept; the
## first [param upto] of them, all for -1.
static func _smoothed(pts: PackedVector3Array, upto := -1) -> PackedVector3Array:
	var n := pts.size()
	var m := n if upto < 0 else mini(upto, n)
	var out := pts.duplicate()
	for i in range(1, mini(m, n - 1)):
		out[i] = (pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) * 0.25
	return out


# --- cross -------------------------------------------------------------------------------------------------------------

static func _up_of(s: Dictionary) -> Vector3:
	if s.has("up"):
		return (s["up"] as Vector3).normalized()
	return (s["along"] as Vector3).cross(s["across"] as Vector3).normalized()


## The point [param uv] of surface [param s], [param lift] off it along its up.
static func _at(s: Dictionary, uv: Vector2, lift: float) -> Vector3:
	return (s["origin"] as Vector3) + (s["across"] as Vector3) * uv.x + (s["along"] as Vector3) * uv.y + _up_of(s) * lift


## The way out of a surface across [param edge], in its (u, v).
static func _outward(edge: String) -> Vector2:
	match edge:
		"start":
			return Vector2(0, -1)
		"end":
			return Vector2(0, 1)
		"left":
			return Vector2(-1, 0)
	return Vector2(1, 0)


## [param p] kept [param inset] inside surface [param s] ([param size]), but on the side of edge [param open].
static func _inside(p: Vector2, size: Vector2, inset: float, open: String) -> Vector2:
	var lo := Vector2(inset, inset)
	var hi := size - Vector2(inset, inset)
	match open:
		"start":
			lo.y = 0.0
		"end":
			hi.y = size.y
		"left":
			lo.x = 0.0
		"right":
			hi.x = size.x
	return p.clamp(lo, hi)


## System [param sys]'s runs across its surface (way `cross`).
func _cross(sys: Dictionary, r: RandomNumberGenerator) -> void:
	var s: Dictionary = _surfaces.get(String(sys["on"]), {})
	if s.is_empty():
		push_error("Growth: the system '%s' crosses the surface '%s', which the space has not" % [sys["name"], sys["on"]])
		return
	var way := SurfaceWay.new(s["size"], float(sys["cell"]))
	way.stand(s.get("feet", []), float(sys["margin"]))
	var gaps := _gaps(sys, s, way, r)
	var used: Array[Vector2] = []
	var times := _val(sys.get("times", 1.0), r)
	for k in _whole(sys["count"], r):
		if gaps.is_empty():
			return
		_cross_one(sys, s, way, gaps, k, used, times, r)


## Where a run may come onto surface [param s]: points along the row's `enter` edges, `inset` in, with nothing standing there
## (nor `clear_in` further in), and nothing it must not go through ([member _clear]) where its lead comes down beside it.
func _gaps(sys: Dictionary, s: Dictionary, way: SurfaceWay, r: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var size: Vector2 = s["size"]
	var margin := float(sys["margin"])
	var inset := float(sys["inset"])
	var lead: Dictionary = sys.get("lead", {})
	for e: Dictionary in sys["enter"]:
		var edge := String(e["edge"])
		var along_x := edge in ["start", "end"]
		var ctx := _ctx.duplicate()
		ctx["edge"] = size.x if along_x else size.y
		var at := _val(e["from"], r, ctx)
		var to := _val(e["to"], r, ctx)
		var inward := -_outward(edge)
		var every := float(e["every"])
		while at < to:
			var p := Vector2(at, inset if edge == "start" else size.y - inset) if along_x \
				else Vector2(inset if edge == "left" else size.x - inset, at)
			var clear_in := float(e.get("clear_in", 0.0))
			if not way.blocked(p, margin) and (clear_in <= 0.0 or not way.blocked(p + inward * clear_in, margin)) \
					and (lead.is_empty() or not _drops_through(s, p - inward * float(lead["out"]), sys)):
				out.append({"at": p, "edge": edge})
				at += float(e["apart"])
			at += every
	return out


## Whether a lead coming down to [param p] (surface [param s]'s (u, v)) along its up would come down through what it must not go
## through, as wide as the row's `drop_room`.
func _drops_through(s: Dictionary, p: Vector2, sys: Dictionary) -> bool:
	var w := _at(s, p, 0.0)
	var up := _up_of(s)
	var room := float(sys.get("drop_room", 0.0)) + float(_row["clear_gap"])
	for box in _clear:
		if box.grow(room).intersects_segment(w - up * LOOK, w + up * LOOK):
			return true
	return false


## The [param k]th run across surface [param s]: led in to a gap, then over the surface toward its `leave` edge - not by the
## shortest way, but through the open room where the ground is soft for it ([method _weigh]), a reach of its own, then over
## the edge and hanging; with no way that short, ending on the surface. As thick as the room it passes lets it be ([method
## _fitted]). Its tendrils after it.
func _cross_one(sys: Dictionary, s: Dictionary, way: SurfaceWay, gaps: Array[Dictionary], k: int, used: Array[Vector2],
		times: float, r: RandomNumberGenerator) -> void:
	_weigh(way, sys, r.randi())
	var entry := {}
	var got := {}
	for g in gaps.size():
		var e: Dictionary = gaps[(k * 2 + g) % gaps.size()]
		if used.has(e["at"]) or way.closed(e["at"]):
			continue
		got = _leaving(r, e["at"], way, sys)
		if not got.is_empty():
			entry = e
			break
	if entry.is_empty():
		return
	var at_entry: Vector2 = entry["at"]
	used.append(at_entry)
	var tip := float(_row["tip"])
	var lie := float(sys["lie"])
	var r0 := _val(sys["thick"], r) * times
	var flat := _eased(r, sys, way, got["way"], s)
	var leaves: bool = got["leaves"]
	var lens := PackedFloat32Array([0.0])
	for i in range(1, flat.size()):
		lens.append(lens[i - 1] + flat[i].distance_to(flat[i - 1]))
	var reach := maxf(lens[lens.size() - 1], 0.001)
	var at_edge := r0 * float(sys["edge_thick"])
	var at_end := at_edge * float(sys["over_thick"]) if leaves else tip
	var flat_r := PackedFloat32Array()
	for i in flat.size():
		flat_r.append(lerpf(at_edge, at_end, pow(lens[i] / reach, float(sys["taper"]))))
	flat_r = _fitted(flat, flat_r, lens, way, sys)
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	if sys.has("lead"):
		var lead: Dictionary = sys["lead"]
		var behind := at_entry + _outward(String(entry["edge"])) * float(lead["out"])
		var bw := _at(s, behind, 0.0)
		var ctx := _run_ctx(r, r0, k)
		ctx["bx"] = bw.x
		ctx["by"] = bw.y
		ctx["bz"] = bw.z
		var top := _point_of(lead["from"], r, ctx, 1.0)
		var drop := _at(s, behind, float(lead["above"]))
		var thin := flat_r[0] / at_edge
		var steps := int(lead["steps"])
		for i in steps + 1:
			ctx["u"] = float(i) / float(steps)
			pts.append(top.lerp(drop, float(ctx["u"])) + _off(lead, ctx, 1.0))
			rad.append(lerpf(r0 * float(lead["thick"]), at_edge, float(ctx["u"])) * thin)
	pts.append(_at(s, flat[0], flat_r[0] * lie))
	rad.append(flat_r[0])
	if sys.has("lead"):
		var head := _dense({"points": pts, "radii": rad}, float(_row["dense_step"]))
		pts = head["points"]
		rad = head["radii"]
	var edge := pts.size() - 1
	for i in range(1, flat.size()):
		pts.append(_at(s, flat[i], flat_r[i] * lie))
		rad.append(flat_r[i])
	var off := -1
	if leaves and sys.has("hang"):
		off = pts.size()
		var hung := _hang(r, flat[flat.size() - 1], rad[rad.size() - 1], s, sys)
		pts.append_array(hung["points"])
		rad.append_array(hung["radii"])
	pts = _kept_clear(pts, rad, edge)
	var on := String(sys["on"])
	var skin := String(sys.get("skin", "still"))
	runs.append({"system": String(sys["name"]), "points": pts, "radii": rad, "grow_at": edge, "on": on, "from": edge, "off": off,
		"skin": skin})
	_crossed.append({"on": on, "from": at_entry, "to": flat[flat.size() - 1], "leaves": leaves, "reach": reach})
	way.dear_along(flat, flat_r, float(sys["own_dear"]))
	if sys.has("tendrils") and flat.size() >= 3:
		_tendrils(r, sys, s, way, flat, flat_r, pts, edge)


## Fine runs off the side of run [param pts] (lying on [param s] along [param flat] from point [param edge]), each short and
## wandering until something stands in its way, and growing only once its run has grown to where it leaves it.
func _tendrils(r: RandomNumberGenerator, sys: Dictionary, s: Dictionary, way: SurfaceWay, flat: PackedVector2Array,
		flat_r: PackedFloat32Array, pts: PackedVector3Array, edge: int) -> void:
	var td: Dictionary = sys["tendrils"]
	var tip := float(_row["tip"])
	var size: Vector2 = s["size"]
	var lens_all := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		lens_all.append(lens_all[i - 1] + pts[i].distance_to(pts[i - 1]))
	var grown_len := maxf(lens_all[lens_all.size() - 1] - lens_all[edge], 1e-4)
	var along := _pair(td["along"])
	var angle := _pair(td["angle"])
	var turn := float(td["turn"])
	var step := float(td["step"])
	var inset := float(td["inset"])
	for t in _whole(td["count"], r):
		var lo := int(flat.size() * along.x)
		var at := clampi(r.randi_range(lo, maxi(int(flat.size() * along.y), lo + 1)), 1, flat.size() - 2)
		var grow_from := clampf((lens_all[edge + at] - lens_all[edge]) / grown_len, 0.0, 1.0)
		var dir := (flat[at + 1] - flat[at - 1]).normalized().rotated(r.randf_range(angle.x, angle.y)
			* (1.0 if r.randf() < 0.5 else -1.0))
		var flat_t := PackedVector2Array()
		var p := flat[at]
		var tr := maxf(flat_r[at] * float(td["thick"]), tip)
		for _i in _whole(td["steps"], r):
			flat_t.append(p)
			dir = dir.rotated(r.randf_range(-turn, turn))
			var next := p + dir * step
			if way.blocked(next, tr + float(td["gap"])) or _inside(next, size, inset, "") != next:
				break
			p = next
		if flat_t.size() >= int(td["least"]):
			# (each point lies at its own thickness: a tendril thinning to its tip rests on the surface all along)
			var tp := PackedVector3Array()
			var trad := PackedFloat32Array()
			for i in flat_t.size():
				trad.append(lerpf(tr, tip * float(td["tip"]), float(i) / float(flat_t.size() - 1)))
				tp.append(_at(s, flat_t[i], trad[i] * float(td["lie"])))
			runs.append({"system": String(sys["name"]), "points": tp, "radii": trad, "grow_at": 0, "grow_from": grow_from,
				"tendril": true, "on": String(sys["on"]), "from": 0, "off": -1, "skin": String(sys.get("skin", "still"))})


## The ground as one run finds it ([param way]'s weights, from [param seed]): dearer the nearer a thing (within `room_wide`),
## dearer where another run already lies, and hard in patches of its own - so its cheapest way keeps to the open room and
## meanders, no two the same.
func _weigh(way: SurfaceWay, sys: Dictionary, seed: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = float(sys["grain"])
	var wide := float(sys["room_wide"])
	var dear := float(sys["room_dear"])
	var meander := float(sys["meander"])
	way.weigh(func(p: Vector2, room: float) -> float:
		return 1.0 + dear * clampf(1.0 - room / wide, 0.0, 1.0) + meander * (0.5 + 0.5 * noise.get_noise_2d(p.x, p.y)))


## Where a run come on at [param entry] goes: `{way, leaves}`, {} for none worth one. It wants a reach of its own; of the ways to
## the `leave` edge no longer than `reach_over` that, it takes the one nearest it, a little at random and apart from where the
## runs before it went, and leaves there. With none that short, it ends on the surface at its reach: along the shortest way to
## the edge, or - shut in, no way there at all - toward as near that edge as it can get.
func _leaving(r: RandomNumberGenerator, entry: Vector2, way: SurfaceWay, sys: Dictionary) -> Dictionary:
	var reach := _pair(sys["reach"])
	var want := r.randf_range(reach.x, reach.y)
	var ch: Dictionary = sys["choose"]
	var leave := String(sys["leave"])
	var best := PackedVector2Array()
	var best_score := INF
	var short := PackedVector2Array()
	var short_len := INF
	for c in way.edge_cells(leave, int(sys["edge_every"])):
		var path := way.way(entry, c)
		if path.size() < LEAST_CELLS:
			continue
		var length := _length(path)
		if length < short_len:
			short_len = length
			short = path
		if length > want * float(sys["reach_over"]):
			continue
		var score := absf(length - want) + r.randf_range(0.0, float(ch["spread"]))
		for o in _crossed:
			score += maxf(0.0, float(ch["apart"]) - c.distance_to(o["to"])) * float(ch["apart_by"])
		if score < best_score:
			best_score = score
			best = path
	if not best.is_empty():
		return {"way": best, "leaves": true}
	if short.is_empty():
		var deep := _deepest(r, entry, way, leave, ch)
		short = way.way(entry, deep) if way.cell_of(deep) != way.cell_of(entry) else PackedVector2Array()
	var cut := PackedVector2Array()
	var gone := 0.0
	for n in short.size():
		if n > 0:
			gone += short[n].distance_to(short[n - 1])
		if gone > want:
			break
		cut.append(short[n])
	return {"way": cut, "leaves": false} if _length(cut) >= float(sys["reach_least"]) else {}


static func _length(path: PackedVector2Array) -> float:
	var length := 0.0
	for n in range(1, path.size()):
		length += path[n].distance_to(path[n - 1])
	return length


## Of every open cell reached from [param from], the one nearest the [param leave] edge, a little at random and apart from where
## the runs before it went.
func _deepest(r: RandomNumberGenerator, from: Vector2, way: SurfaceWay, leave: String, ch: Dictionary) -> Vector2:
	var out := _outward(leave)
	var best := from
	var best_score := -INF
	for p in way.flood(from):
		var score := p.dot(out) + r.randf_range(0.0, float(ch["end_spread"]))
		for o in _crossed:
			score -= maxf(0.0, float(ch["end_apart"]) - p.distance_to(o["to"])) * float(ch["end_apart_by"])
		if score > best_score:
			best_score = score
			best = p
	return best


## A way's cells as a run lies along them: its corners cut `cut` times, then eased `ease` times - each point toward the middle
## of its neighbours, kept where that would bring it within `margin` of a thing - and swaying off it to either side (`sway`,
## two waves of its own), by no more than half the room it has to spare, never past the surface's edges but the one it leaves
## by, and not at all at its two ends.
func _eased(r: RandomNumberGenerator, sys: Dictionary, way: SurfaceWay, cells: PackedVector2Array, s: Dictionary) \
		-> PackedVector2Array:
	var margin := float(sys["margin"])
	var pts := cells.duplicate()
	for _k in int(sys["cut"]):
		var sm := PackedVector2Array([pts[0]])
		for i in pts.size() - 1:
			sm.append(pts[i].lerp(pts[i + 1], 0.25))
			sm.append(pts[i].lerp(pts[i + 1], 0.75))
		sm.append(pts[pts.size() - 1])
		pts = sm
	for _k in int(sys["ease"]):
		var next := pts.duplicate()
		for i in range(1, pts.size() - 1):
			var q := (pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) * 0.25
			if not way.blocked(q, margin):
				next[i] = q
		pts = next
	var waves := _pair(sys["sway_waves"])
	var mix := float(sys["sway_mix"])
	var ease := float(sys["sway_ease"])
	var sway := float(sys["sway"])
	var ph := Vector2(r.randf() * TAU, r.randf() * TAU)
	var along := 0.0
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i].distance_to(pts[i - 1])
	var out := pts.duplicate()
	for i in range(1, pts.size() - 1):
		along += pts[i].distance_to(pts[i - 1])
		var side := (pts[i + 1] - pts[i - 1]).normalized().orthogonal()
		var spare := maxf(way.room_at(pts[i]) - margin, 0.0) * 0.5
		var ends := minf(smoothstep(0.0, ease, along), smoothstep(0.0, ease, total - along))
		var by := minf(sway, spare) * ends \
			* (mix * sin(along * TAU / waves.x + ph.x) + (1.0 - mix) * sin(along * TAU / waves.y + ph.y))
		var q := _inside(pts[i] + side * by, s["size"], float(sys["sway_in"]), String(sys["leave"]))
		if not way.blocked(q, margin):
			out[i] = q
	return out


## [param rad] along [param flat] (each point [param lens] m along it) as the room lets a run be: nowhere thicker than the room
## round it less `skin_gap`, never thicker again past a narrow place, and thinning toward one at `thin_rate` rather than at once.
func _fitted(flat: PackedVector2Array, rad: PackedFloat32Array, lens: PackedFloat32Array, way: SurfaceWay, sys: Dictionary) \
		-> PackedFloat32Array:
	var gap := float(sys["skin_gap"])
	var rate := float(sys["thin_rate"])
	var out := rad.duplicate()
	for i in flat.size():
		out[i] = clampf(way.room_at(flat[i]) - gap, float(_row["tip"]), out[i])
		if i > 0:
			out[i] = minf(out[i], out[i - 1])
	for i in range(flat.size() - 2, -1, -1):
		out[i] = minf(out[i], out[i + 1] + rate * (lens[i + 1] - lens[i]))
	return out


## A run's way over the `leave` edge of [param s] and down past it, on from [param last] ([param r1] thick there): round the edge,
## then hanging a way down (`hang`) clear of it, swaying a little, thinning to its tip.
func _hang(r: RandomNumberGenerator, last: Vector2, r1: float, s: Dictionary, sys: Dictionary) -> Dictionary:
	var hg: Dictionary = sys["hang"]
	var leave := String(sys["leave"])
	var size: Vector2 = s["size"]
	var o := _outward(leave)
	var on_edge := last
	match leave:
		"start":
			on_edge.y = 0.0
		"end":
			on_edge.y = size.y
		"left":
			on_edge.x = 0.0
		_:
			on_edge.x = size.x
	var e := _at(s, on_edge, 0.0)
	var up := _up_of(s)
	var out_w := (s["across"] as Vector3) * o.x + (s["along"] as Vector3) * o.y
	var tangent := (s["across"] as Vector3) if leave in ["start", "end"] else (s["along"] as Vector3)
	var tip := float(_row["tip"])
	var lie := float(sys["lie"])
	var gap := float(hg["out"])
	var taper := float(hg["taper"])
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	var out_by := r1 * lie + gap
	var over := int(hg["round"])
	var down := _val(hg["down"], r)
	var steps := ceili(down / float(hg["step"]))
	var sway := r.randf_range(-1.0, 1.0)
	var ph := r.randf() * TAU
	var total := float(over + steps)
	for i in range(1, over + 1):
		var a := PI * 0.5 * float(i) / float(over)
		pts.append(e + up * cos(a) * out_by + out_w * sin(a) * out_by)
		rad.append(lerpf(r1, tip, pow(float(i) / total, taper)))
	for i in range(1, steps + 1):
		var u := float(i) / float(steps)
		var thick := lerpf(r1, tip, pow(float(over + i) / total, taper))
		pts.append(e + tangent * (sway * float(hg["sway"]) * u + sin(u * float(hg["wave_rate"]) + ph) * float(hg["wave"]) * u)
			- up * down * u + out_w * (thick * lie + gap))
		rad.append(thick)
	return {"points": pts, "radii": rad}


# --- the mesh ----------------------------------------------------------------------------------------------------------

## [param list] of runs as tubes, each as thick as its radii say: UV.x how far along its run it is (0-1 from its `grow_at`; a
## tendril's from its `grow_from`, so it grows only after its run has grown there), UV2 meters along and round it, CUSTOM0 the
## point of its line it is drawn in onto past the growth.
func mesh(list: Array) -> ArrayMesh:
	var sides_row: Dictionary = _row["sides"]
	var lump: Dictionary = _row["lump"]
	var by := float(lump["by"])
	var waves := _pair(lump["waves"])
	var turn := float(lump["turn"])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for pa: Dictionary in list:
		var pts: PackedVector3Array = pa["points"]
		var rad: PackedFloat32Array = pa["radii"]
		var n := pts.size()
		if n < 2:
			continue
		# smoothed once, so a walk's steps are curves (a run kept as drawn already is: [method _drawn_clear])
		var sm := PackedVector3Array()
		for i in n:
			var a := pts[maxi(i - 1, 0)]
			var b := pts[i]
			var c := pts[mini(i + 1, n - 1)]
			sm.append(b if i == 0 or i == n - 1 or pa.get("drawn", false) else (a + b * 2.0 + c) * 0.25)
		var lens := PackedFloat32Array([0.0])
		for i in range(1, n):
			lens.append(lens[i - 1] + sm[i].distance_to(sm[i - 1]))
		var g0 := lens[clampi(int(pa.get("grow_at", 0)), 0, n - 1)]
		var total := maxf(lens[n - 1] - g0, 1e-4)
		var gf := float(pa.get("grow_from", 0.0))
		var sides := int(sides_row["thick"]) if rad[0] > float(sides_row["from"]) else int(sides_row["thin"])
		var up := Vector3.RIGHT
		var rings: Array = []
		for i in n:
			var t := (sm[mini(i + 1, n - 1)] - sm[maxi(i - 1, 0)]).normalized()
			if absf(t.dot(up)) > 0.9:
				up = Vector3.FORWARD if absf(t.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
			var bx := t.cross(up).normalized()
			var byv := bx.cross(t).normalized()
			up = byv
			var ring: Array = []
			for k in sides + 1:
				var ang := TAU * float(k) / float(sides)
				var dd := bx * cos(ang) + byv * sin(ang)
				# the last of a ring is its first again: the same lump, or the tube opens along that seam
				var bump := 1.0 + by * sin(lens[i] * waves.x + float(k % sides) * turn) * sin(lens[i] * waves.y)
				ring.append([sm[i] + dd * rad[i] * bump, dd, float(k) / float(sides)])
			rings.append(ring)
		for i in n - 1:
			for k in sides:
				for qq: Array in [[i, k], [i + 1, k + 1], [i + 1, k], [i, k], [i, k + 1], [i + 1, k + 1]]:
					var ii := int(qq[0])
					var e: Array = rings[ii][int(qq[1])]
					st.set_normal(e[1])
					st.set_uv(Vector2(lerpf(gf, 1.0, maxf(lens[ii] - g0, 0.0) / total), float(e[2])))
					st.set_uv2(Vector2(lens[ii], float(e[2]) * TAU * rad[ii]))
					var c: Vector3 = sm[ii]
					st.set_custom(0, Color(c.x, c.y, c.z, 0.0))
					st.add_vertex(e[0])
	st.generate_tangents()
	return st.commit()
