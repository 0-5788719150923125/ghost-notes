extends FormatPart
class_name CirclingPart

## CirclingPart - the world's eye over what stands, its cameras taking turns over the show ([method Cameras.turns_at]: the
## Camera card's cameras of the format, each from where its Takes over at puts it, cut to or flown to): circling the city
## lazily from high above (`circle`, round the middle of the box the format's distributions fill, `stood_box`,
## [DistributedPart]), circling one district of it lower and nearer (`aerial`), or drifting down one of its streets a little
## over the heads of whoever walks there (`street`, along the streets the distributions cut, `streets`). Overhead and over a
## district it rises and falls and draws nearer and farther a little as it goes, so it never feels like a turntable. Seen as a
## tilt-shift photograph of a model ([MiniatureSheet]), the sheet hung nearer the lower the eye is, so a street's walls stand
## behind it.
##
## A pure function of show time ([method turned]): a render, a scrub and the live show see one shot at one moment. Which
## district and which street, and how far either way a turn is drawn, are the episode's number's - each entry taken once as the
## list, the show's length, the number or the streets change ([method taken]), never by name in a frame.
##
## Test: tests/world/circling_unit.gd.

const FIELDS := {
	"camera": {"label": "Camera", "type": "key", "default": "circle",
		"blurb": "Its row of the Camera card's cameras ([Cameras]), whose numbers it flies by."},
	"band": {"label": "Sharp band", "type": "vec2", "default": [0.22, 0.06],
		"blurb": "How much of the frame's height either side of where it looks is sharp, at no miniature and at the most."},
	"width": {"label": "Width", "type": "meters", "default": 2.6,
		"blurb": "The width it circles before anything stands (m)."},
}

## How far in front of the lens the tilt-shift sheet hangs at most (m), and at what share of the eye's height over what it looks
## at, at least [constant SHEET_LEAST]: a camera low in a street hangs it nearer than the street is wide.
const SHEET := 0.05
const SHEET_SHARE := 0.4
const SHEET_LEAST := 0.002
## How far ahead of a street's eye it looks (m), and how far from either end of its street it stops (a share of the street).
const AHEAD := 0.3
const ENDS := 0.06

var _mini: MiniatureSheet = null
var _aspect := 9.0 / 16.0
var _force := Cameras.InForce.new()
## Its settings, read where they change ([method settings_changed]).
var _sort := "circle"
var _width := 2.6
## The answer to `stood_box` (the box what stands fills, [DistributedPart]), found once the parts are made; none, an empty box.
var _stood := Callable()
## The answer to `streets` (the streets what stands was laid along), likewise.
var _streets := Callable()
## The episode's number, and the turns' starts as last worked out with what from (the list, the show's length, the number).
var _seed := 0
var _starts: Array = []
var _starts_of: Array = []
var _takes: Array[Taken] = []   # the list's entries as a frame takes them ([method taken])
var _streets_of: Array = []     # ...for these streets and this box


## How an entry is seen: circling the whole, a district or down a street.
enum Way { WHOLE, DISTRICT, STREET }


## A Camera card entry as a frame takes it, worked out once: how it is seen, the street it goes down and what it draws.
class Taken:
	var entry: Dictionary
	var way := Way.WHOLE
	var line := PackedVector3Array()
	var draw := 0.0
	var draw2 := 0.0
	var glide := 0.0


## The shot at show time [param t] of what fills [param box] (meters; empty: a city [param width] wide at the middle), flown by
## Camera card entry [param entry] (`circle`'s numbers, a field unset its row's default).
static func shot(t: float, entry: Dictionary, box: AABB, width := 2.6, since := 0.0) -> EyeShot:
	var e := entry if not entry.is_empty() else {"sort": "circle"}
	var w := _width_of(box, width)
	var mid := box.get_center() if box.size.length() > 0.0 else Vector3.ZERO
	var floor_y := box.position.y if box.size.length() > 0.0 else 0.0
	var at := Vector3(mid.x, floor_y + (box.size.y * 0.15 if box.size.length() > 0.0 else 0.0), mid.z)
	return _round(t, e, at, w, Cameras.value(e, "start"), maxf(t - since, 0.0))


## How far round a camera at [param speed] (°/s) has gone [param held] seconds into its turn, coming up to that speed from still
## over [param ease] seconds (its speed a smoothstep of the time, so it never jolts): degrees.
static func went(held: float, speed: float, ease: float) -> float:
	if ease <= 0.0:
		return speed * held
	var x := held / ease
	return speed * (ease * (x * x * x - 0.5 * x * x * x * x) if x < 1.0 else ease * 0.5 + held - ease)


## The shot at show time [param t] circling one district of what fills [param box] (`aerial`'s numbers): the district its Off the
## middle widths from the middle, the way [param draw] (0 to 1) points, circled from its far side round.
static func district(t: float, entry: Dictionary, box: AABB, draw: float, width := 2.6) -> EyeShot:
	var w := _width_of(box, width)
	var mid := box.get_center() if box.size.length() > 0.0 else Vector3.ZERO
	var floor_y := box.position.y if box.size.length() > 0.0 else 0.0
	var way := draw * TAU
	var off := Cameras.value(entry, "off") * w
	var at := Vector3(mid.x + cos(way) * off, floor_y + (box.size.y * 0.1 if box.size.length() > 0.0 else 0.0),
		mid.z + sin(way) * off)
	return _round(t, entry, at, w, rad_to_deg(way))


## Round [param at] at show time [param t] by [param e]'s height, distance, speed, wander, lens and miniature, in widths [param
## w], from [param start] degrees. The overhead circle ([method shot]) [param held] seconds into its turn (-1 for any other) eases
## up to its speed and comes nearer and lower over its Comes in over, looking at [param at] all the while, so it tilts up as it
## comes down.
static func _round(t: float, e: Dictionary, at: Vector3, w: float, start: float, held := -1.0) -> EyeShot:
	var wander := Cameras.value(e, "wander")
	var speed := Cameras.value(e, "speed")
	var turn := deg_to_rad(start + speed * t)
	var high := Cameras.value(e, "height") * w * (1.0 + wander * 0.18 * sin(TAU * t / 71.0 + 0.7))
	var out := Cameras.value(e, "reach") * w * (1.0 + wander * 0.14 * sin(TAU * t / 53.0 + 2.1))
	if held >= 0.0:
		turn = deg_to_rad(start + went(held, speed, Cameras.value(e, "ease_in")))
		var k := Hands.smooth(clampf(held / maxf(Cameras.value(e, "over"), 1.0), 0.0, 1.0))
		high *= 1.0 - Cameras.value(e, "lower") * k
		out *= 1.0 - Cameras.value(e, "nearer") * k
	return EyeShot.of(at + Vector3(cos(turn) * out, high, sin(turn) * out), at, Cameras.value(e, "lens"),
		Cameras.value(e, "miniature"))


static func _width_of(box: AABB, width: float) -> float:
	return maxf(box.size.x, box.size.z) if box.size.length() > 0.0 else width


## The street of [param streets] (lines along the ground, meters) a `street` camera [param entry] goes down: one running within
## its Near the middle of half [param box]'s width from its middle, and at least half that width long, the one [param draw] (0
## to 1) picks of them; none where there is none.
static func street_of(entry: Dictionary, box: AABB, streets: Array, draw: float, width := 2.6) -> PackedVector3Array:
	var mid := box.get_center() if box.size.length() > 0.0 else Vector3.ZERO
	var half := _width_of(box, width) * 0.5
	var near := Cameras.value(entry, "core") * half
	var picks: Array = []
	for line: PackedVector3Array in streets:
		if line.size() < 2:
			continue
		var a := Vector2(line[0].x, line[0].z)
		var b := Vector2(line[line.size() - 1].x, line[line.size() - 1].z)
		var m := Vector2(mid.x, mid.z)
		var on := Geometry2D.get_closest_point_to_segment(m, a, b)
		if on.distance_to(m) <= near and a.distance_to(b) >= half * 0.5:
			picks.append(line)
	if picks.is_empty():
		return PackedVector3Array()
	return picks[mini(int(draw * picks.size()), picks.size() - 1)]


## The shot [param since] seconds into a `street` camera [param entry]'s turn, down [param line] (a street, [method street_of]):
## from a little before the street's nearest point to [param mid] (by [param draw], 0 to 1), drifting along it at its speed,
## the way [param draw2] says, stopping short of its end; its lens its height over the ground there, looking along it and up by
## its rise.
static func down_street(since: float, entry: Dictionary, line: PackedVector3Array, mid: Vector3, draw: float, draw2: float) \
		-> EyeShot:
	var lengths := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		lengths.append(lengths[i - 1] + Vector2(line[i].x - line[i - 1].x, line[i].z - line[i - 1].z).length())
	var total := lengths[lengths.size() - 1]
	var heading := 1.0 if draw2 < 0.5 else -1.0
	var nearest := 0.0
	var best := INF
	for i in line.size():
		var d := Vector2(line[i].x - mid.x, line[i].z - mid.z).length()
		if d < best:
			best = d
			nearest = lengths[i]
	var begin := nearest - heading * lerpf(0.08, 0.22, draw) * total
	var along := clampf(begin + heading * Cameras.value(entry, "speed") * 0.01 * maxf(since, 0.0), total * ENDS,
		total * (1.0 - ENDS))
	var k := 1
	while k < line.size() - 1 and lengths[k] < along:
		k += 1
	var f := (along - lengths[k - 1]) / maxf(lengths[k] - lengths[k - 1], 0.000001)
	var ground := line[k - 1].lerp(line[k], clampf(f, 0.0, 1.0))
	var way := Vector3(line[k].x - line[k - 1].x, 0.0, line[k].z - line[k - 1].z).normalized() * heading
	var eye := ground + Vector3.UP * Cameras.value(entry, "height") * 0.01
	var aim := eye + way * AHEAD + Vector3.UP * tan(deg_to_rad(Cameras.value(entry, "rise"))) * AHEAD
	return EyeShot.of(eye, aim, Cameras.value(entry, "lens"), Cameras.value(entry, "miniature"))


## The shot of entry [param entry] (the [param index]th of its list) at show time [param t], its turn begun at [param since], over
## what fills [param box] along [param streets], drawn with [param seed]: a street with none to go down circles instead.
static func of_entry(t: float, since: float, entry: Dictionary, index: int, seed: int, box: AABB, streets: Array,
		width := 2.6) -> EyeShot:
	return of_taken(t, since, taken_of(entry, index, seed, box, streets, width), box, width)


## Entry [param entry] (the [param index]th of its list) as a frame takes it, drawn with [param seed] over [param box] along
## [param streets]: a street with none to go down circles the whole instead.
static func taken_of(entry: Dictionary, index: int, seed: int, box: AABB, streets: Array, width := 2.6) -> Taken:
	var k := Taken.new()
	k.entry = entry
	var fields: Dictionary = Registry.field(Cameras.REGISTRY, String(entry.get("sort", "")), "fields", {})
	k.glide = Cameras.value(entry, "glide") if fields.has("glide") else 0.0
	match String(entry.get("sort", "")):
		"aerial":
			k.way = Way.DISTRICT
			k.draw = Roll.unit(seed, "district %d" % index)
		"street":
			k.line = street_of(entry, box, streets, Roll.unit(seed, "street %d" % index), width)
			if k.line.size() >= 2:
				k.way = Way.STREET
				k.draw = Roll.unit(seed, "street start %d" % index)
				k.draw2 = Roll.unit(seed, "street way %d" % index)
			else:
				k.entry = {}
	return k


## Each of [param list]'s entries as a frame takes it ([method taken_of]).
static func taken(list: Array, seed: int, box: AABB, streets: Array, width := 2.6) -> Array[Taken]:
	var out: Array[Taken] = []
	for i in list.size():
		out.append(taken_of(list[i], i, seed, box, streets, width))
	return out


## The shot of [param k] at show time [param t], its turn begun at [param since], over what fills [param box].
static func of_taken(t: float, since: float, k: Taken, box: AABB, width := 2.6) -> EyeShot:
	match k.way:
		Way.DISTRICT:
			return district(t, k.entry, box, k.draw, width)
		Way.STREET:
			return down_street(t - since, k.entry, k.line, box.get_center(), k.draw, k.draw2)
	return shot(t, k.entry, box, width, since)


## The shot at show time [param t] of a show [param length] seconds long (0 while not known), its cameras [param list] (the
## format's in force) taking turns drawn with [param seed], over what fills [param box], each as [param takes] takes it ([method
## taken], in the list's order): the turn's own, flown to from the one before over its Arrives over. [param starts] is [method
## Cameras.turn_starts]' answer where kept.
static func turned(t: float, list: Array, length: float, seed: int, box: AABB, takes: Array[Taken], width := 2.6,
		starts: Array = []) -> EyeShot:
	var turn := Cameras.turns_at(list, t, length, seed, starts)
	if turn == null or turn.index >= takes.size():
		return shot(t, {}, box, width)
	var now := takes[turn.index]
	var s := of_taken(t, turn.t0, now, box, width)
	if now.glide > 0.0 and not turn.before.is_empty() and t - turn.t0 < now.glide and turn.before_index < takes.size():
		var was := of_taken(t, turn.before_t0, takes[turn.before_index], box, width)
		s = was.toward(s, Hands.smooth((t - turn.t0) / now.glide), box.get_center())
	return s


## How far in front of the lens the tilt-shift sheet hangs for shot [param s] over ground at [param floor_y] (m): a share of the
## eye's height over it, between [constant SHEET_LEAST] and [constant SHEET].
static func sheet_for(s: EyeShot, floor_y: float) -> float:
	return clampf((s.eye.y - floor_y) * SHEET_SHARE, SHEET_LEAST, SHEET)


func took_parts() -> void:
	var who: Object = format.answerer("stood_box")
	_stood = Callable(who, "stood_box") if who != null else Callable()
	var ways: Object = format.answerer("streets")
	_streets = Callable(ways, "streets") if ways != null else Callable()


func took_document(doc: Dictionary, _changed: PackedStringArray) -> void:
	var told := EpisodePlan.handed(doc, "table")
	if told.has("seed"):
		_seed = int(told["seed"])


func settings_changed() -> void:
	_sort = String(setting("camera"))
	_width = float(setting("width"))


func mount(_st: SubViewport) -> void:
	settings_changed()
	var band := vec2("band")
	_mini = MiniatureSheet.new(band, SHEET)
	_mini.name = "Miniature"
	if format.world_root != null:
		format.world_root.add_child(_mini)


func on_stage_resized(size: Vector2) -> void:
	if size.y > 0.0:
		_aspect = size.x / size.y


func after_advance(_delta: float) -> void:
	var cam := format.world_camera
	if cam == null:
		return
	var box: AABB = _stood.call() if _stood.is_valid() else AABB()
	var list := _force.list(format.feed.cameras if format.feed != null else [], format.key)
	var length := format.feed.show_length() if format.feed != null else 0.0
	var of := [list, length, _seed]
	var streets: Array = _streets.call() if _streets.is_valid() else []
	var changed: bool = of != _starts_of or _streets_of.size() != 2 or not is_same(_streets_of[0], streets) or _streets_of[1] \
		!= box
	if changed:
		_starts_of = of
		_streets_of = [streets, box]
		_starts = Cameras.turn_starts(list, length, _seed)
		_takes = taken(list, _seed, box, streets, _width)
	var s := turned(format.now(), list, length, _seed, box, _takes, _width, _starts) if not _starts.is_empty() \
		else shot(format.now(), _force.entry(format.feed.cameras if format.feed != null else [], format.key, _sort), box, _width)
	var sheet := sheet_for(s, box.position.y if box.size.length() > 0.0 else 0.0)
	cam.global_transform = s.transform()
	cam.keep_aspect = Cameras.keep(_aspect)
	cam.fov = s.fov
	# (the tilt-shift sheet hangs inside the near plane's reach: nearer than it, the sheet is clipped away)
	cam.near = sheet * 0.4
	cam.far = maxf(s.eye.distance_to(s.at) * 6.0, 10.0)
	if _mini != null:
		_mini.far = sheet
		_mini.before(s, _aspect)


func release() -> void:
	if _mini != null and is_instance_valid(_mini):
		_mini.queue_free()
	_mini = null
