extends RefCounted
class_name WorldLook

## WorldLook - the part of the Look that is drawn in a 3D world itself, behind its fog and before its light is brought down to the
## screen's, rather than over the finished picture ([Filters]): the ink its edges and shade are drawn in ([InkSheet]) and the
## flare its suns throw across the lens ([LensFlare]). Its bokeh is the lens's own ([CameraProfile] draws it). The Director's as
## the tonemapper is ([Tonemaps]): chosen on the Look card (`look` facet, the keys of [constant MADE]), handed down by [method
## choose] to every world that hung its sheets ([method hang]).
##
## As made ([constant MADE]) nothing is drawn: the sheets are hidden, hold no material and read nothing, and the picture is the
## one it would be without them.
##
## Test: tests/render/world_look_unit.gd, tests/render/world_look_check.gd (pixels).

## Each property as it is made, by its key in the `look` facet.
const MADE := {"contours": 0.0, "hatching": 0.0, "ink": "#0f0d0e", "flare": 0.0, "bokeh": 0.0, "bokeh_from": 0.35}

static var _now := MADE
static var _hung: Array[WeakRef] = []
static var _lock := Mutex.new()       # a world is stood on a worker too


## [param raw] made whole and held to what each may be.
static func sanitize(raw: Variant) -> Dictionary:
	var given: Dictionary = raw if raw is Dictionary else {}
	var out := {}
	for k: String in MADE:
		var v: Variant = given.get(k, MADE[k])
		if MADE[k] is String:
			out[k] = String(v) if v is String and Color.html_is_valid(String(v)) else MADE[k]
		else:
			out[k] = clampf(float(v), 0.0, 1.0) if v is float or v is int else MADE[k]
	return out


## The look from here on, [param look] ([method sanitize]): every world standing is drawn in it at once.
static func choose(look: Dictionary) -> void:
	_lock.lock()
	_now = sanitize(look)
	var kept: Array[WeakRef] = []
	for w in _hung:
		var sheet := w.get_ref() as MeshInstance3D
		if sheet != null:
			sheet.call(&"take", _now)
			kept.append(w)
	_hung = kept
	_lock.unlock()
	CameraProfile.shaped()


static func chosen() -> Dictionary:
	return _now


## The sheets hung in a world under [param root], seen through [param env]: its ink, and its lens's flare where [param flares] (a
## world seen through something has no lens of its own). One hanging serves every camera in the world.
static func hang(root: Node, env: Environment, flares := true) -> void:
	var sheets: Array[MeshInstance3D] = [InkSheet.new(env)]
	if flares:
		sheets.append(LensFlare.new())
	_lock.lock()
	for sheet in sheets:
		sheet.call(&"take", _now)
		_hung.append(weakref(sheet))
	_lock.unlock()
	for sheet in sheets:
		root.add_child(sheet)


## A sheet over the whole frame of whatever camera looks, hidden.
static func cover(sheet: MeshInstance3D) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	sheet.mesh = quad
	sheet.extra_cull_margin = 16384.0
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	sheet.visible = false


## `--world-look KEY=VALUE,...` in [param args] for one run, as `--filter` is; null when it is not there.
static func from_args(args: PackedStringArray) -> Variant:
	var i := args.find("--world-look")
	if i < 0 or i + 1 >= args.size():
		return null
	var out := {}
	for part in String(args[i + 1]).split(",", false):
		var key := part.get_slice("=", 0).strip_edges()
		if not MADE.has(key):
			push_warning("ghost: --world-look %s is not part of the world's look - ignored" % key)
			continue
		var said := part.get_slice("=", 1)
		out[key] = said if MADE[key] is String else said.to_float()
	return sanitize(out)
