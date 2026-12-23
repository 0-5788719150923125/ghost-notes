extends RefCounted
class_name Filters

## Filters - the look the whole picture is put through, after the scenes have drawn.
##
## Scenes draw into one [SubViewport] that main presents through a single [TextureRect] at child index 0,
## with every panel and the karaoke overlay above it on their own CanvasLayers. A material on that rect
## is a post-process over the whole show and nothing else: no extra render target or pass, no change to a
## scene, and the UI stays legible. Subtitles are not filtered (grain over a karaoke line is hard to
## read, and a caption is not part of the photograph).
##
## Filters combine, so this is a registry of amounts, not a picker: every entry has its own dial, 0..1 or
## as its `type` says (the vignette's -1..1), and all are applied in one fragment shader in one pass. A
## filter at 0 is arithmetically a no-op, and when every filter is at 0 the material is removed from the
## rect, so the default show runs the code it always ran.
##
## The registry order is the pipeline order, top to bottom, and cannot be read off the shader: the test
## slip and the fisheye first (they move where the picture is read), then dots (they re-sample the picture,
## so anything after grades the dots), then the optics a lens adds, the grade, the emulsion, the frame.
## Monochrome before Noir makes the pair read as black-and-white noir, since Noir's split-tone is applied
## to whatever it is handed.
##
## The fisheye moves the picture under everything that maps the frame to it: a click on the stage goes
## through [method lens] ([method Director.pick]), and a thing drawn into the stage that must read straight
## (the opening's title) is laid with `shaders/fisheye_straight.gdshader`, told the amount by its format.
##
## Adding a filter is a row of data/filters.json ([constant SCHEMA]), a `u_<key>` uniform and a block in
## [code]shaders/stage_filter.gdshader[/code]; the `look` facet takes the row as a property (`data/facets/look.json`,
## its `properties_of`). A key with no matching uniform is a silent no-op in `set_shader_parameter`; docs.py
## (`check_registries`) and tests/show/stage_filter_check.gd read the shader source and fail on it.

const SHADER := "res://shaders/stage_filter.gdshader"
## What data/filters.json holds ([Data]): one row a filter, in pipeline order. Keys are what `[director] filters` in
## `user://ghost.cfg` stores and what `--filter KEY=AMOUNT` takes.
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What the file is."},
	"blurb": {"type": "text", "required": true, "blurb": "What it holds."},
	"filters": {"type": "map", "required": true, "blurb": "One row a filter, in pipeline order.",
		"of": {"type": "record", "fields": {
		"label": {"type": "text", "required": true,
			"blurb": "Its name, in docs/filters.md and the look said in a line ([method describe])."},
		"uniform": {"type": "key", "required": true, "blurb": "The shader uniform its amount drives."},
		"type": {"type": "key", "default": "fraction",
			"blurb": "Its amount's type, data/types.json: `signed` for a dial that goes either way from 0."},
		"default": {"type": "fraction", "required": true,
			"blurb": "Where its dial lands the first time it is switched on. Not 1: the top of every range is deliberately too much."},
		"of": {"type": "key", "blurb": "The filter it is a setting of (the rain's drop size): it does nothing alone, so it is kept only while that one is on."},
		"blurb": {"type": "text", "required": true, "blurb": "One line, for docs/filters.md and the Look card."}}}}}}
## The registry, in pipeline order: one row a filter, read once as the class loads.
static var REGISTRY: Dictionary = Data.read("filters", "", SCHEMA)["filters"]


## Every registry key, in pipeline order.
static func keys() -> Array:
	return REGISTRY.keys()


## [param amount] held to what filter [param key]'s dial spans (its row's `type`).
static func held(key: String, amount: float) -> float:
	var r := Types.of(String(REGISTRY[key]["type"]))
	return clampf(amount, float(r["min"]), float(r["max"]))


## A stored dictionary cleaned up: known keys only, every amount a float its dial spans ([method held]), anything at zero dropped
## so "is anything on" is `is_empty`, and so is a setting whose filter is off (a row's `of`). Everything that reads a filter set
## goes through here, so a key removed from the registry degrades to "that filter is off" rather than a null uniform write.
static func sanitize(raw: Variant) -> Dictionary:
	var out := {}
	if not (raw is Dictionary):
		return out
	# "grain" is this filter's old name; a setting or chapter that has it keeps its amount
	if (raw as Dictionary).has("grain") and not (raw as Dictionary).has("static"):
		raw = (raw as Dictionary).duplicate()
		raw["static"] = raw["grain"]
	for k: Variant in REGISTRY:
		if not (raw as Dictionary).has(k):
			continue
		var v := held(String(k), float((raw as Dictionary)[k]))
		if v != 0.0:
			out[k] = v
	for k: Variant in out.keys():
		var owner := String((REGISTRY[k] as Dictionary).get("of", ""))
		if not owner.is_empty() and not out.has(owner):
			out.erase(k)
	return out


## Put the look on the picture. [param rect] is main's stage view, [param amounts] a sanitized set,
## [param size] the rect's pixel size, [param light_now] how lit the picture is ([method light]).
##
## Nothing on means no material, not a material with every dial at zero: the picture is the same, but
## the default show runs the code it always ran, and that is checkable. The material is reused across
## calls, as rebuilding it re-compiles the shader on every step of a dial drag.
static func apply(rect: CanvasItem, amounts: Dictionary, size: Vector2, light_now := 1.0) -> void:
	if rect == null or not is_instance_valid(rect):
		return
	var live := sanitize(amounts)
	_rain(rect, live, size)
	if live.is_empty():
		rect.material = null
		return
	var mat := rect.material as ShaderMaterial
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = load(SHADER)
		rect.material = mat
	# Every uniform, every time, including those at zero: writing only the live ones leaves a filter
	# just switched off burning at its old amount.
	for k: Variant in REGISTRY:
		mat.set_shader_parameter(String(REGISTRY[k]["uniform"]), float(live.get(k, 0.0)))
	# The dot lattice and the grain are sized in pixels, so they need the frame's real size; in UV a dot
	# would get coarser as the window grows.
	mat.set_shader_parameter("u_size", size)
	light(rect, light_now)
	var sim := rect.get_node_or_null(^"LensRain") as LensRain
	if sim != null:
		sim.dial(mat, float(live.get("rain", 0.0)), float(live.get("rain_size", 0.0)), float(live.get("rain_rate", 0.0)),
			float(live.get("rain_wind", 0.0)), size)


## The water on the lens is simulated ([LensRain]): one hung under [param rect] while Rain on the lens is on, taken off with it.
static func _rain(rect: CanvasItem, live: Dictionary, _size: Vector2) -> void:
	var sim := rect.get_node_or_null(^"LensRain")
	if live.has("rain") and sim == null:
		sim = LensRain.new()
		sim.name = "LensRain"
		rect.add_child(sim)
	elif not live.has("rain") and sim != null:
		rect.remove_child(sim)
		sim.queue_free()


## The look taken up and down with the show's fades: [param amount] is how lit the picture on [param rect] is (0 black, 1 whole,
## [member Director.picture_light]). The picture reaches the shader faded already; what the look lays over it in a light of its
## own (a white vignette, the dust's light specks) is told, or it would stand alone over the black.
static func light(rect: CanvasItem, amount: float) -> void:
	if rect != null and is_instance_valid(rect) and rect.material is ShaderMaterial:
		(rect.material as ShaderMaterial).set_shader_parameter("u_light", clampf(amount, 0.0, 1.0))


## The corners' angle off the axis at the top of the Fisheye dial: `FISHEYE_FIELD` in
## `shaders/fisheye.gdshaderinc`, which [method lens] mirrors.
const FISHEYE_FIELD := 1.309


## Where the point [param uv] of the frame shown (0..1 across it) reads the picture through a fisheye of
## [param amount] (0 is the point itself), on a frame [param aspect] wide to its one high:
## `fisheye_lens` in `shaders/fisheye.gdshaderinc`, line for line.
static func lens(uv: Vector2, amount: float, aspect: float) -> Vector2:
	if amount <= 0.0:
		return uv
	var p := (uv - Vector2(0.5, 0.5)) * Vector2(aspect, 1.0)
	var rho := maxf(p.length() / (0.5 * sqrt(aspect * aspect + 1.0)), 0.00001)
	var field := FISHEYE_FIELD * sqrt(amount)
	return Vector2(0.5, 0.5) + (uv - Vector2(0.5, 0.5)) * (tan(rho * field) / (tan(field) * rho))


## The one-run override: `--filter monochrome=1,static=0.3` (or `--filter none`). Like `--format`, for a
## gate that must pin a look without touching the author's settings and for a render of a session that
## was not the remembered one. Returns null when the flag is absent, so a caller can tell "no override"
## from "override to nothing".
static func from_args(args: PackedStringArray) -> Variant:
	var i := args.find("--filter")
	if i < 0 or i + 1 >= args.size():
		return null
	var spec := String(args[i + 1])
	if spec == "none":
		return {}
	var out := {}
	for part in spec.split(",", false):
		var bits := String(part).split("=")
		var key := String(bits[0]).strip_edges()
		if not REGISTRY.has(key):
			push_warning("ghost: --filter %s is not a known filter - ignored" % key)
			continue
		out[key] = held(key, float(bits[1]) if bits.size() > 1 else 1.0)
	return sanitize(out)


## "Monochrome 100%, Grain 40%", or "none" - for a status line and a tooltip.
static func describe(amounts: Dictionary) -> String:
	var live := sanitize(amounts)
	if live.is_empty():
		return "none"
	var parts: Array = []
	for k: Variant in REGISTRY:
		if live.has(k):
			parts.append("%s %d%%" % [Registry.label(REGISTRY, k), int(round(float(live[k]) * 100.0))])
	return ", ".join(parts)
