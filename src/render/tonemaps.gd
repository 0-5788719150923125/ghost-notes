extends RefCounted
class_name Tonemaps

## Tonemaps - how a 3D set's light is brought down to what a screen can show: Filmic, AgX or ACES, each with a
## preset of its own and three adjustments kept for each (the Look card's Tonemapper rows).
##
## A look, not a quality: it is the Director's, as the filters are (the Look card, a note's `look:` block, ghost.cfg so
## an export render inherits it), and pushed down here ([method choose]). Every 3D set below the Director (the card
## table, the desk, the dispatch desk, the book, the tablet) hands its environment in as it is made ([method dress]),
## with the exposure it was tuned at under Filmic, and is dressed again whenever the choice changes. Filmic is the
## default: its preset is the picture as every set was tuned, so nothing changes until a note picks another.
##
## A preset is the tonemapper's own numbers (its white point, AgX's contrast) and a starting exposure, in stops, over
## the set's own. The adjustments are a person's, laid over it and kept for each tonemapper apart, so trying AgX never
## moves Filmic's: exposure in stops, then contrast and saturation after the tonemapper (the environment's
## adjustments, which every set has on for its fades; only its brightness is the set's).
##
## What data/tonemaps.json holds ([Data]): the tonemappers and the adjustments, read once as the class loads.
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What the file is."},
	"blurb": {"type": "text", "required": true, "blurb": "What it holds."},
	"tonemappers": {"type": "map", "required": true, "blurb": "Each tonemapper and its preset.",
		"of": {"type": "record", "fields": {
		"label": {"type": "text", "required": true, "blurb": "Its name on the Look card."},
		"blurb": {"type": "text", "required": true, "blurb": "What it does to the picture."},
		"mode": {"type": "key", "required": true, "blurb": "Godot's tonemapper, named by its `Environment` constant."},
		"exposure": {"type": "number", "required": true, "blurb": "The preset's exposure, in stops over the set's own."},
		"white": {"type": "number", "blurb": "Filmic's and ACES' white point."},
		"agx_white": {"type": "number", "blurb": "AgX's white point."},
		"agx_contrast": {"type": "number", "blurb": "AgX's contrast."}}}},
	"adjustments": {"type": "map", "required": true, "blurb": "A person's adjustments, kept for each tonemapper apart.",
		"of": {"type": "record", "fields": {
			"label": {"type": "text", "required": true, "blurb": "Its name on the Look card."},
			"blurb": {"type": "text", "required": true, "blurb": "What it does."},
			"min": {"type": "number", "required": true, "blurb": "The least it goes to."},
			"max": {"type": "number", "required": true, "blurb": "The most it goes to."},
			"step": {"type": "number", "required": true, "blurb": "How its dial steps."},
			"default": {"type": "number", "required": true,
				"blurb": "Where it is neutral: exposure in stops over the preset's."}}}}}}

## The tonemappers, each row's `mode` the `Environment` constant its file names.
static var REGISTRY: Dictionary = _tonemappers()
const DEFAULT := "filmic"

## The adjustments, each a row ([constant SCHEMA]). The `look` facet takes each tonemapper's as `<tonemapper>_<adjustment>`
## (`data/facets/look.json`, its `properties_of`).
static var ADJUSTMENTS: Dictionary = Data.read("tonemaps", "", SCHEMA)["adjustments"]

## Where a set's own exposure is kept on its environment, so dressing it again starts from the set's and not from the
## last dressing.
const BASE_META := &"tonemap_base_exposure"

static var _key := DEFAULT
static var _adjust := {}
static var _envs: Array = []         # WeakRefs of the environments the sets handed in


## The tonemappers of data/tonemaps.json, each row's `mode` the `Environment` constant it names.
static func _tonemappers() -> Dictionary:
	var rows: Dictionary = Data.read("tonemaps", "", SCHEMA)["tonemappers"]
	var out := {}
	for k: String in rows:
		var row: Dictionary = (rows[k] as Dictionary).duplicate()
		row["mode"] = ClassDB.class_get_integer_constant(&"Environment", StringName(String(row["mode"])))
		row.make_read_only()
		out[k] = row
	out.make_read_only()
	return out


## [param key] if it is a tonemapper, else the default.
static func known(key: String) -> String:
	return key if REGISTRY.has(key) else DEFAULT


## [param name]'s neutral value.
static func neutral(name: String) -> float:
	return float(Registry.field(ADJUSTMENTS, name, "default", 0.0))


## [param adjust] made whole and held to the ranges: every adjustment named, each in its range.
static func sanitize(adjust: Variant) -> Dictionary:
	var a: Dictionary = adjust if adjust is Dictionary else {}
	var out := {}
	for name: String in ADJUSTMENTS:
		var row: Dictionary = ADJUSTMENTS[name]
		out[name] = clampf(float(a.get(name, row["default"])), float(row["min"]), float(row["max"]))
	return out


## The choice, from the Director: tonemapper [param key] with its adjustments [param adjust], and every environment
## handed in dressed again.
static func choose(key: String, adjust: Dictionary) -> void:
	_key = known(key)
	_adjust = sanitize(adjust)
	var kept: Array = []
	for w: Variant in _envs:
		var env := (w as WeakRef).get_ref() as Environment
		if env != null:
			_dress(env)
			kept.append(w)
	_envs = kept


## `--tonemap KEY` or `--tonemap KEY=EXPOSURE,CONTRAST,SATURATION` in [param args]: `{key, adjust}` for one run (a stretch
## rendered again in the look it was first made in), null when it is not there.
static func from_args(args: PackedStringArray) -> Variant:
	var i := args.find("--tonemap")
	if i < 0 or i + 1 >= args.size():
		return null
	var bits := String(args[i + 1]).split("=")
	var key := String(bits[0]).strip_edges()
	if not REGISTRY.has(key):
		push_warning("ghost: --tonemap %s is not a tonemapper - ignored" % key)
		return null
	var adjust := {}
	var nums := String(bits[1]).split(",", false) if bits.size() > 1 else PackedStringArray()
	var names := ADJUSTMENTS.keys()
	for n in mini(nums.size(), names.size()):
		adjust[names[n]] = float(nums[n])
	return {"key": key, "adjust": sanitize(adjust)}


## The tonemapper chosen now.
static func chosen() -> String:
	return _key


## A set's environment, handed as it is made with [param base_exposure], the exposure it was tuned at under Filmic:
## dressed as the choice has it, and again whenever the choice changes.
static func dress(env: Environment, base_exposure: float) -> void:
	env.set_meta(BASE_META, base_exposure)
	_dress(env)
	for w: Variant in _envs:
		if (w as WeakRef).get_ref() == env:
			return
	_envs.append(weakref(env))


static func _dress(env: Environment) -> void:
	var row: Dictionary = REGISTRY[_key]
	var a := _adjust if not _adjust.is_empty() else sanitize({})
	env.tonemap_mode = int(row["mode"]) as Environment.ToneMapper
	env.tonemap_exposure = float(env.get_meta(BASE_META, 1.0)) * pow(2.0, float(row.get("exposure", 0.0)) + float(a["exposure"]))
	env.tonemap_white = float(row.get("white", 1.0))
	env.tonemap_agx_white = float(row.get("agx_white", 16.29))
	env.tonemap_agx_contrast = float(row.get("agx_contrast", 1.25))
	env.adjustment_enabled = true
	env.adjustment_contrast = float(a["contrast"])
	env.adjustment_saturation = float(a["saturation"])
